// Logique pure de « Trouver une offre » (recherche sans facture).
// Aucun prix n'est inventé : les prix viennent des offres relevées sur les sites
// des opérateurs (market_offers), des grilles officielles (CRE, SISPEA, INSEE) ou
// ne sont pas affichés (assurances : prix sur devis uniquement).

import { avgMonthlyFirstYear, boxMonthlyFirstYear, cheapestEquivalent, isRestrictedOffer, offerLabel, type GasOffer, type MarketOffer, type UserData } from "./offers.ts";
import { gasProfile, powerBucket, round, sortOffers, type OfferOut, type ProviderRow } from "./comparison.ts";

export const FREE_LIMIT = 3;

export interface SearchLink { label: string; url: string; note: string }
export interface SearchResult {
  category: string;
  headline: string;
  facts: string[];
  estimate: { label: string; monthly: number | null; annual: number | null } | null;
  offers: OfferOut[];
  total: number;
  limited: boolean;
  links: SearchLink[];
  /** Pourquoi la 1re offre est recommandée (affiché sous la carte « Notre choix »). */
  reasons: string[];
}

/** Un outil (comparateur, carte officielle) présenté comme recommandation principale. */
export function toolAsOffer(l: SearchLink, label?: string): OfferOut {
  return { name: l.label, url: l.url, label: label ?? l.note, monthly_price: null, highlight: true };
}

/** Raisons concrètes du choix d'un forfait mobile (rien d'inventé : tout vient de l'offre relevée). */
export function mobileReasons(o: MarketOffer, priority: MobilePriority): string[] {
  const r: string[] = [];
  const net = hostNetwork(o.provider, o.url);
  if (net) r.push(`Réseau ${net} : note ${Math.round(ARCEP_QUALITY[net])}/100 aux mesures Arcep 2026`);
  r.push(o.data_go == null ? "Data illimitée" : `${o.data_go} Go par mois`);
  r.push(o.commitment_months ? `Engagement ${o.commitment_months} mois` : "Sans engagement : tu pars quand tu veux");
  if (o.price_after_promo != null && o.promo_months != null) {
    r.push(`${eur(o.monthly_price)} pendant ${o.promo_months} mois, puis ${eur(o.price_after_promo)} : déjà compté dans le classement`);
  }
  r.push(priority === "price" ? "Le prix le plus bas pour ce que tu demandes"
    : priority === "network" ? "Le meilleur réseau pour ce que tu demandes"
    : "Le meilleur rapport qualité-prix pour ce que tu demandes");
  return r;
}

/** Une seule offre : la meilleure (demande de Valentin, 12 déc. : jamais de liste à trier). */
export function onlyBest(offers: OfferOut[]): { offers: OfferOut[]; total: number; limited: boolean } {
  const best = offers.slice(0, 1).map((o) => ({ ...o, highlight: true }));
  return { offers: best, total: best.length, limited: false };
}

/** Coupe la liste pour l'offre gratuite. */
export function limitOffers(offers: OfferOut[], premium: boolean): { offers: OfferOut[]; total: number; limited: boolean } {
  const total = offers.length;
  if (premium || total <= FREE_LIMIT) return { offers, total, limited: false };
  return { offers: offers.slice(0, FREE_LIMIT), total, limited: true };
}

/** Volume de données demandé : nombre de Go > 0, « unlimited », sinon null (peu importe). */
export function parseData(v: unknown): UserData {
  if (v === "unlimited") return "unlimited";
  const n = Number(v);
  return Number.isFinite(n) && n > 0 ? n : null;
}

const eur = (n: number) => `${n.toFixed(2).replace(".", ",")} €`;

/**
 * Qualité de réseau mesurée par l'Arcep (campagne 2026, France hexagonale, communiqué du
 * 17/11/2026) : moyenne de 4 indicateurs publiés par opérateur — appels de qualité parfaite
 * (tous territoires), pages web chargées en moins de 5 s, streaming de qualité quasi parfaite
 * et débit > 8 Mbit/s (zones rurales, là où les réseaux se départagent).
 */
export const ARCEP_QUALITY: Record<string, number> = {
  "Orange": (93 + 84 + 92 + 78) / 4,
  "Free": (88 + 81 + 89 + 75) / 4,
  "SFR": (90 + 79 + 88 + 73) / 4,
  "Bouygues Telecom": (91 + 77 + 86 + 70) / 4,
};

