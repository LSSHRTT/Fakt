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

// ───── Box ─────
import { boxReasons, electricityToOffer, nearestKva, providerDisplay, regulatedAnnualOf, searchBox, searchElectricity, type EnergyOfferRow } from "./search.ts";
import { boxMonthlyFirstYear, validateBoxOffer } from "./offers.ts";

const box = (provider: string, price: number, tech: string, speed: number | null, extra: Partial<MarketOffer> = {}): MarketOffer => ({
  ...off(provider, price, null), name: `${provider} box`, tech: tech as MarketOffer["tech"], speed_mbps: speed, tv: false, setup_fee: null, ...extra,
});

test("box : fibre seulement, TV demandée, une par opérateur, la moins chère d'abord", () => {
  const all = [
    box("A", 30, "fibre", 1000), box("A", 25, "fibre", 500, { tv: true }), box("B", 20, "adsl", 20),
    box("C", 22, "fibre", 2000, { tv: true }), box("D", 15, "fibre", 1000, { tv: true, promo_months: 12, price_after_promo: 35 }),
  ];
  const r = searchBox(all, "fibre", "price", true, null);
  assert.deepEqual(r.map((o) => o.provider), ["D", "C", "A"]);
  assert.equal(searchBox(all, "other", "price", null, null).map((o) => o.provider).join(), "B");
});

test("box : frais de mise en service comptés ; priorité débit ; malus qualité-prix pour l'ADSL", () => {
  assert.equal(boxMonthlyFirstYear(box("A", 20, "fibre", 1000, { setup_fee: 48 })), 24);
  const all = [box("A", 25, "fibre", 8000), box("B", 22, "fibre", 1000), box("C", 20, "adsl", 15)];
  assert.equal(searchBox(all, "unknown", "speed", null, null)[0].provider, "A");
  assert.equal(searchBox(all, "unknown", "value", null, null)[0].provider, "B");
  assert.equal(searchBox(all, "unknown", "price", null, null)[0].provider, "C");
  assert.ok(boxReasons(all[0], "speed").some((r) => r.includes("8 Gb/s")));
});

test("box : prix et frais vérifiés sur la page, technologie obligatoire", () => {
  const page = "Freebox Pop\n29,99 €/mois pendant 1 an puis 39,99 €\nFibre jusqu'à 5 Gbit/s\nFrais de mise en service 49 €";
  const o = validateBoxOffer({ name: "Freebox Pop", monthly_price: 29.99, promo_months: 12, price_after_promo: 39.99, tech: "fibre", speed: 5, speed_unit: "Gb/s", setup_fee: 49, tv_included: true }, "Free", "https://free.fr", page)!;
  assert.equal(o.speed_mbps, 5000);
  assert.equal(o.setup_fee, 49);
  assert.equal(validateBoxOffer({ name: "X", monthly_price: 19.99, tech: "fibre" }, "Free", "u", page), null); // prix absent
  assert.equal(validateBoxOffer({ name: "Freebox Pop", monthly_price: 29.99, tech: "?" }, "Free", "u", page), null);
  assert.equal(validateBoxOffer({ name: "Freebox Pop", monthly_price: 29.99, tech: "fibre", requires_other_subscription: true }, "Free", "u", page), null);
});

// ───── Électricité ─────
const eo = (provider: string, sub: number, base: number, extra: Partial<EnergyOfferRow> = {}): EnergyOfferRow => ({
  provider, offer: `${provider} offre`, kva: 6, option: "base", green: false, green_pct: null, sub_month: sub,
  kwh_base: base, kwh_hp: null, kwh_hc: null, trv_sub_month: 15.65, trv_kwh_base: 0.2001, trv_kwh_hp: null, trv_kwh_hc: null,
  surveyed_on: "2026-12-11", ...extra,
});

test("électricité : coût annuel abonnement compris, une offre par fournisseur, verte au besoin", () => {
  const rows = [eo("EDF", 15.65, 0.2001), eo("ALPIQ", 15, 0.19), eo("ALPIQ", 15, 0.18, { offer: "moins chère" }), eo("Enercoop", 16, 0.21, { green: true })];
  const r = searchElectricity(rows, 4000, false);
  assert.equal(r[0].row.offer, "moins chère");
  assert.equal(r[0].annual, 12 * 15 + 4000 * 0.18);
  assert.equal(r.length, 3);
  assert.deepEqual(searchElectricity(rows, 4000, true).map((x) => x.row.provider), ["Enercoop"]);
  assert.equal(regulatedAnnualOf(rows[0], 4000), Math.round(12 * 15.65 + 4000 * 0.2001));
});

test("électricité : heures creuses à 40 %, puissance la plus proche, nom et site", () => {
  const r = eo("GAZ DE BORDEAUX", 16, 0, { option: "hp_hc", kwh_base: null, kwh_hp: 0.22, kwh_hc: 0.16 });
  assert.equal(searchElectricity([r], 1000, false)[0].annual, Math.round(192 + 1000 * (0.22 * 0.6 + 0.16 * 0.4)));
  assert.equal(nearestKva(7), 6);
  assert.equal(nearestKva(null), 6);
  assert.equal(providerDisplay("GAZ DE BORDEAUX"), "Gaz de Bordeaux");
  assert.equal(providerDisplay("EDF"), "EDF");
  assert.equal(electricityToOffer({ row: r, annual: 400 }, 0).url, "https://www.gazdebordeaux.fr");
});

test("box : un débit non écrit sur la page n'est pas pénalisé", () => {
  const all = [box("A", 25, "fibre", null), box("B", 24, "fibre", 200)];
  assert.equal(searchBox(all, "fibre", "value", null, null)[0].provider, "A");
});

