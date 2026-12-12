// Logique pure de comparaison facture↔marché (docs/04_moteur_comparaison.md).
// Aucune dépendance externe -> testable en isolation (voir comparison.test.ts).
// Importée par functions/compare-bill/index.ts.

export interface BillLike {
  category: string;
  total_amount_incl_tax?: number | null;
  subscription_monthly?: number | null;
  energy_kwh?: number | null;
  unit_price_kwh?: number | null;
  water_m3?: number | null;
  period_start?: string | null;
  period_end?: string | null;
}

export interface MarketRef {
  avg_value: number;
  p25_value?: number | null;
  /**
   * Énergie : abonnement annuel TTC du tarif de référence (TRVE pour la puissance du
   * compteur, prix repère gaz pour le profil). Quand il est connu, on compare la
   * facture TOUT COMPRIS (abonnement + kWh + taxes) à abonnement + kWh du tarif de
   * référence — sinon une facture au tarif réglementé paraissait plus chère que lui.
   */
  fixed_annual?: number | null;
  /** Mutuelle : la référence est par personne, la facture couvre `persons` personnes. */
  persons?: number | null;
}

/** Puissance de compteur publiée par la CRE la plus proche (au-dessus), 6 kVA par défaut. */
export function powerBucket(kva: number | null | undefined): number {
  const k = Number(kva);
  if (!Number.isFinite(k) || k <= 0) return 6;
  for (const b of [3, 6, 9, 12, 15]) if (k <= b) return b;
  return 15;
}

/** Profil gaz de la CRE : cuisson/eau chaude (< 4 MWh/an) ou chauffage. */
export function gasProfile(annualKwh: number | null): "cuisson" | "chauffage" {
  return annualKwh != null && annualKwh < 4000 ? "cuisson" : "chauffage";
}

export interface ComparisonOutput {
  comparison_available: boolean;
  reason?: string;
  annual_cost_user?: number;
  market_avg_annual?: number;
  savings_vs_avg?: number;
  savings_vs_best?: number | null;
  is_well_positioned?: boolean;
  basis?: string;
}

export const round = (n: number): number => Math.round(n);

/** Métrique market_prices à utiliser selon la catégorie. */
export function metricFor(category: string): string {
  if (category === "electricite" || category === "gaz" || category === "energie_duale") {
    return "unit_price_kwh";
  }
  if (category === "eau") return "unit_price_m3"; // SISPEA : €TTC/m³ (eau + assainissement)
  if (category === "banque") return "annual_fees"; // frais bancaires : référence ANNUELLE, pas un abonnement
  return "monthly_avg";
}

/**
 * Catégorie où changer de fournisseur est possible. L'eau est un monopole
 * local : on peut situer sa facture vs la moyenne nationale (info), mais on ne
 * crée JAMAIS d'action « changement » ni d'offres pour cette catégorie.
 */
export function isSwitchable(category: string): boolean {
  return category !== "eau";
}

/** Préfixe régional (2 premiers chiffres du code postal), sinon 'FR'. */
export function regionFrom(postal: string | null | undefined): string {
  return postal && postal.length >= 2 ? postal.slice(0, 2) : "FR";
}

/** Nombre de jours de la période de facturation (défaut 30 si inconnu/incohérent). */
export function periodDays(bill: BillLike): number {
  if (bill.period_start && bill.period_end) {
    const d = (new Date(bill.period_end).getTime() - new Date(bill.period_start).getTime())
      / 86_400_000;
    if (d > 0) return d;
  }
  return 30;
}

/** Consommation annualisée (kWh) à partir de la période, ou null si inconnue. */
export function annualConsumption(bill: BillLike): number | null {
  if (bill.energy_kwh == null) return null;
  return bill.energy_kwh * (365 / periodDays(bill));
}

/** Volume d'eau annualisé (m³) à partir de la période, ou null si inconnu. */
export function annualWaterM3(bill: BillLike): number | null {
  if (bill.water_m3 == null) return null;
  return bill.water_m3 * (365 / periodDays(bill));
}

/** Coût annuel de l'utilisateur sur la métrique pertinente, ou null si données insuffisantes. */
export function annualCostUser(bill: BillLike, metric: string): number | null {
  if (metric === "unit_price_kwh") {
    const annualKwh = annualConsumption(bill);
    if (annualKwh == null) return null;
    if (bill.unit_price_kwh != null) return bill.unit_price_kwh * annualKwh;
    if (bill.total_amount_incl_tax != null) {
      return bill.total_amount_incl_tax * (365 / periodDays(bill));
    }
    return null;
  }
  if (metric === "unit_price_m3") {
    // Sans volume, impossible de neutraliser la conso -> pas de comparaison
    // (une facture d'eau dépend surtout du volume, pas du fournisseur).
    if (annualWaterM3(bill) == null) return null;
    if (bill.total_amount_incl_tax != null) {
      return bill.total_amount_incl_tax * (365 / periodDays(bill));
    }
    return null;
  }
  if (bill.subscription_monthly != null) return bill.subscription_monthly * 12;
  if (bill.total_amount_incl_tax != null) {
    return bill.total_amount_incl_tax * (365 / periodDays(bill));
  }
  return null;
}

/** Coût annuel marché sur la même base que l'utilisateur. */
export function annualCostRef(bill: BillLike, metric: string, refValue: number): number {
  if (metric === "unit_price_kwh") {
    const annualKwh = annualConsumption(bill) ?? 0;
    return refValue * annualKwh;
  }
  if (metric === "unit_price_m3") {
    return refValue * (annualWaterM3(bill) ?? 0);
  }
  if (metric === "annual_fees") return refValue; // la référence est déjà annuelle
  return refValue * 12;
}

