import { assertEquals, assertThrows } from "jsr:@std/assert@1";
import { buildReceiptMessage, normalizePhone } from "./sms.ts";

Deno.test("normalizePhone", () => {
  assertEquals(normalizePhone("0712 345 678"), "255712345678");
  assertEquals(normalizePhone("+255712345678"), "255712345678");
  assertEquals(normalizePhone("00255712345678"), "255712345678");
  assertEquals(normalizePhone("712345678"), "255712345678");
  assertEquals(normalizePhone("0722000111", "254"), "254722000111");
  assertThrows(() => normalizePhone("12345"));
});

Deno.test("buildReceiptMessage", () => {
  const m = buildReceiptMessage({
    customerName: "Rehema Ally",
    orderId: 42,
    transporter: "Shabiby",
    trackingNo: "TK9",
    link: "https://x.supabase.co/functions/v1/receipt?t=abc",
    businessName: "Bizality",
  });
  assertEquals(
    m,
    "Habari Rehema, mzigo wako (Order #42) umetumwa kupitia Shabiby. Namba ya mzigo: TK9. " +
      "Risiti: https://x.supabase.co/functions/v1/receipt?t=abc - Bizality",
  );
});
