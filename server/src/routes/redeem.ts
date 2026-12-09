import { authenticate, hashToken, bearerToken } from "../auth";
import { hashCode, MAX_DEVICES_PER_CODE } from "../codes";
import type { Env } from "../env";
import { HttpError, json, readJson } from "../http";
import { redeemSchema } from "../schemas";

const LOOKUP_SQL = `SELECT product_id, revoked_at,
    (SELECT count(*) FROM code_redemptions WHERE code_hash = ?1) AS devices,
    EXISTS (SELECT 1 FROM code_redemptions WHERE code_hash = ?1 AND player_id = ?2) AS mine
  FROM redeem_codes WHERE code_hash = ?1`;

const CLAIM_SQL = `INSERT OR IGNORE INTO code_redemptions (code_hash, player_id, redeemed_at)
  SELECT ?1, ?2, ?3 WHERE (SELECT count(*) FROM code_redemptions WHERE code_hash = ?1) < ?4`;

const MARK_SQL = `UPDATE redeem_codes SET redeemed_by = ?2, redeemed_at = coalesce(redeemed_at, ?3)
  WHERE code_hash = ?1 AND EXISTS (SELECT 1 FROM code_redemptions WHERE code_hash = ?1 AND player_id = ?2)`;

const REVOKED_SQL = `SELECT c.product_id FROM code_redemptions r JOIN redeem_codes c ON c.code_hash = r.code_hash
  WHERE r.player_id = ? GROUP BY c.product_id HAVING min(c.revoked_at IS NOT NULL) = 1`;

type CodeRow = { product_id: string; revoked_at: number | null; devices: number; mine: number };

export async function redeemCode(request: Request, env: Env): Promise<Response> {
  const { success } = await env.REDEEM_LIMITER.limit({ key: await hashToken(bearerToken(request)) });
  if (!success) throw new HttpError(429, "rate_limited");
  const playerId = await authenticate(request, env.DB);
  const parsed = redeemSchema.safeParse(await readJson(request));
  if (!parsed.success) throw new HttpError(400, "invalid_body");
  const codeHash = await hashCode(parsed.data.code);
  const code = await env.DB.prepare(LOOKUP_SQL).bind(codeHash, playerId).first<CodeRow>();
  if (!code) throw new HttpError(404, "invalid_code");
  if (code.revoked_at !== null) throw new HttpError(410, "code_revoked");
  if (!code.mine && !(await claimDevice(env.DB, codeHash, playerId))) throw new HttpError(409, "code_used");
  return json({ product_id: code.product_id });
}

async function claimDevice(db: D1Database, codeHash: string, playerId: string): Promise<boolean> {
  const now = Date.now();
  const [claim] = await db.batch([
    db.prepare(CLAIM_SQL).bind(codeHash, playerId, now, MAX_DEVICES_PER_CODE),
    db.prepare(MARK_SQL).bind(codeHash, playerId, now),
  ]);
  return (claim.meta.changes ?? 0) > 0;
}

export async function revokedProducts(request: Request, env: Env): Promise<Response> {
  const playerId = await authenticate(request, env.DB);
  const { results } = await env.DB.prepare(REVOKED_SQL).bind(playerId).all<{ product_id: string }>();
  return json({ revoked: results.map((row) => row.product_id) });
}
