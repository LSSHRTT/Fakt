// Vérifier une lecture par le calcul. L'IA recopie des lignes ; les additions se font ici, et un
// total n'est tenu pour sûr que si une autre valeur de la facture le confirme.
// Logique pure, testée (bill_arith.test.ts).
import { toAmount } from "./bill_normalize.ts";

export interface EnergyLine {
  kind: "hp" | "hc" | "base";
  kwh: number;
  price: number | null;
  amount: number | null;
}

/** Ce qu'un lot de pages dit de la consommation. */
export interface EnergyEvidence {
  lines: EnergyLine[];
  /** Sous-total en euros écrit sous le tableau de consommation. */
  subtotals: number[];
  /** Montants du détail de la facture : l'un d'eux peut être ce sous-total. */
  items?: number[];
  /** kWh soumis à l'accise, additionnés : la même consommation, écrite ailleurs. */
  taxed: number | null;
  /** Total de kWh que l'IA dit avoir lu. Elle l'invente parfois. */
  printed: number | null;
}

export interface EnergyRead {
  /** Lignes retenues, sans les rappels d'une autre page. */
  lines: EnergyLine[];
  kwh: number | null;
  hp: number | null;
  hc: number | null;
  /** Chaque ligne se vérifie et une autre valeur de la facture confirme qu'aucune ne manque. */
  proven: boolean;
  /** Les lignes et le reste de la facture se contredisent. */
  doubt: boolean;
}

const round = (n: number) => Math.round(n * 1000) / 1000;
const near = (a: number, b: number, tolerance: number) => Math.abs(a - b) <= tolerance;
const total = (values: number[]) => round(values.reduce((sum, v) => sum + v, 0));

function kindOf(label: unknown): EnergyLine["kind"] {
  const text = typeof label === "string" ? label.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase() : "";
  if (/\bhp|pleine/.test(text)) return "hp";
  if (/\bhc|creuse/.test(text)) return "hc";
  return "base";
}

/** ["HC", 950, 0.0746, 70.87] ou { t, kwh, price, amount }. Une ligne sans kWh lisible : liste incomplète, donc vide. */
export function readEnergyLines(raw: unknown): EnergyLine[] {
  if (!Array.isArray(raw) || raw.length > 100) return [];
  const lines: EnergyLine[] = [];
  for (const row of raw) {
    const o = row != null && typeof row === "object" ? row as Record<string, unknown> : {};
    const [kind, kwh, price, amount] = Array.isArray(row) ? row : [o.t ?? o.kind ?? o.type, o.kwh, o.price, o.amount];
    const quantity = toAmount(kwh);
    if (quantity == null) return [];
    lines.push({ kind: kindOf(kind), kwh: quantity, price: toAmount(price), amount: toAmount(amount) });
  }
  return lines;
}

/** Quantité × prix = montant, au dernier chiffre imprimé près. Le prix peut être écrit en centimes. */
export function lineHolds({ kwh, price, amount }: EnergyLine): boolean {
  if (price == null || amount == null) return false;
  const tolerance = 0.02 + Math.abs(kwh) * 0.00005;
  return near(kwh * price, amount, tolerance) || near(kwh * price / 100, amount, tolerance);
}

const same = (a: EnergyLine, b: EnergyLine) => a.kind === b.kind && a.kwh === b.kwh && a.price === b.price && a.amount === b.amount;

