// Supabase Edge Function : compare-bill
// Calcule l'économie potentielle d'une facture vs le marché (docs/04_moteur_comparaison.md).
// Appelée après extract-bill. Crée une savings_action si l'économie dépasse un seuil.
// La logique de calcul pure est dans _shared/comparison.ts (testée unitairement).
// Secrets requis : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  computeComparison,
  metricFor,
  regionFrom,
  round,
  type BillLike,
  type MarketRef,
} from "../_shared/comparison.ts";

const SAVINGS_THRESHOLD = 50; // €/an : en dessous, pas d'action proposée

Deno.serve(async (req) => {
  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  try {
    const { billId } = await req.json();
    if (!billId) return json({ error: "billId requis" }, 400);

    const { data: bill, error: bErr } = await admin.from("bills").select("*").eq("id", billId).single();
    if (bErr || !bill) return json({ error: "facture introuvable" }, 404);

    const { data: profile } = await admin.from("profiles").select("*").eq("id", bill.user_id).single();
    const metric = metricFor(bill.category);
    const region = regionFrom(profile?.postal_code ?? null);

    // Référence marché : on tente la région, fallback 'FR', version la plus récente.
    const refRow = await findRef(admin, bill.category, metric, region);
    const ref: MarketRef | null = refRow
      ? { avg_value: Number(refRow.avg_value), p25_value: refRow.p25_value != null ? Number(refRow.p25_value) : null }
      : null;

    // Calcul pur (annualisation, garde-fous, économie).
    const result = computeComparison(bill as BillLike, ref);
    if (!result.comparison_available) return json(result);

    // --- Création d'une action + offres à considérer si pertinent ---
    let actionId: string | null = null;
    let suggestedProviders: Array<{ name: string; url: string | null }> = [];
    const savingsAvg = result.savings_vs_avg ?? 0;
    if (savingsAvg >= SAVINGS_THRESHOLD) {
      // Offres à considérer (sites officiels vérifiés). Affichées seulement
      // quand il y a une vraie économie -> on ne pousse rien si « bien placé ».
      suggestedProviders = await listProviders(admin, bill.category);
      const recId = suggestedProviders.length
        ? (await recommendProvider(admin, bill.category))?.id ?? null
        : null;
      const { data: act } = await admin.from("savings_actions").insert({
        bill_id: bill.id,
        user_id: bill.user_id,
        action_type: "changement",
        title: `Changez et économisez ~${round(savingsAvg)} €/an`,
        estimated_savings: round(savingsAvg),
        recommended_provider_id: recId,
        status: "suggested",
      }).select("id").single();
      actionId = act?.id ?? null;
    }

    // `suggested_providers` : nom + lien officiel (prix indicatifs, à vérifier
    // chez le fournisseur — jamais d'URL inventée, cf. 0005_providers_seed).
    return json({ ...result, action_id: actionId, suggested_providers: suggestedProviders });
  } catch (e) {
    console.error("compare-bill error:", e);
    return json({ error: String(e instanceof Error ? e.message : e) }, 500);
  }
});

// --- Helpers I/O (non purs, restent ici) ---

async function findRef(admin: any, category: string, metric: string, region: string) {
  for (const r of [region, "FR"]) {
    const { data } = await admin.from("market_prices")
      .select("*").eq("category", category).eq("metric", metric).eq("region_code", r)
      .order("valid_from", { ascending: false }).limit(1).maybeSingle();
    if (data) return data;
  }
  return null;
}

async function recommendProvider(admin: any, category: string) {
  const { data } = await admin.from("providers")
    .select("id, name, affiliate_url").eq("category", category)
    .not("affiliate_url", "is", null).limit(1).maybeSingle();
  return data;
}

/// Jusqu'à 4 fournisseurs de la catégorie (offres à considérer). On renvoie le
/// lien d'affiliation s'il existe, sinon le site officiel (jamais inventé).
async function listProviders(admin: any, category: string) {
  const { data } = await admin.from("providers")
    .select("name, website, affiliate_url").eq("category", category).limit(4);
  return (data ?? []).map((p: any) => ({ name: p.name, url: p.affiliate_url ?? p.website ?? null }));
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { "content-type": "application/json" },
  });
}
