// Surveillance 24/7 : conserve price_alerts et crée en parallèle l'alerte
// générique price_increase, sans modifier le contrat historique du feed.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { detectIncreasesForUser, type BillRow } from "../_shared/price_watch.ts";
import { categoryLabel, premiumUserIds } from "../_shared/watch.ts";
import {
  DEFAULT_NOTIFICATION_PREFERENCES,
  type SmartAlertType,
} from "../_shared/smart_alerts.ts";

interface OwnedBill extends BillRow {
  user_id: string;
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

type PageResult<T> = { data: T[] | null; error: { message: string } | null };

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
  const secret = Deno.env.get("WATCH_CRON_SECRET");
  if (secret && request.headers.get("x-cron-secret") !== secret) {
    return json({ error: "unauthorized" }, 401);
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const cutoff = new Date(Date.now() - 550 * 86_400_000).toISOString().slice(0, 10);

  const [billsResult, preferencesResult] = await Promise.all([
    allRows<OwnedBill>((from, to) =>
      admin.from("radar_watch_bills").select(
        "id,user_id,category,provider_raw_name,total_amount_incl_tax," +
          "subscription_monthly,period_start,period_end,issue_date,created_at",
      ).eq("radar_archived", false).gte("created_at", cutoff).order("id").range(from, to)
    ),
    allRows<Record<string, unknown>>((from, to) =>
      admin.from("notification_preferences").select(
        "user_id,enabled_types,price_threshold_percent,price_threshold_amount",
      ).range(from, to)
    ),
  ]);
  const error = billsResult.error ?? preferencesResult.error;
  if (error) return json({ error: error.message }, 500);

  const byUser = new Map<string, OwnedBill[]>();
  for (const bill of (billsResult.data ?? []) as OwnedBill[]) {
    byUser.set(bill.user_id, [...(byUser.get(bill.user_id) ?? []), bill]);
  }

  const preferences = new Map<string, {
    enabled: boolean;
    minPercent: number;
    minAmount: number;
  }>();
  for (const row of preferencesResult.data ?? []) {
    const enabledTypes = Array.isArray(row.enabled_types)
      ? row.enabled_types as SmartAlertType[]
      : DEFAULT_NOTIFICATION_PREFERENCES.enabled_types;
    preferences.set(String(row.user_id), {
      enabled: enabledTypes.includes("price_increase"),
      minPercent: Number(
        row.price_threshold_percent ?? DEFAULT_NOTIFICATION_PREFERENCES.price_threshold_percent,
      ) / 100,
      minAmount: Number(
        row.price_threshold_amount ?? DEFAULT_NOTIFICATION_PREFERENCES.price_threshold_amount,
      ),
    });
  }

  // La surveillance des hausses est réservée à Premium.
  const premium = await premiumUserIds(admin);
  const legacyRows: Array<Record<string, unknown>> = [];
  const genericRows: Array<Record<string, unknown>> = [];

  for (const [userId, bills] of byUser) {
    if (!premium.has(userId)) continue;
    // Le flux price_alerts conserve exactement les seuils historiques (5 % et 1 €).
    for (const increase of detectIncreasesForUser(bills)) {
      const delta = increase.currentMonthly - increase.previousMonthly;
      legacyRows.push({
        user_id: userId,
        category: increase.category,
        current_bill_id: increase.currentBillId,
        previous_monthly: Number(increase.previousMonthly.toFixed(2)),
        current_monthly: Number(increase.currentMonthly.toFixed(2)),
        delta_monthly: Number(delta.toFixed(2)),
        delta_pct: Number((delta / increase.previousMonthly).toFixed(4)),
        previous_provider: increase.previousProvider,
        previous_date: increase.previousDate?.slice(0, 10) ?? null,
      });
    }

    const userPreferences = preferences.get(userId) ?? {
      enabled: true,
      minPercent: DEFAULT_NOTIFICATION_PREFERENCES.price_threshold_percent / 100,
      minAmount: DEFAULT_NOTIFICATION_PREFERENCES.price_threshold_amount,
    };
    if (!userPreferences.enabled) continue;

    for (const increase of detectIncreasesForUser(
      bills,
      userPreferences.minPercent,
      userPreferences.minAmount,
    )) {
      const delta = increase.currentMonthly - increase.previousMonthly;
      const deltaPercent = delta / increase.previousMonthly;
      genericRows.push({
        user_id: userId,
        type: "price_increase",
        idempotency_key: `bill:${increase.currentBillId}`,
        title: `Ta facture de ${categoryLabel(increase.category)} a augmenté`,
        body: `+${delta.toFixed(2).replace(".", ",")} €/mois (+${Math.round(deltaPercent * 100)} %) par rapport à ta facture précédente. ` +
          "Ouvre MyFakt pour voir l'offre la moins chère.",
        deep_link: "/",
        refs: { current_bill_id: increase.currentBillId, previous_bill_id: increase.previousBillId },
        payload: {
          category: increase.category,
          previous_monthly: Number(increase.previousMonthly.toFixed(2)),
          current_monthly: Number(increase.currentMonthly.toFixed(2)),
          delta_monthly: Number(delta.toFixed(2)),
          delta_pct: Number(deltaPercent.toFixed(4)),
          previous_provider: increase.previousProvider,
          previous_date: increase.previousDate,
        },
      });
    }
  }

  let legacyInserted = 0;
  let genericInserted = 0;
  if (legacyRows.length > 0) {
    const { data, error: insertError } = await admin.from("price_alerts").upsert(legacyRows, {
      onConflict: "user_id,category,current_bill_id",
      ignoreDuplicates: true,
    }).select("id");
    if (insertError) return json({ error: insertError.message }, 500);
    legacyInserted = data?.length ?? 0;
  }
  if (genericRows.length > 0) {
    const { data, error: insertError } = await admin.from("alerts").upsert(genericRows, {
      onConflict: "user_id,type,idempotency_key",
      ignoreDuplicates: true,
    }).select("id");
    if (insertError) return json({ error: insertError.message }, 500);
    genericInserted = data?.length ?? 0;
  }

  return json({
    ok: true,
    ran_at: new Date().toISOString(),
    users_scanned: byUser.size,
    increases_detected: legacyRows.length,
    price_alerts_created: legacyInserted,
    generic_candidates: genericRows.length,
    generic_alerts_created: genericInserted,
  });
});
