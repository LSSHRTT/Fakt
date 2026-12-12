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
// SOURCES ÉNERGIE : fichiers Open Data officiels de la CRE, utilisés par défaut
// (CRE_GAS_URL / CRE_ELEC_URL). Un secret permet de les remplacer si la CRE
// déplace un fichier :
//   GAS_PRICE_SOURCE_URL   -> URL du XLSX CRE (OPEN_DATA_GRDF.xlsx)
//   ELEC_PRICE_SOURCE_URL  -> URL du CSV CRE (Option_Base.csv, TRVE résidentiel)
//   REFRESH_CRON_SECRET    -> si défini, en-tête `x-cron-secret` requis.
//
// TÉLÉCOM & ASSURANCES : valeur de référence sourcée (ARCEP…) réindexée chaque
// mois sur l'IPC officiel de l'INSEE (API BDM, gratuite, sans clé) — voir
// _shared/ipc_index.ts. Une URL configurée ci-dessous a la priorité ; elle
// renvoie un nombre ou { "value": n } (€/mois TTC).
//   MOBILE_PRICE_SOURCE_URL, INTERNET_PRICE_SOURCE_URL,
//   ASSURANCE_AUTO_PRICE_SOURCE_URL, ASSURANCE_HAB_PRICE_SOURCE_URL,
//   ASSURANCE_SANTE_PRICE_SOURCE_URL
//
// EAU : plus ici. L'API Hub'Eau a fermé le 10 sept. 2026 ; les prix par
// département viennent des fichiers SISPEA via .github/workflows/water-prices.yml.
// ============================================================================
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import * as XLSX from "https://esm.sh/xlsx@0.18.5";
import { validatedValue, type Range } from "../_shared/price_sources.ts";
import { bdmUrl, indexedSource, indexedValue, IPC_ANCHORS, parseBdmSdmx, type Series } from "../_shared/ipc_index.ts";

const RANGES: Record<string, { min: number; max: number }> = {
  electricite: { min: 0.10, max: 0.40 }, // €/kWh TTC
  gaz: { min: 0.05, max: 0.30 },
};
const STALE_DAYS = 180;

/// Catégories à métrique mensuelle (télécom, assurances) : auto-rafraîchies
/// depuis une source OFFICIELLE configurée (secret = URL renvoyant un nombre ou
/// { "value": n }). Sans secret -> non touché (aucune invention). Les bornes
/// sont des garde-fous de plausibilité (€/mois TTC), pas des valeurs.
const MONTHLY_SOURCES: Array<{ category: string; env: string; range: Range }> = [
  { category: "telecom_mobile", env: "MOBILE_PRICE_SOURCE_URL", range: { min: 5, max: 60 } },
  { category: "telecom_internet", env: "INTERNET_PRICE_SOURCE_URL", range: { min: 15, max: 80 } },
  { category: "assurance_auto", env: "ASSURANCE_AUTO_PRICE_SOURCE_URL", range: { min: 20, max: 150 } },
  { category: "assurance_habitation", env: "ASSURANCE_HAB_PRICE_SOURCE_URL", range: { min: 5, max: 60 } },
  { category: "assurance_sante", env: "ASSURANCE_SANTE_PRICE_SOURCE_URL", range: { min: 10, max: 200 } },
];

/// Récupère et valide une valeur mensuelle depuis une URL source (JSON ou
/// nombre brut). Renvoie null (fail-safe) si pas d'URL, réseau KO, ou hors bornes.
/// Séries IPC de l'INSEE (une requête pour toutes les ancres). null si KO.
async function fetchIpcSeries(): Promise<Record<string, Series> | null> {
  try {
    const res = await fetch(bdmUrl(), { headers: { accept: "application/xml" } });
    if (!res.ok) return null;
    return parseBdmSdmx(await res.text());
  } catch {
    return null;
  }
}

async function fetchMonthly(url: string | undefined, range: Range): Promise<number | null> {
  if (!url) return null;
  try {
    const res = await fetch(url);
    if (!res.ok) return null;
    const text = await res.text();
    let raw: unknown = text;
    try { raw = JSON.parse(text); } catch { /* nombre/chaîne brute */ }
    return validatedValue(raw, range);
  } catch {
    return null;
  }
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status, headers: { "content-type": "application/json" },
  });
}

/// Gaz : parse le XLSX Open Data CRE. Feuille "Historique PRVG moyen",
/// colonne C = "Prix repère moyen TTC (€/MWh)". Dernière valeur ÷ 1000 -> €/kWh.
// Fichiers Open Data officiels de la CRE (pages « Construction du Prix Repère de
// vente de gaz » et « Historique des TRVE résidentiels » sur cre.fr/documents/open-data).
const CRE_OPEN_DATA = "https://www.cre.fr/fileadmin/Documents/Open_data/Marches_de_detail";
const CRE_GAS_URL = `${CRE_OPEN_DATA}/OPEN_DATA_GRDF.xlsx`;
const CRE_ELEC_URL = `${CRE_OPEN_DATA}/Option_Base.csv`;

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
      // seulement les lignes datées (colonne A) : la dernière ligne de la feuille est une évolution en %
      const dated = r?.[0] instanceof Date || Number(r?.[0]) > 40000;
      if (dated && Number.isFinite(ttc) && ttc > 0) lastTtc = ttc;
    }
    return lastTtc != null ? Number((lastTtc / 1000).toFixed(5)) : null;
  } catch {
    return null;
  }
}

