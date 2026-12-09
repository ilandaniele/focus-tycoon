import { readFileSync, writeFileSync } from "node:fs";
import { CODE_PATTERN, hashCode, normalizeCode } from "../src/codes.ts";

const [codesPath, sqlPath] = process.argv.slice(2);

if (!codesPath || !sqlPath) {
  console.error("Usage: npm run revoke -- <codes.txt, one code per line> <out.sql>");
  process.exit(1);
}

const codes = readFileSync(codesPath, "utf8").split(/\r?\n/).map(normalizeCode).filter(Boolean);
const invalid = codes.filter((code) => !CODE_PATTERN.test(code));
if (invalid.length > 0) {
  console.error(`${invalid.length} line(s) are not valid codes`);
  process.exit(1);
}

const hashes = await Promise.all(codes.map(async (code) => `'${await hashCode(code)}'`));
writeFileSync(sqlPath, `UPDATE redeem_codes SET revoked_at = ${Date.now()} WHERE code_hash IN (${hashes.join(", ")});\n`);
console.log(`${codes.length} code(s) ready to revoke`);
