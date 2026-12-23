import { test } from "node:test";
import assert from "node:assert/strict";
import {
  avgMonthlyFirstYear, cheapestEquivalent, coversData, dataAppears, offerLabel, priceAppears, userDataFromBill,
  isRestrictedOffer, trimGasText, trimPageText, validateGasOffer, validateOffer, type MarketOffer,
} from "./offers.ts";

const PAGE = `Forfait 30 Go
7,99€/mois pendant 6 mois puis 12,99 €
Forfait 200 Go 5G
9€99/mois sans engagement
Forfait 2€ 50 Mo
Forfait Série Free 350 Go 5G 15,99 € réservé aux abonnés Freebox`;

test("priceAppears reconnaît les écritures courantes et pas les faux amis", () => {
  assert.ok(priceAppears(7.99, PAGE));
  assert.ok(priceAppears(9.99, PAGE));
  assert.ok(priceAppears(12.99, PAGE));
  assert.ok(priceAppears(2, PAGE));
  assert.equal(priceAppears(5.99, PAGE), false);
  assert.equal(priceAppears(5.99, "15,99 €"), false);
  assert.equal(priceAppears(30, PAGE), false); // « 30 Go » n'est pas un prix
});

test("dataAppears", () => {
  assert.ok(dataAppears(30, PAGE));
  assert.ok(dataAppears(200, "200Go"));
  assert.equal(dataAppears(20, PAGE), false);
});

test("validateOffer garde une offre vérifiable et rejette l'invention", () => {
  const ok = validateOffer({ name: "Forfait 30 Go", monthly_price: 7.99, price_after_promo: 12.99, promo_months: 6, data_go: 30, network: "4G" }, "Lebara", "https://x", PAGE);
  assert.deepEqual(ok && [ok.monthly_price, ok.price_after_promo, ok.promo_months, ok.data_go, ok.network, ok.commitment_months], [7.99, 12.99, 6, 30, "4G", 0]);
  assert.equal(validateOffer({ name: "Fantôme", monthly_price: 4.99, data_go: 30 }, "X", "u", PAGE), null);
  assert.equal(validateOffer({ name: "Forfait 30 Go", monthly_price: 7.99, data_go: 80 }, "X", "u", PAGE), null);
  assert.equal(validateOffer({ name: "Série Free", monthly_price: 15.99, data_go: 350, requires_other_subscription: true }, "Free", "u", PAGE), null);
  assert.equal(validateOffer({ name: "Avec iPhone", monthly_price: 9.99, data_go: 200, phone_included: true }, "X", "u", PAGE), null);
});

test("validateOffer : refuse une promotion sans durée ou prix final vérifiable", () => {
  const a = validateOffer({ name: "F", monthly_price: 7.99, price_after_promo: 12.99, data_go: 30 }, "X", "u", PAGE);
  assert.equal(a, null);
  const b = validateOffer({ name: "F", monthly_price: 7.99, price_after_promo: 14.99, promo_months: 6, data_go: 30 }, "X", "u", PAGE);
  assert.equal(b, null);
});

test("data illimitée", () => {
  const o = validateOffer({ name: "Illimité", monthly_price: 9.99, unlimited_data: true }, "X", "u", PAGE + "\nData illimitée");
  assert.ok(o);
  assert.equal(o?.data_go, null);
  // « illimité » absent de la page : offre écartée
  assert.equal(validateOffer({ name: "Illimité", monthly_price: 9.99, unlimited_data: true }, "X", "u", PAGE), null);
  assert.ok(coversData({ data_go: null }, 500));
});

const mk = (provider: string, price: number, go: number | null, promo: [number, number] | null = null): MarketOffer => ({
  provider, name: `${provider} ${go ?? "illimité"}`, monthly_price: price, promo_months: promo?.[0] ?? null,
  price_after_promo: promo?.[1] ?? null, data_go: go, network: null, commitment_months: 0, url: "u",
});

