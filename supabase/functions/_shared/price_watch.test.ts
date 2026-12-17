// Tests de la logique PURE de surveillance des prix (parité avec la détection
// Flutter). Exécuter : node --experimental-strip-types --test price_watch.test.ts
import { strict as assert } from "node:assert";
import { test } from "node:test";
import {
  detectIncrease,
  detectIncreasesForUser,
  deltaMonthly,
  monthlyEquivalent,
  type BillRow,
} from "./price_watch.ts";

test("monthlyEquivalent : abonnement mensuel prioritaire", () => {
  const m = monthlyEquivalent({ id: "1", category: "telecom_mobile", subscription_monthly: 19.99 });
  assert.equal(m?.basis, "subscription");
  assert.equal(m?.value, 19.99);
});

test("monthlyEquivalent : total normalisé par la période (60j -> /2)", () => {
  const m = monthlyEquivalent({
    id: "1", category: "electricite",
    total_amount_incl_tax: 120,
    period_start: "2026-01-01", period_end: "2026-03-02", // ~60 j
  });
  assert.equal(m?.basis, "period");
  assert.ok(Math.abs((m?.value ?? 0) - 60) < 2); // ~60 €/mois
});

test("monthlyEquivalent : total brut si pas de période", () => {
  const m = monthlyEquivalent({ id: "1", category: "assurance_auto", total_amount_incl_tax: 42 });
  assert.equal(m?.basis, "raw");
  assert.equal(m?.value, 42);
});

test("monthlyEquivalent : null si non normalisable", () => {
  assert.equal(monthlyEquivalent({ id: "1", category: "eau" }), null);
});

test("detectIncrease : hausse notable détectée (abonnement +20 %)", () => {
  const current: BillRow = { id: "b2", category: "telecom_mobile", subscription_monthly: 24, created_at: "2026-06-01" };
  const history: BillRow[] = [
    { id: "b1", category: "telecom_mobile", subscription_monthly: 20, created_at: "2026-01-01" },
    current,
  ];
  const inc = detectIncrease(current, history);
  assert.ok(inc);
  assert.equal(inc?.previousBillId, "b1");
  assert.equal(inc?.previousMonthly, 20);
  assert.equal(inc?.currentMonthly, 24);
  assert.equal(deltaMonthly(inc!), 4);
});

test("detectIncrease : pas d'alerte sous le seuil (+2 % < 5 %)", () => {
  const current: BillRow = { id: "b2", category: "telecom_mobile", subscription_monthly: 20.4, created_at: "2026-06-01" };
  const history: BillRow[] = [
    { id: "b1", category: "telecom_mobile", subscription_monthly: 20, created_at: "2026-01-01" },
    current,
  ];
  assert.equal(detectIncrease(current, history), null);
});

test("detectIncrease : bases non comparables -> pas d'alerte", () => {
  // courante = abonnement, précédente = total brut : bases différentes.
  const current: BillRow = { id: "b2", category: "telecom_mobile", subscription_monthly: 30, created_at: "2026-06-01" };
  const history: BillRow[] = [
    { id: "b1", category: "telecom_mobile", total_amount_incl_tax: 20, created_at: "2026-01-01" },
    current,
  ];
  assert.equal(detectIncrease(current, history), null);
});

test("detectIncrease : ignore les factures postérieures à la courante", () => {
  const current: BillRow = { id: "b1", category: "electricite", subscription_monthly: 30, created_at: "2026-01-01" };
  const history: BillRow[] = [
    current,
    { id: "b2", category: "electricite", subscription_monthly: 20, created_at: "2026-06-01" }, // future
  ];
  // La seule "précédente" est postérieure -> aucune comparaison valide.
  assert.equal(detectIncrease(current, history), null);
});

test("detectIncreasesForUser : une alerte par catégorie en hausse", () => {
  const bills: BillRow[] = [
    // mobile en hausse
    { id: "m1", category: "telecom_mobile", subscription_monthly: 15, created_at: "2026-01-01" },
    { id: "m2", category: "telecom_mobile", subscription_monthly: 20, created_at: "2026-06-01" },
    // électricité stable
    { id: "e1", category: "electricite", subscription_monthly: 40, created_at: "2026-01-01" },
    { id: "e2", category: "electricite", subscription_monthly: 40, created_at: "2026-06-01" },
    // assurance : une seule facture -> ignorée
    { id: "a1", category: "assurance_auto", total_amount_incl_tax: 50, created_at: "2026-03-01" },
  ];
  const incs = detectIncreasesForUser(bills);
  assert.equal(incs.length, 1);
  assert.equal(incs[0].category, "telecom_mobile");
  assert.equal(incs[0].currentBillId, "m2");
});

test("Références d’une hausse : conserver les deux justificatifs réellement comparés", () => {
  const bills: BillRow[] = [
    { id: "ancien", category: "gaz", subscription_monthly: 12, created_at: "2026-01-01" },
    { id: "actuel", category: "gaz", subscription_monthly: 20, created_at: "2026-04-01" },
    { id: "precedent", category: "gaz", subscription_monthly: 15, created_at: "2026-03-01" },
  ];
  const [increase] = detectIncreasesForUser(bills);
  assert.equal(increase.currentBillId, "actuel");
  assert.equal(increase.previousBillId, "precedent");
});
