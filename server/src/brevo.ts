import { HttpError } from "./http";

const CONTACTS_URL = "https://api.brevo.com/v3/contacts";
const TIMEOUT_MS = 5000;
const LANGUAGE_ATTRIBUTE = "CHECKOUT_LANGUAGE";

const SPANISH_SPEAKING_COUNTRIES = new Set([
  "AR", "BO", "CL", "CO", "CR", "CU", "DO", "EC", "ES", "GQ", "GT", "HN", "MX", "NI", "PA", "PE", "PR", "PY", "SV", "UY", "VE",
]);

export type MailLanguage = "de" | "es";

export function mailLanguage(buyerCountry: string): MailLanguage {
  return SPANISH_SPEAKING_COUNTRIES.has(buyerCountry.toUpperCase()) ? "es" : "de";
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