test("coût moyen sur un an avec promo", () => {
  assert.equal(avgMonthlyFirstYear(mk("A", 6, 100, [6, 12])), 9);
  assert.equal(avgMonthlyFirstYear(mk("A", 6, 100)), 6);
});

test("cheapestEquivalent : volume suffisant, une offre par opérateur, coût réel", () => {
  const offers = [
    mk("A", 5, 20), mk("A", 8, 100), mk("A", 12, 200),
    mk("B", 6, 150, [3, 15]),     // 6 € d'appel mais 12,75 €/mois en moyenne
    mk("C", 9.99, 130), mk("D", 10.99, null),
  ];
  const r = cheapestEquivalent(offers, 100, 5);
  assert.deepEqual(r.map((o) => [o.provider, o.monthly_price]), [["A", 8], ["C", 9.99], ["D", 10.99], ["B", 6]]);
  assert.equal(cheapestEquivalent(offers, null, 2)[0].provider, "A");
});

test("offerLabel", () => {
  const o = { ...mk("Lebara", 7.99, 30, [6, 12.99]), network: "5G" as const, name: "Forfait 30 Go" };
  assert.equal(offerLabel(o), "Forfait 30 Go · 30 Go · 5G · sans engagement · 7,99 € pendant 6 mois, puis 12,99 €");
});

test("trimPageText garde les lignes de prix et leur contexte", () => {
  const t = trimPageText("Accueil\nMenu\nNos forfaits\nForfait Mini\n5 Go\n4,99 €/mois\nMentions\nContact\nCookies\nBlog\nAide");
  assert.ok(t.includes("Forfait Mini") && t.includes("4,99 €/mois"));
  assert.equal(t.includes("Accueil"), false);
});

test("forfait illimité : seules les offres illimitées sont comparables", () => {
  const mk = (provider: string, price: number, data_go: number | null): MarketOffer => ({
    provider, name: provider, monthly_price: price, promo_months: null, price_after_promo: null,
    data_go, network: "5G", commitment_months: 0, url: "https://x", checked_at: null,
  });
  assert.equal(coversData({ data_go: 350 }, "unlimited"), false);
  assert.ok(coversData({ data_go: null }, "unlimited"));
  const r = cheapestEquivalent([mk("A", 9.99, 350), mk("NRJ", 15.99, null), mk("Free", 19.99, null)], "unlimited", 5);
  assert.deepEqual(r.map((o) => o.provider), ["NRJ", "Free"]);
});

test("userDataFromBill : drapeau, Go, nom du forfait", () => {
  assert.equal(userDataFromBill({ data_unlimited: true, data_go: null }), "unlimited");
  assert.equal(userDataFromBill({ data_go: 100 }), 100);
  assert.equal(userDataFromBill({ plan_name: "Forfait Tout illimité" }), "unlimited");
  assert.equal(userDataFromBill({ plan_name: "Data illimitée 5G" }), "unlimited");
  assert.equal(userDataFromBill({ plan_name: "Appels illimités 100 Go" }), null);
  assert.equal(userDataFromBill({ plan_name: "Appels illimités", data_go: 20 }), 20);
  assert.equal(userDataFromBill({}), null);
});

test("prix en exposant sur deux lignes : 17 / €49 = 17,49 €, pas 17 €", () => {
  const page = trimPageText("Illimité\nPOUR\n\n17\n€49\n/MOIS\n200\nGo\n13\n€99\n/MOIS\nForfait 2€ 50 Mo");
  assert.ok(page.includes("17,49 €"));
  assert.ok(page.includes("13,99 €"));
  assert.ok(page.includes("2€ 50 Mo"));
  assert.equal(priceAppears(17, page), false);
  assert.ok(priceAppears(17.49, page));
  assert.equal(validateOffer({ name: "Illimité", monthly_price: 17, unlimited_data: true }, "NRJ", "u", page), null);
  assert.ok(validateOffer({ name: "Illimité", monthly_price: 17.49, unlimited_data: true }, "NRJ", "u", page));
});

