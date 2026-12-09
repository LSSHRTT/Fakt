// Génère des alertes uniquement depuis des données Supabase existantes.
// Aucun montant, aucune date contractuelle et aucune occurrence ne sont inventés.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  DEFAULT_NOTIFICATION_PREFERENCES,
  digestBucket,
  nextDigestAt,
  preferenceAllows,
  recurringBillEstimates,
  type DigestFrequency,
  type NotificationPreferences,
  type RecurringBillRow,
  type SmartAlertType,
} from "../_shared/smart_alerts.ts";
import { type EngagementType, planEngagement } from "../_shared/engagement.ts";

type AlertCandidate = {
  user_id: string;
  type: SmartAlertType;
  idempotency_key: string;
  title: string;
  body: string;
  deep_link: string;
  refs: Record<string, unknown>;
  payload: Record<string, unknown>;
  scheduled_for?: string;
  expires_at?: string;
};

type BillRow = RecurringBillRow & {
  engagement_end_date?: string | null;
};

type SavingsActionRow = {
  id: string;
  user_id: string;
  bill_id: string;
  title: string;
  estimated_savings: number | string | null;
  status: string;
};

type GeneratedLetterRow = {
  id: string;
  user_id: string;
  bill_id: string | null;
  action_id: string | null;
  letter_type: string;
};

