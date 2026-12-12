// Supabase Edge Function : ingest-offers
// Traite UNE page d'offres (forfaits mobiles ou box) déposée dans offer_pages par le workflow « Offres mobiles et box » :
// l'IA (passerelle compatible OpenAI, mêmes clés que extract-bill) en extrait les offres,
// _shared/offers.ts ne garde que celles dont le prix figure tel quel sur la page,
// puis market_offers est mise à jour pour cet opérateur.
// Appelée en boucle par le workflow jusqu'à { done: true }. Sans entrée utilisateur
// (elle ne lit que offer_pages) : verify_jwt=false.
// Secrets : SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, OPENAI_BASE_URL, OPENAI_API_KEY(_2, _3…),
// OFFERS_MODEL (facultatif : modèle texte, distinct du modèle de vision pour ne pas
// entamer le quota des scans).

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { collectKeys, KeyRing, LlmHttpError, parseRetryAfter, stripReasoning } from "../_shared/llm_retry.ts";
import { trimGasText, trimPageText, validateBoxOffer, validateGasOffer, validateOffer, type GasOffer, type MarketOffer, type RawGas, type RawOffer } from "../_shared/offers.ts";

const KEYS = new KeyRing(collectKeys((n) => Deno.env.get(n)));
// Modèles texte essayés dans l'ordre (un modèle retiré par le fournisseur passe au suivant).
const MODELS = [Deno.env.get("OFFERS_MODEL"), "openai/gpt-oss-120b", "llama-3.3-70b-versatile", "openai/gpt-oss-20b"]
  .filter((m): m is string => !!m);

const PROMPT = `Tu lis le texte d'une page officielle d'un opérateur mobile français.
Liste TOUS les forfaits mobiles proposés sur la page, sans en inventer aucun.
Réponds uniquement en JSON : {"offers":[{"name":texte,"monthly_price":nombre,"promo_months":nombre|null,
"price_after_promo":nombre|null,"data_go":nombre|null,"unlimited_data":booléen,"network":"4G"|"5G"|null,
"commitment_months":nombre,"phone_included":booléen,"requires_other_subscription":booléen}]}
Règles :
- monthly_price = le prix mensuel affiché, exactement comme sur la page (promo comprise).
- Si le prix augmente après quelques mois : promo_months = durée, price_after_promo = prix ensuite.
- data_go = volume de données en Go (50 Mo = 0.05). Data illimitée : unlimited_data=true, data_go=null.
- phone_included=true pour une offre avec téléphone ; requires_other_subscription=true si l'offre ou ce prix
  est réservé aux abonnés d'un autre service (box, carte de fidélité, offre famille…).
- commitment_months = 0 si sans engagement.
- Si le prix est « à partir de » pour une plage de volumes (ex. « de 20 à 60 Go »), data_go = le plus petit volume.
- Les blocs « === Volume choisi : X === » donnent le prix affiché quand on choisit le volume X : une offre par bloc.
- Un bouton ou onglet « Abonné Freebox » / « Client box » affiché à côté d'un prix est une simple bascule :
  le prix affiché par défaut vaut pour tous (requires_other_subscription=false), sauf mention « réservé aux abonnés ».
- requires_other_subscription=true aussi pour une offre réservée à une tranche d'âge (18-26 ans, jeunes),
  aux étudiants ou aux clients d'un autre produit.
- Ignore les options, recharges, cartes prépayées à l'unité et forfaits pour objets connectés.`;

const BOX_PROMPT = `Tu lis le texte d'une page officielle d'un fournisseur d'accès internet français.
Liste TOUTES les offres box internet proposées sur la page, sans en inventer aucune.
Réponds uniquement en JSON : {"offers":[{"name":texte,"monthly_price":nombre,"promo_months":nombre|null,
"price_after_promo":nombre|null,"tech":"fibre"|"adsl"|"4g"|"5g","speed":nombre|null,"speed_unit":"Mb/s"|"Gb/s"|null,
"tv_included":booléen,"setup_fee":nombre|null,"commitment_months":nombre,"requires_other_subscription":booléen}]}
Règles :
- monthly_price = le prix mensuel affiché, exactement comme sur la page (promo comprise).
- Si le prix augmente après quelques mois : promo_months = durée, price_after_promo = prix ensuite.
- tech = la technologie de l'offre telle qu'écrite (fibre ; adsl/vdsl ; box 4G ; box 5G). Une même offre
  vendue en fibre ET en ADSL à des prix différents = deux offres.
- speed = débit descendant maximal annoncé (ex. « jusqu'à 8 Gbit/s » → 8 et "Gb/s").
- tv_included = true si la TV (décodeur ou chaînes) est incluse dans ce prix.
- setup_fee = frais de mise en service / d'activation, s'ils sont écrits ; sinon null.
- commitment_months = durée d'engagement (0 si sans engagement).
- requires_other_subscription=true si ce prix est réservé aux clients d'un forfait mobile du même opérateur,
  à une offre groupée box + mobile, aux moins de 26 ans, ou à une autre condition particulière.
- Ignore les options, décodeurs ou équipements vendus à part et les offres professionnelles.`;

