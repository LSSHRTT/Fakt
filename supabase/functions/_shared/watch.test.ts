import assert from "node:assert/strict";
import { test } from "node:test";
import { categoryLabel, streakReminderMonth, watchMobile } from "./watch.ts";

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
