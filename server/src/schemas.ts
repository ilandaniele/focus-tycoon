import { z } from "zod";
import { CODE_PATTERN, normalizeCode } from "./codes";

export const MAX_BATCH = 100;
const MAX_DELTA = 1_000_000;

const delta = z.number().int().min(-MAX_DELTA).max(MAX_DELTA);

export const transactionSchema = z.strictObject({
  idem_key: z.string().min(1).max(128),
  delta_coins: delta,
  delta_nature: delta,
  delta_xp: z.number().int().min(0).max(MAX_DELTA),
  reason: z.string().min(1).max(32),
  client_at: z.iso.datetime({ precision: 0 }),
});

export const pushSchema = z.strictObject({
  transactions: z.array(transactionSchema).min(1).max(MAX_BATCH),
});

export type Transaction = z.infer<typeof transactionSchema>;

export const FEEDBACK_CATEGORIES = ["bug", "idea", "other"] as const;
export const MAX_FEEDBACK_CHARS = 1000;

export const feedbackSchema = z.strictObject({
  category: z.enum(FEEDBACK_CATEGORIES),
  message: z.string().trim().min(1).max(MAX_FEEDBACK_CHARS),
  app_version: z.string().min(1).max(32),
  platform: z.string().min(1).max(16),
});

const MAX_RAW_CODE_CHARS = 32;

export const redeemSchema = z.strictObject({
  code: z.string().max(MAX_RAW_CODE_CHARS).transform(normalizeCode).pipe(z.string().regex(CODE_PATTERN)),
});

export const MAX_EMAIL_CHARS = 254;

const email = z.string().trim().toLowerCase().max(MAX_EMAIL_CHARS).pipe(z.email());

export const claimSchema = z.strictObject({
  email,
  order_number: z.string().trim().transform((raw) => raw.replace(/^#/, "")).pipe(z.string().regex(/^\d{1,12}$/)).transform(Number),
});

export const impultiendaEventSchema = z.object({
  event: z.string().max(64),
  test: z.boolean().optional(),
  data: z.object({
    order_id: z.string().min(1).max(128),
    order_number: z.number().int().nonnegative(),
    customer: z.object({ email }),
    buyer_country: z.string().max(8).nullish(),
    tracking: z.object({ utm_term: z.string().max(2000).nullish() }).nullish(),
    items: z.array(z.object({ product_id: z.string().max(128) })).max(50),
  }),
});
