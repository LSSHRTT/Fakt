// Tests de la logique pure d'interprétation des reçus store (Apple/Google).
// Exécuter : node --experimental-strip-types --test store_verify.test.ts
import { strict as assert } from "node:assert";
import { test } from "node:test";
import {
  interpretAppleReceipt,
  interpretGoogleSubscription,
} from "./store_verify.ts";

const NOW = Date.parse("2026-07-01T12:00:00Z");
const FUTURE = NOW + 30 * 24 * 3600 * 1000; // +30 j
const PAST = NOW - 24 * 3600 * 1000; // -1 j
const PRODUCT = "myfakt_premium_monthly";

// --- Apple ---------------------------------------------------------------

test("Apple: reçu valide, abonnement futur -> valid + expiration réelle", () => {
  const resp = {
    status: 0,
    latest_receipt_info: [
      { product_id: PRODUCT, expires_date_ms: String(PAST) }, // ancienne période
      { product_id: PRODUCT, expires_date_ms: String(FUTURE) }, // la plus récente
    ],
  };
  const r = interpretAppleReceipt(resp, PRODUCT, NOW);
  assert.equal(r.valid, true);
  assert.equal(r.expiresAtMs, FUTURE);
});

test("Apple: status 21007 -> réessai sandbox demandé, non valide", () => {
  const r = interpretAppleReceipt({ status: 21007 }, PRODUCT, NOW);
  assert.equal(r.valid, false);
  assert.equal(r.needsSandboxRetry, true);
});

test("Apple: status non nul -> invalide", () => {
  const r = interpretAppleReceipt({ status: 21003 }, PRODUCT, NOW);
  assert.equal(r.valid, false);
  assert.ok(r.reason?.includes("21003"));
});

test("Apple: abonnement expiré -> invalide mais renvoie l'expiration", () => {
  const resp = { status: 0, latest_receipt_info: [{ product_id: PRODUCT, expires_date_ms: String(PAST) }] };
  const r = interpretAppleReceipt(resp, PRODUCT, NOW);
  assert.equal(r.valid, false);
  assert.equal(r.expiresAtMs, PAST);
});

test("Apple: ignore les entrées d'un autre produit", () => {
  const resp = {
    status: 0,
    latest_receipt_info: [{ product_id: "autre_produit", expires_date_ms: String(FUTURE) }],
  };
  const r = interpretAppleReceipt(resp, PRODUCT, NOW);
  assert.equal(r.valid, false);
  assert.equal(r.expiresAtMs, null);
});

test("Apple: réponse vide/non-objet -> invalide", () => {
  assert.equal(interpretAppleReceipt(null, PRODUCT, NOW).valid, false);
  assert.equal(interpretAppleReceipt("x", PRODUCT, NOW).valid, false);
});

// --- Google --------------------------------------------------------------

test("Google: paiement reçu + expiration future -> valide", () => {
  const r = interpretGoogleSubscription(
    { paymentState: 1, expiryTimeMillis: String(FUTURE) },
    NOW,
  );
  assert.equal(r.valid, true);
  assert.equal(r.expiresAtMs, FUTURE);
});

test("Google: essai gratuit (state 2) accepté", () => {
  const r = interpretGoogleSubscription({ paymentState: 2, expiryTimeMillis: String(FUTURE) }, NOW);
  assert.equal(r.valid, true);
});

test("Google: paiement en attente (state 0) -> invalide", () => {
  const r = interpretGoogleSubscription({ paymentState: 0, expiryTimeMillis: String(FUTURE) }, NOW);
  assert.equal(r.valid, false);
});

test("Google: expiration passée -> invalide", () => {
  const r = interpretGoogleSubscription({ paymentState: 1, expiryTimeMillis: String(PAST) }, NOW);
  assert.equal(r.valid, false);
  assert.equal(r.expiresAtMs, PAST);
});

test("Google: expiryTimeMillis absent -> invalide", () => {
  const r = interpretGoogleSubscription({ paymentState: 1 }, NOW);
  assert.equal(r.valid, false);
});

test("Google: objet error -> invalide", () => {
  const r = interpretGoogleSubscription({ error: { code: 401 } }, NOW);
  assert.equal(r.valid, false);
  assert.ok(r.reason?.includes("Google"));
});
