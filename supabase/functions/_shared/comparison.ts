// Logique pure de comparaison facture↔marché (docs/04_moteur_comparaison.md).
// Aucune dépendance externe -> testable en isolation (voir comparison.test.ts).
// Importée par functions/compare-bill/index.ts.

export interface BillLike {
  category: string;
  total_amount_incl_tax?: number | null;
  subscription_monthly?: number | null;
  energy_kwh?: number | null;
  unit_price_kwh?: number | null;
  period_start?: string | null;
  period_end?: string | null;
}

export interface MarketRef {
  avg_value: number;
  p25_value?: number | null;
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
  return "monthly_avg";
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

  const annualAvg = annualCostRef(bill, metric, ref.avg_value);
  const annualP25 = ref.p25_value != null ? annualCostRef(bill, metric, ref.p25_value) : null;

  const savingsAvg = Math.max(0, annualUser - annualAvg);
  const savingsP25 = annualP25 != null ? Math.max(0, annualUser - annualP25) : null;

  return {
    comparison_available: true,
    annual_cost_user: round(annualUser),
    market_avg_annual: round(annualAvg),
    savings_vs_avg: round(savingsAvg),
    savings_vs_best: savingsP25 != null ? round(savingsP25) : null,
    is_well_positioned: savingsAvg <= 0,
    basis: "Estimation sur 12 mois à consommation constante",
  };
}