/**
 * Calcule l'économie potentielle. Garde-fous (docs/04 §2) :
 * - économie jamais négative,
 * - pas de référence -> comparison_available=false,
 * - données facture insuffisantes -> comparison_available=false.
 */
export function computeComparison(bill: BillLike, ref: MarketRef | null): ComparisonOutput {
  if (!ref) return { comparison_available: false, reason: "no_market_reference" };

  const metric = metricFor(bill.category);
  const annualUser = annualCostUser(bill, metric);
  if (annualUser == null) {
    return { comparison_available: false, reason: "insufficient_bill_data" };
  }

  let annualUserCmp = annualUser;
  let annualAvg = annualCostRef(bill, metric, ref.avg_value);
  let annualP25 = ref.p25_value != null ? annualCostRef(bill, metric, ref.p25_value) : null;
  let basis = "Estimation sur 12 mois à consommation constante";

  // Énergie, tout compris des deux côtés : facture TTC annualisée face à
  // abonnement + kWh du tarif de référence, pour la même consommation.
  if (metric === "unit_price_kwh" && ref.fixed_annual != null && bill.total_amount_incl_tax != null) {
    annualUserCmp = bill.total_amount_incl_tax * (365 / periodDays(bill));
    annualAvg += ref.fixed_annual;
    if (annualP25 != null) annualP25 += ref.fixed_annual;
    basis = "Facture tout compris comparée au tarif de référence (abonnement + kWh) pour ta consommation";
  }
  // Mutuelle : référence par personne × nombre de personnes couvertes.
  if (metric === "monthly_avg" && ref.persons != null && ref.persons > 1) {
    annualAvg *= ref.persons;
    if (annualP25 != null) annualP25 *= ref.persons;
    basis = `Comparé à la cotisation moyenne pour ${ref.persons} personnes (indicatif : l'âge et les garanties comptent beaucoup)`;
  }

  const savingsAvg = Math.max(0, annualUserCmp - annualAvg);
  const savingsP25 = annualP25 != null ? Math.max(0, annualUserCmp - annualP25) : null;

  return {
    comparison_available: true,
    annual_cost_user: round(annualUserCmp),
    market_avg_annual: round(annualAvg),
    savings_vs_avg: round(savingsAvg),
    savings_vs_best: savingsP25 != null ? round(savingsP25) : null,
    is_well_positioned: savingsAvg <= 0,
    basis,
  };
}

// ============ Offres « du moment » (logique pure, testée) ============
// Objectif produit : proposer les meilleures offres sur CHAQUE scan, même quand
// l'utilisateur est déjà bien placé — mais en adaptant le discours (on ne pousse
// pas au changement sans raison). On ne renvoie que de VRAIS fournisseurs
// (jamais d'URL/tarif inventé, cf. 0005/0008_providers_offers.sql).

export interface ProviderRow {
  name: string;
  website?: string | null;
  affiliate_url?: string | null;
  offer_label?: string | null;
  monthly_price?: number | null;
  highlight?: boolean | null;
}

export interface OfferOut {
  name: string;
  url: string | null;
  label: string | null;
  monthly_price: number | null;
  highlight: boolean;
  /** Lien partenaire (affiliation) : à signaler à l'utilisateur. */
  partner?: boolean;
}

/** Normalise une ligne provider en offre affichable (lien affilié sinon site officiel). */
export function toOffer(p: ProviderRow): OfferOut {
  return {
    name: p.name,
    url: p.affiliate_url ?? p.website ?? null,
    label: p.offer_label ?? null,
    monthly_price: p.monthly_price != null ? Number(p.monthly_price) : null,
    highlight: p.highlight === true,
  };
}

/**
 * Trie et normalise les offres : mises en avant d'abord, puis prix croissant
 * (offres sans prix connu en dernier), puis ordre alphabétique. Déduplique par nom.
 */
export function sortOffers(rows: ProviderRow[]): OfferOut[] {
  const seen = new Set<string>();
  const offers = rows
    .map(toOffer)
    .filter((o) => o.name && !seen.has(o.name) && (seen.add(o.name), true));
  return offers.sort((a, b) => {
    if (a.highlight !== b.highlight) return a.highlight ? -1 : 1;
    const ap = a.monthly_price, bp = b.monthly_price;
    if (ap != null && bp != null && ap !== bp) return ap - bp;
    if (ap != null && bp == null) return -1;
    if (ap == null && bp != null) return 1;
    return a.name.localeCompare(b.name);
  });
}

export type OffersFraming = "savings" | "already_good" | "info";

/**
 * Décide comment présenter les offres selon la comparaison :
 * - "savings"       : économie réelle repérée -> incitation au changement.
 * - "already_good"  : utilisateur bien placé -> offres « du moment » informatives.
 * - "info"          : pas de comparaison -> offres du moment à titre indicatif.
 * On affiche TOUJOURS les offres (show:true) tant qu'il en existe pour la catégorie.
 */
export function offersFraming(result: ComparisonOutput): OffersFraming {
  if (result.comparison_available && !result.is_well_positioned && (result.savings_vs_avg ?? 0) > 0) {
    return "savings";
  }
  if (result.comparison_available && result.is_well_positioned) return "already_good";
  return "info";
}
