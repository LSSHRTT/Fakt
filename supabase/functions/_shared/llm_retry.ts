// Nouvelles tentatives automatiques des appels à l'IA de lecture des factures.
// Les offres gratuites (ex. Groq) limitent le débit par minute : un refus 429
// ou une panne passagère (5xx, réseau) ne doit pas remonter au client. On
// attend puis on relance, dans une enveloppe de temps bornée pour rester sous
// la limite d'exécution des Edge Functions.
// Logique pure (aucune dépendance Deno) : testée avec `node --test`.

/** Erreur HTTP d'un moteur d'IA, avec le délai conseillé par le serveur. */
export class LlmHttpError extends Error {
  readonly status: number;
  readonly retryAfterMs: number | null;
  constructor(status: number, body: string, retryAfterMs: number | null = null) {
    super(`LLM HTTP ${status}: ${body.slice(0, 500)}`);
    this.name = "LlmHttpError";
    this.status = status;
    this.retryAfterMs = retryAfterMs;
  }
}

/** Refus passager : trop de requêtes, surcharge ou panne du fournisseur. */
export function isTransient(err: unknown): boolean {
  if (err instanceof LlmHttpError) {
    return err.status === 408 || err.status === 409 || err.status === 429 || err.status >= 500;
  }
  // fetch lève un TypeError en cas de coupure réseau / DNS.
  return err instanceof TypeError;
}

/**
 * Délai conseillé par l'en-tête `retry-after` (secondes ou date HTTP),
 * ou par `x-ratelimit-reset-tokens` / `-requests` (ex. "7.66s", "2m59.5s", "450ms").
 */
export function parseRetryAfter(headers: { get(name: string): string | null }, now = Date.now()): number | null {
  const ra = headers.get("retry-after");
  if (ra) {
    const secs = Number(ra);
    if (Number.isFinite(secs) && secs >= 0) return Math.round(secs * 1000);
    const date = Date.parse(ra);
    if (!Number.isNaN(date)) return Math.max(0, date - now);
  }
  const resets = [headers.get("x-ratelimit-reset-tokens"), headers.get("x-ratelimit-reset-requests")]
    .map(parseDuration).filter((v): v is number => v !== null);
  return resets.length ? Math.max(...resets) : null;
}

function parseDuration(v: string | null): number | null {
  if (!v) return null;
  const re = /(\d+(?:\.\d+)?)(ms|h|m|s)/g;
  let total = 0, found = false;
  for (const [, n, unit] of v.matchAll(re)) {
    found = true;
    total += Number(n) * (unit === "ms" ? 1 : unit === "s" ? 1000 : unit === "m" ? 60_000 : 3_600_000);
  }
  return found ? Math.round(total) : null;
}

export interface RetryOptions {
  /** Nombre total d'essais (le premier compris). */
  attempts?: number;
  /** Attente de base, doublée à chaque essai (sans en-tête du serveur). */
  baseDelayMs?: number;
  /** Plafond d'une attente unique. */
  maxDelayMs?: number;
  /** Temps total d'attente cumulé autorisé. */
  budgetMs?: number;
  sleep?: (ms: number) => Promise<void>;
  random?: () => number;
  onRetry?: (attempt: number, delayMs: number, err: unknown) => void;
}

/** Exécute `op` en relançant les échecs passagers ; relance l'erreur sinon. */
export async function withRetry<T>(op: () => Promise<T>, opts: RetryOptions = {}): Promise<T> {
  const {
    attempts = 5,
    baseDelayMs = 2_000,
    maxDelayMs = 30_000,
    budgetMs = 60_000,
    sleep = (ms) => new Promise((r) => setTimeout(r, ms)),
    random = Math.random,
    onRetry,
  } = opts;
  let waited = 0;
  for (let attempt = 1; ; attempt++) {
    try {
      return await op();
    } catch (err) {
      if (attempt >= attempts || !isTransient(err)) throw err;
      const hinted = err instanceof LlmHttpError ? err.retryAfterMs : null;
      const backoff = baseDelayMs * 2 ** (attempt - 1);
      // Petit aléa : deux scans refusés ensemble ne repartent pas ensemble.
      const jitter = Math.round(random() * 500);
      const delay = Math.min(maxDelayMs, (hinted ?? backoff) + jitter);
      if (waited + delay > budgetMs) throw err;
      onRetry?.(attempt, delay, err);
      await sleep(delay);
      waited += delay;
    }
  }
}

/** Retire un éventuel raisonnement `<think>…</think>` (modèles Qwen, DeepSeek…). */
export function stripReasoning(text: string): string {
  return text.replace(/<think>[\s\S]*?<\/think>/gi, "").replace(/^[\s\S]*?<\/think>/i, "").trim();
}

/** Clés configurées : OPENAI_API_KEY puis OPENAI_API_KEY_2, _3… (vides ignorées). */
export function collectKeys(get: (name: string) => string | undefined, base = "OPENAI_API_KEY", max = 10): string[] {
  const keys: string[] = [];
  for (let i = 1; i <= max; i++) {
    const v = get(i === 1 ? base : `${base}_${i}`)?.trim();
    if (v && !keys.includes(v)) keys.push(v);
  }
  return keys;
}

/**
 * Bascule entre plusieurs clés : une clé refusée pour limite atteinte (429)
 * est mise de côté jusqu'à la fin du délai annoncé, et on essaie aussitôt la
 * suivante. Si toutes sont limitées, l'erreur remonte avec le plus petit délai
 * (withRetry attend alors avant de relancer).
 * L'état « clé en pause » vit le temps de l'instance de la fonction.
 */
export class KeyRing {
  private readonly pausedUntil = new Map<string, number>();
  private readonly keys: string[];
  private readonly now: () => number;
  constructor(keys: string[], now: () => number = Date.now) {
    this.keys = keys;
    this.now = now;
  }

  get size(): number {
    return this.keys.length;
  }

  async run<T>(op: (key: string) => Promise<T>): Promise<T> {
    if (!this.keys.length) throw new Error("Aucune clé d'IA configurée");
    const t = this.now();
    // Clés disponibles d'abord, dans l'ordre ; les clés en pause en dernier recours.
    const ready = this.keys.filter((k) => (this.pausedUntil.get(k) ?? 0) <= t);
    const order = ready.length ? ready : [...this.keys].sort((a, b) => (this.pausedUntil.get(a) ?? 0) - (this.pausedUntil.get(b) ?? 0));
    let last: LlmHttpError | null = null;
    for (const key of order) {
      try {
        const out = await op(key);
        this.pausedUntil.delete(key);
        return out;
      } catch (err) {
        if (!(err instanceof LlmHttpError) || err.status !== 429) throw err;
        this.pausedUntil.set(key, this.now() + (err.retryAfterMs ?? 60_000));
        if (!last || (err.retryAfterMs ?? Infinity) < (last.retryAfterMs ?? Infinity)) last = err;
      }
    }
    throw last!;
  }
}
