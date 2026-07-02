// Logique PURE d'interprétation des réponses de vérification de reçu des stores
// (Apple App Store `verifyReceipt` et Google Play Developer API). Aucune I/O :
// les appels réseau (fetch, signature OAuth) restent dans validate-purchase/
// index.ts ; ici on ne fait QUE décider si un reçu est valide et lire son
// expiration réelle. → testable en isolation (voir store_verify.test.ts).
//
// Objectif sécurité : ne JAMAIS accorder Premium sur un reçu forgé. On exige un
// statut store valide ET une date d'expiration future. L'expiration réelle
// remonte ensuite dans l'entitlement (à préférer à l'échéance nominale).

export interface StoreVerification {
  /** Reçu authentique ET abonnement actif (expiration future). */
  valid: boolean;
  /** Expiration réelle renvoyée par le store (ms epoch), si connue. */
  expiresAtMs: number | null;
  /** Raison lisible d'un refus (log/diagnostic). */
  reason?: string;
  /** Apple statut 21007 : reçu sandbox envoyé en prod → réessayer en sandbox. */
  needsSandboxRetry?: boolean;
}

/**
 * Interprète la réponse d'Apple `verifyReceipt`.
 * - status 0 : reçu valide → on cherche la plus grande `expires_date_ms` parmi
 *   les entrées `latest_receipt_info` correspondant au produit acheté.
 * - status 21007 : reçu de sandbox reçu en prod → signaler le réessai sandbox.
 * - tout autre status : reçu invalide.
 */
export function interpretAppleReceipt(
  resp: unknown,
  productId: string,
  nowMs: number,
): StoreVerification {
  if (typeof resp !== "object" || resp === null) {
    return { valid: false, expiresAtMs: null, reason: "réponse Apple vide" };
  }
  const r = resp as Record<string, unknown>;
  const status = typeof r.status === "number" ? r.status : -1;

  if (status === 21007) {
    return { valid: false, expiresAtMs: null, reason: "reçu sandbox", needsSandboxRetry: true };
  }
  if (status !== 0) {
    return { valid: false, expiresAtMs: null, reason: `statut Apple ${status}` };
  }

  const infos = Array.isArray(r.latest_receipt_info) ? r.latest_receipt_info : [];
  let maxExp = 0;
  for (const item of infos) {
    if (typeof item !== "object" || item === null) continue;
    const e = item as Record<string, unknown>;
    // Ne considérer que le produit acheté (si l'info produit est présente).
    if (typeof e.product_id === "string" && e.product_id !== productId) continue;
    const ms = Number(e.expires_date_ms);
    if (Number.isFinite(ms) && ms > maxExp) maxExp = ms;
  }

  if (maxExp === 0) {
    return { valid: false, expiresAtMs: null, reason: "aucune info d'abonnement pour ce produit" };
  }
  if (maxExp <= nowMs) {
    return { valid: false, expiresAtMs: maxExp, reason: "abonnement expiré" };
  }
  return { valid: true, expiresAtMs: maxExp };
}

/**
 * Interprète la réponse de Google `purchases.subscriptions.get`.
 * - `expiryTimeMillis` : expiration réelle.
 * - `paymentState` : 0 en attente, 1 reçu, 2 essai gratuit, 3 différé. On
 *   n'accepte que 1 ou 2 (paiement effectif ou essai). Absent → non payé
 *   (abonnement expiré/annulé côté Google).
 * - présence d'un objet `error` → échec API.
 */
export function interpretGoogleSubscription(
  resp: unknown,
  nowMs: number,
): StoreVerification {
  if (typeof resp !== "object" || resp === null) {
    return { valid: false, expiresAtMs: null, reason: "réponse Google vide" };
  }
  const r = resp as Record<string, unknown>;
  if ("error" in r && r.error != null) {
    return { valid: false, expiresAtMs: null, reason: "erreur API Google Play" };
  }

  const exp = Number(r.expiryTimeMillis);
  if (!Number.isFinite(exp)) {
    return { valid: false, expiresAtMs: null, reason: "expiryTimeMillis absent" };
  }

  const paymentState = r.paymentState;
  if (paymentState !== undefined && paymentState !== 1 && paymentState !== 2) {
    return { valid: false, expiresAtMs: exp, reason: `paiement non confirmé (état ${String(paymentState)})` };
  }
  if (exp <= nowMs) {
    return { valid: false, expiresAtMs: exp, reason: "abonnement expiré" };
  }
  return { valid: true, expiresAtMs: exp };
}