type LetterFollowupRow = {
  id: string;
  user_id: string;
  generated_letter_id: string;
  follow_up_at: string;
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function dateOnly(value: string | null | undefined): Date | null {
  if (!value) return null;
  const date = new Date(`${value.slice(0, 10)}T12:00:00Z`);
  return Number.isNaN(date.getTime()) ? null : date;
}

function daysUntil(today: Date, value: string | null | undefined): number | null {
  const date = dateOnly(value);
  return date == null ? null : Math.round((date.getTime() - today.getTime()) / 86_400_000);
}

function preferencesFrom(row: Record<string, unknown> | undefined): NotificationPreferences {
  if (!row) return { ...DEFAULT_NOTIFICATION_PREFERENCES };
  const enabled = Array.isArray(row.enabled_types)
    ? row.enabled_types.filter((value): value is SmartAlertType =>
      typeof value === "string" && DEFAULT_NOTIFICATION_PREFERENCES.enabled_types.includes(value as SmartAlertType)
    )
    : DEFAULT_NOTIFICATION_PREFERENCES.enabled_types;
  return {
    ...DEFAULT_NOTIFICATION_PREFERENCES,
    enabled_types: enabled,
    digest_frequency: String(row.digest_frequency ?? "immediate") as DigestFrequency,
    scan_reminders_enabled: row.scan_reminders_enabled !== false,
    deadline_reminders_enabled: row.deadline_reminders_enabled !== false,
    price_threshold_percent: Number(row.price_threshold_percent ?? 5),
    price_threshold_amount: Number(row.price_threshold_amount ?? 1),
    quiet_hours_start: row.quiet_hours_start == null ? null : String(row.quiet_hours_start),
    quiet_hours_end: row.quiet_hours_end == null ? null : String(row.quiet_hours_end),
    timezone: String(row.timezone ?? "UTC"),
    marketing_opt_in: row.marketing_opt_in === true,
  };
}

type PageResult<T> = {
  data: T[] | null;
  error: { message: string } | null;
};

async function allRows<T>(
  page: (from: number, to: number) => PromiseLike<PageResult<T>>,
): Promise<PageResult<T>> {
  const rows: T[] = [];
  const pageSize = 1_000;
  for (let from = 0;; from += pageSize) {
    const result = await page(from, from + pageSize - 1);
    if (result.error) return { data: null, error: result.error };
    const batch = result.data ?? [];
    rows.push(...batch);
    if (batch.length < pageSize) return { data: rows, error: null };
  }
}

Deno.serve(async (request) => {
  const secret = Deno.env.get("SMART_ALERTS_CRON_SECRET");
  if (!secret || request.headers.get("x-cron-secret") !== secret) {
    return json({ error: "unauthorized" }, 401);
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const now = new Date();
  const today = dateOnly(now.toISOString())!;
  const confirmedSavingsCutoff = new Date(now.getTime() - 40 * 86_400_000).toISOString();

  const [billsResult, actionsResult, lettersResult, followupsResult, savingsResult, prefsResult] =
    await Promise.all([
      allRows<BillRow>((from, to) =>
        admin.from("bills").select(
          "id,user_id,category,provider_raw_name,total_amount_incl_tax,due_date," +
            "engagement_end_date,issue_date,created_at",
        ).range(from, to)
      ),
      allRows<SavingsActionRow>((from, to) =>
        admin.from("savings_actions").select(
          "id,user_id,bill_id,title,estimated_savings,status",
        ).in("status", ["suggested", "in_progress"]).range(from, to)
      ),
      allRows<GeneratedLetterRow>((from, to) =>
        admin.from("generated_letters").select("id,user_id,bill_id,action_id,letter_type")
          .range(from, to)
      ),
      allRows<LetterFollowupRow>((from, to) =>
        admin.from("letter_followups").select("id,user_id,generated_letter_id,follow_up_at")
          .eq("status", "pending").lte("follow_up_at", now.toISOString()).range(from, to)
      ),
      allRows<{ user_id: string; amount: number | string; confirmed_at: string }>((from, to) =>
        admin.from("confirmed_savings").select("user_id,amount,confirmed_at")
          .gte("confirmed_at", confirmedSavingsCutoff).range(from, to)
      ),
      allRows<Record<string, unknown>>((from, to) =>
        admin.from("notification_preferences").select("*").range(from, to)
      ),
    ]);

  const error = billsResult.error ?? actionsResult.error ?? lettersResult.error ??
    followupsResult.error ?? savingsResult.error ?? prefsResult.error;
  if (error) return json({ error: error.message }, 500);

  const bills = (billsResult.data ?? []) as BillRow[];
  const preferenceMap = new Map<string, NotificationPreferences>();
  for (const row of prefsResult.data ?? []) {
    preferenceMap.set(String(row.user_id), preferencesFrom(row));
  }
  const getPreferences = (userId: string) =>
    preferenceMap.get(userId) ?? { ...DEFAULT_NOTIFICATION_PREFERENCES };

  const candidates: AlertCandidate[] = [];

  // Échéances réelles extraites des factures.
  for (const bill of bills) {
    const preferences = getPreferences(bill.user_id);
    const dueIn = daysUntil(today, bill.due_date);
    if (
      dueIn != null && dueIn >= 0 && dueIn <= 7 &&
      preferenceAllows("contract_deadline", preferences)
    ) {
      candidates.push({
        user_id: bill.user_id,
        type: "contract_deadline",
        idempotency_key: `bill:${bill.id}:due:${bill.due_date}`,
        title: "Échéance de facture à venir",
        body: `${bill.provider_raw_name?.trim() || "Ta facture"} arrive à échéance le ${bill.due_date}.`,
        deep_link: "/alertes",
        refs: { bill_id: bill.id },
        payload: { deadline_kind: "due_date", due_date: bill.due_date, days_remaining: dueIn },
        expires_at: new Date(dateOnly(bill.due_date)!.getTime() + 86_400_000).toISOString(),
      });
    }

    const engagementIn = daysUntil(today, bill.engagement_end_date);
    if (
      engagementIn != null && engagementIn >= 0 && engagementIn <= 30 &&
      preferenceAllows("contract_deadline", preferences)
    ) {
      candidates.push({
        user_id: bill.user_id,
        type: "contract_deadline",
        idempotency_key: `bill:${bill.id}:engagement:${bill.engagement_end_date}`,
        title: "Fin d’engagement à venir",
        body: `Ton engagement ${bill.provider_raw_name?.trim() || "contractuel"} se termine le ${bill.engagement_end_date}.`,
        deep_link: "/alertes",
        refs: { bill_id: bill.id },
        payload: {
          deadline_kind: "engagement_end_date",
          engagement_end_date: bill.engagement_end_date,
          days_remaining: engagementIn,
        },
        expires_at: new Date(dateOnly(bill.engagement_end_date)!.getTime() + 86_400_000).toISOString(),
      });
    }
  }

  // Opportunités issues uniquement d'actions déjà calculées par compare-bill.
  for (const action of (actionsResult.data ?? []) as SavingsActionRow[]) {
    const amount = Number(action.estimated_savings);
    if (!(amount > 0) || !preferenceAllows("savings_opportunity", getPreferences(action.user_id))) {
      continue;
    }
    candidates.push({
      user_id: action.user_id,
      type: "savings_opportunity",
      idempotency_key: `action:${action.id}`,
      title: "Économie repérée",
      body: `${action.title} (${amount.toFixed(0)} €/an estimés).`,
      deep_link: "/alertes",
      refs: { action_id: action.id, bill_id: action.bill_id },
      payload: { estimated_savings: amount, status: action.status, estimated: true },
    });
  }

  // Suivis explicitement programmés, reliés à une vraie lettre générée.
  const letters = new Map(
    ((lettersResult.data ?? []) as GeneratedLetterRow[]).map((letter) => [letter.id, letter]),
  );
  for (const followup of (followupsResult.data ?? []) as LetterFollowupRow[]) {
    const letter = letters.get(followup.generated_letter_id);
    if (!letter || letter.user_id !== followup.user_id) continue;
    if (!preferenceAllows("letter_followup", getPreferences(followup.user_id))) continue;
    candidates.push({
      user_id: followup.user_id,
      type: "letter_followup",
      idempotency_key: `followup:${followup.id}:${followup.follow_up_at}`,
      title: "Suivi de ton courrier",
      body: `Il est temps de vérifier la réponse à ton courrier ${letter.letter_type}.`,
      deep_link: "/alertes",
      refs: {
        followup_id: followup.id,
        generated_letter_id: letter.id,
        bill_id: letter.bill_id,
        action_id: letter.action_id,
      },
      payload: { follow_up_at: followup.follow_up_at },
    });
  }

  // Factures attendues : au moins trois occurrences réelles, estimation explicite.
  for (const estimate of recurringBillEstimates(bills, now, 14)) {
    if (!preferenceAllows("bill_expected", getPreferences(estimate.userId))) continue;
    candidates.push({
      user_id: estimate.userId,
      type: "bill_expected",
      idempotency_key: `recurrence:${estimate.sourceBillIds.at(-1)}:${estimate.estimatedDueDate}`,
      title: "Facture attendue (estimation)",
      body: `${estimate.provider} pourrait émettre une facture vers le ${estimate.estimatedDueDate}. Cette date est estimée à partir de ${estimate.occurrenceCount} occurrences.`,
      deep_link: "/scan",
      refs: { source_bill_ids: estimate.sourceBillIds },
      payload: {
        category: estimate.category,
        provider: estimate.provider,
        occurrence_count: estimate.occurrenceCount,
        estimated_due_date: estimate.estimatedDueDate,
        estimated_amount: estimate.estimatedAmount,
        interval_days: estimate.intervalDays,
        estimated: true,
      },
      expires_at: new Date(dateOnly(estimate.estimatedDueDate)!.getTime() + 2 * 86_400_000)
        .toISOString(),
    });
  }

  // Un digest ne résume que les candidats réels ci-dessus et les économies
  // confirmées existantes. Aucun quota_reset n'est généré : le schéma actuel ne
  // contient aucune source de vérité de quota/réinitialisation.
  const candidateCounts = new Map<string, number>();
  for (const candidate of candidates) {
    candidateCounts.set(candidate.user_id, (candidateCounts.get(candidate.user_id) ?? 0) + 1);
  }
  const confirmedByUser = new Map<string, number>();
  for (const saving of savingsResult.data ?? []) {
    const amount = Number(saving.amount);
    if (Number.isFinite(amount)) {
      const userId = String(saving.user_id);
      confirmedByUser.set(userId, (confirmedByUser.get(userId) ?? 0) + amount);
    }
  }

  for (const [userId, itemCount] of candidateCounts) {
    const preferences = getPreferences(userId);
    const bucket = digestBucket(now, preferences.digest_frequency, preferences.timezone);
    const scheduledFor = nextDigestAt(now, preferences.digest_frequency, preferences.timezone);
    if (!bucket || !scheduledFor || !preferenceAllows("monthly_digest", preferences)) continue;
    const confirmedAmount = Number((confirmedByUser.get(userId) ?? 0).toFixed(2));
    candidates.push({
      user_id: userId,
      type: "monthly_digest",
      idempotency_key: `${preferences.digest_frequency}:${bucket}`,
      title: "Ton point contrats",
      body: `${itemCount} élément${itemCount > 1 ? "s" : ""} réel${itemCount > 1 ? "s" : ""} à vérifier.`,
      deep_link: "/alertes",
      refs: {},
      payload: {
        digest_frequency: preferences.digest_frequency,
        bucket,
        item_count: itemCount,
        confirmed_savings: confirmedAmount,
      },
      scheduled_for: scheduledFor.toISOString(),
    });
  }

  // Rappels d’engagement (deux rythmes : gratuit / Premium). Hors digest.
  const engagementSince = new Date(now.getTime() - 365 * 86_400_000).toISOString();
  const [profilesResult, engagementResult] = await Promise.all([
    allRows<{ id: string; is_premium: boolean | null; premium_expires_at: string | null; created_at: string }>(
      (from, to) => admin.from("profiles").select("id,is_premium,premium_expires_at,created_at").range(from, to),
    ),
    allRows<{ user_id: string; type: EngagementType; created_at: string }>((from, to) =>
      admin.from("alerts").select("user_id,type,created_at")
        .in("type", ["premium_nudge", "scan_reminder"])
        .gte("created_at", engagementSince).range(from, to)
    ),
  ]);
  const engagementError = profilesResult.error ?? engagementResult.error;
  if (engagementError) return json({ error: engagementError.message }, 500);

  const lastScanByUser = new Map<string, string>();
  for (const bill of bills) {
    if (!bill.created_at) continue;
    const previous = lastScanByUser.get(bill.user_id);
    if (!previous || bill.created_at > previous) lastScanByUser.set(bill.user_id, bill.created_at);
  }
  const bestSavingByUser = new Map<string, number>();
  for (const action of (actionsResult.data ?? []) as SavingsActionRow[]) {
    const amount = Number(action.estimated_savings);
    if (amount > (bestSavingByUser.get(action.user_id) ?? 0)) bestSavingByUser.set(action.user_id, amount);
  }
  const recentCutoff = now.getTime() - 14 * 86_400_000;
  const engagementByUser = new Map<string, { recent: { type: EngagementType; at: string }[]; nudges: number }>();
  for (const row of engagementResult.data ?? []) {
    const entry = engagementByUser.get(row.user_id) ?? { recent: [], nudges: 0 };
    if (row.type === "premium_nudge") entry.nudges++;
    if (new Date(row.created_at).getTime() >= recentCutoff) entry.recent.push({ type: row.type, at: row.created_at });
    engagementByUser.set(row.user_id, entry);
  }

  let engagementCreated = 0;
  for (const profile of profilesResult.data ?? []) {
    const preferences = getPreferences(profile.id);
    const history = engagementByUser.get(profile.id) ?? { recent: [], nudges: 0 };
    const isPremium = profile.is_premium === true &&
      (!profile.premium_expires_at || new Date(profile.premium_expires_at).getTime() > now.getTime());
    const candidate = planEngagement({
      userId: profile.id,
      isPremium,
      signedUpAt: profile.created_at,
      lastScanAt: lastScanByUser.get(profile.id) ?? null,
      marketingOptIn: preferences.marketing_opt_in,
      scanRemindersEnabled: preferences.scan_reminders_enabled,
      timezone: preferences.timezone,
      recent: history.recent,
      nudgeCount: history.nudges,
      bestAnnualSaving: bestSavingByUser.get(profile.id) ?? null,
    }, now);
    if (candidate) {
      candidates.push(candidate);
      engagementCreated++;
    }
  }

  let inserted = 0;
  if (candidates.length > 0) {
    // Uniformise les colonnes du bulk upsert : PostgREST ne doit jamais
    // matérialiser scheduled_for à NULL pour les alertes non-digest.
    const rows = candidates.map((candidate) => ({
      ...candidate,
      scheduled_for: candidate.scheduled_for ?? now.toISOString(),
    }));
    const { data, error: insertError } = await admin.from("alerts").upsert(rows, {
      onConflict: "user_id,type,idempotency_key",
      ignoreDuplicates: false,
      defaultToNull: false,
    }).select("id");
    if (insertError) return json({ error: insertError.message }, 500);
    inserted = data?.length ?? 0;
  }

  return json({
    ok: true,
    ran_at: now.toISOString(),
    real_bills_scanned: bills.length,
    candidates: candidates.length,
    alerts_upserted: inserted,
    engagement_candidates: engagementCreated,
    quota_reset_created: 0,
    quota_reset_note: "Aucune source de vérité de quota n'existe dans le schéma actuel.",
  });
});
