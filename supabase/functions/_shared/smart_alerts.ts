// Logique pure des notifications intelligentes (aucune I/O Supabase).

export const SMART_ALERT_TYPES = [
  "price_increase",
  "savings_opportunity",
  "contract_deadline",
  "bill_expected",
  "monthly_digest",
  "letter_followup",
  "quota_reset",
  // Rappels d’engagement (cf. engagement.ts) : relance commerciale vers Premium
  // (uniquement avec accord explicite) et rappel de scan (utilitaire).
  "premium_nudge",
  "scan_reminder",
] as const;

export type SmartAlertType = typeof SMART_ALERT_TYPES[number];
export type DigestFrequency = "immediate" | "daily" | "weekly" | "monthly" | "off";

export interface NotificationPreferences {
  enabled_types: SmartAlertType[];
  digest_frequency: DigestFrequency;
  scan_reminders_enabled: boolean;
  deadline_reminders_enabled: boolean;
  price_threshold_percent: number;
  price_threshold_amount: number;
  quiet_hours_start: string | null;
  quiet_hours_end: string | null;
  timezone: string;
  /** Accord explicite pour les notifications commerciales (Apple 4.5.4). */
  marketing_opt_in: boolean;
}

export const DEFAULT_NOTIFICATION_PREFERENCES: NotificationPreferences = {
  enabled_types: [...SMART_ALERT_TYPES],
  digest_frequency: "immediate",
  scan_reminders_enabled: true,
  deadline_reminders_enabled: true,
  price_threshold_percent: 5,
  price_threshold_amount: 1,
  quiet_hours_start: null,
  quiet_hours_end: null,
  timezone: "UTC",
  marketing_opt_in: false,
};

export interface AlertLike {
  type: SmartAlertType;
  payload?: Record<string, unknown> | null;
  deep_link?: string | null;
}

const ALLOWED_DEEP_LINKS = new Set([
  "/",
  "/scan",
  "/alertes",
  "/premium",
  "/notifications",
]);

export function isAllowedDeepLink(value: unknown): value is string {
  if (typeof value !== "string" || value.length > 300) return false;
  const [path, query, ...rest] = value.split("?");
  return ALLOWED_DEEP_LINKS.has(path) && rest.length === 0 &&
    (query == null || /^[A-Za-z0-9_=&%.-]+$/.test(query));
}

export function preferenceAllows(
  type: SmartAlertType,
  preferences: NotificationPreferences,
): boolean {
  // Types d’engagement : pilotés par des réglages explicites, indépendamment de
  // enabled_types (les lignes existantes ont été créées avant ces types).
  if (type === "premium_nudge") return preferences.marketing_opt_in === true;
  if (type === "scan_reminder") return preferences.scan_reminders_enabled;
  if (!preferences.enabled_types.includes(type)) return false;
  if (type === "contract_deadline" && !preferences.deadline_reminders_enabled) return false;
  if (type === "bill_expected" && !preferences.scan_reminders_enabled) return false;
  if (type === "monthly_digest" && preferences.digest_frequency === "off") return false;
  return true;
}

function asNumber(value: unknown): number | null {
  const parsed = typeof value === "number"
    ? value
    : typeof value === "string"
    ? Number(value)
    : Number.NaN;
  return Number.isFinite(parsed) ? parsed : null;
}

export function passesPriceThreshold(
  payload: Record<string, unknown> | null | undefined,
  preferences: NotificationPreferences,
): boolean {
  const percent = asNumber(payload?.delta_pct);
  const amount = asNumber(payload?.delta_monthly);
  return percent != null && amount != null &&
    Math.abs(percent * 100) >= preferences.price_threshold_percent &&
    Math.abs(amount) >= preferences.price_threshold_amount;
}

function minuteFromTime(value: string | null): number | null {
  if (!value) return null;
  const match = /^(\d{2}):(\d{2})/.exec(value);
  if (!match) return null;
  const hour = Number(match[1]);
  const minute = Number(match[2]);
  return hour <= 23 && minute <= 59 ? hour * 60 + minute : null;
}

