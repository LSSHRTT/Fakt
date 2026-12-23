import { test } from "node:test";
import assert from "node:assert/strict";
import { boxFacts, boxQuotes, electricityQuotes, gasQuotes, mobileQuotes, rank } from "./quotes.ts";
import type { GasOffer, MarketOffer } from "./offers.ts";
import type { EnergyOfferRow } from "./search.ts";

const now = Date.parse("2026-12-23T18:00:00Z");
const box = (provider: string, name: string, price: number, o: Partial<MarketOffer> = {}): MarketOffer => ({
  provider, name, monthly_price: price, promo_months: null, price_after_promo: null, data_go: null, network: null,
  commitment_months: 0, url: "https://example.org/" + encodeURIComponent(name), checked_at: "2026-12-23",
  speed_mbps: 1000, tech: "fibre", tv: false, setup_fee: null, ...o,
});
// Relevé réel du 23 décembre 2026 (extrait).
const boxes = [
  box("RED by SFR", "Box 7", 23.99), box("Sosh", "La Boîte Sosh Fibre", 24.99, { setup_fee: 39 }),
  box("Free", "Série Spéciale Freebox Pop S", 24.99), box("Free", "Freebox Pop", 29.99, { tv: true, promo_months: 12, price_after_promo: 39.99 }),
  box("SFR", "SFR Fibre Starter", 27.99, { tv: true, commitment_months: 12 }), box("SFR", "SFR Fibre Power", 36.99, { tv: true }),
  box("Orange", "Livebox Classic", 29.99, { tv: true, promo_months: 12, price_after_promo: 42.99, speed_mbps: null }),
  box("Orange", "Livebox Lite", 32.99, { tech: "adsl" }), box("Bouygues Telecom", "4G box", 29.99, { tech: "4g", tv: true }),
];
const bill = (plan: string | null, provider: string, extra: Record<string, unknown> = {}) => ({
  category: "telecom_internet", plan_name: plan, provider_raw_name: provider, subscription_monthly: 42.99,
  raw_extraction: { provider: { name: provider }, ...extra },
});
const lines = (...labels: string[]) => ({ line_items: labels.map((label) => ({ label, amount: 1 })) });

test("TV : écrite sur la facture, puis catalogue, sinon inconnue", () => {
  const tv = (b: ReturnType<typeof bill>) => boxFacts(b, boxes).tv;
  assert.equal(tv(bill("Livebox Fibre", "Orange", lines("Décodeur TV UHD"))), true);
  assert.equal(tv(bill("Livebox Fibre sans TV", "Orange")), false);
  assert.equal(tv(bill("Livebox Classic Fibre", "Orange")), true, "offre du catalogue avec TV");
  assert.equal(tv(bill("SFR Fibre Power", "SFR")), true);
  assert.equal(tv(bill("Offre Freebox Pop", "Free")), true);
  assert.equal(tv(bill("RED Fibre 500", "RED by SFR")), false, "cette marque ne vend aucune box avec TV");
  assert.equal(tv(bill("Livebox Fibre", "Orange")), null, "ancienne offre, introuvable au catalogue");
  assert.equal(tv(bill("Freebox Pop S", "Free")), null, "sans TV aujourd'hui, mais la marque en vend aussi avec");
  assert.equal(tv(bill(null, "Orange")), null);
  assert.equal(tv(bill("Box fibre", "Opérateur local")), null);
});

test("TV et technologie lues par l'IA : un « non » non écrit n'est pas une preuve", () => {
  const read = (contract: Record<string, unknown>, plan = "Livebox Fibre") => boxFacts(bill(plan, "Orange", { contract }), boxes);
  assert.equal(read({ tv_included: true }).tv, true);
  assert.equal(read({ tv_included: false }).tv, null);
  assert.equal(read({ tv_included: "oui", technology: 3 }).tv, null);
  assert.equal(read({ technology: "adsl" }, "Livebox").tech, "adsl");
  assert.equal(read({ technology: "adsl" }, "Livebox Fibre").tech, "fibre", "ce qui est écrit prime");
  assert.equal(read({}, "Livebox").tech, null);
  assert.equal(read({ technology: "5g" }, "Box").tech, "5g");
});

test("facture groupée box + mobile repérée, débit écrit retenu", () => {
  assert.equal(boxFacts(bill("Livebox Fibre + mobile 100 Go", "Orange"), boxes).grouped, true);
  assert.equal(boxFacts(bill("Livebox Fibre", "Orange", lines("Forfait mobile 100 Go")), boxes).grouped, true);
  assert.equal(boxFacts(bill("Fibre 2 Gb/s", "Orange"), boxes).speed, 2000);
  assert.equal(boxFacts(bill("Fibre 2 Gb/s", "Orange"), boxes).grouped, false);
});

