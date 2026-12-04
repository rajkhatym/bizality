// Vitu vya SMS visivyotegemea mtandao (vinajaribiwa na sms_test.ts).

/** Inabadilisha 0712..., +255712..., 255 712 ... kuwa 255712... */
export function normalizePhone(raw: string, countryCode = "255"): string {
  let digits = raw.replace(/[^\d+]/g, "");
  if (digits.startsWith("+")) digits = digits.slice(1);
  else if (digits.startsWith("00")) digits = digits.slice(2);
  else if (digits.startsWith("0")) digits = countryCode + digits.slice(1);
  else if (digits.length === 9) digits = countryCode + digits;
  if (!/^\d{11,15}$/.test(digits)) {
    throw new Error(`Namba ya simu si sahihi: ${raw}`);
  }
  return digits;
}

export interface ReceiptMessageInput {
  customerName: string;
  orderId: number;
  transporter?: string | null;
  trackingNo?: string | null;
  link: string;
  businessName?: string;
}

export function buildReceiptMessage(i: ReceiptMessageInput): string {
  const first = i.customerName.trim().split(/\s+/)[0] || "Mteja";
  const via = i.transporter ? ` kupitia ${i.transporter}` : "";
  const track = i.trackingNo ? ` Namba ya mzigo: ${i.trackingNo}.` : "";
  const from = i.businessName ? ` - ${i.businessName}` : "";
  return `Habari ${first}, mzigo wako (Order #${i.orderId}) umetumwa${via}.${track} ` +
    `Risiti: ${i.link}${from}`;
}

export interface SmsResult {
  ok: boolean;
  error?: string;
}

type Env = (key: string) => string | undefined;

export async function sendSms(to: string, message: string, env: Env): Promise<SmsResult> {
  const provider = (env("SMS_PROVIDER") ?? "africastalking").toLowerCase();
  if (provider === "africastalking") return sendAfricasTalking(to, message, env);
  if (provider === "beem") return sendBeem(to, message, env);
  return { ok: false, error: `SMS_PROVIDER haijulikani: ${provider}` };
}

async function sendAfricasTalking(to: string, message: string, env: Env): Promise<SmsResult> {
  const username = env("AT_USERNAME");
  const apiKey = env("AT_API_KEY");
  if (!username || !apiKey) return { ok: false, error: "AT_USERNAME/AT_API_KEY hazijawekwa" };
  const host = username === "sandbox" ? "api.sandbox.africastalking.com" : "api.africastalking.com";
  const form = new URLSearchParams({ username, to: `+${to}`, message });
  const from = env("SMS_SENDER_ID");
  if (from) form.set("from", from);
  const res = await fetch(`https://${host}/version1/messaging`, {
    method: "POST",
    headers: {
      apiKey,
      Accept: "application/json",
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: form,
  });
  const text = await res.text();
  if (!res.ok) return { ok: false, error: `Africa's Talking ${res.status}: ${text.slice(0, 300)}` };
  try {
    const status = JSON.parse(text)?.SMSMessageData?.Recipients?.[0]?.status;
    return status === "Success" ? { ok: true } : { ok: false, error: `Africa's Talking: ${status ?? text.slice(0, 300)}` };
  } catch {
    return { ok: false, error: `Africa's Talking: jibu lisiloeleweka ${text.slice(0, 300)}` };
  }
}

async function sendBeem(to: string, message: string, env: Env): Promise<SmsResult> {
  const key = env("BEEM_API_KEY");
  const secret = env("BEEM_SECRET_KEY");
  const source = env("SMS_SENDER_ID") ?? "INFO";
  if (!key || !secret) return { ok: false, error: "BEEM_API_KEY/BEEM_SECRET_KEY hazijawekwa" };
  const res = await fetch("https://apisms.beem.africa/v1/send", {
    method: "POST",
    headers: {
      Authorization: `Basic ${btoa(`${key}:${secret}`)}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      source_addr: source,
      encoding: 0,
      schedule_time: "",
      message,
      recipients: [{ recipient_id: 1, dest_addr: to }],
    }),
  });
  const text = await res.text();
  if (!res.ok) return { ok: false, error: `Beem ${res.status}: ${text.slice(0, 300)}` };
  try {
    return JSON.parse(text)?.successful ? { ok: true } : { ok: false, error: `Beem: ${text.slice(0, 300)}` };
  } catch {
    return { ok: false, error: `Beem: jibu lisiloeleweka ${text.slice(0, 300)}` };
  }
}
