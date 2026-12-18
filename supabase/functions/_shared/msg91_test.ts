import { assertEquals, assertMatch } from "jsr:@std/assert@1";
import { codeSmsRequest, newCode } from "./msg91.ts";

Deno.test("the code SMS goes to MSG91's Flow API with the template and the code as `otp`", async () => {
  const request = codeSmsRequest({ authKey: "key", templateId: "tmpl" }, "919876543210", "042517");
  assertEquals(request.url, "https://control.msg91.com/api/v5/flow");
  assertEquals(request.method, "POST");
  assertEquals(request.headers.get("authkey"), "key");
  assertEquals(await request.json(), {
    template_id: "tmpl", short_url: "0", recipients: [{ mobiles: "919876543210", otp: "042517" }],
  });
});

Deno.test("new codes are 6 digits, leading zeros kept, and vary", () => {
  const codes = new Set(Array.from({ length: 200 }, newCode));
  for (const code of codes) assertMatch(code, /^[0-9]{6}$/);
  assertEquals(codes.size > 190, true);
});
