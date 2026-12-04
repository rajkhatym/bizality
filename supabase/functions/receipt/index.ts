// Link fupi ya risiti kwa mteja: GET /functions/v1/receipt?t=<token>
// Inaelekeza (redirect) kwenye picha ya risiti kwa link ya muda (dakika 10).
import { createClient } from "jsr:@supabase/supabase-js@2";

Deno.serve(async (req) => {
  const token = new URL(req.url).searchParams.get("t") ?? "";
  if (!/^[0-9a-f]{18}$/.test(token)) return new Response("Link si sahihi", { status: 404 });

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: order } = await admin
    .from("orders")
    .select("receipt_path")
    .eq("receipt_token", token)
    .maybeSingle();
  if (!order?.receipt_path) return new Response("Risiti haipatikani", { status: 404 });

  const { data, error } = await admin.storage.from("receipts").createSignedUrl(order.receipt_path, 600);
  if (error || !data) return new Response("Imeshindwa kufungua risiti", { status: 500 });
  return Response.redirect(data.signedUrl, 302);
});
