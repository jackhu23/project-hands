import { assert, assertEquals } from "@std/assert";
import { type Backend, createPatient, resetPin } from "./handlers.ts";

const profile = {
  full_name: "Test Patient",
  first_name: "Test",
  birthday: "1950-01-02",
  start_date: "2026-12-01",
};

// A fake backend that records calls. `failAt` names the call that throws.
function fakeBackend(failAt?: string, planCommitted = false) {
  const calls: string[] = [];
  const saved: unknown[] = [];
  const plans: unknown[] = [];
  const step = (name: string, call: string = name) => {
    calls.push(call);
    if (failAt === name) return Promise.reject(new Error(`${name} failed`));
    return Promise.resolve();
  };
  const backend: Backend = {
    otForToken: (jwt) =>
      Promise.resolve(jwt === "ot1" ? { id: "OT1" } : jwt === "ot2" ? { id: "OT2" } : null),
    ownedPatient: (id) =>
      Promise.resolve(id === "P-004" ? { otId: "OT1", authUserId: "U4" } : null),
    insertPatient: async (otId) => {
      await step("insertPatient", `insertPatient ${otId}`);
      return "P-004";
    },
    createAuthUser: async (email, pin) => {
      await step("createAuthUser", `createAuthUser ${email} ${pin}`);
      return "U4";
    },
    saveDetails: (_id, _user, _pin, p) => {
      saved.push(p);
      return step("saveDetails");
    },
    savePlan: (_id, plan) => {
      plans.push(plan);
      return step("savePlan");
    },
    planSaved: () => Promise.resolve(planCommitted),
    deletePatient: (id, userId) => {
      calls.push(`deletePatient ${id} ${userId}`);
      return Promise.resolve();
    },
    setPin: (userId, id, pin) => step("setPin", `setPin ${userId} ${id} ${pin}`),
    revokeSessions: (userId) => step("revokeSessions", `revokeSessions ${userId}`),
  };
  return { backend, calls, saved, plans };
}

const post = (body: unknown, jwt?: string) =>
  new Request("http://x/", {
    method: "POST",
    headers: jwt ? { Authorization: `Bearer ${jwt}` } : {},
    body: JSON.stringify(body),
  });

Deno.test("create Patient returns the Patient ID and PIN, and the tablet's Auth user uses them", async () => {
  const { backend, calls } = fakeBackend();
  const plan = {
    weekdays: [1, 3],
    items: [{ exercise: "balloon", difficulty_level: 1, trials: 5, runs: 1 }],
  };
  const res = await createPatient(post({ profile, plan }, "ot1"), backend, () => "481926");
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { patient_id: "P-004", pin: "481926" });
  assertEquals(calls, [
    "insertPatient OT1",
    "createAuthUser p-004@patients.hands.invalid 481926",
    "saveDetails",
    "savePlan",
  ]);
});

Deno.test("create Patient without a Plan skips the Plan", async () => {
  const { backend, calls } = fakeBackend();
  const res = await createPatient(post({ profile }, "ot1"), backend, () => "481926");
  assertEquals(res.status, 200);
  assert(!calls.includes("savePlan"));
});

for (const failAt of ["createAuthUser", "saveDetails", "savePlan"]) {
  Deno.test(`create Patient leaves nothing half-made when ${failAt} fails`, async () => {
    const { backend, calls } = fakeBackend(failAt);
    const plan = { weekdays: [1], items: [] };
    const res = await createPatient(post({ profile, plan }, "ot1"), backend, () => "481926");
    assertEquals(res.status, 500);
    assert(calls.at(-1)!.startsWith("deletePatient P-004"), calls.join(", "));
  });
}

Deno.test("create Patient refuses a caller who is not an OT, and a bad body", async () => {
  const { backend, calls } = fakeBackend();
  assertEquals((await createPatient(post({ profile }), backend)).status, 401);
  assertEquals((await createPatient(post({ profile }, "stranger"), backend)).status, 401);
  const bad = post({ profile: { full_name: "x" } }, "ot1");
  assertEquals((await createPatient(bad, backend)).status, 400);
  assertEquals(calls, []);
});

Deno.test("reset PIN sets a new PIN, signs the tablet out and returns it", async () => {
  const { backend, calls } = fakeBackend();
  const res = await resetPin(post({ patient_id: "P-004" }, "ot1"), backend, () => "739204");
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { pin: "739204" });
  assertEquals(calls, ["setPin U4 P-004 739204", "revokeSessions U4"]);
});

