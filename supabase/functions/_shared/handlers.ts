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
  photo_path?: string;
}
export interface Plan {
  weekdays: number[];
  items: unknown[];
}

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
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

const isText = (v: unknown) => typeof v === "string" && v.trim() !== "";

export async function createPatient(
  req: Request,
  backend: Backend,
  newPin: () => string = generatePin,
): Promise<Response> {
  const r = await readRequest(req, backend);
  if (r.early) return r.early;
  const p = r.body?.profile;
  const plan = r.body?.plan;
  if (
    !p || !["full_name", "first_name", "birthday", "start_date"].every((k) => isText(p[k])) ||
    (plan && (!Array.isArray(plan.weekdays) || !Array.isArray(plan.items)))
  ) return reply(400, { error: "A profile with names, birthday and start date is required" });

  const pin = newPin();
  let patientId: string | undefined;
  let authUserId: string | undefined;
  try {
    patientId = await backend.insertPatient(r.ot.id);
    authUserId = await backend.createAuthUser(patientEmail(patientId), pin);
    await backend.saveDetails(patientId, authUserId, pin, p);
    // Last, because a saved Plan version can never be deleted; it is one transaction itself.
    if (plan) await backend.savePlan(patientId, plan);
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
  const r = await readRequest(req, backend);
  if (r.early) return r.early;
  const patientId = r.body?.patient_id;
  if (!isText(patientId)) return reply(400, { error: "patient_id is required" });
  const patient = await backend.ownedPatient(patientId);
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
