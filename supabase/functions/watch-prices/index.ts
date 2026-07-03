// ============================================================================
// watch-prices — « Surveillance 24/7 » (Premium). Appelée par un cron (voir
// supabase/cron_setup.sql). Pour chaque utilisateur, recompare la DERNIÈRE
// facture de chaque catégorie à la précédente (base mensuelle normalisée) et
// écrit une alerte dans `price_alerts` quand une hausse notable est détectée.
//
// La DÉCISION est PURE et testée (_shared/price_watch.ts) ; ici on ne fait que
// l'I/O (lecture des factures + écriture dédupliquée des alertes).
//
// Dé-duplication : insert `onConflict (user_id, category, current_bill_id)` en
// ignorant les doublons -> le job peut tourner en boucle sans jamais spammer.
//
// SECRET (optionnel) : WATCH_CRON_SECRET -> si défini, en-tête `x-cron-secret`
// requis (protège l'appel HTTP déclenché par pg_cron/pg_net).
//
// LIVRAISON PUSH : non incluse ici (l'app n'enregistre pas encore de token
// FCM/APNs — elle n'utilise que des notifications LOCALES). Les alertes créées
// sont destinées au feed in-app ; la vraie push est un chantier séparé (voir
// ROADMAP « Surveillance 24/7 »).
// ============================================================================
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { detectIncreasesForUser, type BillRow } from "../_shared/price_watch.ts";

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

interface OwnedBill extends BillRow {
  user_id: string;
}

Deno.serve(async (req) => {
  const secret = Deno.env.get("WATCH_CRON_SECRET");
  if (secret && req.headers.get("x-cron-secret") !== secret) {
    return json({ error: "unauthorized" }, 401);
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  // On ne surveille que les factures récentes (18 mois) : au-delà, la
  // comparaison n'a plus de sens produit. RLS contournée (service_role).
  const cutoff = new Date(Date.now() - 550 * 86_400_000).toISOString().slice(0, 10);
  const { data: bills, error } = await admin
    .from("bills")
    .select(
      "id, user_id, category, provider_raw_name, total_amount_incl_tax, " +
        "subscription_monthly, period_start, period_end, issue_date, created_at",
    )
    .gte("created_at", cutoff);

  if (error) return json({ error: error.message }, 500);

  // Regroupe par utilisateur.
  const byUser = new Map<string, OwnedBill[]>();
  for (const b of (bills ?? []) as OwnedBill[]) {
    const list = byUser.get(b.user_id);
    if (list) list.push(b);
    else byUser.set(b.user_id, [b]);
  }

  const rows: Array<Record<string, unknown>> = [];
  for (const [userId, userBills] of byUser) {
    for (const inc of detectIncreasesForUser(userBills)) {
      const delta = inc.currentMonthly - inc.previousMonthly;
      rows.push({
        user_id: userId,
        category: inc.category,
        current_bill_id: inc.currentBillId,
        previous_monthly: Number(inc.previousMonthly.toFixed(2)),
        current_monthly: Number(inc.currentMonthly.toFixed(2)),
        delta_monthly: Number(delta.toFixed(2)),
        delta_pct: Number((delta / inc.previousMonthly).toFixed(4)),
        previous_provider: inc.previousProvider,
        previous_date: inc.previousDate ? inc.previousDate.slice(0, 10) : null,
      });
    }
  }

  let inserted = 0;
  if (rows.length > 0) {
    // Ignore les doublons (alerte déjà créée pour cette facture courante).
    const { data, error: insErr } = await admin
      .from("price_alerts")
      .upsert(rows, { onConflict: "user_id,category,current_bill_id", ignoreDuplicates: true })
      .select("id");
    if (insErr) return json({ error: insErr.message }, 500);
    inserted = data?.length ?? 0;
  }

  return json({
    ok: true,
    ran_at: new Date().toISOString().slice(0, 10),
    users_scanned: byUser.size,
    increases_detected: rows.length,
    alerts_created: inserted,
    note: "Livraison push non incluse (feed in-app) — cf. ROADMAP Surveillance 24/7.",
  });
});
