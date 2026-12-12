// Tests de la logique de comparaison.
// Exécuter : node --experimental-strip-types --test comparison.test.ts
import { strict as assert } from "node:assert";
import { test } from "node:test";
import {
  metricFor,
  isSwitchable,
  regionFrom,
  periodDays,
  annualConsumption,
  annualWaterM3,
  annualCostUser,
  computeComparison,
  toOffer,
  sortOffers,
  offersFraming,
  powerBucket,
  gasProfile,
} from "./comparison.ts";

test("metricFor : énergie -> unit_price_kwh, eau -> unit_price_m3, banque -> annual_fees, reste -> monthly_avg", () => {
  assert.equal(metricFor("electricite"), "unit_price_kwh");
  assert.equal(metricFor("gaz"), "unit_price_kwh");
  assert.equal(metricFor("eau"), "unit_price_m3");
  assert.equal(metricFor("banque"), "annual_fees");
  assert.equal(metricFor("telecom_mobile"), "monthly_avg");
  assert.equal(metricFor("telecom_internet"), "monthly_avg");
  assert.equal(metricFor("assurance_auto"), "monthly_avg");
  assert.equal(metricFor("assurance_habitation"), "monthly_avg");
});

test("isSwitchable : eau non (monopole local), tout le reste oui", () => {
  assert.equal(isSwitchable("eau"), false);
  assert.equal(isSwitchable("electricite"), true);
  assert.equal(isSwitchable("banque"), true);
  assert.equal(isSwitchable("autre"), true);
});

test("regionFrom : préfixe 2 chiffres, fallback FR", () => {
  assert.equal(regionFrom("75011"), "75");
  assert.equal(regionFrom(null), "FR");
  assert.equal(regionFrom(""), "FR");
});

test("periodDays : calcule la durée, défaut 30", () => {
  assert.equal(periodDays({ category: "electricite", period_start: "2026-01-01", period_end: "2026-01-31" }), 30);
  assert.equal(periodDays({ category: "electricite" }), 30);
  // période incohérente -> défaut 30
  assert.equal(periodDays({ category: "electricite", period_start: "2026-02-01", period_end: "2026-01-01" }), 30);
});

test("annualConsumption : extrapole sur 365 jours", () => {
  const c = annualConsumption({ category: "electricite", energy_kwh: 100, period_start: "2026-01-01", period_end: "2026-01-31" });
  assert.ok(c !== null && Math.abs(c - 100 * (365 / 30)) < 1e-6);
  assert.equal(annualConsumption({ category: "electricite" }), null);
});

test("annualCostUser : abonnement mensuel x12", () => {
  assert.equal(annualCostUser({ category: "telecom_mobile", subscription_monthly: 20 }, "monthly_avg"), 240);
});

test("annualCostUser : énergie via prix kWh x conso annualisée", () => {
  const v = annualCostUser(
    { category: "electricite", unit_price_kwh: 0.2, energy_kwh: 100, period_start: "2026-01-01", period_end: "2026-01-31" },
    "unit_price_kwh",
  );
  assert.ok(v !== null && Math.abs(v - 0.2 * 100 * (365 / 30)) < 1e-6);
});

test("computeComparison : pas de référence -> indisponible", () => {
  const r = computeComparison({ category: "telecom_mobile", subscription_monthly: 30 }, null);
  assert.equal(r.comparison_available, false);
  assert.equal(r.reason, "no_market_reference");
});

test("computeComparison : données insuffisantes -> indisponible", () => {
  const r = computeComparison({ category: "telecom_mobile" }, { avg_value: 20 });
  assert.equal(r.comparison_available, false);
  assert.equal(r.reason, "insufficient_bill_data");
});

test("computeComparison : économie positive correctement calculée", () => {
  // user 30€/mois = 360€/an ; marché 20€/mois = 240€/an ; économie 120€
  const r = computeComparison({ category: "telecom_mobile", subscription_monthly: 30 }, { avg_value: 20, p25_value: 15 });
  assert.equal(r.comparison_available, true);
  assert.equal(r.annual_cost_user, 360);
  assert.equal(r.market_avg_annual, 240);
  assert.equal(r.savings_vs_avg, 120);
  assert.equal(r.savings_vs_best, 180); // vs 15€*12=180 -> 360-180
  assert.equal(r.is_well_positioned, false);
});

