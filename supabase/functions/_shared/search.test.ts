import { test } from "node:test";
import assert from "node:assert/strict";
import { energyMetrics, insurerOffers, limitOffers, parseData, regulatedAnnual, searchMobile, youngDriverFacts } from "./search.ts";
import type { MarketOffer } from "./offers.ts";

const off = (provider: string, price: number, data: number | null, extra: Partial<MarketOffer> = {}): MarketOffer => ({
  provider, name: `${provider} ${data ?? "illimité"}`, monthly_price: price, promo_months: null, price_after_promo: null,
  data_go: data, network: null, commitment_months: 0, url: `https://${provider}.fr`, ...extra,
} as MarketOffer);

test("mobile : seulement les offres avec assez de Go, triées, une par opérateur", () => {
  const all = [off("A", 10, 100), off("A", 8, 150), off("B", 5, 20), off("C", 12, null), off("D", 6, 200, { name: "D 18-26 ans" })];
  const r = searchMobile(all, 100, null);
  assert.deepEqual(r.map((o) => [o.name, o.monthly_price]), [["A", 8], ["C", 12]]);
});

test("mobile : illimité ne garde que l'illimité ; budget filtre", () => {
  const all = [off("A", 10, 100), off("C", 17.49, null), off("E", 29.99, null)];
  assert.deepEqual(searchMobile(all, "unlimited", null).map((o) => o.name), ["C", "E"]);
  assert.deepEqual(searchMobile(all, "unlimited", 20).map((o) => o.name), ["C"]);
});

test("gratuit : 3 offres ; premium : tout", () => {
  const o = [1, 2, 3, 4, 5].map((i) => ({ name: `P${i}`, url: null, label: null, monthly_price: i, highlight: false }));
  assert.deepEqual([limitOffers(o, false).offers.length, limitOffers(o, false).limited, limitOffers(o, false).total], [3, true, 5]);
  assert.equal(limitOffers(o, true).offers.length, 5);
});

test("parseData et tarif réglementé", () => {
  assert.equal(parseData("unlimited"), "unlimited");
  assert.equal(parseData("50"), 50);
  assert.equal(parseData(0), null);
  assert.equal(regulatedAnnual(190.81, 0.2001, 4500), 1091);
  assert.deepEqual(energyMetrics("electricite", 6, 4500), { fixed: "trve_fixe_6", variable: "trve_var_6", profile: "6 kVA" });
  assert.equal(energyMetrics("gaz", null, 2000)!.fixed, "prvg_fixe_cuisson");
});

test("jeune conducteur : seulement les assureurs avec une page dédiée, prix jamais inventé", () => {
  const rows = [
    { name: "AXA", website: "https://www.axa.fr", young_driver_url: "https://axa.fr/jc", monthly_price: 40 },
    { name: "MAIF", website: "https://www.maif.fr", young_driver_url: null },
  ];
  const r = insurerOffers(rows, true);
  assert.deepEqual(r.map((o) => [o.name, o.url, o.monthly_price]), [["AXA", "https://axa.fr/jc", null]]);
  assert.equal(insurerOffers(rows, false).length, 2);
  assert.match(youngDriverFacts(true)[0], /50 %/);
});

test("réseau : marques des opérateurs, YouPrice par l'adresse, inconnu sinon", async () => {
  const { hostNetwork } = await import("./search.ts");
  assert.equal(hostNetwork("Sosh"), "Orange");
  assert.equal(hostNetwork("RED by SFR"), "SFR");
  assert.equal(hostNetwork("B&You"), "Bouygues Telecom");
  assert.equal(hostNetwork("Free Mobile"), "Free");
  assert.equal(hostNetwork("YouPrice", "https://www.youprice.fr/forfaits-mobile-orange/"), "Orange");
  assert.equal(hostNetwork("NRJ Mobile"), null);
});

test("qualité-prix : un réseau bien mieux noté peut passer devant une offre un peu moins chère", () => {
  const all = [off("NRJ Mobile", 10, null), off("Sosh", 10.5, null), off("Free Mobile", 9.99, null)];
  assert.deepEqual(searchMobile(all, "unlimited", null, "price").map((o) => o.name), ["Free Mobile", "NRJ Mobile", "Sosh"]);
  assert.equal(searchMobile(all, "unlimited", null, "network")[0].name, "Sosh");
  const v = searchMobile(all, "unlimited", null, "value");
  assert.equal(v[0].name, "Sosh");
  assert.equal(v[0].highlight, true);
  assert.match(v[0].label!, /réseau Orange \(note Arcep 87\/100\)/);
});
