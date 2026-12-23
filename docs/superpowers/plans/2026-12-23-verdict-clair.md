# Verdict clair après chaque scan : plan de réalisation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** après chaque scan, une phrase dit si la personne paie trop, de combien, et quoi faire ; une question remplace chaque impasse.

**Architecture:** le serveur calcule un objet `verdict` (logique pure dans `_shared/`, testée sans réseau) renvoyé par `compare-bill` quand l'app envoie `v: 2`. L'app affiche ce verdict, pose les questions, enregistre les réponses sur la facture et relance la comparaison. L'ancienne app garde sa réponse.

**Tech Stack:** Supabase Edge Functions (Deno, TypeScript), Postgres, Flutter.

**Spec:** `docs/superpowers/specs/2026-12-23-verdict-clair-design.md`

## Global Constraints

- Tout texte visible est en français, simple, au tutoiement. Jamais plus d'une offre affichée.
- « Bien placé » : écart strictement inférieur à 36 € par an. Même tolérance autour d'une moyenne.
- Une moyenne n'est jamais une économie : ni `savings_actions`, ni partage, ni demande d'avis.
- Économie comptée seulement si : offre réelle, pas d'engagement en cours, technologie de box connue.
- Sans `v: 2`, la réponse et les enregistrements de `compare-bill` ne changent pas, hors deux corrections : TV des box, offres réservées (voiture électrique, solaire, forfait lié à une box).
- 12 pages par facture au plus, 3 ajouts au plus, un seul scan décompté. Les photos sont supprimées après lecture.
- Un champ illisible reste `null` : jamais de valeur devinée. Une estimation est annoncée comme telle.
- `plan.md` mis à jour. Rien sur `main`, ni déploiement, ni build sans l'accord de Valentin.

## Review Focus

1. La personne paie déjà moins que toutes les offres : « Tu as déjà le meilleur prix », pas de bouton, pas de montant négatif (tâche 3, tâche 7).
2. Facture lue avant cette mise à jour (sans les nouveaux champs, `user_facts` vide ou abîmé) : une question, jamais une erreur (tâches 1 et 3).
3. Page ajoutée qui vient d'une autre facture : refusée avec un message clair, facture d'origine intacte (tâche 5).
4. Période absente, inversée ou de moins de 28 jours : jamais multipliée, on demande (tâche 3).
5. Réseau coupé pendant une réponse à une question : message, et l'écran garde l'état d'avant (tâche 8).

## Fichiers

| Fichier | Rôle |
|---|---|
| `supabase/functions/_shared/facts.ts` | Lire les réponses de la personne et les appliquer à la lecture |
| `supabase/functions/_shared/quotes.ts` | Offres équivalentes chiffrées sur 12 mois, une règle par catégorie |
| `supabase/functions/_shared/verdict.ts` | Le verdict : coût actuel, meilleure offre, échelle, moyenne, question ou blocage |
| `supabase/functions/_shared/recommendation.ts` | Réponse de l'ancienne app, branchée sur `quotes.ts` |
| `supabase/functions/compare-bill/index.ts` | Charger les données, choisir v1 ou v2, enregistrer |
| `supabase/functions/extract-bill/index.ts`, `_shared/bill_pages.ts`, `_shared/bill_merge.ts` | Nouveaux champs lus, ajout de pages |
| `supabase/migrations/0046_bill_user_facts.sql` | Colonne `user_facts`, vue Radar recréée |
| `app/lib/verdict.dart` | Modèle du verdict, textes, lignes « lu » et « ce qui change » (Dart pur) |
| `app/lib/questions.dart` | Questions, choix et mise à jour envoyée (Dart pur) |
| `app/lib/ui/verdict_cards.dart` | Pastille, échelle, cartes verdict, question, faits, lecture |
| `app/lib/screens/correct_sheet.dart` | Feuille « Corriger » |
| `app/lib/screens/result_screen.dart`, `analysis_screen.dart`, `home_shell.dart` | Écrans branchés dessus |
| `app/lib/services/scan_service.dart`, `bill_service.dart` | Plusieurs pages, réponses, ajout de page |

---

### Task 1: Réponses de la personne

**Files:** Create `_shared/facts.ts`, `_shared/facts.test.ts`, `migrations/0046_bill_user_facts.sql` ; Modify `.github/workflows/ci.yml` (liste des tests), `supabase/tests/radar_archives.sql` si la vue l'exige.

