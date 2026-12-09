// Normalisation tolérante de la réponse de l'IA avant validation stricte.
// Les modèles ouverts (ex. Qwen via Groq) ne respectent pas toujours les noms
// de clés demandés pour les lignes de détail. Ces lignes sont secondaires :
// on récupère ce qui est lisible et on ignore le reste, plutôt que de faire
// échouer toute la lecture de la facture.
// Logique pure : testée avec `node --test`.

export interface LineItem { label: string; amount: number }

const LABEL_KEYS = ["label", "libelle", "libellé", "description", "designation", "désignation", "name", "nom", "item", "title"];
const AMOUNT_KEYS = ["amount", "montant", "total", "price", "prix", "value", "valeur", "amount_incl_tax", "montant_ttc"];

/** Lit un montant : nombre, ou texte comme "12,34 €" / "1 234.50". */
export function toAmount(v: unknown): number | null {
  if (typeof v === "number") return Number.isFinite(v) ? v : null;
  if (typeof v !== "string") return null;
  const cleaned = v.replace(/[\s €]/g, "").replace(/EUR/i, "").replace(",", ".");
  if (!/^-?\d+(\.\d+)?$/.test(cleaned)) return null;
  return Number(cleaned);
}

function pick(obj: Record<string, unknown>, keys: string[]): unknown {
  for (const k of keys) if (obj[k] !== undefined && obj[k] !== null) return obj[k];
  return undefined;
}

/** Ramène les lignes de détail au format { label, amount }, en ignorant les illisibles. */
export function normalizeLineItems(raw: unknown): LineItem[] {
  if (!Array.isArray(raw)) return [];
  const out: LineItem[] = [];
  for (const it of raw) {
    if (!it || typeof it !== "object") continue;
    const o = it as Record<string, unknown>;
    const label = pick(o, LABEL_KEYS);
    const amount = toAmount(pick(o, AMOUNT_KEYS));
    if (typeof label !== "string" || !label.trim() || amount === null) continue;
    out.push({ label: label.trim(), amount });
  }
  return out;
}

/** Applique les corrections tolérantes à l'objet JSON brut renvoyé par l'IA. */
export function normalizeBillJson(raw: unknown): unknown {
  if (!raw || typeof raw !== "object") return raw;
  const o = { ...(raw as Record<string, unknown>) };
  o.line_items = normalizeLineItems(o.line_items);
  return o;
}
