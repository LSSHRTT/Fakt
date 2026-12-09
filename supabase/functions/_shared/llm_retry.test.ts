// Tests des nouvelles tentatives automatiques de lecture des factures.
// Exécuter : node --test  (depuis supabase/functions)
import { strict as assert } from "node:assert";
import { test } from "node:test";
import { collectKeys, isTransient, KeyRing, LlmHttpError, parseRetryAfter, stripReasoning, withRetry } from "./llm_retry.ts";

const headers = (h: Record<string, string>) => ({ get: (n: string) => h[n.toLowerCase()] ?? null });
const noJitter = () => 0;

function recorder() {
  const waits: number[] = [];
  return { waits, sleep: (ms: number) => { waits.push(ms); return Promise.resolve(); } };
}

test("isTransient : 429, 5xx et coupure réseau sont relancés, pas 400/401", () => {
  assert.equal(isTransient(new LlmHttpError(429, "")), true);
  assert.equal(isTransient(new LlmHttpError(503, "")), true);
  assert.equal(isTransient(new TypeError("fetch failed")), true);
  assert.equal(isTransient(new LlmHttpError(400, "")), false);
  assert.equal(isTransient(new LlmHttpError(401, "")), false);
  assert.equal(isTransient(new Error("JSON invalide")), false);
});

test("parseRetryAfter lit retry-after (secondes ou date) et les en-têtes Groq", () => {
  assert.equal(parseRetryAfter(headers({ "retry-after": "7" })), 7000);
  assert.equal(parseRetryAfter(headers({ "retry-after": "Thu, 01 Jan 2026 00:00:10 GMT" }), Date.parse("2026-01-01T00:00:00Z")), 10_000);
  assert.equal(parseRetryAfter(headers({ "x-ratelimit-reset-tokens": "7.66s" })), 7660);
  assert.equal(parseRetryAfter(headers({ "x-ratelimit-reset-tokens": "1m2.5s", "x-ratelimit-reset-requests": "450ms" })), 62_500);
  assert.equal(parseRetryAfter(headers({})), null);
});

test("withRetry relance un 429 en suivant le délai du serveur, sans rien remonter", async () => {
  const { waits, sleep } = recorder();
  let calls = 0;
  const out = await withRetry(async () => {
    calls++;
    if (calls < 3) throw new LlmHttpError(429, "rate limit", 4000);
    return "facture";
  }, { sleep, random: noJitter });
  assert.equal(out, "facture");
  assert.equal(calls, 3);
  assert.deepEqual(waits, [4000, 4000]);
});

test("withRetry : attente exponentielle sans en-tête, plafonnée", async () => {
  const { waits, sleep } = recorder();
  await assert.rejects(
    withRetry(() => Promise.reject(new LlmHttpError(500, "")), { attempts: 4, baseDelayMs: 1000, maxDelayMs: 3000, sleep, random: noJitter }),
    (e) => e instanceof LlmHttpError && e.status === 500,
  );
  assert.deepEqual(waits, [1000, 2000, 3000]);
});

test("withRetry n'insiste pas sur une erreur définitive", async () => {
  const { waits, sleep } = recorder();
  let calls = 0;
  await assert.rejects(withRetry(() => { calls++; return Promise.reject(new LlmHttpError(401, "clé invalide")); }, { sleep }));
  assert.equal(calls, 1);
  assert.deepEqual(waits, []);
});

test("withRetry respecte l'enveloppe de temps totale", async () => {
  const { waits, sleep } = recorder();
  await assert.rejects(
    withRetry(() => Promise.reject(new LlmHttpError(429, "", 30_000)), { attempts: 10, budgetMs: 70_000, sleep, random: noJitter }),
  );
  assert.deepEqual(waits, [30_000, 30_000]);
});

test("stripReasoning retire le raisonnement avant le JSON", () => {
  assert.equal(stripReasoning('<think>je lis {la} facture</think>\n{"a":1}'), '{"a":1}');
  assert.equal(stripReasoning('raisonnement sans balise ouvrante</think>{"a":1}'), '{"a":1}');
  assert.equal(stripReasoning('{"a":1}'), '{"a":1}');
});

test("collectKeys lit OPENAI_API_KEY puis _2, _3, sans vides ni doublons", () => {
  const env: Record<string, string> = { OPENAI_API_KEY: "a", OPENAI_API_KEY_2: " b ", OPENAI_API_KEY_3: "", OPENAI_API_KEY_4: "a", OPENAI_API_KEY_5: "c" };
  assert.deepEqual(collectKeys((n) => env[n]), ["a", "b", "c"]);
  assert.deepEqual(collectKeys(() => undefined), []);
});

test("KeyRing passe à la clé suivante dès qu'une clé est limitée (429)", async () => {
  const ring = new KeyRing(["k1", "k2", "k3"], () => 0);
  const seen: string[] = [];
  const out = await ring.run(async (k) => {
    seen.push(k);
    if (k !== "k3") throw new LlmHttpError(429, "limite du jour", 3_600_000);
    return `ok:${k}`;
  });
  assert.equal(out, "ok:k3");
  assert.deepEqual(seen, ["k1", "k2", "k3"]);
});

test("KeyRing saute les clés en pause tant que leur délai court", async () => {
  let now = 0;
  const ring = new KeyRing(["k1", "k2"], () => now);
  await ring.run(async (k) => { if (k === "k1") throw new LlmHttpError(429, "", 10_000); return k; });
  const seen: string[] = [];
  now = 5_000;
  await ring.run(async (k) => { seen.push(k); return k; });
  assert.deepEqual(seen, ["k2"]);
  now = 11_000; // k1 de nouveau disponible, reprise dans l'ordre
  seen.length = 0;
  await ring.run(async (k) => { seen.push(k); return k; });
  assert.deepEqual(seen, ["k1"]);
});

test("KeyRing : toutes limitées → l'erreur au plus petit délai remonte", async () => {
  const ring = new KeyRing(["k1", "k2"], () => 0);
  await assert.rejects(
    ring.run(async (k) => { throw new LlmHttpError(429, "", k === "k1" ? 30_000 : 8_000); }),
    (e) => e instanceof LlmHttpError && e.retryAfterMs === 8_000,
  );
});

test("KeyRing ne bascule pas sur une autre erreur (clé invalide, panne)", async () => {
  const ring = new KeyRing(["k1", "k2"], () => 0);
  const seen: string[] = [];
  await assert.rejects(ring.run(async (k) => { seen.push(k); throw new LlmHttpError(401, "clé invalide"); }));
  assert.deepEqual(seen, ["k1"]);
});
