import { mailLanguageByCountry, mailLanguageByLinkTag, saveContactLanguage, type MailLanguage } from "../brevo";
import { codesPage, formPage, invalidPage, notFoundPage } from "../claim-page";
import { formatCode, hashCode } from "../codes";
import type { Env } from "../env";
import { clientIp, HttpError, json, parseJson, readText } from "../http";
import {
  ABANDONED_EVENT,
  APPROVED_EVENT,
  emailHash,
  orderCode,
  PRODUCT_LABELS,
  PRODUCTS_BY_IMPULTIENDA_ID,
  REVOKING_EVENTS,
  TEST_ORDER_PREFIX,
  validSignature,
} from "../impultienda";
import { claimSchema, impultiendaEventSchema } from "../schemas";

type ImpultiendaEvent = ReturnType<typeof impultiendaEventSchema.parse>;

const INSERT_CODE_SQL = "INSERT OR IGNORE INTO redeem_codes (code_hash, product_id, created_at) VALUES (?, ?, ?)";

const INSERT_ORDER_SQL = `INSERT OR IGNORE INTO store_orders (order_id, product_id, order_number, email_hash, code_hash, created_at)
  VALUES (?, ?, ?, ?, ?, ?)`;

const REVOKE_SQL = `UPDATE redeem_codes SET revoked_at = coalesce(revoked_at, ?2)
  WHERE code_hash IN (SELECT code_hash FROM store_orders WHERE order_id = ?1)`;

const CLAIM_SQL = `SELECT o.order_id, o.product_id FROM store_orders o JOIN redeem_codes c ON c.code_hash = o.code_hash
  WHERE o.order_number = ? AND o.email_hash = ? AND c.revoked_at IS NULL ORDER BY o.product_id`;

export async function impultiendaWebhook(request: Request, env: Env): Promise<Response> {
  const body = await readText(request);
  if (!(await isSignedByImpultienda(request, env, body))) throw new HttpError(401, "invalid_signature");
  const parsed = impultiendaEventSchema.safeParse(parseJson(body));
  if (!parsed.success) throw new HttpError(400, "invalid_body");
  const event = parsed.data;
  if (event.test || event.data.order_id.startsWith(TEST_ORDER_PREFIX)) return json({ ok: true, test: true });
  if (event.event === APPROVED_EVENT) return json({ ok: true, issued: await issueCodes(env, event) });
  if (REVOKING_EVENTS.includes(event.event)) {
    await env.DB.prepare(REVOKE_SQL).bind(event.data.order_id, Date.now()).run();
    return json({ ok: true });
  }
  if (event.event === ABANDONED_EVENT) return json({ ok: true, language_saved: await saveCartLanguage(env, event) });
  return json({ ok: true, ignored: event.event });
}

async function isSignedByImpultienda(request: Request, env: Env, body: string): Promise<boolean> {
  const timestamp = request.headers.get("X-Impultienda-Timestamp") ?? "";
  const signature = request.headers.get("X-Impultienda-Signature") ?? "";
  const nowSeconds = Math.floor(Date.now() / 1000);
  const secrets = [env.IMPULTIENDA_WEBHOOK_SECRET, env.IMPULTIENDA_CART_WEBHOOK_SECRET].filter((secret) => secret !== undefined);
  const checks = await Promise.all(secrets.map((secret) => validSignature(secret, timestamp, body, signature, nowSeconds)));
  return checks.includes(true);
}

async function saveCartLanguage(env: Env, event: ImpultiendaEvent): Promise<boolean> {
  const { customer, items } = event.data;
  const isOurStore = items.some((item) => item.product_id in PRODUCTS_BY_IMPULTIENDA_ID);
  const language = cartLanguage(event);
  if (!env.BREVO_API_KEY || !language || !isOurStore) return false;
  await saveContactLanguage(env.BREVO_API_KEY, customer.email, language);
  return true;
}

function cartLanguage(event: ImpultiendaEvent): MailLanguage | null {
  const { buyer_country, tracking } = event.data;
  if (buyer_country) return mailLanguageByCountry(buyer_country);
  return mailLanguageByLinkTag(tracking?.utm_term ?? "");
}

async function issueCodes(env: Env, event: ImpultiendaEvent): Promise<number> {
  const { order_id, order_number, customer, items } = event.data;
  const products = [...new Set(items.map((item) => PRODUCTS_BY_IMPULTIENDA_ID[item.product_id]).filter(Boolean))];
  if (products.length === 0) return 0;
  const now = Date.now();
  const buyer = await emailHash(customer.email);
  const statements = await Promise.all(
    products.map(async (product) => {
      const codeHash = await hashCode(await orderCode(env.ORDER_CODE_SECRET, order_id, product));
      return [
        env.DB.prepare(INSERT_CODE_SQL).bind(codeHash, product, now),
        env.DB.prepare(INSERT_ORDER_SQL).bind(order_id, product, order_number, buyer, codeHash, now),
      ];
    }),
  );
  await env.DB.batch(statements.flat());
  return products.length;
}

export async function claimForm(request: Request): Promise<Response> {
  return formPage(request);
}

export async function claimCodes(request: Request, env: Env): Promise<Response> {
  const { success } = await env.CLAIM_LIMITER.limit({ key: clientIp(request) });
  if (!success) throw new HttpError(429, "rate_limited");
  const form = new URLSearchParams(await readText(request));
  const parsed = claimSchema.safeParse({ email: form.get("email") ?? "", order_number: form.get("order_number") ?? "" });
  if (!parsed.success) return invalidPage(request);
  const { results } = await env.DB.prepare(CLAIM_SQL)
    .bind(parsed.data.order_number, await emailHash(parsed.data.email))
    .all<{ order_id: string; product_id: string }>();
  if (results.length === 0) return notFoundPage(request);
  const codes = await Promise.all(
    results.map(async (row) => ({
      label: PRODUCT_LABELS[row.product_id] ?? row.product_id,
      code: formatCode(await orderCode(env.ORDER_CODE_SECRET, row.order_id, row.product_id)),
    })),
  );
  return codesPage(request, codes);
}
