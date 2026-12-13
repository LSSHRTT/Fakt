// Alertes « nouvelle offre moins chère », rappel de fin de mois, fin d'engagement.
// Fonctions pures : testées dans watch.test.ts.
import { avgMonthlyFirstYear, boxMonthlyFirstYear, cheapestEquivalent, isRestrictedOffer, userDataFromBill, type MarketOffer, type UserData } from "./offers.ts";
import { annualConsumption, periodDays, type BillLike } from "./comparison.ts";
import { ENERGY_SITES, nearestKva, providerDisplay, searchElectricity, type EnergyOfferRow } from "./search.ts";
import { volumeFromPlanName } from "./telecom.ts";

/**
 * Volume de data du forfait, seulement quand on peut s'y fier :
 * choisi par l'utilisateur > écrit dans le nom du forfait > lu par une extraction
 * qui distingue volume inclus et consommation.
 */
export function trustedData(bill: Record<string, unknown>): UserData {
  if (bill.data_set_by_user === true) {
    if (bill.data_unlimited === true) return "unlimited";
    const go = Number(bill.data_go);
    return Number.isFinite(go) && go > 0 ? go : null;
  }
  if (bill.data_unlimited === true) return "unlimited";
  const fromName = volumeFromPlanName(bill.plan_name as string | null);
  if (fromName != null) return fromName;
  const plan = userDataFromBill({ plan_name: bill.plan_name });
  if (plan === "unlimited") return plan;
  const conso = (bill.raw_extraction as { consumption?: Record<string, unknown> } | null)?.consumption;
  if (conso && "data_used_go" in conso) return userDataFromBill({ data_go: bill.data_go });
  return null;
}

const r2 = (n: number) => Math.round(n * 100) / 100;

export type OfferWatch = {
  /** Nouveau repère à enregistrer sur la facture (null : rien à changer). */
  baseline: number | null;
  /** Alerte à envoyer (null : aucune). */
  alert: { provider: string; offer: string; monthly: number; savingsYear: number; url: string | null } | null;
};

/**
 * Compare la meilleure offre équivalente du jour au repère enregistré.
 * - Pas de repère (facture ancienne) : on le pose, sans alerte.
 * - Offre moins chère d'au moins 1 €/mois que le repère, et moins chère que ce
 *   que paie l'utilisateur d'au moins 2 €/mois : alerte, et le repère descend.
 */
export function watchMobile(bill: Record<string, unknown>, offers: MarketOffer[]): OfferWatch {
  const userGo = trustedData(bill);
  if (userGo == null) return { baseline: null, alert: null };
  const best = cheapestEquivalent(offers, userGo, 1)[0];
  if (!best) return { baseline: null, alert: null };
  const bestMonthly = r2(avgMonthlyFirstYear(best));
  const stored = bill.best_offer_monthly == null ? null : Number(bill.best_offer_monthly);
  if (stored == null || !Number.isFinite(stored)) return { baseline: bestMonthly, alert: null };
  if (bestMonthly > stored - 1) return { baseline: null, alert: null };
  const paid = Number(bill.subscription_monthly ?? bill.total_amount_incl_tax);
  if (!Number.isFinite(paid) || paid - bestMonthly < 2) return { baseline: bestMonthly, alert: null };
  return {
    baseline: bestMonthly,
    alert: {
      provider: best.provider,
      offer: best.name,
      monthly: bestMonthly,
      savingsYear: Math.round((paid - bestMonthly) * 12),
      url: best.url ?? null,
    },
  };
}

/**
 * Règle commune : repère absent → on le pose sans alerte ; meilleure offre passée d'au
 * moins `minDrop` €/mois sous le repère ET moins chère d'au moins `minGap` €/mois que ce
 * que paie l'utilisateur → alerte, et le repère descend.
 */
function decide(
  bill: Record<string, unknown>,
  bestMonthly: number,
  paidMonthly: number | null,
  minDrop: number,
  minGap: number,
): { baseline: number | null; savingsYear: number | null } {
  const stored = bill.best_offer_monthly == null ? null : Number(bill.best_offer_monthly);
  if (stored == null || !Number.isFinite(stored)) return { baseline: bestMonthly, savingsYear: null };
  if (bestMonthly > stored - minDrop) return { baseline: null, savingsYear: null };
  if (paidMonthly == null || !Number.isFinite(paidMonthly) || paidMonthly - bestMonthly < minGap) {
    return { baseline: bestMonthly, savingsYear: null };
  }
  return { baseline: bestMonthly, savingsYear: Math.round((paidMonthly - bestMonthly) * 12) };
}

/** Fibre ou non, d'après ce que dit la facture (nom du forfait, extraction). Inconnu : null. */
export function boxLineFromBill(bill: Record<string, unknown>): "fibre" | "other" | null {
  const text = [bill.plan_name, bill.provider_raw_name, JSON.stringify(bill.raw_extraction ?? "")]
    .map((v) => String(v ?? "")).join(" ").toLowerCase();
  if (/\b(fibre|ftth|fiber)\b/.test(text)) return "fibre";
  if (/\b[avx]dsl/.test(text)) return "other";
  return null;
}

/**
 * Box : meilleure offre du jour sur la même technologie (fibre ou non), coût réel la
 * 1re année (promo et frais de mise en service compris). Technologie inconnue : rien,
 * pour ne jamais proposer une box fibre à quelqu'un qui ne peut pas l'avoir.
 */
