// Supabase Edge Function : search-offers
// « Trouver une offre » sans facture : l'utilisateur dit ce qu'il cherche
// (Go, kWh, jeune conducteur…), on répond avec les vraies offres relevées ou
// les grilles officielles, sans renvoyer vers un comparateur. Gratuit : 3 offres ; Premium : toute la liste.
// Les réponses sont gardées dans profiles.search_profile pour la fois suivante.
// Secrets requis : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import { loadPrograms, withAffiliate } from "../_shared/affiliate.ts";
import { regionFrom, round, sortOffers, type OfferOut } from "../_shared/comparison.ts";
import { avgMonthlyFirstYear, type GasOffer, type MarketOffer } from "../_shared/offers.ts";
import {
  ARCEP_BOX_MAP, ARCEP_MOBILE_MAP, HC_SHARE, boxReasons, boxToOffer, electricityReasons, electricityToOffer, energyMetrics, eur,
  INSURANCE_REASONS, ONLINE_INSURERS, gasReasons, gasToOffer, searchGas, insurerOffers, limitOffers, mobileReasons, onlyBest, pickInsurer, nearestKva, parseData, regulatedAnnual, regulatedAnnualOf, searchBox, searchElectricity,
  searchMobile, youngDriverFacts, type BoxLine, type BoxPriority, type EnergyOfferRow, type MobilePriority, type SearchResult,
} from "../_shared/search.ts";

const CATEGORIES = new Set([
  "telecom_mobile", "telecom_internet", "electricite", "gaz",
  "assurance_auto", "assurance_habitation", "assurance_sante", "eau",
]);

