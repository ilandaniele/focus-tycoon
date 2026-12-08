import { writeFileSync } from "node:fs";
import { formatCode, generateCode, hashCode, REDEEMABLE_PRODUCTS } from "../src/codes.ts";

const MAX_CODES = 1000;
const [productId, countArg, sqlPath] = process.argv.slice(2);
const count = Number(countArg);

if (!REDEEMABLE_PRODUCTS.includes(productId as never) || !Number.isInteger(count) || count < 1 || count > MAX_CODES || !sqlPath) {
  console.error(`Usage: npm run codes -- <${REDEEMABLE_PRODUCTS.join("|")}> <1-${MAX_CODES}> <out.sql>`);
  process.exit(1);
}

const codes = new Set<string>();
while (codes.size < count) codes.add(generateCode());

const now = Date.now();
const rows = await Promise.all([...codes].map(async (code) => `('${await hashCode(code)}', '${productId}', ${now})`));
writeFileSync(sqlPath, `INSERT INTO redeem_codes (code_hash, product_id, created_at) VALUES\n${rows.join(",\n")};\n`);
for (const code of codes) console.log(formatCode(code));
