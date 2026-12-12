// Supabase Edge Function : compare-bill
// Calcule l'économie potentielle d'une facture vs le marché (docs/04_moteur_comparaison.md).
// Appelée après extract-bill. Crée une savings_action si l'économie dépasse un seuil.
// La logique de calcul pure est dans _shared/comparison.ts (testée unitairement).
// Secrets requis : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import {
  computeComparison,
  isSwitchable,
  annualConsumption,
  gasProfile,
  metricFor,
  offersFraming,
  powerBucket,
  regionFrom,
  round,
  sortOffers,
  type BillLike,
  type MarketRef,
  type OfferOut,
  type ProviderRow,
} from "../_shared/comparison.ts";
import { loadPrograms, withAffiliate } from "../_shared/affiliate.ts";
import { avgMonthlyFirstYear, cheapestEquivalent, offerLabel, userDataFromBill, type MarketOffer, type UserData } from "../_shared/offers.ts";
import { netMonthly, volumeFromPlanName } from "../_shared/telecom.ts";

const SAVINGS_THRESHOLD = 50; // €/an : en dessous, pas d'action « changement » créée
const MAX_OFFERS = 4; // nombre d'offres « du moment » affichées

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

    const { data: profile } = await admin.from("profiles").select("*").eq("id", bill.user_id).single();
    const metric = metricFor(bill.category);
    const region = regionFrom(profile?.postal_code ?? null);

    // Référence marché : on tente la région, fallback 'FR', version la plus récente.
    const refRow = await findRef(admin, bill.category, metric, region);
    let ref: MarketRef | null = refRow
      ? { avg_value: Number(refRow.avg_value), p25_value: refRow.p25_value != null ? Number(refRow.p25_value) : null }
      : null;
    // Énergie : tarif de référence complet (abonnement + kWh) pour la puissance / le profil.
    const contract = (bill.raw_extraction as { contract?: Record<string, unknown> } | null)?.contract ?? {};
    const energyRef = await findEnergyRef(admin, bill, contract);
    if (energyRef) ref = energyRef;
    // Mutuelle : la référence est par personne.
    const persons = Number(bill.insured_persons ?? contract.insured_persons);
    const personsKnown = Number.isFinite(persons) && persons >= 1 && persons <= 10;
    if (ref && bill.category === "assurance_sante" && personsKnown) {
      ref = { ...ref, persons: Math.round(persons) };
    }
    // Sans le nombre de personnes, une mutuelle familiale paraîtrait toujours trop chère :
    // l'app le demande (« Personnes couvertes »).
    const needsPersons = bill.category === "assurance_sante" && !personsKnown;

    // Télécom : on compare le prix réellement payé (remises permanentes déduites).
    const telecom = bill.category === "telecom_mobile" || bill.category === "telecom_internet";
    if (telecom && bill.subscription_monthly != null) {
      const { data: lines } = await admin.from("bill_line_items").select("label, amount").eq("bill_id", bill.id);
      bill.subscription_monthly = netMonthly(Number(bill.subscription_monthly),
        (lines ?? []).map((l: { label: unknown; amount: unknown }) => ({ label: String(l.label), amount: l.amount != null ? Number(l.amount) : null })));
    }

    // Calcul pur (annualisation, garde-fous, économie).
    let result = computeComparison(bill as BillLike, ref);

    // --- Meilleures offres du moment : TOUJOURS renvoyées (même bien placé) ---
    // On ne pousse au changement que s'il y a une vraie économie, mais on informe
    // toujours des offres du moment (sauf catégories non switchables → 0 provider).
    // Vraies offres relevées sur les sites des opérateurs (market_offers) : si on en a,
    // elles remplacent la liste de fournisseurs, et l'économie se mesure par rapport à
    // l'offre la moins chère avec AU MOINS autant de données que le forfait actuel.
    // Forfait illimité : seules les offres illimitées sont comparables.
    const mobile = bill.category === "telecom_mobile";
    const userGo = mobile ? trustedData(bill) : null;
    // Volume inconnu : on ne propose rien plutôt que des forfaits de 1 Go à quelqu'un
    // qui a peut-être de l'illimité. L'app demande le volume (« Ton forfait : … »).
    const needsDataVolume = mobile && userGo == null;
    const market = needsDataVolume ? [] : await listMarketOffers(admin, bill.category);
    const equivalent = cheapestEquivalent(market, userGo, MAX_OFFERS);
    let bestOffers: OfferOut[];
    if (needsDataVolume) {
      bestOffers = [];
      result = { ...result, comparison_available: false, reason: "needs_data_volume" };
    } else if (equivalent.length) {
      bestOffers = equivalent.map((o) => ({ name: o.provider, url: o.url, label: offerLabel(o), monthly_price: o.monthly_price, highlight: false }));
      if (userGo != null) result = vsBestOffer(bill as BillLike, result, equivalent[0], userGo === "unlimited");
    } else {
      const providerRows = await listProviders(admin, bill.category);
      bestOffers = sortOffers(providerRows as ProviderRow[]).slice(0, MAX_OFFERS);
    }
    // Lien partenaire si la marque a un programme d'affiliation actif (le classement est déjà fait).
    bestOffers = withAffiliate(bestOffers, await loadPrograms(admin));
    if (needsPersons) result = { ...result, comparison_available: false, reason: "needs_persons" };
    const framing = offersFraming(result);

    if (!result.comparison_available) {
      // Comparaison indisponible : on renvoie quand même les offres du moment.
      return json({ ...result, offers_framing: framing, best_offers: bestOffers, suggested_providers: bestOffers, needs_data_volume: needsDataVolume, data_volume: userGo, needs_persons: needsPersons, persons: personsKnown ? Math.round(persons) : null });
    }

    // --- Création d'une savings_action si l'économie est significative ---
    // Jamais pour une catégorie non switchable (eau = monopole local : la
    // comparaison est informative, on ne suggère pas un changement impossible).
    let actionId: string | null = null;
    const savingsAvg = result.savings_vs_avg ?? 0;
    if (savingsAvg >= SAVINGS_THRESHOLD && isSwitchable(bill.category)) {
      const recId = bestOffers.length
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

    // `best_offers` : nom + label + lien (affilié sinon officiel) + prix si connu
    // (jamais inventé). `suggested_providers` conservé pour compat descendante.
    return json({
      ...result,
      action_id: actionId,
      offers_framing: framing,
      best_offers: bestOffers,
      suggested_providers: bestOffers,
      needs_data_volume: needsDataVolume,
      data_volume: userGo,
      needs_persons: needsPersons,
      persons: personsKnown ? Math.round(persons) : null,
    });
  } catch (e) {
    console.error("compare-bill error:", e);
    return json({ error: String(e instanceof Error ? e.message : e) }, 500);
  }
});

