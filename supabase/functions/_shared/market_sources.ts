// Prix relevés, moyennes et assureurs lus en base. Une lecture en échec lève
// une erreur : à l'appelant de réessayer ou d'afficher autre chose.
// Le choix de la moyenne et sa source sont purs et testés (market_sources.test.ts).
// deno-lint-ignore-file no-explicit-any
import { metricFor, type OfferOut, regionFrom } from "./comparison.ts";
import type { GasOffer, MarketOffer } from "./offers.ts";
import { type EnergyOfferRow, insurerOffers } from "./search.ts";

const number = (v: unknown) => v == null ? null : Number(v);
const lastWeek = () => new Date(Date.now() - 7 * 86_400_000).toISOString();

async function rows(query: PromiseLike<{ data: any; error: unknown }>): Promise<any[]> {
  const { data, error } = await query;
  if (error) throw error;
  return data ?? [];
}

/** Forfaits ou box relevés ces 7 derniers jours. */
export async function marketOffers(admin: any, category: string): Promise<MarketOffer[]> {
  const found = await rows(admin.from("market_offers")
    .select("provider, name, monthly_price, promo_months, price_after_promo, data_go, network, commitment_months, url, checked_at, speed_mbps, tech, tv, setup_fee")
    .eq("category", category).eq("active", true).gte("checked_at", lastWeek()).limit(500));
  return found.map((o) => ({
    ...o, monthly_price: Number(o.monthly_price), price_after_promo: number(o.price_after_promo),
    data_go: number(o.data_go), setup_fee: number(o.setup_fee),
  }));
}

/** Offres d'électricité du dernier relevé officiel, pour une puissance et une option. */
export async function energyOffers(admin: any, kva: number, option: string): Promise<EnergyOfferRow[]> {
  const [last] = await rows(admin.from("energy_offers").select("surveyed_on").eq("energy", "electricite")
    .order("surveyed_on", { ascending: false }).limit(1));
  if (!last) return [];
  const found = await rows(admin.from("energy_offers").select("*")
    .eq("energy", "electricite").eq("kva", kva).eq("option", option).eq("surveyed_on", last.surveyed_on).limit(500));
  return found.map((r) => ({
    ...r, sub_month: Number(r.sub_month), kwh_base: number(r.kwh_base), kwh_hp: number(r.kwh_hp), kwh_hc: number(r.kwh_hc),
    trv_sub_month: number(r.trv_sub_month), trv_kwh_base: number(r.trv_kwh_base), trv_kwh_hp: number(r.trv_kwh_hp), trv_kwh_hc: number(r.trv_kwh_hc),
  }));
}

/** Grilles de gaz relevées ces 7 derniers jours. */
export async function gasOffers(admin: any): Promise<GasOffer[]> {
  const found = await rows(admin.from("gas_offers").select("provider, offer, min_kwh, max_kwh, sub_year, kwh_price, price_type, url, checked_at")
    .eq("active", true).gte("checked_at", lastWeek()).limit(500));
  return found.map((r) => ({ ...r, sub_year: Number(r.sub_year), kwh_price: Number(r.kwh_price) }));
}

/** Abonnement gaz repère de la CRE, en € par an, pour cuisiner ou se chauffer. */
export async function gasFixed(admin: any): Promise<{ cuisson: number; chauffage: number } | null> {
  const found = await rows(admin.from("market_prices").select("metric, avg_value")
    .eq("category", "gaz").eq("region_code", "FR").in("metric", ["prvg_fixe_cuisson", "prvg_fixe_chauffage"]));
  const value = (profile: string) => Number(found.find((r) => r.metric === `prvg_fixe_${profile}`)?.avg_value);
  const cuisson = value("cuisson"), chauffage = value("chauffage");
  return cuisson > 0 && chauffage > 0 ? { cuisson, chauffage } : null;
}

/** Assureurs actifs de cette catégorie. */
export async function insurers(admin: any, category: string): Promise<OfferOut[]> {
  return insurerOffers(await rows(admin.from("providers").select("name, website, affiliate_url, offer_label, monthly_price, highlight")
    .eq("category", category).eq("active", true).limit(100)), false);
}

/** Moyenne de la catégorie, dans le département s'il est connu, sinon en France. */
export async function averagePrice(admin: any, category: string, region = "FR"): Promise<{ value: number; source: string } | null> {
  return pickAverage(await rows(admin.from("market_prices").select("region_code, avg_value, source")
    .eq("category", category).eq("metric", metricFor(category)).in("region_code", [region, "FR"])
    .order("valid_from", { ascending: false }).limit(20)), region);
}

export function pickAverage(found: { region_code: string; avg_value: unknown; source: string | null }[], region: string) {
  for (const code of new Set([region, "FR"])) {
    const row = found.find((r) => r.region_code === code && Number(r.avg_value) > 0);
    if (!row) continue;
    const source = sourceName(row.source ?? "");
    const scope = code === "FR" ? "Moyenne en France" : "Moyenne de ton département";
    return { value: Number(row.avg_value), source: source ? `${scope} : ${source}` : scope };
  }
  return null;
}

const PUBLISHERS: [RegExp, string][] = [
  [/assurland/i, "Assurland"], [/\bMRH\b/, "Meilleurtaux, LesFurets et LegAssur"], [/\bDREES\b/, "DREES"],
  [/panorabanques/i, "Panorabanques"], [/\bSISPEA\b/, "SISPEA"],
];

/** « Assurland 2025, actualisée avec l’indice INSEE » : auteur, année et mise à jour, sans le détail technique. */
function sourceName(raw: string): string {
  const name = PUBLISHERS.find(([pattern]) => pattern.test(raw))?.[1] ?? raw.split(/[,;:(—]/)[0].trim();
  if (!name) return "";
  const year = /\b20\d\d\b/.exec(raw)?.[0];
  return (year && !name.includes(year) ? `${name} ${year}` : name) + (/\bIPC INSEE\b/.test(raw) ? ", actualisée avec l’indice INSEE" : "");
}

/** Département du premier code postal lisible, « FR » sinon. */
export function departmentOf(...codes: unknown[]): string {
  for (const code of codes) {
    const postal = typeof code === "string" ? /(?<!\d)\d{5}(?!\d)/.exec(code.replace(/\s/g, ""))?.[0] : null;
    if (postal) return regionFrom(postal);
  }
  return "FR";
}
