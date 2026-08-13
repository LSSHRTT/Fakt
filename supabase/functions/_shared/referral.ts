// Logique PURE du parrainage (aucune I/O) → testable (referral.test.ts).
// Importée par functions/redeem-referral.

/** Récompense par défaut (jours de Premium offerts de chaque côté). */
export const REFERRAL_REWARD_DAYS = 30;

/** Normalise un code saisi : trim, sans espaces, majuscules. */
export function normalizeCode(input: unknown): string {
  if (typeof input !== "string") return "";
  return input.replace(/\s+/g, "").toUpperCase();
}

/** Format attendu : 6 caractères hexadécimaux majuscules (cf. gen_referral_code). */
export function isValidCodeFormat(code: string): boolean {
  return /^[0-9A-F]{6}$/.test(code);
}

export interface RedeemContext {
  /** Code (déjà normalisé) saisi par le filleul. */
  code: string;
  /** id du filleul (appelant, issu du JWT). */
  referredId: string;
  /** id du parrain trouvé pour ce code (null si aucun). */
  referrerId: string | null;
  /** Le filleul a-t-il déjà été parrainé (ligne referrals existante) ? */
  alreadyReferred: boolean;
}

export type RedeemError =
  | "invalid_code"
  | "unknown_code"
  | "self_referral"
  | "already_referred";

/** Décide si un parrainage peut être validé. Renvoie null si OK, sinon la raison. */
export function redeemBlockedReason(ctx: RedeemContext): RedeemError | null {
  if (!isValidCodeFormat(ctx.code)) return "invalid_code";
  if (ctx.referrerId == null) return "unknown_code";
  if (ctx.referrerId === ctx.referredId) return "self_referral";
  if (ctx.alreadyReferred) return "already_referred";
  return null;
}

/** Ajoute des jours à une date en gérant les fins de mois n'est pas nécessaire
 *  ici (jours simples). Ajout exact de N jours (ms). */
export function addDays(date: Date, days: number): Date {
  return new Date(date.getTime() + days * 86_400_000);
}

export interface PremiumGrant {
  is_premium: boolean;
  premium_since: string; // ISO
  premium_expires_at: string; // ISO
  premium_product_id: string;
  premium_platform: string;
}

/**
 * Calcule l'entitlement après une récompense de parrainage : on PROLONGE
 * l'abonnement existant (max(expiration actuelle, maintenant) + N jours) pour
 * ne jamais raccourcir un Premium déjà payé.
 */
export function grantReferralPremium(
  currentExpiryIso: string | null | undefined,
  now: Date = new Date(),
  days: number = REFERRAL_REWARD_DAYS,
): PremiumGrant {
  const current = currentExpiryIso ? new Date(currentExpiryIso) : null;
  const base = current && current.getTime() > now.getTime() ? current : now;
  return {
    is_premium: true,
    premium_since: now.toISOString(),
    premium_expires_at: addDays(base, days).toISOString(),
    premium_product_id: "referral_bonus",
    premium_platform: "referral",
  };
}
