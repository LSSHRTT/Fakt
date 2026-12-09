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
