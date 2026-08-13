// Tests de la lecture/validation des sources de prix.
// Exécuter : node --experimental-strip-types --test price_sources.test.ts
import { strict as assert } from "node:assert";
import { test } from "node:test";
import { parseSourceValue, isPlausible, validatedValue } from "./price_sources.ts";

test("parseSourceValue : nombre, chaîne (FR/US), objet {value}", () => {
  assert.equal(parseSourceValue(21.46), 21.46);
  assert.equal(parseSourceValue("21,46"), 21.46);
  assert.equal(parseSourceValue("21.46"), 21.46);
  assert.equal(parseSourceValue({ value: 44.4 }), 44.4);
  assert.equal(parseSourceValue({ value: "17,00" }), 17);
});

test("parseSourceValue : entrées non exploitables -> null (jamais 0)", () => {
  assert.equal(parseSourceValue(null), null);
  assert.equal(parseSourceValue("abc"), null);
  assert.equal(parseSourceValue({}), null);
  assert.equal(parseSourceValue(undefined), null);
});

test("isPlausible : bornes incluses", () => {
  const r = { min: 5, max: 60 };
  assert.equal(isPlausible(5, r), true);
  assert.equal(isPlausible(60, r), true);
  assert.equal(isPlausible(4.99, r), false);
  assert.equal(isPlausible(60.01, r), false);
  assert.equal(isPlausible(null, r), false);
});

test("validatedValue : source valide dans les bornes -> valeur", () => {
  assert.equal(validatedValue({ value: 21.46 }, { min: 5, max: 60 }), 21.46);
  assert.equal(validatedValue("44,40", { min: 15, max: 80 }), 44.4);
});

test("validatedValue : hors bornes ou absente -> null (rien écrit)", () => {
  assert.equal(validatedValue({ value: 999 }, { min: 5, max: 60 }), null);
  assert.equal(validatedValue(null, { min: 5, max: 60 }), null);
  assert.equal(validatedValue("N/A", { min: 5, max: 60 }), null);
});
