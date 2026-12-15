import { assertEquals } from "@std/assert";
import { supabaseBackend } from "./supabase_backend.ts";

// A fake client whose deletes record the table and fail where told to.
function fakeClient(failTable?: string) {
  const ops: string[] = [];
  const db = {
    from: (table: string) => ({
      delete: () => ({
        eq: () => {
          ops.push(`delete ${table}`);
          return Promise.resolve({ error: failTable === table ? { message: "boom" } : null });
        },
      }),
      insert: (row: Record<string, unknown>) => {
        ops.push(`insert ${table} ${row.patient_id}`);
        return Promise.resolve({ error: null });
      },
      update: () => ({ eq: () => Promise.resolve({ error: null }) }),
    }),
    auth: {
      admin: {
        deleteUser: (id: string) => {
          ops.push(`deleteUser ${id}`);
          return Promise.resolve({ error: null });
        },
      },
    },
  };
  // deno-lint-ignore no-explicit-any
  return { backend: supabaseBackend(db as any), ops };
}

Deno.test("a profile can't name another Patient: patient_id comes last", async () => {
  const { backend, ops } = fakeClient();
  const p = {
    patient_id: "P-001",
    full_name: "A",
    first_name: "A",
    birthday: "x",
    start_date: "y",
  };
  await backend.saveDetails("P-004", "U4", "481926", p);
  assertEquals(ops.filter((o) => o.includes("patient_profiles")), [
    "insert patient_profiles P-004",
  ]);
});

Deno.test("rollback deletes the Auth user only after the rows are gone", async () => {
  const { backend, ops } = fakeClient();
  await backend.deletePatient("P-004", "U4");
  assertEquals(ops, [
    "delete patient_profiles",
    "delete setup_pins",
    "delete patients",
    "deleteUser U4",
  ]);
});

Deno.test("rollback stops and fails if a delete fails, keeping the Auth user", async () => {
  const { backend, ops } = fakeClient("patients");
  let failed = false;
  await backend.deletePatient("P-004", "U4").catch(() => (failed = true));
  assertEquals(failed, true);
  assertEquals(ops.includes("deleteUser U4"), false);
});
