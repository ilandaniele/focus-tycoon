import { sha256Hex } from "./hash.ts";

export const REDEEMABLE_PRODUCTS = [
  "premium",
  "cosmetic_pack_garden",
  "cosmetic_pack_night",
  "cosmetic_pack_winter",
  "focus_pro",
  "acceso_total",
  "coleccion_estaciones",
  "tester",
] as const;
export const CODE_LENGTH = 12;
export const MAX_DEVICES_PER_CODE = 3;
export const CODE_PATTERN = /^[0-9A-HJKMNP-TV-Z]{12}$/;

const ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
const GROUP_SIZE = 4;

export function generateCode(): string {
  return codeFromBytes(crypto.getRandomValues(new Uint8Array(CODE_LENGTH)));
}

export function codeFromBytes(bytes: Uint8Array): string {
  return [...bytes.subarray(0, CODE_LENGTH)].map((byte) => ALPHABET[byte % ALPHABET.length]).join("");
}

export function normalizeCode(raw: string): string {
  return raw.toUpperCase().replace(/[\s-]/g, "").replaceAll("O", "0").replace(/[IL]/g, "1");
}

export function formatCode(code: string): string {
  return code.match(new RegExp(`.{1,${GROUP_SIZE}}`, "g"))?.join("-") ?? code;
}

export function hashCode(code: string): Promise<string> {
  return sha256Hex(normalizeCode(code));
}
