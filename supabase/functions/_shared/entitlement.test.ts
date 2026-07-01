// Tests de la logique pure de facturation Premium.
// Exécuter : node --experimental-strip-types --test entitlement.test.ts
import { strict as assert } from "node:assert";
import { test } from "node:test";
import {
  addMonths,
  entitlementFor,
  isActive,
  isKnownProduct,
  parsePurchaseRequest,
  planForProduct,
  PRODUCT_MONTHLY,
  PRODUCT_YEARLY,
} from "./entitlement.ts";

test("isKnownProduct reconnaît les deux abonnements et rejette le reste", () => {
  assert.equal(isKnownProduct(PRODUCT_MONTHLY), true);
  assert.equal(isKnownProduct(PRODUCT_YEARLY), true);
  assert.equal(isKnownProduct("autre"), false);
  assert.equal(isKnownProduct(null), false);
  assert.equal(isKnownProduct(undefined), false);
});

test("planForProduct mappe produit -> période", () => {
  assert.equal(planForProduct(PRODUCT_MONTHLY), "month");
  assert.equal(planForProduct(PRODUCT_YEARLY), "year");
  assert.equal(planForProduct("inconnu"), null);
});

test("parsePurchaseRequest accepte un corps valide (alias de champs tolérés)", () => {
  assert.deepEqual(
    parsePurchaseRequest({ platform: "ios", productId: PRODUCT_YEARLY, token: "  rcpt  " }),
    { platform: "ios", productId: PRODUCT_YEARLY, token: "rcpt" },
  );
  // Alias product_id / purchaseToken (Android).
  assert.deepEqual(
    parsePurchaseRequest({ platform: "android", product_id: PRODUCT_MONTHLY, purchaseToken: "tok" }),
    { platform: "android", productId: PRODUCT_MONTHLY, token: "tok" },
  );
});

test("parsePurchaseRequest rejette les corps mal formés", () => {
  assert.ok("error" in parsePurchaseRequest(null));
  assert.ok("error" in parsePurchaseRequest("x"));
  assert.ok("error" in parsePurchaseRequest({ platform: "windows", productId: PRODUCT_MONTHLY, token: "t" }));
  assert.ok("error" in parsePurchaseRequest({ platform: "ios", productId: "hack_premium", token: "t" }));
  assert.ok("error" in parsePurchaseRequest({ platform: "ios", productId: PRODUCT_MONTHLY }));
  assert.ok("error" in parsePurchaseRequest({ platform: "ios", productId: PRODUCT_MONTHLY, token: "   " }));
});

test("addMonths gère le débordement de fin de mois (31 janv +1 -> 28/29 févr)", () => {
  assert.equal(addMonths(new Date("2026-01-31T00:00:00Z"), 1).toISOString(), "2026-02-28T00:00:00.000Z");
  assert.equal(addMonths(new Date("2026-01-15T00:00:00Z"), 12).toISOString(), "2027-01-15T00:00:00.000Z");
});

test("entitlementFor mensuel -> premium 1 mois", () => {
  const now = new Date("2026-03-10T12:00:00Z");
  const e = entitlementFor({ platform: "ios", productId: PRODUCT_MONTHLY, token: "t" }, now);
  assert.equal(e.is_premium, true);
  assert.equal(e.plan, "month");
  assert.equal(e.premium_since, now.toISOString());
  assert.equal(e.premium_expires_at, "2026-04-10T12:00:00.000Z");
  assert.equal(e.premium_platform, "ios");
  assert.equal(e.premium_product_id, PRODUCT_MONTHLY);
});

test("entitlementFor annuel -> premium 12 mois", () => {
  const now = new Date("2026-03-10T12:00:00Z");
  const e = entitlementFor({ platform: "android", productId: PRODUCT_YEARLY, token: "t" }, now);
  assert.equal(e.plan, "year");
  assert.equal(e.premium_expires_at, "2027-03-10T12:00:00.000Z");
});

test("isActive vrai avant expiration, faux après / si absent", () => {
  const now = new Date("2026-03-10T00:00:00Z");
  assert.equal(isActive("2026-03-11T00:00:00Z", now), true);
  assert.equal(isActive("2026-03-09T00:00:00Z", now), false);
  assert.equal(isActive(null, now), false);
  assert.equal(isActive(undefined, now), false);
  assert.equal(isActive("pas une date", now), false);
});
