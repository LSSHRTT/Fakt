// ============================================================================
// refresh-market-prices — rafraîchit les prix de référence réglementés depuis
// les sources OFFICIELLES, et signale les références périmées. Appelé par un
// cron mensuel (voir supabase/cron_setup.sql).
//
// RÈGLE D'OR (docs/04 §4) : NE JAMAIS inventer une valeur.
//   • La fonction ne fabrique rien : elle FETCH une source publique officielle.
//   • Gaz : fichier Open Data CRE (XLSX), feuille "Historique PRVG moyen",
//     colonne "Prix repère moyen TTC (€/MWh)" -> dernière valeur ÷ 1000 (€/kWh).
//   • Élec : source €/kWh TTC configurable (JSON { "value": ... }).
//   • Chaque valeur est VALIDÉE (fourchette plausible) avant écriture.
//   • Fail-safe : source absente/illisible/aberrante -> on N'ÉCRIT RIEN
//     (l'ancienne valeur, sourcée, reste en place).
//
// SECRETS (optionnels) :
//   GAS_PRICE_SOURCE_URL   -> URL du XLSX CRE (OPEN_DATA_GRDF.xlsx)
//   ELEC_PRICE_SOURCE_URL  -> URL JSON { "value": <€/kWh TTC> }
//   REFRESH_CRON_SECRET    -> si défini, en-tête `x-cron-secret` requis.
// ============================================================================
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import * as XLSX from "https://esm.sh/xlsx@0.18.5";

const RANGES: Record<string, { min: number; max: number }> = {
  electricite: { min: 0.10, max: 0.40 }, // €/kWh TTC
  gaz: { min: 0.05, max: 0.30 },
};
const STALE_DAYS = 180;

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { "content-type": "application/json" },
  });
}

/// Gaz : parse le XLSX Open Data CRE. Feuille "Historique PRVG moyen",
/// colonne C = "Prix repère moyen TTC (€/MWh)". Dernière valeur ÷ 1000 -> €/kWh.
async function fetchGasFromCre(url: string | undefined): Promise<number | null> {
  if (!url) return null;
  try {
    const res = await fetch(url);
    if (!res.ok) return null;
    const buf = new Uint8Array(await res.arrayBuffer());
    const wb = XLSX.read(buf, { type: "array" });
    const sheet = wb.Sheets["Historique PRVG moyen"];
    if (!sheet) return null;
    const rows = XLSX.utils.sheet_to_json(sheet, { header: 1 }) as unknown[][];
    let lastTtc: number | null = null;
    for (const r of rows) {
      const ttc = Number(r?.[2]); // colonne C : TTC €/MWh
      if (Number.isFinite(ttc) && ttc > 0) lastTtc = ttc;
    }
    return lastTtc != null ? Number((lastTtc / 1000).toFixed(5)) : null;
  } catch {
    return null;
  }
}

/// Élec (ou autre) : URL renvoyant { value: number } ou un nombre brut.
async function fetchJsonValue(url: string | undefined): Promise<number | null> {
  if (!url) return null;
  try {
    const res = await fetch(url, { headers: { accept: "application/json" } });
    if (!res.ok) return null;
    const text = (await res.text()).trim();
    const parsed = text.startsWith("{") ? JSON.parse(text).value : Number(text);
    const n = Number(parsed);
    return Number.isFinite(n) ? n : null;
  } catch {
    return null;
  }
}

Deno.serve(async (req) => {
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

  const tasks: Array<{ category: string; value: number | null; source: string }> = [
    {
      category: "gaz",
      value: await fetchGasFromCre(Deno.env.get("GAS_PRICE_SOURCE_URL")),
      source: `Prix repère gaz moyen TTC — Open Data CRE (auto, ${today})`,
    },
    {
      category: "electricite",
      value: await fetchJsonValue(Deno.env.get("ELEC_PRICE_SOURCE_URL")),
      source: `TRVE EDF option Base (auto, ${today})`,
    },
  ];

  for (const t of tasks) {
    const range = RANGES[t.category];
    if (t.value == null) { skipped.push(`${t.category}: pas de source/valeur`); continue; }
    if (t.value < range.min || t.value > range.max) {
      skipped.push(`${t.category}: ${t.value} hors fourchette [${range.min},${range.max}] -> ignoré`);
      continue;
    }
    const { error } = await admin
      .from("market_prices")
      .update({ avg_value: t.value, valid_from: today, source: t.source })
      .eq("category", t.category).eq("region_code", "FR").eq("metric", "unit_price_kwh");
    if (error) { skipped.push(`${t.category}: écriture échouée (${error.message})`); continue; }
    updated.push(`${t.category} -> ${t.value} €/kWh`);
  }

  // Signaler les références périmées (toujours, sans risque).
  const cutoff = new Date(Date.now() - STALE_DAYS * 86400_000).toISOString().slice(0, 10);
  const { data: stale } = await admin
    .from("market_prices").select("category, metric, valid_from").lt("valid_from", cutoff);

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
