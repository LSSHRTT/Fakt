// ============ Vraies offres du marché (forfaits mobiles d'abord) ============
// Les offres sont relevées chaque semaine sur les pages officielles des opérateurs
// (workflow « Offres mobiles »), extraites par l'IA, puis VALIDÉES ici : une offre
// n'est gardée que si son prix figure tel quel sur la page lue (pas d'invention).
// Logique pure, testée (offers.test.ts).

export interface MarketOffer {
  provider: string;
  name: string;
  monthly_price: number;          // prix affiché (promo comprise)
  promo_months: number | null;    // durée de la promo, null si prix fixe
  price_after_promo: number | null;
  data_go: number | null;         // null = illimité
  network: "4G" | "5G" | null;
  commitment_months: number;      // 0 = sans engagement
  url: string;
  checked_at?: string;
  // Box internet uniquement
  speed_mbps?: number | null;     // débit descendant max
  tech?: BoxTech | null;
  tv?: boolean | null;
  setup_fee?: number | null;      // frais de mise en service
}

export type BoxTech = "fibre" | "adsl" | "4g" | "5g";

/** Réponse brute de l'IA pour une page (forme attendue, non fiable). */
export interface RawOffer {
  name?: unknown; monthly_price?: unknown; promo_months?: unknown; price_after_promo?: unknown;
  data_go?: unknown; unlimited_data?: unknown; network?: unknown; commitment_months?: unknown;
  phone_included?: unknown; requires_other_subscription?: unknown;
  speed?: unknown; speed_unit?: unknown; tech?: unknown; tv_included?: unknown; setup_fee?: unknown;
}

const num = (v: unknown): number | null => {
  if (typeof v === "number" && Number.isFinite(v)) return v;
  if (typeof v === "string") {
    const n = Number(v.replace(",", ".").replace(/[^\d.]/g, ""));
    return v.trim() && Number.isFinite(n) ? n : null;
  }
  return null;
};

/** Les écritures d'un prix telles qu'un site peut les afficher : 7,99 / 7.99 / 7€99 / 7 €99 ; 10 / 10,00 / 10€. */
export function priceAppears(price: number, text: string): boolean {
  const t = text.replace(/ | /g, " ");
  const euros = Math.floor(price + 1e-9);
  const cents = Math.round((price - euros) * 100);
  const cc = String(cents).padStart(2, "0");
  const forms = cents === 0
    ? [`${euros}`]
    : [`${euros},${cc}`, `${euros}.${cc}`, `${euros}\\s*€\\s*${cc}`, `${euros}\\s*€\\s*,\\s*${cc}`];
  return forms.some((f) => {
    // le nombre ne doit pas être collé à d'autres chiffres (19,99 ne valide pas 9,99)
    const re = new RegExp(`(^|[^\\d,.])${f.replace(/\./g, "\\.")}(?![\\d])`);
    if (!re.test(t)) return false;
    // prix « rond » : on exige un € ou « /mois » juste après pour ne pas confondre avec « 10 Go »
    if (cents === 0) return new RegExp(`(^|[^\\d,.])${euros}(,00)?\\s*(€|euros?)(?!\\s*\\d{2}(?!\\d|\\s*(Mo|Go|To|GB|MB)\\b))`, "i").test(t);
    return true;
  });
}

/** Le volume de données apparaît-il sur la page (30 Go, 30Go, 30 GO) ? */
export function dataAppears(go: number, text: string): boolean {
  return new RegExp(`(^|[^\\d])${go}\\s*(Go|GO|Gb|GB)\\b`).test(text);
}

/**
 * Valide une offre extraite par l'IA. Renvoie null si l'offre est douteuse :
 * prix absent de la page, prix hors bornes, téléphone inclus, offre réservée
 * aux abonnés d'un autre service (non comparable), volume introuvable.
 */
/** Offres réservées à une partie du public (âge, étudiants, clients d'une box…) : pas comparables. */
export function isRestrictedOffer(name: string): boolean {
  if (/\+\s*(?:pure\s+)?(?:fibre|box)\b/i.test(name)) return true; // forfait vendu avec la box de la marque
  return /(^|\D)18\s*[-_à]\s*2[4-9](?!\d)|moins de 2\d\s*ans|\bjeunes?\b|[ée]tudiant|client\s+box|abonn[ée]s?\s+(box|freebox|internet)|internet client|\bsenior/i.test(name);
}

