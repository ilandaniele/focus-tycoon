-- Impultienda sales. The code itself is never stored: it is derived from the order with ORDER_CODE_SECRET.
CREATE TABLE store_orders (
  order_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  order_number INTEGER NOT NULL,
  email_hash TEXT NOT NULL,
  code_hash TEXT NOT NULL REFERENCES redeem_codes(code_hash),
  created_at INTEGER NOT NULL,
  PRIMARY KEY (order_id, product_id)
);
CREATE INDEX store_orders_lookup ON store_orders(order_number, email_hash);
