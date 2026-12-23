// Compare une facture aux offres équivalentes : un verdict chiffré, une question ou une
// raison claire (`v: 2`, app 1.3 et suivantes). Sans `v` : réponse des apps précédentes.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import { loadPrograms, withAffiliate } from "../_shared/affiliate.ts";
import { trustedData } from "../_shared/watch.ts";
import { netMonthly } from "../_shared/telecom.ts";
import { normalizeLineItems } from "../_shared/bill_normalize.ts";
import { readFacts } from "../_shared/facts.ts";
import { averagePrice, departmentOf, energyOffers, gasFixed, gasOffers, insurers, marketOffers } from "../_shared/market_sources.ts";
import { cents } from "../_shared/quotes.ts";
import { electricityProfile, recommend } from "../_shared/recommendation.ts";
import { saveRecommendation } from "../_shared/recommendation_store.ts";
import { buildVerdict, countable, powerFor } from "../_shared/verdict.ts";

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

    const { billId, v } = await req.json();
    if (!billId) return json({ error: "billId requis" }, 400);

    const { data: bill, error: bErr } = await admin.from("bills").select("*").eq("id", billId).single();
    // Même réponse si absente ou possédée par un autre : ne pas révéler l'existence.
    if (bErr || !bill || bill.user_id !== userId) return json({ error: "facture introuvable" }, 404);

    if (v === 2) return json(await verdictFor(admin, userId, bill));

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
    const market = telecom && !needsDataVolume && !uncertainDiscount ? await marketOffers(admin, bill.category) : [];
    const energy = profile ? await energyOffers(admin, profile.kva, profile.option) : [];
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
async function verdictFor(admin: any, userId: string, bill: any) {
  const category: string = bill.category;
  const facts = readFacts(bill.user_facts);
  const read = Number(bill.insured_persons ?? bill.raw_extraction?.contract?.insured_persons);
  const persons = read >= 1 && read <= 10 ? Math.round(read) : null;
  const data = category === "telecom_mobile" ? trustedData(bill) : null;
  const power = category === "electricite" ? powerFor(bill, facts) : null;
  const insurance = category.startsWith("assurance_");
  let region = "FR";
  if (category === "eau") {
    const { data: profile } = await admin.from("profiles").select("postal_code").eq("id", userId).maybeSingle();
    region = departmentOf(bill.raw_extraction?.customer?.postal_code, profile?.postal_code);
  }
  const [market, energy, gas, fixed, reference, online] = await Promise.all([
    category.startsWith("telecom_") ? marketOffers(admin, category) : [],
    power?.kva != null && power.option != null ? energyOffers(admin, power.kva, power.option) : [],
    category === "gaz" ? gasOffers(admin) : [],
    category === "gaz" ? gasFixed(admin) : null,
    insurance || category === "banque" || category === "eau" ? averagePrice(admin, category, region) : null,
    insurance ? insurers(admin, category) : [],
  ]);
  const verdict = buildVerdict(bill, facts, { data, persons, market, energy, gas, gasFixed: fixed, reference, insurers: online });
  if (verdict.best || verdict.insurer) {
    const programs = await loadPrograms(admin);
    if (verdict.best) [verdict.best] = withAffiliate([verdict.best], programs);
    if (verdict.insurer) [verdict.insurer] = withAffiliate([verdict.insurer], programs);
  }
  // Repère des alertes « offre moins chère ».
  if (verdict.lowest != null) {
    await admin.from("bills").update({ best_offer_monthly: cents(verdict.lowest / 12) }).eq("id", bill.id).eq("user_id", userId);
  }
  // Seule une économie sûre compte dans « À récupérer », se partage et se fête.
  const counted = countable(verdict);
  const actionId = await saveRecommendation(admin, userId, bill.id, counted ? { name: verdict.best!.name, savings: verdict.gap! } : null);
  return { verdict_version: 2, verdict: { ...verdict, counted }, data_volume: data, persons, action_id: actionId };
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { "content-type": "application/json" },
  });
}