const GAS_PROMPT = `Tu lis le texte d'une page ou d'une grille tarifaire officielle d'un fournisseur de gaz naturel français.
Liste les offres de gaz naturel pour les particuliers, sans en inventer aucune. Ignore l'électricité.
Pour chaque offre, donne une ligne PAR TRANCHE de consommation annuelle (ex. 0-4 000 kWh, 4 000-30 000 kWh ;
« Base / B0 / B1 » ; « cuisson / chauffage »), avec les prix TTC de la ZONE 1 (ou, si la grille n'a pas de zone 1,
de la première zone listée, ex. zone A). Si la grille n'a pas de zones, prends les prix affichés.
Réponds uniquement en JSON : {"offers":[{"offer":texte,"min_kwh":nombre,"max_kwh":nombre|null,
"subscription_ttc":nombre,"subscription_period":"mois"|"an","kwh_price_ttc":nombre,"kwh_unit":"€/kWh"|"c€/kWh",
"price_type":"fixe"|"indexé"|null}]}
Règles :
- Recopie les nombres EXACTEMENT comme écrits (ex. 0,19133 → 0.19133 ; 15,40 c€/kWh → 15.40 et kwh_unit "c€/kWh").
- subscription_ttc = l'abonnement TTC tel qu'écrit, avec sa période (par mois ou par an).
- Prends toujours la colonne TTC, jamais HT/HTT.
- Une tranche « cuisson / eau chaude » sans bornes : min_kwh 0, max_kwh 4000 ; « chauffage » : min_kwh 4000, max_kwh 30000 (ou la borne écrite).
- Base = 0 à 1 000 kWh, B0 = 1 000 à 6 000 kWh, B1 = 6 000 à 30 000 kWh, sauf bornes écrites dans le document.
- price_type = "fixe" si le prix du kWh est fixe pendant la durée de l'offre, "indexé" s'il suit le prix repère ou un indice.
- Ignore les offres professionnelles, le biométhane en option payante et les grilles par commune.`;

Deno.serve(async () => {
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  try {
    const since = new Date(Date.now() - 2 * 86_400_000).toISOString();
    const { data: page } = await admin.from("offer_pages").select("*")
      .is("processed_at", null).gte("fetched_at", since)
      .order("fetched_at", { ascending: true }).limit(1).maybeSingle();
    if (!page) return json({ done: true });

    // Réserve la page tout de suite : deux appels simultanés ne la traitent pas deux fois.
    const { data: claimed } = await admin.from("offer_pages").update({ processed_at: new Date().toISOString() })
      .eq("id", page.id).is("processed_at", null).select("id");
    if (!claimed?.length) return json({ done: false, skipped: page.id });

    if (page.category === "gaz") return json(await ingestGas(admin, page));
    const text = trimPageText(page.page_text);
    let raw: RawOffer[] = [];
    let error: string | null = null;
    try {
      raw = await extractOffers(text, page.category === "telecom_internet" ? BOX_PROMPT : PROMPT);
    } catch (e) {
      error = String(e instanceof Error ? e.message : e).slice(0, 300);
    }
    const validate = page.category === "telecom_internet" ? validateBoxOffer : validateOffer;
    const valid = raw.map((r) => validate(r, page.provider, page.url, text))
      .filter((o): o is MarketOffer => o != null);

    const now = new Date().toISOString();
    if (valid.length) {
      // Toutes les offres de l'opérateur repassent inactives, puis celles lues aujourd'hui sont réactivées.
      // On ne touche à rien si la lecture a échoué : les offres de la semaine dernière restent.
      await admin.from("market_offers").update({ active: false })
        .eq("category", page.category).eq("provider", page.provider).lt("checked_at", page.fetched_at);
      // Une même clé deux fois dans un upsert fait échouer tout le lot : on garde la première.
      const seen = new Set<string>();
      const rows = valid.filter((o) => {
        const k = `${o.name}|${o.monthly_price}|${o.data_go}`;
        return !seen.has(k) && seen.add(k);
      }).map((o) => ({ ...o, category: page.category, active: true, checked_at: now }));
      const { error: upErr } = await admin.from("market_offers")
        .upsert(rows, { onConflict: "category,provider,name,monthly_price,data_go" });
      if (upErr) error = upErr.message;
    }
    // `raw` est gardé pour le diagnostic (récapitulatif du workflow) : on voit pourquoi une offre est écartée.
    const result = { read: raw.length, kept: valid.length, rejected: raw.length - valid.length, error, raw };
    await admin.from("offer_pages").update({ result }).eq("id", page.id);
    return json({ done: false, page: page.id, provider: page.provider, read: result.read, kept: result.kept, rejected: result.rejected, error });
  } catch (e) {
    console.error("ingest-offers error:", e);
    return json({ error: String(e instanceof Error ? e.message : e) }, 500);
  }
});

