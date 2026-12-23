// Offres équivalentes à une facture, chiffrées sur 12 mois. Une règle par
// catégorie, partagée par la réponse de l'ancienne app (recommendation.ts), le
// verdict (verdict.ts) et la surveillance. Logique pure, testée (quotes.test.ts).
import type { BillLike, OfferOut } from "./comparison.ts";
import { avgMonthlyFirstYear, coversData, isRestrictedOffer, offerLabel, type GasOffer, type MarketOffer, type UserData } from "./offers.ts";
import { boxLabel, electricityToOffer, gasToOffer, isSpecialEnergyOffer, searchGas, type EnergyOfferRow } from "./search.ts";

export type Bill = BillLike & {
  currency?: string | null;
  plan_name?: string | null;
  provider_raw_name?: string | null;
  engagement_end_date?: string | null;
  option_type?: string | null;
  confidence_overall?: number | null;
  confidence_amount?: number | null;
  extraction_notes?: string | null;
  raw_extraction?: {
    document_type?: string | null;
    partial?: boolean;
    scan?: { conflicts?: string[] };
    provider?: { name?: string | null; raw_name?: string | null };
    contract?: { power_kva?: number | null; option_type?: string | null; technology?: unknown; tv_included?: unknown };
    consumption?: { energy_hp_kwh?: number | null; energy_hc_kwh?: number | null; annual_kwh?: number | null };
    line_items?: { label?: string; amount?: number | null }[];
  } | null;
};

/** Ce que contient l'offre, pour dire ce qui change. data_go null = illimité. */
export interface QuoteDetail {
  plan: string;
  data_go?: number | null; network?: string | null;
  speed_mbps?: number | null; tech?: string | null; tv?: boolean; setup_fee?: number | null;
  commitment_months?: number; promo_months?: number | null; price_after_promo?: number | null;
  price_type?: string | null;
}
export type Quote = OfferOut & { annual_price: number; checked_at: string; detail: QuoteDetail };

/** techs null : toutes les technologies. */
export interface BoxNeed { techs: string[] | null; tv: boolean; speed: number }
/** Consommation électrique ramenée à 12 mois. */
export interface PowerUse { kva: number; option: "base" | "hp_hc"; kwh: number; hp: number; hc: number }

export const DAY = 86_400_000;
export const cents = (n: number) => Math.round(n * 100) / 100;
export const positive = (n: unknown): n is number => typeof n === "number" && Number.isFinite(n) && n > 0;

function fresh(date: string | undefined, now: number, days: number) {
  const age = now - Date.parse(date ?? "");
  return age >= 0 && age <= days * DAY;
}

const words = (s?: string | null) => (s ?? "").normalize("NFD").replace(/\p{M}/gu, "")
  .toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
const brand = (s?: string | null) => words(s).replace(/(?:\s+(?:france|sas|sasu|sa|sarl))+$/, "").replaceAll(" ", "");

/** L'offre vient-elle de la marque de la facture ? */
export function sameBrand(b: Bill, provider: string): boolean {
  const key = brand(provider);
  const read = b.raw_extraction?.provider;
  return key !== "" && [b.provider_raw_name, read?.name, read?.raw_name].some((p) => brand(p) === key);
}

/** Une variation de ponctuation ou un préfixe « offre » n’est pas un nouveau contrat. */
function eligible(b: Bill, provider: string, name: string) {
  const label = words(name);
  const key = brand(provider);
  if (!label || !key || isRestrictedOffer(name) ||
      /\b(reservee?s? (?:a|aux?)|sous conditions?|clients? (?:box|fibre|mobile)|avec abonnement|moins de \d+ ans)\b/.test(label)) return false;
  if (!sameBrand(b, provider)) return true;
  if (/\b(nouveaux? clients?|premiere souscription|nouvelle souscription)\b/.test(label)) return false;
  const planKey = (s: string) => {
    const text = s.replace(/^(?:offre|forfait|abonnement)\s+/, "").replaceAll(" ", "");
    return key.length > 1 && text.startsWith(key) ? text.slice(key.length) : text;
  };
  const current = planKey(words(b.plan_name));
  return current.length > 0 && current !== planKey(label);
}

/** Retient le débit publié dans la facture, sans confondre les Go et les Gb/s. */
function speedMbps(text: string) {
  let speed = 0;
  for (const match of text.matchAll(/(\d+(?:[\s\u202f]\d{3})*(?:[.,]\d+)?)\s*([gm])(?:bit|b)s?\s*(?:\/\s*s|ps)\b/gi)) {
    const value = Number(match[1].replace(/\s/g, "").replace(",", "."));
    speed = Math.max(speed, value * (match[2].toLowerCase() === "g" ? 1000 : 1));
  }
  return speed;
}

