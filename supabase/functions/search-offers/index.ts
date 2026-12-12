// Supabase Edge Function : search-offers
// « Trouver une offre » sans facture : l'utilisateur dit ce qu'il cherche
// (Go, kWh, jeune conducteur…), on répond avec les vraies offres relevées ou
// les grilles officielles. Gratuit : 3 offres ; Premium : toute la liste.
// Les réponses sont gardées dans profiles.search_profile pour la fois suivante.
// Secrets requis : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseBearer } from "../_shared/account.ts";
import { regionFrom, round, sortOffers } from "../_shared/comparison.ts";
import type { MarketOffer } from "../_shared/offers.ts";
import {
  ARCEP_BOX_MAP, ARCEP_MOBILE_MAP, OFFICIAL_ENERGY_COMPARATOR, energyMetrics, eur, insuranceComparators,
  insurerOffers, limitOffers, parseData, regulatedAnnual, searchMobile, youngDriverFacts, type MobilePriority, type SearchResult,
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
  const base = { category, facts: [] as string[], estimate: null, links: [] as SearchResult["links"] };

  if (category === "telecom_mobile") {
    const data = parseData(a.data);
    const priority = (["price", "value", "network"].includes(String(a.priority)) ? a.priority : "value") as MobilePriority;
    const offers = searchMobile(await listMarketOffers(admin, category), data, num(a.budget), priority);
    const checked = offers.length ? "Prix relevés chaque jour sur les sites des opérateurs, classés par coût réel sur 12 mois (promo comprise)." : "Aucune offre relevée ces 7 derniers jours pour ces critères.";
    return {
      ...base,
      headline: data === "unlimited" ? "Les forfaits illimités les moins chers" : data ? `Les forfaits d'au moins ${data} Go les moins chers` : "Les forfaits les moins chers",
      facts: [checked,
        priority === "price" ? "Classées du moins cher au plus cher." : priority === "network" ? "Classées par qualité du réseau (mesures officielles Arcep 2026), puis par prix." : "Classées par rapport qualité-prix : le prix, corrigé par la qualité du réseau mesurée par l'Arcep (2026).",
        "Note réseau : moyenne des mesures Arcep 2026 (appels, navigation, vidéo, débit en zone rurale). Un réseau non précisé par l'opérateur est compté comme le moins bon, par prudence.",
        "Offres réservées (moins de 26 ans, clients box, étudiants) exclues. Une seule offre par opérateur, la moins chère."],
      ...limitOffers(offers, premium),
      links: [ARCEP_MOBILE_MAP],
    };
  }

  if (category === "telecom_internet") {
    const ref = await findRef(admin, category, "monthly_avg", "FR");
    const offers = sortOffers(await listProviders(admin, category));
    return {
      ...base,
      headline: "Les box internet",
      estimate: ref ? { label: "Prix moyen d'une box en France", monthly: round(ref), annual: round(ref * 12) } : null,
      facts: ["Commence par vérifier les débits disponibles à ton adresse : la fibre change tout.", "Les prix des box changent souvent : vérifie le prix après la promo sur le site de l'opérateur."],
      ...limitOffers(offers, premium),
      links: [ARCEP_BOX_MAP],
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
    const name = category === "electricite" ? "tarif réglementé (Tarif Bleu)" : "prix repère du gaz (CRE)";
    return {
      ...base,
      headline: category === "electricite" ? "Électricité : ton prix de référence" : "Gaz : ton prix de référence",
      estimate: annual != null ? { label: `Au ${name}, ${kwh.toLocaleString("fr-FR")} kWh/an, ${m.profile}`, monthly: round(annual / 12), annual } : null,
      facts: [
        `Une offre n'est intéressante que si elle coûte moins que ${annual != null ? eur(annual) + " par an" : "ce prix de référence"} pour ta consommation, abonnement compris.`,
        "Changer de fournisseur est gratuit, sans coupure ni intervention : le nouveau fournisseur s'occupe de tout.",
      ],
      ...limitOffers(sortOffers(await listProviders(admin, category)), premium),
      links: [OFFICIAL_ENERGY_COMPARATOR],
    };
  }

  if (category === "assurance_auto") {
    const young = a.young === true;
    const aac = a.aac === true;
    const rows = await listProviders(admin, category, true);
    return {
      ...base,
      headline: young ? "Assurance auto jeune conducteur" : "Assurance auto",
      facts: [
        "Les assureurs ne publient pas de prix : chacun fait un devis selon ton profil. Pour de vrais prix côte à côte, remplis un comparateur une seule fois.",
        ...(young ? youngDriverFacts(aac) : ["Depuis la loi Hamon, tu peux résilier ton assurance auto à tout moment après 1 an : le nouvel assureur s'occupe de la résiliation."]),
      ],
      ...limitOffers(insurerOffers(rows, young), premium),
      links: insuranceComparators("auto"),
    };
  }

  if (category === "assurance_habitation" || category === "assurance_sante") {
    const persons = category === "assurance_sante" ? (num(a.persons) ?? 1) : 1;
    const ref = await findRef(admin, category, "monthly_avg", "FR");
    const kind = category === "assurance_sante" ? "sante" : "habitation";
    return {
      ...base,
      headline: category === "assurance_sante" ? "Mutuelle santé" : "Assurance habitation",
      estimate: ref ? {
        label: category === "assurance_sante" ? `Coût moyen en France pour ${persons} personne${persons > 1 ? "s" : ""}` : "Coût moyen en France",
        monthly: round(ref * persons), annual: round(ref * persons * 12),
      } : null,
      facts: [
        "Les prix dépendent de ton profil : un comparateur donne de vrais devis côte à côte en un seul formulaire.",
        "Après 1 an de contrat, tu peux résilier à tout moment : le nouvel assureur s'en charge pour toi.",
      ],
      ...limitOffers(sortOffers(await listProviders(admin, category)), premium),
      links: insuranceComparators(kind),
    };
  }

  // eau : monopole local, on donne le prix moyen de ton département.
  const m3 = num(a.m3) ?? 120;
  const price = (await findRef(admin, "eau", "unit_price_m3", region)) ?? (await findRef(admin, "eau", "unit_price_m3", "FR"));
  return {
    ...base,
    headline: "Eau : pas de fournisseur à choisir",
    estimate: price != null ? { label: `Prix moyen ${region !== "FR" ? "dans ton département" : "en France"} pour ${m3} m³/an (eau + assainissement)`, monthly: round(price * m3 / 12), annual: round(price * m3) } : null,
    facts: [
      "Le service de l'eau est choisi par ta commune : on ne peut pas changer de fournisseur.",
      "Le levier, c'est ta consommation : une fuite de chasse d'eau peut coûter plus de 100 € par an.",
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
