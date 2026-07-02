// Logique PURE de la facturation Premium (aucune I/O réseau) → testable en
// isolation (voir entitlement.test.ts). Importée par functions/validate-purchase.
//
// Principe : le client (app) transmet un achat vérifié par le store
// (in_app_purchase). Le webhook identifie l'utilisateur via son JWT (jamais via
// le body) puis applique l'entitlement calculé ici en base sous service_role.
// La VÉRIFICATION cryptographique du reçu auprès d'Apple/Google reste une étape
// d'I/O (à brancher côté index.ts) ; ce module ne décide QUE de l'entitlement.

/** Identifiants produit déclarés dans App Store Connect / Play Console. */
export const PRODUCT_MONTHLY = "myfakt_premium_monthly";
// Le suffixe « 2 » est définitif : l'ID d'origine a été supprimé dans App Store
// Connect et un ID supprimé est irréutilisable chez Apple — ne pas le retirer.
export const PRODUCT_YEARLY = "myfakt_premium_yearly2";

export const KNOWN_PRODUCTS = [PRODUCT_MONTHLY, PRODUCT_YEARLY] as const;
export type KnownProduct = (typeof KNOWN_PRODUCTS)[number];

export type Plan = "month" | "year";
export type Platform = "ios" | "android";

/** Produit connu (abonnement Premium reconnu) ? */
export function isKnownProduct(productId: string | null | undefined): productId is KnownProduct {
  return productId === PRODUCT_MONTHLY || productId === PRODUCT_YEARLY;
}

/** Plan (période) associé à un produit. */
export function planForProduct(productId: string): Plan | null {
  if (productId === PRODUCT_MONTHLY) return "month";
  if (productId === PRODUCT_YEARLY) return "year";
  return null;
}

export interface PurchaseRequest {
  platform: Platform;
  productId: KnownProduct;
  /** Reçu Apple (base64) ou jeton d'achat Google — vérifié en amont côté store. */
  token: string;
}

/** Corps de requête accepté (échoue proprement si mal formé). */
export function parsePurchaseRequest(body: unknown): PurchaseRequest | { error: string } {
  if (typeof body !== "object" || body === null) return { error: "corps invalide" };
  const b = body as Record<string, unknown>;

  const platform = b.platform;
  if (platform !== "ios" && platform !== "android") return { error: "plateforme invalide" };

  const productId = b.productId ?? b.product_id;
  if (typeof productId !== "string" || !isKnownProduct(productId)) {
    return { error: "produit inconnu" };
  }

  const token = b.token ?? b.receipt ?? b.purchaseToken;
  if (typeof token !== "string" || token.trim().length === 0) {
    return { error: "reçu/jeton manquant" };
  }

  return { platform, productId, token: token.trim() };
}

export interface Entitlement {
  is_premium: boolean;
  premium_since: string; // ISO
  premium_expires_at: string; // ISO
  premium_product_id: KnownProduct;
  premium_platform: Platform;
  plan: Plan;
}

/** Ajoute des mois à une date en gérant les débordements de fin de mois. */
export function addMonths(date: Date, months: number): Date {
  const d = new Date(date.getTime());
  const targetMonth = d.getUTCMonth() + months;
  const day = d.getUTCDate();
  d.setUTCDate(1);
  d.setUTCMonth(targetMonth);
  // Dernier jour du mois cible si le jour d'origine n'existe pas (ex. 31 → 30).
  const lastDay = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 0)).getUTCDate();
  d.setUTCDate(Math.min(day, lastDay));
  return d;
}

/**
 * Entitlement déduit du produit et de la date d'achat.
 *
 * `storeExpiresAtMs` : expiration RÉELLE renvoyée par le store (Apple/Google)
 * après vérification du reçu — à préférer quand elle est connue (gère les
 * essais, renouvellements, remboursements). À défaut, on retombe sur une
 * échéance nominale (mensuel = +1 mois, annuel = +1 an) comme repli sûr.
 */
export function entitlementFor(
  req: PurchaseRequest,
  now: Date = new Date(),
  storeExpiresAtMs?: number | null,
): Entitlement {
  const plan = planForProduct(req.productId)!; // produit déjà validé
  const nominal = plan === "year" ? addMonths(now, 12) : addMonths(now, 1);
  const useStore = typeof storeExpiresAtMs === "number" &&
    Number.isFinite(storeExpiresAtMs) &&
    storeExpiresAtMs > now.getTime();
  const expires = useStore ? new Date(storeExpiresAtMs as number) : nominal;
  return {
    is_premium: true,
    premium_since: now.toISOString(),
    premium_expires_at: expires.toISOString(),
    premium_product_id: req.productId,
    premium_platform: req.platform,
    plan,
  };
}

/** Un entitlement est-il actif à l'instant `now` ? (expiration dépassée → non) */
export function isActive(expiresAtIso: string | null | undefined, now: Date = new Date()): boolean {
  if (!expiresAtIso) return false;
  const exp = new Date(expiresAtIso).getTime();
  return Number.isFinite(exp) && exp > now.getTime();
}
