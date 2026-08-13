// Tests de l'agrégation des prix de l'eau par département.
// Exécuter : node --experimental-strip-types --test water_prices.test.ts
import { strict as assert } from "node:assert";
import { test } from "node:test";
import {
  combineWaterPrices,
  deptFromCommune,
  meanByDept,
} from "./water_prices.ts";

test("deptFromCommune : métropole, Corse -> 20, DOM -> 97, invalide -> null", () => {
  assert.equal(deptFromCommune("49007"), "49"); // Angers
  assert.equal(deptFromCommune("75056"), "75");
  assert.equal(deptFromCommune("2A004"), "20"); // Ajaccio (postal 20xxx)
  assert.equal(deptFromCommune("2B033"), "20"); // Bastia
  assert.equal(deptFromCommune("97209"), "97"); // Fort-de-France
  assert.equal(deptFromCommune("98818"), "97"); // Nouméa
  assert.equal(deptFromCommune(null), null);
  assert.equal(deptFromCommune(""), null);
  assert.equal(deptFromCommune("XX123"), null);
});

test("meanByDept : moyenne par département, exige 3 services minimum", () => {
  const rows = [
    { codes_commune: ["49007"], indicateur: 2.0 },
    { codes_commune: ["49100"], indicateur: 2.2 },
    { codes_commune: ["49200"], indicateur: 2.4 },
    { codes_commune: ["75056"], indicateur: 3.0 }, // 1 seul service -> exclu
  ];
  const m = meanByDept(rows);
  assert.ok(Math.abs(m["49"] - 2.2) < 1e-9);
  assert.equal(m["75"], undefined);
});

test("meanByDept : ignore valeurs absentes ou hors fourchette", () => {
  const rows = [
    { codes_commune: ["49007"], indicateur: 2.0 },
    { codes_commune: ["49100"], indicateur: 2.0 },
    { codes_commune: ["49200"], indicateur: 2.0 },
    { codes_commune: ["49300"], indicateur: 45 },   // aberrant -> ignoré
    { codes_commune: ["49400"], indicateur: null },  // absent -> ignoré
    { codes_commune: null, indicateur: 2.0 },        // sans commune -> ignoré
  ];
  const m = meanByDept(rows);
  assert.ok(Math.abs(m["49"] - 2.0) < 1e-9);
});

test("combineWaterPrices : total eau+assainissement, exige les DEUX composantes", () => {
  const total = combineWaterPrices(
    { "49": 2.1, "75": 2.5, "13": 2.0 },
    { "49": 2.3, "75": 2.2 }, // pas d'assainissement pour 13 -> exclu
  );
  assert.equal(total["49"], 4.4);
  assert.equal(total["75"], 4.7);
  assert.equal(total["13"], undefined);
});

test("combineWaterPrices : total hors fourchette -> exclu", () => {
  const total = combineWaterPrices({ "01": 7.9 }, { "01": 7.9 }); // 15,8 €/m³ improbable
  assert.equal(total["01"], undefined);
});