/**
 * Réseau utilisé par une offre : certain pour les marques des 4 opérateurs, lu dans l'adresse
 * de la page (YouPrice) ou écrit sur la page de l'opérateur (relevé du 12/12/2026). Sinon null.
 */
export function hostNetwork(provider: string, url = ""): string | null {
  const p = provider.toLowerCase(), u = url.toLowerCase();
  if (/^(orange|sosh)\b/.test(p)) return "Orange";
  if (/^(sfr|red by sfr)\b/.test(p)) return "SFR";
  if (/^(bouygues|b&you)/.test(p)) return "Bouygues Telecom";
  if (/^free\b/.test(p)) return "Free";
  if (p.startsWith("youprice")) {
    if (u.includes("orange")) return "Orange";
    if (u.includes("sfr")) return "SFR";
    if (u.includes("bouygues")) return "Bouygues Telecom";
    return null;
  }
  if (p.startsWith("lebara")) return "SFR"; // « Réseau SFR 4G/4G+ » sur sa page
  if (p.startsWith("auchan")) return "Bouygues Telecom"; // « Le réseau Bouygues Telecom »
  return null;
}

export type MobilePriority = "price" | "value" | "network";

/** Note réseau sur 100 (null si le réseau n'est pas indiqué par l'opérateur). */
export function networkScore(o: Pick<MarketOffer, "provider" | "url">): number | null {
  const n = hostNetwork(o.provider, o.url);
  return n ? ARCEP_QUALITY[n] : null;
}

/**
 * Prix « ajusté qualité » : chaque point de note Arcep sous le meilleur réseau compte +2 %
 * du prix. Réseau non précisé : traité comme le moins bon réseau mesuré (prudence).
 */
export function valuePrice(o: MarketOffer): number {
  const best = Math.max(...Object.values(ARCEP_QUALITY));
  const worst = Math.min(...Object.values(ARCEP_QUALITY));
  const q = networkScore(o) ?? worst;
  return avgMonthlyFirstYear(o) * (1 + 0.02 * (best - q));
}

/** Forfaits mobiles : vraies offres relevées, classées par prix, qualité-prix ou réseau. */
export function searchMobile(all: MarketOffer[], data: UserData, budget: number | null, priority: MobilePriority = "value"): OfferOut[] {
  const pool = cheapestEquivalent(all, data, 100)
    .filter((o) => budget == null || avgMonthlyFirstYear(o) <= budget);
  const key = (o: MarketOffer) =>
    priority === "price" ? avgMonthlyFirstYear(o)
      : priority === "network" ? -(networkScore(o) ?? 0) * 1000 + avgMonthlyFirstYear(o)
      : valuePrice(o);
  return [...pool].sort((a, b) => key(a) - key(b)).map((o, i) => {
    const net = hostNetwork(o.provider, o.url);
    const q = networkScore(o);
    return {
      name: o.provider,
      url: o.url,
      label: `${offerLabel(o)} · ${net ? `réseau ${net} (note Arcep ${Math.round(q!)}/100)` : "réseau non précisé par l'opérateur"}`,
      monthly_price: round(avgMonthlyFirstYear(o)),
      highlight: i === 0,
    };
  });
}

/** Coût annuel au tarif réglementé : abonnement + kWh × prix du kWh. */
export function regulatedAnnual(fixedAnnual: number, pricePerKwh: number, kwh: number): number {
  return round(fixedAnnual + pricePerKwh * kwh);
}

/** Métriques CRE à lire pour un profil électricité ou gaz. */
export function energyMetrics(category: string, kva: number | null, kwh: number): { fixed: string; variable: string; profile: string } | null {
  if (category === "electricite") {
    const b = powerBucket(kva);
    return { fixed: `trve_fixe_${b}`, variable: `trve_var_${b}`, profile: `${b} kVA` };
  }
  if (category === "gaz") {
    const p = gasProfile(kwh);
    return { fixed: `prvg_fixe_${p}`, variable: `prvg_var_${p}`, profile: p === "cuisson" ? "cuisson et eau chaude" : "chauffage" };
  }
  return null;
}

