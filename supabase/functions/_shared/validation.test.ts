// Tests de la validation métier de l'extraction.
// Exécuter : node --experimental-strip-types --test validation.test.ts
import { strict as assert } from "node:assert";
import { test } from "node:test";
import { businessValidate, type BillForValidation } from "./validation.ts";

function bill(overrides: Partial<BillForValidation["billing"]>, conf = { overall: 0.9, total_amount: 0.9 }): BillForValidation {
  return { billing: { ...overrides }, confidence: conf };
}

test("facture correcte -> extracted, sans note", () => {
  const r = businessValidate(bill({ total_amount_incl_tax: 100, total_amount_excl_tax: 80, vat_amount: 20 }));
  assert.equal(r.status, "extracted");
  assert.deepEqual(r.notes, []);
});

test("TVA incohérente -> note vat_mismatch (mais reste extracted si confiance OK)", () => {
  const r = businessValidate(bill({ total_amount_incl_tax: 100, total_amount_excl_tax: 80, vat_amount: 5 }));
  assert.ok(r.notes.includes("vat_mismatch"));
  assert.equal(r.status, "extracted");
});

test("période incohérente -> note bad_period + champs neutralisés", () => {
  const b = bill({ total_amount_incl_tax: 50, period_start: "2026-03-01", period_end: "2026-01-01" });
  const r = businessValidate(b);
  assert.ok(r.notes.includes("bad_period"));
  assert.equal(b.billing.period_start, null);
  assert.equal(b.billing.period_end, null);
});

test("montant aberrant -> needs_review", () => {
  const r = businessValidate(bill({ total_amount_incl_tax: 999_999 }));
  assert.ok(r.notes.includes("amount_outlier"));
  assert.equal(r.status, "needs_review");
});

test("montant <= 0 -> aberrant", () => {
  const r = businessValidate(bill({ total_amount_incl_tax: 0 }));
  assert.ok(r.notes.includes("amount_outlier"));
});

test("faible confiance sur le montant -> needs_review", () => {
  const r = businessValidate(bill({ total_amount_incl_tax: 100 }, { overall: 0.9, total_amount: 0.4 }));
  assert.equal(r.status, "needs_review");
});

test("faible confiance globale -> needs_review", () => {
  const r = businessValidate(bill({ total_amount_incl_tax: 100 }, { overall: 0.3, total_amount: 0.9 }));
  assert.equal(r.status, "needs_review");
});
