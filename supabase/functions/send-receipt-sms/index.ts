// Inatuma SMS kwa mteja yenye link ya risiti ya mzigo.
// Inaitwa na app (mtumiaji wa shipping/admin) baada ya mark_shipped.
// Body: { "order_id": 123 }
import { createClient } from "jsr:@supabase/supabase-js@2";
import { buildReceiptMessage, normalizePhone, sendSms } from "../_shared/sms.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Tumia POST" }, 405);

  const url = Deno.env.get("SUPABASE_URL")!;
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  // Nani anaita?
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  const { data: auth, error: authErr } = await admin.auth.getUser(jwt);
  if (authErr || !auth.user) return json({ error: "Haujaingia" }, 401);
  const { data: me } = await admin.from("profiles").select("role").eq("id", auth.user.id).single();
  if (!me || !["admin", "shipping"].includes(me.role)) {
    return json({ error: "Huna ruhusa ya kutuma risiti" }, 403);
  }

  let orderId: number;
  try {
    orderId = Number((await req.json()).order_id);
  } catch {
    return json({ error: "Body lazima iwe JSON yenye order_id" }, 400);
  }
  if (!Number.isInteger(orderId)) return json({ error: "order_id si sahihi" }, 400);

  const { data: order, error } = await admin.from("orders").select("*").eq("id", orderId).single();
  if (error || !order) return json({ error: "Order haipo" }, 404);
  if (order.status !== "shipped" || !order.receipt_token) {
    return json({ error: "Order bado haijatumwa (hakuna risiti)" }, 409);
  }

  // Idempotency: "chukua" order kwa hali ya "sending" kwa hatua moja ya atomiki.
  // Ombi la pili (double tap, retry) haliwezi kuchukua, kwa hiyo SMS
  // haitumwi (wala kulipiwa) mara mbili.
  if (order.sms_status === "sent") return json({ ok: true, already_sent: true });
  const { data: claimed } = await admin.from("orders")
    .update({ sms_status: "sending" })
    .eq("id", orderId)
    .in("sms_status", ["pending", "failed"])
    .select("id");
  if (!claimed || claimed.length === 0) {
    return json({ error: "SMS ya order hii inatumwa tayari" }, 409);
  }

  const base = Deno.env.get("RECEIPT_LINK_BASE") ?? `${url}/functions/v1/receipt`;
  const link = `${base}?t=${order.receipt_token}`;

  let result: { ok: boolean; error?: string };
  try {
    const to = normalizePhone(order.customer_phone, Deno.env.get("DEFAULT_COUNTRY_CODE") ?? "255");
    const message = buildReceiptMessage({
      customerName: order.customer_name,
      orderId: order.id,
      transporter: order.transporter,
      trackingNo: order.tracking_no,
      link,
      businessName: Deno.env.get("BUSINESS_NAME") ?? undefined,
    });
    result = await sendSms(to, message, (k) => Deno.env.get(k));
  } catch (e) {
    result = { ok: false, error: e instanceof Error ? e.message : String(e) };
  }

  await admin.from("orders").update({
    sms_status: result.ok ? "sent" : "failed",
    sms_error: result.ok ? null : result.error,
    sms_sent_at: result.ok ? new Date().toISOString() : order.sms_sent_at,
  }).eq("id", orderId);
  await admin.from("order_events").insert({
    order_id: orderId,
    user_id: auth.user.id,
    kind: result.ok ? "sms_sent" : "sms_failed",
    note: result.ok ? `SMS ya risiti imetumwa kwa ${order.customer_phone}` : `SMS imeshindwa: ${result.error}`,
  });

  return result.ok ? json({ ok: true }) : json({ ok: false, error: result.error }, 502);
});