export function localMinuteOfDay(now: Date, timezone: string): number {
  try {
    const parts = new Intl.DateTimeFormat("en-GB", {
      timeZone: timezone,
      hour: "2-digit",
      minute: "2-digit",
      hourCycle: "h23",
    }).formatToParts(now);
    const hour = Number(parts.find((part) => part.type === "hour")?.value ?? 0);
    const minute = Number(parts.find((part) => part.type === "minute")?.value ?? 0);
    return hour * 60 + minute;
  } catch {
    return now.getUTCHours() * 60 + now.getUTCMinutes();
  }
}

export function isQuietMinute(
  localMinute: number,
  preferences: NotificationPreferences,
): boolean {
  const start = minuteFromTime(preferences.quiet_hours_start);
  const end = minuteFromTime(preferences.quiet_hours_end);
  if (start == null || end == null || start === end) return false;
  return start < end
    ? localMinute >= start && localMinute < end
    : localMinute >= start || localMinute < end;
}

export function nextOutsideQuietHours(
  now: Date,
  preferences: NotificationPreferences,
): Date {
  if (!isQuietMinute(localMinuteOfDay(now, preferences.timezone), preferences)) return now;
  for (let minute = 1; minute <= 1_560; minute++) {
    const candidate = new Date(now.getTime() + minute * 60_000);
    if (!isQuietMinute(localMinuteOfDay(candidate, preferences.timezone), preferences)) {
      return candidate;
    }
  }
  return new Date(now.getTime() + 86_400_000);
}

export type DeliveryDecisionReason =
  | "type_disabled"
  | "invalid_deep_link"
  | "below_threshold"
  | "digest_only"
  | "quiet_hours";

export function deliveryDecision(
  alert: AlertLike,
  preferences: NotificationPreferences,
  now: Date,
): { allowed: boolean; deliverAt: Date | null; reason?: DeliveryDecisionReason } {
  if (!preferenceAllows(alert.type, preferences)) {
    return { allowed: false, deliverAt: null, reason: "type_disabled" };
  }
  if (!isAllowedDeepLink(alert.deep_link ?? "/alertes")) {
    return { allowed: false, deliverAt: null, reason: "invalid_deep_link" };
  }
  if (alert.type === "price_increase" && !passesPriceThreshold(alert.payload, preferences)) {
    return { allowed: false, deliverAt: null, reason: "below_threshold" };
  }
  if (
    alert.type !== "monthly_digest" &&
    preferences.digest_frequency !== "immediate" &&
    (alert.type === "savings_opportunity" || alert.type === "bill_expected")
  ) {
    return { allowed: false, deliverAt: null, reason: "digest_only" };
  }
  const deliverAt = nextOutsideQuietHours(now, preferences);
  return {
    allowed: true,
    deliverAt,
    reason: deliverAt.getTime() > now.getTime() ? "quiet_hours" : undefined,
  };
}

export interface RecurringBillRow {
  id: string;
  user_id: string;
  category: string;
  provider_raw_name?: string | null;
  due_date?: string | null;
  issue_date?: string | null;
  created_at?: string | null;
  total_amount_incl_tax?: number | string | null;
}

export interface RecurringEstimate {
  userId: string;
  category: string;
  provider: string;
  sourceBillIds: string[];
  occurrenceCount: number;
  estimatedDueDate: string;
  estimatedAmount: number | null;
  intervalDays: number;
  estimated: true;
}

function dateOnly(value: string | null | undefined): Date | null {
  if (!value) return null;
  const date = new Date(`${value.slice(0, 10)}T12:00:00Z`);
  return Number.isNaN(date.getTime()) ? null : date;
}

function isoDate(date: Date): string {
  return date.toISOString().slice(0, 10);
}

function median(values: number[]): number {
  const sorted = [...values].sort((a, b) => a - b);
  const middle = Math.floor(sorted.length / 2);
  return sorted.length % 2
    ? sorted[middle]
    : (sorted[middle - 1] + sorted[middle]) / 2;
}

/**
 * Estime la prochaine facture uniquement à partir d'au moins trois occurrences
 * datées du même utilisateur, fournisseur et catégorie. L'estimation reste
 * explicitement marquée et n'est retenue que si les intervalles sont cohérents.
 */
