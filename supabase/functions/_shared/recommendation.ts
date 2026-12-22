// Une facture donne au plus une recommandation. Les moyennes du marché
// ne sont jamais des offres souscriptibles et ne déterminent pas le gain.
import type { BillLike, OfferOut } from "./comparison.ts";
import { avgMonthlyFirstYear, coversData, isRestrictedOffer, offerLabel, type MarketOffer, type UserData } from "./offers.ts";
import { boxLabel, electricityToOffer, type EnergyOfferRow } from "./search.ts";

type Bill = BillLike & {
  currency?: string;
  plan_name?: string | null;
  provider_raw_name?: string | null;
  engagement_end_date?: string | null;
  option_type?: string | null;
  confidence_overall?: number | null;
  confidence_amount?: number | null;
  extraction_notes?: string | null;
  raw_extraction?: {
    partial?: boolean;
    scan?: { conflicts?: string[] };
    provider?: { name?: string | null; raw_name?: string | null };
    contract?: { power_kva?: number | null; option_type?: string | null };
    consumption?: { energy_hp_kwh?: number | null; energy_hc_kwh?: number | null };
    line_items?: { label?: string }[];
  } | null;
};
type Quote = OfferOut & { annual_price: number; checked_at: string };
export type Decision = {
  reason: "cheaper_offer" | "keep" | "insufficient_bill_data" | "no_matching_offer" | "engaged" | "partial" | "check_bill";
  current?: number;
  offer?: Quote;
  savings?: number;
  baseline?: number;
};

const cents = (n: number) => Math.round(n * 100) / 100;
const positive = (n: unknown): n is number => typeof n === "number" && Number.isFinite(n) && n > 0;
const day = 86_400_000;

function fresh(date: string | undefined, now: number, days: number) {
  const age = now - Date.parse(date ?? "");
  return age >= 0 && age <= days * day;
}

const words = (s?: string | null) => (s ?? "").normalize("NFD").replace(/\p{M}/gu, "")
  .toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
const brand = (s?: string | null) => words(s).replace(/(?:\s+(?:france|sas|sasu|sa|sarl))+$/, "").replaceAll(" ", "");