export function energyFromLines(parts: EnergyEvidence[]): EnergyRead {
  const batches = parts.map((p) => p.lines).filter((l) => l.length);
  // Moins d'un kWh : c'est le prix de la taxe, lu à la place de la quantité.
  const taxed = parts.map((p) => p.taxed).filter((v): v is number => v != null && v >= 1);
  const printed = parts.map((p) => p.printed).filter((v): v is number => v != null && v > 0);
  const isTaxed = (kwh: number) => taxed.some((t) => near(t, kwh, 1)) || (taxed.length > 1 && near(total(taxed), kwh, 1));
  if (!batches.length) {
    return { lines: [], kwh: null, hp: null, hc: null, proven: false, doubt: taxed.length > 0 && printed.length > 0 && !printed.some(isTaxed) };
  }
  // Une ligne répétée sur une autre page est un rappel ; deux lignes identiques du même tableau sont deux lignes.
  const union: EnergyLine[] = [];
  for (const batch of batches) {
    const known = [...union];
    union.push(...batch.filter((line) => !known.some((k) => same(k, line))));
  }
  // Fourniture et acheminement facturés à part : les mêmes kWh y figurent deux fois.
  const once = (lines: EnergyLine[]) => lines.filter((l, i) => lines.findIndex((k) => k.kind === l.kind && k.kwh === l.kwh) === i);
  const candidates = [union, ...batches, once(union), ...batches.map(once)];

  const subtotals = parts.flatMap((p) => p.subtotals), items = parts.flatMap((p) => p.items ?? []);
  const check = (lines: EnergyLine[]) => {
    const kwh = total(lines.map((l) => l.kwh)), euros = total(lines.map((l) => l.amount ?? 0)), holds = lines.every(lineHolds);
    // Le sous-total peut être écrit avec la TVA, les lignes sans.
    const billed = subtotals.some((s) => [1, 1.2].some((rate) => near(euros * rate, s, 0.1))) ||
      (lines.length > 1 && items.some((s) => near(euros, s, 0.05)));
    const quantity = isTaxed(kwh);
    const written = printed.some((p) => near(p, kwh, 1));
    return { holds, sure: billed || quantity, written, against: (subtotals.length > 0 || taxed.length > 0) && !billed && !quantity };
  };
  const proven = candidates.find((lines) => {
    const { holds, sure, written, against } = check(lines);
    return holds && (sure || (written && !against));
  });
  const lines = proven ?? union, { holds, written, against } = check(lines);
  const sum = (kind: EnergyLine["kind"]) => total(lines.filter((l) => l.kind === kind).map((l) => l.kwh));
  const split = ["hp", "hc"].every((kind) => lines.some((l) => l.kind === kind)) && lines.every((l) => l.kind !== "base");
  return {
    lines, kwh: total(lines.map((l) => l.kwh)), hp: split ? sum("hp") : null, hc: split ? sum("hc") : null,
    proven: proven != null,
    // Des lignes en Base que rien ne vérifie ne font pas douter d'un total écrit.
    doubt: !proven && (holds || split) && (against || (printed.length > 0 && !written)),
  };
}

// ───────────── Total TTC ─────────────

export interface Money {
  incl: number | null;
  excl: number | null;
  vat: number | null;
  /** « Déjà réglé », paiements déduits. */
  paid: number | null;
  /** Remboursement dû au client. */
  credit: number | null;
}

const CENTS = 0.05;

/**
 * Le total TTC de la facture. Une ligne lue de travers (« Déjà réglé » à la place de « Total TTC »)
 * se corrige seulement si deux calculs indépendants désignent un autre montant lu.
 */
export function settleTotal(parts: Money[]): { total: number | null; proven: boolean } {
  const read = parts.map((p) => p.incl).filter((v): v is number => v != null);
  if (!read.length) return { total: null, proven: false };
  const amounts = parts.flatMap((p) => [p.incl, p.excl, p.paid]).filter((v): v is number => v != null && v > 0);
  const proofs = (t: number) => [
    parts.some((p) => p.excl != null && p.vat != null && p.vat > 0 && near(p.excl + p.vat, t, CENTS)),
    parts.some((p) => p.vat != null && p.vat > 0 && near(p.vat, 0.2 * (t - p.vat), 0.03)),
    parts.some((p) => p.credit != null && p.credit > 0 && amounts.some((paid) => paid > t && near(paid - p.credit!, t, CENTS))),
  ].filter(Boolean).length;
  const first = read[0];
  if (proofs(first) > 0) {
    const rival = read.some((t) => !near(t, first, 0.02) && proofs(t) > 0);
    return { total: first, proven: !rival };
  }
  const best = amounts.map((t) => ({ t, score: proofs(t) })).reduce((a, b) => b.score > a.score ? b : a);
  return best.score >= 2 ? { total: best.t, proven: true } : { total: first, proven: false };
}

// ───────────── Nom du fournisseur ─────────────

const ACRONYMS = new Set(["edf", "gdf", "sfr", "red", "nrj", "cic", "bnp", "lcl", "gmf", "maif", "macif", "matmut", "mma", "axa", "mgen", "saur", "geg"]);
const LOWERCASE = new Set(["ilek"]);

/** Un logo en minuscules (« octopus energy ») devient « Octopus Energy ». Un nom déjà écrit normalement ne change pas. */
export function tidyName(name: string | null): string | null {
  if (!name || name !== name.toLowerCase() || LOWERCASE.has(name.trim())) return name;
  return name.trim().split(/\s+/).map((w) => ACRONYMS.has(w) ? w.toUpperCase() : w.charAt(0).toUpperCase() + w.slice(1)).join(" ");
}