// --- Helpers I/O (non purs, restent ici) ---

// deno-lint-ignore no-explicit-any
async function findEnergyRef(admin: any, bill: Record<string, unknown>, contract: Record<string, unknown>): Promise<MarketRef | null> {
  let fixedMetric: string, varMetric: string;
  if (bill.category === "electricite") {
    const b = powerBucket(contract.power_kva as number | null);
    fixedMetric = `trve_fixe_${b}`; varMetric = `trve_var_${b}`;
  } else if (bill.category === "gaz") {
    const p = gasProfile(annualConsumption(bill as unknown as BillLike));
    fixedMetric = `prvg_fixe_${p}`; varMetric = `prvg_var_${p}`;
  } else return null;
  const { data } = await admin.from("market_prices").select("metric, avg_value")
    .eq("category", bill.category).eq("region_code", "FR").in("metric", [fixedMetric, varMetric]);
  const get = (m: string) => (data ?? []).find((r: { metric: string }) => r.metric === m)?.avg_value;
  const fixed = get(fixedMetric), variable = get(varMetric);
  return fixed != null && variable != null ? { avg_value: Number(variable), fixed_annual: Number(fixed) } : null;
}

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

/// Offres relevées depuis moins de 3 semaines (au-delà, on ne les affiche plus : prix peut-être périmé).
async function listMarketOffers(admin: any, category: string): Promise<MarketOffer[]> {
  const since = new Date(Date.now() - 7 * 86_400_000).toISOString();
  const { data, error } = await admin.from("market_offers")
    .select("provider, name, monthly_price, promo_months, price_after_promo, data_go, network, commitment_months, url, checked_at")
    .eq("category", category).eq("active", true).gte("checked_at", since).limit(500);
  if (error || !data) return []; // table absente (migration 0033 pas encore passée)
  return data.map((o: any) => ({
    ...o,
    monthly_price: Number(o.monthly_price),
    price_after_promo: o.price_after_promo != null ? Number(o.price_after_promo) : null,
    data_go: o.data_go != null ? Number(o.data_go) : null,
  }));
}

