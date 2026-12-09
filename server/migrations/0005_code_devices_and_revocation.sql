-- A purchased code works on a few devices so buyers can recover access on a new phone or browser.
-- Rows outlive deleted players (player_id becomes NULL) so deleting data never frees a device slot.
ALTER TABLE redeem_codes ADD COLUMN revoked_at INTEGER;

CREATE TABLE code_redemptions (
  code_hash TEXT NOT NULL REFERENCES redeem_codes(code_hash),
  player_id TEXT REFERENCES players(id) ON DELETE SET NULL,
  redeemed_at INTEGER NOT NULL
);
CREATE UNIQUE INDEX code_redemptions_code_player ON code_redemptions(code_hash, player_id);
CREATE INDEX code_redemptions_player ON code_redemptions(player_id);

INSERT INTO code_redemptions (code_hash, player_id, redeemed_at)
  SELECT code_hash, redeemed_by, redeemed_at FROM redeem_codes WHERE redeemed_at IS NOT NULL;
