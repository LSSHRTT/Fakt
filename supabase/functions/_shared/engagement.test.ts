// Tests des rappels d'engagement (logique pure).
// Exécuter : node --experimental-strip-types --test engagement.test.ts
import { strict as assert } from "node:assert";
import { test } from "node:test";
import {
  ENGAGEMENT_RULES,
  type EngagementUser,
  FREE_SCAN_REMINDER,
  localDate,
  planEngagement,
  PREMIUM_NUDGES,
  PREMIUM_SCAN_REMINDER,
} from "./engagement.ts";
import { DEFAULT_NOTIFICATION_PREFERENCES, preferenceAllows } from "./smart_alerts.ts";

// 18:20 à Paris en hiver (UTC+1) = 17:20 UTC.
const NOW = new Date("2026-12-10T17:20:00Z");
const daysAgo = (n: number) => new Date(NOW.getTime() - n * 86_400_000).toISOString();

function user(overrides: Partial<EngagementUser> = {}): EngagementUser {
  return {
    userId: "u1",
    isPremium: false,
    signedUpAt: daysAgo(30),
    lastScanAt: daysAgo(10),
    marketingOptIn: true,
    scanRemindersEnabled: true,
    timezone: "Europe/Paris",
    recent: [],
    nudgeCount: 1,
    bestAnnualSaving: null,
    ...overrides,
  };
}

test("rien en dehors de 18 h, heure locale", () => {
  assert.equal(planEngagement(user(), new Date("2026-12-10T09:20:00Z")), null);
  assert.equal(planEngagement(user({ timezone: "UTC" }), NOW), null); // 17 h en UTC
  assert.ok(planEngagement(user({ timezone: "UTC" }), new Date("2026-12-10T18:05:00Z")));
});

test("rien pendant les 24 premières heures après l'inscription", () => {
  assert.equal(planEngagement(user({ signedUpAt: daysAgo(0.5) }), NOW), null);
});

test("gratuit avec accord : relance Premium, à tour de rôle", () => {
  const first = planEngagement(user({ nudgeCount: 1 }), NOW);
  assert.equal(first?.type, "premium_nudge");
  assert.equal(first?.title, PREMIUM_NUDGES[1].title);
  assert.equal(first?.deep_link, PREMIUM_NUDGES[1].deep_link);
  assert.equal(first?.idempotency_key, "engage:2026-12-10");
  const next = planEngagement(user({ nudgeCount: 2 }), NOW);
  assert.equal(next?.title, PREMIUM_NUDGES[2].title);
});

test("gratuit avec accord : une par jour en semaine, 5 par semaine, pause le week-end", () => {
  // NOW = jeudi 10 déc. 2026. La veille à la même heure : nouvelle relance permise.
  assert.ok(planEngagement(user({ recent: [{ type: "premium_nudge", at: daysAgo(1) }] }), NOW));
  // Une relance quelques minutes plus tôt que la veille ne bloque pas.
  assert.ok(planEngagement(user({ recent: [{ type: "premium_nudge", at: daysAgo(0.98) }] }), NOW));
  // Déjà une aujourd'hui : rien.
  assert.equal(planEngagement(user({ recent: [{ type: "premium_nudge", at: daysAgo(0.2) }] }), NOW), null);
  // 5 déjà envoyées dans la semaine glissante : rien.
  const five = [1, 2, 3, 6, 6.2].map((d) => ({ type: "premium_nudge" as const, at: daysAgo(d) }));
  assert.equal(planEngagement(user({ recent: five }), NOW), null);
  // Lundi suivant : la relance du lundi précédent (7 jours) ne compte plus.
  const monday = new Date("2026-12-14T17:20:00Z");
  const lastWeek = [7, 6, 5, 4, 3].map((d) => ({
    type: "premium_nudge" as const,
    at: new Date(monday.getTime() - d * 86_400_000).toISOString(),
  }));
  assert.ok(planEngagement(user({ recent: lastWeek }), monday));
  // Samedi et dimanche : jamais de relance commerciale.
  assert.equal(planEngagement(user(), new Date("2026-12-12T17:20:00Z")), null);
  assert.equal(planEngagement(user(), new Date("2026-12-13T17:20:00Z")), null);
});

test("10 messages différents : pas de répétition sur deux semaines", () => {
  assert.equal(PREMIUM_NUDGES.length, 10);
  assert.equal(new Set(PREMIUM_NUDGES.map((n) => n.title)).size, 10);
});