async function extractOffers(text: string, prompt: string): Promise<RawOffer[]> {
  const base = (Deno.env.get("OPENAI_BASE_URL") ?? "").replace(/\/$/, "");
  if (!base) throw new Error("OPENAI_BASE_URL manquant");
  let last: unknown = null;
  const attempts = MODELS.flatMap((m) => [{ model: m, strict: true }, { model: m, strict: false }]);
  for (const { model, strict } of attempts) {
    try {
      return await KEYS.run(async (key) => {
        const res = await fetch(`${base}/chat/completions`, {
          method: "POST",
          headers: { "content-type": "application/json", authorization: `Bearer ${key}` },
          body: JSON.stringify({
            model, temperature: 0, max_tokens: strict ? 2500 : 4000,
            // Sans format JSON forcé en second essai : certaines pages font échouer la validation JSON de l'API.
            ...(strict ? { response_format: { type: "json_object" } } : {}),
            messages: [{ role: "system", content: prompt }, { role: "user", content: text }],
          }),
        });
        if (!res.ok) throw new LlmHttpError(res.status, await res.text(), parseRetryAfter(res.headers));
        const out = (await res.json()).choices?.[0]?.message?.content ?? "";
        const s = stripReasoning(out);
        const obj = JSON.parse(s.slice(s.indexOf("{"), s.lastIndexOf("}") + 1));
        return Array.isArray(obj.offers) ? obj.offers : [];
      });
    } catch (e) {
      last = e;
      // Modèle inconnu/retiré, JSON invalide : on essaie la variante suivante. Toute autre erreur remonte.
      if (!(e instanceof SyntaxError) && (!(e instanceof LlmHttpError) || ![400, 404].includes(e.status))) throw e;
    }
  }
  throw last ?? new Error("aucun modèle disponible");
}

/** Grille de gaz : extraction, validation, puis remplacement des offres de ce fournisseur. */
// deno-lint-ignore no-explicit-any
async function ingestGas(admin: any, page: any) {
  const text = trimGasText(page.page_text);
  let raw: RawGas[] = [];
  let error: string | null = null;
  try {
    raw = await extractOffers(text, GAS_PROMPT) as RawGas[];
  } catch (e) {
    error = String(e instanceof Error ? e.message : e).slice(0, 300);
  }
  // Validation sur le texte complet : un prix coupé de l'extrait reste vérifiable.
  const seen = new Set<string>();
  const valid = raw.map((r) => validateGasOffer(r, page.provider, page.url, page.page_text))
    .filter((o): o is GasOffer => o != null)
    .filter((o) => { const k = `${o.offer}|${o.min_kwh}|${o.kwh_price}`; return !seen.has(k) && seen.add(k); });
  if (valid.length) {
    const now = new Date().toISOString();
    // Les offres relevées avant cette page (même fournisseur, même adresse) sont remplacées.
    await admin.from("gas_offers").update({ active: false }).eq("provider", page.provider).eq("url", page.url).lt("checked_at", page.fetched_at);
    const { error: insErr } = await admin.from("gas_offers").insert(valid.map((o) => ({ ...o, active: true, checked_at: now })));
    if (insErr) error = insErr.message;
  }
  const result = { read: raw.length, kept: valid.length, rejected: raw.length - valid.length, error, raw };
  await admin.from("offer_pages").update({ result }).eq("id", page.id);
  return { done: false, page: page.id, provider: page.provider, read: result.read, kept: result.kept, rejected: result.rejected, error };
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
}