test("box : une offre groupée avec un forfait mobile est écartée", () => {
  const page = "Livebox Lite + 130Go 5G+ 49,98 €";
  assert.equal(validateBoxOffer({ name: "Livebox Lite + 130Go 5G+", monthly_price: 49.98, tech: "fibre" }, "Orange", "u", page), null);
});

import { onlyBest } from "./search.ts";
test("une seule offre : la meilleure, mise en avant", () => {
  const r = onlyBest([{ name: "A", url: "a", label: null, monthly_price: 10, highlight: false }, { name: "B", url: "b", label: null, monthly_price: 12, highlight: false }]);
  assert.equal(r.offers.length, 1);
  assert.equal(r.offers[0].name, "A");
  assert.equal(r.offers[0].highlight, true);
  assert.equal(r.limited, false);
});

import { pickInsurer, ONLINE_INSURERS } from "./search.ts";
test("assurance : un seul assureur conseillé, en ligne d'abord", () => {
  const o = (name: string) => ({ name, url: `https://${name}.fr`, label: null, monthly_price: null, highlight: false });
  assert.equal(pickInsurer([o("AXA"), o("Leocare")], ONLINE_INSURERS.auto)!.name, "Leocare");
  assert.equal(pickInsurer([o("AXA"), o("MAIF")], ONLINE_INSURERS.auto)!.name, "AXA");
  assert.equal(pickInsurer([], ONLINE_INSURERS.auto), null);
});

import { searchGas } from "./search.ts";
test("gaz : tranche qui contient la consommation, abonnement compris, le moins cher par fournisseur", () => {
  const g = (provider: string, min: number, max: number | null, sub: number, kwh: number) =>
    ({ provider, offer: `${provider} fixe`, min_kwh: min, max_kwh: max, sub_year: sub, kwh_price: kwh, price_type: "fixe", url: "u" });
  const rows = [g("A", 0, 4000, 150, 0.19), g("A", 4000, 30000, 360, 0.16), g("B", 4000, null, 300, 0.17), g("C", 0, 4000, 100, 0.15)];
  const r = searchGas(rows, 10000);
  assert.deepEqual(r.map((x) => x.row.provider), ["A", "B"]);
  assert.equal(r[0].annual, 1960);
  assert.equal(searchGas(rows, 2000)[0].row.provider, "C");
});

import { decimalAppears, validateGasOffer } from "./offers.ts";
test("gaz : prix vérifiés dans la grille (euros ou centimes), abonnement ramené à l'année", () => {
  const t = "Abonnement (€ / mois)  9,40  12,70  21,00  30,07\nZone 1  0,14278  0,19133  0,11635  0,15961\nZone 1 11,17 15,40";
  assert.ok(decimalAppears(0.19133, t));
  assert.ok(!decimalAppears(0.1913, t));
  const o = validateGasOffer({ offer: "Gaz fixe", min_kwh: 0, max_kwh: 4000, subscription_ttc: 12.7, subscription_period: "mois", kwh_price_ttc: 0.19133, price_type: "fixe" }, "Octopus", "u", t)!;
  assert.equal(o.sub_year, 152.4);
  assert.equal(validateGasOffer({ offer: "Classique", subscription_ttc: 30.07, kwh_price_ttc: 15.4, kwh_unit: "c€/kWh" }, "Ohm", "u", t)!.kwh_price, 0.154);
  assert.equal(validateGasOffer({ offer: "X", subscription_ttc: 12.7, kwh_price_ttc: 0.2222 }, "Z", "u", t), null);
});

import { isSpecialEnergyOffer } from "./search.ts";

test("électricité : offres réservées (voiture, solaire) ou à horaires spéciaux jamais comparées", () => {
  for (const name of ["DRIVE PACK", "OFFRE VÉHICULE ELECTRIQUE : OCTOPUS GO FIXE DÉCEMBRE 2026",
    "OFFRE VÉHICULE ÉLECTRIQUE : INTELLIGENT OCTOPUS FIXE - DÉCEMBRE 26", "OFFRE VOITURE ÉLECTRIQUE",
    "VERT ÉLECTRIQUE AUTO", "ELEC'CAR 1 AN AVEC OPTION ELEC'CAR+ GRATUITE", "PARTICULIER AVEC CENTRALE PHOTOVOLTAÏQUE",
    "OFFRE MYLIGHT150 AVEC OPTION MYSMARTBATTERY", "ZEN WEEK-END PLUS", "OHM WEEK END", "TEMPO", "OCTOSAISONS",
    "ZEN ESTIVAL", "FLEXIBILITE - 2 SAISONS + JOUR DE POINTE", "FLEXIBILITE - NUIT & WEEK-END"]) {
    assert.ok(isSpecialEnergyOffer(name), name);
  }
  for (const name of ["NOVAFLEX ELEC", "ZEN ONLINE", "ZEN FIXE 3 ANS", "VERT ÉLECTRIQUE", "VERT ÉLECTRIQUE RÉGIONAL",
    "TARIF BLEU - RÉGLEMENTÉ (PARTICULIERS)", "ECO-FIXE DÉCEMBRE 2026", "OFFRE HEURES ECO ELECTRICITÉ",
    "FLEXIBILITE - HEURES CREUSES", "MON OFFRE ELEC VERTE DIRECT PRODUCTEUR -FIXE 3 ANS", "ESSENTIELLE - SMB PARTICULIER"]) {
    assert.equal(isSpecialEnergyOffer(name), false, name);
  }
  const rows = [eo("Solaire", 5, 0.1, { offer: "PARTICULIER AVEC CENTRALE PHOTOVOLTAÏQUE" }), eo("EDF", 15, 0.2)];
  assert.deepEqual(searchElectricity(rows, 4000, false).map((x) => x.row.provider), ["EDF"]);
});
