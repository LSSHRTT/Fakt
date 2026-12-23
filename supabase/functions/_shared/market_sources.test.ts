import { test } from "node:test";
import assert from "node:assert/strict";
import { departmentOf, pickAverage } from "./market_sources.ts";

const row = (region_code: string, avg_value: unknown, source: string) => ({ region_code, avg_value, source });

test("la source d'une moyenne se lit en clair", () => {
  const label = (source: string, region = "FR") => pickAverage([row(region, 10, source)], region)?.source;
  assert.equal(label("prix moyen 2025 ≈ 751 €/an (Assurland, fourchette haute), réindexé sur l'IPC INSEE 12.1.4.1 (série 011817872) jusqu'à 2026-11 (×1.095) (auto, 2026-12-21)"),
    "Moyenne en France : Assurland 2025, actualisée avec l’indice INSEE");
  assert.equal(label("prix moyen MRH 2025 ≈ 204 €/an, réindexé sur l'IPC INSEE 12.1.3.0 Assurance liée aux logements"),
    "Moyenne en France : Meilleurtaux, LesFurets et LegAssur 2025, actualisée avec l’indice INSEE");
  assert.equal(label("cotisation moyenne complémentaire santé 2025 ≈ 50 €/mois (DREES), réindexé sur l'IPC INSEE 12.1.2.0"),
    "Moyenne en France : DREES 2025, actualisée avec l’indice INSEE");
  assert.equal(label("Panorabanques — étude tarifs bancaires 2026 (99 banques) : frais moyens 191,90 €/an (+1,5 %)"),
    "Moyenne en France : Panorabanques 2026");
  assert.equal(label("SISPEA/OFB — prix moyen au 01/01/2024 : 4,69 €TTC/m³, rapport juin 2025"), "Moyenne en France : SISPEA 2024");
  assert.equal(label("SISPEA (OFB), fichiers « Détail tarifaire » 2025 : D102.0 + D204.0", "49"), "Moyenne de ton département : SISPEA 2025");
});

test("une source inconnue garde son nom, une source vide n'invente rien", () => {
  assert.equal(pickAverage([row("FR", 10, "Observatoire Dupont (2027), 200 foyers")], "FR")?.source, "Moyenne en France : Observatoire Dupont 2027");
  assert.equal(pickAverage([row("FR", 10, "")], "FR")?.source, "Moyenne en France");
  assert.equal(pickAverage([{ region_code: "FR", avg_value: 10, source: null }], "FR")?.source, "Moyenne en France");
});

test("département d'abord, France sinon, jamais une valeur illisible", () => {
  const rows = [row("49", 4.94, "SISPEA 2025"), row("FR", 4.69, "SISPEA 2024")];
  assert.equal(pickAverage(rows, "49")?.value, 4.94);
  assert.equal(pickAverage(rows, "20")?.value, 4.69);
  assert.equal(pickAverage([row("49", null, "x"), row("FR", "4.69", "SISPEA 2024")], "49")?.value, 4.69);
  for (const bad of [0, -1, null, "abc"]) assert.equal(pickAverage([row("FR", bad, "SISPEA")], "FR"), null);
  assert.equal(pickAverage([], "FR"), null);
});

test("département : l'adresse de la facture passe avant celle du profil", () => {
  assert.equal(departmentOf("49 000", "75011"), "49");
  assert.equal(departmentOf(null, "75011"), "75");
  assert.equal(departmentOf("F-13001", null), "13");
  for (const unreadable of ["", "490", "ANGERS", 49000, undefined]) assert.equal(departmentOf(unreadable, null), "FR");
});
