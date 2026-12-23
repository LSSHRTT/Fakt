// Une facture donne au plus une recommandation. Les moyennes du marché
// ne sont jamais des offres souscriptibles et ne déterminent pas le gain.
// Réponse des apps 1.2 et antérieures : les plus récentes lisent verdict.ts.
import type { OfferOut } from "./comparison.ts";
import type { MarketOffer, UserData } from "./offers.ts";
import {
  type Bill, boxFacts, boxQuotes, cents, DAY, electricityQuotes, mobileQuotes, planText, positive, type Quote, rank, writtenTech,
} from "./quotes.ts";
import type { EnergyOfferRow } from "./search.ts";

export type Decision = {
  reason: "cheaper_offer" | "keep" | "insufficient_bill_data" | "no_matching_offer" | "engaged" | "partial" | "check_bill";
  current?: number;
  offer?: OfferOut & { annual_price: number; checked_at: string };
  savings?: number;
  baseline?: number;
};

function choose(current: number, quotes: Quote[]): Decision {
  const best = rank(quotes)[0];
  if (!best) return { reason: "no_matching_offer", current };
  const { detail: _, ...offer } = best;
  const savings = cents(current - offer.annual_price);
  const baseline = cents(offer.annual_price / 12);
  if (savings < 1) return { reason: "keep", current, baseline };
  return { reason: "cheaper_offer", current, savings, baseline, offer: { ...offer, monthly_price: baseline } };
}

function telecom(b: Bill, data: UserData, market: MarketOffer[], now: number): Decision {
  const mobile = b.category === "telecom_mobile";
  const price = b.subscription_monthly;
  if (!positive(price) || (mobile && data == null)) return { reason: "insufficient_bill_data" };
  const days = (Date.parse(b.period_end ?? "") - Date.parse(b.period_start ?? "")) / DAY;
  if (days >= 27 && days <= 32 && b.total_amount_incl_tax != null && price > b.total_amount_incl_tax + .01) {
    return { reason: "check_bill" };
  }
  const current = cents(price * 12);
  if (mobile) return choose(current, mobileQuotes(b, data, market, now));
  const { tv, speed, grouped } = boxFacts(b, market);
  // Ne pas substituer une box seule à une facture groupée box + mobile.
  if (grouped) return { reason: "no_matching_offer" };
  const tech = writtenTech(planText(b));
  if (!tech) return { reason: "insufficient_bill_data", current };
  return choose(current, boxQuotes(b, { techs: [tech], tv: tv === true, speed }, market, now));
}

export function electricityProfile(b: Bill) {
  const contract = b.raw_extraction?.contract;
  const kva = contract?.power_kva;
  const option = b.option_type ?? contract?.option_type;
  if (!positive(kva) || !Number.isInteger(kva) || (option !== "base" && option !== "heures_creuses")) return null;
  const days = (Date.parse(b.period_end ?? "") - Date.parse(b.period_start ?? "")) / DAY;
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
  const use = { kva: p.kva, option: p.option as "base" | "hp_hc", kwh: p.kwh * p.factor, hp: p.hp * p.factor, hc: p.hc * p.factor };
  return choose(cents(p.total * p.factor), electricityQuotes(b, use, rows, now));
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
