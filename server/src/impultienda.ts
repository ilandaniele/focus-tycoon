import { codeFromBytes } from "./codes";
import { sha256Hex } from "./hash";

export const PRODUCTS_BY_IMPULTIENDA_ID: Record<string, string> = {
  "420c03d3-ef38-4a24-8623-16ac05e40dc4": "premium",
  "4ccb0ecf-942d-4ec4-a4b0-845816dcdead": "focus_pro",
  "36b63bf6-12ec-4e38-81e1-5b3ae53fbeb4": "cosmetic_pack_night",
};

export const PRODUCT_LABELS: Record<string, string> = {
  premium: "Focus Tycoon Premium",
  focus_pro: "Focus Pro",
  cosmetic_pack_garden: "Pack Jardín",
  cosmetic_pack_night: "Pack Noche",
};

export const APPROVED_EVENT = "order.approved";
export const ABANDONED_EVENT = "order.abandoned";
export const REVOKING_EVENTS = ["order.refunded", "order.chargeback"];
export const TEST_ORDER_PREFIX = "TEST-";

const MAX_SIGNATURE_AGE_SECONDS = 300;
const encoder = new TextEncoder();

function hmacKey(secret: string, usage: "sign" | "verify"): Promise<CryptoKey> {
  return crypto.subtle.importKey("raw", encoder.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, [usage]);
}

function hexToBytes(hex: string): Uint8Array | null {
  if (!/^(?:[0-9a-f]{2})+$/i.test(hex)) return null;
  return Uint8Array.from(hex.match(/../g)!, (pair) => parseInt(pair, 16));
}

export async function validSignature(secret: string, timestamp: string, body: string, signature: string, nowSeconds: number): Promise<boolean> {
  if (!/^\d+$/.test(timestamp) || Math.abs(nowSeconds - Number(timestamp)) > MAX_SIGNATURE_AGE_SECONDS) return false;
  const signatureBytes = hexToBytes(signature);
  if (!signatureBytes) return false;
  return crypto.subtle.verify("HMAC", await hmacKey(secret, "verify"), signatureBytes, encoder.encode(`${timestamp}.${body}`));
}

export async function orderCode(secret: string, orderId: string, product: string): Promise<string> {
  const mac = await crypto.subtle.sign("HMAC", await hmacKey(secret, "sign"), encoder.encode(`${orderId}:${product}`));
  return codeFromBytes(new Uint8Array(mac));
}

export function emailHash(email: string): Promise<string> {
  return sha256Hex(email.trim().toLowerCase());
}