test("computeComparison : utilisateur déjà bien placé -> économie 0, jamais négative", () => {
  // user 10€/mois = 120€/an ; marché 20€/mois = 240€/an -> pas d'économie
  const r = computeComparison({ category: "telecom_mobile", subscription_monthly: 10 }, { avg_value: 20 });
  assert.equal(r.savings_vs_avg, 0);
  assert.equal(r.is_well_positioned, true);
});

test("computeComparison : internet (box) comparé au marché TTC (0006)", () => {
  // user 50€/mois TTC = 600€/an ; marché 44,40€/mois TTC = 532,80€/an -> économie ~67€
  const r = computeComparison({ category: "telecom_internet", subscription_monthly: 50 }, { avg_value: 44.40 });
  assert.equal(r.comparison_available, true);
  assert.equal(r.annual_cost_user, 600);
  assert.equal(r.market_avg_annual, 533); // round(532.80)
  assert.equal(r.savings_vs_avg, 67); // round(600 - 532.80)
  assert.equal(r.is_well_positioned, false);
});

test("computeComparison : assurance habitation, utilisateur bien placé", () => {
  // user 12€/mois = 144€/an ; marché 17€/mois = 204€/an -> pas d'économie
  const r = computeComparison({ category: "assurance_habitation", subscription_monthly: 12 }, { avg_value: 17 });
  assert.equal(r.comparison_available, true);
  assert.equal(r.savings_vs_avg, 0);
  assert.equal(r.is_well_positioned, true);
});

test("computeComparison : assurance auto via total facturé (sans abonnement mensuel)", () => {
  // pas de subscription_monthly -> annualise le total sur la période (30 j ici)
  // user 80€ sur 30j -> ~973€/an ; marché 62,50€/mois = 750€/an -> économie ~223€
  const r = computeComparison(
    { category: "assurance_auto", total_amount_incl_tax: 80, period_start: "2026-01-01", period_end: "2026-01-31" },
    { avg_value: 62.50 },
  );
  assert.equal(r.comparison_available, true);
  assert.equal(r.market_avg_annual, 750);
  assert.ok(r.savings_vs_avg != null && r.savings_vs_avg > 200);
  assert.equal(r.is_well_positioned, false);
});

test("annualWaterM3 : extrapole sur 365 jours, null sans volume", () => {
  // 30 m³ sur un semestre (~182,5 j) -> ~60 m³/an
  const v = annualWaterM3({ category: "eau", water_m3: 30, period_start: "2026-01-01", period_end: "2026-07-02" });
  assert.ok(v !== null && Math.abs(v - 30 * (365 / 182)) < 0.1);
  assert.equal(annualWaterM3({ category: "eau" }), null);
});

test("computeComparison : eau via €/m³ (SISPEA), comparaison informative", () => {
  // 60 m³ + 300 € sur ~1 an -> user 300€/an ; marché 4,69€/m³ x 60 = 281,40€/an
  const r = computeComparison(
    { category: "eau", water_m3: 60, total_amount_incl_tax: 300, period_start: "2025-07-02", period_end: "2026-07-02" },
    { avg_value: 4.69 },
  );
  assert.equal(r.comparison_available, true);
  assert.equal(r.annual_cost_user, 300);
  assert.equal(r.market_avg_annual, 281); // round(4.69 * 60) — volume annualisé ≈ 60
  assert.equal(r.savings_vs_avg, 19);
  assert.equal(r.is_well_positioned, false);
});

test("computeComparison : eau sans volume (m³) -> indisponible", () => {
  const r = computeComparison(
    { category: "eau", total_amount_incl_tax: 300, period_start: "2026-01-01", period_end: "2026-06-30" },
    { avg_value: 4.69 },
  );
  assert.equal(r.comparison_available, false);
  assert.equal(r.reason, "insufficient_bill_data");
});

test("computeComparison : banque — la référence annual_fees n'est PAS multipliée par 12", () => {
  // relevé annuel de frais : 250 € sur 1 an ; moyenne française 191,90 €/an -> économie ~58 €
  const r = computeComparison(
    { category: "banque", total_amount_incl_tax: 250, period_start: "2025-07-02", period_end: "2026-07-02" },
    { avg_value: 191.90, p25_value: 2.78 },
  );
  assert.equal(r.comparison_available, true);
  assert.equal(r.market_avg_annual, 192); // round(191.90) — PAS 2302,80
  assert.ok(r.savings_vs_avg != null && Math.abs(r.savings_vs_avg - 58) <= 1);
  assert.ok(r.savings_vs_best != null && Math.abs(r.savings_vs_best - 247) <= 1); // vs 2,78 €/an
});

