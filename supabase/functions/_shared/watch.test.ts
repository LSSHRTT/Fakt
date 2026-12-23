import assert from "node:assert/strict";
import { test } from "node:test";
import { cents } from "./quotes.ts";
import { readFacts } from "./facts.ts";
import { buildVerdict } from "./verdict.ts";
import { categoryLabel, streakReminderMonth, watchOffer } from "./watch.ts";

const NOW = Date.parse("2026-12-20T08:00:00Z");
const NOTHING = { baseline: null, alert: null };

const offer = (provider: string, price: number, go: number | null, extra: Record<string, unknown> = {}) => ({
  provider, name: `${provider} ${go ?? "illimité"}`, monthly_price: price, promo_months: null,
  price_after_promo: null, data_go: go, network: null, commitment_months: null, url: `https://${provider.toLowerCase()}.fr`,
  checked_at: "2026-12-19T05:00:00Z", ...extra,
}) as never;
const mobile = (extra: Record<string, unknown>) =>
  ({ category: "telecom_mobile", data_set_by_user: true, data_go: 100, subscription_monthly: 15, ...extra });

test("mobile : pose le repère sans alerte", () => {
  assert.deepEqual(watchOffer(mobile({}), [offer("A", 9.99, 130)], [], NOW), { baseline: 9.99, alert: null });
});

test("mobile : alerte si une offre passe sous le repère", () => {
  const w = watchOffer(mobile({ best_offer_monthly: 9.99 }), [offer("A", 9.99, 130), offer("B", 7.99, 150)], [], NOW);
  assert.deepEqual(w, { baseline: 7.99, alert: { provider: "B", offer: "B 150", monthly: 7.99, savingsYear: 84, url: "https://b.fr" } });
});

test("mobile : rien si la baisse est minime ou le volume insuffisant", () => {
  const bill = mobile({ best_offer_monthly: 9.99 });
  assert.deepEqual(watchOffer(bill, [offer("A", 9.49, 130)], [], NOW), NOTHING);
  assert.deepEqual(watchOffer(bill, [offer("A", 5, 50)], [], NOW), NOTHING);
});

test("mobile : illimité comparé seulement à l'illimité, volume inconnu jamais supposé", () => {
  const bill = mobile({ data_unlimited: true, subscription_monthly: 20, best_offer_monthly: 15 });
  assert.equal(watchOffer(bill, [offer("A", 5, 500)], [], NOW).alert, null);
  assert.equal(watchOffer(bill, [offer("B", 12, null)], [], NOW).alert?.provider, "B");
  assert.deepEqual(watchOffer(mobile({ data_set_by_user: false, data_go: 3 }), [offer("A", 5, 500)], [], NOW), NOTHING);
});

test("moins de 3 € d'écart par mois : l'app dit « Bien placé », pas d'alerte, repère à jour", () => {
  const w = watchOffer(mobile({ subscription_monthly: 10, best_offer_monthly: 9 }), [offer("A", 7.5, 130)], [], NOW);
  assert.deepEqual(w, { baseline: 7.5, alert: null });
});

test("offre réservée ou contrat déjà souscrit : jamais une alerte", () => {
  const bill = mobile({ plan_name: "B 150", provider_raw_name: "B", best_offer_monthly: 12 });
  const offers = [offer("A", 3, 130, { name: "Forfait 130 Go réservé aux clients box" }), offer("B", 4, 150), offer("C", 11.5, 130)];
  assert.deepEqual(watchOffer(bill, offers, [], NOW), NOTHING);
});

test("encore engagé : le repère suit, l'alerte attend la fin de l'engagement", () => {
  const bill = mobile({ best_offer_monthly: 9.99, engagement_end_date: "2027-05-31" });
  assert.deepEqual(watchOffer(bill, [offer("B", 7.99, 150)], [], NOW), { baseline: 7.99, alert: null });
  assert.equal(watchOffer({ ...bill, engagement_end_date: "2026-11-30" }, [offer("B", 7.99, 150)], [], NOW).alert?.provider, "B");
});

