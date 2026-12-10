import { assert, assertEquals } from "@std/assert";
import { generatePin, isTrivialPin } from "./pin.ts";

Deno.test("trivial PINs are recognised", () => {
  for (const pin of ["000000", "111111", "123456", "654321", "234567", "121212", "123123"]) {
    assert(isTrivialPin(pin), pin);
  }
  assert(!isTrivialPin("481926"));
});

Deno.test("generatePin gives six digits and skips trivial PINs", () => {
  const digits = [..."123456", ..."481926"].map(Number);
  let i = 0;
  assertEquals(generatePin(() => digits[i++]), "481926");
  for (let n = 0; n < 200; n++) {
    const pin = generatePin();
    assert(/^[0-9]{6}$/.test(pin) && !isTrivialPin(pin), pin);
  }
});

Deno.test("generatePin is not biased towards low digits", () => {
  const counts = Array(10).fill(0);
  for (let n = 0; n < 20000; n++) for (const d of generatePin()) counts[Number(d)]++;
  assert(Math.max(...counts) / Math.min(...counts) < 1.15, counts.join());
});
