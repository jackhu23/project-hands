import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import type { Backend } from "./handlers.ts";

// The service role key comes from the function's environment, never from the repo.
// Supabase sets both variables for deployed functions.
export function supabaseBackend(
  db: SupabaseClient = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  ),
): Backend {
  // deno-lint-ignore no-explicit-any
  const ok = (r: { data: any; error: { message: string } | null }) => {
    if (r.error) throw new Error(r.error.message);
    return r.data;
  };
  return {
    async otForToken(jwt) {
      const { data } = await db.auth.getUser(jwt);
      if (!data.user) return null;
      return ok(await db.from("ots").select("id").eq("auth_user_id", data.user.id).maybeSingle());
    },
    async ownedPatient(patientId) {
      const row = ok(
        await db.from("patients").select("ot_id, auth_user_id").eq("id", patientId).maybeSingle(),
      );
      return row && { otId: row.ot_id, authUserId: row.auth_user_id };
    },
    async insertPatient(otId) {
      return ok(await db.from("patients").insert({ ot_id: otId }).select("id").single()).id;
    },
    async createAuthUser(email, pin) {
      const { data, error } = await db.auth.admin.createUser({
        email,
        password: pin,
        email_confirm: true,
      });
      if (error) throw error;
      return data.user.id;
    },
    async saveDetails(patientId, authUserId, pin, profile) {
      ok(await db.from("patients").update({ auth_user_id: authUserId }).eq("id", patientId));
      ok(await db.from("setup_pins").insert({ patient_id: patientId, pin }));
      // patient_id last, so nothing in the profile can override it.
      ok(await db.from("patient_profiles").insert({ ...profile, patient_id: patientId }));
    },
    async savePlan(patientId, plan) {
      ok(
        await db.rpc("save_plan", {
          patient_id: patientId,
          weekdays: plan.weekdays,
          items: plan.items,
        }),
      );
    },
    async planSaved(patientId) {
      const rows = ok(
        await db.from("plan_versions").select("id").eq("patient_id", patientId).limit(1),
      );
      return rows.length > 0;
    },
    async deletePatient(patientId, authUserId) {
      // Any failure stops here, keeping the Auth user so the Patient can still be repaired.
      ok(await db.from("patient_profiles").delete().eq("patient_id", patientId));
      ok(await db.from("setup_pins").delete().eq("patient_id", patientId));
      ok(await db.from("patients").delete().eq("id", patientId));
      if (authUserId) {
        const { error } = await db.auth.admin.deleteUser(authUserId);
        if (error) throw error;
      }
    },
    // shortcut: password and table update are two calls; a failure between them is
    // reported as an error and the OT resets again.
    async setPin(authUserId, patientId, pin) {
      const { error } = await db.auth.admin.updateUserById(authUserId, { password: pin });
      if (error) throw error;
      ok(await db.from("setup_pins").update({ pin }).eq("patient_id", patientId));
    },
    async revokeSessions(authUserId) {
      ok(await db.rpc("revoke_patient_sessions", { user_id: authUserId }));
    },
  };
}
