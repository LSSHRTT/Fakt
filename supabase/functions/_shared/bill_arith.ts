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

/** ["HC", 950, 0.0746, 70.87] ou { t, kwh, price, amount }. Une ligne sans kWh lisible (sous-total, chiffre flou) compte 0 kWh. */
export function readEnergyLines(raw: unknown): EnergyLine[] {
  if (!Array.isArray(raw) || raw.length > 100) return [];
  const lines: EnergyLine[] = [];
  for (const row of raw) {
    const o = row != null && typeof row === "object" ? row as Record<string, unknown> : {};
    const [kind, kwh, price, amount] = Array.isArray(row) ? row : [o.t ?? o.kind ?? o.type, o.kwh, o.price, o.amount];
    lines.push({ kind: kindOf(kind), kwh: toAmount(kwh) ?? 0, price: toAmount(price), amount: toAmount(amount) });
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

/**
 * L'IA échange parfois deux étiquettes. L'heure pleine est toujours la plus chère : si une creuse
 * dépasse une pleine, les prix tranchent quand ils forment deux groupes nets. Sinon null.
 */
function sortTariffs(lines: EnergyLine[]): EnergyLine[] | null {
  const priced = lines.filter((l) => l.kind !== "base" && l.price != null);
  const prices = (kind: EnergyLine["kind"]) => priced.filter((l) => l.kind === kind).map((l) => l.price!);
  const hp = prices("hp"), hc = prices("hc");
  if (!hp.length || !hc.length || Math.max(...hc) < Math.min(...hp)) return lines;
  if (priced.length < lines.length) return null;
  const sorted = priced.map((l) => l.price!).sort((a, b) => a - b);
  const cut = sorted.slice(1).reduce((best, p, i) => p / sorted[i] > sorted[best + 1] / sorted[best] ? i : best, 0);
  const low = sorted[cut], high = sorted[cut + 1];
  // L'écart entre les deux groupes doit dépasser nettement les variations à l'intérieur de chacun.
  if (high / low < 1.2 || high / low < 1.1 * Math.max(low / sorted[0], sorted[sorted.length - 1] / high)) return null;
  return lines.map((l) => ({ ...l, kind: l.price! >= high ? "hp" : "hc" }));
}

export function energyFromLines(parts: EnergyEvidence[]): EnergyRead {
  const batches = parts.map((p) => p.lines).filter((l) => l.length);
  // Moins d'un kWh : c'est le prix de la taxe, lu à la place de la quantité.
  const taxed = parts.map((p) => p.taxed).filter((v): v is number => v != null && v >= 1);
  const printed = parts.map((p) => p.printed).filter((v): v is number => v != null && v > 0);
  const isTaxed = (kwh: number) => taxed.some((t) => near(t, kwh, 1)) || (taxed.length > 1 && near(total(taxed), kwh, 1));
  // Sans ligne utilisable, les kWh taxés sont la consommation, écrite ailleurs.
  const withoutLines = (): EnergyRead => ({
    lines: [], kwh: taxed.length && taxed.every((t) => near(t, taxed[0], 1)) ? taxed[0] : null, hp: null, hc: null,
    proven: false, doubt: taxed.length > 0 && printed.length > 0 && !printed.some(isTaxed),
  });
  if (!batches.length) return withoutLines();
  // Une ligne répétée sur une autre page est un rappel ; deux lignes identiques du même tableau sont deux lignes.
  const union: EnergyLine[] = [];
  for (const batch of batches) {
    const known = [...union];
    union.push(...batch.filter((line) => !known.some((k) => same(k, line))));
  }
  // Fourniture et acheminement facturés à part : les mêmes kWh y figurent deux fois.
  const once = (lines: EnergyLine[]) => lines.filter((l, i) => lines.findIndex((k) => k.kind === l.kind && k.kwh === l.kwh) === i);
  const full = (lines: EnergyLine[]) => lines.filter((l) => l.kwh !== 0);
  const candidates = [union, ...batches, once(union), ...batches.map(once)].map(full);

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
    return lines.length > 0 && holds && (sure || (written && !against));
  });
  if (!proven && full(union).length < union.length) return withoutLines();
  const kept = proven ?? union, { holds, written, against } = check(kept);
  const sorted = sortTariffs(kept), lines = sorted ?? kept;
  const sum = (kind: EnergyLine["kind"]) => total(lines.filter((l) => l.kind === kind).map((l) => l.kwh));
  const labelled = ["hp", "hc"].every((kind) => lines.some((l) => l.kind === kind)) && lines.every((l) => l.kind !== "base"), split = labelled && sorted != null;
  return {
    lines, kwh: total(lines.map((l) => l.kwh)), hp: split ? sum("hp") : null, hc: split ? sum("hc") : null,
    proven: proven != null,
    // Des lignes en Base que rien ne vérifie ne font pas douter d'un total écrit.
    doubt: !proven && (holds || labelled) && (against || (printed.length > 0 && !written)),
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
