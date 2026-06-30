// ============================================================================
// refresh-market-prices — rafraîchit les prix de référence réglementés
// (électricité TRVE, gaz prix repère CRE) depuis des sources OFFICIELLES, et
// signale les références périmées. Pensée pour être appelée par un cron mensuel.
//
// PRINCIPE (règle d'or docs/04 §4 : NE JAMAIS inventer une valeur) :
//   • La fonction ne fabrique aucun prix : elle FETCH une source publique.
//   • Chaque valeur récupérée est VALIDÉE (fourchette plausible) avant écriture.
//   • Fail-safe : si la source échoue / la valeur est aberrante, on NE TOUCHE
//     À RIEN (l'ancienne valeur, sourcée, reste en place).
//
// CONFIG (secrets Supabase, optionnels) :
//   GAS_PRICE_SOURCE_URL   -> URL renvoyant un JSON { "value": <€/kWh TTC> }
//   ELEC_PRICE_SOURCE_URL  -> idem pour l'électricité (€/kWh TTC)
//   REFRESH_CRON_SECRET    -> si défini, l'appel doit fournir l'en-tête
//                             `x-cron-secret` identique (protège l'endpoint).
//   (SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY sont injectés automatiquement.)
//
// Sans URL configurée, la fonction se contente de SIGNALER les prix périmés
// (> 180 j) — utile et 100 % sans risque. On branche les URLs quand une source
// fiable est vérifiée.
// ============================================================================
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// Fourchettes de validation (€/kWh TTC) — au-delà, on refuse (anti-aberration).
const RANGES: Record<string, { min: number; max: number }> = {
  electricite: { min: 0.10, max: 0.40 },
  gaz: { min: 0.05, max: 0.30 },
};
const STALE_DAYS = 180;

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { "content-type": "application/json" },
  });
}

/// Récupère une valeur numérique depuis une URL renvoyant { value: number }
/// (ou un nombre brut). Retourne null si indisponible/illisible (fail-safe).
async function fetchValue(url: string | undefined): Promise<number | null> {
  if (!url) return null;
  try {
    const res = await fetch(url, { headers: { accept: "application/json" } });
    if (!res.ok) return null;
    const text = (await res.text()).trim();
    const parsed = text.startsWith("{") ? (JSON.parse(text).value) : Number(text);
    const n = Number(parsed);
    return Number.isFinite(n) ? n : null;
  } catch {
    return null;
  }
}

Deno.serve(async (req) => {
  // Protection optionnelle par secret (le cron envoie l'en-tête).
  const secret = Deno.env.get("REFRESH_CRON_SECRET");
  if (secret && req.headers.get("x-cron-secret") !== secret) {
    return json({ error: "unauthorized" }, 401);
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  const today = new Date().toISOString().slice(0, 10);
  const updated: string[] = [];
  const skipped: string[] = [];

  // 1) Rafraîchir les prix réglementés depuis leurs sources (si configurées).
  const sources: Array<{ category: string; url?: string; source: string }> = [
    {
      category: "gaz",
      url: Deno.env.get("GAS_PRICE_SOURCE_URL"),
      source: `Prix repère gaz CRE (auto, ${today})`,
    },
    {
      category: "electricite",
      url: Deno.env.get("ELEC_PRICE_SOURCE_URL"),
      source: `TRVE EDF option Base (auto, ${today})`,
    },
  ];

  for (const s of sources) {
    const value = await fetchValue(s.url);
    const range = RANGES[s.category];
    if (value == null) { skipped.push(`${s.category}: pas de source/valeur`); continue; }
    if (value < range.min || value > range.max) {
      skipped.push(`${s.category}: valeur ${value} hors fourchette [${range.min},${range.max}] -> ignorée`);
      continue;
    }
    const { error } = await admin
      .from("market_prices")
      .update({ avg_value: value, valid_from: today, source: s.source })
      .eq("category", s.category)
      .eq("region_code", "FR")
      .eq("metric", "unit_price_kwh");
    if (error) { skipped.push(`${s.category}: écriture échouée (${error.message})`); continue; }
    updated.push(`${s.category} -> ${value} €/kWh`);
  }

  // 2) Signaler les références périmées (> STALE_DAYS) — toujours, sans risque.
  const cutoff = new Date(Date.now() - STALE_DAYS * 86400_000).toISOString().slice(0, 10);
  const { data: stale } = await admin
    .from("market_prices")
    .select("category, metric, valid_from, source")
    .lt("valid_from", cutoff);

  return json({
    ok: true,
    ran_at: today,
    updated,
    skipped,
    stale_count: stale?.length ?? 0,
    stale: (stale ?? []).map((r) => `${r.category}/${r.metric} (depuis ${r.valid_from})`),
    note: "Aucune valeur écrite si source absente ou hors fourchette (jamais d'invention).",
  });
});
