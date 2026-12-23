import { test } from "node:test";
import assert from "node:assert/strict";
import { recommend } from "./recommendation.ts";
import type { MarketOffer } from "./offers.ts";
import type { EnergyOfferRow } from "./search.ts";

const now = Date.parse("2026-03-16T12:00Z");
const base = { category: "telecom_mobile", plan_name: "Forfait 50 Go", subscription_monthly: 20 };
const plan = (o: Partial<MarketOffer> = {}): MarketOffer => ({
  provider: "A", name: "Essentiel", monthly_price: 10, data_go: 50,
  promo_months: null, price_after_promo: null, network: "5G", commitment_months: 0,
  checked_at: "2026-03-15", url: "https://example.org/offre", ...o,
});

test("une seule offre, au prix moyen réel plutôt qu’au prix d’appel", () => {
  const best = recommend(base, 50, [
    plan({ monthly_price: 2, promo_months: 2, price_after_promo: 18 }),
    plan({ monthly_price: 1, data_go: 10 }),
    plan({ provider: "B", monthly_price: 10.49 }),
    plan({ provider: "C", monthly_price: 10.25, promo_months: 6, price_after_promo: 10.69 }),
  ], [], now);
  assert.equal(best.offer?.name, "C");
  assert.equal(best.offer?.monthly_price, 10.47);
  assert.equal(best.offer?.annual_price, 125.64);
  assert.equal(best.current, 240);
  assert.equal(best.savings, 114.36);
});

test("sans meilleure offre, aucune incitation à changer", () => {
  const keep = recommend(base, 50, [plan({ monthly_price: 25 })], [], now);
  assert.equal(keep.reason, "keep");
  assert.equal(keep.offer, undefined);
  assert.equal(recommend(base, null, [plan()], [], now).offer, undefined);
  assert.equal(recommend(base, "unlimited", [plan()], [], now).offer, undefined);
  assert.equal(recommend({ ...base, plan_name: "Mobile 5G" }, 50, [plan({ network: "4G" })], [], now).offer, undefined);
  assert.equal(recommend({ ...base, category: "eau" }, 50, [plan()], [], now).offer, undefined);
});

test("pas de gain sur le même forfait ou si le forfait dépasse le montant mensuel payé", () => {
  const same = { ...base, provider_raw_name: "A", plan_name: "Essentiel" };
  assert.equal(recommend(same, 50, [plan()], [], now).offer, undefined);
  const discounted = { ...base, period_start: "2026-02-01", period_end: "2026-03-01", total_amount_incl_tax: 8 };
  assert.equal(recommend(discounted, 50, [plan()], [], now).reason, "check_bill");
});

test("prix expiré, promotion incomplète, restrictions ou lien douteux sont exclus", () => {
  for (const o of [plan({ checked_at: "2026-03-01" }), plan({ checked_at: undefined }),
    plan({ url: "javascript:alert(1)" }), plan({ monthly_price: 0 }),
    plan({ promo_months: 3 }), plan({ name: "Spécial étudiant" })]) {
    assert.equal(recommend(base, 50, [o], [], now).reason, "no_matching_offer");
  }
});

test("pas de gain inventé si lecture partielle, incertaine, devise différente ou engagement", () => {
  for (const change of [{ raw_extraction: { partial: true } }, { currency: "USD" },
    { engagement_end_date: "2026-05-01" }, { confidence_amount: .45 }, { extraction_notes: "vat_mismatch" }]) {
    assert.equal(recommend({ ...base, ...change }, 50, [plan()], [], now).savings, undefined);
  }
});