/** Nom du contrat et libellés des lignes : tout ce que la facture dit de l'offre. */
export function planText(b: Bill): string {
  const items = b.raw_extraction?.line_items;
  return [b.plan_name, ...(Array.isArray(items) ? items.map((l) => l?.label) : [])].join(" ");
}

/** Technologie écrite en toutes lettres sur la facture. */
export function writtenTech(text: string): string | null {
  return /\b(fibre|ftth|fiber)\b/i.test(text) ? "fibre" : /\b[avx]dsl/i.test(text) ? "adsl"
    : /\bbox\s*([45]g)\b/i.exec(text)?.[1]?.toLowerCase() ?? null;
}

const TV = "(?:tv|television|decodeur)";

const COMMON = new Set(["offre", "forfait", "abonnement", "serie", "speciale", "fibre", "ftth", "fiber", "adsl", "vdsl", "xdsl"]);

/** Nom d'une box sans la marque ni les mots communs : « Offre Livebox Classic Fibre » → « livebox classic ». */
function boxName(name: string | null | undefined, provider: string): string {
  const own = words(provider) + " ";
  const core = words(name).split(" ").filter((w) => !COMMON.has(w)).join(" ");
  return core.startsWith(own) ? core.slice(own.length) : core;
}

/** L'offre du même nom chez la même marque dans notre relevé, la plus précise. Null si plusieurs se contredisent. */
export function catalogueBox(b: Bill, market: MarketOffer[]): MarketOffer | null {
  const named = market.filter((o) => o.tech && sameBrand(b, o.provider)).map((o) => ({ o, name: boxName(o.name, o.provider) }));
  if (!named.length) return null;
  const plan = boxName(b.plan_name, named[0].o.provider);
  let same = named.filter((x) => x.name && x.name === plan);
  if (!same.length) {
    const inside = named.filter((x) => x.name && ` ${plan} `.includes(` ${x.name} `));
    const longest = Math.max(0, ...inside.map((x) => x.name.length));
    same = inside.filter((x) => x.name.length === longest);
  }
  return same.length && same.every((x) => !!x.o.tv === !!same[0].o.tv) ? same[0].o : null;
}

/**
 * TV comprise d'après notre relevé. Un « sans TV » d'aujourd'hui ne dit rien d'un contrat plus
 * ancien du même nom, sauf si la marque ne vend aucune box avec TV. Sinon null : on demande.
 */
function catalogueTv(b: Bill, market: MarketOffer[]): boolean | null {
  if (catalogueBox(b, market)?.tv) return true;
  const own = market.filter((o) => o.tech && sameBrand(b, o.provider));
  return own.length && own.every((o) => !o.tv) ? false : null;
}

/**
 * Offre déjà souscrite, ou promo de bienvenue de sa propre marque : pas un vrai changement
 * pour ce client. « Livebox Classic Fibre » et « Livebox Classic » sont le même contrat.
 */
export function ownContract(b: Bill, provider: string, name: string, promo = false): boolean {
  if (!sameBrand(b, provider)) return false;
  const plan = ` ${words(b.plan_name)} `, label = ` ${words(name)} `;
  return promo || (plan.trim() !== "" && (plan.includes(label) || label.includes(plan)));
}

export function boxFacts(b: Bill, market: MarketOffer[]): { tech: string | null; tv: boolean | null; speed: number; grouped: boolean } {
  const text = planText(b);
  const contract = b.raw_extraction?.contract;
  const read = contract?.technology;
  const flat = words(text);
  const withoutTv = new RegExp(`\\bsans (?:la )?${TV}\\b`, "g");
  // Un « non » de l'IA peut vouloir dire « pas écrit » : seul un « oui » compte.
  const tv = contract?.tv_included === true || new RegExp(`\\b${TV}\\b`).test(flat.replace(withoutTv, "")) ? true
    : flat.search(withoutTv) >= 0 ? false : catalogueTv(b, market);
  return {
    tech: writtenTech(text) ?? (typeof read === "string" && ["fibre", "adsl", "4g", "5g"].includes(read) ? read : null),
    tv,
    speed: speedMbps(text),
    grouped: /\b(forfait|ligne)\s+mobile\b|\+\s*(?:mobile|\d+\s*go)\b/i.test(text),
  };
}

