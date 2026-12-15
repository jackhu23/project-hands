import { generatePin } from "./pin.ts";

// Everything the functions need from Supabase, so tests can fake it.
export interface Backend {
  /** The OT who owns this access token, or null. */
  otForToken(jwt: string): Promise<{ id: string } | null>;
  ownedPatient(patientId: string): Promise<{ otId: string; authUserId: string | null } | null>;
  /** Inserts a Patient; the database assigns the next Patient ID. */
  insertPatient(otId: string): Promise<string>;
  createAuthUser(email: string, pin: string): Promise<string>;
  /** Links the Auth user, stores the PIN and profile. */
  saveDetails(patientId: string, authUserId: string, pin: string, profile: Profile): Promise<void>;
  savePlan(patientId: string, plan: Plan): Promise<void>;
  /** Whether the Patient has a Plan version; a Plan can't be undone once saved. */
  planSaved(patientId: string): Promise<boolean>;
  /** Undoes a failed create: the Patient's rows and Auth user. */
  deletePatient(patientId: string, authUserId?: string): Promise<void>;
  setPin(authUserId: string, patientId: string, pin: string): Promise<void>;
  revokeSessions(authUserId: string): Promise<void>;
}

export interface Profile {
  full_name: string;
  first_name: string;
  birthday: string;
  start_date: string;
}
export interface Plan {
  weekdays: number[];
  items: unknown[];
}

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

const patientEmail = (patientId: string) => `${patientId.toLowerCase()}@patients.hands.invalid`;

// deno-lint-ignore no-explicit-any
type Body = any;

async function readRequest(
  req: Request,
  backend: Backend,
): Promise<{ early: Response } | { early?: undefined; ot: { id: string }; body: Body }> {
  if (req.method === "OPTIONS") return { early: new Response("ok", { headers: corsHeaders }) };
  if (req.method !== "POST") return { early: reply(405, { error: "POST only" }) };
  const jwt = req.headers.get("Authorization")?.replace(/^Bearer /i, "");
  const ot = jwt ? await backend.otForToken(jwt) : null;
  if (!ot) return { early: reply(401, { error: "Sign in as an OT" }) };
  return { ot, body: await req.json().catch(() => null) };
}

const failed = (e: unknown) => {
  console.error(e);
  return { early: reply(500, { error: "Something went wrong" }) };
};

const isText = (v: unknown) => typeof v === "string" && v.trim() !== "";

const isDate = (v: unknown) =>
  typeof v === "string" && /^\d{4}-\d{2}-\d{2}$/.test(v) &&
  !isNaN(Date.parse(v)) && new Date(v).toISOString().startsWith(v);

const isInt = (v: unknown, min: number, max: number) =>
  Number.isInteger(v) && (v as number) >= min && (v as number) <= max;

// Mirrors the plan_items checks, so a bad Plan is refused before anything is made.
function validPlan(plan: Body): boolean {
  return Array.isArray(plan.weekdays) && plan.weekdays.every((d: unknown) => isInt(d, 1, 7)) &&
    Array.isArray(plan.items) &&
    plan.items.every((i: Body) =>
      isText(i?.exercise) && isInt(i.difficulty_level, 1, 4) && isInt(i.trials, 1, 1e6) &&
      isInt(i.runs, 1, 1e6)
    );
}

// The call can error after the database committed (a dropped response). A saved Plan can't
// be deleted, so if it is there the create succeeded; otherwise the error stands.
async function savePlanOnce(backend: Backend, patientId: string, plan: Plan) {
  // A first Plan has nothing to keep ids from, so item ids are dropped.
  const items = plan.items.map((i) => {
    const { id: _id, ...rest } = i as Body;
    return rest;
  });
  try {
    await backend.savePlan(patientId, { weekdays: plan.weekdays, items });
  } catch (e) {
    if (!(await backend.planSaved(patientId).catch(() => false))) throw e;
    console.error("save_plan errored but the Plan is saved", e);
  }
}

export async function createPatient(
  req: Request,
  backend: Backend,
  newPin: () => string = generatePin,
): Promise<Response> {
  const r = await readRequest(req, backend).catch(failed);
  if (r.early) return r.early;
  const raw = r.body?.profile;
  const plan = r.body?.plan;
  if (
    !raw || !["full_name", "first_name", "birthday", "start_date"].every((k) => isText(raw[k])) ||
    !isDate(raw.birthday) || !isDate(raw.start_date) || (plan && !validPlan(plan))
  ) return reply(400, { error: "A valid profile and Plan are required" });
  // Only these fields: the caller must not pick the Patient. The photo is added after creation.
  const p: Profile = {
    full_name: raw.full_name,
    first_name: raw.first_name,
    birthday: raw.birthday,
    start_date: raw.start_date,
  };

  const pin = newPin();
  let patientId: string | undefined;
  let authUserId: string | undefined;
  try {
    patientId = await backend.insertPatient(r.ot.id);
    authUserId = await backend.createAuthUser(patientEmail(patientId), pin);
    await backend.saveDetails(patientId, authUserId, pin, p);
    // Last, because a saved Plan version can never be deleted; it is one transaction itself.
    if (plan) await savePlanOnce(backend, patientId, plan);
    return reply(200, { patient_id: patientId, pin });
  } catch (e) {
    console.error(e);
    if (patientId) await backend.deletePatient(patientId, authUserId).catch(console.error);
    return reply(500, { error: "Could not create the Patient" });
  }
}

export async function resetPin(
  req: Request,
  backend: Backend,
  newPin: () => string = generatePin,
): Promise<Response> {
  const r = await readRequest(req, backend).catch(failed);
  if (r.early) return r.early;
  const patientId = r.body?.patient_id;
  if (!isText(patientId)) return reply(400, { error: "patient_id is required" });
  let patient;
  try {
    patient = await backend.ownedPatient(patientId);
  } catch (e) {
    return failed(e).early;
  }
  // Unknown and not-yours look the same, so IDs can't be probed.
  if (!patient || patient.otId !== r.ot.id || !patient.authUserId) {
    return reply(403, { error: "Not your Patient" });
  }
  const pin = newPin();
  try {
    await backend.setPin(patient.authUserId, patientId, pin);
    await backend.revokeSessions(patient.authUserId);
    return reply(200, { pin });
  } catch (e) {
    console.error(e);
    return reply(500, { error: "Could not reset the PIN" });
  }
}