test("box, technologie et TV conservées avec frais de mise en service", () => {
  const b = { category: "telecom_internet", plan_name: "Fibre + TV", subscription_monthly: 40 };
  const best = recommend(b, null, [
    plan({ tech: "adsl", tv: true }), plan({ tech: "fibre", tv: false }),
    plan({ tech: "fibre", tv: true, monthly_price: 20, setup_fee: 70 }),
    plan({ provider: "B", tech: "fibre", tv: true, monthly_price: 22, setup_fee: 30 }),
  ], [], now);
  assert.equal(best.offer?.name, "B");
  assert.equal(best.offer?.annual_price, 294);
  assert.equal(best.savings, 186);
  assert.equal(recommend({ ...b, plan_name: "Fibre + mobile" }, null,
    [plan({ tech: "fibre" })], [], now).offer, undefined);
});

const bill = {
  category: "electricite", energy_kwh: 4000, total_amount_incl_tax: 1000, unit_price_kwh: .05,
  period_start: "2025-03-01", period_end: "2026-03-01",
  raw_extraction: { contract: { power_kva: 6, option_type: "heures_creuses" },
    consumption: { energy_hp_kwh: 1000, energy_hc_kwh: 3000 } },
};
const rate: EnergyOfferRow = {
  provider: "EDF", offer: "Simulation", kva: 6, option: "hp_hc", green: false, green_pct: null,
  sub_month: 10, kwh_base: null, kwh_hp: .28, kwh_hc: .12, trv_sub_month: null,
  trv_kwh_base: null, trv_kwh_hp: null, trv_kwh_hc: null, surveyed_on: "2026-03-01",
};

test("électricité, le profil réel HP/HC et le total TTC déterminent le classement", () => {
  const r = recommend(bill, null, [], [rate,
    { ...rate, provider: "ENGIE", kwh_hp: .19, kwh_hc: .17 },
    { ...rate, kva: 3, sub_month: 1 }, { ...rate, offer: "Périmée", sub_month: 1, surveyed_on: "2024-01-01" },
  ], now);
  assert.equal(r.offer?.name, "EDF");
  assert.equal(r.current, 1000);
  assert.equal(r.offer?.annual_price, 760);
  assert.equal(r.savings, 240);
});

test("électricité, aucun calcul avec dates ou index manquants ou incohérents", () => {
  for (const change of [{ period_start: null }, { period_end: "2024-01-01" }, { energy_kwh: 4900 },
    { raw_extraction: { contract: bill.raw_extraction.contract } }, { raw_extraction: {} }]) {
    assert.equal(recommend({ ...bill, ...change }, null, [], [rate], now).offer, undefined);
  }
});

test("électricité en base, annualisation de la période et abonnement TTC inclus", () => {
  const b = { ...bill, period_start: "2025-11-21", total_amount_incl_tax: 250,
    energy_kwh: 1000, raw_extraction: { contract: { power_kva: 6, option_type: "base" } } };
  const r = recommend(b, null, [], [{ ...rate, option: "base", kwh_base: .17 }], now);
  assert.equal(r.current, 912.5);
  assert.equal(r.offer?.annual_price, 740.5);
  assert.equal(r.savings, 172);
});

test("les frais connus du mobile sont inclus une seule fois et peuvent annuler le gain", () => {
  const expensive = plan({ monthly_price: 19.9, setup_fee: 10 });
  assert.equal(recommend(base, 50, [expensive], [], now).reason, "keep");
  const promo = plan({ monthly_price: 8, promo_months: 6, price_after_promo: 12, setup_fee: 10 });
  const r = recommend(base, 50, [promo], [], now);
  assert.equal(r.offer?.annual_price, 130);
  assert.equal(r.savings, 110);
  assert.match(r.offer?.label ?? "", /10,00 € de mise en service/);
  assert.equal(recommend(base, 50, [plan({ setup_fee: -4 })], [], now).offer, undefined);
});

test("électricité, le même contrat ne constitue pas un changement, même écrit autrement", () => {
  const customer = { ...bill, plan_name: "Offre ÉDF – Simulation", provider_raw_name: "EDF France SAS" };
  assert.equal(recommend(customer, null, [], [rate], now).offer, undefined);
  const other = { ...rate, offer: "Autre formule", sub_month: 12 };
  assert.equal(recommend(customer, null, [], [rate, other], now).offer?.annual_price, 784);
  assert.equal(recommend({ ...customer, plan_name: null }, null, [], [rate], now).offer, undefined);
});