export function validateOffer(raw: RawOffer, provider: string, url: string, pageText: string): MarketOffer | null {
  const name = typeof raw.name === "string" ? raw.name.trim().slice(0, 80) : "";
  const price = num(raw.monthly_price);
  if (!name || price == null || price < 1 || price > 80) return null;
  if (raw.phone_included === true || raw.requires_other_subscription === true) return null;
  if (isRestrictedOffer(name)) return null;
  if (!priceAppears(price, pageText)) return null;

  const after = num(raw.price_after_promo);
  const promo = num(raw.promo_months);
  if (!completePrice(raw, price, after, promo, pageText, 120)) return null;

  const unlimited = raw.unlimited_data === true || /illimit/i.test(String(raw.data_go ?? ""));
  let data = unlimited ? null : num(raw.data_go);
  if (unlimited && !/illimit/i.test(pageText)) return null; // « illimité » doit être écrit sur la page
  if (!unlimited) {
    if (data == null || data <= 0 || data > 5000) return null;
    if (!dataAppears(data, pageText)) return null;
  }
  const net = String(raw.network ?? "").toUpperCase();
  const commitment = Math.max(0, Math.min(24, Math.round(num(raw.commitment_months) ?? 0)));
  return {
    provider, name, monthly_price: price, promo_months: promo, price_after_promo: after,
    data_go: data, network: net.includes("5G") ? "5G" : net.includes("4G") ? "4G" : null,
    commitment_months: commitment, url,
  };
}

/**
 * Valide une offre box extraite par l'IA : prix (et prix après promo, frais de mise en
 * service) retrouvés tels quels sur la page, technologie connue, pas d'offre groupée
 * avec un forfait mobile ni réservée à une partie du public.
 */
export function validateBoxOffer(raw: RawOffer, provider: string, url: string, pageText: string): MarketOffer | null {
  const name = typeof raw.name === "string" ? raw.name.trim().slice(0, 80) : "";
  const price = num(raw.monthly_price);
  if (!name || price == null || price < 8 || price > 90) return null;
  if (raw.requires_other_subscription === true || raw.phone_included === true) return null;
  if (isRestrictedOffer(name)) return null;
  // Box + forfait mobile vendus ensemble (« Livebox Lite + 130Go 5G+ ») : pas comparable.
  if (/\+\s*(forfait|mobile|\d+\s*go)/i.test(name)) return null;
  if (!priceAppears(price, pageText)) return null;

  const after = num(raw.price_after_promo);
  const promo = num(raw.promo_months);
  if (!completePrice(raw, price, after, promo, pageText, 150)) return null;

  const t = String(raw.tech ?? "").toLowerCase();
  const tech: BoxTech | null = /fib/.test(t) ? "fibre" : /adsl|vdsl|cuivre/.test(t) ? "adsl" : /5g/.test(t) ? "5g" : /4g/.test(t) ? "4g" : null;
  if (!tech) return null;

  let speed = num(raw.speed);
  if (speed != null && /g/i.test(String(raw.speed_unit ?? ""))) speed = speed * 1000;
  if (speed != null && (speed < 1 || speed > 10000)) speed = null;

  const fee = num(raw.setup_fee);
  if (fee != null && (fee < 0 || fee > 150 || (fee > 0 && !priceAppears(fee, pageText)))) return null;

  const commitment = Math.max(0, Math.min(24, Math.round(num(raw.commitment_months) ?? 0)));
  return {
    provider, name, monthly_price: price, promo_months: promo, price_after_promo: after,
    data_go: null, network: null, commitment_months: commitment, url,
    speed_mbps: speed != null ? Math.round(speed) : null, tech, tv: raw.tv_included === true, setup_fee: fee,
  };
}

// Ne jamais transformer une promotion mal lue en tarif valable douze mois.
function completePrice(raw: RawOffer, price: number, after: number | null, months: number | null,
    text: string, maximum: number): boolean {
  if (raw.price_after_promo == null && raw.promo_months == null) return true;
  return after != null && after > price && after <= maximum && priceAppears(after, text)
    && months != null && Number.isInteger(months) && months >= 1 && months <= 36;
}

/** Coût réel moyen par mois la 1re année pour une box : promo, prix ensuite et frais de mise en service. */
export function boxMonthlyFirstYear(o: MarketOffer): number {
  return avgMonthlyFirstYear(o) + (o.setup_fee ?? 0) / 12;
}

/** Coût moyen par mois sur les 12 premiers mois (promo puis prix normal). */
export function avgMonthlyFirstYear(o: Pick<MarketOffer, "monthly_price" | "promo_months" | "price_after_promo">): number {
  if (o.price_after_promo == null || o.promo_months == null) return o.monthly_price;
  const m = Math.min(12, o.promo_months);
  return (o.monthly_price * m + o.price_after_promo * (12 - m)) / 12;
}

