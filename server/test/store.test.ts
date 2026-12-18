import { env, SELF } from "cloudflare:test";
import { afterEach, describe, expect, it, vi } from "vitest";

const BASE = "https://api.test";
const ACCESS = "420c03d3-ef38-4a24-8623-16ac05e40dc4";
const FOCUS_PRO = "4ccb0ecf-942d-4ec4-a4b0-845816dcdead";
const PDF_GUIDES = "674a0ab7-462b-4347-b95b-680bde61f3fd";

let counter = 0;

function nextIp(): string {
  counter += 1;
  return `10.9.${Math.floor(counter / 250)}.${counter % 250}`;
}

function nextOrder(): { order_id: string; order_number: number } {
  counter += 1;
  return { order_id: crypto.randomUUID(), order_number: 5000 + counter };
}

function payload(event: string, order: { order_id: string; order_number: number }, productIds: string[], extra = {}) {
  return {
    id: crypto.randomUUID(),
    event,
    created_at: new Date().toISOString(),
    data: {
      ...order,
      status: "approved",
      customer: { email: "Buyer@Example.com", name: "Ana" },
      items: productIds.map((product_id, index) => ({ product_id, name: "x", price: 1, quantity: 1, type: index ? "upsell" : "main" })),
      ...extra,
    },
  };
}

async function signature(secret: string, timestamp: string, body: string): Promise<string> {
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const mac = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(`${timestamp}.${body}`));
  return [...new Uint8Array(mac)].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

async function webhook(body: unknown, options: { secret?: string; age?: number } = {}): Promise<Response> {
  const text = JSON.stringify(body);
  const timestamp = String(Math.floor(Date.now() / 1000) - (options.age ?? 0));
  return SELF.fetch(`${BASE}/v1/webhooks/impultienda`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "CF-Connecting-IP": nextIp(),
      "X-Impultienda-Timestamp": timestamp,
      "X-Impultienda-Signature": await signature(options.secret ?? env.IMPULTIENDA_WEBHOOK_SECRET, timestamp, text),
    },
    body: text,
  });
}

function claim(email: string, orderNumber: string): Promise<Response> {
  return SELF.fetch(`${BASE}/claim`, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded", "CF-Connecting-IP": nextIp() },
    body: new URLSearchParams({ email, order_number: orderNumber }).toString(),
  });
}

function codesIn(html: string): string[] {
  return [...html.matchAll(/[0-9A-Z]{4}-[0-9A-Z]{4}-[0-9A-Z]{4}/g)].map((match) => match[0]);
}

async function signup(): Promise<string> {
  const response = await SELF.fetch(`${BASE}/v1/players`, { method: "POST", headers: { "CF-Connecting-IP": nextIp() } });
  return ((await response.json()) as { token: string }).token;
}

function redeem(token: string, code: string): Promise<Response> {
  return SELF.fetch(`${BASE}/v1/redeem`, {
    method: "POST",
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json", "CF-Connecting-IP": nextIp() },
    body: JSON.stringify({ code }),
  });
}

describe("POST /v1/webhooks/impultienda", () => {
  it("rejects a bad signature", async () => {
    const response = await webhook(payload("order.approved", nextOrder(), [ACCESS]), { secret: "wrong" });
    expect(response.status).toBe(401);
  });

  it("rejects a stale timestamp", async () => {
    const response = await webhook(payload("order.approved", nextOrder(), [ACCESS]), { age: 600 });
    expect(response.status).toBe(401);
  });

  it("issues one redeemable code per mapped product and skips unmapped ones", async () => {
    const order = nextOrder();
    expect((await webhook(payload("order.approved", order, [ACCESS, FOCUS_PRO, PDF_GUIDES]))).status).toBe(200);
    const html = await (await claim(" buyer@example.com ", `#${order.order_number}`)).text();
    const codes = codesIn(html);
    expect(codes).toHaveLength(2);
    const token = await signup();
    const products = await Promise.all(codes.map(async (code) => ((await (await redeem(token, code)).json()) as { product_id: string }).product_id));
    expect(products.sort()).toEqual(["focus_pro", "premium"]);
  });

  it("is idempotent on retries", async () => {
    const order = nextOrder();
    const body = payload("order.approved", order, [ACCESS]);
    expect((await webhook(body)).status).toBe(200);
    expect((await webhook(body)).status).toBe(200);
    expect(codesIn(await (await claim("buyer@example.com", String(order.order_number))).text())).toHaveLength(1);
  });

  it("stores nothing for test deliveries", async () => {
    const order = { order_id: `TEST-${crypto.randomUUID()}`, order_number: 1 };
    expect((await webhook({ ...payload("order.approved", order, [ACCESS]), test: true })).status).toBe(200);
    const row = await env.DB.prepare("SELECT count(*) AS n FROM store_orders WHERE order_id = ?").bind(order.order_id).first();
    expect(row).toEqual({ n: 0 });
  });

  it("revokes the codes of a refunded order", async () => {
    const order = nextOrder();
    await webhook(payload("order.approved", order, [ACCESS]));
    const [code] = codesIn(await (await claim("buyer@example.com", String(order.order_number))).text());
    expect((await webhook(payload("order.refunded", order, [ACCESS]))).status).toBe(200);
    expect((await redeem(await signup(), code)).status).toBe(410);
    expect(codesIn(await (await claim("buyer@example.com", String(order.order_number))).text())).toHaveLength(0);
  });
});

