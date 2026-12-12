// Supabase Edge Function : search-offers
// « Trouver une offre » sans facture : l'utilisateur dit ce qu'il cherche
// (Go, kWh, jeune conducteur…), on répond avec les vraies offres relevées ou
// les grilles officielles. Gratuit : 3 offres ; Premium : toute la liste.
// Les réponses sont gardées dans profiles.search_profile pour la fois suivante.
// Secrets requis : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import { regionFrom, round, sortOffers } from "../_shared/comparison.ts";
import { avgMonthlyFirstYear, type MarketOffer } from "../_shared/offers.ts";
import {
  ARCEP_BOX_MAP, ARCEP_MOBILE_MAP, OFFICIAL_ENERGY_COMPARATOR, energyMetrics, eur, insuranceComparators,
  insurerOffers, limitOffers, parseData, regulatedAnnual, searchMobile, youngDriverFacts, type MobilePriority, type SearchResult, mobileReasons, toolAsOffer,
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
      ...limitOffers(offers, premium),
      links: [ARCEP_MOBILE_MAP],
    };
  }

  if (category === "telecom_internet") {
    const fibre = a.fibre;
    const providers = sortOffers(await listProviders(admin, category));
    const offers = fibre === "unknown" || fibre == null
      ? [toolAsOffer(ARCEP_BOX_MAP, "Étape 1 : vérifie en 30 secondes si la fibre arrive chez toi, et quels opérateurs la proposent"), ...providers]
      : providers;
    return {
      ...base,
      headline: fibre === "unknown" || fibre == null ? "Commence par ici" : "Les box à comparer",
      reasons: fibre === "unknown" || fibre == null
        ? ["La fibre change tout : débit, prix et choix d'opérateurs", "Carte officielle de l'Arcep, gratuite, à ton adresse exacte"]
        : [],
      facts: [
        "Regarde toujours le prix après la promo : c'est lui que tu paieras la 2e année.",
        "La plupart des opérateurs résilient l'ancienne box pour toi et remboursent les frais de résiliation jusqu'à un plafond.",
      ],
      ...limitOffers(offers, premium),
    };
  }

  if (category === "electricite" || category === "gaz") {
    const kwh = num(a.kwh) ?? (category === "electricite" ? 4500 : 10000);
    const m = energyMetrics(category, num(a.kva), kwh)!;
    const { data } = await admin.from("market_prices").select("metric, avg_value")
      .eq("category", category).eq("region_code", "FR").in("metric", [m.fixed, m.variable]);
    const get = (k: string) => (data ?? []).find((r: { metric: string }) => r.metric === k)?.avg_value;
    const fixed = get(m.fixed), variable = get(m.variable);
    const annual = fixed != null && variable != null ? regulatedAnnual(Number(fixed), Number(variable), kwh) : null;
    const offers = [
      toolAsOffer(OFFICIAL_ENERGY_COMPARATOR, "Toutes les offres de France classées par prix pour ta consommation. Service public, gratuit, sans démarchage."),
      ...sortOffers(await listProviders(admin, category)),
    ];
    return {
      ...base,
      headline: "Ton meilleur prix d'énergie",
      estimate: annual != null ? { label: `Ce que tu paierais au tarif de référence (${kwh.toLocaleString("fr-FR")} kWh/an, ${m.profile})`, monthly: round(annual / 12), annual } : null,
      reasons: [
        "Le comparateur officiel liste toutes les offres, sans en favoriser aucune",
        annual != null ? `Ton repère : une bonne offre coûte moins de ${eur(annual)} par an, abonnement compris` : "Compare toujours abonnement compris",
        "Changer de fournisseur est gratuit, sans coupure ni intervention",
      ],
      facts: ["Méfie-toi des prix « fixes » très bas la 1re année : regarde le prix sur toute la durée du contrat."],
      ...limitOffers(offers, premium),
    };
  }

  if (category === "assurance_auto") {
    const young = a.young === true;
    const aac = a.aac === true;
    const insurers = insurerOffers(await listProviders(admin, category, true), young);
    const offers = [toolAsOffer(insuranceComparators("auto")[0], "Tes vrais prix chez plusieurs assureurs, en un seul formulaire de 3 minutes"), ...insurers];
    return {
      ...base,
      headline: young ? "Ta meilleure assurance jeune conducteur" : "Ta meilleure assurance auto",
      reasons: [
        "Les assureurs ne publient pas leurs prix : seul un devis donne le vrai prix pour ton profil",
        "Un seul formulaire, plusieurs devis chiffrés côte à côte : le moins cher saute aux yeux",
        ...(young ? [aac ? "Dis bien que tu as fait la conduite accompagnée : la surprime est plafonnée à 50 % au lieu de 100 %" : "Ta surprime est plafonnée par la loi à 100 % la 1re année, puis elle baisse chaque année sans accident"] : []),
      ],
      facts: young ? youngDriverFacts(aac) : ["Après 1 an de contrat, tu peux résilier à tout moment : le nouvel assureur s'occupe de tout."],
      ...limitOffers(offers, premium),
    };
  }

  if (category === "assurance_habitation") {
    const tenant = a.status !== "owner";
    const flat = a.home !== "house";
    const offers = [toolAsOffer(insuranceComparators("habitation")[0], "Tes vrais prix chez plusieurs assureurs, en un seul formulaire"), ...sortOffers(await listProviders(admin, category))];
    return {
      ...base,
      headline: "Ta meilleure assurance habitation",
      reasons: [
        "Le prix dépend de ton logement : seul un devis donne le vrai prix",
        "Un formulaire, plusieurs devis chiffrés côte à côte",
        tenant ? "Locataire : l'assurance est obligatoire, ton propriétaire peut te demander l'attestation chaque année"
          : flat ? "Propriétaire en copropriété : la responsabilité civile est obligatoire" : "Propriétaire d'une maison : l'assurance n'est pas obligatoire, mais fortement conseillée",
      ],
      facts: ["Après 1 an de contrat, tu peux résilier à tout moment : le nouvel assureur s'occupe de la résiliation."],
      ...limitOffers(offers, premium),
    };
  }

  if (category === "assurance_sante") {
    const persons = num(a.persons) ?? 1;
    const offers = [toolAsOffer(insuranceComparators("sante")[0], `Tes vrais prix pour ${persons} personne${persons > 1 ? "s" : ""}, chez plusieurs mutuelles`), ...sortOffers(await listProviders(admin, category))];
    return {
      ...base,
      headline: "Ta meilleure mutuelle",
      reasons: [
        "Le prix dépend de l'âge et du nombre de personnes : seul un devis donne le vrai prix",
        "Un formulaire, plusieurs devis chiffrés côte à côte",
        "Avec le 100 % Santé, une partie des lunettes, des soins dentaires et des aides auditives est remboursée sans reste à charge avec toute mutuelle responsable",
      ],
      facts: ["Après 1 an de contrat, tu peux changer de mutuelle à tout moment, sans frais."],
      ...limitOffers(offers, premium),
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
    .select("provider, name, monthly_price, promo_months, price_after_promo, data_go, network, commitment_months, url, checked_at")
    .eq("category", category).eq("active", true).gte("checked_at", since).limit(500);
  if (error || !data) return [];
  // deno-lint-ignore no-explicit-any
  return data.map((o: any) => ({
    ...o,
    monthly_price: Number(o.monthly_price),
    price_after_promo: o.price_after_promo != null ? Number(o.price_after_promo) : null,
    data_go: o.data_go != null ? Number(o.data_go) : null,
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

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
}
