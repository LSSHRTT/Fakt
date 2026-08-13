import { strict as assert } from "node:assert";
import { test } from "node:test";
import {
  addDays,
  grantReferralPremium,
  isValidCodeFormat,
  normalizeCode,
  redeemBlockedReason,
  REFERRAL_REWARD_DAYS,
} from "./referral.ts";

test("normalizeCode : trim, espaces retirés, majuscules", () => {
  assert.equal(normalizeCode("  a1b2c3 "), "A1B2C3");
  assert.equal(normalizeCode("ab 12 cd"), "AB12CD");
  assert.equal(normalizeCode(123), "");
  assert.equal(normalizeCode(null), "");
});

test("isValidCodeFormat : 6 hex majuscules", () => {
  assert.equal(isValidCodeFormat("A1B2C3"), true);
  assert.equal(isValidCodeFormat("FFFFFF"), true);
  assert.equal(isValidCodeFormat("a1b2c3"), false); // doit être normalisé avant
  assert.equal(isValidCodeFormat("GHIJKL"), false); // non hex
  assert.equal(isValidCodeFormat("A1B2C"), false); // trop court
  assert.equal(isValidCodeFormat("A1B2C3D"), false); // trop long
});

test("redeemBlockedReason : OK -> null", () => {
  assert.equal(
    redeemBlockedReason({ code: "A1B2C3", referredId: "u2", referrerId: "u1", alreadyReferred: false }),
    null,
  );
});

test("redeemBlockedReason : garde-fous", () => {
  assert.equal(
    redeemBlockedReason({ code: "zzz", referredId: "u2", referrerId: "u1", alreadyReferred: false }),
    "invalid_code",
  );
  assert.equal(
    redeemBlockedReason({ code: "A1B2C3", referredId: "u2", referrerId: null, alreadyReferred: false }),
    "unknown_code",
  );
  assert.equal(
    redeemBlockedReason({ code: "A1B2C3", referredId: "u1", referrerId: "u1", alreadyReferred: false }),
    "self_referral",
  );
  assert.equal(
    redeemBlockedReason({ code: "A1B2C3", referredId: "u2", referrerId: "u1", alreadyReferred: true }),
    "already_referred",
  );
});

test("addDays ajoute exactement N jours", () => {
  assert.equal(addDays(new Date("2026-01-01T00:00:00Z"), 30).toISOString(), "2026-01-31T00:00:00.000Z");
});

test("grantReferralPremium : sans premium -> maintenant + 30 j", () => {
  const now = new Date("2026-06-01T00:00:00Z");
  const g = grantReferralPremium(null, now);
  assert.equal(g.is_premium, true);
  assert.equal(g.premium_expires_at, "2026-07-01T00:00:00.000Z");
  assert.equal(g.premium_product_id, "referral_bonus");
});

test("grantReferralPremium : prolonge un premium actif (jamais raccourcir)", () => {
  const now = new Date("2026-06-01T00:00:00Z");
  const g = grantReferralPremium("2026-08-01T00:00:00Z", now); // expire plus tard
  assert.equal(g.premium_expires_at, addDays(new Date("2026-08-01T00:00:00Z"), REFERRAL_REWARD_DAYS).toISOString());
});

test("grantReferralPremium : premium expiré -> repart de maintenant", () => {
  const now = new Date("2026-06-01T00:00:00Z");
  const g = grantReferralPremium("2026-01-01T00:00:00Z", now); // déjà expiré
  assert.equal(g.premium_expires_at, "2026-07-01T00:00:00.000Z");
});
