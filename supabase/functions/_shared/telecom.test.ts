import { test } from "node:test";
import assert from "node:assert/strict";
import { looksLikeBox, netMonthly, volumeFromPlanName } from "./telecom.ts";

test("netMonthly : remise abonné Freebox déduite", () => {
  const lines = [{ label: 'Abonnement "Forfait Free 5G+"', amount: 19.99 }, { label: "Remise abonné Freebox - Free Family", amount: -10 }];
  assert.equal(netMonthly(19.99, lines), 9.99);
  assert.equal(netMonthly(11.99, [{ label: "Forfait Sosh 40 Go", amount: 11.99 }]), 11.99);
  assert.equal(netMonthly(19.99, []), 19.99); // pas de ligne d'abonnement : on ne touche à rien
  assert.equal(netMonthly(null, lines), null);
  assert.equal(netMonthly(40, [{ label: "Remise permanente", amount: -20 }]), null);
  assert.equal(netMonthly(20, [{ label: "Forfait", amount: 20 }, { label: "Remise", amount: -20 }]), null);
  assert.equal(netMonthly(19.99, [{ label: "Forfait", amount: 19.99 }, { label: "Hors forfait", amount: -3 }]), 19.99);
});

test("les avantages ponctuels ne changent pas le prix récurrent, une promo limitée suspend le calcul", () => {
  const plan = { label: "Abonnement", amount: 25 };
  for (const label of ["Geste commercial", "Remise ponctuelle", "Remise sur la carte SIM"]) {
    assert.equal(netMonthly(25, [plan, { label, amount: -10 }]), 25);
  }
  for (const label of ["Réduction pendant six mois", "Avantage 12 mois", "Promo", "Remise jusqu’au 01/01"]) {
    assert.equal(netMonthly(25, [plan, { label, amount: -10 }]), null);
  }
  assert.equal(netMonthly(25, [plan, { label: "Remise abonné", amount: 10 }]), null);
  assert.equal(netMonthly(25, [plan, { label: "Remise abonné", amount: -10 }]), 15);
});

test("volumeFromPlanName", () => {
  assert.equal(volumeFromPlanName("Forfait Sosh 40 Go"), 40);
  assert.equal(volumeFromPlanName("Forfait 350Go 5G"), 350);
  assert.equal(volumeFromPlanName("Forfait Free 5G+"), null);
  assert.equal(volumeFromPlanName(null), null);
});

test("looksLikeBox : Freebox oui, remise Freebox sur facture mobile non", () => {
  assert.ok(looksLikeBox(["Freebox Pop"]));
  assert.ok(looksLikeBox(["Abonnement fibre", null]));
  assert.ok(looksLikeBox(["Livebox Up"]));
  assert.equal(looksLikeBox(["Forfait Free 5G+", "Remise abonné Freebox - Free Family"]), false);
  assert.equal(looksLikeBox(["Forfait Sosh 40 Go"]), false);
});
