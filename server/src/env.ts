export interface Env {
  DB: D1Database;
  SIGNUP_LIMITER: RateLimit;
  SYNC_LIMITER: RateLimit;
  IP_LIMITER: RateLimit;
  FEEDBACK_LIMITER: RateLimit;
  REDEEM_LIMITER: RateLimit;
  CLAIM_LIMITER: RateLimit;
  ALLOWED_ORIGINS: string;
  IMPULTIENDA_WEBHOOK_SECRET: string;
  IMPULTIENDA_CART_WEBHOOK_SECRET?: string;
  ORDER_CODE_SECRET: string;
  BREVO_API_KEY?: string;
}
