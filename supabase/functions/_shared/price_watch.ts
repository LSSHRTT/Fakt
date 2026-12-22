// Logique PURE de surveillance des prix côté serveur (aucune I/O).
// Port fidèle de la détection Flutter (lib/core/price_watch/price_increase.dart)
// pour la « Surveillance 24/7 » : un cron recompare périodiquement la DERNIÈRE
// facture de chaque catégorie d'un utilisateur à la PRÉCÉDENTE (même catégorie),
// sur une base MENSUELLE normalisée, et ne signale qu'au-delà de seuils
// significatifs (anti fausse alerte, cf. docs/04).
//
// I/O (requêtes + écriture des alertes) : watch-prices/index.ts.
// Exécuter les tests : node --experimental-strip-types --test price_watch.test.ts

/** Base de normalisation d'un montant en équivalent mensuel. */
export type PriceBasis = "subscription" | "period" | "raw";

/** Ligne facture minimale nécessaire à la surveillance. */
export interface BillRow {
  id: string;
  category: string;
  provider_raw_name?: string | null;
  total_amount_incl_tax?: number | string | null;
  subscription_monthly?: number | string | null;
  period_start?: string | null;
  period_end?: string | null;
  issue_date?: string | null;
  created_at?: string | null;
}

export interface MonthlyAmount {
  value: number;
  basis: PriceBasis;
}

/** Hausse détectée (mêmes champs que le modèle Flutter). */
export interface PriceIncrease {
  category: string;
  previousMonthly: number;
  currentMonthly: number;
  currentBillId: string;
  previousBillId: string;
  previousDate: string | null;
  previousProvider: string | null;
}

export function deltaMonthly(inc: PriceIncrease): number {
  return inc.currentMonthly - inc.previousMonthly;
}

export function deltaPct(inc: PriceIncrease): number {
  return inc.previousMonthly > 0 ? deltaMonthly(inc) / inc.previousMonthly : 0;
}

function asNumber(v: unknown): number {
  if (typeof v === "number") return Number.isFinite(v) ? v : 0;
  if (typeof v === "string") {
    const n = Number(v);
    return Number.isFinite(n) ? n : 0;
  }
  return 0;
}

function asTime(v: unknown): number | null {
  if (typeof v !== "string" || !v) return null;
  const t = Date.parse(v);
  return Number.isNaN(t) ? null : t;
}

/** Nombre de jours de la période (null si inconnue/incohérente). */
function periodDays(start: unknown, end: unknown): number | null {
  const s = asTime(start);
  const e = asTime(end);
  if (s != null && e != null) {
    const d = Math.round((e - s) / 86_400_000);
    if (d > 0) return d;
  }
  return null;
}

/** Date de référence : fin de période, sinon émission, sinon création. */
export function billTime(b: BillRow): number | null {
  return asTime(b.period_end) ?? asTime(b.issue_date) ?? asTime(b.created_at);
}

/** Équivalent mensuel d'une facture (avec sa base), ou null si non normalisable. */
export function monthlyEquivalent(b: BillRow): MonthlyAmount | null {
  const monthly = asNumber(b.subscription_monthly);
  if (monthly > 0) return { value: monthly, basis: "subscription" };

  const total = asNumber(b.total_amount_incl_tax);
  if (total <= 0) return null;

  const days = periodDays(b.period_start, b.period_end);
  if (days != null) return { value: total * (30 / days), basis: "period" };
  return { value: total, basis: "raw" };
}

/**
 * Détecte une hausse de `current` vs la facture PRÉCÉDENTE de la même catégorie
 * dans `history`. Garde-fous : mêmes bases comparables uniquement ; seuils
 * `minPct` (+5 %) ET `minAbs` (1 €/mois) ; antériorité stricte quand les deux
 * dates sont connues. Renvoie null si pas de comparaison fiable ou pas de hausse.
 */
export function detectIncrease(
  current: BillRow,
  history: BillRow[],
  minPct = 0.05,
  minAbs = 1.0,
): PriceIncrease | null {
  const category = (current.category ?? "").toString();
  if (!category) return null;

  const cur = monthlyEquivalent(current);
  if (!cur) return null;

  const curTime = billTime(current);

  let best: BillRow | null = null;
  let bestAmount: MonthlyAmount | null = null;
  let bestTime: number | null = null;

  for (const b of history) {
    if ((b.category ?? "").toString() !== category) continue;
    if (b.id === current.id) continue;

    const amount = monthlyEquivalent(b);
    if (!amount || amount.basis !== cur.basis) continue; // bases comparables

    const t = billTime(b);
    // Antériorité stricte quand les deux dates sont connues.
    if (curTime != null && t != null && t >= curTime) continue;

    // Garde la plus récente des antérieures ; date connue prime sur inconnue.
    const moreRecent = t != null && (bestTime == null || t > bestTime);
    if (best == null || moreRecent) {
      best = b;
      bestAmount = amount;
      bestTime = t;
    }
  }

  if (!best || !bestAmount) return null;

  const prev = bestAmount.value;
  const delta = cur.value - prev;
  if (prev <= 0) return null;
  if (delta < minAbs) return null;
  if (delta / prev < minPct) return null;

  const prevProvider = (best.provider_raw_name ?? "").toString();
  return {
    category,
    previousMonthly: prev,
    currentMonthly: cur.value,
    currentBillId: current.id,
    previousBillId: best.id,
    previousDate: bestTime != null ? new Date(bestTime).toISOString() : null,
    previousProvider: prevProvider !== "" ? prevProvider : null,
  };
}

/**
 * Regroupe les factures d'UN utilisateur par catégorie et détecte, pour chaque
 * catégorie, une éventuelle hausse de la plus récente vs les précédentes.
 * `bills` peut être dans n'importe quel ordre.
 */
export function detectIncreasesForUser(
  bills: BillRow[],
  minPct = 0.05,
  minAbs = 1.0,
): PriceIncrease[] {
  const byCat = new Map<string, BillRow[]>();
  for (const b of bills) {
    const c = (b.category ?? "").toString();
    if (!c) continue;
    const list = byCat.get(c);
    if (list) list.push(b);
    else byCat.set(c, [b]);
  }

  const out: PriceIncrease[] = [];
  for (const [, rows] of byCat) {
    if (rows.length < 2) continue; // besoin d'au moins 2 factures pour comparer

    // La « courante » = la plus récente de la catégorie.
    let current = rows[0];
    let currentT = billTime(current);
    for (const r of rows) {
      const t = billTime(r);
      if (t != null && (currentT == null || t > currentT)) {
        current = r;
        currentT = t;
      }
    }

    const inc = detectIncrease(current, rows, minPct, minAbs);
    if (inc) out.push(inc);
  }
  return out;
}