/** Volume de données du forfait actuel : nombre de Go, "illimité", ou inconnu (null). */
export type UserData = number | "unlimited" | null;

/** Données du forfait actuel à partir de la facture (Go, drapeau illimité, nom du forfait). */
export function userDataFromBill(b: { data_go?: unknown; data_unlimited?: unknown; plan_name?: unknown }): UserData {
  if (b.data_unlimited === true) return "unlimited";
  const go = b.data_go != null ? Number(b.data_go) : NaN;
  if (Number.isFinite(go) && go > 0) return go;
  // Repli sur le nom du forfait : « Tout illimité », « Data illimitée », « Go illimités »…
  // (« Appels illimités 100 Go » n'est PAS illimité en données.)
  const plan = String(b.plan_name ?? "");
  if (/(tout|go|data|internet)\s+illimit|illimit\w*\s+(en\s+)?(go|data|internet)/i.test(plan)) return "unlimited";
  return null;
}

/**
 * Données suffisantes pour l'usage de l'utilisateur. Une offre illimitée couvre tout ;
 * un forfait actuel illimité n'est couvert QUE par une offre illimitée.
 */
export function coversData(o: Pick<MarketOffer, "data_go">, user: UserData): boolean {
  if (user === "unlimited") return o.data_go == null;
  if (user == null || user <= 0) return true;
  return o.data_go == null || o.data_go >= user;
}

/**
 * Offres équivalentes les moins chères : au moins autant de données que le forfait
 * actuel, triées par coût réel sur un an, une seule offre par opérateur (la moins chère).
 */
export function cheapestEquivalent(offers: MarketOffer[], userGo: UserData, max = 5): MarketOffer[] {
  const best = new Map<string, MarketOffer>();
  for (const o of offers.filter((o) => coversData(o, userGo) && !isRestrictedOffer(o.name))) {
    const cur = best.get(o.provider);
    if (!cur || avgMonthlyFirstYear(o) < avgMonthlyFirstYear(cur)) best.set(o.provider, o);
  }
  return [...best.values()]
    .sort((a, b) => avgMonthlyFirstYear(a) - avgMonthlyFirstYear(b)
      || (b.data_go ?? 1e9) - (a.data_go ?? 1e9) || a.provider.localeCompare(b.provider))
    .slice(0, max);
}

const eur = (n: number) => `${n.toFixed(2).replace(".", ",")} €`;

/** Libellé affiché sous le nom de l'opérateur. */
export function offerLabel(o: MarketOffer): string {
  const parts = [o.data_go == null ? "Data illimitée" : `${o.data_go} Go`];
  if (o.network) parts.push(o.network);
  parts.push(o.commitment_months ? `engagement ${o.commitment_months} mois` : "sans engagement");
  if (o.price_after_promo != null && o.promo_months != null) {
    parts.push(`${eur(o.monthly_price)} pendant ${o.promo_months} mois, puis ${eur(o.price_after_promo)}`);
  }
  return `${o.name} · ${parts.join(" · ")}`;
}

/**
 * Garde seulement les lignes utiles d'une page (prix, Go, durées) avec un peu de
 * contexte, pour tenir dans les petites limites de jetons de l'IA.
 */
/**
 * Remet d'un seul tenant les prix affichés « en exposant » sur plusieurs lignes :
 * « 17\n€49 » ou « 17 €49 » → « 17,49 € » (sinon l'IA lit 17 € au lieu de 17,49 €).
 * « 2€ 50 Mo » n'est pas touché (50 est un volume, pas des centimes).
 */
export function normalizePrices(text: string): string {
  return text.replace(/ | /g, " ")
    .replace(/(\d{1,3})[ \t]*\n?[ \t]*€[ \t]*\n?[ \t]*(\d{2})(?!\d|\s*(Mo|Go|To|GB|MB)\b)/gi, "$1,$2 €");
}

export function trimPageText(text: string, maxChars = 9000): string {
  const lines = normalizePrices(text).split(/\n+/).map((l) => l.trim()).filter(Boolean);
  const keep = new Set<number>();
  lines.forEach((l, i) => {
    if (/(\d\s*(Go|GO)\b|€|\/mois|engagement|illimit|5G|4G|[GM]b(it)?\/s|fibre|adsl|mise en service|\bTV\b)/i.test(l)) {
      for (let k = i - 2; k <= i + 2; k++) if (k >= 0 && k < lines.length) keep.add(k);
    }
  });
  const out: string[] = [];
  let len = 0;
  for (const i of [...keep].sort((a, b) => a - b)) {
    const l = lines[i].slice(0, 200);
    if (len + l.length + 1 > maxChars) break;
    out.push(l); len += l.length + 1;
  }
  return out.join("\n");
}