/** Règles légales de la surprime jeune conducteur (Code des assurances, art. A121-1, annexe). */
export function youngDriverFacts(aac: boolean): string[] {
  return aac
    ? [
        "Avec la conduite accompagnée, la surprime jeune conducteur est plafonnée à 50 % la 1re année, puis 25 % la 2e année sans accident responsable. Elle disparaît ensuite.",
        "Mentionne ta conduite accompagnée dans chaque devis : c'est la loi qui plafonne la surprime, l'assureur doit l'appliquer.",
      ]
    : [
        "La surprime jeune conducteur est plafonnée par la loi à 100 % la 1re année, puis 50 % et 25 % les années suivantes sans accident responsable. Elle disparaît après 3 ans.",
        "Un véhicule peu puissant et ancien coûte beaucoup moins cher à assurer : la puissance pèse lourd dans le prix.",
      ];
}

/** Assureurs à proposer : pour un jeune conducteur, seulement ceux qui ont une offre dédiée vérifiée. */
export function insurerOffers(rows: (ProviderRow & { young_driver_url?: string | null })[], young: boolean): OfferOut[] {
  if (!young) return sortOffers(rows);
  return sortOffers(
    rows.filter((r) => r.young_driver_url).map((r) => ({
      ...r,
      affiliate_url: null,
      website: r.young_driver_url,
      offer_label: "Offre jeune conducteur · prix sur devis",
      monthly_price: null,
    })),
  );
}

export const ARCEP_BOX_MAP: SearchLink = {
  label: "Ma connexion internet (Arcep)",
  url: "https://maconnexioninternet.arcep.fr",
  note: "Carte officielle : vérifie la fibre et les opérateurs disponibles à ton adresse",
};

export const ARCEP_MOBILE_MAP: SearchLink = {
  label: "Mon réseau mobile (Arcep)",
  url: "https://monreseaumobile.arcep.fr",
  note: "Carte officielle de la qualité du réseau de chaque opérateur près de chez toi",
};

export { eur };

// ───────────────────────────── Box internet ─────────────────────────────

export type BoxPriority = "price" | "speed" | "value";
/** Ce que l'utilisateur sait de sa ligne : fibre, pas de fibre (ADSL, box 4G/5G), ou inconnu. */
export type BoxLine = "fibre" | "other" | "unknown";

const speedText = (mbps: number) => mbps >= 1000 ? `${(mbps / 1000).toLocaleString("fr-FR", { maximumFractionDigits: 1 })} Gb/s` : `${mbps} Mb/s`;
const TECH_LABEL: Record<string, string> = { fibre: "Fibre", adsl: "ADSL / VDSL", "4g": "Box 4G", "5g": "Box 5G" };

/**
 * Classement « qualité-prix » d'une box : coût réel la 1re année (promo et frais de mise en
 * service compris), avec un malus pour un débit annoncé faible (moins de 300 Mb/s : +5 €/mois,
 * moins de 1 Gb/s : +2 €/mois). Le prix affiché reste le vrai prix.
 */
export function boxValuePrice(o: MarketOffer): number {
  const sp = o.speed_mbps;
  // Débit non écrit sur la page : pas de malus (on ne pénalise pas sans preuve).
  if (sp == null) return boxMonthlyFirstYear(o);
  return boxMonthlyFirstYear(o) + (sp < 300 ? 5 : sp < 1000 ? 2 : 0);
}

/** Box correspondant aux réponses, la meilleure d'abord, une par opérateur. */
export function searchBox(all: MarketOffer[], line: BoxLine, priority: BoxPriority, tv: boolean | null, budget: number | null): MarketOffer[] {
  const ok = all.filter((o) => o.tech && !isRestrictedOffer(o.name)
    && (line === "fibre" ? o.tech === "fibre" : line === "other" ? o.tech !== "fibre" : true)
    && (tv !== true || o.tv === true)
    && (budget == null || boxMonthlyFirstYear(o) <= budget));
  const key = (o: MarketOffer) =>
    priority === "price" ? boxMonthlyFirstYear(o)
      : priority === "speed" ? -(o.speed_mbps ?? 0) * 1000 + boxMonthlyFirstYear(o)
      : boxValuePrice(o);
  const best = new Map<string, MarketOffer>();
  for (const o of ok) {
    const cur = best.get(o.provider);
    if (!cur || key(o) < key(cur)) best.set(o.provider, o);
  }
  return [...best.values()].sort((a, b) => key(a) - key(b) || a.provider.localeCompare(b.provider));
}