Deno.test("another OT, an unknown Patient or no sign-in is refused on reset", async () => {
  const { backend, calls } = fakeBackend();
  assertEquals((await resetPin(post({ patient_id: "P-004" }, "ot2"), backend)).status, 403);
  assertEquals((await resetPin(post({ patient_id: "P-999" }, "ot1"), backend)).status, 403);
  assertEquals((await resetPin(post({ patient_id: "P-004" }), backend)).status, 401);
  assertEquals(calls, []);
});

Deno.test("create Patient saves only the allowed profile fields", async () => {
  const { backend, saved } = fakeBackend();
  const dirty = {
    ...profile,
    patient_id: "P-001",
    photo_changed_at: "2026-01-01",
    photo_path: "a/b",
  };
  const res = await createPatient(post({ profile: dirty }, "ot1"), backend, () => "481926");
  assertEquals(res.status, 200);
  assertEquals(saved, [profile]);
});

Deno.test("create Patient checks dates and the Plan before making anything", async () => {
  const { backend, calls } = fakeBackend();
  const bads = [
    { profile: { ...profile, birthday: "yesterday" } },
    { profile: { ...profile, start_date: "2026-13-45" } },
    { profile, plan: { weekdays: [0, 8], items: [] } },
    { profile, plan: { weekdays: [1], items: [{ exercise: "balloon" }] } },
  ];
  for (const bad of bads) {
    assertEquals((await createPatient(post(bad, "ot1"), backend)).status, 400);
  }
  assertEquals(calls, []);
});

Deno.test("create Patient still answers 500 when the rollback fails too", async () => {
  const { backend } = fakeBackend("saveDetails");
  backend.deletePatient = () => Promise.reject(new Error("rollback failed"));
  const res = await createPatient(post({ profile }, "ot1"), backend, () => "481926");
  assertEquals(res.status, 500);
});

Deno.test("reset PIN answers 500 without a PIN when a step fails", async () => {
  for (const failAt of ["setPin", "revokeSessions"]) {
    const { backend } = fakeBackend(failAt);
    const res = await resetPin(post({ patient_id: "P-004" }, "ot1"), backend, () => "739204");
    assertEquals(res.status, 500);
    assertEquals(await res.json(), { error: "Could not reset the PIN" });
  }
});

Deno.test("reset PIN needs a patient_id and an OT", async () => {
  const { backend, calls } = fakeBackend();
  assertEquals((await resetPin(post({}, "ot1"), backend)).status, 400);
  assertEquals((await resetPin(post({ patient_id: "P-004" }, "stranger"), backend)).status, 401);
  assertEquals(calls, []);
});

Deno.test("create Patient succeeds when the Plan was saved though the call errored", async () => {
  const { backend, calls } = fakeBackend("savePlan", true);
  const plan = { weekdays: [1], items: [] };
  const res = await createPatient(post({ profile, plan }, "ot1"), backend, () => "481926");
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { patient_id: "P-004", pin: "481926" });
  assert(!calls.some((c) => c.startsWith("deletePatient")));
});

Deno.test("create Patient drops Plan item ids, which would only keep ids across versions", async () => {
  const { backend, plans } = fakeBackend();
  const item = { exercise: "balloon", difficulty_level: 1, trials: 5, runs: 1 };
  const plan = { weekdays: [1], items: [{ ...item, id: "not-a-uuid" }] };
  const res = await createPatient(post({ profile, plan }, "ot1"), backend, () => "481926");
  assertEquals(res.status, 200);
  assertEquals(plans, [{ weekdays: [1], items: [item] }]);
});

Deno.test("a backend that throws before anything is made still answers JSON with CORS", async () => {
  const { backend } = fakeBackend();
  backend.otForToken = () => Promise.reject(new Error("down"));
  backend.ownedPatient = () => Promise.reject(new Error("down"));
  for (
    const res of [
      await createPatient(post({ profile }, "ot1"), backend),
      await resetPin(post({ patient_id: "P-004" }, "ot1"), backend),
    ]
  ) {
    assertEquals(res.status, 500);
    assertEquals(res.headers.get("Access-Control-Allow-Origin"), "*");
    assertEquals(res.headers.get("Content-Type"), "application/json");
  }
});

Deno.test("the CORS preflight allows every header supabase_flutter sends", async () => {
  const { backend } = fakeBackend();
  const preflight = () => new Request("http://localhost", { method: "OPTIONS" });
  for (
    const res of [await createPatient(preflight(), backend), await resetPin(preflight(), backend)]
  ) {
    assertEquals(res.status, 200);
    const allowed = (res.headers.get("Access-Control-Allow-Headers") ?? "")
      .split(",").map((h) => h.trim());
    for (const header of ["authorization", "x-client-info", "apikey", "content-type"]) {
      assert(allowed.includes(header), `${header} missing from ${allowed}`);
    }
  }
});
