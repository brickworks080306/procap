import { assertEquals } from "jsr:@std/assert@1";
import { readCode, readEmail, signedInRecently } from "./rules.ts";

Deno.test("an email is read in small letters, and odd input is refused", () => {
  assertEquals(readEmail("  Asha@Gmail.com "), "asha@gmail.com");
  assertEquals(readEmail("not an email"), null);
  assertEquals(readEmail(42), null);
  assertEquals(readEmail(`${"a".repeat(250)}@gmail.com`), null);
});

Deno.test("an internal login address cannot be linked as a Gmail", () => {
  assertEquals(readEmail("0b7c@accounts.procap.brickbytes.in"), null);
});

Deno.test("a code is exactly 6 digits", () => {
  assertEquals(readCode(" 123456 "), "123456");
  assertEquals(readCode("12345"), null);
  assertEquals(readCode("12345a"), null);
  assertEquals(readCode(123456), null);
});

Deno.test("opening another account needs a sign-in in the last 15 minutes", () => {
  const now = new Date("2026-12-21T10:00:00Z");
  assertEquals(signedInRecently("2026-12-21T09:50:00Z", now), true);
  assertEquals(signedInRecently("2026-12-21T09:40:00Z", now), false);
  assertEquals(signedInRecently(undefined, now), false);
  assertEquals(signedInRecently("not a date", now), false);
  assertEquals(signedInRecently("2026-12-21T11:00:00Z", now), false, "a time in the future is not trusted");
});