export function recurringBillEstimates(
  bills: RecurringBillRow[],
  now: Date,
  horizonDays = 14,
): RecurringEstimate[] {
  const groups = new Map<string, RecurringBillRow[]>();
  for (const bill of bills) {
    const provider = (bill.provider_raw_name ?? "").trim().toLowerCase().replace(/\s+/g, " ");
    if (!provider) continue;
    const key = `${bill.user_id}|${bill.category}|${provider}`;
    groups.set(key, [...(groups.get(key) ?? []), bill]);
  }

  const output: RecurringEstimate[] = [];
  const today = dateOnly(isoDate(now))!;
  const horizon = new Date(today.getTime() + horizonDays * 86_400_000);

  for (const rows of groups.values()) {
    const dated = rows
      .map((bill) => ({
        bill,
        date: dateOnly(bill.due_date) ?? dateOnly(bill.issue_date) ?? dateOnly(bill.created_at),
      }))
      .filter((item): item is { bill: RecurringBillRow; date: Date } => item.date != null)
      .sort((a, b) => a.date.getTime() - b.date.getTime());
    if (dated.length < 3) continue;

    const intervals = dated.slice(1).map((item, index) =>
      Math.round((item.date.getTime() - dated[index].date.getTime()) / 86_400_000)
    ).filter((interval) => interval > 0);
    if (intervals.length < 2) continue;

    const intervalDays = Math.round(median(intervals));
    if (intervalDays < 20 || intervalDays > 400) continue;
    const tolerance = Math.max(7, Math.round(intervalDays * 0.25));
    if (intervals.some((interval) => Math.abs(interval - intervalDays) > tolerance)) continue;

    const latest = dated.at(-1)!;
    const projected = new Date(latest.date.getTime() + intervalDays * 86_400_000);
    if (projected < today || projected > horizon) continue;

    const amounts = dated
      .map((item) => asNumber(item.bill.total_amount_incl_tax))
      .filter((amount): amount is number => amount != null && amount > 0);

    output.push({
      userId: latest.bill.user_id,
      category: latest.bill.category,
      provider: latest.bill.provider_raw_name!.trim(),
      sourceBillIds: dated.map((item) => item.bill.id),
      occurrenceCount: dated.length,
      estimatedDueDate: isoDate(projected),
      estimatedAmount: amounts.length ? Number(median(amounts).toFixed(2)) : null,
      intervalDays,
      estimated: true,
    });
  }
  return output;
}

function localDate(now: Date, timezone: string): string {
  try {
    const parts = new Intl.DateTimeFormat("en-CA", {
      timeZone: timezone,
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).formatToParts(now);
    const value = (type: string) => parts.find((part) => part.type === type)?.value ?? "";
    return `${value("year")}-${value("month")}-${value("day")}`;
  } catch {
    return isoDate(now);
  }
}

export function digestBucket(
  now: Date,
  frequency: DigestFrequency,
  timezone = "UTC",
): string | null {
  const date = localDate(now, timezone);
  if (frequency === "off" || frequency === "immediate") return null;
  if (frequency === "daily") return date;
  if (frequency === "monthly") return date.slice(0, 7);
  const monday = new Date(`${date}T12:00:00Z`);
  const day = monday.getUTCDay() || 7;
  monday.setUTCDate(monday.getUTCDate() - day + 1);
  return isoDate(monday);
}

/** Prochaine frontière locale de digest, à 08:00 dans le fuseau utilisateur. */
export function nextDigestAt(
  now: Date,
  frequency: DigestFrequency,
  timezone: string,
): Date | null {
  if (frequency === "off" || frequency === "immediate") return null;
  const currentBucket = digestBucket(now, frequency, timezone);
  const rounded = new Date(Math.ceil((now.getTime() + 1) / 900_000) * 900_000);
  for (let step = 0; step < 4_000; step++) {
    const candidate = new Date(rounded.getTime() + step * 900_000);
    if (localMinuteOfDay(candidate, timezone) !== 8 * 60) continue;
    if (digestBucket(candidate, frequency, timezone) !== currentBucket) return candidate;
  }
  return null;
}