**Interfaces — Produces:**
```ts
export interface UserFacts {
  box_tech?: "fibre" | "adsl" | "4g5g" | "unknown"; tv?: boolean; box_monthly?: number;
  power_kva?: number | "unknown"; option?: "base" | "heures_creuses" | "unknown";
  annual_kwh?: number; span?: "year" | "month"; confirmed: string[];
}
export function readFacts(raw: unknown): UserFacts            // jamais d'exception, valeurs hors bornes ignorées
export function openDoubts(bill: Record<string, unknown>, facts: UserFacts): string[]
```
Bornes : prix 0,5 à 1 000 €, kVA 1 à 36 (entier), kWh 1 à 200 000. `openDoubts` = conflits de pages, note `energy_mismatch`, montant peu sûr (`confidence_amount < .6`, `amount_outlier`), moins `confirmed`.

- [ ] Tests : objet vide, `null`, tableau, texte → `{ confirmed: [] }` ; bornes ; `confirmed` retire le doute correspondant et lui seul.
- [ ] `node --experimental-strip-types --test facts.test.ts` échoue, puis implémenter, puis passe.
- [ ] Migration : `user_facts jsonb not null default '{}'` avec contrôle (objet, 2 000 octets au plus) ; `drop view` puis `create view radar_watch_bills` avec les mêmes droits. Rejouer toutes les migrations deux fois sur un Postgres local.
- [ ] Commit.

### Task 2: Offres équivalentes partagées

**Files:** Create `_shared/quotes.ts` ; Modify `_shared/recommendation.ts`, `_shared/offers.ts` (`isRestrictedOffer`), `_shared/search.ts` (`isSpecialEnergyOffer`) ; Test `recommendation.test.ts`, `offers.test.ts`, `search.test.ts`.

**Interfaces — Produces:**
```ts
export type Quote = OfferOut & { annual_price: number; checked_at: string; detail: QuoteDetail };
export interface QuoteDetail { data_go?: number | null; network?: string | null; speed_mbps?: number | null; tech?: string | null;
  tv?: boolean; commitment_months?: number; promo_months?: number | null; price_after_promo?: number | null; setup_fee?: number | null; price_type?: string | null }
export interface BoxNeed { techs: string[] | null; tv: boolean; speed: number }        // techs null = toutes
export interface PowerUse { kva: number; option: "base" | "hp_hc"; kwh: number; hp: number; hc: number }  // sur 12 mois
export function boxFacts(b: Bill, market: MarketOffer[]): { tech: string | null; tv: boolean | null; speed: number; grouped: boolean }
export function mobileQuotes(b, data, market, now): Quote[]
export function boxQuotes(b, need, market, now): Quote[]
export function electricityQuotes(b, use, rows, now): Quote[]
export function gasQuotes(b, kwh, rows, now): Quote[]
export function rank(quotes: Quote[]): Quote[]                                          // https seulement, du moins cher au plus cher
```
`boxFacts.tv` : lu par l'IA, sinon écrit sur la facture, sinon notre catalogue (même marque, nom de l'offre contenu dans le nom du forfait), sinon `null`.

- [ ] Tests : « Livebox Classic Fibre » (TV du catalogue) écarte les box sans TV ; « + Pure fibre » écarté des forfaits ; `DRIVE PACK`, `OFFRE VÉHICULE ELECTRIQUE`, `ZEN WEEK-END`, `CENTRALE PHOTOVOLTAÏQUE`, `TEMPO`, `OCTOSAISONS` écartés, `NOVAFLEX ELEC` et `ZEN ONLINE` gardés ; les 15 tests existants passent sans changement.
- [ ] Voir échouer, implémenter, voir passer. Commit.

### Task 3: Le verdict

**Files:** Create `_shared/verdict.ts`, `_shared/verdict.test.ts` ; Modify `_shared/telecom.ts` (`netMonthlyDetail`), `ci.yml`.

**Interfaces — Consumes:** tâches 1 et 2. **Produces:**
```ts
export type QuestionId = "monthly_price" | "total" | "period" | "data_volume" | "persons" | "box_tech" | "box_tv" | "box_price"
  | "power_kva" | "option" | "annual_kwh" | "gas_use" | "water_m3" | "span" | "confirm";
export type BlockedReason = "partial" | "currency" | "category" | "dual" | "schedule" | "no_offer";
export interface Verdict {
  status: "overpaying" | "well_placed" | "above_average" | "average" | "below_average" | "question" | "blocked";
  current?: number; gap?: number; best?: Quote; highest?: number; count?: number;     // € sur 12 mois
  engaged_until?: string; average?: number; source?: string; insurer?: OfferOut;
  questions?: QuestionId[]; reason?: BlockedReason; doubts?: string[];
  notes: string[];        // temporary_discount, check_fibre, estimated_year, estimated_power, estimated_option, estimated_split
  known: Record<string, unknown>; // tech, tv, speed_mbps, kva, option, annual_kwh, price_later, water_m3
}
export interface Sources { data: UserData; persons: number | null; market: MarketOffer[]; energy: EnergyOfferRow[]; gas: GasOffer[];
  reference: { value: number; source: string } | null; insurers: OfferOut[] }
export function buildVerdict(bill: Bill, facts: UserFacts, src: Sources, now?: number): Verdict
export function powerFor(bill: Bill, facts: UserFacts): { kva: number | null; option: "base" | "hp_hc" | null }
export function countable(v: Verdict): boolean                                        // « À récupérer »
export function netMonthlyDetail(sub: number | null, lines: Line[], total: number | null): { net: number | null; later: number | null }
```

