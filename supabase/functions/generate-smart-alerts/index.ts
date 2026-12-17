// Génère des alertes uniquement depuis des données Supabase existantes.
// Aucun montant, aucune date contractuelle et aucune occurrence ne sont inventés.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  DEFAULT_NOTIFICATION_PREFERENCES,
  preferenceAllows,
  type DigestFrequency,
  type NotificationPreferences,
  type SmartAlertType,
} from "../_shared/smart_alerts.ts";
import type { MarketOffer } from "../_shared/offers.ts";
import { frenchDay, premiumUserIds, streakReminderMonth, watchBox, watchElectricity, watchMobile, type OfferWatch } from "../_shared/watch.ts";
import type { EnergyOfferRow } from "../_shared/search.ts";

type BillRow = Record<string, unknown> & {
  id: string;
  user_id: string;
  category: string;
  provider_raw_name: string | null;
  engagement_end_date: string | null;
  radar_archived: boolean;
  created_at: string;
};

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
  const offersSince = new Date(now.getTime() - 7 * 86_400_000).toISOString();

  const [billsResult, prefsResult, offersResult, boxResult, energyRows] = await Promise.all([
    allRows<BillRow>((from, to) =>
      admin.from("radar_watch_bills").select(
        "id,user_id,category,provider_raw_name,engagement_end_date,created_at,radar_archived," +
          "plan_name,data_go,data_unlimited,data_set_by_user,raw_extraction," +
          "subscription_monthly,total_amount_incl_tax,best_offer_monthly,period_start,period_end,energy_kwh",
      ).order("id").range(from, to)
    ),
    allRows<Record<string, unknown>>((from, to) =>
      admin.from("notification_preferences").select("*").range(from, to)
    ),
    admin.from("market_offers")
      .select("provider,name,monthly_price,promo_months,price_after_promo,data_go,network,commitment_months,url,checked_at")
      .eq("category", "telecom_mobile").eq("active", true).gte("checked_at", offersSince).limit(1000),
    admin.from("market_offers")
      .select("provider,name,monthly_price,promo_months,price_after_promo,url,checked_at,tech,speed_mbps,tv,setup_fee")
      .eq("category", "telecom_internet").eq("active", true).gte("checked_at", offersSince).limit(1000),
    latestElectricityOffers(admin),
  ]);

  const error = billsResult.error ?? prefsResult.error ?? offersResult.error ?? boxResult.error;
  if (error) return json({ error: error.message }, 500);

  const bills = (billsResult.data ?? []) as BillRow[];
  const activeBills = bills.filter((bill) => !bill.radar_archived);
  const mobileOffers: MarketOffer[] = (offersResult.data ?? []).map((o: Record<string, unknown>) => ({
    ...o,
    monthly_price: Number(o.monthly_price),
    price_after_promo: o.price_after_promo != null ? Number(o.price_after_promo) : null,
    data_go: o.data_go != null ? Number(o.data_go) : null,
  })) as MarketOffer[];
  const boxOffers: MarketOffer[] = (boxResult.data ?? []).map((o: Record<string, unknown>) => ({
    ...o,
    monthly_price: Number(o.monthly_price),
    price_after_promo: o.price_after_promo != null ? Number(o.price_after_promo) : null,
    setup_fee: o.setup_fee != null ? Number(o.setup_fee) : null,
    speed_mbps: o.speed_mbps != null ? Number(o.speed_mbps) : null,
    data_go: null,
  })) as MarketOffer[];
  const preferenceMap = new Map<string, NotificationPreferences>();
  for (const row of prefsResult.data ?? []) {
    preferenceMap.set(String(row.user_id), preferencesFrom(row));
  }
  const getPreferences = (userId: string) =>
    preferenceMap.get(userId) ?? { ...DEFAULT_NOTIFICATION_PREFERENCES };

  // Surveillance (fin d'engagement, offre moins chère) : réservée à Premium.
  const premium = await premiumUserIds(admin);
  const candidates: AlertCandidate[] = [];

  // 1. Fin d'engagement dans 30 jours ou moins : le bon moment pour comparer.
  for (const bill of activeBills) {
    const engagementIn = daysUntil(today, bill.engagement_end_date);
    if (
      engagementIn == null || engagementIn < 0 || engagementIn > 30 || !premium.has(bill.user_id) ||
      !preferenceAllows("contract_deadline", getPreferences(bill.user_id))
    ) continue;
    const who = bill.provider_raw_name?.trim();
    candidates.push({
      user_id: bill.user_id,
      type: "contract_deadline",
      idempotency_key: `bill:${bill.id}:engagement:${bill.engagement_end_date}`,
      title: "Ton engagement se termine bientôt",
      body: `${who ? `Chez ${who}, ton` : "Ton"} engagement se termine le ${frenchDay(bill.engagement_end_date!)}. ` +
        "Tu pourras changer sans frais : c'est le bon moment pour comparer.",
      deep_link: "/",
      refs: { bill_id: bill.id },
      payload: { engagement_end_date: bill.engagement_end_date, days_remaining: engagementIn },
      expires_at: new Date(dateOnly(bill.engagement_end_date)!.getTime() + 86_400_000).toISOString(),
    });
  }

  // 2. Offre moins chère : forfait mobile, box, électricité (dernière facture de chaque
  //    utilisateur par catégorie). Le repère est tenu à jour pour tous ; l'alerte part
  //    seulement aux abonnés Premium.
  const WATCHERS: Record<string, { watch: (bill: BillRow) => OfferWatch; title: string; body: (a: NonNullable<OfferWatch["alert"]>) => string }> = {
    telecom_mobile: {
      watch: (bill) => watchMobile(bill, mobileOffers),
      title: "Un forfait moins cher vient de sortir",
      body: (a) => `${a.provider} propose un forfait équivalent au tien à ${euros(a.monthly)} €/mois. Jusqu'à ${a.savingsYear} €/an d'économie.`,
    },
    telecom_internet: {
      watch: (bill) => watchBox(bill, boxOffers),
      title: "Une box moins chère vient de sortir",
      body: (a) => `${a.provider} propose une box de même technologie à ${euros(a.monthly)} €/mois en moyenne la 1re année. Jusqu'à ${a.savingsYear} €/an d'économie.`,
    },
    electricite: {
      watch: (bill) => watchElectricity(bill, energyRows),
      title: "Une offre d'électricité moins chère",
      body: (a) => `Chez ${a.provider}, ta consommation coûterait environ ${euros(a.monthly)} €/mois. Jusqu'à ${a.savingsYear} €/an d'économie.`,
    },
  };
  const latest = new Map<string, BillRow>();
  for (const bill of activeBills) {
    if (!WATCHERS[bill.category]) continue;
    const key = `${bill.user_id}:${bill.category}`;
    const cur = latest.get(key);
    if (!cur || bill.created_at > cur.created_at) latest.set(key, bill);
  }
  let baselines = 0;
  for (const bill of latest.values()) {
    const w = WATCHERS[bill.category];
    const watch = w.watch(bill);
    if (watch.baseline != null) {
      await admin.from("bills").update({ best_offer_monthly: watch.baseline }).eq("id", bill.id);
      baselines++;
    }
    if (!watch.alert || !premium.has(bill.user_id) || !preferenceAllows("savings_opportunity", getPreferences(bill.user_id))) continue;
    const a = watch.alert;
    candidates.push({
      user_id: bill.user_id,
      type: "savings_opportunity",
      idempotency_key: `offer:${bill.id}:${a.provider}:${a.monthly.toFixed(2)}`,
      title: w.title,
      body: w.body(a),
      deep_link: "/",
      refs: { bill_id: bill.id },
      payload: { category: bill.category, provider: a.provider, offer: a.offer, monthly: a.monthly, savings_year: a.savingsYear, url: a.url },
    });
  }

  // 3. Rappel de la série mensuelle (à partir du 25, à 18 h à Paris).
  const billDatesByUser = new Map<string, string[]>();
  for (const bill of bills) {
    const list = billDatesByUser.get(bill.user_id) ?? [];
    list.push(bill.created_at);
    billDatesByUser.set(bill.user_id, list);
  }
  for (const [userId, dates] of billDatesByUser) {
    const month = streakReminderMonth(now, dates);
    if (!month || !preferenceAllows("bill_expected", getPreferences(userId))) continue;
    candidates.push({
      user_id: userId,
      type: "bill_expected",
      idempotency_key: `streak:${month}`,
      title: "Ta facture du mois t'attend",
      body: "Un scan suffit pour garder ta série. Une photo, 20 secondes.",
      deep_link: "/scan",
      refs: {},
      payload: { month },
    });
  }

  let inserted = 0;
  if (candidates.length > 0) {
    const rows = candidates.map((candidate) => ({
      ...candidate,
      scheduled_for: candidate.scheduled_for ?? now.toISOString(),
    }));
    const { data, error: insertError } = await admin.from("alerts").upsert(rows, {
      onConflict: "user_id,type,idempotency_key",
      ignoreDuplicates: true,
    }).select("id");
    if (insertError) return json({ error: insertError.message }, 500);
    inserted = data?.length ?? 0;
  }

  return json({
    ok: true,
    ran_at: now.toISOString(),
    bills: bills.length,
    mobile_offers: mobileOffers.length,
    box_offers: boxOffers.length,
    electricity_offers: energyRows.length,
    baselines_updated: baselines,
    candidates: candidates.length,
    alerts_inserted: inserted,
  });
});

