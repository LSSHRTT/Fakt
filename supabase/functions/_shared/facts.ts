// Réponses de la personne quand la facture ne dit pas tout (bills.user_facts).
// Écrites par l'app sous RLS, donc relues ici avec les mêmes précautions
// qu'une requête : une valeur inconnue ou hors bornes est ignorée.
// Logique pure, testée (facts.test.ts).

export interface UserFacts {
  /** Technologie de la box. « unknown » : la personne ne sait pas. */
  box_tech?: "fibre" | "adsl" | "4g5g" | "unknown";
  tv?: boolean;
  /** Part de la box sur une facture box + mobile, en € par mois. */
  box_monthly?: number;
  power_kva?: number | "unknown";
  option?: "base" | "heures_creuses" | "unknown";
  /** Consommation annuelle tapée par la personne. */
  annual_kwh?: number;
  /** Usage du gaz choisi au doigt : un ordre de grandeur en kWh par an. */
  gas_use?: number;
  /** Durée couverte par le document, en mois, quand ses dates manquent. */
  span?: number;
  /** Champs vérifiés par la personne : leur doute de lecture est levé. « monthly_price » : prix par mois tapé. */
  confirmed: string[];
}

type Raw = Record<string, unknown>;
const object = (v: unknown): Raw => v != null && typeof v === "object" && !Array.isArray(v) ? v as Raw : {};
const between = (v: unknown, min: number, max: number): v is number =>
  typeof v === "number" && Number.isFinite(v) && v >= min && v <= max;
const oneOf = <T extends string>(v: unknown, values: readonly T[]): v is T => values.includes(v as T);

export function readFacts(raw: unknown): UserFacts {
  const r = object(raw);
  const out: UserFacts = { confirmed: [] };
  if (oneOf(r.box_tech, ["fibre", "adsl", "4g5g", "unknown"] as const)) out.box_tech = r.box_tech;
  if (typeof r.tv === "boolean") out.tv = r.tv;
  if (between(r.box_monthly, 0.5, 1000)) out.box_monthly = r.box_monthly;
  if (r.power_kva === "unknown" || (between(r.power_kva, 1, 36) && Number.isInteger(r.power_kva))) out.power_kva = r.power_kva;
  if (oneOf(r.option, ["base", "heures_creuses", "unknown"] as const)) out.option = r.option;
  if (between(r.annual_kwh, 1, 200_000)) out.annual_kwh = r.annual_kwh;
  if (between(r.gas_use, 1, 200_000)) out.gas_use = r.gas_use;
  if (between(r.span, 1, 12) && Number.isInteger(r.span)) out.span = r.span;
  if (Array.isArray(r.confirmed)) {
    const names = r.confirmed.filter((n): n is string => typeof n === "string" && /^[a-z_]{1,40}$/.test(n));
    out.confirmed = [...new Set(names)].slice(0, 30);
  }
  return out;
}

/** Doute sur les kWh lus : les lignes et le total de la facture se contredisent. */
export const isEnergyDoubt = (name: string) => /^energy_(?:hp_|hc_)?kwh$/.test(name);

/**
 * Champs dont la lecture reste douteuse et que la personne n'a pas confirmés :
 * pages contradictoires, consommation incohérente, montant peu sûr.
 * Des kWh douteux ne se confirment pas d'un « C'est bon » : une facture à plusieurs périodes n'écrit
 * pas ce total. L'app note les trois champs quand la personne a tapé le nombre.
 */
export function openDoubts(
  bill: { raw_extraction?: unknown; extraction_notes?: unknown; confidence_amount?: unknown; confidence_overall?: unknown }, facts: UserFacts,
): string[] {
  const conflicts = object(object(bill.raw_extraction).scan).conflicts;
  const doubts = new Set<string>(Array.isArray(conflicts) ? conflicts.filter((n) => typeof n === "string") : []);
  const notes = String(bill.extraction_notes ?? "").split(/;\s*/);
  if (notes.includes("energy_mismatch")) doubts.add("energy_kwh");
  if ((bill.confidence_amount != null && Number(bill.confidence_amount) < 0.6)
    || (bill.confidence_overall != null && Number(bill.confidence_overall) < 0.5)
    || notes.includes("amount_outlier") || notes.includes("vat_mismatch")) doubts.add("amount_ttc");
  return [...doubts].filter((name) => !facts.confirmed.includes(isEnergyDoubt(name) ? "energy_hp_kwh" : name));
}