- [ ] Tests, valeurs de la spec : mobile 240 € contre 125,64 € → `overpaying`, `gap` 114.36, `highest`, `count` ; écart 35,99 → `well_placed`, 36 → `overpaying` ; prix sous toutes les offres → `well_placed`, `gap` 0, sans `best` ; box sans technologie → `question` `["box_tech"]` ; `unknown` → offre + `check_fibre`, non comptable ; TV inconnue → `box_tv` ; box + mobile → `box_price`, puis calcul avec `box_monthly` ; remise de 12 mois → prix remisé et `price_later` ; électricité sans puissance → `power_kva` ; `unknown` → 6 kVA et note ; HP/HC sans détail → 40 % en creuses et note ; gaz annuel 11 000 kWh → Octopus 2 116,55 ; gaz de 2 mois sans annuel → `gas_use` ; avec 10 000 kWh → abonnement non multiplié par la saison ; engagé → `gap` et `engaged_until`, non comptable ; auto 74 contre 67,14 → `above_average` ; 67 → `average` ; mutuelle 2 personnes 138 contre 101,04 ; banque 212 sans période → `span` ; eau 560 € pour 118 m³ à 4,69 → `average` ; période inversée ou de 10 jours → `period` ; échéancier sans total → `schedule` ; dual, devise, partiel, autre → blocages ; montant douteux → `confirm` et `doubts`.
- [ ] Voir échouer, implémenter, voir passer. Commit.

### Task 4: `compare-bill` v2