describe("abandoned carts", () => {
  afterEach(() => vi.restoreAllMocks());

  function mockBrevo(status: number) {
    return vi.spyOn(globalThis, "fetch").mockResolvedValue(new Response(null, { status }));
  }

  it.each([["UY", "es"], ["DE", "de"], ["AT", "de"], ["US", "en"]])("saves the mail language of a buyer from %s as %s", async (buyer_country, language) => {
    const brevo = mockBrevo(204);
    const response = await webhook(payload("order.abandoned", nextOrder(), [ACCESS], { buyer_country }));
    expect(await response.json()).toEqual({ ok: true, language_saved: true });
    expect(brevo).toHaveBeenCalledOnce();
    expect(JSON.parse(brevo.mock.calls[0][1]?.body as string)).toEqual({
      email: "buyer@example.com",
      attributes: { CHECKOUT_LANGUAGE: language },
      updateEnabled: true,
    });
  });

  it.each([["lang-es", "es"], ["lang-de", "de"], ["lang-fr", "en"], ["lang-en", "en"]])("uses the link tag %s when the country is missing", async (utm_term, language) => {
    const brevo = mockBrevo(204);
    await webhook(payload("order.abandoned", nextOrder(), [ACCESS], { buyer_country: null, tracking: { utm_term } }));
    expect(JSON.parse(brevo.mock.calls[0][1]?.body as string).attributes).toEqual({ CHECKOUT_LANGUAGE: language });
  });

  it("prefers the country over the link tag and ignores campaign terms", async () => {
    const brevo = mockBrevo(204);
    await webhook(payload("order.abandoned", nextOrder(), [ACCESS], { buyer_country: "DE", tracking: { utm_term: "lang-es" } }));
    await webhook(payload("order.abandoned", nextOrder(), [ACCESS], { buyer_country: null, tracking: { utm_term: "focus app" } }));
    expect(brevo).toHaveBeenCalledOnce();
    expect(JSON.parse(brevo.mock.calls[0][1]?.body as string).attributes).toEqual({ CHECKOUT_LANGUAGE: "de" });
  });

  it("accepts the signature of the separate cart endpoint", async () => {
    mockBrevo(204);
    const body = payload("order.abandoned", nextOrder(), [ACCESS], { buyer_country: "UY" });
    expect((await webhook(body, { secret: "test-cart-webhook-secret" })).status).toBe(200);
  });

  it("ignores carts from other stores and carts without a country", async () => {
    const brevo = mockBrevo(204);
    await webhook(payload("order.abandoned", nextOrder(), [crypto.randomUUID()], { buyer_country: "UY" }));
    await webhook(payload("order.abandoned", nextOrder(), [ACCESS], { buyer_country: null }));
    expect(brevo).not.toHaveBeenCalled();
  });

  it("answers 502 when Brevo fails so Impultienda retries", async () => {
    mockBrevo(500);
    expect((await webhook(payload("order.abandoned", nextOrder(), [ACCESS], { buyer_country: "UY" }))).status).toBe(502);
  });
});

describe("/claim", () => {
  it("serves the form", async () => {
    const response = await SELF.fetch(`${BASE}/claim`, { headers: { "CF-Connecting-IP": nextIp() } });
    expect(response.status).toBe(200);
    expect(response.headers.get("Content-Type")).toContain("text/html");
    expect(await response.text()).toContain('name="order_number"');
  });

  it.each([
    ["de-DE,de;q=0.9,en;q=0.8", "de", "Bestellnummer"],
    ["es-AR", "es", "Número de orden"],
    ["fr", "fr", "Numéro de commande"],
    ["ja,pt;q=0.5", "en", "Order number"],
  ])("serves the form for Accept-Language %s in %s", async (acceptLanguage, language, label) => {
    const response = await SELF.fetch(`${BASE}/claim`, {
      headers: { "CF-Connecting-IP": nextIp(), "Accept-Language": acceptLanguage },
    });
    const html = await response.text();
    expect(html).toContain(`<html lang="${language}">`);
    expect(html).toContain(label);
  });

  it("shows no code when the email does not match the order", async () => {
    const order = nextOrder();
    await webhook(payload("order.approved", order, [ACCESS]));
    const response = await claim("someone@else.com", String(order.order_number));
    expect(response.status).toBe(404);
    expect(codesIn(await response.text())).toHaveLength(0);
  });

  it("rejects malformed input", async () => {
    expect((await claim("not-an-email", "abc")).status).toBe(400);
  });
});
