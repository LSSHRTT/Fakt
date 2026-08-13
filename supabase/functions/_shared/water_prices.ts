// Logique PURE d'agrégation des prix de l'eau SISPEA (API Hub'Eau) par
// département. Aucune I/O : le fetch paginé reste dans refresh-market-prices/
// index.ts ; ici on ne fait QUE mapper commune→département et moyenner.
// → testable en isolation (voir water_prices.test.ts).
//
// Indicateurs SISPEA (€TTC/m³, base 120 m³/an) :
//   D102.0 = prix du service d'eau potable
//   D204.0 = prix du service d'assainissement collectif
// Prix « facture » d'un département = moyenne(D102.0) + moyenne(D204.0) des
// services du département. On n'écrit un département que si les DEUX
// composantes existent (jamais de mélange avec une moyenne nationale).

/** Ligne renvoyée par /v0/indicateurs_services/indicateurs (champs utiles). */
export interface ServiceIndicatorRow {
  codes_commune?: string[] | null;
  indicateur?: number | null;
}

/**
 * Département « préfixe postal » (aligné sur comparison.ts:regionFrom, qui
 * prend les 2 premiers chiffres du code postal) à partir d'un code commune
 * INSEE : 2A/2B (Corse) → "20", DOM (971-976, 98x) → "97", sinon 2 chiffres.
 */
export function deptFromCommune(code: string | null | undefined): string | null {
  if (!code || code.length < 2) return null;
  const two = code.slice(0, 2).toUpperCase();
  if (two === "2A" || two === "2B") return "20";
  if (two === "97" || two === "98") return "97";
  return /^\d{2}$/.test(two) ? two : null;
}

/** Bornes de plausibilité d'une composante (€/m³) — hors bornes = ignorée. */
export const COMPONENT_RANGE = { min: 0.2, max: 8 };
/** Bornes du prix total eau + assainissement (€/m³). */
export const TOTAL_RANGE = { min: 1, max: 12 };
/** Nombre minimal de services pour qu'une moyenne départementale soit fiable. */
export const MIN_SERVICES = 3;

/**
 * Moyenne d'un indicateur par département. Ignore les lignes sans commune,
 * sans valeur ou hors fourchette de plausibilité ; exige MIN_SERVICES services.
 */
export function meanByDept(rows: ServiceIndicatorRow[]): Record<string, number> {
  const acc = new Map<string, { sum: number; n: number }>();
  for (const r of rows) {
    const dept = deptFromCommune(r.codes_commune?.[0]);
    const v = Number(r.indicateur);
    if (!dept || !Number.isFinite(v)) continue;
    if (v < COMPONENT_RANGE.min || v > COMPONENT_RANGE.max) continue;
    const a = acc.get(dept) ?? { sum: 0, n: 0 };
    a.sum += v; a.n += 1;
    acc.set(dept, a);
  }
  const out: Record<string, number> = {};
  for (const [dept, a] of acc) {
    if (a.n >= MIN_SERVICES) out[dept] = a.sum / a.n;
  }
  return out;
}

/**
 * Prix total (€/m³) par département = moyenne eau potable + moyenne
 * assainissement. Un département n'est retenu que si les deux composantes
 * existent et que le total est plausible.
 */
export function combineWaterPrices(
  eau: Record<string, number>,
  assainissement: Record<string, number>,
): Record<string, number> {
  const out: Record<string, number> = {};
  for (const dept of Object.keys(eau)) {
    const a = assainissement[dept];
    if (a == null) continue;
    const total = eau[dept] + a;
    if (total < TOTAL_RANGE.min || total > TOTAL_RANGE.max) continue;
    out[dept] = Number(total.toFixed(2));
  }
  return out;
}