**Files:** Modify `compare-bill/index.ts` ; Create `_shared/market_sources.ts` (chargements partagés avec `search-offers` quand c'est identique).

**Interfaces — Produces:** requête `{ billId, v: 2 }` → `{ verdict_version: 2, verdict, data_volume, persons, action_id }`. `verdict.best` et `verdict.insurer` passent par `withAffiliate`. `saveRecommendation` reçoit l'offre seulement si `countable(verdict)`.

- [ ] Banc local : `compare-bill` lancé avec Deno et un faux client Supabase en mémoire, pour une facture de chaque catégorie, avec et sans `v`. Sans `v`, réponse identique à celle de `HEAD` (hors TV et offres réservées).
- [ ] Implémenter, vérifier les types (`tsc --noEmit`), repasser le banc de 22 factures. Commit.

### Task 5: Lecture et ajout de pages

**Files:** Modify `extract-bill/index.ts`, `_shared/bill_pages.ts`, `_shared/bill_merge.ts` ; Test `bill_pages.test.ts`, `bill_merge.test.ts`.

**Interfaces — Produces:**
- Champs lus : `contract.technology` (`fibre|adsl|4g|5g|null`), `contract.tv_included` (`boolean|null`), `consumption.annual_kwh` (`number|null`).
- `readBillRequest` accepte `source: "photo"` et `{ billId, extraPages }` sans `documentId`.
- `export function addPages(previous: Bill & { scan?: Scan }, added: Batch<Reading>[]): Bill & { scan: Scan }` ; `scan.additions` compte les ajouts, `scan.source` garde `photo` ou `pdf`.
- Un ajout n'écrit pas dans `scan_usage`, prend le verrou du document, garde les champs confirmés ou choisis par la personne.

- [ ] Tests : la puissance trouvée sur la page ajoutée complète la lecture sans changer le total ; numéro de contrat ou marque différents → refus 422 ; 4e ajout ou 13e page → refus 422 ; requête sans `documentId` ni `billId` → 400 ; anciens appels inchangés.
- [ ] Voir échouer, implémenter, voir passer. Essai réel du prompt sur une facture inventée si une clé est disponible, sinon le noter. Commit.

### Task 6: Alertes cohérentes

**Files:** Modify `_shared/watch.ts`, `generate-smart-alerts/index.ts` (colonne `user_facts`) ; Test `watch.test.ts`.

- [ ] Tests : box avec TV (lue, catalogue ou réponse) comparée aux box avec TV ; `box_tech: "4g5g"` → offres 4G/5G ; `unknown` → aucune alerte ; puissance répondue utilisée ; offres réservées ignorées ; tests existants inchangés.
- [ ] Voir échouer, implémenter, voir passer. Commit.

### Task 7: Verdict et questions côté app

**Files:** Create `app/lib/verdict.dart`, `app/lib/questions.dart`, `app/test/verdict_test.dart`, `app/test/questions_test.dart` ; Modify `app/lib/models.dart` (`Comparison`, `Bill.facts`), `app/test/models_test.dart`.

**Interfaces — Produces:**
```dart
enum VerdictStatus { overpaying, wellPlaced, aboveAverage, average, belowAverage, question, blocked }
class Verdict { static Verdict? fromJson(Object? raw); bool get monthly; /* + champs du serveur */ }
({String pill, String amount, String unit, String sentence, String proof}) verdictText(Bill b, Verdict v, {DateTime? today});
List<FactRow> readRows(Bill b, Verdict? v);      // « Ce que j'ai lu », valeur manquante marquée
List<FactRow> changeRows(Bill b, Verdict v);     // « Ce qui change »
class Question { final String id, title, why; final List<Choice> choices; final NumberInput? input; final bool page; }
Question questionFor(String id, Bill b, Verdict v);
Map<String, dynamic> answerUpdate(Bill b, String id, Object value);   // colonnes et user_facts à enregistrer
```
Montants par mois pour mobile, box et assurances ; par an pour énergie, banque et eau.

- [ ] Tests : textes des 4 maquettes au mot près (« 93 € » « de trop par an », « 18 € » « d'écart par an avec le moins cher », « 7 € » « de plus par mois que la moyenne ») ; meilleur prix déjà payé ; engagé ; réponse inconnue du serveur → carte « à relancer » ; chaque question du serveur a un titre, une raison et au moins une issue ; `answerUpdate` conserve les réponses précédentes.
- [ ] Voir échouer, implémenter, voir passer. Commit.

### Task 8: Écran de résultat

**Files:** Create `app/lib/ui/verdict_cards.dart`, `app/lib/screens/correct_sheet.dart` ; Modify `result_screen.dart`, `bill_service.dart`, `import_screen.dart` ; Test `app/test/result_screen_test.dart` (remplace `plan_facts_test.dart`), `scan_coverage_test.dart`.

**Interfaces — Produces:** `BillService.answer(String billId, Map<String, dynamic> update)`, `BillService.addPages(String billId, List<Uint8List> pages)`, `BillService.compare` envoie `v: 2`.

- [ ] Tests : une carte par statut ; répondre relance la comparaison et remplace la question ; erreur réseau → message et question toujours là ; « Corriger » change le prix et relance ; aucune carte ne déborde en 375 × 667 avec texte × 1,3.
- [ ] Voir échouer, implémenter depuis les maquettes validées, voir passer. Commit.

### Task 9: Scan de plusieurs pages

**Files:** Modify `scan_service.dart`, `analysis_screen.dart`, `home_shell.dart`, `models.dart` (`ScanCoverage` pour des photos) ; Test `app/test/scan_pages_test.dart`, `app/test/reading_test.dart`.

**Interfaces — Produces:**
```dart
static Future<List<Uint8List>> ScanService.capture({bool fromGallery = false, int max = 12});  // vide si annulé
Future<PhotoScan> preparePhotos(List<Uint8List> pages);   // 1re page + pages suivantes, 4 Mio au plus au total
class PhotoScan { final Uint8List jpeg; final String? hash; final Map<String, dynamic> extraction; }
```

- [ ] Tests : une page → même empreinte et même requête qu'aujourd'hui ; 12 pages denses tiennent dans 4 Mio ; deux scans aux mêmes 1res pages mais suites différentes n'ont pas la même empreinte ; la carte « Ce que je lis » coche le lu et marque le manquant.
- [ ] Voir échouer, implémenter, voir passer. Commit.

### Task 10: Contrôle complet et documentation

- [ ] Banc de 22 factures : avant 7, après toutes avec un chiffre, une question qui y mène ou une sortie claire. Noter le résultat dans `plan.md`.
- [ ] Captures des écrans réels, comparées aux 4 maquettes et sur petit iPhone.
- [ ] Tous les tests serveur et app, `flutter analyze`, migrations rejouées.
- [ ] `plan.md` section 103, `docs/01` et `docs/04`, version `1.3.0`.
- [ ] Relecture par un relecteur neuf, corrections, envoi sur la branche. Demander l'accord pour `main`, Supabase et le build.
