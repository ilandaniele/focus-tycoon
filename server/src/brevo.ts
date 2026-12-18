import { HttpError } from "./http";

const CONTACTS_URL = "https://api.brevo.com/v3/contacts";
const TIMEOUT_MS = 5000;
const LANGUAGE_ATTRIBUTE = "CHECKOUT_LANGUAGE";
const BROWSER_LANGUAGE_TAG = /^lang-([a-z]{2,3})$/;

const SPANISH_SPEAKING_COUNTRIES = new Set([
  "AR", "BO", "CL", "CO", "CR", "CU", "DO", "EC", "ES", "GQ", "GT", "HN", "MX", "NI", "PA", "PE", "PR", "PY", "SV", "UY", "VE",
]);

const GERMAN_SPEAKING_COUNTRIES = new Set(["AT", "CH", "DE", "LI", "LU"]);

export type MailLanguage = "de" | "en" | "es";

export function mailLanguageByCountry(buyerCountry: string): MailLanguage {
  const country = buyerCountry.toUpperCase();
  if (SPANISH_SPEAKING_COUNTRIES.has(country)) return "es";
  return GERMAN_SPEAKING_COUNTRIES.has(country) ? "de" : "en";
}

export function mailLanguageByLinkTag(linkTag: string): MailLanguage | null {
  const browserLanguage = BROWSER_LANGUAGE_TAG.exec(linkTag)?.[1];
  if (!browserLanguage) return null;
  if (browserLanguage === "es" || browserLanguage === "de") return browserLanguage;
  return "en";
}

export async function saveContactLanguage(apiKey: string, email: string, language: MailLanguage): Promise<void> {
  const response = await fetch(CONTACTS_URL, {
    method: "POST",
    headers: { "api-key": apiKey, "Content-Type": "application/json", Accept: "application/json" },
    body: JSON.stringify({ email, attributes: { [LANGUAGE_ATTRIBUTE]: language }, updateEnabled: true }),
    signal: AbortSignal.timeout(TIMEOUT_MS),
  }).catch(() => null);
  if (!response?.ok) {
    console.error("brevo_contact_failed", response?.status ?? "unreachable");
    throw new HttpError(502, "mail_provider_failed");
  }
}