test("offres réservées (18-26 ans, client box) écartées", () => {
  assert.ok(isRestrictedOffer("Série Spéciale Cheat_Code_18_26 5G 200Go"));
  assert.ok(isRestrictedOffer("Forfait 130 Go 5G (client Box)"));
  assert.ok(isRestrictedOffer("Série Spéciale 130Go 5G+ (Internet client)"));
  assert.ok(isRestrictedOffer("Forfait moins de 26 ans"));
  assert.equal(isRestrictedOffer("Forfait Free 5G+ (350 Go)"), false);
  assert.equal(isRestrictedOffer("Forfait 200 Go 5G"), false);
  // Forfait mobile vendu seulement avec la box de la marque.
  assert.ok(isRestrictedOffer("100 Go + Pure fibre (Bon plan)"));
  assert.ok(isRestrictedOffer("250 Go Voyage + Pure fibre (Bon plan)"));
  for (const name of ["B&YOU Pure fibre", "Box 5G Internet + TV", "170 Go + Streaming", "SFR Fibre Power S"]) {
    assert.equal(isRestrictedOffer(name), false, name);
  }
});

// Extraits des grilles officielles relevées le 23 décembre 2026.
const OHM = `L'OFFRE CLASSIQUE GAZ
   Plages de consommation          0-1 000 kWh/an       1 000-6 000 kWh/an      6 000-300 000 kWh/an
                                   HTT      TTC(1)      HTT      TTC(1)         HTT     TTC(1)
Abonnement
                    Zones 1 à 6    9,40     12,67       9,40     12,67          21,00     29,96
  €/mois
                       Zone 1      14,23    19,08       14,23    19,08          11,17    15,40
(1) Les prix TTC comprennent la TVA, la Taxe Intérieure de
Consommation sur le Gaz Naturel (1,666 cts€/kWh), et la Contribution Tarifaire d'Acheminement.`;
const PLENITUDE = `Offre de fourniture de gaz Plenifix 1 an Gaz -
Offre à prix fixe tout compris(1) pour les clients particuliers
          Abonnement €/an                       Consommation €/kWh
          < 4 MWh        135,04      179,10     0,13919      0,18702
          ≥ 4 MWh        274,24      387,43     0,11421      0,15704
• Option tarifaire : < 4 MWh correspond à des consommateurs n'utilisant le gaz que pour leur eau chaude`;

test("Grille de gaz seule : le tableau est lu même s'il précède la phrase qui parle du prix du gaz", () => {
  for (const [grid, prices] of [[OHM, ["29,96", "15,40"]], [PLENITUDE, ["387,43", "0,15704"]]] as const) {
    const text = trimGasText(grid);
    for (const price of prices) assert.ok(text.includes(price), price);
  }
  // 29,96 € par mois et 15,40 centimes le kWh : ramenés à l'année et en euros.
  const heating = { offer: "Offre Classique Gaz", min_kwh: 6000, max_kwh: 300000, subscription_ttc: 29.96, subscription_period: "mois", kwh_price_ttc: 15.4, kwh_unit: "c€/kWh", price_type: "indexé" };
  const read = validateGasOffer(heating, "Ohm Energie", "https://ohm-energie.com", OHM);
  assert.deepEqual([read?.sub_year, read?.kwh_price], [359.52, 0.154]);
});

test("Grille mixte : la partie électricité est laissée de côté", () => {
  const power = Array.from({ length: 40 }, (_, i) => `Électricité ${i + 3} kVA abonnement 15,4${i % 10} € prix du kWh 0,19${10 + i}`);
  const text = trimGasText([...power, "Offre Gaz : abonnement et prix du kWh", "Zone 1   30,07   0,1644"].join("\n"));
  assert.ok(text.includes("0,1644"));
  assert.ok(!text.includes("0,1910"));
});