// ───────────────────────────── Gaz ─────────────────────────────

/** Une tranche de consommation d'une offre de gaz (prix TTC, zone 1 ou première zone de la grille). */
export interface GasOffer {
  provider: string; offer: string; min_kwh: number; max_kwh: number | null;
  sub_year: number; kwh_price: number; price_type: string | null; url: string;
  checked_at?: string;
}

export interface RawGas {
  offer?: unknown; min_kwh?: unknown; max_kwh?: unknown; subscription_ttc?: unknown; subscription_period?: unknown;
  kwh_price_ttc?: unknown; kwh_unit?: unknown; price_type?: unknown;
}

/** Un nombre décimal apparaît-il tel quel (0,1788 / 0.1788 / 0,17880) ? */
export function decimalAppears(n: number, text: string): boolean {
  const t = text.replace(/[  ]/g, " ");
  for (const k of [2, 3, 4, 5]) {
    const f = n.toFixed(k);
    if (Number(f) !== Number(n.toFixed(5))) continue;     // cette écriture arrondirait le nombre
    for (const form of [f, f.replace(".", ",")]) {
      const re = new RegExp(`(^|[^\\d,.])${form.replace(".", "\\.")}(?!\\d)`);
      if (re.test(t)) return true;
    }
  }
  return false;
}

/**
 * Valide une tranche d'offre de gaz extraite par l'IA : abonnement et prix du kWh retrouvés tels
 * quels dans la grille (le kWh peut être écrit en euros ou en centimes), valeurs plausibles.
 * L'abonnement est ramené à l'année.
 */
export function validateGasOffer(raw: RawGas, provider: string, url: string, text: string): GasOffer | null {
  const offer = typeof raw.offer === "string" ? raw.offer.trim().slice(0, 80) : "";
  const sub = num(raw.subscription_ttc);
  let kwh = num(raw.kwh_price_ttc);
  if (!offer || sub == null || kwh == null || sub <= 0) return null;
  const cents = /c/i.test(String(raw.kwh_unit ?? "")) || kwh > 2;
  if (!decimalAppears(kwh, text)) return null;
  if (cents) kwh = kwh / 100;
  if (kwh < 0.05 || kwh > 0.5) return null;
  if (!decimalAppears(sub, text)) return null;
  const yearly = /an|year/i.test(String(raw.subscription_period ?? "")) ? sub : sub * 12;
  if (yearly < 30 || yearly > 700) return null;
  const min = Math.max(0, Math.round(num(raw.min_kwh) ?? 0));
  const maxRaw = num(raw.max_kwh);
  const max = maxRaw != null && maxRaw > min ? Math.round(maxRaw) : null;
  const t = String(raw.price_type ?? "").toLowerCase();
  return {
    provider, offer, min_kwh: min, max_kwh: max, sub_year: Math.round(yearly * 100) / 100, kwh_price: Math.round(kwh * 1e5) / 1e5,
    price_type: /fix/.test(t) ? "fixe" : /index|variable|repère|repere/.test(t) ? "indexé" : null, url,
  };
}

/** Garde les lignes utiles d'une grille de gaz (zones, tranches, abonnement, prix). */
export function trimGasText(text: string, maxChars = 8000): string {
  const all = text.replace(/[  ]/g, " ").split(/\n+/).map((l) => l.replace(/\s{3,}/g, "  ").trim()).filter(Boolean);
  // Grilles mixtes électricité + gaz (TotalEnergies) : on commence à la partie gaz. Une grille de gaz seule
  // reste entière : son tableau peut précéder la première phrase qui parle du prix du gaz (Ohm, Plenitude).
  const first = all.findIndex((l) => /gaz/i.test(l) && /(abonnement|kwh|zone|tarif|prix)/i.test(l));
  const mixed = first > 0 && all.slice(0, first).some((l) => /[ée]lectricit[ée]|kva/i.test(l));
  const lines = mixed ? all.slice(Math.max(0, first - 2)) : all;
  const keep = new Set<number>();
  lines.forEach((l, i) => {
    if (/(gaz|zone\s*(1|a)\b|abonnement|kwh|tranche|consommation|cuisson|chauffage|offre|TTC|\d[,.]\d{4})/i.test(l)) {
      for (let k = i - 1; k <= i + 1; k++) if (k >= 0 && k < lines.length) keep.add(k);
    }
  });
  const out: string[] = [];
  let len = 0;
  for (const i of [...keep].sort((a, b) => a - b)) {
    const l = lines[i].slice(0, 240);
    if (len + l.length + 1 > maxChars) break;
    out.push(l); len += l.length + 1;
  }
  return out.join("\n");
}