export function boxLabel(o: MarketOffer): string {
  const parts = [TECH_LABEL[o.tech ?? ""] ?? "Box"];
  if (o.speed_mbps) parts.push(`jusqu'à ${speedText(o.speed_mbps)}`);
  parts.push(o.tv ? "TV incluse" : "sans TV");
  parts.push(o.commitment_months ? `engagement ${o.commitment_months} mois` : "sans engagement");
  if (o.price_after_promo != null && o.promo_months != null) parts.push(`${eur(o.monthly_price)} pendant ${o.promo_months} mois, puis ${eur(o.price_after_promo)}`);
  if (o.setup_fee) parts.push(`${eur(o.setup_fee)} de mise en service`);
  return `${o.name} · ${parts.join(" · ")}`;
}

export function boxToOffer(o: MarketOffer, i: number): OfferOut {
  return { name: o.provider, url: o.url, label: boxLabel(o), monthly_price: round(boxMonthlyFirstYear(o)), highlight: i === 0 };
}

/** Pourquoi cette box (tout vient de l'offre relevée). */
export function boxReasons(o: MarketOffer, priority: BoxPriority): string[] {
  const r: string[] = [];
  r.push(`${TECH_LABEL[o.tech ?? ""] ?? "Box"}${o.speed_mbps ? ` jusqu'à ${speedText(o.speed_mbps)}` : ""}`);
  r.push(o.tv ? "TV incluse dans le prix" : "Sans TV : tu ne paies pas ce que tu ne regardes pas");
  r.push(o.commitment_months ? `Engagement ${o.commitment_months} mois` : "Sans engagement : tu pars quand tu veux");
  if (o.price_after_promo != null && o.promo_months != null) {
    r.push(`${eur(o.monthly_price)} pendant ${o.promo_months} mois, puis ${eur(o.price_after_promo)} : déjà compté dans le prix affiché`);
  }
  if (o.setup_fee) r.push(`${eur(o.setup_fee)} de mise en service, répartis sur 12 mois dans le prix affiché`);
  r.push(priority === "price" ? "La box la moins chère pour ce que tu demandes"
    : priority === "speed" ? "Le meilleur débit pour ce que tu demandes"
    : "Le meilleur rapport débit-prix pour ce que tu demandes");
  return r;
}

// ───────────────────────────── Électricité ─────────────────────────────

/** Une offre du comparateur officiel (table energy_offers). Prix TTC. */
export interface EnergyOfferRow {
  provider: string; offer: string; kva: number; option: "base" | "hp_hc"; green: boolean; green_pct: number | null;
  sub_month: number; kwh_base: number | null; kwh_hp: number | null; kwh_hc: number | null;
  trv_sub_month: number | null; trv_kwh_base: number | null; trv_kwh_hp: number | null; trv_kwh_hc: number | null;
  surveyed_on: string;
}

/** Part de la consommation en heures creuses retenue pour l'option heures pleines / creuses. */
export const HC_SHARE = 0.4;

/** Puissance du relevé la plus proche (3, 6, 9, 12… kVA). */
export function nearestKva(kva: number | null): number {
  const k = kva ?? 6;
  return [3, 6, 9, 12, 15, 18, 24, 30, 36].reduce((a, b) => Math.abs(b - k) < Math.abs(a - k) ? b : a);
}

function annualCost(sub: number | null, base: number | null, hp: number | null, hc: number | null, option: string, kwh: number): number | null {
  if (sub == null) return null;
  const v = option === "hp_hc"
    ? (hp != null && hc != null ? hp * (1 - HC_SHARE) + hc * HC_SHARE : null)
    : base;
  return v == null ? null : round(12 * sub + kwh * v);
}

export const offerAnnual = (r: EnergyOfferRow, kwh: number) => annualCost(r.sub_month, r.kwh_base, r.kwh_hp, r.kwh_hc, r.option, kwh);
export const regulatedAnnualOf = (r: EnergyOfferRow, kwh: number) => annualCost(r.trv_sub_month, r.trv_kwh_base, r.trv_kwh_hp, r.trv_kwh_hc, r.option, kwh);

/**
 * Offres réservées (voiture électrique, panneaux solaires, batterie) ou dont le prix dépend de
 * créneaux qu'une facture ne donne pas (week-end, saisons, Tempo) : jamais comparées.
 */
export function isSpecialEnergyOffer(name: string): boolean {
  const n = name.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase().replace(/[^a-z0-9]+/g, " ");
  return /\b(vehicules?|voitures?|auto|elec ?car|drive|charge ?heures?)\b|octopus go\b|photovolta|solaire|autoconso|batter|\bweek ?end\b|\btempo\b|saisons?\b|\bestival|\bpointe\b/.test(n);
}

/** Offres classées par coût annuel, la moins chère par fournisseur. */
export function searchElectricity(rows: EnergyOfferRow[], kwh: number, greenOnly: boolean): { row: EnergyOfferRow; annual: number }[] {
  const best = new Map<string, { row: EnergyOfferRow; annual: number }>();
  for (const row of rows) {
    if ((greenOnly && !row.green) || isSpecialEnergyOffer(row.offer)) continue;
    const annual = offerAnnual(row, kwh);
    if (annual == null) continue;
    const cur = best.get(row.provider);
    if (!cur || annual < cur.annual) best.set(row.provider, { row, annual });
  }
  return [...best.values()].sort((a, b) => a.annual - b.annual || a.row.provider.localeCompare(b.row.provider));
}

/** Sites officiels des fournisseurs du comparateur (vérifiés le 12/12/2026). */
export const ENERGY_SITES: Record<string, string> = {
  "alpiq": "https://www.alpiq.fr", "dyneff": "https://www.dyneff.fr", "edf": "https://particulier.edf.fr",
  "engie": "https://particuliers.engie.fr", "enercoop": "https://www.enercoop.fr", "energie d'ici": "https://www.energiedici.fr",
  "gaz de bordeaux": "https://www.gazdebordeaux.fr", "gedia energies & services": "https://www.gedia-energies.com",
  "geg source d'energies": "https://www.geg.fr", "octopus energy": "https://octopusenergy.fr", "ohm energie": "https://ohm-energie.com",
  "plenitude france": "https://eniplenitude.fr", "primeo energie": "https://www.primeo-energie.fr", "selia": "https://www.selia-energies.fr",
  "totalenergies": "https://www.totalenergies.fr", "urban solar energy": "https://urbansolarenergy.fr", "ilek": "https://www.ilek.fr",
  "la bellenergie": "https://labellenergie.fr", "mylight150": "https://www.mylight150.com",
};

/** Nom affichable : « GAZ DE BORDEAUX » → « Gaz de Bordeaux », « EDF » reste « EDF ». */
export function providerDisplay(name: string): string {
  if (name !== name.toUpperCase() || name.length <= 4) return name;
  return name.toLowerCase().replace(/(^|\s|-)(\p{L})/gu, (_m, a, b) => a + b.toUpperCase()).replace(/\b(De|Du|Des|La|Le)\b/g, (w) => w.toLowerCase());
}

export function electricityToOffer(x: { row: EnergyOfferRow; annual: number }, i: number): OfferOut {
  const r = x.row;
  const prices = r.option === "hp_hc"
    ? `${r.kwh_hp!.toFixed(4).replace(".", ",")} € HP / ${r.kwh_hc!.toFixed(4).replace(".", ",")} € HC le kWh`
    : `${r.kwh_base!.toFixed(4).replace(".", ",")} € le kWh`;
  const label = [r.offer, `${eur(Number(r.sub_month))}/mois d'abonnement`, prices, `${eur(x.annual)} par an`, ...(r.green ? ["offre verte"] : [])].join(" · ");
  return { name: providerDisplay(r.provider), url: ENERGY_SITES[r.provider.toLowerCase()] ?? null, label, monthly_price: round(x.annual / 12), highlight: i === 0 };
}

export function electricityReasons(x: { row: EnergyOfferRow; annual: number }, kwh: number, regulated: number | null): string[] {
  const r: string[] = [];
  if (regulated != null && regulated - x.annual >= 1) r.push(`${eur(regulated - x.annual)} de moins par an que le tarif réglementé (${eur(regulated)})`);
  else if (regulated != null) r.push("Au niveau du tarif réglementé : aucune offre n'est moins chère pour ton profil");
  r.push(`${eur(x.annual)} par an pour ${kwh.toLocaleString("fr-FR")} kWh, abonnement compris`);
  if (x.row.green) r.push(`Offre verte${x.row.green_pct ? ` (${x.row.green_pct} % renouvelable)` : ""}`);
  r.push("Changement gratuit, sans coupure ni intervention : le nouveau fournisseur s'occupe de tout");
  return r;
}

// ───────────────────────────── Assurances ─────────────────────────────

/**
 * Assureurs conseillés tant qu'aucun prix n'est disponible (en attente d'un partenariat
 * devis). Règle annoncée à l'utilisateur : un assureur 100 % en ligne, prix en quelques
 * minutes sans rendez-vous ; pour un jeune conducteur, seulement une offre dédiée vérifiée.
 * Ce n'est PAS présenté comme le moins cher.
 */
export const ONLINE_INSURERS: Record<string, string[]> = {
  auto: ["Leocare", "Direct Assurance", "L'olivier Assurance", "Ornikar Assurance"],
  auto_young: ["Direct Assurance", "L'olivier Assurance", "Ornikar Assurance"],
  habitation: ["Leocare", "Lemonade", "Direct Assurance"],
  sante: ["Alan", "Santiane", "Néoliane"],
};

/** Le premier assureur de la liste conseillée présent parmi les offres ; sinon le premier tout court. */
export function pickInsurer(offers: OfferOut[], preferred: string[]): OfferOut | null {
  for (const name of preferred) {
    const o = offers.find((x) => x.name.toLowerCase() === name.toLowerCase());
    if (o) return { ...o, highlight: true };
  }
  return offers.length ? { ...offers[0], highlight: true } : null;
}

export const INSURANCE_REASONS = [
  "Assureur 100 % en ligne : ton prix en quelques minutes, sans rendez-vous",
  "Les assureurs ne publient pas leurs tarifs : on ne peut pas encore te garantir que c'est le moins cher. La comparaison des prix arrive.",
];

// ───────────────────────────── Gaz ─────────────────────────────

/** Coût annuel de chaque offre de gaz pour une consommation (tranche qui la contient), le moins cher par fournisseur. */
export function searchGas(rows: GasOffer[], kwh: number): { row: GasOffer; annual: number }[] {
  const best = new Map<string, { row: GasOffer; annual: number }>();
  for (const row of rows) {
    if (kwh < row.min_kwh || (row.max_kwh != null && kwh >= row.max_kwh)) continue;
    const annual = round(row.sub_year + kwh * row.kwh_price);
    const cur = best.get(row.provider);
    if (!cur || annual < cur.annual) best.set(row.provider, { row, annual });
  }
  return [...best.values()].sort((a, b) => a.annual - b.annual || a.row.provider.localeCompare(b.row.provider));
}

export function gasToOffer(x: { row: GasOffer; annual: number }): OfferOut {
  const r = x.row;
  const label = [r.offer, `${eur(r.sub_year / 12)}/mois d'abonnement`, `${r.kwh_price.toFixed(4).replace(".", ",")} € le kWh`,
    `${eur(x.annual)} par an`, ...(r.price_type ? [`prix ${r.price_type}`] : [])].join(" · ");
  return { name: r.provider, url: r.url, label, monthly_price: round(x.annual / 12), highlight: true };
}

export function gasReasons(x: { row: GasOffer; annual: number }, kwh: number, reference: number | null): string[] {
  const r: string[] = [];
  if (reference != null && reference - x.annual >= 1) r.push(`${eur(reference - x.annual)} de moins par an que le prix repère de la CRE (${eur(reference)})`);
  r.push(`${eur(x.annual)} par an pour ${kwh.toLocaleString("fr-FR")} kWh, abonnement compris`);
  if (x.row.price_type === "fixe") r.push("Prix du kWh fixe : il ne bouge pas pendant la durée de l'offre");
  if (x.row.price_type === "indexé") r.push("Prix indexé : il suit le prix repère chaque mois");
  r.push("Changement gratuit, sans coupure ni intervention : le nouveau fournisseur s'occupe de tout");
  return r;
}
