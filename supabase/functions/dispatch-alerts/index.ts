// Livre les alertes claimées vers APNs HTTP/2 ou FCM HTTP v1.
// Les préférences sont revérifiées au dernier moment ; chaque tentative est auditée.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  DEFAULT_NOTIFICATION_PREFERENCES,
  deliveryDecision,
  type DigestFrequency,
  type NotificationPreferences,
  type SmartAlertType,
} from "../_shared/smart_alerts.ts";
import { sendApns, sendFcm, type PushMessage } from "../_shared/push.ts";

type AlertRow = {
  id: string;
  user_id: string;
  type: SmartAlertType;
  title: string;
  body: string;
  deep_link: string;
  payload: Record<string, unknown> | null;
  expires_at: string | null;
  read_at: string | null;
  dismissed_at: string | null;
  attempt_count: number;
};

type DeviceTokenRow = {
  id: string;
  user_id: string;
  token: string;
  platform: "ios" | "android" | "web";
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function preferencesFrom(row: Record<string, unknown> | undefined): NotificationPreferences {
  if (!row) return { ...DEFAULT_NOTIFICATION_PREFERENCES };
  const enabledTypes = Array.isArray(row.enabled_types)
    ? row.enabled_types as SmartAlertType[]
    : DEFAULT_NOTIFICATION_PREFERENCES.enabled_types;
  return {
    ...DEFAULT_NOTIFICATION_PREFERENCES,
    enabled_types: enabledTypes,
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

Deno.serve(async (request) => {
  const secret = Deno.env.get("SMART_ALERTS_CRON_SECRET");
  if (!secret || request.headers.get("x-cron-secret") !== secret) {
    return json({ error: "unauthorized" }, 401);
  }

  let limit = 10;
  try {
    const body = await request.json();
    limit = Math.min(Math.max(Number(body?.limit) || 10, 1), 10);
  } catch {
    // Corps vide : limite par défaut.
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const claim = await admin.rpc("claim_pending_alerts", { p_limit: limit });
  if (claim.error) return json({ error: claim.error.message }, 500);

  const alerts = (claim.data ?? []) as AlertRow[];
  if (alerts.length === 0) {
    return json({ ok: true, claimed: 0, sent: 0, failed: 0, deferred: 0, suppressed: 0 });
  }

  const userIds = [...new Set(alerts.map((alert) => alert.user_id))];
  const alertIds = alerts.map((alert) => alert.id);
  const [preferencesResult, tokensResult, previousDeliveriesResult] = await Promise.all([
    admin.from("notification_preferences").select("*").in("user_id", userIds),
    admin.from("device_tokens").select("id,user_id,token,platform")
      .in("user_id", userIds).eq("is_active", true),
    admin.from("alert_deliveries").select("alert_id,device_token_id")
      .in("alert_id", alertIds).eq("status", "sent"),
  ]);

  const preloadError = preferencesResult.error ?? tokensResult.error ?? previousDeliveriesResult.error;
  if (preloadError) {
    await admin.from("alerts").update({ status: "pending", queued_at: null }).in("id", alertIds).eq("status", "queued");
    return json({ error: preloadError.message }, 500);
  }

  const alreadyDelivered = new Set(
    (previousDeliveriesResult.data ?? []).map((row) => `${row.alert_id}:${row.device_token_id}`),
  );
  const preferences = new Map<string, NotificationPreferences>();
  for (const row of preferencesResult.data ?? []) {
    preferences.set(String(row.user_id), preferencesFrom(row));
  }
  const tokensByUser = new Map<string, DeviceTokenRow[]>();
  for (const token of (tokensResult.data ?? []) as DeviceTokenRow[]) {
    tokensByUser.set(token.user_id, [...(tokensByUser.get(token.user_id) ?? []), token]);
  }

  const stats = {
    claimed: alerts.length,
    sent: 0,
    failed: 0,
    deferred: 0,
    suppressed: 0,
    invalid_tokens: 0,
    persistence_errors: 0,
  };

  const updateAlert = async (alertId: string, values: Record<string, unknown>) => {
    const { error } = await admin.from("alerts").update(values).eq("id", alertId).eq("status", "queued");
    if (error) {
      console.error("alert state persistence failed", { alert_id: alertId, error });
      stats.persistence_errors++;
      return false;
    }
    return true;
  };

  for (const alert of alerts) {
    const now = new Date();
    if (alert.read_at || alert.dismissed_at) {
      await updateAlert(alert.id, {
        status: "skipped",
        updated_at: now.toISOString(),
      });
      stats.suppressed++;
      continue;
    }
    const decision = deliveryDecision(
      alert,
      preferences.get(alert.user_id) ?? DEFAULT_NOTIFICATION_PREFERENCES,
      now,
    );
    const allTokens = tokensByUser.get(alert.user_id) ?? [];
    const hadSuccessfulDelivery = allTokens.some((token) =>
      alreadyDelivered.has(`${alert.id}:${token.id}`)
    );
    const pendingTokens = allTokens.filter((token) =>
      !alreadyDelivered.has(`${alert.id}:${token.id}`)
    );

    if (!decision.allowed) {
      if (pendingTokens.length > 0) {
        const { error } = await admin.from("alert_deliveries").insert(pendingTokens.map((token) => ({
          alert_id: alert.id,
          device_token_id: token.id,
          platform: token.platform,
          provider: token.platform === "ios" ? "apns" : "fcm",
          attempt_number: alert.attempt_count,
          status: "skipped",
          error_code: decision.reason,
        })));
        if (error) {
          console.error("alert delivery audit failed", { alert_id: alert.id, error });
          stats.persistence_errors++;
          await updateAlert(alert.id, {
            status: "pending",
            scheduled_for: new Date(now.getTime() + 5 * 60_000).toISOString(),
            queued_at: null,
            updated_at: now.toISOString(),
          });
          stats.deferred++;
          continue;
        }
      }
      const digestOnly = decision.reason === "digest_only";
      await updateAlert(alert.id, {
        status: "skipped",
        suppressed_at: digestOnly ? null : now.toISOString(),
        updated_at: now.toISOString(),
      });
      stats.suppressed++;
      continue;
    }

    if (decision.deliverAt && decision.deliverAt.getTime() > now.getTime() + 30_000) {
      await updateAlert(alert.id, {
        status: "pending",
        scheduled_for: decision.deliverAt.toISOString(),
        queued_at: null,
        updated_at: now.toISOString(),
      });
      stats.deferred++;
      continue;
    }

    if (pendingTokens.length === 0) {
      if (hadSuccessfulDelivery) {
        await updateAlert(alert.id, {
          status: "sent",
          sent_at: now.toISOString(),
          updated_at: now.toISOString(),
        });
        stats.sent++;
      } else {
        // L'alerte reste visible dans le centre et redevient livrable si un
        // appareil s'enregistre plus tard. L'absence de token n'est pas une
        // erreur fournisseur et ne consomme donc pas le budget de retry.
        await updateAlert(alert.id, {
          status: "pending",
          scheduled_for: new Date(now.getTime() + 6 * 60 * 60_000).toISOString(),
          queued_at: null,
          attempt_count: Math.max(alert.attempt_count - 1, 0),
          updated_at: now.toISOString(),
        });
        stats.deferred++;
      }
      continue;
    }

    // Une archive peut être arrivée après le claim, pendant le chargement
    // des préférences ou l'envoi des autres alertes. Ne jamais réactiver
    // une alerte supprimée, écartée, lue ou reprise par un autre passage.
    const current = await admin.from("alerts").select("id")
      .eq("id", alert.id).eq("status", "queued").eq("attempt_count", alert.attempt_count)
      .is("read_at", null).is("dismissed_at", null).is("suppressed_at", null).maybeSingle();
    if (current.error) {
      // En cas d'incertitude, aucun envoi. Le claim expirera automatiquement.
      stats.persistence_errors++;
      stats.deferred++;
      continue;
    }
    if (!current.data) {
      stats.suppressed++;
      continue;
    }

    const message: PushMessage = {
      alertId: alert.id,
      title: alert.title,
      body: alert.body,
      deepLink: alert.deep_link,
      type: alert.type,
      payload: alert.payload ?? {},
      expiresAt: alert.expires_at,
    };
    let successes = 0;
    let retryableFailures = 0;

    // La RPC d'enregistrement borne à 10 tokens actifs ; ils peuvent donc être
    // livrés en parallèle sans créer une fan-out non bornée.
    await Promise.all(pendingTokens.map(async (token) => {
      const result = token.platform === "ios"
        ? await sendApns(token.token, message)
        : await sendFcm(token.token, message);
      if (result.ok) successes++;
      else if (!result.invalidToken) retryableFailures++;

      const { error: auditError } = await admin.from("alert_deliveries").insert({
        alert_id: alert.id,
        device_token_id: token.id,
        platform: token.platform,
        provider: token.platform === "ios" ? "apns" : "fcm",
        attempt_number: alert.attempt_count,
        status: result.ok ? "sent" : "failed",
        provider_status: result.status || null,
        provider_message_id: result.messageId,
        error_code: result.errorCode,
        error_detail: result.errorDetail?.slice(0, 1000) ?? null,
        delivered_at: result.ok ? new Date().toISOString() : null,
      });
      if (auditError) {
        console.error("alert delivery audit failed", { alert_id: alert.id, token_id: token.id, auditError });
        stats.persistence_errors++;
        if (result.ok) successes--;
        retryableFailures++;
      }

      if (result.invalidToken) {
        const { error: invalidationError } = await admin.from("device_tokens").update({
          is_active: false,
          invalidated_at: new Date().toISOString(),
          updated_at: new Date().toISOString(),
        }).eq("id", token.id);
        if (invalidationError) {
          console.error("device token invalidation failed", { token_id: token.id, invalidationError });
          stats.persistence_errors++;
        } else {
          stats.invalid_tokens++;
        }
      }
    }));

    const completedAt = new Date();
    if (retryableFailures > 0 && alert.attempt_count < 5) {
      const retryMinutes = Math.min(5 * 2 ** Math.max(alert.attempt_count - 1, 0), 120);
      await updateAlert(alert.id, {
        status: "pending",
        scheduled_for: new Date(completedAt.getTime() + retryMinutes * 60_000).toISOString(),
        queued_at: null,
        updated_at: completedAt.toISOString(),
      });
      stats.deferred++;
    } else if (successes > 0 || hadSuccessfulDelivery) {
      await updateAlert(alert.id, {
        status: "sent",
        sent_at: completedAt.toISOString(),
        updated_at: completedAt.toISOString(),
      });
      stats.sent++;
    } else {
      await updateAlert(alert.id, {
        status: "failed",
        failed_at: completedAt.toISOString(),
        updated_at: completedAt.toISOString(),
      });
      stats.failed++;
    }
  }

  console.log("dispatch-alerts completed", stats);
  return json({ ok: true, ...stats });
});
