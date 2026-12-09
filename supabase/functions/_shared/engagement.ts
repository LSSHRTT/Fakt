// Rappels d'engagement : logique PURE (aucune I/O), testée dans engagement.test.ts.
//
// Deux rythmes, décidés par le statut Premium :
//   • Gratuit + accord commercial : relances vendeuses vers Premium, au plus
//     une par jour du lundi au vendredi (5 par semaine), pause le week-end.
//   • Gratuit sans accord commercial : seulement un rappel de scan utilitaire,
//     au plus 1 par semaine, après 7 jours sans scan. Aucune mention de Premium.
//   • Premium : un rappel discret, après 30 jours sans scan, au plus tous les
//     14 jours. Jamais de relance commerciale.
// Les rappels partent vers 18 h, heure locale, et expirent au bout de 6 h pour
// ne jamais arriver en pleine nuit. Aucun montant n'est inventé : la relance
// chiffrée n'utilise que les économies réellement estimées sur ses factures.

import { localMinuteOfDay } from "./smart_alerts.ts";

export type EngagementType = "premium_nudge" | "scan_reminder";

export interface EngagementUser {
  userId: string;
  isPremium: boolean;
  signedUpAt: string;
  lastScanAt: string | null;
  marketingOptIn: boolean;
  scanRemindersEnabled: boolean;
  timezone: string;
  /** Rappels d'engagement déjà générés (14 derniers jours suffisent). */
  recent: { type: EngagementType; at: string }[];
  /** Nombre total de relances Premium déjà générées (rotation des messages). */
  nudgeCount: number;
  /** Plus grosse économie annuelle réellement estimée sur ses factures, en euros. */
  bestAnnualSaving: number | null;
}

export interface EngagementCandidate {
  user_id: string;
  type: EngagementType;
  idempotency_key: string;
  title: string;
  body: string;
  deep_link: "/scan" | "/premium";
  refs: Record<string, unknown>;
  payload: Record<string, unknown>;
  expires_at: string;
}

export const ENGAGEMENT_RULES = {
  sendHour: 18,
  firstAfterHours: 24,
  expiresAfterHours: 6,
  // minGapHours < 24 : la tâche horaire peut passer quelques minutes plus tôt
  // que la veille. Fenêtre de 6,5 jours pour ne pas compter le lundi précédent.
  free: { maxPerWeek: 5, minGapHours: 20, windowDays: 6.5, weekdaysOnly: true },
  freeReminder: { inactiveDays: 7, minGapDays: 7 },
  premium: { inactiveDays: 30, minGapDays: 14 },
  /** En dessous, un montant n'est pas assez parlant pour être mis en avant. */
  minSavingToShow: 20,
} as const;

const DAY = 86_400_000;

/** Relances Premium, envoyées à tour de rôle. Ton vendeur, sans promesse chiffrée inventée. */
export const PREMIUM_NUDGES: ReadonlyArray<{ title: string; body: string; deep_link: "/scan" | "/premium" }> = [
  {
    title: "Ta facture d'énergie a peut-être augmenté",
    body: "Les prix bougent souvent. Scanne ta dernière facture : MyFakt te dit en quelques secondes si tu paies trop.",
    deep_link: "/scan",
  },
  {
    title: "Premium surveille tes prix à ta place",
    body: "Scans illimités et alerte dès qu'un tarif augmente. Arrête de payer trop sans le savoir.",
    deep_link: "/premium",
  },
  {
    title: "Un contrat jamais comparé coûte souvent plus cher",
    body: "Box, mobile, énergie, assurance : vérifie les tiens en quelques secondes avec MyFakt Premium.",
    deep_link: "/premium",
  },
  {
    title: "Une minute pour vérifier tes contrats ?",
    body: "Scanne une facture : MyFakt la compare aux prix du marché et te dit quoi faire.",
    deep_link: "/scan",
  },
  {
    title: "Passe en Premium, scanne sans limite",
    body: "Toutes tes factures analysées, les hausses repérées, tes lettres de résiliation prêtes.",
    deep_link: "/premium",
  },
  {
    title: "Ton fournisseur compte sur ton oubli",
    body: "Les hausses passent souvent inaperçues. MyFakt Premium les repère pour toi, facture après facture.",
    deep_link: "/premium",
  },
  {
    title: "Ta box te coûte peut-être trop cher",
    body: "Les offres changent tous les mois. Scanne ta facture internet et vois si tu peux payer moins.",
    deep_link: "/scan",
  },
  {
    title: "Essaie Premium gratuitement",
    body: "Une semaine offerte pour voir combien MyFakt peut te faire économiser.",
    deep_link: "/premium",
  },
  {
    title: "Ton forfait mobile est-il encore au bon prix ?",
    body: "Scanne ta dernière facture : MyFakt compare avec les offres du moment en quelques secondes.",
    deep_link: "/scan",
  },
  {
    title: "Laisse MyFakt surveiller tes contrats",
    body: "Hausses de prix, fins d'engagement, lettres de résiliation prêtes : tout est dans Premium.",
    deep_link: "/premium",
  },
];

