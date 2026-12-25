import { test } from "node:test";
import assert from "node:assert/strict";
import { openDoubts, readFacts } from "./facts.ts";

test("réponses absentes ou abîmées : aucune réponse, jamais d'erreur", () => {
  for (const raw of [undefined, null, "", "texte", 12, [], [{ tv: true }], {}, { confirmed: "tout" }]) {
    assert.deepEqual(readFacts(raw), { confirmed: [] });
  }
});

test("réponses valides conservées telles quelles", () => {
  const facts = {
    box_tech: "fibre", tv: false, box_monthly: 29.99, power_kva: 6, option: "heures_creuses",
    annual_kwh: 4200, span: 12, confirmed: ["amount_ttc"],
  };
  assert.deepEqual(readFacts(facts), facts);
  assert.deepEqual(readFacts({ box_tech: "unknown", power_kva: "unknown", option: "unknown" }),
    { box_tech: "unknown", power_kva: "unknown", option: "unknown", confirmed: [] });
});

test("valeurs hors bornes ou inconnues ignorées, sans perdre les autres", () => {
  const facts = readFacts({
    box_tech: "satellite", tv: "oui", box_monthly: 0.4, power_kva: 37, option: "tempo",
    annual_kwh: 0, span: 13, confirmed: ["amount_ttc", 3, "DROP TABLE", "amount_ttc", "x".repeat(60)], autre: true,
  });
  assert.deepEqual(facts, { confirmed: ["amount_ttc"] });
  assert.equal(readFacts({ box_monthly: 1000.01 }).box_monthly, undefined);
  assert.equal(readFacts({ power_kva: 6.5 }).power_kva, undefined);
  assert.equal(readFacts({ annual_kwh: 200_001 }).annual_kwh, undefined);
  assert.equal(readFacts({ annual_kwh: NaN }).annual_kwh, undefined);
  assert.deepEqual([readFacts({ gas_use: 10_000 }).gas_use, readFacts({ gas_use: 200_001 }).gas_use], [10_000, undefined]);
  assert.equal(readFacts({ box_monthly: 0.5, power_kva: 36, annual_kwh: 200_000 }).box_monthly, 0.5);
  assert.equal(readFacts({ span: 1.5 }).span, undefined);
  assert.equal(readFacts({ span: 2 }).span, 2);
});

test("doutes de lecture : pages contradictoires, consommation et montant peu sûrs", () => {
  const none = readFacts(null);
  assert.deepEqual(openDoubts({}, none), []);
  assert.deepEqual(openDoubts({ confidence_amount: 0.9, confidence_overall: 0.9, extraction_notes: "facture claire" }, none), []);
  assert.deepEqual(openDoubts({ raw_extraction: { scan: { conflicts: ["power_kva", "amount_ttc"] } }, confidence_amount: 0.4 }, none),
    ["power_kva", "amount_ttc"]);
  assert.deepEqual(openDoubts({ extraction_notes: "note libre; energy_mismatch; page_conflict" }, none), ["energy_kwh"]);
  for (const bill of [{ confidence_amount: 0.59 }, { confidence_overall: 0.49 }, { extraction_notes: "amount_outlier" }, { extraction_notes: "vat_mismatch" }]) {
    assert.deepEqual(openDoubts(bill, none), ["amount_ttc"]);
  }
  assert.deepEqual(openDoubts({ raw_extraction: { scan: { conflicts: "amount_ttc" } } }, none), []);
});

test("une confirmation lève ce doute et lui seul", () => {
  const bill = { extraction_notes: "energy_mismatch", confidence_amount: 0.3 };
  assert.deepEqual(openDoubts(bill, readFacts({ confirmed: ["amount_ttc"] })), ["energy_kwh"]);
  // « C'est bon » ne suffit pas pour des kWh que rien ne confirme : il faut les avoir tapés.
  const typed = ["energy_kwh", "energy_hp_kwh", "energy_hc_kwh"];
  assert.deepEqual(openDoubts(bill, readFacts({ confirmed: ["energy_kwh", "amount_ttc"] })), ["energy_kwh"]);
  assert.deepEqual(openDoubts(bill, readFacts({ confirmed: typed })), ["amount_ttc"]);
  assert.deepEqual(openDoubts(bill, readFacts({ confirmed: [...typed, "amount_ttc"] })), []);
});
