// Compare une facture à une seule offre chiffrée, ou indique ce qui manque.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import { loadPrograms, withAffiliate } from "../_shared/affiliate.ts";
import { trustedData } from "../_shared/watch.ts";
import type { MarketOffer } from "../_shared/offers.ts";
import type { EnergyOfferRow } from "../_shared/search.ts";
import { netMonthly } from "../_shared/telecom.ts";
import { normalizeLineItems } from "../_shared/bill_normalize.ts";
import { electricityProfile, recommend } from "../_shared/recommendation.ts";
import { saveRecommendation } from "../_shared/recommendation_store.ts";

Deno.serve(async (req) => {
  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  try {
    // Identifier l'appelant par son JWT : la fonction tourne en service_role,
    // sans ce contrôle n'importe quel billId permettrait de lire les données
    // financières d'autrui.
    const jwt = parseBearer(req.headers.get("Authorization"));
    if (!jwt) return json({ error: "non authentifié" }, 401);
    const { data: userData, error: userErr } = await admin.auth.getUser(jwt);
    const userId = userData?.user?.id;
    if (userErr || !userId) return json({ error: "session invalide" }, 401);

    const { billId } = await req.json();
    if (!billId) return json({ error: "billId requis" }, 400);

    const { data: bill, error: bErr } = await admin.from("bills").select("*").eq("id", billId).single();
    // Même réponse si absente ou possédée par un autre : ne pas révéler l'existence.
    if (bErr || !bill || bill.user_id !== userId) return json({ error: "facture introuvable" }, 404);

    const contract = bill.raw_extraction?.contract;
    const persons = Number(bill.insured_persons ?? contract?.insured_persons);
    const personsKnown = Number.isFinite(persons) && persons >= 1 && persons <= 10;
    const needsPersons = bill.category === "assurance_sante" && !personsKnown;
    const mobile = bill.category === "telecom_mobile";
    const userGo = mobile ? trustedData(bill) : null;
    const needsDataVolume = mobile && userGo == null;

    // Télécom : on compare le prix réellement payé (remises permanentes déduites).
    const telecom = bill.category === "telecom_mobile" || bill.category === "telecom_internet";
    let uncertainDiscount = false;
    if (telecom && bill.subscription_monthly != null) {
      const { data: lines, error: linesError } = await admin.from("bill_line_items").select("label, amount").eq("bill_id", bill.id);
      // Si l’écriture du détail a échoué, conserver les remises de l’extraction.
      // Choisir une seule source afin de ne pas déduire deux fois la même ligne.
      const backup = normalizeLineItems(bill.raw_extraction?.line_items);
      if (linesError && !backup.length) throw linesError;
      const items = !linesError && lines?.length ? normalizeLineItems(lines) : backup;
      const gross = Number(bill.subscription_monthly);
      bill.subscription_monthly = netMonthly(gross, items);
      uncertainDiscount = gross > 0 && bill.subscription_monthly == null;
    }

    const profile = bill.category === "electricite" ? electricityProfile(bill) : null;
    const market = telecom && !needsDataVolume && !uncertainDiscount ? await listMarketOffers(admin, bill.category) : [];
    const energy = profile ? await listEnergyOffers(admin, profile.kva, profile.option) : [];
    const decision = recommend(bill, userGo, market, energy);
    const chosen = decision.offer;
    const savings = decision.savings ?? 0;
    const offers = chosen ? withAffiliate([chosen], await loadPrograms(admin)) : [];
    if (decision.baseline != null) {
      await admin.from("bills").update({ best_offer_monthly: decision.baseline })
        .eq("id", bill.id).eq("user_id", userId);
    }
    const actionId = await saveRecommendation(admin, userId, bill.id,
      chosen ? { name: chosen.name, savings } : null);
    const keep = decision.reason === "keep";
    const check = ["partial", "check_bill"].includes(decision.reason);
    return json({
      recommendation_version: 1,
      comparison_available: !!chosen || keep,
      reason: check ? decision.reason : needsPersons ? "needs_persons"
        : needsDataVolume ? "needs_data_volume"
        : uncertainDiscount && decision.reason === "insufficient_bill_data" ? "uncertain_discount" : decision.reason,
      annual_cost_user: decision.current ?? null,
      savings_vs_avg: null,
      savings_vs_best: savings,
      is_well_positioned: keep,
      action_id: actionId,
      offers_framing: chosen ? "savings" : keep ? "already_good" : "info",
      best_offers: offers,
      suggested_providers: offers,
      needs_data_volume: !check && needsDataVolume,
      data_volume: userGo,
      needs_persons: !check && needsPersons,
      persons: personsKnown ? Math.round(persons) : null,
    });
  } catch {
    return json({ error: "comparaison indisponible" }, 503);
  }
});

// deno-lint-ignore no-explicit-any
async function listMarketOffers(admin: any, category: string): Promise<MarketOffer[]> {
  const since = new Date(Date.now() - 7 * 86_400_000).toISOString();
  const { data, error } = await admin.from("market_offers")
    .select("provider, name, monthly_price, promo_months, price_after_promo, data_go, network, commitment_months, url, checked_at, speed_mbps, tech, tv, setup_fee")
    .eq("category", category).eq("active", true).gte("checked_at", since).limit(500);
  if (error) throw error;
  if (!data) return [];
  // deno-lint-ignore no-explicit-any
  return data.map((o: any) => ({
    ...o,
    monthly_price: Number(o.monthly_price),
    price_after_promo: o.price_after_promo != null ? Number(o.price_after_promo) : null,
    data_go: o.data_go != null ? Number(o.data_go) : null,
    setup_fee: o.setup_fee != null ? Number(o.setup_fee) : null,
  }));
}

/** Offres d'électricité du dernier relevé officiel, pour une puissance et une option. */
// deno-lint-ignore no-explicit-any
async function listEnergyOffers(admin: any, kva: number, option: string): Promise<EnergyOfferRow[]> {
  const { data: last, error: latestError } = await admin.from("energy_offers").select("surveyed_on").eq("energy", "electricite")
    .order("surveyed_on", { ascending: false }).limit(1).maybeSingle();
  if (latestError) throw latestError;
  if (!last) return [];
  const { data, error } = await admin.from("energy_offers").select("*")
    .eq("energy", "electricite").eq("kva", kva).eq("option", option).eq("surveyed_on", last.surveyed_on).limit(500);
  if (error) throw error;
  if (!data) return [];
  const n = (v: unknown) => v == null ? null : Number(v);
  // deno-lint-ignore no-explicit-any
  return data.map((r: any) => ({
    ...r, sub_month: Number(r.sub_month), kwh_base: n(r.kwh_base), kwh_hp: n(r.kwh_hp), kwh_hc: n(r.kwh_hc),
    trv_sub_month: n(r.trv_sub_month), trv_kwh_base: n(r.trv_kwh_base), trv_kwh_hp: n(r.trv_kwh_hp), trv_kwh_hc: n(r.trv_kwh_hc),
  }));
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { "content-type": "application/json" },
  });
}