/// Économie face à l'offre équivalente la moins chère (coût moyen sur 12 mois, promo comprise).
function vsBestOffer(bill: BillLike, result: ReturnType<typeof computeComparison>, best: MarketOffer, unlimited = false) {
  const annualUser = result.annual_cost_user
    ?? (bill.subscription_monthly != null ? bill.subscription_monthly * 12 : null);
  if (annualUser == null) return result;
  const bestAnnual = avgMonthlyFirstYear(best) * 12;
  const savings = Math.max(0, annualUser - bestAnnual);
  const date = best.checked_at ? new Date(best.checked_at).toLocaleDateString("fr-FR") : null;
  return {
    ...result,
    comparison_available: true,
    annual_cost_user: round(annualUser),
    savings_vs_avg: round(savings),
    savings_vs_best: round(savings),
    is_well_positioned: savings < 12,
    basis: `Comparé à l'offre${unlimited ? " illimitée" : ""} la moins chère${unlimited ? "" : " avec au moins autant de données"} (${best.provider}, prix relevé sur son site${date ? ` le ${date}` : ""})`,
  };
}

/// Fournisseurs de la catégorie (offres du moment). On renvoie les colonnes
/// d'offre (label/prix/mise en avant) ; le tri/normalisation est pur (sortOffers).
/// Catégories non switchables (eau) : aucun provider seedé -> liste vide.
/// Seuls les fournisseurs proposables (`active`, migration 0032) : les marques
/// disparues et les banques traditionnelles restent en base sans être proposées.
/// Pas de limite arbitraire à 12 : sortOffers trie, puis MAX_OFFERS coupe.
async function listProviders(admin: any, category: string) {
  const columns = "name, website, affiliate_url, offer_label, monthly_price, highlight";
  const { data, error } = await admin.from("providers")
    .select(columns).eq("category", category).eq("active", true).limit(100);
  if (!error) return data ?? [];
  // Colonne `active` absente (migration 0032 pas encore passée) : ancien comportement.
  const { data: all } = await admin.from("providers")
    .select(columns).eq("category", category).limit(100);
  return all ?? [];
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { "content-type": "application/json" },
  });
}

/**
 * Volume de data du forfait, seulement quand on peut s'y fier :
 * choisi par l'utilisateur > écrit dans le nom du forfait > lu par une extraction
 * qui distingue volume inclus et consommation (sinon les anciennes lectures ont pu
 * prendre « 10 Go consommés » pour la taille du forfait).
 */
function trustedData(bill: Record<string, unknown>): UserData {
  if (bill.data_set_by_user === true) {
    if (bill.data_unlimited === true) return "unlimited";
    const go = Number(bill.data_go);
    return Number.isFinite(go) && go > 0 ? go : null;
  }
  if (bill.data_unlimited === true) return "unlimited";
  const fromName = volumeFromPlanName(bill.plan_name as string | null);
  if (fromName != null) return fromName;
  const plan = userDataFromBill({ plan_name: bill.plan_name });
  if (plan === "unlimited") return plan;
  const conso = (bill.raw_extraction as { consumption?: Record<string, unknown> } | null)?.consumption;
  if (conso && "data_used_go" in conso) return userDataFromBill({ data_go: bill.data_go });
  return null;
}