test("box : la TV demandée écarte les box sans TV, coût réel sur 12 mois", () => {
  const b = bill("Livebox Classic Fibre", "Orange");
  const withTv = rank(boxQuotes(b, { techs: ["fibre"], tv: true, speed: 0 }, boxes, now));
  assert.equal(withTv[0].name, "SFR");
  assert.equal(withTv[0].annual_price, 335.88);
  assert.deepEqual(withTv[0].detail, {
    plan: "SFR Fibre Starter", tech: "fibre", tv: true, speed_mbps: 1000, commitment_months: 12,
    promo_months: null, price_after_promo: null, setup_fee: null,
  });
  assert.ok(withTv.every((q) => q.detail.tv));
  const without = rank(boxQuotes(b, { techs: ["fibre"], tv: false, speed: 0 }, boxes, now));
  assert.equal(without[0].name, "RED by SFR");
  assert.equal(without.find((q) => q.name === "Sosh")?.annual_price, 338.88, "39 € de mise en service compris");
  assert.deepEqual(boxQuotes(b, { techs: ["4g", "5g"], tv: false, speed: 0 }, boxes, now).map((q) => q.detail.tech), ["4g"]);
  assert.equal(boxQuotes(b, { techs: null, tv: false, speed: 0 }, boxes, now).length, boxes.length);
});

test("forfait mobile lié à une box écarté, détail de l'offre conservé", () => {
  const offers = [
    { ...box("B&You", "100 Go + Pure fibre (Bon plan)", 10.99), data_go: 100, network: "5G" as const },
    { ...box("Lebara", "Forfait 350 Go 5G", 13.99), data_go: 350, network: "5G" as const },
  ];
  const quotes = rank(mobileQuotes({ category: "telecom_mobile", plan_name: "Forfait 100 Go" }, 100, offers, now));
  assert.deepEqual(quotes.map((q) => q.name), ["Lebara"]);
  assert.equal(quotes[0].detail.data_go, 350);
  assert.equal(quotes[0].detail.network, "5G");
  assert.equal(quotes[0].detail.plan, "Forfait 350 Go 5G");
});

const gas = (provider: string, min: number, max: number | null, sub: number, kwh: number, o: Partial<GasOffer> = {}): GasOffer => ({
  provider, offer: provider + " Gaz", min_kwh: min, max_kwh: max, sub_year: sub, kwh_price: kwh, price_type: "fixe",
  url: "https://example.org/gaz", checked_at: "2026-12-23", ...o,
});

test("gaz : tranche de consommation, fraîcheur du relevé et coût annuel", () => {
  const rows = [
    gas("Octopus Energy", 0, 4000, 152.4, 0.19133), gas("Octopus Energy", 4000, 300_000, 360.84, 0.15961),
    gas("TotalEnergies", 4000, 30_000, 360.84, 0.1644, { price_type: "indexé" }), gas("ilek", 4000, 335_000, 438.36, 0.1735),
    gas("Plenitude", 4000, 30_000, 100, 0.1, { checked_at: "2026-12-12" }), gas("Sans date", 0, null, 100, 0.1, { checked_at: undefined }),
  ];
  const quotes = rank(gasQuotes({ category: "gaz", provider_raw_name: "Engie" }, 11_000, rows, now));
  assert.deepEqual(quotes.map((q) => [q.name, q.annual_price]),
    [["Octopus Energy", 2116.55], ["TotalEnergies", 2169.24], ["ilek", 2346.86]]);
  assert.equal(quotes[0].detail.price_type, "fixe");
  assert.equal(quotes[0].checked_at, "2026-12-23");
  assert.deepEqual(gasQuotes({ category: "gaz" }, 0, rows, now), []);
});

test("électricité : usage sur 12 mois, offres réservées écartées", () => {
  const row = (offer: string, o: Partial<EnergyOfferRow> = {}): EnergyOfferRow => ({
    provider: "EDF", offer, kva: 6, option: "base", green: false, green_pct: null, sub_month: 15, kwh_base: 0.2,
    kwh_hp: null, kwh_hc: null, trv_sub_month: null, trv_kwh_base: null, trv_kwh_hp: null, trv_kwh_hc: null,
    surveyed_on: "2026-12-01", ...o,
  });
  const use = { kva: 6, option: "base" as const, kwh: 4000, hp: 0, hc: 0 };
  const b = { category: "electricite", plan_name: "Tarif Bleu", provider_raw_name: "EDF" };
  const quotes = rank(electricityQuotes(b, use, [row("ZEN ONLINE"), row("VERT ÉLECTRIQUE AUTO", { sub_month: 5 }),
    row("ZEN FIXE", { kva: 9 }), row("ZEN WEEK-END", { kwh_base: null })], now));
  assert.deepEqual(quotes.map((q) => [q.detail.plan, q.annual_price]), [["ZEN ONLINE", 980]]);
});

test("classement : liens https seulement, du moins cher au plus cher", () => {
  const q = (name: string, annual_price: number, url: string | null) =>
    ({ name, url, label: name, monthly_price: annual_price / 12, highlight: false, annual_price, checked_at: "2026-12-23", detail: { plan: name } });
  const ranked = rank([q("C", 300, "https://c.fr"), q("A", 100, "http://a.fr"), q("B", 200, "https://b.fr/x"), q("D", 0, "https://d.fr"), q("E", 90, null)]);
  assert.deepEqual(ranked.map((x) => x.name), ["B", "C"]);
});
