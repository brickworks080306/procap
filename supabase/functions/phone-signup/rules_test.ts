import { assertEquals } from "jsr:@std/assert@1";
import { normalisePhone, readIdentifier, readNewAccount, readReset, testPhoneCodes } from "./rules.ts";

Deno.test("phone numbers are stored as 91 and ten digits", () => {
  assertEquals(normalisePhone("99999 00001"), "919999900001");
  assertEquals(normalisePhone("+91 99999-00001"), "919999900001");
  assertEquals(normalisePhone("919999900001"), "919999900001");
});

Deno.test("numbers that are not Indian mobiles are refused", () => {
  assertEquals(normalisePhone("12345"), null);
  assertEquals(normalisePhone("5999900001"), null);
  assertEquals(normalisePhone(9999900001), null);
});

Deno.test("test number codes are read from the setting, bad pairs skipped", () => {
  const codes = testPhoneCodes("919999900001=123456, 919999900004=654321,broken,91999=12");
  assertEquals([...codes.entries()], [["919999900001", "123456"], ["919999900004", "654321"]]);
  assertEquals(testPhoneCodes(undefined).size, 0);
});

const good = { phone: "9999900004", code: "123456", username: "Asha.Meena", password: "long enough" };

Deno.test("a well formed new account is accepted, username in small letters", () => {
  assertEquals(readNewAccount(good), {
    phone: "919999900004", code: "123456", username: "asha.meena", password: "long enough",
  });
});

Deno.test("each badly formed field is named", () => {
  assertEquals(readNewAccount({ ...good, phone: "1" }), { error: "phone_invalid" });
  assertEquals(readNewAccount({ ...good, code: "12" }), { error: "wrong_code" });
  assertEquals(readNewAccount({ ...good, username: "a..b" }), { error: "username_invalid" });
  assertEquals(readNewAccount({ ...good, username: ".asha" }), { error: "username_invalid" });
  assertEquals(readNewAccount({ ...good, password: "short" }), { error: "password_invalid" });
  assertEquals(readNewAccount({ ...good, password: "x".repeat(73) }), { error: "password_invalid" });
});

const reset = { identifier: " Asha.Meena ", code: "123456", password: "new long one" };

Deno.test("a well formed reset is accepted, identifier trimmed", () => {
  assertEquals(readReset(reset), { identifier: "Asha.Meena", code: "123456", password: "new long one" });
  assertEquals(readReset({ ...reset, username: "Kiran.Work" }), {
    identifier: "Asha.Meena", code: "123456", password: "new long one", username: "kiran.work",
  });
});

Deno.test("a reset needs a name, a code and a long enough password", () => {
  assertEquals(readReset({ ...reset, identifier: "  " }), { error: "bad_request" });
  assertEquals(readReset({ ...reset, code: "12a456" }), { error: "wrong_code" });
  assertEquals(readReset({ ...reset, password: "short" }), { error: "password_invalid" });
  assertEquals(readIdentifier(42), null);
});