test("relance chiffrée seulement avec une économie réelle", () => {
  const withSaving = planEngagement(user({ nudgeCount: 3, bestAnnualSaving: 186.4 }), NOW);
  assert.equal(withSaving?.title, "Tu peux économiser jusqu'à 186 € par an");
  assert.equal(withSaving?.payload.annual_saving, 186);
  // Trop petit pour être mis en avant : message générique.
  const small = planEngagement(user({ nudgeCount: 3, bestAnnualSaving: 8 }), NOW);
  assert.equal(small?.title, PREMIUM_NUDGES[3].title);
  // Pas d'économie connue : jamais de montant.
  for (let n = 0; n < 10; n++) {
    const c = planEngagement(user({ nudgeCount: n }), NOW);
    assert.ok(c && !/€/.test(c.title + c.body), `pas de montant inventé (relance ${n})`);
  }
});

test("gratuit sans accord : seulement un rappel de scan, sans Premium", () => {
  const c = planEngagement(user({ marketingOptIn: false, lastScanAt: daysAgo(8) }), NOW);
  assert.equal(c?.type, "scan_reminder");
  assert.equal(c?.title, FREE_SCAN_REMINDER.title);
  assert.ok(!/premium/i.test(c!.title + c!.body));
  assert.equal(planEngagement(user({ marketingOptIn: false, lastScanAt: daysAgo(3) }), NOW), null);
  assert.equal(
    planEngagement(user({ marketingOptIn: false, lastScanAt: daysAgo(20), recent: [{ type: "scan_reminder", at: daysAgo(5) }] }), NOW),
    null,
  );
  assert.equal(planEngagement(user({ marketingOptIn: false, scanRemindersEnabled: false, lastScanAt: daysAgo(30) }), NOW), null);
});

test("Premium : jamais de relance commerciale, un rappel discret après 30 jours", () => {
  const recentScan = planEngagement(user({ isPremium: true, lastScanAt: daysAgo(10) }), NOW);
  assert.equal(recentScan, null);
  const c = planEngagement(user({ isPremium: true, lastScanAt: daysAgo(31) }), NOW);
  assert.equal(c?.type, "scan_reminder");
  assert.equal(c?.title, PREMIUM_SCAN_REMINDER.title);
  assert.equal(
    planEngagement(user({ isPremium: true, lastScanAt: daysAgo(60), recent: [{ type: "scan_reminder", at: daysAgo(10) }] }), NOW),
    null,
  );
  assert.ok(planEngagement(user({ isPremium: true, lastScanAt: daysAgo(60), recent: [{ type: "scan_reminder", at: daysAgo(15) }] }), NOW));
  assert.equal(planEngagement(user({ isPremium: true, scanRemindersEnabled: false, lastScanAt: daysAgo(60) }), NOW), null);
});

test("jamais scanné : l'inactivité compte depuis l'inscription", () => {
  const c = planEngagement(user({ isPremium: true, lastScanAt: null, signedUpAt: daysAgo(40) }), NOW);
  assert.equal(c?.type, "scan_reminder");
});

test("les rappels expirent au bout de 6 h", () => {
  const c = planEngagement(user(), NOW)!;
  const hours = (new Date(c.expires_at).getTime() - NOW.getTime()) / 3_600_000;
  assert.equal(hours, ENGAGEMENT_RULES.expiresAfterHours);
});

test("localDate suit le fuseau", () => {
  assert.equal(localDate(new Date("2026-12-10T23:30:00Z"), "Europe/Paris"), "2026-12-11");
  assert.equal(localDate(new Date("2026-12-10T23:30:00Z"), "UTC"), "2026-12-10");
});

test("envoi : relance Premium seulement avec accord commercial", () => {
  const prefs = { ...DEFAULT_NOTIFICATION_PREFERENCES };
  assert.equal(preferenceAllows("premium_nudge", prefs), false);
  assert.equal(preferenceAllows("premium_nudge", { ...prefs, marketing_opt_in: true }), true);
  // Lignes créées avant ces types : enabled_types ne les contient pas.
  const legacy = { ...prefs, enabled_types: ["price_increase" as const] };
  assert.equal(preferenceAllows("scan_reminder", legacy), true);
  assert.equal(preferenceAllows("scan_reminder", { ...legacy, scan_reminders_enabled: false }), false);
});