test("lecture douteuse : rien tant que la personne n'a pas vérifié", () => {
  const bill = mobile({ best_offer_monthly: 9.99, raw_extraction: { scan: { conflicts: ["amount_ttc"] } } });
  assert.deepEqual(watchOffer(bill, [offer("B", 7.99, 150)], [], NOW), NOTHING);
  assert.equal(watchOffer({ ...bill, user_facts: { confirmed: ["amount_ttc"] } }, [offer("B", 7.99, 150)], [], NOW).alert?.provider, "B");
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

const boxOffer = (provider: string, price: number, tech: string, extra: Record<string, unknown> = {}) =>
  offer(provider, price, null, { name: `${provider} box`, tech, speed_mbps: 1000, tv: false, setup_fee: null, ...extra });
const box = (extra: Record<string, unknown>) =>
  ({ category: "telecom_internet", plan_name: "Box Fibre sans TV", subscription_monthly: 40, best_offer_monthly: 25, ...extra });

test("box : même technologie, alerte si une box passe sous le repère", () => {
  const w = watchOffer(box({}), [boxOffer("A", 25, "fibre"), boxOffer("B", 20, "fibre"), boxOffer("C", 10, "adsl")], [], NOW);
  assert.equal(w.alert?.provider, "B");
  assert.equal(w.alert?.savingsYear, 240);
  assert.equal(w.baseline, 20);
});

test("box : frais de mise en service comptés, technologie inconnue ignorée", () => {
  // 20 €/mois + 60 € de frais = 25 €/mois la 1re année : pas mieux que le repère.
  assert.equal(watchOffer(box({}), [boxOffer("B", 20, "fibre", { setup_fee: 60 })], [], NOW).alert, null);
  assert.deepEqual(watchOffer(box({ plan_name: "Bbox sans TV" }), [boxOffer("B", 10, "fibre")], [], NOW), NOTHING);
});

test("box avec TV, lue, reconnue dans le relevé ou donnée par la personne : comparée aux box avec TV", () => {
  const offers = [boxOffer("A", 15, "fibre"), boxOffer("B", 20, "fibre", { tv: true })];
  const own = boxOffer("Orange", 45, "fibre", { name: "Livebox Classic", tv: true });
  for (const bill of [
    box({ plan_name: "Box Fibre avec TV" }),
    box({ plan_name: "Livebox Classic Fibre", provider_raw_name: "Orange" }),
    box({ plan_name: "Box Fibre", user_facts: { tv: true } }),
    box({ plan_name: "Box Fibre", raw_extraction: { contract: { tv_included: true } } }),
  ]) assert.equal(watchOffer(bill, [...offers, own], [], NOW).alert?.provider, "B", bill.plan_name);
  assert.equal(watchOffer(box({ plan_name: "Box Fibre", user_facts: { tv: false } }), offers, [], NOW).alert?.provider, "A");
});

test("box : TV inconnue, seule une box avec TV convient à coup sûr", () => {
  const bill = box({ plan_name: "Box Fibre" });
  assert.deepEqual(watchOffer(bill, [boxOffer("A", 15, "fibre")], [], NOW), NOTHING);
  assert.equal(watchOffer(bill, [boxOffer("A", 15, "fibre"), boxOffer("B", 20, "fibre", { tv: true })], [], NOW).alert?.provider, "B");
});

test("box : 4G ou 5G donnée par la personne ; « je ne sais pas » ne déclenche jamais d'alerte", () => {
  const offers = [boxOffer("A", 12, "fibre"), boxOffer("B", 20, "5g"), boxOffer("C", 15, "adsl")];
  const bill = box({ plan_name: "Box sans TV" });
  assert.equal(watchOffer({ ...bill, user_facts: { box_tech: "4g5g" } }, offers, [], NOW).alert?.provider, "B");
  assert.deepEqual(watchOffer({ ...bill, user_facts: { box_tech: "unknown" } }, offers, [], NOW), { baseline: 12, alert: null });
});

const elecRow = (provider: string, sub: number, kwh: number, kva = 6) => ({
  provider, offer: `${provider} fixe`, kva, option: "base", green: false, green_pct: null,
  sub_month: sub, kwh_base: kwh, kwh_hp: null, kwh_hc: null,
  trv_sub_month: null, trv_kwh_base: null, trv_kwh_hp: null, trv_kwh_hc: null, surveyed_on: "2026-12-01",
}) as never;
const power = (extra: Record<string, unknown>) => ({
  category: "electricite", period_start: "2026-11-01", period_end: "2026-12-01", energy_kwh: 375, total_amount_incl_tax: 120, best_offer_monthly: 90, ...extra,
});

test("électricité : coût annuel à la consommation réelle, même puissance", () => {
  // 375 kWh sur 30 jours ≈ 4 563 kWh/an ; facture 120 € sur 30 jours ≈ 121,67 €/mois.
  const bill = power({ raw_extraction: { contract: { power_kva: 6, option_type: "base" } } });
  const w = watchOffer(bill, [], [elecRow("EDF", 15, 0.2), elecRow("OCTOPUS ENERGY", 12, 0.18), elecRow("CHEAP", 1, 0.01, 9)], NOW);
  assert.equal(w.alert?.provider, "Octopus Energy");
  assert.ok(w.baseline != null && w.baseline < 90 && w.baseline > 75);
});

test("électricité : sans période, consommation ou puissance, aucune supposition ; une réponse suffit", () => {
  const rows = [elecRow("EDF", 15, 0.2)], contract = { raw_extraction: { contract: { power_kva: 6, option_type: "base" } } };
  assert.deepEqual(watchOffer(power({ ...contract, period_start: null, period_end: null }), [], rows, NOW), NOTHING);
  assert.deepEqual(watchOffer(power({ ...contract, energy_kwh: null }), [], rows, NOW), NOTHING);
  assert.deepEqual(watchOffer(power({}), [], rows, NOW), NOTHING);
  const nine = [elecRow("EDF", 15, 0.2), elecRow("OCTOPUS ENERGY", 14, 0.18, 9)];
  const w = watchOffer(power({ user_facts: { power_kva: 9, option: "base" } }), [], nine, NOW);
  assert.equal(w.alert?.provider, "Octopus Energy");
  assert.equal(watchOffer(power({ user_facts: { power_kva: "unknown", option: "base" } }), [], rows, NOW).alert, null, "puissance supposée");
});

test("le repère posé par le verdict ne déclenche aucune alerte sur les mêmes prix", () => {
  const market = [offer("A", 9.99, 130), offer("B", 7.99, 150)];
  const boxes = [boxOffer("A", 15, "fibre", { promo_months: 6, price_after_promo: 30, setup_fee: 19 }), boxOffer("B", 20, "fibre", { tv: true })];
  const rows = [elecRow("EDF", 15, 0.2), elecRow("OCTOPUS ENERGY", 12, 0.18)];
  for (const bill of [mobile({}), box({}), box({ plan_name: "Box Fibre avec TV" }), power({ user_facts: { power_kva: 6, option: "base" } })] as Record<string, unknown>[]) {
    const src = { data: 100, persons: null, market: bill.category === "telecom_mobile" ? market : boxes, energy: rows, gas: [], gasFixed: null, reference: null, insurers: [] };
    const shown = buildVerdict(bill as never, readFacts(bill.user_facts), src, NOW);
    assert.equal(shown.status, "overpaying");
    const stored = { ...bill, best_offer_monthly: cents(shown.lowest! / 12) };
    assert.deepEqual(watchOffer(stored, src.market, rows, NOW), NOTHING);
  }
});
