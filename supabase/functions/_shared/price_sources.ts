// Logique PURE de lecture/validation d'une source de prix mensuelle configurée
// (aucune I/O). Permet d'auto-rafraîchir des catégories supplémentaires
// (télécom, assurances) depuis une source OFFICIELLE, sans jamais inventer :
//   • si aucune source configurée -> null (on n'écrit rien) ;
//   • si la valeur est hors fourchette de plausibilité -> null (ignorée).
// Exécuter : node --experimental-strip-types --test price_sources.test.ts

export interface Range {
  min: number;
  max: number;
}

/**
 * Extrait une valeur numérique d'une réponse source. Accepte :
 *   • un nombre brut,
 *   • une chaîne numérique (décimale FR « , » ou US « . »),
 *   • un objet { value: number|string } (format conseillé pour les sources).
 * Renvoie null si non exploitable (jamais 0 par défaut : on préfère ne rien écrire).
 */
export function parseSourceValue(raw: unknown): number | null {
  if (raw == null) return null;
  if (typeof raw === "number") return Number.isFinite(raw) ? raw : null;
  if (typeof raw === "string") {
    const n = Number(raw.trim().replace(",", "."));
    return Number.isFinite(n) ? n : null;
  }
  if (typeof raw === "object") {
    const v = (raw as Record<string, unknown>).value;
    return parseSourceValue(v ?? null);
  }
  return null;
}

/** La valeur est-elle dans la fourchette de plausibilité (bornes incluses) ? */
export function isPlausible(value: number | null, range: Range): value is number {
  return value != null && Number.isFinite(value) && value >= range.min && value <= range.max;
}

/**
 * Valeur validée depuis une source, ou null si absente/hors-bornes.
 * Point d'entrée unique côté fonction Edge (garde-fou anti-invention).
 */
export function validatedValue(raw: unknown, range: Range): number | null {
  const v = parseSourceValue(raw);
  return isPlausible(v, range) ? v : null;
}
