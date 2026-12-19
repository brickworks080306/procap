import { assertEquals } from "jsr:@std/assert@1";
import { cell, columnsOf, csvLine } from "./csv.ts";

Deno.test("plain values are written as they are", () => {
  assertEquals(csvLine(["Asha", 12, true, null]), "Asha,12,true,\r\n");
});

Deno.test("commas, quotes and new lines are quoted", () => {
  assertEquals(cell('Jaipur, "Pink City"'), '"Jaipur, ""Pink City"""');
  assertEquals(cell("two\nlines"), '"two\nlines"');
});

Deno.test("text a spreadsheet would run as a formula stays text", () => {
  assertEquals(cell("=HYPERLINK(\"x\")"), '"\'=HYPERLINK(""x"")"');
  assertEquals(cell("+91 98111"), "'+91 98111");
  assertEquals(cell("@ravi"), "'@ravi");
  assertEquals(cell(-5), "-5");
});

Deno.test("contact columns are left out unless the export includes them", () => {
  const row = { name: "Asha", phone: null, email: null, owner_phone: null, city: "jaipur" };
  assertEquals(columnsOf(row, false), ["name", "city"]);
  assertEquals(columnsOf(row, true), ["name", "phone", "email", "owner_phone", "city"]);
});