/** Une variation de ponctuation ou un préfixe « offre » n’est pas un nouveau contrat. */
function eligible(b: Bill, provider: string, name: string) {
  const label = words(name);
  const key = brand(provider);
  if (!label || !key || isRestrictedOffer(name) ||
      /\b(reservee?s? (?:a|aux?)|sous conditions?|clients? (?:box|fibre|mobile)|avec abonnement|moins de \d+ ans)\b/.test(label)) return false;
  const extracted = b.raw_extraction?.provider;
  const sameBrand = [b.provider_raw_name, extracted?.name, extracted?.raw_name].some(p => brand(p) === key);
  if (!sameBrand) return true;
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

function choose(current: number, quotes: Quote[]): Decision {
  const offer = quotes.filter(o => positive(o.annual_price) && o.name.trim() &&
    o.url && /^https:\/\/[a-z0-9.-]+(?:[/?#]|$)/i.test(o.url))
    .sort((a, b) => a.annual_price - b.annual_price || a.name.localeCompare(b.name) ||
      (a.label ?? "").localeCompare(b.label ?? ""))[0];
  if (!offer) return { reason: "no_matching_offer", current };
  const savings = cents(current - offer.annual_price);
  const baseline = cents(offer.annual_price / 12);
  if (savings < 1) return { reason: "keep", current, baseline };
  return { reason: "cheaper_offer", current, savings, baseline, offer: { ...offer, monthly_price: baseline } };
}

function telecom(b: Bill, data: UserData, market: MarketOffer[], now: number): Decision {
  const mobile = b.category === "telecom_mobile";
  const price = b.subscription_monthly;
  if (!positive(price) || (mobile && data == null)) return { reason: "insufficient_bill_data" };
  const days = (Date.parse(b.period_end ?? "") - Date.parse(b.period_start ?? "")) / day;
  if (days >= 27 && days <= 32 && b.total_amount_incl_tax != null && price > b.total_amount_incl_tax + .01) {
    return { reason: "check_bill" };
  }
  const current = cents(price * 12);
  const items = b.raw_extraction?.line_items;
  const plan = [b.plan_name, ...(Array.isArray(items) ? items.map(l => l?.label) : [])].join(" ");
  // Ne pas substituer une box seule à une facture groupée box + mobile.
  if (!mobile && (/\b(forfait|ligne)\s+mobile\b|\+\s*(?:mobile|\d+\s*go)\b/i.test(plan))) {
    return { reason: "no_matching_offer" };
  }
  const tech = /\b(fibre|ftth|fiber)\b/i.test(plan) ? "fibre" : /\b[avx]dsl/i.test(plan) ? "adsl"
    : /\bbox\s*([45]g)\b/i.exec(plan)?.[1]?.toLowerCase();
  if (!mobile && !tech) return { reason: "insufficient_bill_data", current };
  const speed = mobile ? 0 : speedMbps(plan);
  const includesTV = /\b(tv|television|decodeur)\b/.test(words(plan).replace(/\bsans (tv|television|decodeur)\b/g, ""));
  const quotes: Quote[] = [];
  for (const o of market) {
    if (!fresh(o.checked_at, now, 7) || !positive(o.monthly_price) || !eligible(b, o.provider, o.name)) continue;
    const fee = o.setup_fee ?? 0;
    if (!Number.isFinite(fee) || fee < 0) continue;
    if (o.promo_months != null || o.price_after_promo != null) {
      if (!positive(o.promo_months) || !Number.isInteger(o.promo_months) || !positive(o.price_after_promo)) continue;
    }
    if (mobile) {
      if (!coversData(o, data) || (/\b5g\b/i.test(plan) && o.network !== "5G")) continue;
    } else {
      if (o.tech !== tech || (includesTV && !o.tv)) continue;
      if (speed > 0 && (!positive(o.speed_mbps) || o.speed_mbps < speed)) continue;
    }
    const annual = cents(12 * avgMonthlyFirstYear(o) + fee);
    const terms = mobile
      ? offerLabel(o) + (fee > 0 ? " · " + fee.toFixed(2).replace(".", ",") + " € de mise en service" : "")
      : boxLabel(o);
    const label = o.promo_months == null
      ? `${terms} · ${o.monthly_price.toFixed(2).replace(".", ",")} €/mois`
      : terms;
    quotes.push({
      name: o.provider, url: o.url, label,
      checked_at: o.checked_at!, annual_price: annual, monthly_price: cents(annual / 12), highlight: true,
    });
  }
  return choose(current, quotes);
}

export function electricityProfile(b: Bill) {
  const contract = b.raw_extraction?.contract;
  const kva = contract?.power_kva;
  const option = b.option_type ?? contract?.option_type;
  if (!positive(kva) || !Number.isInteger(kva) || (option !== "base" && option !== "heures_creuses")) return null;
  const days = (Date.parse(b.period_end ?? "") - Date.parse(b.period_start ?? "")) / day;
  if (!Number.isFinite(days) || days < 28 || !positive(b.total_amount_incl_tax) || !positive(b.energy_kwh)) return null;
  const hp = b.raw_extraction?.consumption?.energy_hp_kwh;
  const hc = b.raw_extraction?.consumption?.energy_hc_kwh;
  if (option === "heures_creuses" && (hp == null || hc == null || !Number.isFinite(hp + hc) ||
      hp < 0 || hc < 0 || Math.abs(hp + hc - b.energy_kwh) > 0.01)) return null;
  return { kva, option: option === "base" ? "base" : "hp_hc", factor: 365 / days,
    total: b.total_amount_incl_tax, kwh: b.energy_kwh, hp: hp ?? 0, hc: hc ?? 0 };
}

function electricity(b: Bill, rows: EnergyOfferRow[], now: number): Decision {
  const p = electricityProfile(b);
  if (!p) return { reason: "insufficient_bill_data" };
  const quotes: Quote[] = [];
  for (const row of rows) {
    if (row.kva !== p.kva || row.option !== p.option || !positive(row.sub_month) ||
        !fresh(row.surveyed_on, now, 45) || !eligible(b, row.provider, row.offer)) continue;
    let variable: number;
    if (row.option === "hp_hc") {
      if (!positive(row.kwh_hp) || !positive(row.kwh_hc)) continue;
      variable = p.hp * row.kwh_hp + p.hc * row.kwh_hc;
    } else {
      if (!positive(row.kwh_base)) continue;
      variable = p.kwh * row.kwh_base;
    }
    const annual = cents(12 * row.sub_month + variable * p.factor);
    quotes.push({ ...electricityToOffer({ row, annual }, 0), annual_price: annual, checked_at: row.surveyed_on });
  }
  return choose(cents(p.total * p.factor), quotes);
}

export function recommend(b: Bill, data: UserData, market: MarketOffer[], energy: EnergyOfferRow[], now = Date.now()): Decision {
  if (b.raw_extraction?.partial) return { reason: "partial" };
  if (b.raw_extraction?.scan?.conflicts?.length || (b.currency ?? "EUR").toUpperCase() !== "EUR" ||
      (b.confidence_overall ?? 1) < .5 || (b.confidence_amount ?? 1) < .6 ||
      /\b(vat_mismatch|bad_period|amount_outlier|energy_mismatch|page_conflict)\b/.test(b.extraction_notes ?? "")) return { reason: "check_bill" };
  if (b.engagement_end_date && b.engagement_end_date >= new Date(now).toISOString().slice(0, 10)) return { reason: "engaged" };
  if (b.category === "telecom_mobile" || b.category === "telecom_internet") return telecom(b, data, market, now);
  if (b.category === "electricite") return electricity(b, energy, now);
  return { reason: "no_matching_offer" };
}
