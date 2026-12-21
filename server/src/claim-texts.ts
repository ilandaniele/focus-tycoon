export type ClaimTexts = {
  title: string;
  intro: string;
  email: string;
  orderNumber: string;
  submit: string;
  howTo: string;
  notFound: string;
  invalid: string;
};

const TEXTS = {
  en: {
    title: "Your Focus Tycoon code",
    intro: "Enter the email you used for your purchase and the order number from your purchase email.",
    email: "Purchase email",
    orderNumber: "Order number",
    submit: "Show my code",
    howTo: "In the game, open Profile and tap “Redeem access”. Each code works on up to 3 devices.",
    notFound: "We found no codes for that email and order number. If your payment was just confirmed, wait a minute and try again.",
    invalid: "Check the email and the order number.",
  },
  es: {
    title: "Tu código de Focus Tycoon",
    intro: "Escribe el email con el que compraste y el número de orden que figura en el mail de compra.",
    email: "Email de la compra",
    orderNumber: "Número de orden",
    submit: "Ver mi código",
    howTo: "En el juego, abre Perfil y toca «Canjear acceso». Cada código sirve en hasta 3 dispositivos.",
    notFound: "No encontramos códigos para ese email y número de orden. Si el pago se acaba de confirmar, espera un minuto y vuelve a intentarlo.",
    invalid: "Revisa el email y el número de orden.",
  },
  de: {
    title: "Dein Focus-Tycoon-Code",
    intro: "Gib die E-Mail-Adresse deines Kaufs und die Bestellnummer aus deiner Kaufbestätigung ein.",
    email: "E-Mail-Adresse des Kaufs",
    orderNumber: "Bestellnummer",
    submit: "Code anzeigen",
    howTo: "Öffne im Spiel dein Profil und tippe auf „Zugang einlösen“. Jeder Code funktioniert auf bis zu 3 Geräten.",
    notFound: "Wir haben keinen Code zu dieser E-Mail-Adresse und Bestellnummer gefunden. Wenn deine Zahlung gerade erst bestätigt wurde, warte eine Minute und versuch es noch mal.",
    invalid: "Prüf die E-Mail-Adresse und die Bestellnummer.",
  },
  fr: {
    title: "Ton code Focus Tycoon",
    intro: "Saisis l’e-mail utilisé pour ton achat et le numéro de commande indiqué dans l’e-mail de confirmation.",
    email: "E-mail de l’achat",
    orderNumber: "Numéro de commande",
    submit: "Voir mon code",
    howTo: "Dans le jeu, ouvre Profil et touche « Activer un accès ». Chaque code fonctionne sur 3 appareils maximum.",
    notFound: "Aucun code trouvé pour cet e-mail et ce numéro de commande. Si le paiement vient d’être confirmé, attends une minute et réessaie.",
    invalid: "Vérifie l’e-mail et le numéro de commande.",
  },
} satisfies Record<string, ClaimTexts>;

export type ClaimLanguage = keyof typeof TEXTS;

const DEFAULT_LANGUAGE: ClaimLanguage = "en";

export function claimLanguage(request: Request): ClaimLanguage {
  const accepted = (request.headers.get("Accept-Language") ?? "")
    .split(",")
    .map((entry) => entry.trim().slice(0, 2).toLowerCase());
  return accepted.find((language): language is ClaimLanguage => Object.hasOwn(TEXTS, language)) ?? DEFAULT_LANGUAGE;
}

export function claimTexts(language: ClaimLanguage): ClaimTexts {
  return TEXTS[language];
}
