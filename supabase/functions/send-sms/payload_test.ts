import { assertEquals } from "jsr:@std/assert@1";
import { readHookPayload } from "./payload.ts";

Deno.test("reads the number and code Auth sends", () => {
  assertEquals(readHookPayload({ user: { phone: "+919876543210" }, sms: { otp: "561166" } }), {
    phone: "919876543210", code: "561166",
  });
  assertEquals(readHookPayload({ user: { phone: "919876543210" }, sms: { otp: "561166" } })?.phone, "919876543210");
});

Deno.test("anything else is refused", () => {
  assertEquals(readHookPayload({ user: { phone: "+15551234567" }, sms: { otp: "561166" } }), null);
  assertEquals(readHookPayload({ user: { phone: "+919876543210" }, sms: { otp: "12" } }), null);
  assertEquals(readHookPayload(null), null);
});
