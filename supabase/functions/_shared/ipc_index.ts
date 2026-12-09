// Logique PURE (aucune I/O) : réindexation des prix de référence mensuels
// (télécom, assurances) sur l'Indice des prix à la consommation de l'INSEE.
//
// Pourquoi : il n'existe pas de source officielle gratuite donnant chaque mois
// « le prix moyen d'un forfait mobile » ou « d'une assurance auto ». En
// revanche, l'INSEE publie chaque mois l'évolution OFFICIELLE de ces prix
// (IPC base 2025, France entière, API BDM gratuite et sans clé). On part donc
// d'une valeur sourcée à une date connue (ancre : ARCEP, études de marché…)
// et on la fait évoluer comme l'indice :
//     valeur = valeur_ancre × IPC(dernier mois) / IPC(moyenne des mois de l'ancre)
// Toujours depuis l'ancre (jamais depuis la valeur précédente) : pas de dérive.
// Rien n'est inventé : si l'indice manque ou si le résultat sort de la
// fourchette de plausibilité, on n'écrit rien.
// Exécuter : node --experimental-strip-types --test ipc_index.test.ts

import { isPlausible, type Range } from "./price_sources.ts";

export interface IpcAnchor {
  category: string;
  /** Série BDM INSEE (IPC base 2025, ensemble des ménages, France). */
  idbank: string;
  coicop: string;
  /** Valeur de référence sourcée, en €/mois TTC. */
  value: number;
  /** Mois couverts par la valeur de référence (AAAA-MM). */
  months: string[];
  source: string;
  range: Range;
}

const year2025 = Array.from({ length: 12 }, (_, i) => `2025-${String(i + 1).padStart(2, "0")}`);

/// Ancres = valeurs déjà en base (migrations 0006, 0007, 0009), avec leur période.
export const IPC_ANCHORS: IpcAnchor[] = [
  {
    category: "telecom_mobile",
    idbank: "011817024",
    coicop: "08.3.2 Services de communication mobile",
    value: 21.46,
    months: ["2025-10", "2025-11", "2025-12"],
    source: "ARCEP T4 2025 (17,88 € HT → 21,46 € TTC)",
    range: { min: 5, max: 60 },
  },
  {
    category: "telecom_internet",
    idbank: "011817052",
    coicop: "08.3.4 Services de télécommunications groupés (box)",
    value: 44.40,
    months: year2025,
    source: "ARCEP 2025 (37 € HT → 44,40 € TTC)",
    range: { min: 15, max: 80 },
  },
  {
    category: "assurance_auto",
    idbank: "011817872",
    coicop: "12.1.4.1 Assurance liée au transport personnel",
    value: 62.50,
    months: year2025,
    source: "prix moyen 2025 ≈ 751 €/an (Assurland, fourchette haute)",
    range: { min: 20, max: 150 },
  },
  {
    category: "assurance_habitation",
    idbank: "011817857",
    coicop: "12.1.3.0 Assurance liée aux logements",
    value: 17.00,
    months: year2025,
    source: "prix moyen MRH 2025 ≈ 204 €/an",
    range: { min: 5, max: 60 },
  },
  {
    category: "assurance_sante",
    idbank: "011817843",
    coicop: "12.1.2.0 Assurance liée à la santé",
    value: 50.00,
    months: year2025,
    source: "cotisation moyenne complémentaire santé 2025 ≈ 50 €/mois (DREES)",
    range: { min: 10, max: 200 },
  },
];

/** Observations d'une série : mois (AAAA-MM) -> valeur d'indice. */
export type Series = Record<string, number>;

/**
 * Lit la réponse SDMX (XML « StructureSpecificData ») de la BDM INSEE.
 * Renvoie idbank -> série. Robuste à l'ordre des attributs.
 */
export function parseBdmSdmx(xml: string): Record<string, Series> {
  const out: Record<string, Series> = {};
  const seriesRe = /<Series\b([^>]*)>([\s\S]*?)<\/Series>/g;
  for (const m of xml.matchAll(seriesRe)) {
    const idbank = /\bIDBANK="(\d+)"/.exec(m[1])?.[1];
    if (!idbank) continue;
    const series: Series = {};
    for (const o of m[2].matchAll(/<Obs\b([^>]*)\/?>/g)) {
      const period = /\bTIME_PERIOD="([^"]+)"/.exec(o[1])?.[1];
      const value = Number(/\bOBS_VALUE="([^"]+)"/.exec(o[1])?.[1]);
      if (period && /^\d{4}-\d{2}$/.test(period) && Number.isFinite(value) && value > 0) {
        series[period] = value;
      }
    }
    out[idbank] = series;
  }
  return out;
}

export interface IndexedValue {
  value: number;
  /** Dernier mois d'indice utilisé (AAAA-MM). */
  month: string;
  ratio: number;
}

/**
 * Valeur réindexée, ou null si l'indice ne couvre pas tous les mois de
 * l'ancre, ou si le résultat sort de la fourchette de plausibilité.
 */
export function indexedValue(anchor: IpcAnchor, series: Series | undefined): IndexedValue | null {
  if (!series) return null;
  const base = anchor.months.map((m) => series[m]);
  if (base.some((v) => v == null)) return null;
  const baseIndex = base.reduce((a, b) => a + b, 0) / base.length;
  const months = Object.keys(series).sort();
  const month = months[months.length - 1];
  if (!month || month < anchor.months[anchor.months.length - 1]) return null;
  const ratio = series[month] / baseIndex;
  const value = Math.round(anchor.value * ratio * 100) / 100;
  return isPlausible(value, anchor.range) ? { value, month, ratio } : null;
}

/** Libellé de source enregistré dans market_prices. */
export function indexedSource(anchor: IpcAnchor, r: IndexedValue): string {
  return `${anchor.source}, réindexé sur l'IPC INSEE ${anchor.coicop} (série ${anchor.idbank}) jusqu'à ${r.month} (×${r.ratio.toFixed(3)})`;
}

/** URL de l'API BDM INSEE (SDMX, gratuite, sans clé) pour toutes les ancres. */
export function bdmUrl(anchors: IpcAnchor[] = IPC_ANCHORS): string {
  return `https://bdm.insee.fr/series/sdmx/data/SERIES_BDM/${anchors.map((a) => a.idbank).join("+")}?startPeriod=2025-01`;
}
