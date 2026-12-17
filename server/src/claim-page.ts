import { claimLanguage, claimTexts, type ClaimLanguage, type ClaimTexts } from "./claim-texts";

const HTML_HEADERS: Record<string, string> = {
  "Content-Type": "text/html; charset=utf-8",
  "Cache-Control": "no-store",
  "X-Content-Type-Options": "nosniff",
  "Referrer-Policy": "no-referrer",
  "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'",
  "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
};

export type ClaimedCode = { label: string; code: string };

const STYLE = `body{font-family:system-ui,sans-serif;background:#f4f1ea;color:#2b2b2b;margin:0;padding:24px}
main{max-width:420px;margin:0 auto;background:#fff;border-radius:16px;padding:24px}
h1{font-size:1.4rem;margin-top:0}label{display:block;margin:12px 0 4px;font-weight:600}
input{width:100%;box-sizing:border-box;padding:10px;font-size:1rem;border:1px solid #ccc;border-radius:8px}
button{margin-top:16px;width:100%;padding:12px;font-size:1rem;border:0;border-radius:8px;background:#3d7a4f;color:#fff}
.code{font-family:ui-monospace,monospace;font-size:1.3rem;letter-spacing:2px;background:#eef5ef;padding:12px;border-radius:8px;text-align:center}
.note{color:#666;font-size:.9rem}`;

function form(texts: ClaimTexts): string {
  return `<form method="POST" action="/claim">
<label for="email">${texts.email}</label><input id="email" name="email" type="email" required autocomplete="email">
<label for="order_number">${texts.orderNumber}</label><input id="order_number" name="order_number" required inputmode="numeric" placeholder="#1042">
<button type="submit">${texts.submit}</button></form>`;
}

function page(language: ClaimLanguage, body: string, status: number): Response {
  const { title } = claimTexts(language);
  const html = `<!doctype html><html lang="${language}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title}</title><style>${STYLE}</style></head><body><main><h1>${title}</h1>${body}</main></body></html>`;
  return new Response(html, { status, headers: HTML_HEADERS });
}

export function formPage(request: Request): Response {
  const language = claimLanguage(request);
  const texts = claimTexts(language);
  return page(language, `<p>${texts.intro}</p>${form(texts)}`, 200);
}

export function codesPage(request: Request, codes: ClaimedCode[]): Response {
  const language = claimLanguage(request);
  const items = codes.map(({ label, code }) => `<h2>${label}</h2><p class="code">${code}</p>`).join("");
  return page(language, `${items}<p>${claimTexts(language).howTo}</p>`, 200);
}

export function notFoundPage(request: Request): Response {
  const language = claimLanguage(request);
  const texts = claimTexts(language);
  return page(language, `<p class="note">${texts.notFound}</p>${form(texts)}`, 404);
}

export function invalidPage(request: Request): Response {
  const language = claimLanguage(request);
  const texts = claimTexts(language);
  return page(language, `<p class="note">${texts.invalid}</p>${form(texts)}`, 400);
}
