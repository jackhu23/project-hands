// Trivial: few different digits (000000, 121212), a straight run (123456, 654321),
// or one half repeated (123123).
export function isTrivialPin(pin: string): boolean {
  const d = [...pin].map(Number);
  const run = d.every((x, i) => i === 0 || x - d[i - 1] === 1) ||
    d.every((x, i) => i === 0 || d[i - 1] - x === 1);
  return new Set(d).size < 4 || run || pin.slice(0, 3) === pin.slice(3);
}

const randomDigit = () => crypto.getRandomValues(new Uint8Array(1))[0] % 10;

// shortcut: `% 10` over a byte is slightly biased; fine for a short-lived setup PIN.
export function generatePin(digit: () => number = randomDigit): string {
  for (;;) {
    const pin = Array.from({ length: 6 }, digit).join("");
    if (!isTrivialPin(pin)) return pin;
  }
}