test("les incohérences HP/HC empêchent tout gain même si Base a aussi été lu", () => {
  const b = { ...bill, option_type: "base", extraction_notes: "notes; energy_mismatch; autres" };
  const r = recommend(b, null, [], [{ ...rate, option: "base", kwh_base: .17 }], now);
  assert.equal(r.reason, "check_bill");
  assert.equal(r.offer, undefined);
});

test("abonnés existants, tarifs conditionnels et 5G indiquée en détail", () => {
  const customer = { ...base, raw_extraction: { provider: { name: "A" }, line_items: [{ label: "Option 5G" }] } };
  for (const name of ["Forfait 50 Go", "Première souscription", "Promo nouveaux clients",
    "Série réservée à certains foyers", "Forfait sous conditions"]) {
    assert.equal(recommend(customer, 50, [plan({ name })], [], now).offer, undefined);
  }
  assert.equal(recommend(customer, 50, [plan({ network: "4G" })], [], now).offer, undefined);
  assert.equal(recommend(customer, 50, [plan({ provider: "B", name: "Forfait 50 Go" })], [], now).savings, 120);
});

test("box, refus des débits inconnus ou plus faibles lorsque le débit est écrit", () => {
  const box = { category: "telecom_internet", subscription_monthly: 40 };
  for (const speed of ["1 Gb/s", "1 000 Mbps", "1 Gbit/s", "1 Gbps", "1000 Mbits/s"]) {
    const b = { ...box, plan_name: "Fibre " + speed };
    const r = recommend(b, null, [
      plan({ tech: "fibre", speed_mbps: null }),
      plan({ tech: "fibre", speed_mbps: 950 }),
      plan({ tech: "fibre", speed_mbps: 1000, monthly_price: 24 }),
    ], [], now);
    assert.equal(r.offer?.annual_price, 288, speed);
  }
  const b = { ...box, plan_name: "Fibre", raw_extraction: { line_items: [{ label: "2,5 Gb/s sans TV" }] } };
  assert.equal(recommend(b, null, [plan({ tech: "fibre", speed_mbps: 2000 })], [], now).offer, undefined);
  assert.equal(recommend(b, null, [plan({ tech: "fibre", speed_mbps: 2500 })], [], now).savings, 360);
});

test("aucune promesse de gain en cas de conflit entre les pages", () => {
  for (const extra of [{ raw_extraction: { scan: { conflicts: ["amount_ttc"] } } },
    { extraction_notes: "page_conflict" }]) {
    const result = recommend({ ...base, ...extra }, 50, [plan()], [], now);
    assert.deepEqual(result, { reason: "check_bill" });
  }
});

test("box : la TV du catalogue évite de proposer une box sans TV", () => {
  const b = { category: "telecom_internet", plan_name: "Livebox Classic Fibre", provider_raw_name: "Orange", subscription_monthly: 42.99 };
  const market = [
    plan({ provider: "Orange", name: "Livebox Classic", tech: "fibre", tv: true, monthly_price: 29.99, promo_months: 12, price_after_promo: 42.99 }),
    plan({ provider: "RED by SFR", name: "Box 7", tech: "fibre", tv: false, monthly_price: 23.99 }),
    plan({ provider: "SFR", name: "SFR Fibre Starter", tech: "fibre", tv: true, monthly_price: 27.99 }),
  ];
  const r = recommend(b, null, market, [], now);
  assert.equal(r.offer?.name, "SFR");
  assert.equal(r.savings, 180);
});

test("électricité : une offre réservée aux voitures électriques n'est jamais la meilleure", () => {
  const r = recommend(bill, null, [], [rate, { ...rate, provider: "Octopus Energy", offer: "DRIVE PACK", sub_month: 1 }], now);
  assert.equal(r.offer?.name, "EDF");
});