/// Élec : parse le CSV Open Data CRE (Option_Base.csv). Colonnes
/// DATE_DEBUT;DATE_FIN;P_SOUSCRITE;PART_FIXE_HT;PART_FIXE_TTC;PART_VARIABLE_HT;PART_VARIABLE_TTC
/// On prend la ligne EN VIGUEUR (DATE_FIN vide) pour la puissance de référence
/// 6 kVA -> PART_VARIABLE_TTC (€/kWh TTC, décimale française « , »).
async function fetchElecFromCre(url: string | undefined): Promise<number | null> {
  if (!url) return null;
  try {
    const res = await fetch(url);
    if (!res.ok) return null;
    const text = await res.text();
    const lines = text.split(/\r?\n/).filter((l) => l.trim());
    let val: number | null = null;
    for (const line of lines.slice(1)) {
      const c = line.split(";");
      if (c.length < 7) continue;
      const dateFin = c[1].trim();
      const puissance = c[2].trim();
      if (dateFin === "" && puissance === "6") {
        const n = Number(c[6].replace(",", "."));
        if (Number.isFinite(n)) val = n;
      }
    }
    return val;
  } catch {
    return null;
  }
}

/// Élec : TRVE en vigueur pour CHAQUE puissance (3, 6, 9, 12, 15 kVA) :
/// abonnement annuel TTC (PART_FIXE_TTC) et prix du kWh TTC (PART_VARIABLE_TTC).
async function fetchElecGrid(url: string): Promise<Array<{ kva: number; fixed: number; variable: number }>> {
  try {
    const res = await fetch(url);
    if (!res.ok) return [];
    const out: Array<{ kva: number; fixed: number; variable: number }> = [];
    for (const line of (await res.text()).split(/\r?\n/).slice(1)) {
      const c = line.split(";");
      if (c.length < 7 || c[1].trim() !== "") continue;
      const kva = Number(c[2]);
      const fixed = Number(c[4].replace(",", "."));
      const variable = Number(c[6].replace(",", "."));
      if ([3, 6, 9, 12, 15].includes(kva) && fixed > 50 && fixed < 800 && variable > 0.08 && variable < 0.6) {
        out.push({ kva, fixed, variable });
      }
    }
    return out;
  } catch {
    return [];
  }
}

/// Gaz : prix repère CRE par profil (feuille « Grilles CP » : colonnes TTC
/// cuisson/eau chaude et chauffage) : abonnement €/an et part variable moyenne €/kWh.
async function fetchGasGrid(url: string): Promise<Array<{ profile: string; fixed: number; variable: number }>> {
  try {
    const res = await fetch(url);
    if (!res.ok) return [];
    const wb = XLSX.read(new Uint8Array(await res.arrayBuffer()), { type: "array" });
    const sheet = wb.Sheets["Grilles CP"];
    if (!sheet) return [];
    const rows = XLSX.utils.sheet_to_json(sheet, { header: 1 }) as unknown[][];
    // Ligne dont une cellule texte commence par le libellé ; ses nombres, dans l'ordre :
    // HT cuisson, TTC cuisson, HT chauffage, TTC chauffage.
    const numbers = (re: RegExp) => {
      const row = rows.find((r) => (r ?? []).some((c) => typeof c === "string" && re.test(c.trim())));
      return (row ?? []).filter((c): c is number => typeof c === "number");
    };
    const abo = numbers(/^Abonnement/i), pv = numbers(/^Part variable moyenne/i);
    if (abo.length < 4 || pv.length < 4) return [];
    const out = [
      { profile: "cuisson", fixed: abo[1], variable: pv[1] },
      { profile: "chauffage", fixed: abo[3], variable: pv[3] },
    ];
    return out.every((g) => g.fixed > 30 && g.fixed < 1000 && g.variable > 0.03 && g.variable < 0.6) ? out : [];
  } catch {
    return [];
  }
}

