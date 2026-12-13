import assert from "node:assert/strict";
import { test } from "node:test";
import { boxLineFromBill, categoryLabel, streakReminderMonth, watchBox, watchElectricity, watchMobile } from "./watch.ts";

const offer = (provider: string, price: number, go: number | null) => ({
  provider, name: `${provider} ${go ?? "illimité"}`, monthly_price: price, promo_months: null,
  price_after_promo: null, data_go: go, network: null, commitment_months: null, url: `https://${provider}.fr`, checked_at: null,
});

test("watchMobile : pose le repère sans alerte", () => {
  const w = watchMobile({ data_set_by_user: true, data_go: 100, subscription_monthly: 15 }, [offer("A", 9.99, 130)]);
  assert.equal(w.alert, null);
  assert.equal(w.baseline, 9.99);
});

test("watchMobile : alerte si une offre passe sous le repère", () => {
  const bill = { data_set_by_user: true, data_go: 100, subscription_monthly: 15, best_offer_monthly: 9.99 };
  const w = watchMobile(bill, [offer("A", 9.99, 130), offer("B", 7.99, 150)]);
  assert.equal(w.alert?.provider, "B");
  assert.equal(w.alert?.savingsYear, 84);
  assert.equal(w.baseline, 7.99);
});

test("watchMobile : rien si la baisse est minime ou le volume insuffisant", () => {
  const bill = { data_set_by_user: true, data_go: 100, subscription_monthly: 15, best_offer_monthly: 9.99 };
  assert.equal(watchMobile(bill, [offer("A", 9.49, 130)]).alert, null);
  assert.equal(watchMobile(bill, [offer("A", 5, 50)]).alert, null);
});

test("watchMobile : illimité comparé seulement à l'illimité", () => {
  const bill = { data_set_by_user: true, data_unlimited: true, subscription_monthly: 20, best_offer_monthly: 15 };
  assert.equal(watchMobile(bill, [offer("A", 5, 500)]).alert, null);
  assert.equal(watchMobile(bill, [offer("B", 12, null)]).alert?.provider, "B");
});

test("streakReminderMonth : le 25 à 19 h, sans scan du mois", () => {
  const now = new Date("2026-12-25T18:00:00Z"); // 19 h à Paris
  assert.equal(streakReminderMonth(now, ["2026-11-10T10:00:00Z"]), "2026-12");
  assert.equal(streakReminderMonth(now, ["2026-12-02T10:00:00Z"]), null);
  assert.equal(streakReminderMonth(now, []), null);
  assert.equal(streakReminderMonth(new Date("2026-12-20T18:00:00Z"), ["2026-11-10T10:00:00Z"]), null);
  assert.equal(streakReminderMonth(new Date("2026-12-25T10:00:00Z"), ["2026-11-10T10:00:00Z"]), null);
});

test("categoryLabel : libellés lisibles, repli sur « facture »", () => {
  assert.equal(categoryLabel("telecom_internet"), "box internet");
  assert.equal(categoryLabel("assurance_sante"), "mutuelle");
  assert.equal(categoryLabel("inconnue"), "facture");
});

const boxOffer = (provider: string, price: number, tech: string, extra: Record<string, unknown> = {}) => ({
  ...offer(provider, price, null), name: `${provider} box`, tech, speed_mbps: 1000, tv: false, setup_fee: null, ...extra,
}) as never;

test("boxLineFromBill : fibre, ADSL ou inconnu", () => {
  assert.equal(boxLineFromBill({ plan_name: "Freebox Pop Fibre" }), "fibre");
  assert.equal(boxLineFromBill({ plan_name: "Livebox", raw_extraction: { notes: "accès VDSL2" } }), "other");
  assert.equal(boxLineFromBill({ plan_name: "Bbox fit" }), null);
});

test("watchBox : même technologie, alerte si une box passe sous le repère", () => {
  const bill = { plan_name: "Box Fibre", subscription_monthly: 40, best_offer_monthly: 25 };
  const w = watchBox(bill, [boxOffer("A", 25, "fibre"), boxOffer("B", 20, "fibre"), boxOffer("C", 10, "adsl")]);
  assert.equal(w.alert?.provider, "B");
  assert.equal(w.alert?.savingsYear, 240);
  assert.equal(w.baseline, 20);
});

test("watchBox : frais de mise en service comptés, technologie inconnue ignorée", () => {
  const bill = { plan_name: "Box Fibre", subscription_monthly: 40, best_offer_monthly: 25 };
  // 20 €/mois + 60 € de frais = 25 €/mois la 1re année : pas mieux que le repère.
  assert.equal(watchBox(bill, [boxOffer("B", 20, "fibre", { setup_fee: 60 })]).alert, null);
  assert.deepEqual(watchBox({ plan_name: "Bbox", subscription_monthly: 40 }, [boxOffer("B", 10, "fibre")]), { baseline: null, alert: null });
});

const elecRow = (provider: string, sub: number, kwh: number, kva = 6) => ({
  provider, offer: `${provider} fixe`, kva, option: "base", green: false, green_pct: null,
  sub_month: sub, kwh_base: kwh, kwh_hp: null, kwh_hc: null,
  trv_sub_month: null, trv_kwh_base: null, trv_kwh_hp: null, trv_kwh_hc: null, surveyed_on: "2026-12-01",
}) as never;

test("watchElectricity : coût annuel à la consommation réelle, même puissance", () => {
  // 375 kWh sur 30 jours ≈ 4 563 kWh/an ; facture 120 € sur 30 jours ≈ 121,67 €/mois.
  const bill = {
    period_start: "2026-11-01", period_end: "2026-12-01", energy_kwh: 375, total_amount_incl_tax: 120,
    raw_extraction: { contract: { power_kva: 6, option_type: "base" } }, best_offer_monthly: 90,
  };
  const w = watchElectricity(bill, [elecRow("EDF", 15, 0.2), elecRow("OCTOPUS ENERGY", 12, 0.18), elecRow("CHEAP", 1, 0.01, 9)]);
  assert.equal(w.alert?.provider, "Octopus Energy");
  assert.ok(w.baseline != null && w.baseline < 90 && w.baseline > 75);
});

test("watchElectricity : sans période ni consommation, aucune supposition", () => {
  const rows = [elecRow("EDF", 15, 0.2)];
  assert.deepEqual(watchElectricity({ energy_kwh: 375, total_amount_incl_tax: 120 }, rows), { baseline: null, alert: null });
  assert.deepEqual(watchElectricity({ period_start: "2026-11-01", period_end: "2026-12-01" }, rows), { baseline: null, alert: null });
});
