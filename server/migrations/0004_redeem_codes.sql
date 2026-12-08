-- Codes sold outside the app stores (Impultienda, gifts). Only the SHA-256 of the code is stored.
-- A redeemed code stays used after its player is deleted: redeemed_at marks it, redeemed_by is cleared.
CREATE TABLE redeem_codes (
  code_hash TEXT PRIMARY KEY,
  product_id TEXT NOT NULL CHECK (length(product_id) BETWEEN 1 AND 64),
  created_at INTEGER NOT NULL,
  redeemed_by TEXT REFERENCES players(id) ON DELETE SET NULL,
  redeemed_at INTEGER
);
