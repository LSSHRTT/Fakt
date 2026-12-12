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

/** Forfaits mobiles : vraies offres relevées, triées par coût réel sur 12 mois. */
export function searchMobile(all: MarketOffer[], data: UserData, budget: number | null): OfferOut[] {
  return cheapestEquivalent(all, data, 100)
    .filter((o) => budget == null || avgMonthlyFirstYear(o) <= budget)
    .map((o) => ({
      name: o.provider,
      url: o.url,
      label: offerLabel(o),
      monthly_price: round(avgMonthlyFirstYear(o)),
      highlight: false,
    }));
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
