// Logique pure de « Trouver une offre » (recherche sans facture).
// Aucun prix n'est inventé : les prix viennent des offres relevées sur les sites
// des opérateurs (market_offers), des grilles officielles (CRE, SISPEA, INSEE) ou
// ne sont pas affichés (assurances : prix sur devis uniquement).

import { avgMonthlyFirstYear, cheapestEquivalent, offerLabel, type MarketOffer, type UserData } from "./offers.ts";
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

/** Comparateurs multi-assureurs : de vrais prix sur devis, en un seul formulaire. */
export function insuranceComparators(kind: "auto" | "habitation" | "sante"): SearchLink[] {
  const path = { auto: "assurance-auto", habitation: "assurance-habitation", sante: "mutuelle-sante" }[kind];
  return [
    { label: "LeLynx", url: `https://www.lelynx.fr/${path}/`, note: "Devis chiffrés de plusieurs assureurs en un formulaire" },
    { label: "LesFurets", url: `https://www.lesfurets.com/${path}`, note: "Devis chiffrés de plusieurs assureurs en un formulaire" },
    { label: "Assurland", url: `https://www.assurland.com/${path}/`, note: "Devis chiffrés de plusieurs assureurs en un formulaire" },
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

export const OFFICIAL_ENERGY_COMPARATOR: SearchLink = {
  label: "Comparateur officiel du Médiateur national de l'énergie",
  url: "https://comparateur.energie-info.fr",
  note: "Service public gratuit : toutes les offres, classées par prix pour ta consommation",
};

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