function telecomQuotes(b: Bill, market: MarketOffer[], now: number, keep: (o: MarketOffer) => boolean, mobile: boolean): Quote[] {
  const quotes: Quote[] = [];
  for (const o of market) {
    if (!fresh(o.checked_at, now, 7) || !positive(o.monthly_price) || !eligible(b, o.provider, o.name)) continue;
    const fee = o.setup_fee ?? 0;
    if (!Number.isFinite(fee) || fee < 0) continue;
    if (o.promo_months != null || o.price_after_promo != null) {
      if (!positive(o.promo_months) || !Number.isInteger(o.promo_months) || !positive(o.price_after_promo)) continue;
    }
    if (!keep(o)) continue;
    const annual = cents(12 * avgMonthlyFirstYear(o) + fee);
    const terms = mobile
      ? offerLabel(o) + (fee > 0 ? " · " + fee.toFixed(2).replace(".", ",") + " € de mise en service" : "")
      : boxLabel(o);
    const label = o.promo_months == null
      ? `${terms} · ${o.monthly_price.toFixed(2).replace(".", ",")} €/mois`
      : terms;
    const detail: QuoteDetail = mobile
      ? { plan: o.name, data_go: o.data_go, network: o.network }
      : { plan: o.name, tech: o.tech ?? null, tv: o.tv === true, speed_mbps: o.speed_mbps ?? null };
    quotes.push({
      name: o.provider, url: o.url, label,
      checked_at: o.checked_at!, annual_price: annual, monthly_price: cents(annual / 12), highlight: true,
      detail: {
        ...detail, commitment_months: o.commitment_months, promo_months: o.promo_months,
        price_after_promo: o.price_after_promo, setup_fee: o.setup_fee ?? null,
      },
    });
  }
  return quotes;
}

/** Forfaits avec au moins autant de données, en 5G si la facture est en 5G. */
export function mobileQuotes(b: Bill, data: UserData, market: MarketOffer[], now: number): Quote[] {
  const needs5g = /\b5g\b/i.test(planText(b));
  return telecomQuotes(b, market, now, (o) => coversData(o, data) && !(needs5g && o.network !== "5G"), true);
}

export function boxQuotes(b: Bill, need: BoxNeed, market: MarketOffer[], now: number): Quote[] {
  return telecomQuotes(b, market, now, (o) =>
    !!o.tech && (need.techs == null || need.techs.includes(o.tech)) && !(need.tv && !o.tv) &&
    !(need.speed > 0 && (!positive(o.speed_mbps) || o.speed_mbps < need.speed)), false);
}

/** Offres du dernier relevé officiel, à la même puissance et la même option. */
export function electricityQuotes(b: Bill, use: PowerUse, rows: EnergyOfferRow[], now: number): Quote[] {
  const quotes: Quote[] = [];
  for (const row of rows) {
    if (row.kva !== use.kva || row.option !== use.option || !positive(row.sub_month) || isSpecialEnergyOffer(row.offer) ||
        !fresh(row.surveyed_on, now, 45) || !eligible(b, row.provider, row.offer)) continue;
    let variable: number;
    if (row.option === "hp_hc") {
      if (!positive(row.kwh_hp) || !positive(row.kwh_hc)) continue;
      variable = use.hp * row.kwh_hp + use.hc * row.kwh_hc;
    } else {
      if (!positive(row.kwh_base)) continue;
      variable = use.kwh * row.kwh_base;
    }
    const annual = cents(12 * row.sub_month + variable);
    quotes.push({
      ...electricityToOffer({ row, annual }, 0), annual_price: annual, monthly_price: cents(annual / 12),
      checked_at: row.surveyed_on, detail: { plan: row.offer },
    });
  }
  return quotes;
}

/** Offres de gaz relevées depuis moins de 7 jours, dans la tranche de cette consommation. */
export function gasQuotes(b: Bill, kwh: number, rows: GasOffer[], now: number): Quote[] {
  if (!positive(kwh)) return [];
  const usable = rows.filter((r) => fresh(r.checked_at, now, 7) && positive(r.sub_year) && positive(r.kwh_price) &&
    !isSpecialEnergyOffer(r.offer) && eligible(b, r.provider, r.offer));
  return searchGas(usable, kwh).map(({ row }) => {
    const annual = cents(row.sub_year + kwh * row.kwh_price);
    return {
      ...gasToOffer({ row, annual }), annual_price: annual, monthly_price: cents(annual / 12), checked_at: row.checked_at!,
      detail: { plan: row.offer, price_type: row.price_type },
    };
  });
}

/** Offres souscriptibles (lien https), de la moins chère à la plus chère sur 12 mois. */
export function rank(quotes: Quote[]): Quote[] {
  return quotes.filter((o) => positive(o.annual_price) && o.name.trim() && o.url && /^https:\/\/[a-z0-9.-]+(?:[/?#]|$)/i.test(o.url))
    .sort((a, b) => a.annual_price - b.annual_price || a.name.localeCompare(b.name) || (a.label ?? "").localeCompare(b.label ?? ""));
}