const euros = (n: number) => n.toFixed(2).replace(".", ",");

/** Offres d'électricité du dernier relevé officiel (toutes puissances et options). */
// deno-lint-ignore no-explicit-any
async function latestElectricityOffers(admin: any): Promise<EnergyOfferRow[]> {
  const { data: last } = await admin.from("energy_offers").select("surveyed_on").eq("energy", "electricite")
    .order("surveyed_on", { ascending: false }).limit(1).maybeSingle();
  if (!last) return [];
  const rows: EnergyOfferRow[] = [];
  const n = (v: unknown) => v == null ? null : Number(v);
  for (let from = 0; ; from += 1000) {
    const { data, error } = await admin.from("energy_offers").select("*")
      .eq("energy", "electricite").eq("surveyed_on", last.surveyed_on).range(from, from + 999);
    if (error || !data) break;
    // deno-lint-ignore no-explicit-any
    rows.push(...data.map((r: any) => ({
      ...r, kva: Number(r.kva), sub_month: Number(r.sub_month), kwh_base: n(r.kwh_base), kwh_hp: n(r.kwh_hp), kwh_hc: n(r.kwh_hc),
      trv_sub_month: n(r.trv_sub_month), trv_kwh_base: n(r.trv_kwh_base), trv_kwh_hp: n(r.trv_kwh_hp), trv_kwh_hc: n(r.trv_kwh_hc),
    })));
    if (data.length < 1000) break;
  }
  return rows;
}