Deno.serve(async (req) => {
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  try {
    const jwt = parseBearer(req.headers.get("Authorization"));
    if (!jwt) return json({ error: "non authentifié" }, 401);
    const { data: u, error: uErr } = await admin.auth.getUser(jwt);
    const userId = u?.user?.id;
    if (uErr || !userId) return json({ error: "session invalide" }, 401);

    const body = await req.json().catch(() => ({}));
    const category = String(body.category ?? "");
    if (!CATEGORIES.has(category)) return json({ error: "catégorie inconnue" }, 400);
    const answers: Record<string, unknown> = body.answers && typeof body.answers === "object" ? body.answers : {};

    const { data: profile } = await admin.from("profiles").select("*").eq("id", userId).maybeSingle();
    const premium = profile?.is_premium === true;
    const region = regionFrom(profile?.postal_code ?? null);

    // On garde les réponses (facultatif : si la colonne manque, on continue).
    if (body.save !== false) {
      const prev = (profile?.search_profile && typeof profile.search_profile === "object") ? profile.search_profile : {};
      await admin.from("profiles").update({ search_profile: { ...prev, [category]: answers } }).eq("id", userId)
        .then(() => {}, () => {});
    }

    const result = await search(admin, category, answers, premium, region);
    // Lien partenaire si la marque a un programme d'affiliation actif (le classement est déjà fait).
    result.offers = withAffiliate(result.offers, await loadPrograms(admin));
    return json({ ...result, premium, saved_answers: answers });
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
});

// deno-lint-ignore no-explicit-any
async function search(admin: any, category: string, a: Record<string, unknown>, premium: boolean, region: string): Promise<SearchResult> {
  const num = (v: unknown) => { const n = Number(v); return Number.isFinite(n) && n > 0 ? n : null; };
  const base = { category, facts: [] as string[], estimate: null, links: [] as SearchResult["links"], reasons: [] as string[] };

  if (category === "telecom_mobile") {
    const data = parseData(a.data);
    const priority = (["price", "value", "network"].includes(String(a.priority)) ? a.priority : "value") as MobilePriority;
    const raw = await listMarketOffers(admin, category);
    const offers = searchMobile(raw, data, num(a.budget), priority);
    const bestRaw = offers.length ? raw.find((o) => o.url === offers[0].url && o.provider === offers[0].name && Math.abs(avgMonthlyFirstYear(o) - (offers[0].monthly_price ?? 0)) < .01) : undefined;
    return {
      ...base,
      headline: offers.length ? "Ton meilleur forfait" : "Aucun forfait ne correspond",
      reasons: bestRaw ? mobileReasons(bestRaw, priority) : [],
      facts: offers.length
        ? ["Prix relevés chaque jour sur les sites des opérateurs, promo comprise sur 12 mois.",
          "Note réseau : mesures officielles Arcep 2026 (appels, internet, vidéo, débit). Réseau non précisé par l'opérateur : compté comme le moins bon, par prudence."]
        : ["Aucune offre relevée ces 7 derniers jours ne correspond. Essaie un budget plus large ou moins de Go."],
      ...onlyBest(offers),
      links: [ARCEP_MOBILE_MAP],
    };
  }

  if (category === "telecom_internet") {
    const line: BoxLine = a.fibre === true || a.fibre === "yes" ? "fibre" : a.fibre === false || a.fibre === "no" ? "other" : "unknown";
    const priority = (["price", "speed", "value"].includes(String(a.priority)) ? a.priority : "value") as BoxPriority;
    const tv = a.tv === true || a.tv === "yes" ? true : null;
    const found = searchBox(await listMarketOffers(admin, category), line, priority, tv, num(a.budget));
    return {
      ...base,
      headline: found.length ? "Ta meilleure box" : "Aucune box ne correspond",
      reasons: found.length ? boxReasons(found[0], priority) : [],
      facts: found.length
        ? [
          "Prix relevés chaque jour sur les sites des opérateurs : promo et frais de mise en service comptés sur 12 mois.",
          ...(line === "unknown" ? ["Toutes les technologies sont comparées : vérifie que la fibre arrive chez toi avant de choisir une offre fibre."] : []),
          "La plupart des opérateurs résilient l'ancienne box pour toi et remboursent une partie des frais de résiliation.",
        ]
        : [line === "other"
          ? "Aucune box ADSL, 4G ou 5G relevée ces 7 derniers jours ne correspond. Essaie sans la TV ou avec un budget plus large."
          : "Aucune offre relevée ces 7 derniers jours ne correspond. Essaie sans la TV ou avec un budget plus large."],
      ...onlyBest(found.map(boxToOffer)),
      links: line === "unknown" ? [ARCEP_BOX_MAP] : [],
    };
  }

  if (category === "electricite") {
    const kwh = num(a.kwh) ?? 4500;
    const kva = nearestKva(num(a.kva));
    const option = a.option === "hp_hc" ? "hp_hc" : "base";
    const rows = await listEnergyOffers(admin, kva, option);
    const ranked = searchElectricity(rows, kwh, a.green === true || a.green === "yes");
    const regulated = rows.length ? regulatedAnnualOf(rows[0], kwh) : null;
    const optLabel = option === "hp_hc" ? `heures pleines / creuses (${Math.round(HC_SHARE * 100)} % en heures creuses)` : "option base";
    return {
      ...base,
      headline: ranked.length ? "Ta meilleure offre d'électricité" : "Offres indisponibles pour l'instant",
      estimate: regulated != null ? { label: `Au tarif réglementé (${kwh.toLocaleString("fr-FR")} kWh/an, ${kva} kVA, ${optLabel})`, monthly: round(regulated / 12), annual: regulated } : null,
      reasons: ranked.length ? electricityReasons(ranked[0], kwh, regulated) : [],
      facts: ranked.length
        ? [
          `Toutes les offres du comparateur officiel du Médiateur national de l'énergie, relevé du ${new Date(rows[0].surveyed_on).toLocaleDateString("fr-FR")} (open data).`,
          "Avant de signer, vérifie si le prix est fixe ou indexé, et pour combien de temps.",
        ]
        : ["Le relevé des offres n'a pas pu être lu. Réessaie un peu plus tard."],
      ...onlyBest(ranked.map(electricityToOffer)),
    };
  }

  if (category === "gaz") {
    const kwh = num(a.kwh) ?? 10000;
    const m = energyMetrics(category, null, kwh)!;
    const { data } = await admin.from("market_prices").select("metric, avg_value")
      .eq("category", category).eq("region_code", "FR").in("metric", [m.fixed, m.variable]);
    const get = (k: string) => (data ?? []).find((r: { metric: string }) => r.metric === k)?.avg_value;
    const fixed = get(m.fixed), variable = get(m.variable);
    const reference = fixed != null && variable != null ? regulatedAnnual(Number(fixed), Number(variable), kwh) : null;
    const ranked = searchGas(await listGasOffers(admin), kwh);
    return {
      ...base,
      headline: ranked.length ? "Ta meilleure offre de gaz" : "Ton repère pour le gaz",
      estimate: reference != null ? { label: `Prix repère de la CRE pour ${kwh.toLocaleString("fr-FR")} kWh/an (${m.profile})`, monthly: round(reference / 12), annual: reference } : null,
      reasons: ranked.length ? gasReasons(ranked[0], kwh, reference) : [],
      facts: [
        ...(ranked.length
          ? ["Prix relevés chaque jour sur les grilles officielles des fournisseurs (zone tarifaire 1). Selon ta commune, le kWh peut coûter quelques dixièmes de centime de plus, chez tous les fournisseurs."]
          : ["Les grilles des fournisseurs n'ont pas pu être lues aujourd'hui : voici le prix repère officiel."]),
        "Avant de signer, vérifie si le prix est fixe ou indexé, et pour combien de temps.",
      ],
      ...onlyBest(ranked.map(gasToOffer)),
    };
  }

  // Assurances : les assureurs ne publient pas de prix. On n'en invente pas et on n'envoie
  // pas vers un comparateur : un seul assureur conseillé (100 % en ligne, offre jeune conducteur
  // vérifiée si besoin), présenté comme tel et jamais comme « le moins cher ». En attente d'un
  // partenariat devis pour afficher un vrai prix.
  if (category === "assurance_auto") {
    const young = a.young === true;
    const aac = a.aac === true;
    return {
      ...base,
      headline: young ? "Ton assureur jeune conducteur" : "Ton assureur auto",
      reasons: INSURANCE_REASONS,
      facts: [
        "Les assureurs ne publient pas leurs prix : le prix dépend de ton profil et de la voiture. Ton devis est gratuit et sans engagement.",
        ...(young ? youngDriverFacts(aac) : ["Après 1 an de contrat, tu peux résilier à tout moment : le nouvel assureur s'occupe de tout."]),
        "Une fois assuré, scanne ton avis d'échéance : on te dira si tu paies plus que la moyenne.",
      ],
      ...onlyBest(pick(insurerOffers(await listProviders(admin, category, true), young), ONLINE_INSURERS[young ? "auto_young" : "auto"])),
    };
  }

  if (category === "assurance_habitation") {
    const tenant = a.status !== "owner";
    const flat = a.home !== "house";
    return {
      ...base,
      headline: "Ton assureur habitation",
      reasons: INSURANCE_REASONS,
      facts: [
        tenant ? "Locataire : l'assurance est obligatoire, ton propriétaire peut te demander l'attestation chaque année."
          : flat ? "Propriétaire en copropriété : la responsabilité civile est obligatoire." : "Propriétaire d'une maison : l'assurance n'est pas obligatoire, mais fortement conseillée.",
        "Les assureurs ne publient pas leurs prix : le prix dépend de ton logement. Ton devis est gratuit et sans engagement.",
        "Après 1 an de contrat, tu peux résilier à tout moment : le nouvel assureur s'occupe de la résiliation.",
      ],
      ...onlyBest(pick(sortOffers(await listProviders(admin, category)), ONLINE_INSURERS.habitation)),
    };
  }

  if (category === "assurance_sante") {
    const persons = num(a.persons) ?? 1;
    return {
      ...base,
      headline: persons > 1 ? `Ta mutuelle pour ${persons} personnes` : "Ta mutuelle",
      reasons: INSURANCE_REASONS,
      facts: [
        "Les mutuelles ne publient pas leurs prix : ils dépendent de l'âge et du nombre de personnes. Ton devis est gratuit et sans engagement.",
        "Avec le 100 % Santé, une partie des lunettes, des soins dentaires et des aides auditives est remboursée sans reste à charge avec toute mutuelle responsable.",
        "Après 1 an de contrat, tu peux changer de mutuelle à tout moment, sans frais.",
      ],
      ...onlyBest(pick(sortOffers(await listProviders(admin, category)), ONLINE_INSURERS.sante)),
    };
  }

  // eau : monopole local, on donne le prix moyen de ton département.
  const m3 = num(a.m3) ?? 120;
  const price = (await findRef(admin, "eau", "unit_price_m3", region)) ?? (await findRef(admin, "eau", "unit_price_m3", "FR"));
  return {
    ...base,
    headline: "Ton eau",
    estimate: price != null ? { label: `Ta facture estimée pour ${m3} m³ par an (eau + assainissement, prix de ton secteur)`, monthly: round(price * m3 / 12), annual: round(price * m3) } : null,
    reasons: [],
    facts: [
      "Le service de l'eau est choisi par ta commune : on ne peut pas changer de fournisseur.",
      "Le levier, c'est la consommation : une chasse d'eau qui fuit peut coûter plus de 100 € par an.",
    ],
    offers: [], total: 0, limited: false,
  };
}

// deno-lint-ignore no-explicit-any
async function findRef(admin: any, category: string, metric: string, region: string): Promise<number | null> {
  const { data } = await admin.from("market_prices").select("avg_value")
    .eq("category", category).eq("metric", metric).eq("region_code", region)
    .order("valid_from", { ascending: false }).limit(1).maybeSingle();
  return data?.avg_value != null ? Number(data.avg_value) : null;
}

// deno-lint-ignore no-explicit-any
async function listMarketOffers(admin: any, category: string): Promise<MarketOffer[]> {
  const since = new Date(Date.now() - 7 * 86_400_000).toISOString();
  const { data, error } = await admin.from("market_offers")
    .select("provider, name, monthly_price, promo_months, price_after_promo, data_go, network, commitment_months, url, checked_at, speed_mbps, tech, tv, setup_fee")
    .eq("category", category).eq("active", true).gte("checked_at", since).limit(500);
  if (error || !data) return [];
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
  const { data: last } = await admin.from("energy_offers").select("surveyed_on").eq("energy", "electricite")
    .order("surveyed_on", { ascending: false }).limit(1).maybeSingle();
  if (!last) return [];
  const { data, error } = await admin.from("energy_offers").select("*")
    .eq("energy", "electricite").eq("kva", kva).eq("option", option).eq("surveyed_on", last.surveyed_on).limit(500);
  if (error || !data) return [];
  const n = (v: unknown) => v == null ? null : Number(v);
  // deno-lint-ignore no-explicit-any
  return data.map((r: any) => ({
    ...r, sub_month: Number(r.sub_month), kwh_base: n(r.kwh_base), kwh_hp: n(r.kwh_hp), kwh_hc: n(r.kwh_hc),
    trv_sub_month: n(r.trv_sub_month), trv_kwh_base: n(r.trv_kwh_base), trv_kwh_hp: n(r.trv_kwh_hp), trv_kwh_hc: n(r.trv_kwh_hc),
  }));
}

// deno-lint-ignore no-explicit-any
async function listProviders(admin: any, category: string, young = false) {
  const columns = `name, website, affiliate_url, offer_label, monthly_price, highlight${young ? ", young_driver_url" : ""}`;
  const { data, error } = await admin.from("providers").select(columns).eq("category", category).eq("active", true).limit(100);
  if (!error) return data ?? [];
  const { data: all } = await admin.from("providers").select("name, website, affiliate_url, offer_label, monthly_price, highlight")
    .eq("category", category).eq("active", true).limit(100);
  return all ?? [];
}

/** Offres de gaz relevées ces 7 derniers jours. */
// deno-lint-ignore no-explicit-any
async function listGasOffers(admin: any): Promise<GasOffer[]> {
  const since = new Date(Date.now() - 7 * 86_400_000).toISOString();
  const { data, error } = await admin.from("gas_offers").select("provider, offer, min_kwh, max_kwh, sub_year, kwh_price, price_type, url")
    .eq("active", true).gte("checked_at", since).limit(500);
  if (error || !data) return [];
  // deno-lint-ignore no-explicit-any
  return data.map((r: any) => ({ ...r, sub_year: Number(r.sub_year), kwh_price: Number(r.kwh_price) }));
}

/** L'assureur conseillé, seul (liste vide si aucun). */
function pick(offers: OfferOut[], preferred: string[]): OfferOut[] {
  const o = pickInsurer(offers, preferred);
  return o ? [o] : [];
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
}
