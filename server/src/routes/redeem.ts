import { authenticate, hashToken, bearerToken } from "../auth";
import { hashCode } from "../codes";
import type { Env } from "../env";
import { HttpError, json, readJson } from "../http";
import { redeemSchema } from "../schemas";

const REDEEM_SQL = `UPDATE redeem_codes SET redeemed_by = ?1, redeemed_at = coalesce(redeemed_at, ?2)
  WHERE code_hash = ?3 AND (redeemed_at IS NULL OR redeemed_by = ?1)
  RETURNING product_id`;

export async function redeemCode(request: Request, env: Env): Promise<Response> {
  const { success } = await env.REDEEM_LIMITER.limit({ key: await hashToken(bearerToken(request)) });
  if (!success) throw new HttpError(429, "rate_limited");
  const playerId = await authenticate(request, env.DB);
  const parsed = redeemSchema.safeParse(await readJson(request));
  if (!parsed.success) throw new HttpError(400, "invalid_body");
  const codeHash = await hashCode(parsed.data.code);
  const redeemed = await env.DB.prepare(REDEEM_SQL).bind(playerId, Date.now(), codeHash).first<{ product_id: string }>();
  if (redeemed) return json({ product_id: redeemed.product_id });
  const exists = await env.DB.prepare("SELECT 1 FROM redeem_codes WHERE code_hash = ?").bind(codeHash).first();
  throw new HttpError(exists ? 409 : 404, exists ? "code_used" : "invalid_code");
}
