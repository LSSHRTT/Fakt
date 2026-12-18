import { test } from "node:test";
import assert from "node:assert/strict";
import { mergeReadings, type Reading } from "./bill_merge.ts";
import { type Batch, reconcileEnergy } from "./bill_pages.ts";

function fragment(first: number, amount: number | null = null): Batch<Reading> {
  const bill: Reading["bill"] = {
    schema_version: "1.0", document_type: "facture", category: "electricite",
    provider: { name: null, raw_name: null },
    customer: { name: null, postal_code: null, contract_number: null },
    billing: { currency: "EUR", total_amount_incl_tax: amount, total_amount_excl_tax: null, vat_amount: null,
      issue_date: null, due_date: null, period_start: null, period_end: null },
    contract: { subscription_monthly: null, power_kva: null, plan_name: null, option_type: null,
      insured_persons: null, engagement_end_date: null },
    amounts: { credit_due: null }, extraction_notes: null,
    consumption: { energy_hp_kwh: null, energy_hc_kwh: null, energy_kwh: null, data_go: null,
      data_unlimited: false, data_used_go: null, unit_price_kwh: null, water_m3: null },
    line_items: [], confidence: { overall: amount == null ? 0 : .95, total_amount: amount == null ? 0 : .96, provider: .8, period: .9 },
  };
  return { numbers: [first, first + 1], value: { bill, invoiceNumber: null } };
}

test("un montant sur le dernier lot complète le contrat et les kWh des autres pages", () => {
  const parts = [1, 3, 5, 7, 9, 11].map(n => fragment(n, n === 11 ? 920 : null));
  parts[0].value.bill.provider.name = "Exemple";
  parts[0].value.bill.contract.power_kva = 6;
  parts[2].value.bill.consumption.energy_kwh = 4200;
  parts[3].value.bill.amounts.credit_due = 70;
  const b = mergeReadings(parts, 12, true);
  assert.equal(b.billing.total_amount_incl_tax, 920);
  assert.equal(b.amounts.credit_due, 70);
  assert.equal(b.provider.name, "Exemple");
  assert.equal(b.confidence.total_amount, .96);
  assert.equal(b.consumption.energy_kwh, 4200);
  assert.deepEqual(b.scan?.sources.amount_ttc, [11, 12]);
  assert.deepEqual(b.scan?.sources.energy_kwh, [5, 6]);
  assert.deepEqual(b.scan?.sources.power_kva, [1, 2]);
  assert.equal(b.scan?.batch_count, 6);
  assert.deepEqual(b.scan?.conflicts, []);
});

test("une facture répétée garde un seul total, une seule remise et aucun numéro de facture brut", () => {
  const a = fragment(1, 100), b = fragment(3, 100);
  a.value.invoiceNumber = "TEST-001";
  b.value.invoiceNumber = "Test 001";
  a.value.bill.line_items = [{ label: "Réduction", amount: -5 }];
  b.value.bill.line_items = [{ label: "REDUCTION", amount: -5 }, { label: "Abonnement", amount: 105 }];
  const result = mergeReadings([a, b], 4, true);
  assert.equal(result.line_items.length, 2);
  assert.equal(result.billing.total_amount_incl_tax, 100);
  assert.equal(JSON.stringify(result).includes("TEST-001"), false);
  assert.deepEqual(result.scan?.conflicts, []);
  b.value.invoiceNumber = "TEST-002";
  assert.throws(() => mergeReadings([a, b], 4, true), { status: 422 });
});

test("deux récapitulatifs indépendants ne sont pas fusionnés", () => {
  const a = fragment(1, 200), b = fragment(3, 200);
  a.value.bill.customer.contract_number = "A123";
  b.value.bill.customer.contract_number = "B456";
  assert.throws(() => mergeReadings([a, b], 4, true), { status: 422 });
  assert.throws(() => mergeReadings([fragment(1), fragment(3)], 4, true), { status: 422 });
});

test("les sous-totaux HP/HC de plusieurs lots ne sont additionnés que si le total concorde", () => {
  const a = fragment(1, 100), b = fragment(3);
  Object.assign(a.value.bill.consumption, { energy_kwh: 300, energy_hp_kwh: 100, energy_hc_kwh: 50 });
  Object.assign(b.value.bill.consumption, { energy_hp_kwh: 90, energy_hc_kwh: 60 });
  const result = mergeReadings([a, b], 4, true);
  assert.equal(reconcileEnergy(result.category, result.consumption, false), false);
  assert.equal(result.consumption.energy_hp_kwh, 190);
  assert.equal(result.consumption.energy_hc_kwh, 110);
  assert.deepEqual(result.scan?.conflicts, []);
  a.value.bill.consumption.energy_kwh = 450;
  const conflict = mergeReadings([a, b], 4, true);
  assert.equal(conflict.consumption.energy_hp_kwh, null);
  assert.deepEqual(conflict.scan?.conflicts, ["energy_kwh"]);
});

test("une contradiction entre deux montants est visible, même quand les dates concordent", () => {
  const result = mergeReadings([fragment(1, 100), fragment(3, 120)], 4, true);
  assert.deepEqual(result.scan?.conflicts, ["amount_ttc"]);
  assert.deepEqual(result.scan?.sources.amount_ttc, [1, 2, 3, 4]);
  assert.equal(mergeReadings([fragment(1, 100)], 2, false).scan, undefined);
});

test("le détail sans TTC d'un autre contrat bloque la comparaison", () => {
  const a = fragment(1, 200), b = fragment(3);
  a.value.bill.customer.contract_number = "A123";
  b.value.bill.customer.contract_number = "B456";
  b.value.bill.consumption.energy_kwh = 1200;
  assert.deepEqual(mergeReadings([a, b], 4, true).scan?.conflicts, ["contract_number"]);
});

test("une consommation peu sûre limite la confiance, une annexe vide est neutre", () => {
  const a = fragment(1, 200), b = fragment(3), appendix = fragment(5);
  b.value.bill.consumption.energy_kwh = 1200;
  b.value.bill.confidence.overall = .1;
  const result = mergeReadings([a, b, appendix], 6, true);
  assert.equal(result.confidence.overall, .1);
  assert.equal(result.confidence.total_amount, .96);
});