/// Écrit (ou crée) une référence FR pour une métrique donnée.
// deno-lint-ignore no-explicit-any
async function upsertRef(admin: any, category: string, metric: string, value: number, source: string, today: string) {
  const { data } = await admin.from("market_prices")
    .update({ avg_value: value, valid_from: today, source })
    .eq("category", category).eq("region_code", "FR").eq("metric", metric).select("id");
  if (data?.length) return null;
  const { error } = await admin.from("market_prices")
    .insert({ category, region_code: "FR", metric, avg_value: value, valid_from: today, source });
  return error?.message ?? null;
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
      value: await fetchGasFromCre(Deno.env.get("GAS_PRICE_SOURCE_URL") || CRE_GAS_URL),
      source: `Prix repère gaz moyen TTC — Open Data CRE (auto, ${today})`,
    },
    {
      category: "electricite",
      value: await fetchElecFromCre(Deno.env.get("ELEC_PRICE_SOURCE_URL") || CRE_ELEC_URL),
      source: `TRVE option Base 6 kVA (part variable TTC) — Open Data CRE (auto, ${today})`,
    },
  ];

  for (const t of tasks) {
    const range = RANGES[t.category];
    if (t.value == null) { skipped.push(`${t.category}: pas de source/valeur`); continue; }
    if (t.value < range.min || t.value > range.max) {
      skipped.push(`${t.category}: ${t.value} hors fourchette [${range.min},${range.max}] -> ignoré`);
      continue;
    }
    // La migration 0024 historise automatiquement l'ancienne et la nouvelle
    // version via trigger ; market_prices reste la table courante compatible.
    const { error } = await admin
      .from("market_prices")
      .update({ avg_value: t.value, valid_from: today, source: t.source })
      .eq("category", t.category).eq("region_code", "FR").eq("metric", "unit_price_kwh");
    if (error) { skipped.push(`${t.category}: écriture échouée (${error.message})`); continue; }
    updated.push(`${t.category} -> ${t.value} €/kWh`);
  }

  // --- Énergie tout compris : abonnement + kWh par puissance (élec) / profil (gaz) ---
  for (const g of await fetchElecGrid(Deno.env.get("ELEC_PRICE_SOURCE_URL") || CRE_ELEC_URL)) {
    const src = `TRVE option Base ${g.kva} kVA TTC — Open Data CRE (auto, ${today})`;
    const e1 = await upsertRef(admin, "electricite", `trve_fixe_${g.kva}`, g.fixed, src, today);
    const e2 = await upsertRef(admin, "electricite", `trve_var_${g.kva}`, g.variable, src, today);
    if (e1 || e2) skipped.push(`electricite ${g.kva} kVA: ${e1 ?? e2}`);
    else updated.push(`electricite ${g.kva} kVA -> ${g.fixed} €/an + ${g.variable} €/kWh`);
  }
  for (const g of await fetchGasGrid(Deno.env.get("GAS_PRICE_SOURCE_URL") || CRE_GAS_URL)) {
    const src = `Prix repère gaz ${g.profile} TTC — Open Data CRE (auto, ${today})`;
    const e1 = await upsertRef(admin, "gaz", `prvg_fixe_${g.profile}`, g.fixed, src, today);
    const e2 = await upsertRef(admin, "gaz", `prvg_var_${g.profile}`, g.variable, src, today);
    if (e1 || e2) skipped.push(`gaz ${g.profile}: ${e1 ?? e2}`);
    else updated.push(`gaz ${g.profile} -> ${g.fixed.toFixed(2)} €/an + ${g.variable.toFixed(4)} €/kWh`);
  }

  // --- Télécom & assurances : métrique mensuelle depuis sources configurées ---
  // Fail-safe : sans secret d'URL, la catégorie n'est pas touchée (aucune
  // invention). La valeur doit passer la fourchette de plausibilité.
  const ipc = await fetchIpcSeries();
  for (const m of MONTHLY_SOURCES) {
    let value = await fetchMonthly(Deno.env.get(m.env), m.range);
    let source = `Source officielle configurée (auto, ${today})`;
    if (value == null) {
      // Pas d'URL configurée : réindexation sur l'IPC INSEE.
      const anchor = IPC_ANCHORS.find((a) => a.category === m.category);
      const r = anchor ? indexedValue(anchor, ipc?.[anchor.idbank]) : null;
      if (anchor && r) {
        value = r.value;
        source = `${indexedSource(anchor, r)} (auto, ${today})`;
      }
    }
    if (value == null) {
      skipped.push(`${m.category}: pas de source/valeur exploitable -> inchangé`);
      continue;
    }
    const { error } = await admin
      .from("market_prices")
      .update({ avg_value: value, valid_from: today, source })
      .eq("category", m.category).eq("region_code", "FR").eq("metric", "monthly_avg");
    if (error) { skipped.push(`${m.category}: écriture échouée (${error.message})`); continue; }
    updated.push(`${m.category} -> ${value} €/mois`);
  }

  // --- Eau : prix €/m³ par département ---
  // L'API Hub'Eau a fermé le 10 sept. 2026. Les prix de l'eau sont désormais
  // calculés depuis les fichiers SISPEA par .github/workflows/water-prices.yml
  // (supabase/scripts/refresh_water_prices.py), trop lourds pour cette fonction.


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