export function watchBox(bill: Record<string, unknown>, offers: MarketOffer[]): OfferWatch {
  const line = boxLineFromBill(bill);
  if (!line) return { baseline: null, alert: null };
  const ok = offers.filter((o) => o.tech && !isRestrictedOffer(o.name) && (line === "fibre" ? o.tech === "fibre" : o.tech !== "fibre"));
  if (!ok.length) return { baseline: null, alert: null };
  const best = ok.reduce((a, b) => boxMonthlyFirstYear(b) < boxMonthlyFirstYear(a) ? b : a);
  const bestMonthly = r2(boxMonthlyFirstYear(best));
  const paid = Number(bill.subscription_monthly ?? bill.total_amount_incl_tax);
  const d = decide(bill, bestMonthly, Number.isFinite(paid) ? paid : null, 1, 3);
  if (d.savingsYear == null) return { baseline: d.baseline, alert: null };
  return {
    baseline: d.baseline,
    alert: { provider: best.provider, offer: best.name, monthly: bestMonthly, savingsYear: d.savingsYear, url: best.url ?? null },
  };
}

/**
 * Électricité : offre la moins chère du dernier relevé officiel pour la puissance et
 * l'option de la facture, à la consommation annuelle de l'utilisateur. Il faut la
 * consommation et les dates de la période (sinon le coût annuel serait une supposition).
 */
export function watchElectricity(bill: Record<string, unknown>, rows: EnergyOfferRow[]): OfferWatch {
  const b = bill as unknown as BillLike;
  if (!bill.period_start || !bill.period_end) return { baseline: null, alert: null };
  const kwh = annualConsumption(b);
  if (kwh == null || kwh < 500) return { baseline: null, alert: null };
  const contract = (bill.raw_extraction as { contract?: Record<string, unknown> } | null)?.contract ?? {};
  const kvaRaw = Number(contract.power_kva);
  const kva = nearestKva(Number.isFinite(kvaRaw) && kvaRaw > 0 ? kvaRaw : null);
  const option = contract.option_type === "heures_creuses" ? "hp_hc" : "base";
  const ranked = searchElectricity(rows.filter((r) => r.kva === kva && r.option === option), kwh, false);
  if (!ranked.length) return { baseline: null, alert: null };
  const best = ranked[0];
  const bestMonthly = r2(best.annual / 12);
  const total = Number(bill.total_amount_incl_tax);
  const paid = Number.isFinite(total) && total > 0 ? r2(total * (365 / periodDays(b)) / 12) : null;
  const d = decide(bill, bestMonthly, paid, 1, 3);
  if (d.savingsYear == null) return { baseline: d.baseline, alert: null };
  return {
    baseline: d.baseline,
    alert: {
      provider: providerDisplay(best.row.provider),
      offer: best.row.offer,
      monthly: bestMonthly,
      savingsYear: d.savingsYear,
      url: ENERGY_SITES[best.row.provider.toLowerCase()] ?? null,
    },
  };
}

/** Date du jour (AAAA-MM-JJ) et heure à Paris. */
export function parisNow(now: Date): { date: string; hour: number } {
  const parts = new Intl.DateTimeFormat("fr-FR", {
    timeZone: "Europe/Paris", year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", hourCycle: "h23",
  }).formatToParts(now);
  const get = (t: string) => parts.find((p) => p.type === t)?.value ?? "00";
  return { date: `${get("year")}-${get("month")}-${get("day")}`, hour: Number(get("hour")) };
}

/**
 * Rappel de la série mensuelle : à partir du 25 du mois, à 18 h ou plus tard (heure de Paris),
 * pour qui a déjà scanné une facture mais aucune ce mois-ci. Renvoie la clé du mois, ou null.
 */
export function streakReminderMonth(now: Date, billDates: string[]): string | null {
  if (billDates.length === 0) return null;
  const { date, hour } = parisNow(now);
  if (Number(date.slice(8, 10)) < 25 || hour < 18 || hour >= 21) return null;
  const month = date.slice(0, 7);
  const scannedThisMonth = billDates.some((d) => parisNow(new Date(d)).date.slice(0, 7) === month);
  return scannedThisMonth ? null : month;
}

/** « 12 janvier » */
export function frenchDay(iso: string): string {
  const d = new Date(`${iso.slice(0, 10)}T12:00:00Z`);
  return d.toLocaleDateString("fr-FR", { day: "numeric", month: "long", timeZone: "UTC" });
}

/** Libellé lisible d'une catégorie de facture, pour les alertes. */
export function categoryLabel(category: string): string {
  return ({
    electricite: "électricité",
    gaz: "gaz",
    energie_duale: "électricité et gaz",
    telecom_mobile: "forfait mobile",
    telecom_internet: "box internet",
    assurance_auto: "assurance auto",
    assurance_habitation: "assurance habitation",
    assurance_sante: "mutuelle",
    banque: "banque",
    eau: "eau",
  } as Record<string, string>)[category] ?? "facture";
}

/** Utilisateurs Premium : la surveillance (offres, hausses, échéances) leur est réservée. */
export async function premiumUserIds(admin: any): Promise<Set<string>> {
  const ids = new Set<string>();
  for (let from = 0; ; from += 1000) {
    const { data, error } = await admin.from("profiles").select("id").eq("is_premium", true).range(from, from + 999);
    if (error) throw new Error(error.message);
    for (const row of data ?? []) ids.add(String(row.id));
    if (!data || data.length < 1000) break;
  }
  return ids;
}