test("computeComparison : banque via frais mensuels x12, bien placé", () => {
  // 3 €/mois de frais = 36 €/an < moyenne 191,90 €/an -> bien placé
  const r = computeComparison(
    { category: "banque", subscription_monthly: 3 },
    { avg_value: 191.90 },
  );
  assert.equal(r.comparison_available, true);
  assert.equal(r.annual_cost_user, 36);
  assert.equal(r.savings_vs_avg, 0);
  assert.equal(r.is_well_positioned, true);
});

// ============ Offres du moment ============

test("toOffer : lien affilié prioritaire sur le site officiel", () => {
  assert.equal(toOffer({ name: "A", website: "https://a.fr", affiliate_url: "https://aff.a" }).url, "https://aff.a");
  assert.equal(toOffer({ name: "B", website: "https://b.fr", affiliate_url: null }).url, "https://b.fr");
  assert.equal(toOffer({ name: "C" }).url, null);
  assert.equal(toOffer({ name: "D", monthly_price: 9.99, offer_label: "Forfait", highlight: true }).monthly_price, 9.99);
  assert.equal(toOffer({ name: "D", highlight: true }).highlight, true);
  assert.equal(toOffer({ name: "E" }).highlight, false);
});

test("sortOffers : mises en avant d'abord, puis prix croissant, prix inconnu en dernier", () => {
  const rows = [
    { name: "Cher", monthly_price: 30 },
    { name: "SansPrix" },
    { name: "PasCher", monthly_price: 10 },
    { name: "Star", monthly_price: 25, highlight: true },
  ];
  const sorted = sortOffers(rows);
  assert.deepEqual(sorted.map((o) => o.name), ["Star", "PasCher", "Cher", "SansPrix"]);
});

test("sortOffers : déduplique par nom", () => {
  const sorted = sortOffers([{ name: "X" }, { name: "X" }, { name: "Y" }]);
  assert.equal(sorted.length, 2);
});

test("offersFraming : économie -> savings, bien placé -> already_good, pas de compa -> info", () => {
  assert.equal(offersFraming({ comparison_available: true, is_well_positioned: false, savings_vs_avg: 120 }), "savings");
  assert.equal(offersFraming({ comparison_available: true, is_well_positioned: true, savings_vs_avg: 0 }), "already_good");
  assert.equal(offersFraming({ comparison_available: false, reason: "no_market_reference" }), "info");
});

test("électricité : facture au tarif réglementé = bien placé (abonnement compté des deux côtés)", () => {
  // 412 kWh sur mai, facture TTC 94,30 € ; TRVE 6 kVA : 190,81 €/an + 0,2001 €/kWh
  const bill = { category: "electricite", total_amount_incl_tax: 94.3, energy_kwh: 412, unit_price_kwh: 0.229,
    period_start: "2026-05-01", period_end: "2026-05-31" };
  const before = computeComparison(bill, { avg_value: 0.2001 });
  assert.ok((before.savings_vs_avg ?? 0) > 100); // l'ancien calcul annonçait une fausse économie
  const after = computeComparison(bill, { avg_value: 0.2001, fixed_annual: 190.81 });
  assert.equal(after.is_well_positioned, true);
  assert.equal(after.savings_vs_avg, 0);
});

test("mutuelle : référence par personne multipliée par les personnes couvertes", () => {
  const bill = { category: "assurance_sante", subscription_monthly: 140 };
  assert.ok((computeComparison(bill, { avg_value: 50 }).savings_vs_avg ?? 0) > 1000);
  const famille = computeComparison(bill, { avg_value: 50, persons: 3 });
  assert.equal(famille.is_well_positioned, true);
});

test("powerBucket / gasProfile", () => {
  assert.equal(powerBucket(6), 6);
  assert.equal(powerBucket(7), 9);
  assert.equal(powerBucket(null), 6);
  assert.equal(powerBucket(36), 15);
  assert.equal(gasProfile(1500), "cuisson");
  assert.equal(gasProfile(11000), "chauffage");
  assert.equal(gasProfile(null), "chauffage");
});