export const FREE_SCAN_REMINDER = {
  title: "Pense à scanner ta dernière facture",
  body: "MyFakt vérifie en quelques secondes si tu paies le bon prix.",
  deep_link: "/scan" as const,
};

export const PREMIUM_SCAN_REMINDER = {
  title: "Une nouvelle facture à vérifier ?",
  body: "Ça fait un moment : scanne ta dernière facture pour vérifier que ton prix n'a pas bougé.",
  deep_link: "/scan" as const,
};

function time(value: string | null | undefined): number | null {
  if (!value) return null;
  const t = new Date(value).getTime();
  return Number.isNaN(t) ? null : t;
}

/** Date locale AAAA-MM-JJ, pour une clé d'idempotence d'un rappel par jour au plus. */
export function localDate(now: Date, timezone: string): string {
  try {
    return new Intl.DateTimeFormat("en-CA", {
      timeZone: timezone,
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).format(now);
  } catch {
    return now.toISOString().slice(0, 10);
  }
}

function formatEuros(amount: number): string {
  return `${Math.floor(amount).toLocaleString("fr-FR").replace(/ | /g, " ")} €`;
}

/** Jour de la semaine local : 0 = dimanche … 6 = samedi. */
export function localWeekday(now: Date, timezone: string): number {
  const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
  try {
    const name = new Intl.DateTimeFormat("en-US", { timeZone: timezone, weekday: "short" }).format(now);
    const index = days.indexOf(name);
    if (index >= 0) return index;
  } catch {
    // fuseau invalide : UTC
  }
  return now.getUTCDay();
}

/** Choisit au plus un rappel pour cet utilisateur maintenant, ou null. */
export function planEngagement(user: EngagementUser, now: Date): EngagementCandidate | null {
  const nowMs = now.getTime();
  if (Math.floor(localMinuteOfDay(now, user.timezone) / 60) !== ENGAGEMENT_RULES.sendHour) return null;

  const signedUp = time(user.signedUpAt);
  if (signedUp == null || nowMs - signedUp < ENGAGEMENT_RULES.firstAfterHours * 3_600_000) return null;

  const recent = user.recent
    .map((r) => ({ type: r.type, at: time(r.at) }))
    .filter((r): r is { type: EngagementType; at: number } => r.at != null && r.at <= nowMs);
  const last = recent.reduce<number | null>((max, r) => (max == null || r.at > max ? r.at : max), null);
  const daysSinceLast = last == null ? Infinity : (nowMs - last) / DAY;
  const lastActivity = time(user.lastScanAt) ?? signedUp;
  const daysInactive = (nowMs - lastActivity) / DAY;

  const base = {
    user_id: user.userId,
    idempotency_key: `engage:${localDate(now, user.timezone)}`,
    refs: {},
    expires_at: new Date(nowMs + ENGAGEMENT_RULES.expiresAfterHours * 3_600_000).toISOString(),
  };

  if (user.isPremium) {
    const rules = ENGAGEMENT_RULES.premium;
    if (!user.scanRemindersEnabled) return null;
    if (daysInactive < rules.inactiveDays || daysSinceLast < rules.minGapDays) return null;
    return {
      ...base,
      type: "scan_reminder",
      ...PREMIUM_SCAN_REMINDER,
      payload: { audience: "premium", days_inactive: Math.floor(daysInactive) },
    };
  }

  if (user.marketingOptIn) {
    const rules = ENGAGEMENT_RULES.free;
    const weekday = localWeekday(now, user.timezone);
    if (rules.weekdaysOnly && (weekday === 0 || weekday === 6)) return null;
    const inWindow = recent.filter((r) => nowMs - r.at < rules.windowDays * DAY).length;
    if (inWindow >= rules.maxPerWeek || daysSinceLast * 24 < rules.minGapHours) return null;
    const saving = user.bestAnnualSaving;
    // Une relance sur trois met en avant l'économie réelle quand elle existe.
    if (saving != null && saving >= ENGAGEMENT_RULES.minSavingToShow && user.nudgeCount % 3 === 0) {
      return {
        ...base,
        type: "premium_nudge",
        title: `Tu peux économiser jusqu'à ${formatEuros(saving)} par an`,
        body: "C'est ce que MyFakt a repéré sur tes factures. Premium t'aide à aller au bout.",
        deep_link: "/premium",
        payload: { audience: "free", variant: "real_saving", annual_saving: Math.floor(saving) },
      };
    }
    const nudge = PREMIUM_NUDGES[user.nudgeCount % PREMIUM_NUDGES.length];
    return {
      ...base,
      type: "premium_nudge",
      ...nudge,
      payload: { audience: "free", variant: user.nudgeCount % PREMIUM_NUDGES.length },
    };
  }

  const rules = ENGAGEMENT_RULES.freeReminder;
  if (!user.scanRemindersEnabled) return null;
  if (daysInactive < rules.inactiveDays || daysSinceLast < rules.minGapDays) return null;
  return {
    ...base,
    type: "scan_reminder",
    ...FREE_SCAN_REMINDER,
    payload: { audience: "free", days_inactive: Math.floor(daysInactive) },
  };
}
