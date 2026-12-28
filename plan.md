# Projet : Fakt (anciennement « OptiFacture »)

> **Nom officiel : Fakt** — application disponible sur l'App Store.

## 1. Vision du Projet
L'objectif est de créer une application mobile "Photomath pour factures" qui permet aux utilisateurs de scanner leurs factures (Énergie, Télécoms, Assurances, etc.) pour obtenir instantanément :
1. Une analyse de leurs coûts.
2. Une comparaison avec le marché.
3. Des actions concrètes pour économiser (résiliation, changement de contrat, réclamation).

## 2. Public Cible & Problème
* **Problème :** Les factures sont illisibles, les clients paient trop cher par manque de comparaison, les démarches de changement de contrat sont perçues comme trop complexes.
* **Solution :** Un outil simple : "Snap -> Analyse -> Économie".

## 3. Parcours Utilisateur (MVP)
1.  **Onboarding :** Inscription simplifiée.
2.  **Scan :** L'utilisateur prend en photo sa facture.
3.  **Analyse IA :** Extraction des données (Fournisseur, montant, type de contrat, période).
4.  **Résultat :** L'app affiche : "Vous payez X. Le prix moyen pour votre profil est Y. Vous pouvez économiser Z."
5.  **Action :** Bouton "Générer modèle de lettre de résiliation" ou "Lien d'affiliation pour changer de fournisseur".

## 4. Stack Technique Recommandée
* **Frontend :** Flutter (pour une application cross-platform iOS/Android avec une seule base de code).
* **Backend :** Firebase ou Supabase (pour l'authentification et la base de données rapide).
* **IA & Extraction (Le Cœur du moteur) :**
    * OCR : Google Vision API ou AWS Textract.
    * Traitement : GPT-4o ou Claude 3.5 Sonnet (via API) pour transformer le texte brut de l'OCR en données structurées (JSON).
* **Stockage :** Stockage sécurisé des documents (Cloud Storage).

## 5. Fonctionnalités Clés (MVP)
* **Scanner intelligent :** Détection des bords, recadrage automatique, optimisation de l'image.
* **Moteur d'extraction (Prompt Engineering) :** Une logique qui envoie le texte extrait à l'IA pour extraire : `montant`, `date`, `fournisseur`, `type_energie`, `consommation`.
* **Moteur de comparaison :** Une base de données simple ou une API externe pour comparer les prix.
* **Générateur de documents :** Création de PDF basés sur des templates (lettres de résiliation).

## 6. Sécurité & Confidentialité (Critique)
* Chiffrement des données en transit (HTTPS/TLS) et au repos.
* Anonymisation des données avant traitement par l'IA (si possible).
* Politique claire sur la non-utilisation des données pour l'entraînement des modèles tiers.

## 7. Instructions pour l'IA (Claude)
Agis comme un architecte logiciel senior et développeur full-stack. 
1. Aide-moi à structurer l'arborescence du projet Flutter.
2. Propose un prompt efficace pour que l'IA extraie les données JSON de manière fiable à partir du texte de la facture.
3. Aide-moi à concevoir la base de données (Schéma).
4. Priorise la rapidité de développement (MVP).

---
*Note : Priorité maximale sur l'ergonomie (UX) : l'utilisateur ne doit pas faire plus de 3 clics entre le scan et l'affichage des économies potentielles.*

---

## 8. Avancement & Documentation technique (maj 2026-06-25)

Documents de conception créés dans `docs/` :

1. **`docs/01_moteur_extraction.md`** — Pipeline OCR→JSON, prompt d'extraction complet, schéma JSON de sortie (contrat v1.0), validation serveur, anti-hallucination, scoring de confiance, golden set.
2. **`docs/02_schema_base_de_donnees.md`** — Schéma SQL Supabase/Postgres (8 tables) + politiques RLS.
3. **`docs/03_arborescence_flutter.md`** — Architecture feature-first, packages, modèle `Bill`, parcours « < 3 clics ».
4. **`docs/04_moteur_comparaison.md`** — Comparaison facture↔marché (`market_prices`), calcul d'économie annuelle, Edge Function `compare-bill`, garde-fous.
5. **`docs/05_lettres_resiliation.md`** — Templates de lettres par cadre légal (Hamon, infra-annuelle, Chatel, énergie sans préavis), génération PDF Flutter.
6. **`docs/06_politique_confidentialite.md`** — Politique de confidentialité RGPD/CNIL (à compléter par l'éditeur) + étiquettes App Privacy Apple.
7. **`docs/07_fiche_app_store_aso.md`** — Nom, sous-titre, mots-clés, description, texte promo (longueurs Apple vérifiées) + conseils ASO.
8. **`docs/08_securite_conformite.md`** — Sécurité & conformité RGPD/Apple : auth lien magique, RLS, Storage privé, traitement IA, **suppression de compte (art.17)**, droits RGPD, **check-list de soumission App Store**.
9. **`docs/09_plan_lancement_marketing.md`** — Brief de campagne complet (objectifs SMART, audience, messages, canaux, calendrier S-2→S6, assets, KPI, budget, risques) pour le lancement France.

Contenus de lancement (`marketing/`) :
* **`01_scripts_videos.md`** — 8 scripts TikTok/Reels (hooks variés) + variantes A/B + checklist tournage.
* **`02_sequence_email_lancement.md`** — Séquence de 5 e-mails (J-7→J+7), copy complète, objets A/B, flux et branchements, benchmarks.
* **`03_kit_presse.md`** — Communiqué FR + pitch, chiffres, citations, angles, FAQ, liste de diffusion.
* **`seo/article_resiliation.md`** — Guide SEO résiliation (énergie/assurance/mobile), faits légaux vérifiés, CTA Fakt.
* **`seo/article_electricite.md`** — Guide SEO « payer moins cher l'électricité » (7 leviers), CTA Fakt.
* **`landing/liste-attente.html`** — Page liste d'attente avec capture e-mail (branchée sur table Supabase `waitlist`).
* **`marketing/04_calendrier_publication_sociale.md`** — Calendrier social détaillé S-2→S6 (plateformes, formats, réf. scripts, moments réactifs).
* **`supabase/migrations/0002_waitlist.sql`** — Table `waitlist` + RLS (insert anonyme, lecture réservée au back-office) + dédup e-mail.

Code & site :
* **`landing/index.html`** — Page d'atterrissage Fakt (hero, parcours 3 étapes, bénéfices, confidentialité, CTA App Store).
* **`landing/confidentialite.html`** — Politique de confidentialité en HTML (URL publique requise par Apple).
* **`supabase/functions/extract-bill/index.ts`** — Edge Function (Deno) : image→LLM vision→validation Zod→écriture `bills`. Implémente le contrat JSON v1.0.
* **`supabase/functions/compare-bill/index.ts`** — Edge Function : annualisation + comparaison `market_prices`, calcul d'économie, création `savings_action` si > 50 €/an.
* **`supabase/migrations/0001_init.sql`** — Schéma complet exécutable (tables, enums, index, RLS).
* **`supabase/migrations/0003_market_prices_seed.sql`** — Références de marché **sourcées** (élec TRVE, gaz prix repère CRE, mobile ARCEP T4 2025). Internet box + assurances laissés `À RENSEIGNER` (règle « ne jamais inventer »).
* **`supabase/migrations/0004_storage_policies.sql`** — Politiques Storage bucket privé `bills` (chaque utilisateur n'accède qu'à `bills/<uid>/`).
* **`supabase/migrations/0005_providers_seed.sql`** — Fournisseurs FR par catégorie pour la recommandation (`affiliate_url` = site officiel pour le MVP, à remplacer par de vrais liens d'affiliation).
* **Projet Supabase lié** (`supabase/.temp/`, ignoré par git) — ref `oekfkpqxacliyzxzisbm`.
* **`eval/golden_set.json`** (réel, gitignoré) — 6 cas dont une vraie facture Free Mobile 5G+ avec image (`eval/images/`).
* **`flutter/lib/features/extraction/domain/bill.dart`** — Modèles freezed `Bill` + `ComparisonResult` alignés sur les contrats JSON.
* **`flutter/lib/features/result/presentation/result_screen.dart`** — Écran « Vous payez / Moyenne / Économie » + CTA (lettre / changement).
* **App shell** : `pubspec.yaml`, `.env.example`, `lib/main.dart`, `lib/app.dart`, `core/config/supabase_client.dart`, `core/theme/app_theme.dart`, `core/router/app_router.dart`.
* **Écrans** : `home`, `auth/login` (lien magique), `auth/onboarding` (code postal), `scan` (capture→upload→analyse), `history`. Repos : `auth_repository`, `scan_repository`.
* **Lettres** : `actions/data/letter_templates.dart` (cadres Hamon/infra-annuelle/Chatel/énergie + calcul préavis), `actions/data/letter_repository.dart` (PDF + trace `generated_letters`), `actions/presentation/letter_screen.dart` (champs + aperçu/partage PDF).
* **Correction** : `extraction/presentation/correction_screen.dart` (factures `needs_review` : montant/fournisseur/catégorie → relance `compare-bill`).
* **Câblage** : `scan_screen` route vers correction si confiance faible, puis vers le résultat avec CTA lettre branchés.
* **`README.md`** (racine) — Guide de déploiement pas-à-pas (Supabase, bucket, Edge Functions + secrets, deep link auth, Flutter/build_runner, landing, App Store) + checklist prod.
* **`eval/`** — Harnais d'évaluation de l'extraction (KPI #1) : `golden_set.example.json`, `predictions.example.json`, `evaluate.py` (métriques + barrière de non-régression `--gate`), `run_extraction.py` (orchestre l'extraction sur le golden set, miroir d'`extract-bill`, mode `--mock`), `README.md`. Testé bout-en-bout : orchestration → évaluation → gate (codes retour OK).
* **`.github/workflows/ci.yml`** — CI GitHub Actions : 4 jobs (éval extraction avec gate, tests Edge Functions `node --test`, `flutter analyze` + `flutter test` + build_runner, validation migrations SQL sur Postgres). Déclenché sur push main + PR. YAML validé.

### Robustesse / tests (maj 2026-06-25)
* **`supabase/functions/_shared/comparison.ts`** + **`comparison.test.ts`** — logique de comparaison extraite, pure et testée (calcul d'économie, garde-fous).
* **`supabase/functions/_shared/validation.ts`** + **`validation.test.ts`** — validation métier de l'extraction (needs_review, TVA, période, montant aberrant).
* `compare-bill` et `extract-bill` refactorés pour importer ces modules. **17 tests unitaires passants** (node --test).
* **`flutter/test/letter_templates_test.dart`** — tests des templates de lettres (cadre légal, préavis, rendu) pour `flutter test`.
* Routeur Flutter : redirection vers `/onboarding` si profil incomplet (gap corrigé).
* **`extract-bill`** : statut `documents.status='failed'` en cas d'erreur (plus de document bloqué en `processing`).
* **`scan_repository`** : retry réseau (backoff) sur extract/compare + comparaison best-effort (l'échec de `compare-bill` n'empêche plus l'affichage de l'extraction).
* **`flutter/test/bill_parsing_test.dart`** — tests de `Bill.fromJson` et `ComparisonResult.fromJson` (mapping contrat v1.0, valeurs nulles, défauts).
* **`scan_repository`** : validation image (format, taille max 10 Mo, vide) + erreurs typées `ScanException` (messages clairs : format, quota Storage, connexion).
* **`flutter/test/result_screen_test.dart`** — tests widget de l'écran Résultat : économie positive (montant + CTA), bien placé (pas de CTA), comparaison indisponible, avertissement faible confiance, déclenchement du callback lettre.
* **`flutter/test/letter_screen_test.dart`** — tests widget écran Lettre : préavis correct selon catégorie (Chatel 10 j / Hamon 30 j), champs pré-remplis depuis la facture, avertissement juridique.
* **`flutter/test/auth_validation_test.dart`** — tests widget validation Login (e-mail) et Onboarding (code postal) sur les chemins d'erreur (sans réseau).
* **`flutter/lib/features/scan/domain/analysis_outcome.dart`** — logique pure `parseAnalysis()` (réponse analyze → Bill/Comparison/needsReview) extraite de `scan_screen` ; **`flutter/test/analysis_outcome_test.dart`** la couvre (raw_extraction présent/absent, needs_review par statut/confiance, comparaison disponible/absente).

### Suppression de compte & RGPD (maj 2026-06-25)
Manque de conformité **bloquant pour l'App Store** (toute app avec compte doit permettre sa suppression) **et RGPD art.17** (droit à l'effacement) — désormais comblé :
* **`supabase/functions/delete-account/index.ts`** — Edge Function : identifie l'appelant **par son JWT** (jamais un id du body), purge ses fichiers Storage (`bills/<uid>/`), puis `auth.admin.deleteUser` → **cascade** sur toutes les tables. CORS + OPTIONS.
* **`supabase/functions/_shared/account.ts`** + **`account.test.ts`** — logique pure (parse Bearer, chemins Storage) **6 tests node** (→ **23 tests node au total ✅**).
* **`flutter/lib/features/account/data/account_repository.dart`** — `signOut()` + `deleteAccount()` (invoke Edge Function puis déconnexion), erreurs typées `AccountException`.
* **`flutter/lib/features/account/presentation/settings_screen.dart`** — écran **Réglages** : e-mail du compte, déconnexion, **suppression protégée par confirmation explicite** (dialogue irréversible). Auparavant l'app n'avait **aucun moyen de se déconnecter** — corrigé.
* **Câblage** : route `/settings` (le changement d'état auth après suppression/déconnexion redirige vers `/login`), bouton ⚙️ dans l'accueil.
* **`flutter/test/settings_screen_test.dart`** — tests widget : la suppression **ne part jamais sans confirmation** (annuler ≠ supprimer, confirmer = supprimer), déconnexion.
* **CI** : `account.test.ts` ajouté au job Node ; job `sql-check` complété d'un **stub `storage`** (`storage.objects` + `storage.foldername`) pour que `0004_storage_policies.sql` valide (la CI cassait dessus sinon).
* **Sécurité** : `passwordsql.txt` (mot de passe en clair) ajouté à `.gitignore`.
* **README** : déploiement `delete-account` documenté.

### Données de marché internet/assurances + correctifs (maj 2026-06-25)
* **`supabase/migrations/0006_market_prices_internet_assurance.sql`** — complète `0003` (catégories qui étaient « À RENSEIGNER ») avec des valeurs **sourcées juin 2026** :
  * `telecom_internet` : 44,40 €/mois TTC (ARCEP 2025 : 37 €/mois HT box HD/THD, converti ×1,20).
  * `assurance_habitation` : 17,00 €/mois (≈ 204 €/an, moyenne nationale 2025).
  * `assurance_auto` : 62,50 €/mois (≈ 751 €/an, **fourchette haute** Assurland 2025 — choix **conservateur**, le prix seul ne reflète pas les garanties, cf. docs/04 §1).
  * **Base TTC** assumée explicitement : les réfs stockées en TTC pour ne **jamais surévaluer** l'économie (la facture utilisateur est TTC).
* **`supabase/migrations/0007_market_prices_mobile_ttc.sql`** — audit du `telecom_mobile` de `0003` : l'ARCEP publie en **HT** (17,88 €/mois) → corrigé en **TTC ×1,20 = 21,46 €/mois** (cohérence avec internet, jamais de surévaluation).
* **Politique de confidentialité corrigée** (`docs/06` §2 + `landing/confidentialite.html`) : auth = **lien magique**, suppression de la mention erronée « mot de passe (haché) ».
* **Tests** : 3 cas ajoutés à `comparison.test.ts` (internet box, assurance habitation bien placée, assurance auto via total annualisé) → **26 tests node ✅**.
* Effet : la comparaison fonctionne désormais pour **internet et assurances** (avant : « comparaison indisponible » faute de référence), et le mobile ne surévalue plus l'économie.

### Prototype web cliquable (maj 2026-06-25)
* **`prototype/index.html`** — maquette **interactive** du parcours Fakt complet : login → **onboarding (code postal)** → accueil → scan simulé → résultat → offres/lettre, **+ chemin de correction** (« facture mal lue » → vérification montant/fournisseur/catégorie → résultat) → **historique cliquable** → réglages/suppression. Aux vraies couleurs du thème, fidèle aux écrans Flutter. Démo sans Mac ni App Store (le scan caméra réel n'existe qu'en natif).
* **Résultat data-driven** : chaque facture de l'historique (mobile/élec/gaz/assurance) ouvre **son** résultat. Démontre la comparaison sur **toutes les catégories** (dont internet/assurance ajoutés en `0006`) et l'**honnêteté** de l'app : affiche « tu es déjà bien placé » (sans bouton « changer ») quand il n'y a pas d'économie (élec EDF, auto MAIF), pas de fausse promesse.
* **`.claude/launch.json`** — config d'aperçu (serveur statique Python sur le port 8123) pour l'outil de preview navigateur.
* But : permettre de **voir et cliquer** l'app immédiatement (l'app iOS native exige macOS pour être compilée ; TestFlight = compte Apple Developer 99 €/an).

### Conformité (durées, mineurs, tracking) + tests éval (maj 2026-06-25)
* **Politique de confidentialité** (`docs/06` + `landing/confidentialite.html`) : durées de conservation renseignées (défauts CNIL : factures **36 mois** d'inactivité, diagnostics **13 mois**, post-suppression **immédiat** + sauvegardes **30 j**), âge mineur fixé à **15 ans** (RGPD art. 8), mention suppression in-app. Restent uniquement les champs d'**identité éditeur** (`[raison sociale]`, contacts…).
* **Tracking = « Non »** confirmé (annexe `docs/06` + check-list `docs/08` §7) : **aucun SDK de suivi** dans `pubspec.yaml` (vérifié).
* **`eval/test_evaluate.py`** créé : **7 tests** du harnais KPI #1 (amounts_match, values_equal, get, evaluate totals/par-catégorie…). Branché en CI (job extraction-eval). Tous verts.

### Renfort légal écran lettre + audit ASO/landing (maj 2026-06-25)
* **`letter_screen.dart`** : avertissement explicite **« valable qu'après 1 an de contrat »** affiché pour les cadres Hamon et infra-annuelle (docs/05 §6) — on n'affirme plus à tort « souscrit depuis +1 an » sans prévenir. Tests ajoutés (`letter_screen_test.dart` : présent pour Hamon, absent pour télécom).
* **docs/07 (ASO)** audité : cohérent avec « Fakt » et les fonctionnalités réelles (suppression de compte, lettres, catégories), longueurs Apple exactes — **aucune correction nécessaire**.
* **`landing/index.html`** : le CTA « Télécharger sur l'App Store » pointait vers `#` (lien mort, app non publiée). Pré-lancement → redirigé vers `liste-attente.html` (« Rejoindre la liste d'attente »), avec note HTML pour basculer sur l'URL App Store au lancement.

### Audit extraction (docs/01 ↔ extract-bill ↔ éval) (maj 2026-06-25)
* **Éval réalignée sur la prod** (`eval/run_extraction.py`) : le prompt système et l'outil `save_bill` étaient **dérivés** de `extract-bill` (prompt condensé différent ; outil sans `document_type`/`customer`/`line_items`). Or l'éval doit être le **miroir exact** de la prod pour mesurer le KPI #1. Corrigé : prompt + outil + texte utilisateur identiques à `extract-bill`. Vérifié (`--mock` → éval OK).
* **docs/01 mis en phase** : §1 (pipeline = **vision directe** image→Claude+tool-use, **pas d'OCR séparé** ; renvoie à `extract-bill`/`validation.ts`), §3 (image en `user`, tool-use enforce le JSON, pointeur « source de vérité » + miroir éval).
* Le **contrat JSON §2** correspondait déjà exactement au schéma Zod de `extract-bill` ✅ (rien à corriger).

### Audit lettres ↔ code + correctif juridique (maj 2026-06-25)
* **Bug de justesse juridique corrigé** (`letter_templates.dart`) : `eau` générait une lettre « énergie » (L.224-15) et `banque`/`autre` une lettre « télécom Chatel » (préavis 10 j) — **faux**. Ajout d'un cadre **`generique`** (lettre neutre, n'invoque **aucune loi inapplicable**, s'en remet au préavis contractuel, buffer 30 j). `eau`/`banque`/`autre` y sont reroutés.
* **Tests** (`letter_templates_test.dart`) : reroutage vérifié (eau/banque/autre → générique), exhaustivité des cadres (title/body/noticeDays), et la lettre générique **ne contient ni L.224-15, ni Hamon, ni « 10 jours »**.
* **docs/05** mis en phase : §1 (ligne Eau/Banque/Autre + note d'implémentation), §5 (préavis générique), §6 (la règle « < 1 an » Hamon n'est pas dans les templates → avertissement UI).

### Export de données — portabilité RGPD (maj 2026-06-25)
* **`flutter/lib/features/account/domain/data_export.dart`** — `buildDataExport()` **pur** : assemble un JSON versionné (compte, profil, factures, documents, actions, lettres + compteurs).
* **`flutter/lib/features/account/data/export_repository.dart`** — `exportMyData()` : requêtes Supabase (scopées par RLS) → JSON indenté → fichier temp → **partage** via `share_plus` (`Share.shareXFiles`).
* **Réglages** : tuile « Exporter mes données » (câblée dans le routeur), pilotée par callback `onExportData`.
* **`pubspec.yaml`** : ajout `share_plus: ^7.2.2` (API `Share.shareXFiles`).
* **Tests** : `flutter/test/data_export_test.dart` (structure + compteurs + défauts) et cas ajouté à `settings_screen_test.dart` (la tuile déclenche le callback).
* **docs/08** §6/§8 mis à jour (portabilité = exposée). Validé depuis : Flutter 3.44 installé, `share_plus` 7.2.2 résout bien, `flutter test` OK.

### Documentation remise en phase avec le code (maj 2026-06-25)
* **`docs/04`** §4 : le seed « a_renseigner » obsolète remplacé par l'**état réel sourcé** (migrations `0003/0006/0007`, tableau des valeurs, **règle de base TTC**) ; §1 clarifié (métrique `monthly_avg` vs champ facture).
* **`docs/02`** : notes ajoutées sur les politiques Storage (`0004`) et la **cascade de suppression** de compte.
* **`docs/03`** : arborescence Flutter complétée (feature `account` = réglages + suppression, écran de correction).
* **`docs/08_securite_conformite.md`** créé (comble le trou 07→09) : posture sécurité + conformité RGPD/Apple + check-list de soumission.

### État couverture de tests
Logique pure Edge (**26 tests node ✅** : comparaison · validation · compte) · **harnais d'éval Python (7 tests ✅** : `eval/test_evaluate.py`, KPI #1) · parsing Bill · interprétation scan · **export RGPD (logique pure)** · écrans Résultat/Lettre/Auth/Onboarding/**Réglages** · templates lettres · **qualité scan** · **paywall**. **10 fichiers de tests Flutter** (exécutés en CI via `flutter test`).

### Décisions d'architecture actées
* Moteur LLM **côté serveur** (Supabase Edge Function) — jamais de clé API dans le binaire mobile. **Fournisseur : Google Gemini** (vision + JSON forcé), modèle interchangeable.
* Conservation du JSON brut (`bills.raw_extraction`) pour re-traiter d'anciennes factures sans rescan.
* `numeric` (pas `float`) pour tous les montants ; cohérence vérifiée entre schéma JSON, enum SQL et modèle Flutter.
* Comparaison : économie **jamais surévaluée**, masquée si référence marché absente.

### Vague « offres du moment + rétention + PDF pro + historique premium » (maj 2026-07-01)

Gros lot d'améliorations produit (backend testé node ; Flutter vérifié en CI).

**1. Sources massivement enrichies (`0008_providers_offers.sql`, `0009_market_prices_sante.sql`)**
* `providers` étendu : colonnes `offer_label`, `monthly_price`, `highlight`, `source`, `updated_at` (idempotent). `monthly_price` laissé NULL tant que non sourcé (règle « jamais inventer » — le pipeline d'affiliation le remplira).
* Beaucoup plus de fournisseurs réels (sites officiels vérifiés) sur toutes les catégories switchables, **dont deux nouvelles** : `assurance_sante` (Alan, April, Harmonie, MGEN, Malakoff…) et `banque` (BoursoBank, Fortuneo, Hello bank!, Monabanq, BforBank, Revolut, N26).
* **Décision d'honnêteté** : `eau` = monopole local → **aucune offre « changer »** (non seedée en offres). On analyse mais on ne promet pas un changement impossible.
* `market_prices` : ajout `assurance_sante` (≈ 50 €/mois, moyenne nationale sourcée, p25 NULL car forte dispersion par âge — choix conservateur). banque/eau : pas de référence numérique (métrique inadaptée → documenté, pas d'invention).

**2. Meilleures offres du moment sur CHAQUE scan (`compare-bill` + `comparison.ts`)**
* `comparison.ts` : helpers **purs** `toOffer` / `sortOffers` (mise en avant d'abord, puis prix croissant, prix inconnu en dernier, dédup) / `offersFraming` (`savings` | `already_good` | `info`).
* `compare-bill/index.ts` : renvoie **toujours** `best_offers` (triées, avec label/prix/highlight) + `offers_framing`, même quand l'utilisateur est **bien placé** (discours adapté). `suggested_providers` conservé (compat descendante). La `savings_action` reste gatée au seuil 50 €/an.
* **Tests** : +4 cas node (`comparison.test.ts`) → **30 tests node ✅** (toOffer, tri, dédup, framing).

**3. Génération PDF de la lettre — vraie lettre commerciale (`letter_templates.dart`, `letter_repository.dart`)**
* `letter_templates.dart` refactoré : `LetterSpec` (objet, référence, LRAR, paragraphes, formule) exposé via `spec()`. `body()` est désormais **composé** à partir de `spec()` (source de vérité unique) — les sous-chaînes testées (`L.224-15`, `2014-344`, `résilier le contrat`, absence de loi inapplicable pour la générique) sont conservées.
* `letter_repository.buildPdf` : mise en page pro (bloc expéditeur haut-gauche, bloc destinataire à droite, date, mention **LRAR** en gras/italique le cas échéant, **objet en gras**, référence, corps **justifié** avec interlignage, signature à droite, pied de page discret « Généré avec MyFakt » + puce de marque). Polices Unicode (OpenSans regular+bold) via `ThemeData.withFont`, repli `ThemeData.base()` hors-ligne.

**4. Historique re-consultable — réservé premium (`0010_profiles_premium.sql`, premium/history)**
* `0010` : `profiles.is_premium` + `premium_since` (basculés plus tard par le webhook de facturation).
* `core/premium/premium_service.dart` : `isPremium()` (lecture `profiles.is_premium`, cache session, `clear()` à la déconnexion).
* `features/history/data/history_repository.dart` : `list()` (charge aussi `raw_extraction`) + `replay(billRow)` → reconstruit le `Bill` depuis `raw_extraction` (pas de re-scan, l'image est supprimée) et recalcule comparaison + offres via `compare-bill`.
* `history_screen.dart` réécrit : items **cliquables** (chevron). Premium → rejeu + `ResultScreen` (avec lettre/offres). Gratuit → **bottom sheet** d'upsell (« re-consulte toutes tes factures ») → `/premium`.
* `account_repository.signOut` vide le cache premium.

**5. Écran résultat — offres du moment affichées même si bien placé (`analysis_outcome.dart`, `result_screen.dart`)**
* `SuggestedOffer` enrichi (`label`, `monthlyPrice`, `highlight`) ; `OffersFraming` ; `parseAnalysis` lit `best_offers` (fallback `suggested_providers`) + `offers_framing`.
* `result_screen` : section « **Meilleures offres du moment** » (titre + note selon framing : économie / déjà bien placé / info), lignes d'offre avec **badge « Populaire »**, label et « dès X €/mois » si sourcé. `scan_screen` passe `offersFraming`.

**6. Notifications & pop-ups de rétention (`core/engagement/*`)**
* Logique **pure testée** (`engagement_logic.dart` + `test/engagement_logic_test.dart`) : `postScanNudge` (célébration 1re économie → upsell premium → demande de note) et `shouldRemindToScan` (relance si inactif ≥ 14 j, au plus 1×/semaine).
* `engagement_service.dart` : persistance `shared_preferences` (compteurs scans/lettres, dernière économie, dates, flags note/célébration).
* `engagement_nudges.dart` : dialogues (célébration 🎉, upsell premium contextualisé) + **demande de note native** (`in_app_review`, no-op propre si indisponible) + **bannière « reviens scanner »** (SnackBar avec action).
* Câblage : `scan_screen.recordScan(savings)`, `letter_screen.recordLetter()`, `main_shell` déclenche le pop-up post-scan au retour et le rappel au chargement.
* **Deps** ajoutées : `shared_preferences`, `in_app_review` (pas de config native lourde).

**7. Suivi des dépenses + accueil (`home/domain/spending_summary.dart`, home/data, home_screen)**
* Étaye une promesse du paywall (« Suivi des dépenses ») par une vraie feature.
* Logique **pure testée** (`spending_summary.dart` + `test/spending_summary_test.dart`) : agrège les factures par catégorie, `annualizeBill` conservateur (abo mensuel ×12 ; total+période extrapolé sur 365 j ; total seul = occurrence, pas d'extrapolation) — jamais d'invention.
* `DashboardRepository` enrichi : prénom (best-effort depuis `profiles.full_name`) + synthèse dépenses.
* `home_screen` : **fix prénom codé en dur** (« Salut Valentin » → prénom réel/fallback), carte « Suivi des dépenses » (détail par catégorie pour Premium, **teaser flouté + CTA** pour le gratuit). `main_shell` fournit `isPremium`.

**8. Freemium / monétisation (`core/usage/*`, gating scan + lettres)**
* Stratégie retenue (conseil produit) : **pas de hard paywall à l'inscription** (la valeur n'est prouvée qu'après le 1er scan → mauvaise conversion + risque Apple 3.1). À la place : **freemium métré + paywall après avoir montré la valeur**.
* Logique **pure testée** (`usage_limits.dart` + `test/usage_limits_test.dart`) : `kFreeScansPerMonth=3`, `kFreeLettersPerMonth=1`, `canScan`/`canGenerateLetter`/`remaining`.
* `usage_service.dart` : compte l'usage du **mois calendaire depuis la base** (`bills`/`generated_letters` par `created_at`) → non contournable par réinstallation, lié au compte.
* Gating : `main_shell._openScan` bloque au quota et pousse le **paywall avec `savingsFound`** (aversion à la perte) ; `letter_screen._generate` renvoie vers `/premium` au-delà d'1 lettre.
* Accueil : puce « il te reste N scans gratuits ce mois » (→ CTA premium à 0). Paywall : comparatif mis en phase (« 3/mois » vs illimité).
* À suivre : facturation réelle (`in_app_purchase`/RevenueCat) + webhook → `is_premium` ; alertes de hausse de prix.

> ⚠️ Environnement de dev sans SDK Flutter : le Dart n'a **pas** été compilé localement — validé par revue + **CI** (`flutter analyze`/`flutter test`/`build_runner`). Backend node re-testé **30 ✅**.


### Vague « refonte visuelle 3.0 — papier, forêt & mascotte » (maj 2026-08-11)

Refonte visuelle transversale de l'application Flutter, sans changement de parcours métier ni d'API de composants :
* `core/theme/app_theme.dart` : passage d'un thème sombre bleu à une direction claire ivoire + encre forestière + vert de marque ; surfaces, boutons, champs, dialogues, navigation système et typographie harmonisés.
* `core/widgets/fakt_ui.dart` : fond débarrassé de la grille technique, cartes brand/premium/danger réorientées vers des surfaces papier et des verts sémantiques ; les signatures publiques sont conservées.
* `features/shell/presentation/main_shell.dart` : barre d'onglets claire, plus aérée, avec bouton scan central agrandi, bordure et ombre douce.
* `core/widgets/visual_signature.dart` et `core/widgets/savings_gauge.dart` : illustrations, graphiques et jauge alignés sur le nouveau langage clair/vert.
* `core/theme/bill_category_style.dart`, `features/home/presentation/home_screen.dart`, `core/widgets/skeleton.dart` : couleurs secondaires désaturées et surfaces codées en dur remises en phase.
* Mascotte et vert de marque conservés comme éléments identitaires principaux.

### Vague « refonte des 4 onglets — conversion & profondeur » (maj 2026-08-14)

Refonte des 4 onglets du shell (Accueil, Budget, Historique, Profil) : design plus riche (halos radiaux confinés aux cartes signature, nouvelles densités) et **poussée d'abonnement contextualisée sans agressivité**. Zéro dépendance ajoutée ; contrats des tests widget existants préservés (textes « Bonjour/économisé/247 €/Dépenses annualisées/Scan/privées », « Aucune alerte », tooltip « Ignorer », « Passer à Premium » tappable sans scroll, « Exporter mes données » visible, dialogue de suppression inchangé).

* **`core/widgets/premium_teaser.dart` (nouveau)** — `PremiumTeaserCard`, ancre de conversion partagée : dégradé or → émeraude, halos radiaux décoratifs, `PremiumBadge`, titre éditorial Fraunces, 3 bénéfices à check or, prix d'ancrage honnête (« 1,66 €/mois en annuel · 7 jours offerts », cohérent avec le paywall 19,99 €/an — 4,99 €/mois), CTA doré ; carte entière tappable (double chemin vers le paywall). Variante `compact` (bandeau titre+accroche+CTA) pour les pages denses. Paramétrable (`headline`, `subtitle`, `benefits`, `ctaLabel`, `showPrice`).
* **Accueil (`home_screen.dart`, v5)** — le geste principal **« Scanner une facture » rejoint le hero** (pill émeraude haloée + rappel honnête du quota gratuit : « il te reste N scans ce mois-ci » / « quota épuisé — Premium débloque les scans ») ; halos radiaux de profondeur dans la carte signature ; `_QuickActions` recentré sur Alertes/Partager ; lignes de dépenses enrichies d'**avatars de catégorie** colorés (`BillCategoryStyle`, pont `energie_electricite`→`electricite`) et barres teintées par catégorie ; l'ancre conversion remplace le banner par la grande `PremiumTeaserCard` (« Ne laisse plus filer tes économies »). Skeleton du hero calqué sur la nouvelle structure (CTA inclus).
* **Budget (`budget_screen.dart` / `price_alerts_screen.dart`, v5)** — hero re-stylé en carte signature (dégradé succès, halo, suffixe « / an » sur le chiffre monumental) ; `PriceAlertsScreen` accepte `isPremium`/`onGoPremium` (optionnels : route standalone et tests préservés) ; `PremiumTeaserCard` « La surveillance passe en automatique » placée **après** les alertes (elles restent l'action principale) ; `BudgetScreen` fait passer `isPremium`/`onGoPremium` depuis `main_shell`.
* **Historique (`history_screen.dart`, v5)** — statut Premium chargé en `bool?` (rendu neutre tant qu'inconnu : jamais de flash de verrou pour un membre Premium) ; `PremiumTeaserCard` « Re-consulte chaque facture » en tête de liste pour le gratuit ; **cadenas or discret** sur chaque carte facture remplaçant la flèche (le verrou se comprend avant le tap) + label sémantique adapté.
* **Profil (`settings_screen.dart`, v5)** — teaser compact « Passer à Premium » (format bandeau, compacité préservée : les tests exigent « Exporter mes données » et « Passer à Premium » visibles sans scroll) ; **réorganisation des groupes** : « Tes données » (export RGPD, session) avant « Préférences » — la conformité n'est plus un réglage secondaire.
* ⚠️ Non compilé localement (pas de SDK Flutter dans cet environnement) : validé par revue statique minutieuse ; à vérifier via **CI** (`flutter analyze` + `flutter test`).
* **Fix build Codemagic (même jour)** : le SDK `flutter: stable` récupéré frais côté Codemagic est devenu plus strict (erreurs sur du code préexistant) — `AnimatedSwitcher.layoutBuilder` reçoit désormais `currentChild` en `Widget?` → null-check ajouté dans `history_screen.dart` (calqué sur `price_alerts_screen.dart`) ; les `TweenSequenceItem` de `_AlertBadge` (`home_screen.dart`) explicitement typés `Tween<double>` (l'inférence produit `Animatable<num>`, refusé). Log analysé : seules ces 3 lignes bloquaient `build ipa`.

### Vague « polish v6 — compteurs animés, mascotte, détails éditoriaux » (maj 2026-08-15)

Seconde passe de polissage sur les 4 onglets, sans toucher aux contrats des tests widget (aucune animation infinie ajoutée sur les écrans en `pumpAndSettle` ; compteurs finis à 650 ms ; textes testés inchangés) :
* **Accueil** — `_CountUpHero` : le chiffre d'économies du hero **compte de 0 à sa valeur** (650 ms, easeOutCubic, coupé en reduce-motion) ; mascotte statique en haut à droite de la salutation ; chips Alertes/Partager rehaussées (56 px, picto teinté en cartouche) ; titre de section avec marqueur coloré (style unifié avec le Budget) ; état vide des dépenses en carte-invitation teintée brand avec picto scanner.
* **Budget** — `_CountUpHero` partagé sur l'hero (même animée) ; cartes d'alerte : flèche de tendance (hausse rouge / baisse verte) accolée au delta mensuel.
* **Historique** — champ de recherche en pill (focus émeraude 1.5), en-têtes de mois avec filet éditorial dégradé prolongeant le libellé, état vide : mascotte dans un médaillon teinté brand au lieu du logo nu.
* **Profil** — avatar mascotte dans un **anneau dégradé** (émeraude, or si Premium) ; icônes des tuiles de réglages en gradient + hairline (au lieu de l'aplat).
* ⚠️ Validé par revue (pas de SDK local) — à confirmer via CI / build Codemagic.
* **Fix tests CI (même jour)** : les 4 échecs `flutter test` venaient d'une même cause — pages v5/v6 plus hautes que le viewport de test 800×600. `home_screen` : le texte « Données privées… » remonte juste sous le hero (réassurance au point de décision, toujours visible sans scroll). `settings_screen` : `cacheExtent: 1200` sur le ListView (page courte → toutes les tuiles, dont la « Zone sensible », sont construites → `ensureVisible` fiable) + densification du teaser compact (même empreinte que le banner v4).

### Vague « nav basse + header unifiés » (maj 2026-08-15)

* **Header unique sur les 4 onglets** : l'Accueil abandonne son header custom (`_brandHeader`, `_HeaderIconButton`, `_AlertBadge` supprimés) au profit du `FaktBrandHeader` (header validé du Profil) — mascotte + wordmark + pill de statut **ACCUEIL / BUDGET / FACTURES / PROFIL** + cloche avec badge. Nouveau slot `trailing` optionnel sur `FaktBrandHeader` (badge Premium de l'Accueil). Sémantique cloche « Surveillance des prix » préservée via le tooltip du bouton (contrat de test). Historique : son header avait en plus un padding parasite (`Padding(20,4,16,0)`) — retiré, **les 4 onglets ont désormais un header strictement identique**.
* **`GlassNavBar` + `GlassPane` adaptés aux 3 thèmes (système/clair/sombre)** : la hairline blanche (invisible en clair → barre « toute blanche ») devient binaire — **blanc .16 en sombre / encre .07-.08 en clair** ; liseré supérieur atténué en clair (.08→.1 nav, .22→.14 cartes) ; alpha de surface clair de la nav rehaussé (.65→.72) pour une pill « verre crème » délimitée au lieu d'un blob blanc. Le `ThemeController` (`AnimatedBuilder` + `themeMode`) est déjà fonctionnel : toutes les surfaces verre/texte/accent suivent désormais proprement le thème système.
* **Nav claire renforcée (retour « toujours blanche »)** : le fond d'un verre blanc sur fond blanc cassé = aucune présence → la surface claire de la nav bascule sur **`surfaceLow` menthe à .78** (au lieu de `surface` blanche à .72) + encre .1 : la pill est désormais visiblement teintée, en mode clair comme sombre.
* **Détection thème infaillible (nav blanche EN MODE SOMBRE — cause racine)** : `Theme.of(context).brightness` peut diverger de l'extension de thème réellement appliquée (`FaktTheme`) sur certains appareils/états — la nav se peignait alors en « clair » sur fond sombre. **Remplacé par `theme.canvas.computeLuminance() < .35`** sur `GlassNavBar`, `GlassPane` et `FaktBackground` : la teinte dépend désormais uniquement du token réel, quelle que soit la divergence. Seule reste la construction du thème elle-même (`_buildTheme`), qui reçoit brightness en paramètre — légitime.
* **Test discriminatoire nav (même jour)** : en mode sombre la pill passe à **`surfaceHigh` quasi opaque (.9)** — si une capture la montre encore blanche, cela prouvera que le build installé n'exécute pas ce code.
* **Nav réécrite de zéro (a4f034c, solution radicale demandée)** : structure droite SafeArea→Padding→ClipRRect→BackdropFilter→contenu, hauteur/rayon constants locales (`_height=64`, `_radius=pill`), plus aucune dépendance au `FaktGlass` tiers. Couleurs strictement dérivées des tokens (`surfaceHigh` sombre quasi pleine, `surfaceLow` menthe .78 clair). **_Nav search complète réécrite** avec l'API inchangée (main_shell intact).
* **Finition graphique nav (même jour, après validation du rendu)** : liseré supérieur « bord de verre » sur la pill (aligné GlassPane), indicateur actif avec halo doux + micro-liseré émeraude (relief iOS), FAB Scan plus signant (icône 21, label 15 w900, bordure .35, glow renforcé).

### Vague « landing-v2 — refonte lancement style Ciao Energy » (maj 2026-08-18)

Nouveau site `landing-v2/` (statique pur, déployable Cloudflare Pages sans build), l'ancien `landing/` intact jusqu'à bascule :
* **Concept** : scrollytelling en 8 actes autour d'UNE facture 3D (l'objet héros) — papier brut → scan (cadre + scanline émeraude) → analyse (260 particules orbitent) → économie (convergence vers le chiffre) → actions/premium/FAQ/CTA. Textes repris de l'existant (honnêteté, TRVE/ARCEP/CRE, FAQ, prix Premium 1,66 €/mois annuel).
* **Stack statique** : Three.js r128 local (589 Ko), texture de facture 100 % procédurale (canvas 2D → texture, zéro download), IntersectionObserver pour `[data-rise]`, barre de progression, parallax pointeur inertiel.
* **Fallbacks** : `prefers-reduced-motion` ou WebGL absent → scène masquée, contenu 100 % lisible ; DPR clampé à 2 ; pause du rendu onglet caché.
* **API App Store** : placeholder `__APPSTORE_URL__` conservé (même mécanisme que le site actuel). Android/waitlist volontairement absents.
* À faire ensuite : estimateur à sliders porté, OG image, `_headers`/`_redirects`, bascule Cloudflare Pages sur `/landing-v2`.

### Vague « fiabilité : fin des chargements infinis » (maj 2026-08-16)

Retours : chargement infini après scan + squelette infini sur l'accueil.
* **Après scan — navigation d'abord, effets de bord ensuite** : la boîte de dialogue **permissions système iOS** (`requestPermissions`) était **awaitée AVANT** d'ouvrir le résultat → tant que l'utilisateur ne répondait pas : écran « Analyse en cours… » infini. Désormais la navigation vers le résultat part immédiatement ; `_afterScan()` (recordScan, permissions, rappels, notification hausse) part en `unawaited` en tâche de fond.
* **Timeouts réseau** : `uploadDocument` 45 s, `analyze` 75 s, `historyForCategory` 20 s — messages d'erreur en français + état « Réessayer » au lieu d'un spinner éternel.
* **Accueil — plus de squelette infini** : `dashboard.fetch()` borné à 20 s et en cas d'échec `MainShell` bascule `loadFailed` → le hero affiche un **état d'erreur avec bouton « Réessayer »** (`_HeroError`, même coque verre) au lieu de rester sur les skeletons. HomeScreen reçoit `loadFailed` (défaut `false`, contrats des tests de chargement préservés).
* **Résultat — comparaison honnête** : `_ComparisonBars` affiche désormais « Montants indisponibles pour cette facture. » quand les deux valeurs sont nulles/absentes (au lieu de deux pistes vides confondues avec un chargement infini).
* **Dashboard — résiliation par bloc (cœur du sujet)** : `DashboardRepository.fetch()` n'échoue plus **en bloc** quand UNE source (`savings_actions` OU `bills`) échoue (RLS/réseau) — chaque ressource a sa valeur par défaut, l'accueil affiche les vrais chiffres reçus (jamais de squelette infini), avec un hint discret « Chiffres partiels » (`DashboardSummary.partial`) plutôt qu'une fausse image complète. Renforce les garde-fous déjà posés (timeout 20 s + carte Réessayer).
* **Instrumentation diagnostic** : version+build affichés en pied du Profil (`package_info_plus` : « v1.0.0 (83) » — atteste la version réellement installée) ; la carte d'erreur de l'accueil expose le **motif exact** de l'échec (timeout/RLS/réseau, 140 car. max). Plus d'itérations à l'aveugle : une capture sous la carte suffit pour nommer la cause.
* **`GlassNavBar` alignée sur le matériau verre unifié** : hairline blanche .16 (au lieu de `borderStrong`), **liseré supérieur** dégradé blanc (bord de verre signature des cartes), indicateur d'onglet actif renforcé (fond .16 + bord .32 + glow), labels 11 pt plus lisibles. API inchangée (`main_shell` intact).

### Vague « scan : choix de la source d'abord » (maj 2026-08-15)

Retour utilisateur : le bouton Scan ouvrait la caméra **immédiatement** — on veut d'abord le **choix « caméra OU fichier »** (PDF/photo déjà reçue, sans imprimer pour scanner). Tout existait déjà côté `ScanScreen` (`_buildChoice` : « Scanner maintenant » / « Importer un fichier » PDF/JPG/PNG/HEIC) mais le routeur court-circuitait avec `autoStart: true`.
* **`app_router.dart`** : `/scan` → `ScanScreen()` (le choix s'affiche toujours en premier ; `autoStart` reste dispo pour un éventuel deep-link « scanner tout de suite »).
* **`_ScanSourceCard`** passée au verre (`GlassPane`, accent émeraude sur le choix recommandé) + titre de carte `Flexible` (anti-overflow).

### Vague « accélération build Codemagic » (maj 2026-08-15)

Optimisations `codemagic.yaml` (le build repartait de zéro à chaque fois) :
* **Cache inter-builds** : `$FLUTTER_ROOT/.pub-cache` (packages), `$HOME/.cocoapods` (specs), `ios/Pods` + `ios/.symlinks` — `pub get` et `pod install` passent de minutes à secondes quand `pubspec.lock`/`Podfile.lock` sont inchangés (estampillage par contenu).
* **Suppression de l'artifact `.xcarchive`** (centaines de Mo uploadés à chaque build) — on garde l'IPA + les logs Xcode.
* **Flutter épinglé** (`3.47.0` au lieu de `stable`) : la chaîne stable bougeait → retéléchargement du SDK/image + risque de casses de compat (déjà vécu avec `currentChild`/`Tween<num>`). Bump conscient et testé.
* `pod_repo_update: false` retiré ensuite (champ refusé par le validateur Codemagic « extra fields not permitted » — config telle qu'actée) ; `max_build_duration: 60 → 30`.
* **Cache allégé** : `$HOME/.cocoapods` retiré des chemins de cache — c'est le dépôt **complet** des specs CocoaPods (plusieurs Go) et le download/extract (~5 min) coûtait plus cher que le `pod install` évité. Restent `$FLUTTER_ROOT/.pub-cache` + `ios/Pods` + `ios/.symlinks`, au rapport gain/coût favorable.
* **TestFlight interne** : `submit_to_testflight: true` soumettait à la **révision bêta EXTERNE** (Apple exige alors le formulaire « Test Information » : feedback e-mail + contact — build bloqué APRÈS un upload pourtant réussi). Passé à `false` : l'upload arrive sur App Store Connect et la distribution interne se fait en 1 clic (ou auto si la distribution automatique du groupe interne est activée). Béta externe = réactiver + remplir le formulaire.
> À surveiller : la VALIDATION du premier build avec cache (Codemagic), puis la durée réelle comparée.

### Vague « base neutre + profil v7 » (maj 2026-08-15, retour TestFlight)

Constat sur capture : **trop de vert** partout (fond, surfaces, badges), hiérarchie noyée ; stats d'engagement tronquées (« 2 j de s… »).
* **`app_theme.dart`** — la base sombre passe d'une encre **verte** à une **ardoise neutre** (`canvas 0B0E10`, surfaces/bordures/muted neutralisés, sous-ton vert à peine perceptible). L'émeraude (économies, actions) et l'or (Premium) sont désormais les **seules couleurs de sens** — le vert retrouve sa portée. Accents, mode clair et contrats de tests inchangés (aucun test n'affirme de couleur).
* **`settings_screen.dart` (v7, structurel — pas cosmétique)** — la carte dorée « vitrine » de MyFakt+ est remplacée par une vraie **section Abonnement** : plan actuel (« offre actuelle : Gratuit/pill limites réelles `3 scans · 1 lettre / mois` vs statut Premium institutionnel badge or), raison factuelle du passage à Premium, CTA compact. Parfum structurel : `premium_teaser.dart` reste l'ancre des autres onglets. Rangée de stats en **chips Wrap à largeur naturelle** (anti-troncature : « scans illimités », « N jours de série », « membre depuis N j »).
* **`settings_screen.dart` (v8, même jour)** — la page passe à **UN héros unique** : `_MembershipHeroCard` fusionne identité (avatar en anneau + pastille Premium), plan actuel (`_PlanPill` : Gratuit neutre / Premium or), stats d'engagement et action d'upgrade (gratuit : ligne factuelle des limites + CTA doré « Passer à Premium » ; premium : statut vérifié). Finition « carte bancaire » (sheen diagonal, hairline). Les groupes deviennent de simples listes : « Tes données » (avant Préférences, incluant export/sign-out), « Préférences » (thème, notifications, **parrainage déplacé ici**), « Zone sensible ». Widgets morts supprimés (`_ProfileCard`, `_FreePlanBlock`, `_PremiumStatusTile`).
* **`settings_screen.dart` (v9, glassmorphism iOS — même jour)** — nouvelle surface privée `_GlassPane` (BackdropFilter 18 + surface translucide + hairline + blob d'accent flouté sous le verre ; repli opaque si reduce-motion) : la carte membre, les listes groupées (`_GlassSettingsGroup`) et la Zone sensible (tintée danger) passent en **verre dépoli** façon iOS (l'app est iOS-only) — l'aura émeraude du fond FaktBackground filtre à travers. Palette et structure inchangées (pas de washing : c'est le matériau qui parle, pas la couleur). ⚠️ Incident : un remplacement PowerShell sur Windows a corrompu l'UTF-8 (accents) — restauré via `git checkout` et réappliqué proprement.
* **v9 intensifiée (retour utilisateur « plus transparent, plus voyant »)** : alpha de surface .55→**.38** (dark), blob d'accent .35→**.55** + second blob opposé .30, hairline blanche .10→**.16**, ajout d'un **liseré supérieur** dégradé blanc (le « bord de verre » signature iOS) — appliqué aussi aux groupes sans accent.
* **Verre généralisé à TOUS les onglets (v10)** — `_GlassPane` promu composant partagé **`core/widgets/glass_pane.dart` → `GlassPane`** (settings passe sur le partagé, `_GlassPane` privée supprimée). Hero **Accueil** (+son squelette, coque commune `_heroShell`), hero **Budget**, et tous les **`PremiumTeaserCard`** (Accueil, Budget, Historique — blobs or floutés sous le verre) passent au verre. Halos locaux devenus redondants supprimés (`_HeroHalo`, `_HeroGlow`, `_Halo`).
* **Uniformité totale demandée (« tout identique partout »)** — **`FaktCard` elle-même devient du verre** (`GlassPane`), API publique inchangée : les tons mapent sur le matériau (`brand`/`premium`/`danger` = blobs + hairline teintée, `danger` en plus teinte rouge, `neutral`/`raised` = verre sobre). Conséquence systémique : **TOUTES** les cartes de l'app — lignes de factures, cartes d'alertes, sections financières, lettres, résultat, paywall, groupes de réglages (`FaktSettingsGroup`) — partagent le même verre iOS ; `GlassPane` reçoit `borderColor` optionnel pour les hairlines de tons. Chips d'actions rapides et carte-invitation de l'accueil basculées aussi. Décision perf (flou réservé aux héros) révisée à la demande explicite : unicité du matériau prioritaire.
> Effet visible sur la nav glass, toutes les cartes et les fonds d'écran (tous token-driven) : base neutre + accents émeraude/or.

### Vague « facturation Premium réelle + alertes de hausse de prix » (maj 2026-07-01)

Branche la **monétisation réelle** (achats intégrés) et une **feature produit** clé du paywall (alertes de hausse de prix). Backend node re-testé **38 ✅** ; migrations rejouées sur Postgres jetable (**OK**) + trigger vérifié fonctionnellement.

**1. Facturation Premium réelle (`in_app_purchase` + webhook)**
* **Migration `0011_premium_billing.sql`** : colonnes `premium_product_id`, `premium_expires_at`, `premium_platform` sur `profiles` + **garde-fou de sécurité** : trigger `guard_premium_columns` qui **neutralise toute écriture des colonnes premium par un rôle non-`service_role`** (sinon la policy `own_profile` de 0001 laisserait un client s'auto-déclarer premium). Vérifié en base : `authenticated` ne peut PAS s'accorder le premium ; `service_role` oui ; les autres champs (`full_name`) restent éditables sans toucher au premium.
* **Logique pure `_shared/entitlement.ts`** (+ `entitlement.test.ts`, **8 tests node**) : identifiants produit (`myfakt_premium_monthly`/`_yearly`), `planForProduct`, `parsePurchaseRequest` (valide plateforme/produit/reçu, alias `product_id`/`purchaseToken` tolérés), `addMonths` (débordement fin de mois géré), `entitlementFor` (échéance nominale +1 mois / +1 an), `isActive`.
* **Edge Function `validate-purchase/index.ts`** : identifie l'appelant par son **JWT** (jamais par le body), valide le corps, (⚠️ `verifyWithStore` = squelette à durcir : vérif crypto Apple/Google en prod), puis bascule `is_premium` via **service_role** (autorisé par le trigger). CORS + pattern identiques à `delete-account`.
* **Logique pure Dart `core/billing/purchase_logic.dart`** (+ `test/purchase_logic_test.dart`) : miroir des identifiants, `productIdForPlan`/`planForProductId`, `shouldDeliver` (livre seulement un achat/restauration abouti d'un produit connu), `shouldComplete` (finalise tout sauf `pending`).
* **Service I/O `core/billing/billing_service.dart`** : wrap `InAppPurchase` (query produits, `buyNonConsumable`, `restorePurchases`, écoute du `purchaseStream`). Sur achat abouti → appelle `validate-purchase` → `PremiumService.refresh()` → callback `onPremiumGranted`. Erreurs remontées via `onError`.
* **Câblage** : `main_shell` démarre le service (`initState`), branche `_subscribe(plan)` sur `buy(plan)` (fin du « Premium bientôt disponible ») + SnackBars succès/erreur, `dispose`. **Bouton « Restaurer mes achats »** ajouté au paywall (exigence Apple), câblé sur les 2 paywalls (onglet + quota). Dep `in_app_purchase: ^3.2.0`.

**2. Alertes de hausse de prix (`core/price_watch/*`)**
* **Logique pure `price_increase.dart`** (+ `test/price_increase_test.dart`) : `monthlyEquivalent` normalise une facture en **équivalent mensuel** avec sa **base** (`subscription` | `periodNormalized` | `rawTotal`) ; `detectIncrease` compare la facture courante à la **précédente de la même catégorie**, en ne comparant QUE des montants de même base, et n'alerte qu'au-delà de seuils significatifs (**≥ +5 % ET ≥ 1 €/mois**) — pas de fausse alerte sur du bruit. Choisit la facture antérieure la plus récente ; ignore la courante et les postérieures.
* **Repo I/O `features/price_watch/data/price_watch_repository.dart`** : `historyForCategory` (24 dernières factures de la catégorie, RLS → seulement les siennes).
* **UI** : `scan_screen` calcule la hausse après analyse (non bloquant) et la passe à `ResultScreen` ; **bannière ambre « Hausse de prix détectée »** (+X €/mois, +Y %, ~X €/an) affichée en tête de résultat. Distinction produit : la **détection au scan** est immédiate ; la **surveillance 24/7** (alertes proactives en fond) reste le palier Premium.

> ⚠️ Non compilé localement (pas de SDK Flutter ici) : Dart validé par revue + **CI**. Vérifié localement : **38 tests node ✅** (dont 8 entitlement), **migrations 0001→0011 appliquées sans erreur** + **trigger premium testé** sur cluster Postgres jetable.
> À suivre (prod) : durcir `verifyWithStore` (vérif reçu Apple/Google côté serveur) ; créer les produits dans App Store Connect / Play Console ; webhooks store→`validate-purchase` pour les renouvellements/annulations ; surveillance de hausse en tâche de fond (cron + notifications) pour le palier Premium.

**3. Sources d'offres enrichies (`0012_providers_offers_more.sql`)**
* +26 lignes fournisseurs RÉELS (sites officiels **vérifiés par recherche web**), idempotent (`on conflict (name, category)`), `monthly_price` toujours NULL (règle « jamais inventer »). Total : **77 fournisseurs** (élec 14, mobile 14, gaz 7, internet 6, auto 10, habitation 11, santé 8, banque 7). Ajouts : élec (Engie, Ilek, Wekiwi, Elmy, Enercoop, Iberdrola, EkWateur), gaz (Ilek, Wekiwi), mobile (Orange, SFR, Bouygues, La Poste Mobile, NRJ Mobile, Cdiscount Mobile), assurances (Matmut, Macif, GMF, Groupama, Lemonade). **Vérifié** : migrations 0001→0012 rejouées sans erreur sur Postgres jetable.

**4. Notifications locales (`core/notifications/*`)** — honore la promesse paywall « alerte à chaque hausse » + « surveillance 24/7 »
* **Logique pure `notification_planner.dart`** (+ `test/notification_planner_test.dart`) : `priceIncreaseNotif` (titre/corps depuis un `PriceIncrease`), `rescanReminderNotif`, `shouldNotifyIncrease` (anti-spam, écart min 7 j), constantes (`kRescanReminderDays=30`).
* **Service I/O `notification_service.dart`** (`flutter_local_notifications` + `timezone`) : `init` (plugin + fuseau **UTC** — planification inexacte, pas de plugin natif de fuseau, pas de permission « alarmes exactes »), `requestPermissions` (contextuel, iOS + Android 13), `showPriceIncrease` (immédiat), `scheduleRescanReminder` (**rappel « re-scanne » à +30 j, marche app fermée** = surveillance passive), `cancelAll`.
* **Câblage** : `main` initialise le service ; `scan_screen` demande la permission au 1ᵉʳ scan, (re)programme le rappel à chaque scan, et notifie immédiatement une hausse détectée. `account_repository.signOut` annule les notifs.
* **Natif** : `POST_NOTIFICATIONS` (AndroidManifest) ; `UNUserNotificationCenter.delegate` (AppDelegate iOS). Deps : `flutter_local_notifications: ^17.2.3`, `timezone: ^0.9.4` (API zonedSchedule/permissions **vérifiée** sur pub.dev 17.x).
* Honnêteté : la vraie « surveillance 24/7 » côté serveur (push quand un fournisseur augmente ses tarifs) nécessite FCM/APNs + cron — mais MyFakt ne connaît un nouveau prix **que** si l'utilisateur re-scanne, donc le **rappel planifié** de re-scan EST le mécanisme de surveillance pertinent (une push serveur ne remplacerait pas le scan).

> ⚠️ Notifications désormais **en place** (notifications locales). Reste (option future) : push serveur via FCM/APNs pour des relances hors app plus riches.

### Vague « parrainage » (maj 2026-07-01)

Acquisition virale : chaque utilisateur a un **code de parrainage** ; un filleul le saisit → **+30 j Premium pour les deux** (récompense côté serveur, `service_role`).
* **Migration `0013_referrals.sql`** : `profiles.referral_code` (unique, généré par trigger `set_referral_code` + backfill des profils existants via `gen_referral_code` = md5/random, 6 hex majuscules), `profiles.referred_by`, table **`referrals`** (1 filleul = 1 parrainage, `unique(referred_id)`) + RLS lecture parrain/filleul (écriture service_role only). **Vérifié** sur Postgres : migrations 0001→0013 OK, codes 6-hex uniques générés à l'insert.
* **Logique pure `_shared/referral.ts`** (+ `referral.test.ts`, **8 tests node**) : `normalizeCode`, `isValidCodeFormat`, `redeemBlockedReason` (garde-fous : code invalide / inconnu / auto-parrainage / déjà parrainé), `grantReferralPremium` (**prolonge** l'expiration existante, ne raccourcit jamais).
* **Edge Function `redeem-referral`** : filleul identifié par JWT, garde-fous, insert `referrals` + `referred_by`, récompense les **2 côtés** (prolonge Premium via colonnes premium, autorisé par le trigger de 0011). Récompense = `REFERRAL_REWARD_DAYS` (30, ajustable).
* **Flutter** : logique pure `core/referral/referral_code.dart` (+ test : normalise/valide/message de partage), `ReferralRepository` (mon code, nb filleuls, `redeem` avec messages d'erreur lisibles), **écran Parrainage** (`/parrainage`) : hero, mon code (copier + partager via `share_plus`), saisie d'un code (si pas déjà parrainé), compteur de filleuls. Entrée **« Parrainer un ami »** dans les Réglages.
* **Vérifié** : `flutter analyze` clean, **110 tests Flutter ✅**, **46 tests node ✅**.
* À suivre (prod) : déployer `redeem-referral` ; option deep-link (`io.fakt://parrainage?code=`) pour pré-remplir le code à l'installation.

### Refonte design / UI-UX (maj 2026-07-01)

Refonte progressive **sans changer la palette** (thème landing + mascotte conservés) — on pousse le **mouvement** et la cohérence. Vérifié à chaque phase : `flutter analyze` clean + **110 tests** (SDK Flutter installé dans l'env de dev → compilation Dart réelle).
* **Phase 1 — Fondations** : tokens `AppRadius`/`AppSpace`/`AppShadows`, thèmes `card`/`bottomSheet`/`snackbar`, gradient d'ambiance. Widgets réutilisables **`Pressable`** (enfoncement + **retour haptique**) et **`Skeleton`** (shimmer de chargement).
* **Phase 2 — Navigation & accueil** : barre d'onglets animée (icône active agrandie, libellé, **indicateur glissant**, haptique), FAB scan avec halo ; accueil : skeleton du héros au chargement, haptique quota, **pull-to-refresh**.
* **Phase 3 — Scan → Résultat** : analyse animée (mascotte + **halo qui pulse**, remplace le spinner), statuts en fondu (`AnimatedSwitcher`), **haptique** de succès + de célébration.
* **Phase 4 — Historique / Paywall / Parrainage** : historique en **skeleton** au chargement + **état vide avec la mascotte** ; sélection d'offre du paywall en `Pressable` ; haptique copier/partager du parrainage.
* **Phase 5 — Transverses** : transitions de route fade-through (scan/premium/parrainage), **route `/premium` branchée sur le vrai achat** (fin du placeholder « bientôt disponible »), pull-to-refresh accueil.
* Reste (itérable selon retours visuels) : polish réglages, empty states restants, éventuelle évolution de palette si souhaitée.


### Reste à faire (pistes)

**Caméra de scan custom MyFakt (polish — plus tard)** ⭐
* Objectif : remplacer le scanner **natif Apple** (`cunning_document_scanner` / VisionKit, non personnalisable) par une **caméra in-app aux couleurs MyFakt** (viseur, cadre-guide animé, bouton capture branded — cf. maquette landing), **MAIS aussi performante que le natif**.
* Contrainte clé : le natif redresse/recadre la facture (perspective + bords) → ça aide beaucoup l'IA. Une caméra custom doit donc **conserver cette qualité** (option « 🅲 ») :
  - Plugin `camera` pour l'UI custom (CameraPreview + overlay cadre/coins + flash + capture).
  - **Détection de bords + correction de perspective** : intégrer OpenCV (ex. `opencv_dart`/`scan`/`edge_detection`) ou MLKit document scanner, pour égaler VisionKit. Sinon la lecture IA chute sur photos de travers.
  - Pipeline conservé : capture → recadrage/redressement → `_compressForUpload` (déjà là) → `uploadDocument`.
* Décision (2026-06-30) : garder le **natif pour la bêta** (qualité de lecture précieuse, fraîchement débloquée) ; coder la caméra custom **après** validation de l'extraction sur plusieurs factures. Permission `NSCameraUsageDescription` déjà en place.

**Données / back-office**
* `market_prices` : énergie/gaz/mobile ✅ (`0003`, mobile corrigé TTC par `0007`), internet/assurances ✅ (`0006`). Reste : rafraîchir les valeurs périodiquement (TRVE fév/août, prix repère gaz mensuel, observatoires ARCEP/assurance).
* Remplacer les `affiliate_url` de `0005_providers_seed.sql` (sites officiels) par de **vrais liens d'affiliation** avant la prod.
* Étoffer le golden set (objectif 30→200 vraies factures anonymisées) ; 6 cas dont 1 image réelle aujourd'hui. Brancher `evaluate.py --gate 0.95` en CI **live** (secret `GEMINI_API_KEY` + `golden_set.json` présent).

**Déploiement (infra — nécessite réseau/secrets, non faisable hors-ligne)**
* Déployer les 3 Edge Functions (`extract-bill`, `compare-bill`, `delete-account`) + `supabase secrets set GEMINI_API_KEY`.
* Créer le bucket Storage privé `bills` (policies dans `0004`) + configurer le deep link `io.fakt://login-callback`.
* Build local **OK** (Flutter 3.44 installé) : `flutter create .` (android/ios générés), `build_runner` + `flutter analyze` (0 issue) + `flutter test` (52 ✅) — voir « App rendue buildable ». Reste : **lancer sur un vrai appareil / build cloud** (pas de Mac).

**Conformité / juridique**
* Compléter les champs `[…]` de la politique de confidentialité (raison sociale, contacts, durées) et la faire relire par un juriste. (§2 « lien magique » déjà corrigé.)
* Héberger la politique de confidentialité à une URL publique (requise par Apple).

**Lancement / store**
* Brancher la landing aux vrais liens App Store + déployer.
* Préparer les captures d'écran App Store (écran « économie » en avant) + vidéo de prévisualisation.

**Fait récemment** (ne plus reprendre) : MVP UI complet (home, auth, onboarding, scan, result, history, lettre, correction, **réglages**) · redirection `/onboarding` si profil incomplet ✅ · **suppression de compte (RGPD/Apple) ✅** · déconnexion ✅ · migrations 0001→0005 ✅ · projet Supabase lié ✅.

### Refonte settings_screen + paywall_screen « data-first » (maj 2026-09-07)
* **`features/account/presentation/settings_screen.dart`** (v10) : carte membre compacte, groupes fonctionnels resserrés (« Données & Compte », « Préférences »), séparateurs plus fins, hiérarchie typo nette. Palette bleu acier/slate respectée (zéro violet/indigo). Contrats de tests préservés (e-mail, export, déconnexion, suppression confirmée, premium CTA).
* **`features/premium/presentation/paywall_screen.dart`** (v10) : comparatif encapsulé dans `GlassPane`, section ROI en verre accent primary, plans avec surfaceLow translucide et glow réduit, trust icons en muted. MaxWidth resserré à 680. Mode embedded avec header `FaktBrandHeader(status: 'PREMIUM')` + fond `FaktBackgroundTone.premium`. Tests widget inchangés (comparatif, offres, aversion perte, plan par défaut, sélection mensuel).
* Identité visuelle alignée sur la landing-v2 fintech utilitaire : matériau > décoration, densité d'information, lisibilité maximale.

### Refonte identité visuelle — suppression mascotte/glow/confettis (maj 2026-09-07)
* **`core/widgets/fakt_brand.dart`** refactorisé : suppression de `FaktMascot`, `_MascotPainter`, `_IdleBob`, `MascotHero` et du helper `_glyph`. `FaktLogo` devient un glyph « € » typographique dans un carré arrondi (couleurs thème, variante monochrome via `filled`). Identité sobre, scalable, zéro CustomPaint.
* **Références migrées** : `home_screen.dart` (`FaktMascot` → `FaktLogo`), `login_screen.dart` et `onboarding_screen.dart` (`MascotHero` → `FaktLogo`). Plus aucune référence à la mascotte dans `lib/`.
* **Glow/confettis** : non présents dans `fakt_brand.dart` ; les effets restants (`AppShadows.glow`, `_ConfettiPainter` de `result_screen.dart`) sont hors périmètre de ce fichier (à traiter séparément si demandé).
* Validé : `search_files FaktMascot|MascotHero|_IdleBob` = 0 résultat dans `lib/`.

### App rendue buildable (`flutter create .`) + animations résultat (maj 2026-06-27)
* **`flutter create .` exécuté** (org `io` → applicationId/bundle `io.fakt`) : dossiers natifs **`android/`** et **`ios/`** générés. L'app est désormais *lançable* (plus seulement compilable en tests). `lib/` intact.
* **Nettoyage post-create** : `test/widget_test.dart` (test compteur par défaut référençant un `MyApp` inexistant) **supprimé** (il aurait cassé `flutter test`). `analysis_options.yaml` (créé par flutter create, active `flutter_lints`) configuré pour **désactiver les règles de style `info`** (`prefer_const_constructors`, `prefer_interpolation_to_compose_strings`, `prefer_const_literals…`, **`constant_identifier_names`** — les enums snake_case `telecom_mobile`/`assurance_auto`… sont délibérés, miroir du contrat JSON/SQL). → `flutter analyze` reste à **0 issue**.
* **Config native pour un lancement fonctionnel** : deep link **`io.fakt://login-callback`** (retour du lien magique Supabase) ajouté à `AndroidManifest.xml` (intent-filter VIEW/BROWSABLE) et `ios/Info.plist` (`CFBundleURLTypes`) ; **`NSCameraUsageDescription` + `NSPhotoLibraryUsageDescription`** ajoutés (iOS crashe au scan sans elles).
* **Animations portées sur l'écran résultat** (`features/result/presentation/result_screen.dart`, repris du prototype) : `_SavingsHero` passé en **StatefulWidget**. Quand il y a une économie (`!wellPositioned && savings>0`) : **compteur animé** (0 → montant, `TweenAnimationBuilder` 700 ms easeOut), **halo qui pulse** (`pulseGlow`) et **9 confettis** projetés depuis le centre (`CustomPainter` `_ConfettiPainter`, contrôleur 1100 ms). Cas « bien placé » reste statique. **Zéro dépendance ajoutée**.
* **Validation réelle** : `flutter analyze` = **0 issue**, `flutter test` = **52 ✅** (dont les 5 tests de l'écran résultat — animations finies, `pumpAndSettle` OK).
* ⚠️ **Lancement appareil bloqué localement** : `flutter doctor` → **Android SDK absent** + **Visual Studio absent**. Chrome dispo (web) mais `cunning_document_scanner` est mobile-only (scan KO sur web). Pour tourner sur un vrai téléphone : installer **Android Studio** (SDK Android) ou compiler iOS sur **Mac**.
* **Mascotte étendue à l'accueil + au scan** : `BobbingMascot` (idle animé, déjà dans `core/widgets/fakt_brand.dart`) remplace l'icône générique de [home_screen.dart](flutter/lib/features/home/presentation/home_screen.dart) et s'affiche pendant l'analyse de [scan_screen.dart](flutter/lib/features/scan/presentation/scan_screen.dart) (au-dessus du spinner, comme l'overlay du prototype). Avant elle n'était que sur login/paywall. `flutter analyze` 0 issue, **52 tests ✅**.

### Flutter installé + validation réelle + logo/mascotte portés (maj 2026-06-27)
* **Flutter 3.44.4 installé** (`C:\Users\LS\flutter`). Première compilation réelle : `flutter analyze` = **0 issue**, `flutter test` = **52 ✅**, `build_runner` OK.
* **Bugs latents corrigés** (jamais compilés avant) : `FileOptions` masqué par un `show` (`scan_repository`), collision `ComparisonResult`/`flutter_test` (2 tests → `hide`), `withOpacity`→`withValues`, `anonKey` déprécié (ignore + note).
* **Logo + mascotte portés en CustomPaint** (`core/widgets/fakt_brand.dart`, **zéro dépendance**, « € » via `TextPainter`) : `FaktLogo` (loupe + €), `FaktMascot` (personnage menthe), `BobbingMascot` (idle animé), `FaktWordmark`. Intégrés à l'écran de connexion (mascotte animée + mot-symbole), au paywall, à l'**accueil** et à l'**écran de scan** (mascotte pendant l'analyse).
* **Rendu vérifié visuellement** via un golden jetable (puis supprimé) : formes confirmées (mascotte mignonne, logo net) ; le texte apparaît en rectangles **uniquement en test** (police Ahem) — OK en vrai.
* Paywall passé en `SingleChildScrollView` (tout construit) + tests ajustés (`ensureVisible`), login test en `pump()` (animation en boucle).

### Report design Flutter + lisibilité du scan (maj 2026-06-26)
* **Thème Flutter refait** (`core/theme/app_theme.dart`) : palette précise (bg profond, menthe, cyan, or Premium, danger), `AppColors.brandGradient`, thèmes composants (AppBar, FilledButton/OutlinedButton arrondis, champs `filled`, Divider, SnackBar), échelle typo. Source unique du design.
* **Paywall Flutter** (`features/premium/presentation/paywall_screen.dart`) : hero Premium dégradé, 5 avantages, offres mensuel/annuel (toggle), CTA essai 7 j. Route `/premium` + entrée « Passer à Premium » dans les réglages. Piloté par callback `onSubscribe` (à brancher sur in_app_purchase/RevenueCat). **3 tests widget**.
* **Lisibilité du scan** (`features/scan/domain/scan_quality.dart`, **pur + 5 tests**) : `assessScanQuality()` → `ok` / `review` (à vérifier) / `retake` (illisible → recadrer), à partir de la **taille** (pré-upload) et des **confiances** du modèle (post-analyse). Câblé dans `scan_screen` : photo trop petite ou illisible → message « recadre… » + « Réessayer », sinon correction ou résultat.
* **Prototype** : flux de lisibilité démontré (indicateur « Facture lisible », bouton « Photo floue » → écran « Reprendre la photo », « Lecture incertaine » → correction). Vérifié dans l'aperçu.
* ⚠️ Flutter non compilable ici (SDK absent) ; code idiomatique, tests en CI.

### Refonte design v1 du prototype (maj 2026-06-26)
Direction : fintech sombre + vert menthe, chaleureuse et ludique. Tout dans `prototype/index.html` :
* **Logo** (SVG `#logo-mark`) : loupe + € sur carré arrondi menthe (scan + argent) + mot-symbole « Fakt. ».
* **Mascotte** (SVG `#mascot`) : petit personnage menthe à ventre €, yeux/joues/sourire — réutilisée (login, overlay d'analyse, paywall) avec **animation d'idle « bob »**.
* **Animations** : entrée en cascade (`pop-in`) sur le login, **compteur animé** de l'économie + **confettis/pulse** (`celebrate`) sur le résultat, micro-interaction `:active` sur les boutons, dégradé d'ambiance (`glow-bg`).
* **Paywall** « Fakt Premium » : écran dédié (5 avantages, sélecteur **mensuel 2,99 € / annuel 19,99 € −44 %**, CTA essai 7 j) + entrée « Passer à Premium » dans les réglages.
* Vérifié par inspection (mascotte/logo rendus, paywall navigable, toggle plan, `celebrate`+9 confettis). ⚠️ Capture d'écran non dispo dans cet environnement → à valider visuellement dans l'aperçu. **v1 itérable** (couleurs/mascotte/forme à affiner selon retours).
* À reporter ensuite dans la vraie app : `app_theme.dart` + écran paywall Flutter + assets logo/mascotte.

### Migration du moteur IA : Anthropic → Google Gemini (maj 2026-06-26)
Raison : démarrer **sans budget** (palier gratuit Google AI Studio + 300 $ de crédits Google Cloud).
* **`extract-bill/index.ts`** : appel Claude (tool-use) remplacé par **Gemini** (`generativelanguage.googleapis.com`, modèle `gemini-2.0-flash`) avec **sortie JSON forcée** (`responseSchema` miroir du contrat v1.0). Validation Zod + `businessValidate` **inchangées**. Secret : `GEMINI_API_KEY`.
* **`eval/run_extraction.py`** : `call_anthropic` → `call_gemini` (même prompt, `responseSchema`). Reste le **miroir exact** de la prod. Vérifié (`--mock` + éval + 7 tests harnais OK).
* **CI** : secret `GEMINI_API_KEY` (au lieu d'`ANTHROPIC_API_KEY`).
* **Docs/landing** : `docs/01` (Gemini vision, JSON forcé), `docs/06` §4/§5 + `landing/confidentialite.html` (sous-traitant = Google Gemini). ⚠️ **Confidentialité** signalée : le palier **gratuit** d'AI Studio peut réutiliser les données pour améliorer le service ; passer en **payant/Vertex AI** pour la confidentialité maximale avant la prod.
* Le modèle reste **interchangeable** (Gemini/GPT-4o/Claude) — l'éval (KPI #1) sert à arbitrer le meilleur sur le golden set.

### Prototype remis en phase (maj 2026-06-26)
* **`prototype/index.html`** : ajout de la tuile **« Exporter mes données »** dans les réglages (ordre identique à la vraie app : Compte → Export → Déconnexion → Suppression) et de l'**avertissement « valable qu'après 1 an de contrat »** sur l'écran lettre. Vérifié dans l'aperçu navigateur.

### README & docs synchronisés (maj 2026-06-26)
* **`README.md`** remis à jour : badge CI, mention prototype, arborescence complète (docs 01-09, migrations 0001-0007, eval/marketing/prototype/.github), `db push` applique tout, `market_prices`/`providers` **seedés par migrations** (plus de « a_renseigner »), nouvelle section **Tests & CI**, checklist actualisée.
* **`eval/README.md`** : ajout `run_extraction.py` (miroir d'extract-bill) et `test_evaluate.py`.

### Versionnement (maj 2026-06-26)
* **Dépôt git réparé et poussé** : le `.git` était incomplet (pas d'`objects`) → réinitialisé sur `main`, **commit initial `9e24946`** (81 fichiers). `.gitignore` durci (secrets, données réelles d'éval, caches Python). **Poussé sur GitHub** : `origin` = https://github.com/LSSHRT/Fakt.git (le snapshot distant obsolète « Add files via upload » a été remplacé par force-with-lease). La CI GitHub Actions s'exécute désormais à chaque push.

### Design finalisé — identité visuelle par catégorie (maj 2026-06-29)
Dernière passe de design : donner une **identité visuelle cohérente** à chaque type de facture (avant : libellés gris dupliqués dans plusieurs écrans).
* **Source unique** `core/theme/bill_category_style.dart` : `BillCategoryStyle` = **libellé + icône + couleur** par catégorie (électricité ⚡ or, gaz 🔥 corail, mobile 📱 cyan, internet 📶 bleu, assurances 🚗🏠 violet/teal, mutuelle ❤️ rose, banque 🏦 indigo, eau 💧 bleu clair…). Accès par clé Postgres (`fromKey`) **ou** enum app (`of`). Helper `avatar()` (pastille ronde teintée) + liste `all` pour les menus.
* **Historique** : cartes avec **avatar coloré** par catégorie + bordure ; libellé issu de la source unique (suppression de la map locale dupliquée).
* **Résultat** : **chip catégorie** (icône + couleur) en tête d'écran → repère immédiat de la facture analysée.
* **Correction** : menu déroulant catégorie **avec icônes colorées** ; suppression de la 2ᵉ map de libellés dupliquée.
* **Onboarding** : mascotte animée (`BobbingMascot`) en tête → cohérence de marque avec login/accueil/scan.
* **Compteur d'économie animé + confettis/halo** : déjà portés du prototype vers `result_screen.dart` (TweenAnimationBuilder + `_ConfettiPainter`).
* **Validé** : `flutter analyze` **0 issue**, `flutter test` **55 ✅** (+3 tests `bill_category_style_test.dart` : couverture de toutes les valeurs de l'enum, repli sûr sur clé inconnue, ordre `all`).

### Prototype v2 — design poussé + orientation conversion (maj 2026-06-29)
Refonte du `prototype/index.html` pour **pousser à l'achat** (mécaniques de conversion) et hausser le niveau de design. Vérifié dans l'aperçu navigateur (screenshots), 0 erreur console.
* **Accueil = tableau de bord** : carte « Économies trouvées » avec **compteur animé** (166 €/an) + barre de progression, bannière premium dorée à **effet de brillance** (`promo-shine`), CTA scan proéminent, accès rapides (historique/réglages/premium).
* **Résultat enrichi** : **chip catégorie coloré** (cohérent avec `bill_category_style.dart` de l'app), sous-titre de cadrage mensuel (« soit 8,50 € chaque mois dans ta poche »), **nudge premium** verrouillé (« Garde cette économie à vie — Premium surveille ce prix »).
* **Paywall optimisé conversion** : titre **aversion à la perte** (« Tu laisses filer 166 € par an »), pastille **urgence** (offre −67% limitée), **preuve sociale** (4,8★ / +12 000 utilisateurs / 2,1 M€ économisés), **témoignage** client, **comparatif gratuit vs Premium** (5 lignes), sélecteur de plans avec ruban **« MEILLEURE OFFRE −67% »** et **cadrage prix/mois** (1,66 €/mois facturé 19,99 €/an), bandeau **ROI** (« se rembourse dès ta 1ʳᵉ résiliation »), CTA doré **essai 7 j**, ligne de **réduction de risque** (paiement sécurisé · rappel avant fin d'essai · sans engagement). Le sélecteur de plan met à jour la ligne de prix sous le CTA.
* **Historique** repensé en cartes avec **avatars catégories colorés** (miroir de l'app).
* ⚠️ Chiffres de preuve sociale **illustratifs** (prototype) — à remplacer par de vraies données avant prod (les fausses stats sont contraires aux règles App Store).

### Polish design v3 — mascotte mignonne + correction texte noir (maj 2026-06-29)
* **Bug texte noir corrigé (cause racine)** : aucune couleur de texte par défaut n'était posée → tout élément sans `color` explicite retombait sur le noir du navigateur (noms d'historique, valeurs de facture sur le résultat, colonne « Gratuit » du comparatif **illisibles** sur fond sombre). Fix : `body{color:var(--text)}` + règles dédiées (`.hist-row .t/.s`, `.cmp tbody td` atténué, `select option` sombre). Vérifié à l'écran (historique, paywall) : tout est lisible.
* **Mascotte plus mignonne** (prototype SVG **et** app Flutter `_MascotPainter`, en parité) : grands yeux pétillants (double reflet), sourcils, **grosses joues roses**, **petits bras**, sourire ouvert + langue, et une **pousse sur la tête** (métaphore : l'épargne qui grandit). Vérifié visuellement (login).
* Validé : prototype 0 erreur console ; app Flutter `flutter analyze` 0 issue, `flutter test` **55 ✅**.

### Refonte landing-v2 en style fintech utilitaire (maj 2026-09-07)
* **`landing-v2/index.html`** entièrement refactorisée : passage d'un style editorial/fashion (Fraunces serif, fond #0B0E10, accents mint/gold, canvas Three.js) à un style **fintech utilitaire** sobre et fonctionnel.
* **Palette** : fond bleu nuit profond `#040C14`, cartes `#0A1622`, accent vert fintech `#00D68F`, texte `#E8ECF1` / `#8B9BB0`. Zéro violet/indigo par défaut.
* **Typographie** : remplacement de Fraunces (serif) par **DM Sans** (sans-serif géométrique) + **JetBrains Mono** pour les données/chiffres/KPI. Lisibilité maximale, tonalité dashboard/outils financiers.
* **Fond** : grille CSS subtile (64px) avec masque radial remplace le canvas Three.js animé → zéro dépendance JS lourde, chargement instantané, style data/platform.
* **Composants restylés** : header avec bordure basse, chips/tags en mono, cartes sources/data avec bordures fines, KPI économie en monospace, estimateur style formulaire fintech, pricing table épurée, FAQ compacte.
* **Structure HTML/CSS** conservée (sections act, split, data-rise, marquee, phones CSS) pour compatibilité avec `app.js` existant. Animations et interactions inchangées.
* **Poids** : ~29 Ko (vs 28 Ko avant), zéro asset externe ajouté.

### Honnêteté & UX — suppression du faux + dédoublonnage (maj 2026-06-29)
Retours utilisateur appliqués (ne rien afficher de faux, clarifier la source des offres, pas de doublons) :
* **Fausse preuve sociale supprimée** : retrait des étoiles « 4,8 · 12 000 utilisateurs » (login), de la barre de stats bidon (4,8/5 · +12 000 · 2,1 M€) et du **faux témoignage** « Léa M. ». Le paywall s'appuie désormais uniquement sur des leviers **honnêtes** : aversion à la perte basée sur **les vraies économies calculées** de l'utilisateur (166 €), comparatif gratuit/Premium, ROI, réduction de risque (essai 7 j, annulable). Conforme aux règles App Store.
* **Fausse urgence retirée** : « Offre de lancement −67% · se termine bientôt » → « **−67% avec l'abonnement annuel** » (chiffre réel = 19,99 €/an vs 4,99 €/mois, sans fausse échéance).
* **Offres après scan = honnêtes sur la source** : la feuille « Offres à comparer » précise que les prix sont **indicatifs, issus de références publiques (ARCEP, CRE, tarifs officiels), à vérifier chez le fournisseur**. (Mécanisme réel : tables `market_prices` + `providers` seedées de sources publiques, à rafraîchir périodiquement — pas de flux temps réel ; une vraie API de comparaison/affiliation viendra plus tard, cf. docs/04 & README §6.)
* **Doublons de boutons supprimés** : l'accueil avait à la fois les icônes barre (historique/réglages) **et** des pastilles « Historique/Réglages/Premium ». Pastilles retirées (historique/réglages via la barre, Premium via la bannière). CSS mort nettoyé (`.quick`, `.social`, `.quote`, `.stars`).
* Vérifié à l'écran (accueil sans doublon, paywall sans faux, feuille d'offres). 0 erreur console.

### Prototype v4 — montée en gamme pro (maj 2026-06-29)
Demande : « plus professionnel, plus attirant, plus structuré, plus d'animation, plus poussé ». Refonte du `prototype/index.html`, vérifiée à l'écran (screenshots), 0 erreur console.
* **Typo pro** : police **Inter** (Google Fonts), antialiasing, letter-spacing serré, fond du body en dégradé radial.
* **Structure = barre d'onglets** (navigation principale, pattern mobile standard) : Accueil · Factures · **bouton scan central flottant (FAB)** · Premium · Réglages, avec onglet actif animé + masquage auto sur les écrans « poussés » (scan/résultat/lettre/correction/login/onboarding). Supprime définitivement les doublons (les icônes barre + chevrons « retour » des écrans-onglets sont retirés).
* **Animations** : (1) **entrée en cascade** des éléments à chaque changement d'écran (`triggerReveal`), (2) **ligne de scan lumineuse** qui balaie la facture + coins qui pulsent, (3) **jauge circulaire d'économie animée** sur le résultat (anneau dégradé `stroke-dashoffset` + compteur « −28% moins cher »), (4) **ambiance d'orbes floutées** dérivant lentement (vert sur l'accueil, or sur le paywall), (5) micro-interactions (survol/pression sur cartes, plans, boutons), (6) compteur d'économies + barre déjà présents.
* **Profondeur pro** : ombres colorées douces sous les cartes/boutons (hero, dash, premium-hero, CTA), reliefs `inset`, hover lift sur les lignes d'historique/plans.
* **Accueil** épuré : barre réduite au wordmark « Fakt. », navigation déléguée aux onglets.
* Validé : 0 erreur console ; jauge/onglets/cascade/scanline OK aux captures.

### App Flutter — portage de la structure pro du prototype (maj 2026-06-29)
La vraie app reprend désormais la structure du prototype (barre d'onglets + jauge + animations + paywall conversion).
* **Coque à onglets** `features/shell/presentation/main_shell.dart` : `IndexedStack` (Accueil · Factures · Premium · Réglages) + **barre d'onglets custom avec bouton scan central flottant** ; les écrans poussés (scan/résultat/lettre) s'ouvrent par-dessus sans barre. Routeur simplifié : `/` → `MainShell`, routes `/history` & `/settings` supprimées (devenues onglets), `/scan` & `/premium` conservées (push).
* **Accueil = tableau de bord** (`home_screen.dart` réécrit) : synthèse **réelle** via `dashboard_repository.dart` (somme `savings_actions.estimated_savings` + nb de factures), compteur animé, barre de progression, bannière premium dorée, CTA scan. Plus d'icônes de nav en doublon (déléguées aux onglets).
* **Jauge circulaire animée** `core/widgets/savings_gauge.dart` (CustomPaint + AnimationController, anneau dégradé `SweepGradient` + compteur « −X% moins cher ») intégrée au hero du résultat (pct = économie / coût annuel).
* **Animations d'entrée** `core/widgets/reveal.dart` (`FadeSlideIn` + `staggered()`) appliquées en cascade sur l'accueil.
* **Paywall conversion** (`paywall_screen.dart` réécrit) : accroche **aversion à la perte basée sur les vraies économies** (`savingsFound`, sinon accroche neutre — honnête), comparatif Gratuit/Premium, plans 4,99 €/mois vs 1,66 €/mois (19,99 €/an, ruban « MEILLEURE OFFRE »), bandeau ROI, réduction de risque ; drapeau `embedded` (onglet sans flèche retour). Le shell injecte `savingsFound` réel dans l'onglet Premium.
* Validé : `flutter analyze` **0 issue**, `flutter test` **56 ✅** (test paywall mis à jour aux nouveaux prix + test surface haute pour le résultat).

### Déploiement backend Supabase (maj 2026-06-29)
Projet lié `oekfkpqxacliyzxzisbm`. **Backend en production** :
* Migrations `0001→0007` appliquées (schéma, RLS, prix marché, providers, policies Storage).
* Edge Functions déployées : `extract-bill`, `compare-bill`, `delete-account` (upload via API, sans Docker).
* **Moteur IA** : passerelle **compatible OpenAI kimchi.dev** (secrets `OPENAI_API_KEY` / `OPENAI_BASE_URL=https://llm.kimchi.dev/openai/v1` / `OPENAI_MODEL=minimax-m3`, vision). Choix provisoire faute de budget (Google bloque les clés SA via `iam.disableServiceAccountKeyCreation` ; Vertex+crédits 300€ à activer plus tard quand la règle d'org sera levée — code déjà prêt). ⚠️ RGPD : tiers sans DPA connu → OK test, à remplacer avant vrais utilisateurs.
* Bucket `bills` (privé) créé ; redirect URL `io.fakt://login-callback` ajoutée.
* Restent avant soumission App Store : **build cloud (Codemagic)** + **landing/politique de confidentialité hébergées**.

### Fix scan « Maximum call stack size exceeded » (maj 2026-06-30)
Au scan, `extract-bill` renvoyait **500 « Maximum call stack size exceeded »** : `btoa(String.fromCharCode(...buf))` (ligne 289) étalait **tous les octets de l'image** comme arguments → dépasse la pile sur les grosses images. Fix (commit `b5894c3`, déployé) : `bytesToBase64()` encode par **blocs de 32 Ko**. Effet **immédiat côté serveur** (pas de rebuild). Combiné à la compression app (à venir au rebuild), double sécurité.
* **Moteur IA confirmé** : Gemini AI Studio palier **payant** (RGPD ok), clé sur projet `gen-lang-client-0711640727` avec **258 €** de crédits (valides jusqu'au 24/09/2026). Modèle `gemini-2.0-flash` (~0,0003 €/scan). Modèles récents dispo si besoin : `gemini-2.5-flash` (meilleur raisonnement) / `gemini-2.5-flash-lite` (le moins cher, pensé pour le volume) — surchargeables via secret `GEMINI_MODEL`.

### Automatisation des prix de référence (maj 2026-06-30)
Fonction Edge **`refresh-market-prices`** (déployée) + planification cron mensuelle (`supabase/cron_setup.sql`). Principe respectant la règle d'or (**jamais d'invention**) : la fonction **FETCH** des sources officielles (élec TRVE / gaz CRE via secrets `GAS_PRICE_SOURCE_URL` / `ELEC_PRICE_SOURCE_URL` renvoyant `{value:€/kWh}`), **valide** la fourchette plausible (élec 0,10-0,40 ; gaz 0,05-0,30) avant écriture, et **fail-safe** (rien écrit si source absente/aberrante). Sans source configurée → joue le rôle de **veilleur de péremption** (signale les `valid_from` > 180 j). Testée OK (skip propre sans source). Cron : activer pg_cron+pg_net (Dashboard → Extensions) puis exécuter `cron_setup.sql`.
* **GAZ AUTO-RAFRAÎCHI EN PROD** (commit `5afb9fa`) : la fonction parse le **XLSX officiel Open Data CRE** (`OPEN_DATA_GRDF.xlsx`, feuille « Historique PRVG moyen », colonne TTC €/MWh ÷ 1000), valide la fourchette, met à jour `gaz`. Vérifié : 0,15280 → **0,16421 €/kWh** (juillet 2026), source officielle, **zéro invention**. Secret `GAS_PRICE_SOURCE_URL` branché sur le XLSX CRE. Reste à activer le cron (pg_cron+pg_net + `cron_setup.sql`) pour le mensuel auto. **Élec aussi auto** (commit `ea77ef7`) : `fetchElecFromCre` parse le CSV CRE `Option_Base.csv` (ligne en vigueur, 6 kVA → `PART_VARIABLE_TTC`). Vérifié en prod : élec **0.19398** + gaz **0.16421** €/kWh, sources officielles CRE. Secrets `GAS_PRICE_SOURCE_URL` (XLSX) + `ELEC_PRICE_SOURCE_URL` (CSV) branchés. **Élec + gaz = 100 % auto** (reste à activer le cron mensuel via `cron_setup.sql`).
* **Limites assumées** : automatisable pour les prix **réglementés** (élec/gaz). Pour mobile/box/assurances (ARCEP/observatoires) → pas d'API propre, semi-manuel. Pour les **offres du moment** → curation ou affiliation (pas d'auto fiable). Catégories `banque`/`assurance_sante`/`eau`/`energie_duale` : comparaison équitable difficile (variabilité âge/conso) → laissées en extraction-seule tant qu'une source fiable n'est pas vérifiée (pas d'invention).

### Tunnel scan complet validé + débogage moteur (maj 2026-06-30)
**Premier scan réussi de bout en bout** : scan → compression → Gemini → catégorie → comparaison → écran économie. Suite de fixes serveur (tous déployés, **sans rebuild app**) :
* `b5894c3` — encodage base64 par blocs (stack overflow grosses images).
* `749bf1d` — modèle défaut `gemini-2.5-flash` (2.0-flash retiré par Google → 404). Secret `GEMINI_MODEL` à unset/aligner.
* `bee2edf` — `extract-bill` renvoie `raw_extraction` (l'app reconstruit la facture depuis ce champ ; sans lui `category` arrivait null → erreur d'énum « A value must be provided »).
* `79fe2fc` — **suppression de l'image après extraction** (stockage minimal, anti-surstock) + **court-circuit anti-doublon** (si une facture existe déjà pour le document, on la renvoie sans re-télécharger l'image supprimée ni rappeler l'IA).
* **Facturation IA** : pot « crédits prépayés Gemini » distinct des 258 € de crédits Cloud (qui ne s'appliquent qu'à Vertex, bloqué par règle org SA key). 10 € de prépaiement ajoutés sur le projet `gen-lang-client-0711640727` → débloque les appels (429 résolu).

### Fix génération PDF lettre de résiliation (maj 2026-06-30)
Le bouton « Générer le PDF » pouvait échouer (commit `8d56816`). Deux causes traitées : (1) la **police PDF par défaut (Helvetica) plante** sur un caractère hors WinAnsi présent dans un champ saisi/extrait → on charge une **TTF Unicode** (`PdfGoogleFonts.openSansRegular`) avec repli hors-ligne ; (2) `recordGeneratedLetter` (écriture DB) était appelé **avant** `sharePdf` → si l'écriture ratait, le PDF n'était jamais partagé → on **partage d'abord**, on trace en best-effort (try/catch). Message d'erreur amélioré pour diagnostiquer si ça persiste. **Nécessite un rebuild.**

### Compression des images avant upload (maj 2026-06-30)
Pour économiser le stockage Supabase (1 Go gratuit) ET le coût IA (jetons), `scan_repository.dart` compresse l'image **avant** l'upload : `_compressForUpload` (isolate via `compute`) borne le plus grand côté à **2000 px** + JPEG qualité **85**. Choix clé : 2000 px est **au-dessus** de ce qu'un modèle de vision exploite (~1500 px en interne) → **zéro perte de compréhension**, mais fichier 5–8× plus léger. Dépendance ajoutée : `image: ^4.2.0`. Capacité multipliée par ~5-8 sur le plan gratuit. À valider au prochain build.

### Bug écrans vides après connexion (maj 2026-06-30)
Première connexion réussie (OTP) → **tous les onglets noirs** (Accueil/Factures/Premium/Réglages vides, bouton scan au centre). Cause : `MainShell` empilait **4 `Scaffold` complets dans un `IndexedStack`** (`Scaffold > IndexedStack > 4 Scaffold`) — anti-pattern où les Scaffold frères se disputent insets/MediaQuery et rendent tous vides. Tentative #1 (`44c4ead`) : `body: pages[_index]` au lieu d'IndexedStack — **n'a rien changé** (ce n'était pas la cause).
**Vraie cause trouvée** (commit `5aa3c7e`) : dans `_FaktTabBar`, le `Center` du bouton scan n'avait **aucune hauteur bornée** → il s'étirait pour remplir toute la hauteur que le Scaffold accorde à la `bottomNavigationBar` (≈ écran entier), rendant la barre **géante** et écrasant les pages à zéro (d'où FAB au centre + labels en bas + pages noires). Fix : `SizedBox(height: 56)` autour de la Row → `Center` borné, barre normale, pages visibles. FAB simplifié (suppression du `Transform.translate(-22)` qui débordait).

### Icône d'app (maj 2026-06-29)
* Logo fourni par l'utilisateur (mascotte + « MyFakt. » + slogan) → conservé en `flutter/assets/icon/logo_full.png` (usage marketing/landing).
* **Icône d'app = mascotte seule, sans texte** (recadrée du logo, 1024×1024 RGB **sans alpha** — exigence Apple, texte illisible en petit). Source : `flutter/assets/icon/app_icon.png`.
* **`flutter_launcher_icons`** configuré dans `pubspec.yaml` (`remove_alpha_ios: true`) → toutes les tailles iOS + Android générées (`dart run flutter_launcher_icons`). Remplace l'icône Flutter par défaut.

### Renommage « Fakt » → « MyFakt » + bundle id (maj 2026-06-29)
« Fakt » est **déjà pris sur l'App Store** → nom commercial retenu : **MyFakt**.
* **Nom affiché** : iOS `CFBundleDisplayName` + Android `android:label` → **MyFakt** ; `MaterialApp.title` → MyFakt ; wordmark `FaktWordmark` → « MyFakt. » ; textes de marque (paywall, bannière surveillance, lettre, export, JSON d'export + son test) → MyFakt.
* **Identifiant de lot aligné** sur l'App ID du compte développeur : iOS `PRODUCT_BUNDLE_IDENTIFIER` (Runner + RunnerTests) et Android `applicationId` passés de `io.fakt` → **`com.valentindelaunay.fakt`** (le `namespace` Android interne et le package Kotlin restent `io.fakt`, sans impact). Le scheme deep link **reste `io.fakt://login-callback`** (indépendant du bundle id, déjà configuré côté Supabase — ne pas changer).
* **Harmonisation complète** : prototype, landing (`index`, `confidentialite`, `liste-attente`), README, docs (01-09) et marketing passés à MyFakt. Les **URLs/chemins du dépôt restent `Fakt`** (`github.com/LSSHRT/Fakt`, dossier racine, `Fakt.git`) et le **scheme `io.fakt://`** est conservé — seul le nom **commercial** change.
* Validé : `flutter analyze` 0 issue, `flutter test` 56 ✅.

### Outillage dev
* **RTK (Rust Token Killer) v0.42.4 installé** (26/06/2026) — proxy CLI qui compresse les sorties de commandes avant le contexte LLM. Binaire natif Windows dans `~/.local/bin/rtk.exe` (ajouté au PATH utilisateur). Hook PreToolUse `rtk hook claude` configuré dans `~/.claude/settings.json` (global) → réécriture transparente des commandes Bash (`git status` → `rtk git status`). Vérifié fonctionnel sur Windows natif. Suivi des gains : `rtk gain`. Désinstallation : `rtk init -g --uninstall`.

### Landing hébergée sur Cloudflare Pages (maj 2026-06-29)
Objectif : héberger la landing **gratuitement** avec un **nom de domaine custom**, sans limites de bande passante (meilleur choix vs GitHub Pages/Netlify pour une app qui peut devenir virale).
* **Hébergeur retenu : Cloudflare Pages** — bande passante **illimitée**, CDN global (le plus rapide), HTTPS automatique, domaine custom gratuit, build minutes illimitées. Choix motivé par le zéro budget + durabilité (pas de plafond qui interrompt le service si le trafic monte).
* **Fichiers de config créés** dans `landing/` : `_headers` (cache 1 h) et `_redirects` (en-têtes de sécurité : `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`). Commit `de65c90`.
* **Déploiement** : projet Cloudflare Pages connecté au repo GitHub `LSSHRT/Fakt` (branche `main`, build output directory = `landing`, pas de framework, pas de commande de build). Site en ligne sur `*.pages.dev`.
* **Domaine custom** : à connecter via Custom domains dans Cloudflare Pages (CNAME vers `*.pages.dev` ou gestion auto si domaine déjà chez Cloudflare). HTTPS fourni automatiquement.
* **Formulaire liste d'attente** : la page `liste-attente.html` reste en mode dégradé (succès local simulé) tant que `SUPABASE_URL` et `SUPABASE_ANON_KEY` ne sont pas renseignés — le backend Supabase (`waitlist` table + RLS) est déjà prêt (`0002_waitlist.sql`).
* **Refonte premium de `index.html`** (maj 2026-06-30) : landing « 2026 » complète — header glass scroll-aware + menu mobile, barre de progression de scroll, fond mesh animé (3 orbes + grain), **hero en 2 colonnes avec maquette iPhone animée** (cycle Scan → Analyse → Économie toutes les 2,6 s, scanline, jauge SVG animée, chips flottants), **marquee** de catégories en boucle, étapes avec spotlight au survol, **grille bento** d'atouts, **estimateur d'économies interactif** (3 curseurs → count-up, fourchette honnête 10-15 % clairement libellée « estimation indicative »), bandeau confidentialité, **FAQ accordéon**, CTA final mascotte. Polices Inter + Space Grotesk. `prefers-reduced-motion` respecté. Aucune donnée/avis inventé (chiffres = exemples d'UI ou estimation libellée). Vérifié via snapshot DOM (0 erreur console ; screenshots en timeout à cause des animations continues, pas un bug). Nouvelles polices et JS vanilla, zéro dépendance.
* **Icône d'app agrandie + cohérence site** (maj 2026-06-30) : la mascotte était trop petite dans l'icône (grand fond sombre) → recadrée pour **remplir ~86 % du cadre** (détection bbox + crop carré, `app_icon.png` 1024 RGB), et **les 26 tailles iOS/Android régénérées** directement via PIL (Flutter absent localement). Le **site utilise désormais la même icône** : `landing/favicon.png` (192px) en favicon + apple-touch-icon + logo d'en-tête (`<img class="logo-img">`) sur les 5 pages (remplace l'ancien mark loupe+€ qui ne correspondait pas à l'app). ⚠️ L'icône sur l'iPhone ne changera qu'après un **nouveau build TestFlight**.
* **Maquette : fondu → défilement vertical** (maj 2026-06-30) : le fondu d'opacité laissait voir 2 écrans en transparence (texte superposé). Remplacé par un **push vertical** (écrans opaques, `translateY` 100%↔0↔-100% via classes `active`/`prev`) → plus aucun chevauchement. Mouvement réduit : écran résultat figé.
* **Maquette iPhone réaliste** (maj 2026-06-30) : refonte du mockup hero en vraie UI d'app — châssis avec boutons latéraux + dynamic island, **barre d'état iOS** (9:41, réseau/wifi/batterie SVG), en-tête d'app (logo MyFakt + pastille €), 3 écrans enrichis (Scan = viseur + bouton capture + hint ; Analyse = barre de progression + spinner + lignes extraites ; Résultat = chip catégorie + jauge + pavé économie + **bouton « Voir comment économiser »**), **barre d'onglets** avec bouton scan central (icônes SVG, comme l'app réelle), home indicator. Fond opaque + z-index sur l'écran actif → fondu propre sans chevauchement de texte. Vérifié visuellement (screenshot preview).
* **Landing v2 — interactions avancées** (maj 2026-06-30) : ajout d'un **spotlight curseur** sur le hero, **parallaxe 3D du téléphone** (suit la souris), **boutons magnétiques**, **titre dégradé animé** (shimmer), **bordure dégradée animée** sur la tuile feature (conic-gradient + @property), **bande de stats** (chiffres vrais : 3 étapes / 6 catégories / 100 % prix publics / 0 € — count-up au scroll), et **section comparaison animée** (barres « ta facture 94 € » vs « prix de référence 78 € » → −17 %, libellée « exemple illustratif »). Tout sous garde `prefers-reduced-motion`. Vérifié : 0 erreur console.
* **3 pages légales/support ajoutées** (maj 2026-06-30) : `support.html` (contact + FAQ — **Support URL requise par l'App Store**), `suppression-compte.html` (procédure de suppression compte/données — **exigence Apple**), `cgu.html` (CGU + mentions légales). Même charte que `confidentialite.html` (Inter, fond sombre, orbe, reveal). Reliées entre elles + dans le pied de page de `index.html`. Champs juridiques `[…]` et e-mail `support@myfakt.app` à compléter avec une vraie adresse relevée avant publication. `confidentialite.html` mis à jour (« lien magique » → « code à usage unique »).

### Build cloud iOS → TestFlight (Codemagic) (maj 2026-06-29)
Objectif : compiler et envoyer l'app sur **TestFlight sans Mac**, avant la publication App Store.
* **`codemagic.yaml`** : workflow `ios-release` (mac_mini_m2, `working_directory: flutter`), intégration ASC « MyFakt ASC API key », `ios_signing` distribution `app_store` pour `com.valentindelaunay.fakt`, groupe d'env `supabase` (`SUPABASE_URL`/`SUPABASE_ANON_KEY`) → crée `.env`, `pub get`, build_runner, build IPA signé, `submit_to_testflight: true`.
* **Correctif signature** (commit `290db83`) : l'erreur *« No matching profiles found … distribution type app_store »* venait de l'absence de profil/cert de distribution. Remplacé `xcode-project use-profiles` seul par `app-store-connect fetch-signing-files "$BUNDLE_ID" --type IOS_APP_STORE --create` + `keychain initialize` + `keychain add-certificates` + `use-profiles` → crée automatiquement le certificat et le profil App Store via la clé API ASC.
* **Correctif #2 — suppression du bloc `ios_signing`** (commit `086426d`) : l'erreur *« No matching profiles found »* persistait malgré le `--create` car le bloc `ios_signing` déclenchait la signature **automatique** de Codemagic qui cherche un profil dans le **magasin local** (vide) et plante **avant** les scripts (clé ASC jamais appelée — confirmé par « Dernière utilisation » vide côté Apple). Bloc retiré → ce sont les scripts (`keychain initialize` → `fetch-signing-files --create` → `add-certificates` → `use-profiles`) qui créent cert + profil via l'API ASC (intégration `MyFakt ASC API key`).
* **Config Codemagic validée** : mode `codemagic.yaml` actif (pas Workflow Editor), groupe de variables `supabase` (URL + ANON_KEY secure), intégration App Store Connect `MyFakt ASC API key` (Key `2V322DC7JX`, rôle Admin) présente. Le build n°6 (commit `d1bb8fd`) échouait encore à cause du bloc `ios_signing` — corrigé en `086426d`.
* **Correctif #3 — clé privée du certificat** (commit `a5d48f4`) : après suppression d'`ios_signing`, le build atteignait enfin l'étape de compilation mais échouait *« No valid code signing certificates »*. Cause (log de l'étape Signature) : un certificat de distribution existe chez Apple mais **sa clé privée est perdue** (machine de build précédente détruite → *« Cannot save Signing Certificates without certificate private key »*), donc `fetch-signing-files` ne pouvait ni l'utiliser ni en recréer. Fix : `openssl genrsa` génère une clé RSA neuve passée via `--certificate-key=@file:` → crée un **nouveau** certificat rattaché à cette clé, permettant d'assembler le `.p12`.
* **Correctif #3b — clé privée FIXE** (commit `dc7def0`) : régénérer une clé à chaque build créait un nouveau certificat à chaque fois → erreur **409 « You already have a current Distribution certificate »** (Apple limite à 2 ; 2 certs morts accumulés des builds #9 et antérieurs). Solution durable : clé privée RSA **fixe** stockée en **secret Codemagic** `IOS_DISTRIBUTION_PRIVATE_KEY` (base64, groupe `ios_signing`), décodée puis passée à `fetch-signing-files --certificate-key` → le même certificat est retrouvé et réutilisé à chaque build. Clé générée hors dépôt : `C:\Users\LS\Documents\Apple\ios_dist_key.pem` (+ `.b64`). **Action manuelle unique** : révoquer les 2 certs de distribution morts sur developer.apple.com + ajouter le secret dans Codemagic.
* **Build n°9 (`a5d48f4`) = SUCCÈS de compilation** : toutes les étapes vertes, IPA signé construit (`✓ Built IPA to build/ios/ipa (23.1MB)`), certificat + profil App Store créés via l'API (Signature iOS = 4s). **Mais** l'étape « Publishing » était vide → l'IPA n'a pas été envoyé à App Store Connect (rien dans TestFlight, « Aucun build »).
* **Correctif #4 — chemin des artifacts** (commit `4bc01c9`) : avec `working_directory: flutter`, le chemin `flutter/build/ios/ipa/*.ipa` ne matchait aucun fichier → aucun `.ipa` collecté → « Publishing » n'avait rien à envoyer. Ajout des deux variantes de chemin (`build/ios/ipa/*.ipa` **et** `flutter/build/ios/ipa/*.ipa`) pour garantir la collecte de l'IPA quelle que soit la règle de résolution.
* **Avertissement non bloquant** (log Build IPA) : *« Launch image is set to the default placeholder icon »* → l'écran de lancement (LaunchScreen) utilise encore l'image Flutter par défaut. À personnaliser plus tard (cosmétique, n'empêche pas TestFlight).
* **Build n°10 (`4bc01c9`) → TestFlight OK** : l'app est installée et lancée sur l'iPhone via TestFlight. 🎉 Premier déploiement cloud réussi de bout en bout.

### Auth : code à 6 chiffres au lieu du lien magique (maj 2026-06-30)
Problème terrain (sur l'app TestFlight) : à la connexion, le **lien magique** ouvrait Safari puis tombait sur une URL **`localhost`** inutilisable (rebond deep link fragile sur mobile), et l'e-mail Supabase par défaut était moche.
* **Bascule en OTP code 6 chiffres** (commit `25fad69`) : plus de lien à cliquer ni de deep link `io.fakt://login-callback`.
  - `auth_repository.dart` : `sendMagicLink` → `sendCode()` (sans `emailRedirectTo`, `shouldCreateUser: true`) + `verifyCode()` (`verifyOTP` type `email`).
  - `login_screen.dart` : 2e étape de saisie du code (champ centré 6 chiffres, auto-submit, autofill `oneTimeCode`, bouton « Modifier l'adresse e-mail »). Libellé bouton → « Recevoir mon code ».
  - `supabase/templates/magic_link.html` : e-mail **professionnel** aux couleurs MyFakt (fond `#0B0F14`, accent menthe `#34D399`) affichant `{{ .Token }}`.
* **À faire côté dashboard Supabase** (serveur, prend effet immédiatement) : coller le template dans Authentication → Email Templates → « Magic Link » ; régler **Site URL** sur l'URL de la landing (plus de `localhost`).
* **Correctif #5 — numéro de build auto** (commit `46a8909`) : signature (clé fixe) + upload OK, mais App Store Connect rejetait l'envoi *« bundle version must be higher than the previously uploaded version: 1 »* (un build n°1 déjà uploadé lors d'un essai). Ajout de `--build-number=$BUILD_NUMBER` (compteur auto Codemagic) → numéro unique et croissant à chaque envoi.
* **À faire** : nouveau build Codemagic (commit ≥ `46a8909`) → l'IPA doit s'uploader sans erreur → vérifier l'arrivée dans App Store Connect → TestFlight, puis retester la connexion OTP.

---

## 13. Landing page — refonte v5 (maj 2026-06-30)

Refonte ambitieuse de `landing/index.html` après audit critique (Plan agent) + veille tendances 2026 (general-purpose agent). Sept améliorations apportées :

1. **Switcher catégorie dans le hero** (`#catSwitch`) — 4 chips Énergie/Télécom/Assurance/Eau qui mettent à jour en live le mockup iPhone (fournisseur, montant, écran résultat, gauge %, save, chip flottante). Démontre la polyvalence multi-catégories d'un seul coup d'œil au lieu de la marquee passive.
2. **Section « Exemples chiffrés »** (`#exemples`) — 3 diptyques *avant/après* sourcés (Élec EDF→TotalEnergies, Mobile Orange→Free, Habitation Maif→Lemonade) avec source publique citée (Selectra, ARCEP, ACPR). Cas illustratifs, marqués comme tels, basés sur écarts marché réels.
3. **Roadmap pré-lancement** (`#roadmap`) — 4 milestones (Conception 2026-Q1 ✓ / Tech build Q2 ✓ / Beta TestFlight maintenant 🟡 / Lancement public Q3) avec points alignés sur une frise. Donne du concret sans inventer des stats utilisateur.
4. **Sources de données** (`#sources`) — 4 cartes CRE / ARCEP / ACPR / INSEE avec badge « MAJ mensuelle ». Renforce la crédibilité (point critique soulevé par l'audit).
5. **Bento enrichi** : la tuile « Comparaison au prix de référence » embarque maintenant un **mini-graphique 3 colonnes** animé (Ta facture / Moyenne marché / Mieux placée). La tuile « Lettres prêtes » affiche un **aperçu PDF stylisé** (papier blanc, badge PDF, signature, check vert). Plus de demonstration < de constat.
6. **Sticky CTA mobile** + **scroll dots desktop** — barre flottante en bas (favicon + « 100% gratuit pendant la beta » + bouton liste d'attente) qui apparaît dès qu'on quitte le hero ; pastilles latérales à droite ≥1080px qui suivent la section active.
7. **Tap-pour-rejouer** — l'iPhone est cliquable et relance le cycle d'écrans depuis le scan. Plus d'attente passive si le visiteur veut voir la séquence depuis le début.

Fichier : `landing/index.html` (1284 lignes, 83 ko, HTTP 200 vérifié). Conserve toutes les fonctions existantes (parallax 3D, magnetic buttons, count-up, FAQ, estimator…). Accessibilité : `role="tab"`/`aria-selected` sur les chips, `aria-label` sur le mockup, `aria-hidden` géré sur le sticky.

---

## 14. Landing page — refonte v6 : maquette & structure (maj 2026-07-02)

Grosse passe UI/UX sur `landing/index.html` suite au constat « la maquette c'est pas encore ça ». Diagnostic puis corrections :

**Maquette iPhone (le cœur du problème)**
1. **Vraie facture dans l'écran de scan** : l'ancienne facture abstraite (traits gris `repeating-linear-gradient`) est remplacée par un document réaliste (`.bill-doc`) — en-tête logo + titre + n° de facture, 3 lignes détaillées (abonnement / consommation / taxes), bloc « Montant à payer » surligné vert avec pulsation « détection » (`@keyframes detect`), pied de page prélèvement.
2. **La facture suit la catégorie** : le switcher hero met désormais aussi à jour le document scanné (EDF / BOX / MRH / EAU, lignes et totaux cohérents avec les écrans analyse/résultat). Avant, on « scannait » une facture EDF même en mode Télécom.
3. **Cycle d'écrans ralenti** 2,8 s → 4,2 s + **points d'étape** (`#scrDots`, CSS `.scr-dots` existant mais jamais utilisé) synchronisés sous l'écran ; tap sur le téléphone = rejeu propre (reset + reflow forcé) avec réarmement du timer.
4. **Animations de l'écran Analyse réparées** : les `.ana-row` (fadeUp) et la barre de progression ne se jouaient qu'une fois au chargement, hors écran — jamais visibles. Scopées sur `.scr.active` → elles rejouent à chaque passage.
5. Inclinaison 3D adoucie (rotateY −13° → −10°) + parallax recalibrée.

**Structure & honnêteté**
6. **Bloc « Comparaison animée » supprimé** (barres 94 €/78 €) : triple redondance avec la tuile bento mini-chart et les cas réels. Flux resserré : Étapes → Cas réels → Bento.
7. **Roadmap remise d'aplomb** : « Automne 2026 : Livré » alors qu'on est en juillet 2026 → Printemps 2026 (moteur, livré) / Juin 2026 (TestFlight, livré — conforme au build n°10 du 2026-06-29) / Maintenant (comparaison, offres, lettres) / Fin 2026 (App Store). Contradiction « eau à l'étude » vs chip Eau du hero corrigée.
8. **Stat band** : « 3 étapes » (faible) → « < 1 min du scan au verdict ».
9. **Mobile : le titre avant la maquette** — suppression de `.phone-stage{order:-1}` ; la proposition de valeur et le CTA arrivent en premier.

**Accessibilité & nettoyage**
10. **FAQ au clavier** : `<q>` (mauvaise sémantique) → `<button class="qbtn">` avec `aria-expanded` + `:focus-visible`.
11. Chips catégorie : `role="tab"/aria-selected` (pattern tablist incomplet) → `aria-pressed` (toggle buttons).
12. **Bug reduced-motion corrigé** : avec `prefers-reduced-motion`, les lignes d'analyse restaient à `opacity:0` (animation tuée) → forcées visibles ; scanline masquée.
13. **Magnetic buttons supprimés** (translation au survol qui entrait en conflit avec le `translateY` du hover et faisait « fuir » les CTA) ; CSS mort retiré (`.shutter`, `.bill-head`, tout le bloc `.cmp*`).
14. Nav : lien « Exemples » ajouté.

Vérifié dans le navigateur (serveur `landing`, port 4321) : facture réaliste au scan, bascule télécom OK (BOX / 59,00 €), 3 dots, 5 boutons FAQ `aria-expanded` fonctionnels, `.cmp` absent, aucune erreur console, mobile = titre d'abord. Reste connu : pas d'`og:image` (nécessite une image dédiée + le domaine définitif).

---

## 15. Dépôt git re-réparé + push + état des lieux (maj 2026-07-02)

* **`.git` local avait de nouveau disparu** (2e fois). Re-raccroché à l'historique distant sans perte : `git init -b main` → `remote add origin` → `fetch` → `git reset origin/main` (les fichiers locaux deviennent le diff). Identité locale : `LSSHRT <LSSHRT@users.noreply.github.com>`.
* **Poussé sur GitHub** (`b51f867..232d945`) : commit `c25d18f` (durcissement store_verify + CI, travail précédemment non commité, 60 tests node ✅) + commit `232d945` (landing v6).
* **Constat prod (supabase CLI)** : migrations **13/13 synchronisées** ; fonctions déployées = `extract-bill`, `compare-bill`, `delete-account`, `refresh-market-prices`. ⚠️ **`validate-purchase` et `redeem-referral` ne sont PAS déployées** (achat Premium et parrainage inopérants en prod). Secrets manquants : `APPLE_SHARED_SECRET`, `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`.

---

## 16. Produit annuel renommé `myfakt_premium_yearly2` (maj 2026-07-02)

Pendant la création des abonnements App Store Connect, l'abonnement annuel a été **supprimé puis recréé** → l'ID `myfakt_premium_yearly` est **brûlé à vie** chez Apple (un ID de produit supprimé est irréutilisable). Nouveau produit créé : **`myfakt_premium_yearly2`** (groupe unique avec `myfakt_premium_monthly`, inchangé).

* Code aligné : `flutter/lib/core/billing/purchase_logic.dart` (`kProductYearly`) + `supabase/functions/_shared/entitlement.ts` (`PRODUCT_YEARLY`), avec commentaire « ne pas retirer le 2 ».
* Vérifié : 30 tests node ✅ + 6 tests Flutter `purchase_logic_test.dart` ✅ (nécessite un `flutter/.env` placeholder local — les vrais `.env` avaient disparu avec le `.git`).
* **Redéployé** : `validate-purchase` (embarque entitlement.ts) + `redeem-referral`.
* Secrets Supabase **tous posés et vérifiés** (2026-07-02) : `APPLE_SHARED_SECRET` ✅ + `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` ✅ → la vérification serveur des reçus est opérationnelle des deux côtés.
* Reste côté App Store Connect : localisations (abonnements **et groupe**), prix (4,99 € / 19,99 €), offre d'introduction 7 j gratuits ×2, capture de review. Conseil : mettre les deux abonnements au **même niveau** (niveau 1) dans le groupe.
* Puis : **rebuild Codemagic** (le build TestFlight actuel demande encore l'ancien ID annuel) → test d'achat sandbox de bout en bout.

---

## 17. Branding launch screens + og:image (maj 2026-07-02)

En attendant la propagation StoreKit (contrat « Applications payantes » signé et actif le jour même, banque + W-8BEN actifs), trois finitions livrées :

* **LaunchScreen iOS débranded → MyFakt** : `LaunchImage` 1x/2x/3x régénérées (tuile arrondie de la mascotte, 132 pt) + fond du storyboard passé de blanc à `#0B0F14`. Corrige l'avertissement Codemagic « default placeholder icon ».
* **Launch screen Android** : `launch_background.xml` (+ variante v21) → fond `#0B0F14` + mascotte centrée (`mipmap-*/launch_image.png` générés en 5 densités) ; `NormalTheme.windowBackground` forcé sombre dans `values/` et `values-night/` (supprime le flash blanc avant la 1re frame Flutter).
* **og:image landing** : `landing/og.png` (1200×630, généré par script PIL : halos verts/cyan, titre, tuile mascotte) + balises `og:image`/`og:url`/`twitter:image`/`canonical` pointant sur `https://myfakt.fr/`. Vérifié servi en local (200, image/png).
* **ROADMAP.md** rafraîchie : l'UI des « offres à considérer » était marquée « à brancher » alors qu'elle est livrée (result_screen : liste d'offres, badge, prix, lien, discours adapté) ; état IAP mis à jour (produits créés, secrets posés, contrat actif — reste le test sandbox).

Constat du test paywall (avant signature du contrat) : « Offre indisponible » venait de `queryProductDetails` vide — cause racine = contrat applications payantes à l'état « Nouveau ». Résolu par : entité juridique + DSA (en cours de vérification, non bloquant pour sandbox) + signature + banque + fiscalité. Prochain essai après propagation.

Généré par `scratchpad/gen_assets.py` (PIL) — script hors dépôt, régénérable à la demande.

---

## 18. Métriques dédiées banque (frais annuels) & eau (€/m³) (maj 2026-07-02)

Dernier chantier « à coder » de la ROADMAP hors caméra custom. Chiffres **sourcés le jour même** (règle : rien d'inventé) :
* **Banque** : frais bancaires moyens **191,90 €/an** en 2026 (+1,5 %), banque la moins chère 2,78 €/an — étude Panorabanques 2026 (99 banques).
* **Eau** : prix moyen national **4,69 €TTC/m³** (2,32 eau + 2,37 assainissement) au 01/01/2024 — SISPEA/OFB, rapport juin 2025.

Implémentation :
* **`_shared/comparison.ts`** : `metricFor` → `annual_fees` (banque, référence ANNUELLE non ×12) et `unit_price_m3` (eau, exige le volume sinon `insufficient_bill_data`) ; `annualWaterM3` ; **`isSwitchable`** (eau = false).
* **`compare-bill`** : ne crée **jamais** de `savings_action` « changement » pour une catégorie non switchable (eau = monopole local, comparaison purement informative ; toujours 0 offre, providers non seedés).
* **`extract-bill`** : contrat v1.0 étendu — `consumption.water_m3` (zod optional+default null, schéma Gemini, template OpenAI, indice de catégorie m³→eau dans le prompt) → colonne `bills.water_m3`. **Miroir d'éval `eval/run_extraction.py` aligné** (schéma + prompt).
* **Migration `0014_banque_eau_metrics.sql`** : `bills.water_m3` + 2 lignes `market_prices` sourcées (banque annual_fees FR ; eau unit_price_m3 FR, p25 NULL — pas de « meilleur quart atteignable » pour un monopole).
* **Vérifié** : 66 tests node ✅ (6 nouveaux : métriques, isSwitchable, eau avec/sans m³, banque non-×12 et bien placé). **Migration appliquée en prod (14/14)**, `extract-bill` + `compare-bill` **redéployées**.

Effet produit : une facture d'eau scannée montre « tu paies X vs 4,69 €/m³ en moyenne nationale » sans jamais pousser un changement impossible ; un relevé de frais bancaires se compare aux 191,90 €/an moyens avec les banques en ligne en offres.

---

## 19. Fix achat sandbox (StoreKit 1) + messages de comparaison actionnables (maj 2026-07-02, soir)

**Test d'achat sandbox : le paiement Apple passe** (feuille de paiement OK, contrat actif) **mais la validation serveur échouait** : `402 — statut Apple 21002` (reçu malformé).

* **Cause racine** : `in_app_purchase ≥ 3.2` utilise **StoreKit 2 par défaut** sur iOS → `verificationData.serverVerificationData` est un jeton **JWS**, que l'endpoint historique `verifyReceipt` (utilisé par `validate-purchase` avec `APPLE_SHARED_SECRET`) rejette en 21002.
* **Fix** : `main.dart` appelle `InAppPurchaseStoreKitPlatform.enableStoreKit1()` sur iOS **avant** le premier accès à `InAppPurchase.instance` (enregistrement paresseux du plugin → l'observateur SK1 est bien installé). Dépendance directe `in_app_purchase_storekit ^0.4.10` ajoutée ; `pubspec.lock` régénéré (il ne contenait pas in_app_purchase !) et commité, 110 tests Flutter ✅, analyze 0 issue. **Nécessite un rebuild Codemagic** ; ensuite « Restaurer mes achats » re-validera l'achat sandbox déjà payé. (Plus tard, migration propre : App Store Server API / vérif JWS, quand verifyReceipt sera coupé.)

**« Comparaison indisponible » : diagnostic**. Couverture `market_prices` réelle = 9/11 catégories (elec, gaz, mobile, internet, assurance auto/habitation/santé, banque, eau) ; seuls `energie_duale` et `autre` n'ont pas de référence. Les échecs viennent donc surtout de : catégorie non reconnue (`autre`), facture énergie sans kWh (échéanciers), eau sans m³.

* **Fix UX** : `ComparisonResult.reason` ajouté au modèle (freezed régénéré) et l'écran résultat affiche désormais la **cause** au lieu du message générique : catégorie non reconnue → renvoie vers « Facture mal lue ? » ; `insufficient_bill_data` → « il manque la conso/le montant, reprends une photo ou corrige » ; `no_market_reference` → « référence à venir » ; `comparison_failed` → « réessaie depuis l'historique ».
* À suivre après rebuild : demander quelles catégories sortent sur les factures en échec (si beaucoup d'`autre`, travailler le prompt de catégorisation ; le golden set à étoffer servira à ça).

---

## 20. Prompt de catégorisation armé (« autre » = dernier recours) (maj 2026-07-02, soir)

Objectif utilisateur : « qu'il reconnaisse vraiment tout ». Le prompt d'extraction ne consacrait qu'UNE ligne à la catégorisation → enrichi d'une section CATÉGORISATION complète (déployée, **effet immédiat** — pas de rebuild app nécessaire) :
* **11 catégories définies une à une** avec les fournisseurs français typiques (EDF/TotalEnergies/Octopus…, Orange/Sosh/RED/Prixtel…, Harmonie/MGEN/Alan…, BNP/BoursoBank…, Veolia/Suez/SAUR…) — le nom/logo suffit souvent à trancher.
* **Pièges explicités** : échéancier/avis d'échéance = catégorie du service facturé (échéancier EDF → electricite) ; box+mobile combinée → telecom_internet ; energie_duale seulement si élec ET gaz sur la même facture ; `document_type` echeancier/releve/facture précisé.
* **« autre » = DERNIER recours** (loyer, crèche, e-commerce…), au lieu du fallback facile.
* Miroir d'éval `eval/run_extraction.py` aligné (vérifié byte-identique) ; plomberie `--mock` OK.

Limites honnêtes restantes : un échéancier d'énergie n'a pas de kWh → la comparaison reste indisponible (message actionnable de la maj 19) ; `energie_duale`/`autre` sans référence marché. Le filet de sécurité UX = le parcours « Facture mal lue ? » (correction de catégorie).

À valider sur le terrain : re-scanner les factures en échec ; si des catégories restent fausses, les ajouter (anonymisées) au golden set et itérer sur le prompt.

---

## 21. Prix de l'eau par DÉPARTEMENT + fournisseurs nationaux (vague 3) (maj 2026-07-02, soir)

Demande : « tous les fournisseurs, toutes les catégories, toutes les villes ». Le « toutes les villes » concerne surtout l'eau (seule catégorie à prix réellement local).

**Eau : 91 départements couverts** (migration `0015_eau_prix_departements.sql`, appliquée) :
* Source : extractions officielles **SISPEA 2023 AEP + AC** (data.gouv.fr/OFB, celles du rapport national juin 2025) — les 7z/XLSX traités hors-ligne (script scratchpad), car l'API Hub'Eau v0 s'arrête à 2019.
* Méthode : prix total €TTC/m³ = D102.0 (eau potable) + D204.0 (assainissement), **moyenne pondérée par la population desservie (psdc)** des services du département. Garde-fous : composante hors [0,2;8] ignorée, ≥3 services, total plausible [1;12]. Corse→'20', DOM→'97' (aligné `regionFrom`).
* **Contrôle de cohérence : moyenne nationale pondérée recalculée = 4,74 €/m³** vs 4,69 officiel (écart 1 %). Fourchette départementale 3,56–6,47 €/m³. La ligne 'FR' (0014) reste le repli des départements absents.
* `findRef` de compare-bill essaie déjà région (préfixe postal du profil) puis FR → **aucun changement de code nécessaire**, la facture d'eau d'un Angevin se compare désormais au prix du 49.
* **Rafraîchissement futur** : `refresh-market-prices` embarque un fetch Hub'Eau paginé (D102.0+D204.0, agrégation pure `_shared/water_prices.ts`, 5 tests ✅, ajouté à la CI) avec fail-safe « rien d'écrit si <50 départements ». Aujourd'hui l'API publique s'arrête à 2019 → skip proprement ; se réactivera tout seul si Hub'Eau rattrape. Sinon : rejouer le script hors-ligne à la prochaine extraction SISPEA (annuelle).
* Bonus vérifié au passage : le cron a rafraîchi gaz (0,16421 €/kWh) et élec (0,19398 €/kWh) depuis l'Open Data CRE.

**Fournisseurs (vague 3, migration `0016`, appliquée)** : +20 acteurs nationaux, sites officiels seulement, aucun prix inventé — élec (Vattenfall, Alpiq), gaz (Gaz de Bordeaux, Dyneff, Butagaz), mobile (Syma, Auchan Télécom, Réglo Mobile, Lycamobile), internet (Nordnet — zones rurales), auto (AXA, Allianz, L'olivier, Eurofil, Acheel), habitation (Allianz), santé (Aésio, SwissLife, Groupama), banque (Nickel). Couverture : 7 à 18 fournisseurs par catégorie switchable.

Hors périmètre volontaire : les régies d'eau locales et ELD comme « offres » (monopoles — on ne propose pas un changement impossible) ; la reconnaissance des fournisseurs à l'extraction repose sur Gemini + le prompt enrichi (maj 20), pas sur une liste finie.

---

## 22. Audit de couverture des 11 catégories + bouchage des trous (maj 2026-07-02, nuit)

Audit systématique « toutes les catégories, toute la France » (11 catégories × 3 couches) :
* **Extraction (prompt)** : 11/11 ✅ (maj 20). **App** : styles + correction de catégorie 11/11 ✅ (dropdown `BillCategoryStyle.all`).
* **Références marché** : 9/11 avec référence ; `autre` = impossible par nature ; **`energie_duale` = trou réel** (aucune offre non plus).
* **Eau** : 91 départements (0015) mais manquaient 20/85/92/93/94.

Corrections livrées (migrations **0017 + 0018 appliquées en prod**, `da252b6`→) :
* **`0017_providers_energie_duale.sql`** : 8 fournisseurs duaux réels (EDF, Engie, TotalEnergies ⭐, EkWateur, Vattenfall, Wekiwi, Ilek, OHM) — un scan duale affiche enfin des offres. Pas de référence market_prices duale (deux énergies sur une facture = pas de métrique unitaire honnête) → message dédié dans l'app : « facture combinée élec+gaz, regarde les offres duales ci-dessous » (`result_screen._unavailableMessage`, analyze 0 issue, 110 tests ✅ — partira au prochain build).
* **`0018_eau_departements_v2.sql`** (remplace les lignes 0015) : **95/96 zones couvertes**. Nouvelles règles : département retenu si ≥3 services OU population ≥200 000 (grands syndicats uniques → Vendée 85 via Vendée Eau) ; **92/93/94 = moyenne du périmètre Métropole du Grand Paris** (découverte : Est Ensemble/Vallée Sud/Seneo sont rattachés au dpt « 75 » dans SISPEA, prix uniformes par syndicat → duplication honnête de la valeur 75). Contrôle national inchangé : 4,74 vs 4,69 officiel.
* **Corse ('20') : seul trou restant** — 0 service remonté dans l'extraction SISPEA 2023 → repli national FR, documenté dans la migration, rien d'inventé.

Restent hors couverture par NATURE (assumé) : catégorie `autre` (pas de référence possible) ; `p25_value` majoritairement NULL (pas de « meilleure offre » sourcée par catégorie → la ligne « Avec la meilleure offre » ne s'affiche que pour banque) ; golden set à étoffer avec de vraies factures des 11 catégories (6 cas aujourd'hui).

---

## 23. Réconciliation avec la session parallèle + migrations renumérotées (maj 2026-07-03)

Une session parallèle a poussé 13 commits (surveillance 24/7 serveur, auto-refresh télécom/assurances, catalogue France, growth, notifs…). Réconciliation faite par rebase — deux collisions résolues :
* **Numéros de migration en double** : ses `0017_price_alerts` / `0018_providers_catalog_france` entraient en collision avec mes `0017_providers_energie_duale` / `0018_eau_departements_v2` (déjà appliquées en prod) → **renumérotées 0019 / 0020**.
* **`0019_price_alerts`** échouait (`uuid_generate_v4()` inexistant sur ce cluster) → remplacé par **`gen_random_uuid()`** (natif PG13+). NB pour les futures migrations : préférer `gen_random_uuid()`.
* **Prod synchronisée 20/20** : price_alerts (RLS) + catalogue France appliqués ; `refresh-market-prices` (fusion : sources mensuelles télécom/assurances + eau Hub'Eau) et `watch-prices` **déployées**.
* Vérifié après fusion : **85 tests node** ✅ (price_watch/price_sources inclus) + **155 tests Flutter** ✅, analyze 0 issue.
* Reste côté dashboard : rejouer `cron_setup.sql` pour le job hebdo `watch-prices` (pg_cron).

---

## 24. Outil captures App Store (maj 2026-07-03)

`marketing/make_screenshots.py` : transforme des captures iPhone brutes (toute résolution) en visuels App Store **exactement 1284×2778** (iPhone 6,5") — fond MyFakt (halos verts/cyan), wordmark, bandeaux marketing de docs/10 §8 incrustés (titre + sous-titre par écran), capture arrondie avec liseré et ombre. Mode `--plain` = letterbox simple sans mise en scène.
* Convention : déposer `1.png`…`5.png` dans `marketing/screenshots_raw/` (1=Résultat, 2=Scan, 3=Analyse, 4=Lettre, 5=Accueil) → sorties dans `marketing/screenshots_appstore/`.
* Les deux dossiers sont **gitignorés** (les captures réelles contiennent des données personnelles).
* Vérifié avec une capture factice 1179×2556 (iPhone 15) → sortie conforme 1284×2778.

---

## 25. Golden set synthétique (8 catégories) + cron en migration (maj 2026-07-03)

L'utilisateur n'a pas de vraies factures de test → **golden set SYNTHÉTIQUE** : fausses factures françaises réalistes générées par `eval/make_synth_bills.py` (PIL — bandeau fournisseur, métadonnées, client fictif Jean Dupont/Angers, tableau de lignes, bloc total, mentions légales). Zéro donnée personnelle → **committées** (`eval/synth/*.png` + `eval/golden_set_synth.json`, exception .gitignore) et utilisables en CI, contrairement aux vraies factures (gitignorées).
* **8 cas couvrant les catégories manquantes** : eau (Veolia, semestrielle, 58 m³), banque (BNP relevé annuel de frais art. L.314-7), **énergie duale** (Engie élec+gaz), santé (Harmonie appel de cotisation), **échéancier** élec (EDF mensualisation, AUCUN kWh — piège voulu), internet (Freebox Pop), habitation (MAIF avis d'échéance loi Chatel), mobile (Sosh 40 Go). Montants cohérents (TTC = somme des lignes, TVA plausible).
* Plomberie validée : `run_extraction --mock` + `evaluate.py` → 8/8 catégories, 100 %.
* **Éval LIVE à lancer** (nécessite `GEMINI_API_KEY`) : `python eval/run_extraction.py eval/golden_set_synth.json preds.json --base-dir eval` puis `evaluate.py --gate 0.9`. En CI : ajouter le secret GitHub `GEMINI_API_KEY` pour un gate automatique.
* Le synthétique COMPLÈTE les vraies factures (posture officielle golden set : 30→200 vraies) — il teste la lecture/catégorisation de mises en page propres, pas les photos de travers.

**Cron planifié via migration** : `0021_cron_jobs.sql` (version migration de `cron_setup.sql`, aucun secret embarqué) **appliquée en prod** — extensions déjà actives, jobs `refresh-market-prices-monthly` (1er du mois 06:00 UTC) et `watch-prices-weekly` (lundi 07:00 UTC) planifiés. Plus rien à faire côté dashboard.

---

## 26. Durcissement pré-lancement : auth + quota serveur sur les fonctions coûteuses (maj 2026-07-03)

App **soumise à l'App Review** (~48 h). Audit de sécurité des Edge Functions avant exposition publique → deux trous fermés (déployés, **effet immédiat**, vérifiés par appel anonyme → 401) :

* **`extract-bill`** ne vérifiait PAS l'appelant (verify_jwt=false, service_role) : n'importe qui pouvait déclencher des extractions Gemini (coût) sur n'importe quel documentId. → JWT obligatoire (`parseBearer`+`getUser`, pattern validate-purchase), **contrôle de propriété** du document (404 indistinct, pas de fuite d'existence).
* **Quota serveur du palier gratuit** : le « 3 analyses/mois » n'existait QUE dans l'app (contournable → coût IA illimité). → `FREE_SCANS_PER_MONTH = 3` appliqué dans extract-bill (compte des `bills` du mois UTC ; premium illimité ; le rejeu anti-doublon ne compte pas) → 402 `quota_free_exceeded`.
* **`compare-bill`** n'avait AUCUNE auth : tout billId permettait de lire les données financières de la facture (+ création de savings_action). → JWT + propriété (404 indistinct).
* Aucun impact app : tous les appels passent par `supabase.functions.invoke` (JWT joint automatiquement) ; `watch-prices` n'appelle pas compare-bill en HTTP (logique interne) ; les crons visent refresh/watch, non touchés.

---

## 27. Rejet App Review #1 (2.1a) → compte démo + iPhone-only + délivrabilité (maj 2026-07-08)

**Rejet reçu** (iPad Air M3, iPadOS 26.5.2, build 31) : ① « OTP not received » — le reviewer n'a jamais reçu le code e-mail ; ② pas de compte démo. Cause racine commune : la review ne doit PAS dépendre de notre e-mail OTP.

Corrections :
* **Compte démo App Review** : `demo@myfakt.fr` + **code fixe 246810** (backdoor dans `auth_repository.dart` : ce couple ouvre une session par mot de passe dédié ; tout autre code suit verifyOTP normal). Compte créé par migration **0022** (insert auth.users confirmé + identité + profil 75011 + **2 factures pré-remplies** rejouables — EDF élec 94,30 €/412 kWh et Sosh 11,99 €/40 Go, exigence Apple « pre-populated content »). ⚠️ Piège corrigé par **0023** : GoTrue exige des chaînes vides (pas NULL) sur les colonnes token d'un insert manuel, sinon 500 « Database error querying schema » à chaque login. **Vérifié en prod : login REST OK.** RLS = le compte ne voit que ses données ; pas premium (l'IAP reste testable en sandbox par Apple).
* **iPhone-only** : `TARGETED_DEVICE_FAMILY = 1` (3 configs pbxproj) — le rejet venait d'un test iPad ; la v1 ne cible que l'iPhone (le scanner et les layouts sont pensés téléphone). L'app ne sera plus testée/distribuée sur iPad.
* **Délivrabilité OTP (cause du bug reviewer)** : le SPF de myfakt.fr n'inclut PAS Brevo (`v=spf1 include:spf.webapps.net ~all` seulement, malgré le TXT brevo-code) → e-mails OTP mal authentifiés → spam/rejet chez Apple. **À faire (dashboard Brevo + DNS Cloudflare)** : Senders & Domains → authentifier myfakt.fr → poser les enregistrements donnés (SPF avec include Brevo, DKIM, alignement DMARC).
* Analyze 0 issue, 155 tests ✅. **Reste : rebuild Codemagic (build 32) → App Review Information (identifiants démo) → répondre au message de review → resoumettre.**

---

## 28. CI réparée : migrations tolérantes aux environnements sans Supabase (maj 2026-07-08)

Le job « Vérification migrations SQL » rejoue toutes les migrations sur un **Postgres nu** (stub `auth.users(id)` minimal, pas de pg_cron/pg_net) → 0021 (create extension pg_cron) et 0022/0023 (colonnes réelles de auth.users, extensions.crypt) cassaient la CI alors qu'elles sont passées en prod.

Réécriture **tolérante à l'environnement** (le contenu prod ne change pas, ces versions ne s'y rejouent pas) :
* `0021` : tout dans un DO ; si pg_cron/pg_net absents de `pg_available_extensions` → `raise notice` + return (les `cron.schedule` ne sont jamais résolus). En prod : planifie comme avant.
* `0022` : garde d'entrée « `auth.users.encrypted_password` existe ? » sinon notice + return (le stub CI n'a que `id`).
* `0023` : même garde sur `confirmation_token`.
Principe pour les futures migrations touchant auth/extensions Supabase : **toujours** les écrire en DO avec garde d'existence, la CI les rejoue sur un Postgres nu.


## 29. Refonte UI/UX immersive — « intelligence calme » (maj 2026-07-15)

Nouvelle passe transversale sur l’application Flutter, centrée sur la lisibilité financière et la prochaine décision plutôt que sur la décoration seule :
* **Design system enrichi** : motion tokens unifiés (`instant`→`entrance`, courbes standardisées), nouvelle profondeur d’ombre, fond ambiant texturé sans asset ni animation permanente, primitives responsive `FaktPageFrame`, `FaktStepIndicator` et `FaktIconBadge`.
* **Accueil restructuré** : promesse raccourcie, héros économies plus hiérarchisé et accessible, progression lisible, parcours produit en 3 étapes, CTA de surveillance Premium harmonisé. Toutes les animations de compteurs respectent `disableAnimations`.
* **Navigation tactile** : barre d’onglets plus profonde, indicateur actif animé, retour haptique et action Scan centrale mieux détachée visuellement.
* **Scan guidé** : choix caméra/import transformé en deux parcours explicites, garanties de confidentialité visibles, progression Prépare → Envoie → Analyse → Décide, attente plus informative et transitions réduites si l’utilisateur désactive les animations.
* **Résultat orienté décision** : verdict et contexte avant les preuves, hero économie enrichi (équivalent mensuel), comparaison sous forme de barres, alternatives plus identifiables, prochaine étape clarifiée et dock d’action persistant (changer/lettre) pour éviter de chercher le CTA en bas de page.
* **Accessibilité / sobriété** : conservation des libellés métier, zones tactiles et sémantiques existantes, reduced motion étendu à la jauge et aux nouveaux compteurs, aucune animation ambiante infinie.


## 30. Direction graphique signature — tableau de bord financier (maj 2026-07-15)

Passe graphique transversale au-delà du polish de composants, réalignée sur le cœur produit : comprendre une facture et reprendre le contrôle de son budget.
* **Langage visuel signature** : `visual_signature.dart` repose désormais sur des grilles comptables, courbes d’évolution, histogrammes de budget, badges de métrique, suivi mensuel des prix, aperçu documentaire et progressions segmentées dessinés en Flutter natif.
* **Finance, pas espace** : suppression des scènes orbitales, constellations, réseaux de nœuds libres, icônes en orbite et radars circulaires. Les halos restent uniquement un outil discret de profondeur ; aucune métaphore spatiale ne structure l’interface.
* **Mouvement responsable** : révélation courte de la courbe et des budgets, arrêt immédiat avec `disableAnimations`, isolation en `RepaintBoundary` et absence de boucle décorative permanente.
* **Accueil / Premium** : héros économies traité comme un tableau de synthèse financier ; Premium conserve son or distinctif, avec bénéfices, potentiel réel et sélection de plan plus dimensionnelle.
* **Historique / Alertes** : historique présenté comme un registre de contrats avec progression numérotée ; surveillance structurée autour d’une évolution en €/mois et de métriques de hausse immédiatement lisibles.
* **Auth / Onboarding** : compositions immersives en deux panneaux sur grand écran, linéaires sur mobile, pour raconter Facture → Lecture → Marché → Action sans ajouter de friction au login OTP ou au code postal.
* **Réglages / Lettres** : centre de contrôle compact et document de résiliation matérialisé graphiquement ; formulaire code postal/ville adaptatif au petit écran et au texte agrandi.
* **Continuité métier** : les graphiques de fond sont abstraits et discrets ; aucune donnée décorative n’est présentée comme réelle. Prix Premium, économies, alertes, quotas, callbacks, validations et avertissements juridiques restent issus des mêmes sources et règles.


## 31. Notifications intelligentes, push serveur et centre financier (maj 2026-07-15)

Cette vague relie les alertes à des données réellement enregistrées, sans créer de montant, de date d’échéance ou de renouvellement fictif.

* **Lisibilité responsive** : les scènes financières appliquent désormais un scrim et décalent/atténuent leur dessin sous 520 px ou avec texte agrandi. Les héros, layouts auth/onboarding, accueil, historique, réglages et centre d’alertes s’empilent lorsque la largeur ou le text scaling l’exigent.
* **Préférences granulaires** : hausses de prix, économies, échéances, facture attendue, suivi de courrier et digest hebdomadaire ; seuils en pourcentage et en euros ; heures silencieuses et fuseau local. Le contrat Flutter correspond exactement à `notification_preferences` (`enabled_types`, `digest_frequency`, `price_threshold_amount`, heures SQL `HH:mm:ss`).
* **Notifications sobres** : le rappel quotidien générique est supprimé. Le digest hebdomadaire est produit côté serveur uniquement lorsqu’il résume des données réelles ; les alertes locales de hausse et rappels de scan respectent les seuils et les heures silencieuses.
* **Push iOS réel** : pont APNs natif via `MethodChannel`, enregistrement atomique du token par RPC `register_device_token`, suppression compatible RLS à la déconnexion. L’entitlement utilise `development` en Debug et `production` en Release/Profile. FCM HTTP v1 est prêt côté serveur pour un futur client Android.
* **Backend Supabase (`0024_smart_notifications.sql`)** : préférences, tokens, alertes génériques, audit de livraison, économies confirmées, suivi des lettres et historique append-only de `market_prices`. `generate-smart-alerts` produit des alertes depuis les échéances de factures, actions d’économie, suivis explicitement programmés et récurrences qualifiées par au moins trois occurrences. `dispatch-alerts` applique préférences, seuils, fuseau, quiet hours, retry/backoff et invalidation des tokens avant envoi APNs/FCM.
* **Centre d’alertes** : lecture prioritaire de `alerts` avec fallback `price_alerts`, filtres toutes/non lues/type, compteur, lecture/ignorance/action via RPC et deep-links limités aux routes autorisées. Le centre reste accessible même si une livraison push échoue.
* **Suivi financier** : échéances issues de `bills.due_date`/`engagement_end_date`, parcours économies repérées → en cours → terminées → confirmées, comparaison avant/après à partir des factures et de `market_price_history`, avec source et date visibles. Les sources indisponibles dégradent uniquement la section concernée.
* **Honnêteté produit** : `quota_reset` n’est pas activé et son réglage est désactivé tant qu’aucune date serveur fiable de renouvellement n’existe.

**Déploiement requis après fusion** : appliquer la migration `0024`, déployer `generate-smart-alerts`, `dispatch-alerts` et la nouvelle version de `watch-prices`, puis configurer `SMART_ALERTS_CRON_SECRET` (Edge Functions), les secrets Vault `smart_alerts_cron_secret` et `project_url`, `APNS_KEY_ID`, `APNS_TEAM_ID`, `APNS_PRIVATE_KEY`, `APNS_BUNDLE_ID`, `APNS_ENVIRONMENT=production` et, pour Android futur, `FIREBASE_SERVICE_ACCOUNT_JSON`. Un test APNs sur iPhone signé et un build TestFlight restent nécessaires : ils ne sont pas reproductibles dans le sandbox Linux.


## 32. Signature iOS APNs automatisée (maj 2026-07-16)

Le build Codemagic échouait car `Runner.entitlements` demandait `aps-environment=production`, alors que le profil App Store récupéré pour `com.valentindelaunay.fakt` ne contenait pas la capacité Push Notifications.

* **Xcode aligné** : la cible Runner déclare désormais `com.apple.Push` dans `SystemCapabilities`, en cohérence avec l’entitlement et l’enregistrement APNs natif.
* **App ID aligné avant signature** : le workflow Codemagic retrouve l’identifiant Apple exact, vérifie si `PUSH_NOTIFICATIONS` est actif et ne l’active via l’API App Store Connect que si nécessaire.
* **Profil régénérable** : l’activation invalide l’ancien profil côté Apple ; `fetch-signing-files --create --delete-stale-profiles` récupère ou crée ensuite un profil App Store compatible avec `aps-environment`.
* **Aucun retrait fonctionnel** : les notifications push distantes restent actives ; retirer l’entitlement aurait seulement masqué l’erreur de signature en cassant le canal APNs déjà relié à Supabase.

**Validation restante** : relancer le workflow `ios-release` sur Codemagic, puis vérifier que l’archive est signée et que le nouveau build arrive dans TestFlight. Le sandbox Linux ne peut ni interroger le compte Apple privé ni produire une archive Xcode signée.

## 33. Passe de finition responsive — héros et superpositions (maj 2026-07-16)

Correction transversale de la composition Flutter après revue visuelle sur téléphone et tablette, sans changement métier ni palette :
* **Héros financiers plafonnés à 760 px** et restructurés : badge, contenu éditorial et illustration partagent désormais une grille cohérente sur écran large ; sur mobile ou avec texte agrandi, l’en-tête se compacte sans créer de grande zone vide.
* **Illustrations trailing contraintes** à une zone sûre avec `FittedBox` afin que mascotte et aperçu de document ne réduisent plus la place du texte et ne débordent pas.
* **Décor financier contenu** : suppression du décalage hors cadre, graphique limité à la partie droite (56–94 %, ou 62–94 % en compact) et opacité réduite. La grille, la courbe et le symbole € ne paraissent plus accidentellement tronqués.
* **Historique adaptatif en hauteur** : héros complet uniquement quand le viewport le permet, variante condensée sous 720 px ou avec texte agrandi, champ de recherche et cartes plafonnés à 760 px pour préserver une largeur de lecture professionnelle sur tablette.
* **Paywall sans chevauchement** : le ruban « MEILLEURE OFFRE » revient dans le flux de la carte, avec le même espace réservé sur les deux offres ; suppression du `Positioned` négatif.

## 34. Refonte visuelle « Premium Fintech » (maj 2026-08-13)

Refonte transversale de l'application Flutter dans une direction **dark premium fintech** (sans mascotte), pour aligner le langage visuel avec le positionnement produit « l'app pro qui calcule tes factures ».

### Direction visuelle
* **Palette sombre navy** : canvas `#0A1020`, surfaces `#11162A`/`#161D34`/`#1F2842`, texte `#F8FAFC`, accent menthe `#4ADE80`, accent or `#F5C842` (premium), info blue `#38BDF8`, danger `#F87171`.
* **Aurore radiale menthe en haut d'écran** (tone = brand/premium/calm/danger/plain) posée sur le fond — pas de stripe décoratif permanent.
* **Cartes « verre fumé »** : surface élevée + bord hairline + halo coloré pour les tonalités `brand`/`premium`/`danger`. Glow par couleur primaire (mint, gold, danger) plutôt qu'ombres noires marquées.
* **Typographie géométrique** : system sans, font-weight 800/900, letter-spacing négatif sur les titres et chiffres. Chiffres d'économies en `tabularFigures()` pour aligner les colonnes quand le nombre de chiffres change.
* **Boutons glow** : `primary` (mint) et `premium` (gold) reçoivent un halo coloré sous le bouton ; `secondary` contour hairline ; `ghost` texte seul ; `danger` rouge plein.
* **Tab bar « verre fumé »** : coque `surfaceHigh` + bord hairline + ombre douce + glow menthe discret, bouton scan central en FAB mint avec double halo (`primary` + spread). Indicateur d'onglet actif = tint menthe + halo local.

### Suppression de la mascotte
* Toutes les références `FaktMascot`/`BobbingMascot` retirées de la base de code (scan, history, paywall, login, onboarding).
* Remplacées par **`FaktGlyphBadge`** (tuile verre fumé avec icône ou €) en hero et empty states, et **`PulsingHalo`** pour les animations d'attente (analyse scan).
* `_AnalyzingMascot` devient `_AnalyzingVisual` : halo animé + glyphe € en glow primaire au centre.

### Composants refondus (`core/widgets/`, `core/theme/`)
* **`app_theme.dart`** : `AppColors` repalette complète (dark navy + menthe/or), `FaktTheme.dark`/`light` exposés, tokens (`radius`, `space`, `motion`, `shadows`) avec `glow()` pour halos colorés. Composants Material (`FilledButton`/`OutlinedButton`/`TextField`/`IconButton`/`Switch`/`Dialog`/`BottomSheet`/`SnackBar`/`TimePicker`/`PopupMenu`) réalignés sur la palette sombre.
* **`fakt_brand.dart`** : `FaktLogo` redesiné (carré arrondi + 3 barres monétaires + glyphe € centralisé), `FaktWordmark` (mono-segment « Fakt. »), `FaktBrandHeader` (header 64 px avec badge statut), nouveau `FaktGlyphBadge` (remplace mascotte), nouveau `PulsingHalo` (attente scan). **Plus aucune mascotte.**
* **`fakt_ui.dart`** : `FaktBackground` (avec `tone`), `FaktCard` (5 tonalités dont brand/premium/danger avec halo coloré), `FaktButton` (5 tonalités + `expand` + glow), `FaktNotice` (gradient + icon container), `FaktPill` (translucide), `FaktEmptyState`, nouveau `FaktMoneyText` (chiffres tabulaires).
* **`visual_signature.dart`** : `FaktScene`/`FaktPageHero` refondus pour fond sombre (grille `withValues(alpha: .08)`, courbes glow, halo € au lieu de mascotte). `FaktMarketPulseVisual`, `FaktDocumentVisual` redesinés dark. `FaktSignalRail` step indicator surglowé.
* **`savings_gauge.dart`** : anneau secondaire mint + halo subtil derrière l'anneau primaire (sur fond sombre), label « moins cher » en or, chiffres tabulaires.
* **`skeleton.dart`** : shimmer adapté (gradient surfaceLow→surfaceHigh, pas de tons pâles qui ne fonctionnent pas sur navy).
* **`pressable.dart`** : focus border mint (`primary.withValues`). Suppression du couplage à `AppColors.accent` (couleur figée).
* **`error_screen.dart`** : halo info + bouton trusté, sur fond calm.
* **`bill_category_style.dart`** : palette néon saturée mais lisible (jaune/bleu/violet/rose/cyan) sur fond sombre, iamges par catégorie plus distinctes.

### Écrans refondus
* **`shell/main_shell.dart`** : tab bar « verre fumé » avec glow menthe, bouton scan FAB avec double halo (shadow primaire 26+60), indicateur de tab actif halé.
* **`home/home_screen.dart`** : `_SavingsHero` (gradient primary→surface + halo menthe 36 px, gros chiffre `44/900/-1.8` en `tabularFigures`), `_PremiumCard` (gradient gold→surface + halo gold 30 px), `_SavingsLoadingCard`, `_StatusRail`, `_QuickActionRow` glass.
* **`scan/scan_screen.dart`** : hero avec `FaktGlyphBadge` (icône `document_scanner`), `_AnalyzingVisual` (halo + € glow).
* **`history/history_screen.dart`** : empty state `FaktGlyphBadge` (icône `receipt_long`).
* **`premium/paywall_screen.dart`** : hero trailing `FaktGlyphBadge` (icône `workspace_premium`).
* **`auth/login_screen.dart`** + **`auth/onboarding_screen.dart`** : hero trailing `FaktGlyphBadge` (icône `lock_open`/`location_on`).
* **`account/settings_screen.dart`** : `AppColors.danger` (rouge vif sur navy) pour « Supprimer mon compte », `AppColors.premium` (or) pour Premium.
* **`price_watch/price_alerts_screen.dart`** : `FaktBackground(tone: calm)` au lieu de l'ancien `accent`.

### Validation
* `flutter analyze --no-fatal-infos` : 0 erreur (3 infos/warnings préexistants : `Radio.groupValue` déprécié Flutter 3.32, `.env` asset absent en sandbox — non causés par le refactor).
* `flutter test` : **157 tests passent ✅** (toutes les suites : bill_category_style, error_screen, home_screen, settings_screen, paywall_screen, result_screen, letter_screen, history_logic, auth_validation, notification_planner, referral_code, spending_summary…).

### Notes de continuité
* Pas de mascotte, pas de mascotte mémoire : `fact_rm_mascot` complète.
* `AppColors` reste utilisée comme fallback historique ; les écrans réfèrent à `context.faktTheme.*` quand ils ont besoin d'un thème cohérent.
* `ThemeController` (clair/sombre/système) est conservé et le mode clair (`FaktTheme.light`) propose un équivalent premium (blanc/ivoire + menthe) pour les utilisateurs qui le préfèrent.


## 35. Refonte des 4 onglets — hiérarchie éditoriale & conversion (maj 2026-08-14)

Objectif : pousser chaque onglet vers un design plus attractif, plus simple d'usage, et qui pousse à l'abonnement — en restructurant la lecture autour d'UN chiffre/UN geste par écran. Toute la plomberie (repositories, callbacks, routes, nudge premium) est conservée ; seules les présentations changent.

### Onglet Accueil (`home/home_screen.dart`)
* **Hero économie en carte signature** : salutation éditoriale + chiffre monumental `FaktHeroNumber` regroupés dans une carte gradient émeraude (rayon 26, halo), au lieu de textes posés sur le canvas.
* **Rangée de repères** sous le chiffre : factures analysées, série (streak), scans restants (« illimités » si Premium) — séparateurs verticaux, chiffres tabulaires.
* **Actions rapides** : « Scanner une facture » (bouton primaire glow) + chips « Alertes » (point rouge si non lues, le compte exact reste sur la cloche du header) + « Partager » (désactivé sans facture).
* **Barres de dépenses animées** (TweenAnimationBuilder 650 ms, désactivé si reduce-motion) avec gradient menthe.
* **Bandeau Premium enrichi** : headline bénéfice (« Ne laisse plus filer tes économies ») + sous-titre des avantages + badge or ; badge `PremiumBadge` compact dans le header si abonné.

### Onglet Budget (`price_watch/price_alerts_screen.dart`)
* **Hero Budget** : carte signature calm avec 3 KPI en un regard — alertes à traiter / économies estimées / économies confirmées (montants EUR via `eurosSmart`), `FittedBox` pour les longs montants.
* **Filtres repensés** : chips maison (`_FilterChip`, pill + icône + état sélectionné menthe) ; « Tout lire » remonté dans le titre de section ; re-taper un filtre de type actif le désélectionne (plus de chip « Tous les types »).
* **Cartes d'alerte compactes** : layout horizontal (badge icône coloré à gauche, titre + delta `+X €/mois` + pills à droite), carte entière tappable, CTA miniature `_TinyFilledButton`, actions secondaires en `IconButton` compact ; point vert « non lue » dans le titre.
* **Copy débarrassée du jargon technique** : plus de « Source : bills.due_date », « 200 plus récentes », « Fenêtre : 150 factures » — remplacés par des phrases utilisateur (« Prochains paiements et fins d'engagement. », « Ce que tes factures et le marché ont réellement fait. »).
* **Échéances en timeline** : carte fine avec barre d'accent colorée à gauche (warning si dépassée), timing en pill à droite.
* **Parcours d'économies** : stepper horizontal 4 étapes (repérées → en cours → terminées → confirmées) avec connecteurs.
* **Tendances prix condensées** : ligne unique avatar + catégorie + ancien → nouveau + delta coloré avec flèche trending.
* **Skeleton de chargement** dédié (hero + cartes) au lieu du spinner central.

### Onglet Historique (`history/history_screen.dart`)
* Header compact unique (`_HeaderBlock` : eyebrow + titre + menu de tri aligné) — supprime la double variante grand/petit écran (`FaktPageHero`/`FaktScene`).
* Recherche restylée : `filled` surfaceLow + focus ring menthe, bouton effacer.
* Listes avec padding bas 132 pour respirer sous la nav bar flottante ; états vides/erreur en `FaktEmptyState` (recherche vs zéro facture distingués par l'icône).
* Header de marque `FaktBrandHeader` (statut FACTURES) aligné avec les autres onglets.

### Onglet Réglages (`account/settings_screen.dart`)
* **Carte profil** (`_ProfileCard`) : avatar mascotte `FaktLogo` + couronne or si Premium, email, pastille « Premium actif » (glow) ou pill dorée « Débloque tout le potentiel » (CTA conversion ancré en haut de l'écran).
* Groupes réorganisés par intention : **MyFakt+** (upsell + parrainage) / **Préférences** (thème + notifications) / **Tes données** (export + déconnexion) / **Zone sensible** (suppression).
* L'upsell disparaît au profit du statut doré quand `isPremium` (nouveau paramètre passé par `MainShell`).
* Footer confidentialité (« Tes données restent privées, chiffrées… »).

### Shell
* `MainShell` passe `isPremium` à `SettingsScreen` (seul changement de signature ; tous les autres points d'appel sont inchangés).

### Compatibilité tests (verrouillée volontairement)
* Home : « Bonjour…économisé », « Dépenses annualisées », « € sur l'année · N factures analysées », « Scan », badge cloche unique « 3 », ligne « privées ».
* Alertes : « Hausse détectée », « +X €/mois », tooltip « Ignorer », « Aucune alerte ».
* Réglages : « Passer à Premium », « Parrainer un ami », « Thème », « Notifications », « Exporter mes données », « Se déconnecter », « Supprimer mon compte ».

### Validation
* SDK Flutter absent de ce poste (build via CI Codemagic) : `flutter analyze`/`flutter test` non exécutables localement — revue manuelle complète faite (imports, signatures `Pressable`/`FaktButton`/`PremiumBadge`, références orphelines, champs inutilisés supprimés). À valider par la CI au push.

### Refonte tokens.dart — style fintech utilitaire Linear/Revolut (maj 2026-09-07)
* **`flutter/lib/core/theme/tokens.dart`** réécrit pour adopter un vocabulaire visuel fintech dense et sobre (Linear / Revolut), en remplacement du style consumer-app arrondi précédent.
* **Spacing** : échelle resserrée (2→32 dp), contrôles réduits (32/40/48 dp) pour maximiser la densité d'information (listes de transactions, tableaux).
* **Radii** : bordures faiblement arrondies (4→14 dp), suppression des rayons 22+/28 dp « consumer » ; pill réservé aux chips/tags compacts. Shell/FAB/notch réduits.
* **Motion** : transitions plus rapides (120/200/280 ms), pas d'effet théâtral — perception instantanée.
* **Elevation** : ombres minimales (blur 3/12/16 dp, offsets courts), priorité aux hairlines et fonds plutôt qu'aux ombres portées Material lourdes.
* **Type scale** : tailles réduites (display 64/48/36, body 14/13/12) pour l'espace utile ; display réservé aux KPIs/montants hero.
* **Glass** : alphas plus faibles (0.45/0.55), flou modéré (σ=12), hauteur nav bar 56 dp — verre discret, contenu sous-jacent lisible.
* Documentation inline mise à jour (philosophie fintech, usage par section). API publique inchangée (mêmes noms de classes/champs, valeurs par défaut modifiées) → compatible avec le code existant sans refactor.

### Refonte app_theme.dart — style fintech utilitaire bleu acier (maj 2026-09-07)
* **`flutter/lib/core/theme/app_theme.dart`** réécrit pour s'aligner sur les tokens fintech utilitaires. Palette abandonnée : vert émeraude/or vibrant → **bleu acier/slate** (confiance, lisibilité, densité).
* **AppColors** : canvas slate froid (`#0B1120`), surfaces graduelles bleutées, accent bleu roi `#2563EB` (action primaire), premium ambre, sémantique financière stricte (success/info/warning/danger normalisés). Suppression des halos aurora néon au profit d'un radial discret.
* **FaktTheme.dark/light** : recalés sur la nouvelle palette ; mode clair blanc cassé froid / slate / bleu roi.
* **Composants** : AppBar 56 dp, boutons 44 dp (sm radius), inputs `isDense`, ListTile `dense`, cards/dialogs/snackbars aux rayons sm/md. Ombres/glow supprimés (style tableau de bord pro).
* **Typographie** : Fraunces retiré → **Inter partout** avec `FontFeature.tabularFigures()` sur les displays (chiffres alignés en colonnes). Tailles réduites (display 48/36/28, body 15/13.5/12) pour la densité.
* **Cohérence tokens** : rayons, espacements, motion et shadows alignés sur `tokens.dart` fintech. API publique inchangée → compatible sans refactor.

### Normalisation des imports Dart — package:fakt/ (maj 2026-09-07)

Remplacement de **175 imports relatifs orphelins** (`import '../../...'`) dans `flutter/lib/` par des imports absolus `package:fakt/...` pour améliorer la résilience aux déplacements de fichiers et la cohérence avec les tests.

* **Script Python** : parcours récursif de `lib/`, résolution des chemins relatifs via `os.path.normpath`, remplacement par `package:fakt/<chemin_depuis_lib>`. 173 imports convertis automatiquement.
* **Correctifs manuels** : 2 imports restants (clause `show` et ligne sans point-virgule terminal) corrigés via `sed` dans `result_screen.dart` et `main_shell.dart`.
* **Résultat** : 0 import relatif restant dans `lib/`, 212 imports `package:fakt/` au total (lib + test). Les 37 imports `package:fakt/` préexistants dans `test/` sont inchangés.
* **Validation** : SDK Dart absent du sandbox → `dart analyze` non exécutable localement. Vérification par comptage grep confirmée. Build et analyse statique à valider via CI Codemagic au push.

### Refonte complète design + structure — style fintech utilitaire anti AI slop (maj 2026-09-07)

Refonte totale du design system et de tous les écrans Flutter + landing web, en réponse à la demande « revoir de zéro, sans AI slop ni design washing ». Direction choisie : **fintech utilitaire** (Linear / Revolut).

#### Principes appliqués
- **Zéro mascotte** : `BobbingMascot`, `FaktMascot`, `_MascotPainter`, `MascotHero` supprimés définitivement. Remplacés par `FaktLogo` (glyph € typographique dans carré arrondi) + `FaktWordmark` texte seul.
- **Zéro animation décorative** : confettis (`_ConfettiPainter`), pulse/glow/halo, bobbing idle, staggered entrance, compteurs animés (`TweenAnimationBuilder`) — tout retiré. Animations fonctionnelles uniquement (spinner chargement standard Material).
- **Zéro glassmorphism** : `GlassPane`, `FaktBackground(tone:)`, aurore radiale, orbes floutées, shimmer décoratif — supprimés. Surfaces opaques, bordures fines.
- **Palette sobre** : fond blanc cassé `#FAFAFA` (light) / slate `#0B1120` (dark), accent bleu roi `#2563EB`, premium bronze `#78350F`, sémantique financière stricte (success/info/warning/danger normalisés). Zéro vert émeraude, zéro or brillant, zéro néon.
- **Typographie système** : police système uniquement (`-apple-system, BlinkMacSystemFont, Segoe UI, Roboto`), PAS de Google Fonts. Font weights 400/500/600 uniquement (jamais 700+). Chiffres tabulaires pour montants.
- **Densité informationnelle** : spacing resserré (base 4px), radii restreints (4→16px), composants compacts (boutons 44px, AppBar 56px), listes denses type tableau de bord financier.
- **Honnêteté visuelle** : pas de fausse preuve sociale, pas de badges brillants, pas de gradients dorés, pas d'urgence artificielle. L'information parle d'elle-même.

#### Fichiers modifiés (11 fichiers)
- `core/theme/tokens.dart` — palette, typo, spacing, radii, motion, shadows refondus
- `core/theme/app_theme.dart` — thème Material 3 aligné, zéro Google Fonts/glow/gradient
- `core/widgets/fakt_brand.dart` — logo glyph + wordmark uniquement (< 150 lignes)
- `features/home/presentation/home_screen.dart` — dashboard KPI dense, pas de FAB ni bannière dorée
- `features/result/presentation/result_screen.dart` — information pure, zéro célébration animée
- `features/scan/presentation/scan_screen.dart` — zone capture sobre, spinner standard, pas de mascotte
- `features/history/presentation/history_screen.dart` — liste dense type relevé bancaire
- `features/account/presentation/settings_screen.dart` — groupes fonctionnels, pas de carte profil brillante
- `features/premium/presentation/paywall_screen.dart` — comparatif sobre, pas de témoignages/urgence fake
- `features/auth/presentation/login_screen.dart` — formulaire centré minimal, pas de hero décoratif
- `features/auth/presentation/onboarding_screen.dart` — champ code postal seul, pas d'illustration
- `features/actions/presentation/letter_screen.dart` — formulaire sobre, disclaimer discret
- `features/extraction/presentation/correction_screen.dart` — champs denses, feedback inline
- `landing-v2/index.html` — HTML/CSS vanilla, zéro Three.js/mascotte/orbes, palette slate/bleu

#### Validation
- SDK Flutter absent localement → `flutter analyze` / `flutter test` non exécutables. Build et validation via CI Codemagic au push.
- Revue manuelle des imports/signatures faite par chaque agent : API publique inchangée, logique métier préservée, navigation identique.
- Landing vérifiée : 0 erreur console, HTML valide, responsive.

#### Ce qui a changé vs avant
| Avant | Après |
|---|---|
| Mascotte animée partout | Glyph € statique |
| Confettis + halo + pulse sur économie | Montant brut, fontWeight 600 |
| Glassmorphism + aurora + orbes | Surfaces opaques + bordures fines |
| Vert émeraude + or brillant | Bleu roi + bronze discret |
| Google Fonts (Inter/Fraunces) | Police système |
| Boutons 52px + glow coloré | Boutons 44px + fond plat |
| Paywall avec preuve sociale fake | Paywall avec comparatif honnête |
| Landing Three.js + mascotte SVG | Landing HTML/CSS vanilla |

## 9. Refonte design v3 — glass Apple + motion (2026-09-18)

Direction : matériau verre dépoli iOS (GlassPane/BackdropFilter), dock flottant translucide, motion partagé. Zéro logique métier modifiée.

- `core/router/app_router.dart` : transition push shared-axis X (entrant slide 24% + fade, sortant parallaxe 10% + fade 40%). Analyze OK.
- `shell/main_shell.dart` : dock flottant verre (marges latérales, flou 12, hairline blanche, ombre douce, repli opaque en reduce-motion), pill inset glissante, haptique sélectionClick. Analyze OK.
- `home/home_screen.dart` : hero, bande métrique, lignes dépense et teaser premium passés en GlassPane (teaser avec accent premium). Odomètre à rouleaux par chiffre sur le montant d'économies. Analyze OK.
- Reste à convertir : result, budget, history, scan, settings, paywall, correction, letter, referral, notifications.

## 10. Refonte glass — cycle 3 (2026-09-18, suite)

- `price_alerts_screen.dart` (onglet Budget) : hero Budget en GlassPane avec accent success, carte alerte en GlassPane (accent sémantique si non lue). Analyze OK.
- `history_screen.dart` : carte premium en verre teinté or (Pressable scale .98). Analyze OK.
- `scan_screen.dart` : carte de statut + cartes d'action Scanner/Importer en GlassPane (accent teal sur la primaire). Analyze OK.
- Reste : settings_screen, paywall_screen, correction_screen, letter_screen, referral_screen, notification_settings_screen.

## 11. Refonte glass — cycle 4 (2026-09-18, fin)

- `paywall_screen.dart` : tableau comparatif, carte ROI et cartes plan en GlassPane (accent premium si sélection). Analyze OK.
- `correction_screen.dart` + `letter_screen.dart` : coques _FintechCard en GlassPane. Analyze OK.
- `referral_screen.dart` : hero, carte code et carte redeem en GlassPane (hero accent premium). Analyze OK.
- `settings_screen.dart` : déjà en verre via FaktCard (GlassPane) — rien à convertir.
- `notification_settings_screen.dart` : importe fakt_ui (FaktCard = GlassPane) — déjà conforme.

## 12. Fix visibilité glass (2026-09-18)

- `main_shell.dart` : corps du shell enrobé dans FaktBackground (tone brand) — l'aura radiale passe désormais SOUS les GlassPane, le flou du dock et des cartes devient perceptible. Analyze OK.

## 13. Fix visibilité glass — onglets (2026-09-18)

- `history_screen.dart`, `scan_screen.dart` : fonds de Scaffold transparents — l'aurora du shell passe désormais sous les cartes verre de tous les onglets. Analyze OK.

## 14. Restructuration composition accueil (2026-09-18)

- `home_screen.dart` structure v2 : header flottant en overlay verre (BackdropFilter) au-dessus du contenu scrollable (plus de bande fixe), hero pleine largeur sous la barre. Analyze OK.

## 15. Restructuration composition Login + Scan (2026-09-18)

- `login_screen.dart` : fond aurora (FaktBackground brand), hero éditorial vertical (logo 64 + wordmark 30 + titre éditorial), formulaire en GlassPane. Analyze OK.
- `scan_screen.dart` : hero éditorial vertical (scanner monumental 76px centré, titre 22 w800), fond déjà transparent. Analyze OK.

## 16. Refonte composition Historique + Budget (2026-09-19)

- `history_screen.dart` : plus de colonne fixe — CustomScrollView en slivers (header, tri et recherche défilent avec la liste, RefreshIndicator conservé, AnimatedSwitcher conservé). Analyze OK.
- `price_alerts_screen.dart` (onglet Budget) : FaktBrandHeader passe en overlay flottant (Stack + Positioned.fill), le contenu scrolle dessous. Analyze OK.

## 17. Transition animée entre onglets (2026-09-19)

- `main_shell.dart` : IndexedStack enrobé dans AnimatedSwitcher — chaque changement d'onglet glisse + fond en 220 ms (easeOutCubic), reduce-motion respecté (fondu seul). Analyze OK.

## 18. Thème clair vert/blanc par défaut + suppression doublon Scan (2026-09-19)

- `main_shell.dart` : suppression du bouton Scan flottant (doublon de l'onglet Scan dans la nav bar), plus de FAB superposé. Analyze OK.
- `theme_controller.dart` : mode par défaut = clair (vert/blanc) au lieu de système/sombre. Le mode sombre reste disponible dans les réglages.

## 19. CTA marketing accueil (2026-09-19)

- `home_screen.dart` : hero enrichi — ligne d'incitation contextuelle + libellé dynamique (« Scanner ma facture » au premier scan, « Scanner une facture » ensuite). Analyze OK.

## 20. CTA scan dans le hero Budget (2026-09-19)

- `price_alerts_screen.dart` : bouton « Scanner ma première facture » plein largeur dans le hero Budget quand aucune économie estimée (embedded only), route /scan. Analyze OK.

## 21. CTA scan dans l'empty state Historique (2026-09-19)

- `history_screen.dart` : empty state enrichi — incitation « Analyse gratuite — résultat en moins d'une minute » + bouton plein largeur « Scanner ma facture » (48px). Analyze OK.

## 22. Fix tests accueil après refonte (2026-09-19)

- `home_screen.dart` : _OdometerChar — AnimationController déplacé dans initState (corrige l'exception TickerMode au tear-down des tests).
- `home_screen_test.dart` : assertions mises à jour (CTA « Scanner ma facture », odometer chiffre par chiffre). flutter test : 156/156 pass.

## 23. Corrections contraste WCAG (2026-09-19)

Audit chiffré des ratios : muted clair 2.71:1, muted2 clair 2.51:1, muted2 sombre 2.80:1 — sous le seuil WCAG 4.5:1.
- `app_theme.dart` mode clair : muted/muted2 → #6F6455 (5.49:1), primary → #087A4C (5.12:1), onPrimary → #FFFFFF (5.39:1).
- `app_theme.dart` mode sombre : muted2 → #94886F (4.73:1).
Analyze OK.

## 24. Plancher typographique mobile (2026-09-19)

- 11 fichiers : tous les fontSize < 14 relevés à 14 pt (texte courant), plancher 11 pt conservé uniquement pour badges décoratifs. dart analyze : No issues. flutter test : 156/156.

## 25. Guide système UI v3 (2026-09-19)

- `UI_GUIDELINES.md` créé : audit chiffré, design tokens (couleurs WCAG, typo, grille 8pt, rayons, ombres, composants), règles par écran, textes ton Fakt.

## 26. Finalisation refonte « blanc/vert » moderne (2026-09-20)

Reprise et clôture de la refonte blanc/vert entamée sur `app_theme.dart`/`tokens.dart`/`glass_pane.dart` (modifications présentes mais non vérifiées). Aucun changement de parcours métier ni d'API publique de composants.

### Vérification de l'état réel
- Inventaire `git status` : `app_theme.dart`, `tokens.dart`, `glass_pane.dart` modifiés (non commités) — **conservés**.
- **Aucun fichier parasite `0)`** dans le dépôt (recherche `find` + `git status`) : rien à supprimer.
- `flutter pub get` a modifié incidemment `analysis_options.yaml` et `pubspec.lock` (version locale du SDK) → **revertés** pour garder un changeset ciblé.

### `fakt_brand.dart` (réellement modifié)
- `FaktLogo` : en `filled`, aplat émeraude plein (`theme.primary` + glyph `onPrimary`) au lieu d'une tuile translucide ; variante non remplie sur `surfaceHigh` + hairline `theme.border`. Signature franche, lisible à toutes les tailles.
- Badge de notification du header : suppression de l'ivoire codé en dur `#FDFBF7` → `AppColors.white` ; taille 9 → 11 pt (plancher badge).
- `FaktGlyphBadge` : bordure `theme.border` au lieu d'un halo alpha primaire.

### `fakt_ui.dart` (adaptation au thème blanc/vert)
- `FaktButton` : fin des halos colorés (`glow`) — ombre neutre `AppColors.black` alpha .08 (conforme « ombres ≤ .08, pas de glow ») ; ivoire codé en dur → `AppColors.white`.
- `FaktIconBadge`, `FaktNotice`, `FaktEmptyState` : gradients décoratifs supprimés → surfaces teintées plates (`color.withValues(alpha: .10–.12)`) + hairlines contextuelles.
- `FaktStepIndicator` : glow des puces/segments actifs retiré (aplat `theme.primary`).
- `FaktBackground`, `FaktCard` (verre `GlassPane`) : API et structure inchangées.

### `scan_screen.dart` (harmonisation — principal écran à l'ancien style)
- Suppression complète de la palette locale `_FintechColors` (teal/slate codés en dur, 44 usages) et de ses tons `warningBg/warningBorder/warningText`.
- Toute la présentation passe par `context.faktTheme` : hero, cartes d'action (`_FintechActionCard`), stepper, trust chips, indicateur de traitement, bloc d'erreur (tons `theme.warning`) et bouton « Réessayer autrement » (désormais `FilledButton` Material, plus d'`ElevatedButton` custom).
- Zones de tap ≥ 48 pt, textes courants relevés (14 pt) là où c'était nécessaire.

### `result_screen.dart`
- Ombre du CTA collant : beige codé en dur `#2C2418` → `AppColors.black` alpha .06.

### Validation (SDK Flutter présent localement)
- `dart format` : 7 fichiers ciblés (5 reformatés).
- Code généré régénéré (`dart run build_runner build`).
- `flutter analyze` : **1 seul avertissement préexistant** (asset `.env` absent, non lié au refactor).
- `flutter test` : **156/156 ✅**.
- Contrôle visuel non exécutable ici : l'app dépend de plugins natifs iOS (scanner, achats, notifications), sans cible desktop/web configurée — validation visuelle à faire sur build Codemagic/TestFlight.
- `.env` local factice créé (gitignoré) — requis comme asset pour lancer tests/analyse.
- `UI_GUIDELINES.md` §2 (tokens couleurs) réaligné sur la palette effectivement implémentée (blanc `#FFFFFF` / émeraude `#10B981`), l'ancien ivoire `#FAF9F6`/vert `#087A4C` ayant été remplacé par `app_theme.dart`.

## 27. Refonte lisibilité onglet Budget (2026-09-21)

- `price_alerts_screen.dart` : suppression du cumul de BackdropFilter qui rendait l'onglet illisible. GlassPane retiré des listes (`_AlertCard`, `_SavingsJourneyCard`, `_SavingsTotalsCard`) → surfaces opaques `Card`/`Container` avec bordure fine. Seul le `_BudgetHero` conserve le verre (conforme à la règle mémoire : blur réservé au shell/navbar/hero, sigma ≤ 8). Hiérarchie visuelle restaurée, lisibilité retrouvée sur device. Analyze OK.

## 28. Scanner codes-barres stock / inventaire (2026-09-22)

- Feature `stock` complète : modèle `Product` (freezed), `StockRepository` (CRUD + upload photo bucket `stock`), écran `StockScanScreen` (caméra custom `mobile_scanner` + overlay visée + torche), formulaire `ProductFormScreen` (nouveau produit : nom + photo + quantité + catégorie ; produit existant : pré-rempli, ajustement quantité uniquement avec boutons +/-).
- Route `/stock-scan` ajoutée au routeur + bouton « Scanner un produit (Stock) » dans le hero de l'accueil.
- Migration `0008_stock_products.sql` : table `products` (RLS user_id, unique user_id+barcode), bucket `stock` privé avec policies foldername=uid.
- Dépendances ajoutées : `mobile_scanner: ^6.0.2`, `uuid: ^4.5.1`.
- ⚠️ Migration SQL à appliquer manuellement en prod Supabase avant utilisation.


## 29. Refonte visuelle v4 « Grand livre » (2026-09-22)

Audit + refonte de zéro du lancement, des quatre onglets, des animations et
nettoyage complet. Détail : `docs/11_audit_refonte_visuelle.md` ; système à jour :
`UI_GUIDELINES.md`.

### Correction de trois erreurs bloquantes (l'app ne compilait pas)
- `home_screen.dart` : `SizeFromHeight(52)` → `FaktButton` (constructeur inexistant).
- `AppColors.black` manquant (`fakt_ui.dart`, `result_screen.dart`) → déclaré.

### Navigation
- `main_shell.dart` : 5 entrées de barre pour 4 écrans (Scan → historique,
  Factures → réglages, Réglages → hors bornes) **corrigé** : 4 destinations,
  l'état de chaque onglet est conservé (`FaktTabStack`, fondu de 240 ms).
- `core/widgets/fakt_nav_bar.dart` (nouveau) : pilule en verre (sigma 14, seule
  surface floutée de l'app — cf. §27), 4 onglets + bouton Scan central de 56 pt,
  indicateur animé, haptique de sélection.
- FAB de scan flottant supprimé (le scan est dans la barre).

### Lancement
- `features/boot/presentation/boot_splash.dart` (nouveau) : splash en encre
  (monogramme → marque → promesse → filet), 1,1 s, une seule passe, puis fondu.
  Toujours en encre pour une continuité parfaite avec l'écran natif
  (`LaunchScreen.storyboard`, `launch_background.xml`, `styles.xml` alignés sur
  `#06110D`).

### Theme v4
- Palette papier/encre/émeraude, contrastes AA (le vert clair passe de `#10B981`
  à `#0B7A56`, 5.3:1 — dette de `UI_GUIDELINES.md` §2 tranchée) ; Premium passe
  du violet au bronze `#8A6A2F` (conforme au steering) ; display en Fraunces.
- `GlassPane` : carte papier opaque (plus de flou cumulé), hairline + ombre de
  contact ; le verre ne sert plus qu'à la navigation.
- `Skeleton` : une seule brillance (plus de ticker permanent).
- `Pressable`, `FadeSlideIn`, `FaktCountUp`, `FaktHeroNumber.count` : une seule
  politique de mouvement (160–520 ms), `RepaintBoundary`, réduction respectée.

### Écrans
- Accueil : en-tête éditorial partagé (`FaktScreenHeader`, zone sûre haute),
  héros avec un chiffre monumental, trois repères, CTA unique, dépenses en
  barres animées sur données réelles, ancre Premium bronze.
- Budget / Factures / Réglages : en-tête partagé, padding bas 144 pt pour la
  barre flottante, fond aligné sur le canvas.
- Paywall : chips lisibles (teintes du thème au lieu d'aplats qui rendaient le
  libellé illisible).

### Nettoyage
- Supprimés : `glass_nav_bar.dart`, `visual_signature.dart`, `premium_teaser.dart`
  (coquilles/valeurs mortes), `_HeroChip`, et les widgets publics jamais
  instanciés (`FaktPageFrame`, `FaktStepIndicator`, `FaktIconBadge`, `FaktPill`,
  `FaktMoneyText`, `FaktEmptyState`, `PremiumUpsellBanner`, `FaktBrandHeader`),
  ainsi que les gammes `AppColors` mortes (gray/slate/emerald/violet).
- Tests : `home_screen_test` réécrit sur la v4, `fakt_nav_bar_test` et
  `boot_splash_test` ajoutés.
- ⚠️ Non compilé sur device (pas de SDK ici) : la CI `flutter analyze` +
  `flutter test` reste la validation.


## 30. Direction visuelle v5 « Bordereau » (2026-09-22)

Retour utilisateur : la v4 ressemblait « à toutes les applications existantes ».
Diagnostic accepté : carte arrondie + ombre douce + émeraude + Inter + pilule
flottante + bouton central surélevé = le code visuel de toutes les néobanques.
Le langage est donc repris depuis le **document** (facture, relevé), pas du
tableau de bord. Détail et règles : `docs/12_direction_bordereau.md`.

### Socle
- `app_theme.dart` : rayons 2–10 (géométrie vive), deux écritures exposées —
  `context.serif()` (Fraunces : titre de document + chiffre) et `context.mono()`
  (JetBrains Mono tabulaire : montants, références, micro-libellés, boutons).
  Bordure claire renforcée (`#D8E1DC`).
- `glass_pane.dart` : GlassPane devient un **bloc imprimé** (filet 1 px, fond
  papier, aucune ombre douce ; `shadow: true` = ombre dure de 3 px).

### Composants signature
- `FaktScreenHeader` → masthead : ligne de référence mono, titre serif avec mot
  en italique vert (`emphasis`), sous-titre mono capitales, filet 2 px.
- `FaktSectionHeader` → section numérotée (`01`, `02`…) en mono capitales.
- `FaktLine` → ligne de relevé (conducteurs pointillés peints, montant mono).
- `FaktStamp` → sceau « vérifié » incliné.
- `FaktHeroNumber` → chiffre à l'encre, signe € en vert (plus de chiffre vert).
- `FaktButton` → rectangle, libellé mono capitales, ombre dure de 3 px.
- `PremiumBadge` → bronze, mono capitales, sans pastille ronde.
- `fakt_brand.dart` → la marque est un **sceau** (cercle, « € »), le wordmark est
  `FAKT.` en capitales espacées.
- `fakt_nav_bar.dart` → fin de la pilule flottante : bandeau d'action à l'encre
  (« SCANNER UNE FACTURE ») + quatre onglets capitales mono, filet vert sur
  l'onglet actif. Toute la barre est opaque : plus de `extendBody` nécessaire.
- `boot_splash.dart` → couverture imprimée à l'encre (en-tête mono, sceau,
  `FAKT.`, filet tracé), toujours en négatif pour rester continu avec l'écran
  natif.
- Accueil réécrit en relevé ; Factures en bordereau (en-têtes de mois et
  montants mono) ; Budget et Réglages reçoivent le masthead.
- Maquette de référence : `index.html`.

### Tests
- `home_screen_test` et `fakt_nav_bar_test` réécrits sur le nouveau vocabulaire
  (capitales mono, absence de CTA dans l'accueil, bandeau de scan).


## 30. Propagation « Bordereau » aux trois onglets restants (2026-09-22)

Retour utilisateur : *« au niveau style, j'ai l'impression que ça ressemble à
toutes les applications déjà existantes »*. La direction v5 (`docs/12`) était
déjà posée sur le socle et l'Accueil ; restaient trois onglets à moitié v4.

### Réglages
- Sections imprimées `01 Abonnement` · `02 Données & compte` · `03 Préférences`
  · `04 Zone sensible` via `FaktSectionHeader` (plus d'eyebrow Inter).
- Sceau `FaktMark` à la place de l'avatar dégradé ; plan en badge mono
  (`GRATUIT` encadré / `PremiumBadge`) au lieu d'une pilule.
- Repères d'engagement imprimés (valeur mono + libellé capitales, séparés par un
  filet vertical) au lieu de pastilles colorées.
- Lignes de réglage : glyphe carré à filet (plus de dégradé), sous-titre mono
  capitales, flèche `→` au lieu du chevron arrondi ; carte rayon 3.
- CTA Premium passé en `FaktButton` (caps mono, ombre dure) — test mis à jour
  (`PASSER À PREMIUM`).
- Titre du bloc compte en serif, e-mail en mono.

### Factures
- En-tête de mois : filet droit au lieu du dégradé.
- Recherche : champ rectangulaire, hint mono capitales, saisie mono.

### Budget
- Héros : micro-libellé mono capitales (« ÉCONOMIES ESTIMÉES / AN ») et montant
  en monospace à l'encre (plus d'Inter gras vert).
- Filtres : chips imprimées rectangulaires (filet d'encre sur l'actif, mono
  capitales) au lieu de pilules colorées.

### Reste ouvert
- `result_screen`, `scan_screen`, `letter_screen`, `referral_screen` utilisent
  encore des rayons 12–22 et quelques dégradés (écrans poussés, non onglets).
- `_AlertCard` garde `Card` (bloc à filet, sans ombre) : acceptable en v5, à
  convertir en `FaktCard` lors de la prochaine passe.


## 31. Direction v6 « Nuit / Brume » après le retour « écolier » (2026-09-22)

La v5 « Bordereau » a été rejetée par l'utilisateur : *« on dirait une
application écolière »*. Diagnostic : la v5 parlait le langage du formulaire
imprimé (monospace partout, sections numérotées, filets gris, ombres dures de
3 px, sceau en pointillés) — un vocabulaire de document appliqué à une interface
tactile.

Nouvelle direction proposée : `docs/13_direction_nuit_brume.md`, maquette
`index.html` avec deux variantes commutables (Nuit sombre / Brume claire) :

- Inter pour toute l'interface (plus de monospace hors chiffres tabulaires) ;
  Fraunces 300 réservé au chiffre monumental.
- Surfaces à rayons 22, ombres larges et douces, halo radial derrière le
  chiffre ; un seul accent émeraude, ambre pour Premium.
- Dock de navigation en verre dépoli + pastille de scan flottante (fin du
  bandeau encre et des onglets monospace).
- Courbe d'économies cumulées tracée à l'apparition, montée des chiffres,
  révélation en cascade.
- Plus de sections numérotées, plus de sceau, plus d'ombres dures.

⚠️ **Aucun changement dans `flutter/` pour cette direction** : le portage attend
le choix Nuit / Brume pour éviter une troisième migration à moitié faite. L'app
reste en v5, fonctionnelle et validée par la CI.


## 32. v6.2 — typographie, palette à sept teintes, densité de détail (2026-09-22)

Retour : *« va plus loin, meilleure police d'écriture, plus de détail, plus de
jeux de couleurs »*. Maquette `index.html` enrichie (Nuit / Brume conservées).

- **Typographie** : Instrument Serif (chiffres, nom du compte, titre de feuille,
  accent italique) + Space Grotesk pour toute l'interface. Inter disparaît de la
  maquette ; le serif à fort contraste donne l'allure éditoriale.
- **Palette joaillière** : mint, teal, lime, sky, plum, amber, coral. Une teinte
  par famille de données, déclinée en tuile / barre / donut / puce. Trois nappes
  floutées en fond.
- **Détail** : segmentation de période, pastilles de tendance, sparklines dans
  les repères, courbe double série avec bulle de valeur, anneau de répartition
  avec légende en %, deltas colorés par ligne, totaux par mois, puces de
  catégorie, jauge de quota, avatar à anneau conique, FAB pulsée.
- Toujours **aucun changement dans `flutter/`** : le portage suit le choix de la
  variante, pour éviter une troisième migration partielle.


## 33. v6.3 — typographie mono-famille (Manrope) (2026-09-22)

Retour : *« je trouve que la typographie ne va pas avec la direction artistique
moderne »*. Le duo Instrument Serif + Space Grotesk est abandonné.

- **Une seule famille : Manrope** (200 → 800). Le contraste vient de la graisse,
  pas d'un changement de police : chiffre monumental en 200, titres 600,
  corps 400–500, micro-libellés 500–600 en capitales espacées.
- Interlettrage négatif maîtrisé (`-0.055em` sur le chiffre, `-0.035em` sur les
  titres), chiffres tabulaires partout.
- Le signe € passe en 300, remonté à hauteur de capitale ; le chiffre reste en
  dégradé blanc → menthe → teal.
- Raison : un serif dans un produit financier moderne signe un parti magazine et
  entre en conflit avec le verre et les dégradés ; Space Grotesk apportait une
  voix d'atelier peu compatible avec un produit grand public.
- `docs/13_direction_nuit_brume.md` mis à jour. Toujours aucun changement dans
  `flutter/` : la maquette `index.html` reste le terrain de décision.


## 34. v6.4 — montants composés et vrais logos (2026-09-22)

Deux retours : *« les montants doivent être travaillés »* et *« mets les vrais
logos des entreprises »*.

- **Montant composé**, une seule fonction `money(v, opt)` : entier en 700 avec
  interlettrage `-0.045em`, centimes en 500 à `0.68em` en `--text-3`, unité `€`
  à `0.72em` en `--text-3`, signe `+ / −` coloré optionnel (`pos` menthe,
  `neg` corail). Le montant se lit par niveaux, plus comme un nombre en vrac.
- **Rouleau de chiffres** pour les deux chiffres monuments (`data-odo` +
  `data-cents`) : chaque chiffre est une colonne 0→9 qui roule jusqu'à sa
  valeur au changement d'onglet (`rollHero`), avec masque haut/bas. Désactivé
  sous `prefers-reduced-motion`. Centimes et pastille € sont rendus à part,
  donc le rouleau ne porte que les chiffres.
- **Vrais logos fournisseurs** : `logos/*.png` (EDF, Free, Sosh, MAIF, Veolia,
  BNP Paribas, Harmonie Mutuelle, Orange, Engie, TotalEnergies), posés dans une
  tuile blanche (les marques sont dessinées pour du blanc), avec repli sur
  l'initiale si le fichier manque. Source : service de favicons Google,
  16–128 px — utilisable pour une maquette, **à redemander en SVG officiel
  avant toute publication App Store**, avec vérification des chartes de marque.
- **Feuille de détail de facture** (`#dsheet`, `openDetail(b)`) : logo, montant
  composé, comparaison au marché (barre + repère), décomposition abonnement /
  consommation / taxes, deux actions. Chaque ligne de dépense et chaque facture
  l'ouvre.
- Aucun changement dans `flutter/` : toujours en v5 « Bordereau », en attente du
  choix Nuit / Brume.


## 35. Portage v6.4 dans l'app Flutter — les deux variantes (2026-09-22)

L'aperçu est validé. Décision : **Nuit et Brume cohabitent**, bascule dans
Réglages → Apparence, **Nuit par défaut**.

- `ThemeController` parle désormais les noms du produit (`nuit` / `brume`, avec
  compatibilité `dark` / `light` déjà enregistrés), et `ThemeMode.system` reste
  offert. Le libellé du réglage et de la feuille de choix suivent.
- `core/theme/*` et `core/widgets/*` étaient déjà passés en v6 (commit 872a2cc) :
  tokens doux, `FaktTheme.dark` / `.light`, sept teintes, `FaktMoney`,
  `FaktMoneyHero` (rouleau de chiffres), dock flottant.
- **Accueil réécrit** (`home_screen.dart`) : en-tête avatar + Bonjour + prénom,
  chiffre monumental en rouleau, trois repères (`FaktRepTile`), carte de dépenses
  à marque fournisseur et mesure de teinte, ancre Premium en ambre. Plus de sceau,
  plus de section numérotée, plus de capitales monospace. Rien d'inventé : aucune
  tendance ni comparaison marché sans donnée réelle.
- **Logos fournisseurs** : `logos/*.png` copiés dans `flutter/assets/logos/` et
  déclarés dans `pubspec.yaml` ; `ProviderLogo` résout la marque par sous-chaîne
  du nom normalisé (« BNP Paribas » → `bnpparibas`), pose la tuile blanche et une
  pastille de catégorie, et retombe sur l'icône de catégorie si le fournisseur est
  inconnu. `bills.provider_id` → `providers.name` est joint côté dépôt
  (`DashboardRepository._withProviderNames`), et l'agrégation retient le
  fournisseur le plus fréquent par catégorie (`CategorySpending.providerName`).
- En-têtes des trois autres onglets alignés sur la voix v6 (« Ton historique »,
  « Ce que tu peux économiser », « Ton compte »).
- Tests : `home_screen_test` réécrit (chiffre monumental, repères, marque
  fournisseur, états vide/erreur, libellé VoiceOver), `fakt_nav_bar_test` vise la
  pastille (plus de libellé « Scanner une facture » dans le dock),
  `settings_screen_test` cherche « Passer à Premium », `spending_summary_test`
  couvre le fournisseur retenu.
- Réserve : les écrans Budget / Factures gardent leur structure interne ; ils
  héritent des surfaces, des montants composés et du thème, mais leur mise en page
  n'a pas été redessinée dans cette passe. Logos à remplacer par les SVG officiels
  avant publication (cf. §34).


## 36. Prix et discours : 24,99 €/an, 2,99 €/mois, et « 3 scans » au lieu de « gratuit » (2026-09-22)

Décision de tarification, et correction du discours marketing (détail :
`docs/14_prix_et_revenus.md`).

- **Prix unique partout** : annuel **24,99 €/an** (soit 2,08 €/mois, badge
  « Meilleure offre »), mensuel **2,99 €/mois**, 7 jours offerts. L'ancre
  Premium de l'Accueil, qui affichait 29 €/an, est alignée.
- Appliqué dans `paywall_screen.dart`, `home_screen.dart`, la maquette
  `index.html` (`premPrice`), le prototype (`prototype/index.html`) et
  `paywall_screen_test.dart`.
- **Le prix affiché est une chaîne** : les vrais paliers se créent dans App
  Store Connect et Play Console. À terme, lire `Product.price` via StoreKit.
- **Discours corrigé** : le mot « gratuit » n'apparaît plus seul. Landing
  (meta, FAQ JSON-LD, FAQ visible, bloc final, CTA collant), scripts vidéos,
  calendrier social, séquence e-mail et kit presse disent « 3 scans gratuits
  par mois ». La fiche App Store (docs/07) gagne un bloc « Gratuit et
  Premium », explicite comme Apple l'attend pour un achat intégré.
- Raison : le plan gratuit est limité à 3 scans par mois ; une promesse
  « gratuit » sans nuance est trompeuse et gêne la validation.
- Revenu de référence : ~1,77 € net par abonné annuel et par mois, donc
  ~700 abonnés pour 1 000 € nets mensuels. L'affiliation (liens partenaires
  à obtenir, mention « offre partenaire ») est le second levier, non récurrent.

### Migration Cloudflare → Vercel + Codemagic → GitHub Actions (maj 2026-12-08)
- **Contexte** : panne DNS chez Cloudflare, le site vitrine myfakt.fr (Cloudflare
  Pages, dossier `landing/`) ne répond plus. Les autres projets sont déjà passés
  sur Vercel (team Redone).
- **Site vitrine sur Vercel** : projet `fakt` relié au dépôt GitHub, dossier
  racine `landing`, pas de framework ni de build. `landing/vercel.json` remplace
  `_headers` (mêmes en-têtes de sécurité et cache 1 h, Cloudflare Insights retiré
  de la CSP) et active `cleanUrls` (comme les « pretty URLs » de Cloudflare Pages).
  `_headers` / `_redirects` restent mais ne servent plus.
- **Domaine** : serveurs DNS de myfakt.fr encore chez Cloudflare. Avant de les
  remettre chez Amen, recréer chez Amen le MX (`mail-fr.securemail.pro`, prio 10),
  le SPF (`v=spf1 include:spf.webapps.net ~all`) et le TXT Brevo, puis les
  enregistrements Vercel (A apex + CNAME www).
- **Build iOS** : `.github/workflows/ios-release.yml` reprend la recette Codemagic
  (même signature via `codemagic-cli-tools`, clé de distribution fixe), sur
  `macos-15`, lancement manuel. Secrets GitHub à créer : `ASC_ISSUER_ID`,
  `ASC_KEY_ID`, `ASC_PRIVATE_KEY`, `IOS_DISTRIBUTION_PRIVATE_KEY`, `SUPABASE_URL`,
  `SUPABASE_ANON_KEY` ; variable `BUILD_NUMBER_OFFSET` = dernier numéro de build
  Codemagic. `codemagic.yaml` conservé tant que le premier build GitHub n'a pas réussi.
- **CI Flutter réparée (2026-12-08)** : `flutter analyze` échouait sur `main` depuis
  octobre. Causes : la CI prenait la dernière Flutter stable (3.50, où
  `material.dart` est déclaré obsolète → des dizaines d'avertissements) et de vraies
  erreurs dans le code. `ci.yml` épingle maintenant Flutter **3.47.0** (comme le build
  iOS). Corrections : import de `CupertinoPageTransitionsBuilder` depuis
  `cupertino.dart` (déplacé en 3.47), `const` retirés dans `correction_screen`,
  `Product` déclaré `abstract` (freezed 3), écran de scan stock adapté à
  mobile_scanner 6 (`state.torchState`, imports et champ inutiles retirés),
  `onStockScan` optionnel sur l'accueil, montant héros avec son propre nœud
  d'accessibilité (`container: true`). `pubspec.lock` régénéré (il manquait
  `mobile_scanner`). Résultat local : analyze 0 problème, 167 tests ✅.
- **Build iOS GitHub Actions corrigé (2026-12-08)** : le 1er lancement échouait à
  l'installation de `codemagic-cli-tools` (le Python système des runners macOS refuse
  `pip install`, PEP 668) → ajout de `actions/setup-python` (3.12). Numéro de build
  désormais automatique : dernier build TestFlight lu via l'API App Store Connect
  (`get-latest-testflight-build-number`, app 6785421193) + 1. `BUILD_NUMBER_OFFSET`
  devient facultatif (minimum de secours).

## 37. App réécrite de zéro — dossier `app/` (2026-12-08)

L'ancienne app (`flutter/`) restait bloquée sur l'écran de lancement, puis sur un écran noir, sous TestFlight. À la demande de Valentin, elle est supprimée et réécrite de zéro dans `app/`, en gardant le même backend Supabase (tables, Storage `bills`, Edge Functions `extract-bill`, `compare-bill`, `delete-account`).

- **Parcours** : connexion par code e-mail à 6 chiffres (compte démo App Review conservé) → code postal → accueil → photo (appareil ou galerie) → envoi, lecture IA, comparaison → résultat (économie/an, détails lus, offres du moment) → historique → compte (code postal, liens légaux, déconnexion, suppression du compte).
- **Robustesse** : une seule étape au démarrage (Supabase, 15 s max), clés injectées au build via `--dart-define` (plus de `.env`), erreurs affichées en clair à l'écran (jamais d'écran noir muet).
- **Peu de dépendances** : supabase_flutter, image_picker, crypto, url_launcher. Pas de codegen.
- **Projet iOS régénéré à chaque build** (`app/tool/prepare_ios.sh` : `flutter create`, nom MyFakt, permissions caméra/photos, iPhone portrait, icône). `ios/` n'est plus versionné.
- **CI** : `app-check.yml` (analyse + tests, Linux) ; `ios-release.yml` pointe sur `app/`.
- **Pas encore repris** (v1 volontairement resserrée) : Premium/achats intégrés, notifications, surveillance des prix, parrainage, stock, lettres de résiliation, correction manuelle. Le quota gratuit serveur (402) est géré par un message.

## 38. Nouveau projet Supabase `uwdmdgzjbkxhxyrwpjqe` (2026-12-08)

L'ancien projet `oekfkpqxacliyzxzisbm` n'existe plus (le domaine ne répond plus) : c'est ce qui donnait « Connexion impossible ». Le nouveau projet était vide.

- Workflow `supabase-deploy.yml` : lie le projet, applique toutes les migrations, déploie les Edge Functions, pose `GEMINI_API_KEY` et le modèle d'e-mail avec code à 6 chiffres. Secrets GitHub requis : `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `GEMINI_API_KEY`.
- Migration `0008_stock_products` renommée `0025_…` (deux migrations portaient le numéro 0008, ce qui bloque `supabase db push`).
- Nouvelle migration `0026_bills_bucket.sql` : le bucket privé `bills` est créé par migration.
- URLs du cron (0021, cron_setup.sql) et de la liste d'attente du site mises sur le nouveau projet.

## 39. Refonte visuelle « aurore boréale + Liquid Glass » (2026-12-08)

- **Direction artistique** : nuit presque noire, voiles verts en diagonale qui ondulent, léger voile blanc, étoiles qui scintillent (`AuroraBackground`, `app/lib/ui/motion.dart`).
- **Liquid Glass** façon iOS 26, inspiré de Glisse (github.com/0kzh/glisse, lib React — non utilisable en Flutter, effet réécrit) : `app/lib/ui/liquid_glass.dart` — flou + saturation du fond, reflet sur le bord, barre d'onglets flottante avec goutte qui glisse.
- **Scanner natif** de retour : `cunning_document_scanner` 3.x (caméra « Documents » d'iOS, bords détectés, page redressée) + import Photos par le même plugin ; photo réduite à 2000 px dans un isolate (`image`). `image_picker` retiré.
- **Navigation** : Accueil · Factures · [Scanner] · Économies · Compte. Nouvel onglet Économies (anneau animé, répartition par catégorie, meilleures pistes) alimenté par `savings_actions`.
- **Animations partout** : connexion (mascotte flottante, carte de verre qui glisse, code en 6 cases avec secousse si faux, compte à rebours de renvoi), onboarding en 2 pages, compteurs qui défilent, squelettes de chargement, faisceau laser sur la facture pendant l'analyse, confettis quand une économie est trouvée.
- **E-mail du code** redessiné (mascotte, carte, code mis en avant, rappel Scanne · Compare · Économise), fond aurore.

## 40. Finitions « app premium » (2026-12-08)

D'après la vidéo « 8 règles pour une app premium » (règles 1, 2, 4, 5, 6, 7) :

- **Jamais de doute (règle 1)** : supprimer une facture (glisser vers la gauche dans Factures, ou corbeille sur l'écran Résultat) la masque tout de suite avec un bandeau « Annuler » ; la vraie suppression part après 4 s. On supprime le `documents` (cascade vers `bills` et `savings_actions`), donc rescanner la même photo refonctionne. Carte « Et maintenant ? » sur le résultat : les étapes pour changer d'offre, ou « Scanner une autre facture ».
- **Retour immédiat (règle 2)** : `GradientButton(success: true)` se transforme en coche (envoi du code, fin de l'onboarding).
- **Icônes homogènes (règle 4)** : une seule famille, Hugeicons « stroke rounded » (`hugeicons` 4.4), via `app/lib/ui/app_icons.dart` (`AppIcons`, `AppIcon`). L'onglet actif garde la même icône, trait plus épais et vert.
- **Cohérence (règle 5)** : compteur d'analyses sur l'accueil (« 2/3 restantes ce mois-ci », « Analyses épuisées · retour le 1er janvier »). Nouveau compteur serveur `scan_usage` (migration 0028) : une ligne par analyse, jamais supprimée par l'utilisateur, donc supprimer une facture ne rend pas d'analyse. extract-bill compte dans `scan_usage` et renvoie en 402 `used`, `limit`, `resets_at` et un message clair. Quota épuisé : on le dit avant d'ouvrir l'appareil photo.
- **Mascotte avec humeurs (règle 6)** : `app/lib/ui/mascot.dart`, `Mascot(mood: happy | sad | searching | celebrate | sleepy)`, animée (flotte, penche, saute, loupe qui tourne, « z »). Remplace les émojis des états vides (`EmptyState`).
- **Écrans de panne soignés (règle 7)** : `ProblemView` (hors ligne, facture illisible, quota, appareil photo bloqué, serveur, autre) : mascotte, liste « À vérifier », Réessayer / Retour et « Contacter le support ». Utilisé au démarrage, sur l'accueil, Factures, Économies, l'analyse et le résultat. `UserFacingError.kind` porte la famille de panne.
- **À déployer** : lancer « Supabase deploy » (migration 0028 + extract-bill), puis le build iOS.

## 39. Refonte « Pépite » — aurore boréale, Liquid Glass, Sora (2026-12-08)

Retour de Valentin sur la piste « Rayons X » (branche `design/rayons-x`, abandonnée) : couleurs pas fidèles (il veut vert et noir façon aurore boréale), pas de Liquid Glass dans l'app, police serif qui ne vend pas, site pas assez « page fixe + motion design ». Cette refonte part de `app-v3` (aurore + Liquid Glass + mascotte) et la pousse plus loin.

- **Outils** : skill UI/UX Pro Max installé dans le dépôt (`.claude/skills/ui-ux-pro-max`, licence MIT) ; GSAP 3.15 + SplitText hébergés sur le site (`landing/js/`, CSP `script-src 'self'` respectée).
- **Police** : Sora (géométrique, très grasse, OFL), auto-hébergée sur le site (`landing/fonts/`) et embarquée dans l'app (`app/assets/fonts/`). Grands titres en 800 avec interlettrage serré.
- **Couleurs** : noir `#000302`, vert aurore `#19FF8C`, émeraude `#10B981`, menthe `#7CFFC4`, cyan `#2EE6D6`.
- **Site (`landing/index.html`, réécrit)** : une seule page fixe plein écran. Ciel = aurore boréale en WebGL (rideaux qui ondulent, rayons verticaux, étoiles ; l'aurore s'intensifie à la scène « économie »). iPhone 3D qui suit la souris et pivote à chaque scène. Cinq scènes enchaînées automatiquement (MyFakt → Photo → Lecture → Marché → Économie) : titres découpés lettre à lettre (SplitText) qui s'envolent et reviennent de la profondeur, teintés en dégradé d'aurore ; écran du téléphone animé (facture qui tombe dans le viseur, laser, flash ; lignes lues ; barres de comparaison ; économie qui défile + anneaux) ; puces en verre autour du téléphone. Navigation : molette, flèches, glisser, boutons d'étapes ; pause/lecture ; `prefers-reduced-motion` respecté (aucune animation automatique). Liquid Glass CSS partout (flou + saturation, liseré spéculaire, reflet qui suit le pointeur). Vérifié 375 → 1440 px, 0 erreur console.
- **App** : `shaders/aurora.frag` — le même ciel que le site, dessiné par le GPU (FragmentProgram) ; l'ancien dessin reste en secours si le shader ne charge pas ; figé si « Réduire les animations ». `LiquidGlass` plus profond (flou 22, saturation ×2, reflet spéculaire, liseré menthe). Palette alignée sur le site, Sora partout (`ThemeData.fontFamily`). Débordement corrigé sur l'illustration de scan (montant dans un `FittedBox`).
- Vérifié : `flutter analyze` 0 problème, 8 tests ✅, rendus Flutter des écrans (connexion, accueil, résultat).

## 41. Identité visuelle : logo et mascotte Fakto (2026-12-08)

Visuels générés par l'utilisateur avec GPT Image 2 (prompts fournis par Claude), puis intégrés.

- **Icône d'app** : reçu en verre liquide avec une aurore à l'intérieur → `app/assets/icon/app_icon.png` (1024 px, opaque, fond noir). Les icônes iOS sont régénérées par le workflow (`flutter_launcher_icons`).
- **Mascotte Fakto** : vue de face détourée (fond transparent, lueur conservée) → `app/assets/mascot/fakto.png`. `Mascot` (`lib/ui/mascot.dart`) l'affiche à la place du logo ; animations, halos et désaturation par humeur inchangés.
- **Site** :
  - `logo-mark.png` (marque dans l'en-tête, avec une lueur verte) ;
  - `favicon.png` (192 px) et `apple-touch-icon.png` (180 px) sur toutes les pages ;
  - `logo.png` (512 px, JSON-LD et manifest) ;
  - `og.png` refait (wordmark + Fakto) ;
  - `fakto.png` prêt à l'emploi ;
  - l'ancien `logo.svg` est supprimé.
- **Poses de Fakto** (une par humeur, détourées à la même échelle) → `app/assets/mascot/fakto_<humeur>.png`, 400 px :
  - `happy` : coucou ;
  - `searching` : loupe ;
  - `celebrate` : saut de joie ;
  - `sad` : larmes ;
  - `sleepy` : endormi assis ;
  - `ok` : pouce levé et clin d'œil. C'est une nouvelle humeur, utilisée pour « Tu es bien placé » dans `result_screen.dart`.
- **Code** : la désaturation, la goutte animée et la loupe orbitale sont retirées, car elles sont déjà dans les poses. Les étincelles, les étoiles dorées et les « z » sont conservés. La vue de face neutre reste `fakto.png` (site et repli).

## 42. Fluidité de l'app (2026-12-08)

Retour de Valentin : « c'est pas fluide du tout ». Causes trouvées et corrigées :

- **Aurore** : le shader plein écran tournait à la fréquence de l'écran (120 Hz sur iPhone Pro) et en pleine résolution. Chaque image obligeait aussi tous les verres à refaire leur flou.
  - Il est maintenant calculé dans une image à la **résolution logique** (environ 9 fois moins de pixels), à **30 i/s** au plus, puis étiré.
  - Il se **fige pendant un défilement** et repart 150 ms après.
- **Verres** : `BackdropGroup` + `BackdropFilter.grouped` partagent une seule lecture du fond par écran.
  - La barre d'onglets et les pastilles flottantes gardent leur propre flou, pour flouter la liste qui défile dessous.
  - La goutte de l'onglet actif n'est plus un second flou posé sur la barre.
- **Animations en boucle** (mascotte, ondes du bouton scanner, squelettes, bouton dégradé, bordure tournante, flottement, illustrations) : chacune est isolée dans un `RepaintBoundary` et ne redessine plus tout l'écran.
- **Reveal** : `FadeTransition` + `Transform`, sans reconstruire le contenu. Ne se rejoue plus quand une ligne revient à l'écran pendant un défilement. Immobile si « Réduire les animations » est activé.
- **Transitions de pages** : `CupertinoPageRoute` (glissement natif d'iOS + retour par glissé du bord gauche) au lieu d'un fondu plein écran, qui recomposait deux aurores et tous les verres.
- **Onglets** : les onglets cachés sont `Offstage` (ni mis en page ni dessinés, état conservé). Le nouvel onglet monte de 14 px, sans fondu.

## 43. Paywall MyFakt Premium (2026-12-08)

L'app réécrite (section 37) n'avait pas repris l'abonnement. Prix validés par Valentin : **2,99 €/mois** et **24,99 €/an**, **7 jours d'essai**. Le serveur était déjà prêt :
- `validate-purchase` + `_shared/entitlement.ts` ;
- le trigger `guard_premium_columns` (0011) ;
- les produits App Store `myfakt_premium_monthly` et `myfakt_premium_yearly2`.

- **Service** `app/lib/services/billing_service.dart` (`in_app_purchase` 3.3 + `in_app_purchase_storekit` 0.4) :
  - **StoreKit 1**, car le serveur vérifie le reçu avec verifyReceipt ;
  - offres lues dans l'App Store (prix localisé, essai gratuit lu dans l'offre d'introduction) ;
  - achat et restauration, avec validation par `validate-purchase` puis `completePurchase`. Une transaction n'est terminée qu'après validation : en cas d'échec, l'App Store la redonne au prochain lancement ;
  - « Restaurer » sans abonnement : message clair après 12 s.
- **Écran** `app/lib/screens/paywall_screen.dart` (`showPaywall`, plein écran) :
  - ✕ et « Restaurer » en haut ;
  - Fakto en fête ;
  - titre « Scanne sans limite », avec une accroche honnête selon le contexte : quota épuisé, et économies déjà repérées si elles existent ;
  - **offres juste sous le titre**, visibles sans défiler sur iPhone SE : annuel par défaut, badge « Meilleure offre · −30 % » calculé à partir des prix réels, « soit 2,08 €/mois » ;
  - avantages : analyses illimitées, toutes les factures, sans engagement ;
  - bouton fixe en bas « Essayer 7 jours gratuits » avec le prix et la période juste dessous ;
  - mentions Apple : débit, renouvellement automatique, annulation 24 h avant, gestion dans Réglages ;
  - liens Conditions d'utilisation et Confidentialité ;
  - états : chargement (squelettes), offres indisponibles + Réessayer, achat en cours, échec (message), succès (« Bienvenue dans Premium », Fakto et confettis).
- **Points d'entrée** :
  - scanner avec le quota épuisé : le paywall remplace l'ancienne feuille « Analyses épuisées », et le scan reprend après l'achat ;
  - lien « Illimité avec Premium › » sous le compteur de l'accueil ;
  - carte Premium dans Compte : « Passe à Premium », ou « Actif · analyses illimitées » + « Gérer » vers les abonnements Apple. `AuthService.profile()` lit maintenant `is_premium`.
- **GradientButton** : hauteur minimale au lieu d'une hauteur fixe, libellé sur 2 lignes au besoin. Le bouton ne déborde plus en grand texte.
- **Workflow** `supabase-deploy.yml` : pose `APPLE_SHARED_SECRET` s'il est présent dans les secrets GitHub, sinon avertissement.
- **Tests** : `test/paywall_test.dart` (4 tests : prix, période, essai, Restaurer, liens, fermeture, changement d'offre, accroche quota, écran de bienvenue). `flutter analyze` 0 problème, **12 tests ✅**. Rendus vérifiés sur iPhone SE et Pro Max, texte normal et très grand (×1,6 et ×2). L'app n'existe qu'en mode sombre.
- **À faire par Valentin** :
  - mettre les prix dans App Store Connect à 2,99 € et 24,99 €, avec l'offre d'introduction de 7 jours gratuits sur les deux ;
  - ajouter le secret GitHub `APPLE_SHARED_SECRET`, puis lancer « Supabase deploy ».

## 44. Passe « 8 règles pour une app premium » (2026-12-08)

Valentin a fourni la transcription de la vidéo. Bilan règle par règle, avec les corrections apportées :

1. **Jamais de doute** : déjà en place (« Annuler » à la suppression, bouton → coche, « Restauration… »).
2. **Mouvement** : déjà en place (Fakto, confettis, transitions natives).
3. **Vibrations** : ajout d'un tapotement léger à chaque chiffre du code de connexion (`otp_input.dart`). Le reste était déjà dosé : léger sur les boutons, sélection sur les onglets et les offres, moyen au lancement d'un achat, fort sur le succès ou l'échec.
4. **Icônes** : déjà en place (une seule famille Hugeicons, onglet actif plus épais).
5. **Cohérence** : le paywall « quota épuisé » dit maintenant quand les analyses reviennent (« Elles reviennent le 1er janvier »), comme le compteur de l'accueil.
6. **Personnalité** : déjà en place (Fakto dans les états vides et le paywall).
7. **Pires moments** : un paiement qui échoue ouvre une feuille `ProblemView`, au lieu d'un simple message éphémère.
   - `ProblemKind.payment` : « Aucun montant n'a été débité », puis à vérifier : connexion, moyen de paiement Apple, achats intégrés autorisés dans Temps d'écran. Boutons Réessayer, Fermer et Contacter le support.
   - `ProblemKind.paymentPending` (payé, validation serveur en attente) : « tu ne seras pas débité une seconde fois », bouton Restaurer, support.
   - « Offres indisponibles » propose aussi le support.
8. **Goût** : rien à coder.

`PurchaseResult.unverified` est ajouté dans `billing_service.dart`. **15 tests ✅**, `flutter analyze` 0 problème.

## 45. Barre d'onglets, icônes « On compare » et moins de vert sur vert

- **Barre d'onglets façon iOS 26** : capsule de verre neutre pour les 4 onglets, pastille claire (plus verte) qui glisse sous l'onglet actif, icône et libellé blancs en Sora. Le scanner devient un bouton rond séparé à droite de la capsule (`ScanTabButton`), seule touche verte de la barre. Les ondes vertes autour du bouton sont retirées.
- **Icônes de catégories** (`CategoryBadge`) : carré de verre neutre, icône blanche fine, lueur douce de la couleur de la catégorie en bas. Fini le dégradé coloré façon autocollant.
- **Moins de vert** : liseré du verre neutre ; saturation du flou ramenée de ×2 à ×1,3 (le verre ne reprend plus le vert de l'aurore) ; aurore de l'app à 0,4 au lieu de 0,55 ; carte « Économies détectées » en dégradé graphite ; avatars, icônes des réglages, des avantages Premium, des étapes et du détail de facture en blanc ; titres de section en gris. Une teinte de verre déjà transparente garde son opacité.
- **Le vert reste réservé** à ce qui compte : boutons d'action, montants économisés, barres de progression, bouton scanner.
- **Paywall, essai annoncé une seule fois** : « 7 jours gratuits » apparaissait 4 fois (sous chaque offre, dans la phrase sous le bouton et sur le bouton). Il ne reste que sur le bouton « Essayer 7 jours gratuits » ; la phrase dessous dit seulement « Puis 24,99 €/an. Sans engagement. ». Les mentions légales d'Apple (renouvellement, fin de l'essai) restent inchangées.
- **Pas d'essai gratuit (décision du 9 déc.)** : l'essai de 7 jours est retiré dans App Store Connect. Les 3 analyses gratuites par mois servent déjà d'essai, et un essai illimité coûtait des analyses (IA, serveur) aux gens qui résilient avant de payer. Apple ne pénalise pas les résiliations pendant un essai : la décision porte sur le coût, pas sur un risque de blocage. L'app lit l'essai dans l'App Store : sans essai, le bouton dit « Passer à Premium », la ligne dessous « 24,99 €/an, renouvelé automatiquement. Sans engagement. », et les mentions légales ne parlent plus d'essai (test dédié).
- **Scanner remis au centre de la barre (retour du 9 déc.)** : le bouton scanner revient au milieu de la capsule, entre Factures et Économies, au lieu d'être à droite. Nouveau bouton : disque vert doux (dégradé vertical, ombre légère) avec un viseur dessiné sur mesure (4 coins arrondis et une ligne de lecture), à la place de l'icône Hugeicons jugée trop chargée. La pastille de l'onglet actif saute la place centrale.
- **Essai encore affiché** : l'app lit l'essai directement dans l'App Store. S'il apparaît encore, c'est que l'offre d'introduction existe toujours pour au moins un des deux abonnements dans App Store Connect.
- **Logo de la carte « Économies détectées »** : il était rogné par le bord de la carte et son fond noir formait un carré sur le nouveau gris. Nouveau fichier `assets/icon/logo_mark.png` (reçu détouré depuis l'image originale 1254 px : silhouette pleine du verre + lueur lumineuse, sans halo sombre ; 768 px) utilisé par `AppLogo` partout (accueil, connexion, démarrage) ; sur la carte, le logo est placé entièrement à l'intérieur (56 px).
- **Détourages du site refaits** : `landing/logo-mark.png` (logo de l'en-tête, 136 px pour les écrans Retina) et `landing/fakto.png` sont refaits avec la même méthode que l'app (silhouette pleine + lueur lumineuse) : plus de liseré sombre autour du reçu ni de Fakto. Recadrage au plus près du reçu pour garder la même taille visuelle dans l'en-tête. `app/assets/mascot/fakto.png` (Fakto de face, image de secours) suit la même correction.


## 46. Site : page liste d'attente Android refaite (2026-12-09)

- **`landing/liste-attente.html`** reprend le système de la nouvelle page d'accueil : Sora servie en local (plus de Google Fonts), fond #000302 avec la même aurore WebGL, cartes en verre (`glass`, `glass green`), en-tête identique (logo `logo-mark.png`, bouton « Télécharger »), favicon, apple-touch-icon, image de partage `og.png`, même pied de page (Confidentialité, CGU, Suppression de compte, Support). Ancien logo SVG, mascotte et emojis retirés.
- **Contenu** : titre « MyFakt arrive sur Android. », formulaire, rappel en 3 points (photo, comparaison CRE/ARCEP, économie), lien App Store pour les iPhone (placeholder `__APPSTORE_URL__` conservé). Deux colonnes sur ordinateur, une seule sur mobile.
- **Formulaire** : même appel Supabase (`/rest/v1/waitlist`, même clé, mêmes en-têtes, même corps `{ email }`), même logique (409 = déjà inscrit, autre échec = erreur). Champ avec `label`. États : e-mail vide ou invalide (message précis, champ en rose, aucune requête), envoi (bouton désactivé, « Envoi… »), succès (« C'est noté » coché, adresse rappelée), déjà inscrit, coupure réseau (vérifier la connexion) et erreur serveur (réessayer, sinon contact@myfakt.fr).
- **Animation** : GSAP local à l'ouverture ; rien ne bouge avec `prefers-reduced-motion`. Cibles tactiles ≥ 44 px, focus visible.
- **Vérifié** dans Chromium (Playwright) à 375×812 et 1440×900, requêtes Supabase interceptées (aucune vraie inscription). `index.html` n'est pas modifié.

**Règle de travail (9 déc.)** : à la demande de l'utilisateur, chaque modification terminée et vérifiée est fusionnée directement dans `main` (mise en ligne du site par Vercel), sans attendre de validation.
- **Essai masqué dans l'app (9 déc.)** : `BillingService.showTrial = false`. L'app n'affiche plus jamais « Essayer 7 jours gratuits », même si l'offre d'introduction existe encore dans App Store Connect : le bouton dit « Passer à Premium » sur l'annuel comme sur le mensuel. Tant que l'offre n'est pas supprimée dans App Store Connect, la feuille de paiement d'Apple peut encore proposer la semaine gratuite.

## 47. Captures App Store + barres du résultat (9 déc.)
- **Captures App Store** (version « vendeuse » : accroche par visuel, éléments clés agrandis hors du téléphone, iPhones inclinés) : 5 visuels iPhone 6,9 pouces (1320×2868, format accepté par App Store Connect) dans `store/screenshots/` : « Tu paies trop cher. On te le prouve. », « Scanne. Fakto fait le reste. », « Découvre ce que tu paies en trop. », « Toutes tes économies, d'un coup d'œil. », « Commence gratuitement. » (vrais écrans de l'app, données de démonstration). L'app est iPhone uniquement (`TARGETED_DEVICE_FAMILY = 1`) : pas de captures iPad à fournir.
- **Correctif** : les barres « Toi vs le marché » de l'écran de résultat avaient une hauteur nulle (FractionallySizedBox sans `heightFactor` dans un Container aligné) et restaient invisibles. Ajout de `heightFactor: 1`.
- **Refus App Store de la 1.0** (2.1 Performance : App Completeness) : message d'Apple à récupérer pour corriger ce qu'il vise. Penser à soumettre les deux abonnements avec la version.

## 48. Fiche App Store Connect à jour (9 déc.)
- **`docs/15_app_store_connect_a_remplir.md`** : tout ce qu'il faut remplir dans App Store Connect, dans l'ordre. Remplace les textes des docs 07 et 10 (juin), qui promettaient des lettres de résiliation, un essai de 7 jours et la surveillance des prix, absents de l'app.
- Points clés : accord des apps payantes actif avant tout (sinon « Offres indisponibles » au testeur → refus 2.1), deux abonnements `myfakt_premium_monthly` et `myfakt_premium_yearly2` sans offre d'introduction et soumis avec la version, description réécrite au « tu » avec les mentions d'abonnement et le lien vers les CGU, étiquettes de confidentialité (ajout « Historique d'achats », retrait des diagnostics), compte démo `demo@myfakt.fr` dans les infos de review.
- Reste à compléter sur le site : `[adresse]` et `[SIREN/SIRET]` dans `confidentialite.html` et `cgu.html`.
- **Remplissage App Store Connect (9 déc., via le navigateur)** :
  - Cause exacte du refus (message Apple du 11 juil.) : 2.1(b), les abonnements n'avaient pas été soumis (capture pour la review manquante).
  - Abonnements : aucun pays n'était coché → **France** cochée sur l'annuel et le mensuel. Prix déjà en place dans App Store Connect : **4,99 €/mois et 19,99 €/an** (et non 2,99 € / 24,99 €). Nom et description FR ajoutés au mensuel (« MyFakt Premium Mensuel »), nom FR du groupe (« MyFakt Premium »).
  - Page de version : texte promo, description (au « tu », sans prix chiffrés, avec CGU et confidentialité), mots-clés, URL support `https://www.myfakt.fr/support`, URL marketing, notes de review en anglais. Enregistré.
  - Confidentialité : URL de la politique corrigée (`http://myfakt.com/confidentialité` renvoyait 404 → `https://www.myfakt.fr/confidentialite`). Ajout de « Autres informations financières », « Photos ou vidéos », « Historique d'achats » (fonctionnalité de l'app, liées à l'identité, pas de suivi). Publié.
  - Reste à faire par Valentin : capture du paywall (vraie capture iPhone) sur chaque abonnement → « Ajouter pour vérification », vérifier l'accord des apps payantes, nouveau build Codemagic, puis soumettre la version avec les deux abonnements.
  - **Prix corrigés (9 déc., décision de Valentin)** : 4,99 € → **2,99 €/mois** et 19,99 € → **24,99 €/an** (pays de référence France, prix recalculés pour les autres pays). Vérifié dans App Store Connect.

## 49. Prix affichés dans l'app + écran de chargement (9 déc.)
- **Prix « 3,99 € / 17,99 € » vus par Valentin** : aucun prix n'est écrit en dur dans l'app (`BillingService` lit le prix renvoyé par l'App Store). L'écart vient du cache de l'App Store / du compte bac à sable et des builds déjà installés : Apple peut mettre jusqu'à quelques heures à propager un changement de prix. À revérifier après le nouveau build (2,99 € / 24,99 € attendus).
- **Écran de chargement refait** (`SplashView`, `app/lib/screens/auth_gate.dart`) : plus d'anneaux qui pulsent autour du logo. Fond noir identique à l'écran natif, logo seul de 96 pt au centre qui flotte doucement, aurore qui apparaît en fondu, fine barre verte seulement si le chargement dure plus de 1,2 s. Logo immobile si « Réduire les animations » est activé.
- **Écran de lancement natif iOS** (`app/tool/prepare_ios.sh`) : même fond que l'app (#000302 au lieu de #060B09) et le logo MyFakt au centre (images LaunchImage générées avec `sips` depuis `assets/icon/logo_mark.png`). Le passage de l'écran natif à l'écran Flutter se fait sans saut. L'« ancien logo » vu au lancement venait d'un ancien build installé (le nouveau build le remplace).
- Test : `app/test/splash_test.dart` (logo 96 pt, pas d'anneaux, barre après 1,2 s, animations réduites). `flutter analyze` sans erreur, 18 tests sur 18 OK.

## 50. Mentions légales du site complétées (9 déc.)
- `landing/cgu.html` et `landing/confidentialite.html` : éditeur **Valentin Delaunay**, entrepreneur individuel (micro-entreprise), 8 rue du Général Leclerc, 49220 Le Lion-d'Angers, **SIREN 101 074 821**. Même nom comme directeur de la publication / responsable du traitement et dans la rubrique contact. Date de mise à jour : 9 décembre 2026.
- Sous-traitants (confidentialité) : le champ « diagnostics ([outil]) » remplacé par ce que l'app utilise vraiment : notifications (Apple, Google Firebase Cloud Messaging) et paiements (Apple App Store). Aucun outil de diagnostic n'est intégré à l'app.
- Plus aucun champ entre crochets sur ces deux pages. Roadmap : case « Champs juridiques » cochée.
- Bandeau « Modèle à compléter avant publication… » retiré des deux pages (donnait l'impression d'un brouillon à l'équipe de vérification Apple). Hébergeur du site corrigé : **Vercel** (et non plus Cloudflare Pages).
- SIRET ajouté à côté du SIREN sur les deux pages : **101 074 821 00014**.
- Google Play retiré des CGU (distribution et abonnements : App Store seulement pour l'instant). Sous-traitant des notifications corrigé : **Apple Push Notification service** (l'app iOS n'utilise pas Firebase, réservé à une future version Android).

## 51. Vérifications avant soumission + build 143 (9 déc.)
- **Essai et anciens prix vus dans TestFlight (build 142)** : rien à corriger. App Store Connect n'a aucune offre d'introduction sur les deux abonnements, prix France 2,99 € / 24,99 €, aucun compte bac à sable (TestFlight utilise le vrai compte Apple, en France). La feuille de paiement d'Apple et les prix du paywall viennent du cache des serveurs d'Apple, qui met plusieurs heures à se mettre à jour. Capture du paywall à prendre une fois les bons prix affichés.
- **Accord des apps payantes** : actif. Reste à faire par Valentin dans App Store Connect → Business : mettre à jour l'adresse et le compte bancaire, compléter la rubrique DAC7 (ne bloque pas la soumission).
- **Build 143** lancé depuis GitHub Actions (« iOS — TestFlight », exécution 22, succès en 5 min 50 s) : contient le nouvel écran de lancement (logo) et le nouvel écran de chargement. Envoyé sur App Store Connect, en cours de traitement par Apple.
- **Distribution (9 déc.)** : passée un moment sur les 42 pays d'Europe, puis remise à la demande de Valentin sur **la France uniquement** (comparaisons basées sur les tarifs français CRE/ARCEP). Vérifié : app disponible en France seulement, abonnements mensuel et annuel en vente en France seulement.
- **Fiche App Store Connect vérifiée (9 déc.)** : nom « MyFakt : analyse tes factures » (29/30), sous-titre « Scanne, compare, économise » (26/30), catégorie Finance (secondaire vide, Utilitaires conseillée), âge 4+, conformité OK (commerçant DSA déclaré ; lignes Chine sans objet).
- ⚠️ **Supabase (nouveau compte de Valentin)** : les 9 Edge Functions sont déployées et le compte démo existe, mais **aucun secret personnalisé** n'est posé. Manquent au minimum `APPLE_SHARED_SECRET` (validation des abonnements) et une clé d'IA pour `extract-bill` (`GEMINI_API_KEY`, ou Vertex / compatible OpenAI). Sans eux : achats non validés et scans en échec → refus probable. À poser par Valentin dans Supabase → Edge Functions → Secrets avant la soumission.

## 52. Lecture des factures : Groq gratuit + nouvelles tentatives automatiques (9 déc.)
- **Moteur choisi : Groq, offre gratuite** (Gemini AI Studio introuvable sur le bon compte, Vertex bloqué, Grok/xAI et Mistral payants). Modèle de vision `qwen/qwen3.8-27b`, inclus dans l'offre gratuite : 30 requêtes/min, 1 000/jour, 8 000 jetons/min, 200 000/jour. Environ 50 scans par jour, mais seulement 2 par minute environ. Groq ne conserve pas les requêtes (journal anti-abus désactivable dans Settings → Data Controls). Branché par le mode « compatible OpenAI » existant, sans changer le code du moteur.
- Secrets à poser par Valentin dans Supabase → Edge Functions → Secrets : `OPENAI_BASE_URL` = `https://api.groq.com/openai/v1`, `OPENAI_MODEL` = `qwen/qwen3.8-27b`, `OPENAI_API_KEY` = sa clé Groq.
- **Nouvelles tentatives automatiques côté serveur** (`supabase/functions/_shared/llm_retry.ts`, branché dans `extract-bill`) : un refus passager (429 limite de débit, 5xx, coupure réseau) est relancé sans que le client voie d'erreur, en suivant le délai conseillé par le serveur (`retry-after`, `x-ratelimit-reset-*`), sinon attente 2 s, 4 s, 8 s… Jusqu'à 5 essais et 60 s d'attente au total (sous la limite de 150 s des Edge Functions). Le raisonnement `<think>` éventuel du modèle est retiré avant de lire le JSON. Réponse bornée à 2 000 jetons.
- Si le moteur reste saturé après tout ça : réponse **503**. L'app (`bill_service.dart`) ne la relance plus elle-même et affiche « Beaucoup de factures sont en cours de lecture. Réessaie dans une minute. » (partie app active à partir du prochain build ; le build 143 profite déjà des nouvelles tentatives côté serveur).
- Tests : `llm_retry.test.ts` (7 tests), `node --test` dans `supabase/functions` : 92 tests sur 92 OK.
- Page Confidentialité : le sous-traitant IA devient **Groq** (États-Unis), photo non conservée et jamais utilisée pour l'entraînement.
- Nouveau workflow `.github/workflows/supabase-functions.yml` (« Supabase — fonctions ») : redéploie seulement les Edge Functions (une seule si on la nomme), sans toucher aux secrets ni aux migrations, pour ne pas écraser `APPLE_SHARED_SECRET` posé à la main. `llm_retry.test.ts` ajouté à la CI.
- `extract-bill` redéployé le 9 déc. (workflow « Supabase — fonctions », exécution 1, 2e essai ; le 1er avait échoué sur une limite de GitHub au téléchargement de l'outil Supabase, sans rapport avec le code).
- À faire par Valentin : créer la clé Groq, désactiver la conservation des données (Data Controls), poser les 3 secrets, scanner une vraie facture sur le build 143.
- **Message rassurant pendant l'analyse** (`app/lib/screens/analysis_screen.dart`, demande de Valentin) : sous les étapes, une ligne fixe avec un bouclier vert : « Ta facture reste privée. Elle sert uniquement à ton analyse, la photo est supprimée juste après, et rien n’est vendu ni utilisé pour entraîner une IA. » L'astuce « Ta facture n’est jamais partagée… » est retirée (doublon, et inexacte : la photo passe par le prestataire IA). La déclaration « Confidentialité de l'app » d'App Store Connect reste inchangée : MyFakt enregistre bien les données de facture dans sa base, ce n'est pas lié au prestataire IA. Visible à partir du prochain build.
- **Premier vrai scan avec Groq (9 déc., 16 h) : erreur 500.** Journaux : Groq lit bien la facture, mais Qwen renvoie les lignes de détail sans les clés `label` / `amount` → le contrôle (Zod) rejetait toute la facture. Le nouvel essai se heurtait alors à la limite de 8 000 jetons/min (attente de 20 à 30 s), échouait pareil, puis l'app relançait 3 fois le 500 : plus d'une minute d'attente puis l'erreur.
  - Correctif : `supabase/functions/_shared/bill_normalize.ts` récupère les lignes sous d'autres noms (`description`, `libelle`, `montant`, `total`…, montants en texte « 12,34 € ») et ignore les lignes illisibles au lieu de tout faire échouer. Le modèle de réponse demandé à l'IA décrit maintenant la forme d'une ligne. Tests : `bill_normalize.test.ts` (4), 96 tests sur 96 OK.
  - Réponse inexploitable même après un nouvel essai : **422** (« facture illisible », non relancé par l'app) au lieu de 500.
  - Correctif déployé (workflow « Supabase — fonctions », exécution 2, succès). À revérifier par un nouveau scan sur le build 143.

## 53. Idées de Valentin pour après la 1.0 (9 déc.)
- **Import de PDF** (au lieu d'une photo seulement) : rendre la page du PDF en image sur le téléphone avant l'envoi (Groq ne lit que des images).
- **Analyse d'un devis ou d'une offre** : même circuit que le scan de facture, avec un document de type « devis/offre » (papier, PDF, capture). L'app dit si l'offre proposée vaut le coup par rapport au contrat actuel et au marché : prix réel sur 12/24 mois, frais cachés, engagement, prix après promotion.
- **Analyse de l'avis d'impôt** : repérer les pistes d'économies classiques (cases souvent oubliées : frais réels, dons, emploi à domicile, garde d'enfants, pension…), avec un rappel clair que ce n'est pas un conseil fiscal personnalisé. Données sensibles (numéro fiscal, revenus) : minimisation, suppression du document après lecture, mise à jour de la page Confidentialité et de la fiche App Store.
- **Offres du marché à jour sans intervention** : vérifier sur le nouveau compte Supabase que les tâches planifiées (`refresh-market-prices`, `watch-prices`, migration `0021_cron_jobs.sql`) et les sources sont actives. L'IA ne va pas sur internet : ce sont ces fonctions qui récupèrent les prix officiels. Jamais de prix inventé.
- **Téléphone + forfait au meilleur prix** (« iPhone 14 + forfait le moins cher avec X Go ») : nouvelle fonctionnalité, demande des sources fiables de prix des téléphones (version 1.2).
- **4 idées ajoutées à la demande de Valentin (9 déc.)** :
  - **Rappels de fin d'engagement** : prévenir quelques semaines avant la fin d'un engagement (forfait, box, assurance), le meilleur moment pour changer. Base existante côté serveur : alerte `contract_deadline` dans `_shared/smart_alerts.ts`, à partir de `contract.engagement_end_date` lue sur la facture. À brancher et afficher dans l'app actuelle.
  - **Détection des hausses de prix** : à chaque nouvelle facture, comparer avec la précédente du même fournisseur et alerter si le prix a augmenté. Base existante : alerte `price_increase` (même fichier). À vérifier de bout en bout dans l'app actuelle.
  - **Lettre de résiliation toute prête** : courrier généré en un clic selon le cadre légal (loi Hamon, résiliation infra-annuelle, loi Chatel, énergie sans préavis), en PDF à envoyer. Modèles déjà rédigés dans `docs/05_lettres_resiliation.md` ; pas encore dans l'app actuelle (l'alerte `letter_followup` existe côté serveur).
  - **Abonnements oubliés** : l'utilisateur scanne son relevé bancaire ; l'IA repère les prélèvements récurrents (streaming, salle de sport, applis…) et les montre avec le total par an, pour décider quoi résilier. Relevé bancaire = données sensibles : suppression après lecture, page Confidentialité et fiche App Store à mettre à jour.

## 54. Rassurer l'utilisateur sur ses données (9 déc.)
- Demande de Valentin : que personne n'ait peur de scanner. Règle : rassurer **sans rien promettre de faux** (l'app garde bien l'historique des factures : on ne dit jamais « rien n'est enregistré »).
- **Photo supprimée même quand la lecture échoue** (`extract-bill`, bloc d'erreur) : avant, elle restait stockée en cas d'échec. Côté app (`bill_service.dart`), si on renvoie la même photo après un échec, elle est renvoyée au serveur (sinon la nouvelle tentative échouait faute de photo). Le build 143 ne profite pas de ce second point.
- **Fiche « Tes données sont protégées »** (`app/lib/ui/privacy_promise.dart`) : 6 engagements vérifiés (photo supprimée, seul l'essentiel gardé et visible par toi seul, aucune IA entraînée, rien de vendu ni de pub, hébergé en Europe (Supabase Irlande) et chiffré, suppression facture/compte dans l'app) + lien vers la politique de confidentialité.
  - Lien vert avec bouclier dans la fenêtre « Scanne ta facture », avant d'ouvrir le scanner.
  - La ligne rassurante de l'écran d'analyse ouvre aussi cette fiche.
  - Tests : `app/test/privacy_promise_test.dart` (ouverture/fermeture, cible ≥ 44 pt, petit iPhone + texte ×2, aucune promesse « rien n'est enregistré »).
  - Le test « petit iPhone + texte ×2 » a révélé deux débordements, corrigés : la fiche défile entièrement, et le libellé des boutons en verre (`GlassButton`, utilisé partout dans l'app) rétrécit au lieu de déborder.
- **À prévoir avec l'analyse de l'avis d'impôt** (et du relevé bancaire) : message spécifique avant l'envoi : document très sensible, supprimé immédiatement après la lecture, seules les pistes d'économies sont gardées.
- Vérification de l'app (GitHub « App — vérification » n° 44) : analyse sans erreur, tous les tests OK. `extract-bill` redéployé (exécution 3). Prêt pour le build 144.

## 55. Clés Groq de secours (9 déc.)
- Demande de Valentin : l'offre payante de Groq (« Developer ») est fermée aux nouvelles inscriptions ; il crée des comptes Groq supplémentaires pour dépasser ~50 scans/jour. Risque signalé : les conditions de Groq interdisent sans doute ce cumul de comptes, et Groq peut bloquer tous les comptes liés. Décision de Valentin : on le fait quand même. À remplacer par une vraie solution dès que possible (offre payante Groq ou Gemini en secours).
- `supabase/functions/_shared/llm_retry.ts` : `collectKeys` lit `OPENAI_API_KEY`, puis `OPENAI_API_KEY_2`, `OPENAI_API_KEY_3`… (vides et doublons ignorés) ; `KeyRing` essaie les clés dans l'ordre, met en pause une clé refusée pour limite atteinte (429) jusqu'à la fin du délai annoncé et passe aussitôt à la suivante. Si toutes sont limitées : attente puis nouvel essai (jusqu'à 60 s), sinon 503. Une autre erreur (clé invalide, panne) ne fait pas basculer.
- `extract-bill` utilise ces clés. Tests : 5 nouveaux, 101 tests sur 101 OK.
- À faire par Valentin : ajouter dans Supabase → Edge Functions → Secrets `OPENAI_API_KEY_2` (et `OPENAI_API_KEY_3`) avec les clés des autres comptes. Rien d'autre à changer (même adresse, même modèle).
- Déployé (workflow « Supabase — fonctions », exécution 4, succès). Avec une seule clé, rien ne change : la bascule s'active dès que `OPENAI_API_KEY_2` est ajoutée.
- Vérifié le 9 déc. : `OPENAI_API_KEY`, `OPENAI_API_KEY_2` et `OPENAI_API_KEY_3` présentes dans Supabase, avec trois empreintes différentes (pas de doublon). Bascule active.

## 56. Build 144 et soumission (9 déc., feu vert de Valentin)
- Build 144 lancé (GitHub Actions « iOS — TestFlight », exécution 23).
- **Bloquant pour la soumission** : les deux abonnements (mensuel et annuel) sont en « Finaliser avant soumission » parce qu'il manque la **capture d'écran pour l'équipe de vérification** (rubrique « Informations destinées à l'équipe de vérification » de chaque abonnement). Il faut une vraie capture iPhone du paywall avec les bons prix (2,99 € / 24,99 €), à envoyer par Valentin (l'outil navigateur ne peut pas envoyer de fichier). Les captures marketing de `store/screenshots/` ne conviennent pas.
- **Soumis à Apple le 9 déc. (17:25)** : 4 éléments envoyés : version 1.0 (build 144), Premium Mensuel, Premium Annuel et le groupe d'abonnements. État : « En attente de vérification » (jusqu'à 48 h, Apple prévient par e-mail).
- Ce qu'il a fallu faire : captures d'écran du paywall ajoutées par Valentin sur les 2 abonnements ; build 141 remplacé par 144 ; version 1.0 retirée de l'ancienne soumission refusée (412eeb99) pour pouvoir partir avec les abonnements ; nouvelles questions d'âge d'Apple remplies (réseaux sociaux, position partagée, rencontres : non, la classification reste 4+) ; groupe d'abonnements ajouté à la soumission (Apple l'exige avec le premier abonnement).
- À vérifier plus tard : la classification par âge indique « Publicité : oui » (réponse déjà présente) alors que l'app promet « pas de pub ». Avertissements Chine continentale (évaluation de sécurité, déclaration IA) : ils ne bloquent pas, sauf si l'app est proposée en Chine.
- Prochain chantier proposé : sources de prix énergie (adresses CRE absentes du nouveau compte Supabase, prix figés depuis juillet) et détection des nouveaux fournisseurs.

## 57. Prix de l'énergie de nouveau à jour automatiquement (9 déc.)
- Constat : depuis le passage au nouveau compte Supabase, plus aucune mise à jour automatique. (1) Les secrets `GAS_PRICE_SOURCE_URL` / `ELEC_PRICE_SOURCE_URL` n'existaient plus. (2) Supabase refusait les appels de pg_cron à `refresh-market-prices` et `watch-prices` (401 « Missing authorization header »), car elles n'étaient pas déclarées sans connexion dans `supabase/config.toml`.
- Correctif (commit 297a68f) : `refresh-market-prices` utilise par défaut les fichiers Open Data officiels de la CRE (`https://www.cre.fr/fileadmin/Documents/Open_data/Marches_de_detail/OPEN_DATA_GRDF.xlsx` et `.../Option_Base.csv`) ; un secret peut encore les remplacer. `config.toml` : `verify_jwt = false` pour `refresh-market-prices` et `watch-prices`. Les deux fonctions sont déployées (workflow « Supabase — fonctions », exécutions 5 et 6).
- Vérifié en prod en appelant les fonctions comme le fait pg_cron : électricité 0,19398 → **0,2001 €/kWh** (tarif réglementé option Base 6 kVA, en vigueur depuis le 1er août 2026) ; gaz 0,16421 → **0,20626 €/kWh** (dernière ligne du fichier CRE « Historique PRVG moyen »). `watch-prices` répond OK (2 utilisateurs vérifiés, aucune hausse détectée).
- Tâches planifiées présentes et actives sur le nouveau compte : `refresh-market-prices-monthly` (1er du mois, 06:00 UTC), `watch-prices-weekly` (lundi, 07:00 UTC). Elles n'avaient encore jamais tourné sur ce compte.
- **Encore en panne** : `generate-smart-alerts-hourly` et `dispatch-smart-alerts` échouent à chaque passage (« null value in column url ») : le secret Vault `project_url` manque sur le nouveau compte, et sans doute `smart_alerts_cron_secret`, `SMART_ALERTS_CRON_SECRET` (Edge Functions) et les clés APNs (cf. section « Déploiement requis » des alertes intelligentes). Les notifications push intelligentes ne partent donc pas. Valentin doit créer ces secrets lui-même.
- Toujours manuel : prix mobile, box et assurances, offres des fournisseurs ; un nouveau fournisseur (type Octopus) n'apparaît pas tout seul. Pistes : liste officielle des fournisseurs et comparateur du Médiateur national de l'énergie, tâche qui signale un nouveau fournisseur, bouton « offre manquante » pour les utilisateurs.
- Guide pas à pas pour Valentin : `docs/16_secrets_alertes_intelligentes.md`. Vérifié le 9 déc. : le Vault du nouveau compte est vide, et aucun des secrets suivants n'existe : `project_url` et `smart_alerts_cron_secret` (Vault), `SMART_ALERTS_CRON_SECRET`, `APNS_KEY_ID`, `APNS_TEAM_ID`, `APNS_PRIVATE_KEY`, `APNS_BUNDLE_ID` (= `com.valentindelaunay.fakt`) et `APNS_ENVIRONMENT` (= `production`) dans Edge Functions. Une fois ces secrets créés, vérifier l'historique des tâches planifiées, puis la réception d'une vraie notification sur iPhone.
- 9 déc., 16:44 : Claude a créé dans le Vault `project_url` (adresse publique du projet) et `smart_alerts_cron_secret` (valeur aléatoire tirée par la base avec `gen_random_bytes(32)`, que personne n'a vue). Depuis 16:45, les tâches ne plantent plus : l'appel part. Les deux fonctions répondent pour l'instant 401, ce qui est normal tant que `SMART_ALERTS_CRON_SECRET` n'est pas créé côté Edge Functions. Reste à faire par Valentin : recopier la valeur du Vault dans `SMART_ALERTS_CRON_SECRET`, puis créer les 5 secrets APNs (guide `docs/16`, étapes 3 et 4). À noter : le premier appel de pg_net a abandonné au bout de 5 s, probablement un démarrage à froid de la fonction ; à surveiller une fois le secret en place.
- 9 déc., 16:55, **vérifié** : les 6 secrets Edge Functions sont présents (`SMART_ALERTS_CRON_SECRET` et les 5 `APNS_*`). Contrôle par empreintes, sans lire les valeurs : `APNS_BUNDLE_ID` = `com.valentindelaunay.fakt`, `APNS_ENVIRONMENT` = `production`, et `SMART_ALERTS_CRON_SECRET` identique au secret du Vault. `dispatch-alerts` accepte la tâche planifiée (200, `{"ok":true,"claimed":0,"sent":0}`). `generate-smart-alerts` tourne à la 17e minute de chaque heure.
- **Découverte importante** : l'app actuelle (`app/`, réécrite de zéro) n'a **aucun code de notifications push** (pas d'inscription de l'iPhone, pas de lecture des alertes) : `device_tokens` = 0 et `alerts` = 0. Le serveur est prêt, mais aucune notification ne peut arriver tant que l'app n'inscrit pas l'appareil (demande de permission + envoi du jeton APNs dans `device_tokens`) et n'affiche pas les alertes. Nouveau chantier, à faire après l'acceptation d'Apple (il demande un nouveau build et une nouvelle soumission).

## 58. Série mensuelle de vérification (9 déc.)
- Origine : analyse d'une vidéo sur les « streaks » (Duolingo, Snapchat, Apple Watch, GitHub). À retenir pour Fakt : une série **quotidienne** n'a pas de sens (une facture arrive une fois par mois) ; il faut une action minuscule, des jokers, un progrès visible, pas de menace, et ne jamais laisser croire qu'une série cassée efface tout.
- Règles (`app/lib/streak.dart`, pur Dart) : 1 scan dans le mois valide le mois ; le mois en cours n'est jamais un échec ; un mois sauté consomme un joker au lieu de casser la série ; 1 joker au départ, +1 tous les 3 mois validés d'affilée, 2 au maximum. Calculée côté app à partir de `bills.created_at` (aucune migration). Supprimer toutes les factures d'un mois retire ce mois de la série.
- Paliers d'économies détectées à collectionner : 50, 100, 250, 500, 1 000, 2 000, 5 000 €.
- Accueil (`home_tab.dart`, `StreakCard`, sous la carte « Scanner », dès la 1re facture) : 12 cases (pleine = scanné, bouclier = joker, contour = mois en cours), pastille jokers, message encourageant, lien « Valider ce mois » si le mois n'est pas validé, points dorés des paliers. Série cassée : « Ta série s'est arrêtée, pas tes économies : X € détectés restent acquis. »
- Tests : `app/test/streak_test.dart` (8 cas, logique vérifiée avec le SDK Dart). Partie Flutter non compilée ici (pas de SDK Flutter dans le conteneur) : à vérifier au prochain build.
- Pas encore fait : rappel de fin de mois (l'app n'a pas encore de code push, cf. section 57) ; bouton d'engagement « Je m'engage à vérifier mes factures chaque mois » dans l'onboarding. Demande un nouveau build après la 1.0 en cours de vérification (build 144).

## 59. Importer une facture depuis l'app Fichiers (9 déc.)
- Demande de Valentin : sa facture est dans Fichiers (iCloud Drive, Sur mon iPhone), pas dans Photos ; l'app ne proposait que le scanner ou Photos.
- Feuille « Scanne ta facture » : le bouton « Importer depuis Photos » devient deux boutons **Photos** et **Fichiers** (`ScanSource` dans `home_shell.dart`).
- `ScanService.pickFile()` : sélecteur de documents iOS (`file_picker` ^13.6.1), formats PDF, JPEG, PNG, HEIC. Un PDF est converti en image (1re page, 2000 px, fond blanc) par `pdfx` ^2.11.1 car l'IA ne lit que des images ; HEIC décodé par iOS puis ré-encodé. PDF protégé par mot de passe : message clair (« fais plutôt une capture d'écran »).
- `file_picker` exige **iOS 14 minimum** : `tool/prepare_ios.sh` règle `IPHONEOS_DEPLOYMENT_TARGET = 14.0` (et le Podfile s'il existe).
- **Non compilé** (vérification Flutter interrompue) : à vérifier au prochain build, ainsi que la carte de série (section 58).
- Idée en attente de la décision de Valentin : limite d'usage raisonnable pour Premium (ex. 10 scans/jour, 60/mois) dans `extract-bill`, pour qu'un abonné ne vide pas le quota gratuit Groq de tout le monde.

## 60. Limite d'usage raisonnable de Premium (9 déc.)
- Décision de Valentin : limite **cachée** de **100 analyses par mois** en Premium (« illimité » reste affiché). But : empêcher un abonné de scanner pour toute sa famille et de vider le quota gratuit Groq de tous ; côté coût, il faudrait ~300 à 400 scans/mois pour qu'un abonné devienne non rentable.
- `extract-bill` : `PREMIUM_SCANS_PER_MONTH = 100`, même comptage que le gratuit (`scan_usage`, mois UTC). Au-delà : réponse 402 `quota_premium_fair_use` avec le message « Tu as analysé 100 factures ce mois-ci : c'est la limite d'usage personnel de Premium. Tes analyses reviennent le 1er … ». L'app actuelle (build 144) l'affiche déjà proprement (écran « Analyses du mois épuisées », sans proposer Premium) : aucun nouveau build nécessaire.
- CGU (`landing/cgu.html`, section 7) : paragraphe « Usage raisonnable » (usage personnel et du foyer, suspension au-delà de 100 analyses dans le mois jusqu'au 1er du mois suivant).
- `extract-bill` **déployé en production** le 9 déc. (workflow « Supabase — fonctions », exécution 7, depuis la branche `claude/sharp-turing-948c9r`, succès) : la limite est active. Reste à mettre en ligne la page CGU.

## 61. Prix mobile, box et assurances mis à jour automatiquement (9 déc.)
- Demande de Valentin : des sources automatiques pour les catégories figées. Il n'existe pas de source officielle gratuite qui donne chaque mois « le prix moyen d'un forfait mobile » ou « d'une assurance auto ». En revanche, l'**INSEE publie chaque mois l'évolution officielle de ces prix** (indice des prix à la consommation, base 2025, France entière), via l'API BDM gratuite et sans clé.
- Méthode (`supabase/functions/_shared/ipc_index.ts`, logique pure + 5 tests) : on garde la valeur sourcée déjà en base (ARCEP, études de marché ; migrations 0006, 0007, 0009) avec sa période, et on la fait évoluer comme l'indice : `valeur = valeur_ancre × IPC(dernier mois) / IPC(moyenne des mois de l'ancre)`. Toujours depuis l'ancre (pas de dérive). Rien n'est écrit si l'indice manque ou si le résultat sort de la fourchette de plausibilité.
- Séries INSEE : mobile 08.3.2 (`011817024`, ancre T4 2025), box 08.3.4 « télécoms groupés » (`011817052`, ancre 2025), assurance auto 12.1.4.1 (`011817872`), habitation 12.1.3.0 (`011817857`), mutuelle 12.1.2.0 (`011817843`), ancres 2025.
- Branché dans `refresh-market-prices` (tâche mensuelle, 1er du mois) : une URL `*_PRICE_SOURCE_URL` garde la priorité si elle est configurée, sinon réindexation INSEE.
- Vérifié sur la vraie API (indice d'octobre 2026) : mobile 21,46 → **24,69 €/mois** (×1,151), box 44,40 → **42,14 €** (×0,949), auto 62,50 → **67,14 €** (×1,074), habitation 17,00 → **17,61 €** (×1,036), mutuelle 50,00 → **50,52 €** (×1,010).
- Limites : c'est l'évolution des prix appliquée à une moyenne de départ, pas un nouveau relevé ; l'ancre elle-même reste à rafraîchir une fois par an (nouvel observatoire ARCEP annuel, nouvelles moyennes). Les **offres et fournisseurs** (noms, prix, liens) restent saisis à la main.
- Le workflow de déploiement lance aussi les tests `ipc_index` et `price_sources`.
- **Mise à jour hebdomadaire** (demande de Valentin : « que ça se mette à jour automatiquement à chaque fois ») : migration `0031_refresh_prices_weekly.sql` : `refresh-market-prices` passe du 1er du mois à **chaque lundi 06:00 UTC** (tâche `refresh-market-prices-weekly`, l'ancienne mensuelle est retirée). Un nouvel indice INSEE ou un nouveau tarif CRE est pris en compte sous 7 jours. `cron_setup.sql` aligné.
- **Pas encore en production** : le déploiement automatique a été bloqué par le contrôle de sécurité de la session. À lancer par Valentin (ou à autoriser) : workflow « Supabase — fonctions » avec `refresh-market-prices`, puis workflow des migrations (`supabase-deploy.yml`) pour la 0031, depuis la branche `claude/sharp-turing-948c9r`.

## 62. Catalogue des fournisseurs complété et nettoyé (9 déc.)
- Question de Valentin : « il nous manque sûrement des fournisseurs ou des mutuelles ». Oui : seulement 2 banques, 9 mutuelles (sans Harmonie Mutuelle, MGEN, Alan, Malakoff Humanis…), et des marques disparues encore proposées.
- Migration `0032_providers_catalog_dec2026.sql` : **60 fournisseurs ajoutés ou mis à jour**, chaque site appelé le 9 déc. (200, ou 403 = site actif qui bloque les robots). Mutuelles : Harmonie Mutuelle, MGEN, Alan, Malakoff Humanis, AG2R La Mondiale, April, Allianz, MMA, Santiane, Néoliane, MAAF, MAIF. Banques en ligne : Boursobank, Hello bank!, Fortuneo, Monabanq, BforBank (+ Revolut, N26 mis à jour) ; banques traditionnelles (BNP Paribas, Société Générale, Crédit Agricole, LCL, Caisse d'Épargne, Banque Populaire, Crédit Mutuel, CIC, La Banque Postale) ajoutées pour être reconnues, pas proposées. Assurances : MMA, Generali, L'olivier, April, Crédit Agricole Assurances, Leocare, Acheel, Hiscox. Énergie : OHM Énergie, Happ-e, Primeo, Gazel, Urban Solar, Alterna (élec + duale), Plenitude, Octopus et EDF en gaz. Mobile : Prixtel, Coriolis, YouPrice, Lebara. Box : Sosh, RED by SFR, B&You, K-Net.
- Nettoyage : **Vattenfall** (repris par Alterna), **Amaguiz** (fermé, renvoie vers Groupama) et **Wekiwi** (site injoignable, à revérifier) ne sont plus proposés. Sites corrigés : B&You, Leocare, Cdiscount Mobile. Écartés : Plüm (racheté par Octopus), Mega Énergie (injoignable).
- Nouvelle colonne `providers.active` : `false` = reconnu sur une facture mais jamais proposé (marques disparues, banques traditionnelles, Pro BTP réservé au BTP).
- `compare-bill` : ne liste que les fournisseurs `active` et n'est plus coupé à 12 fournisseurs pris au hasard (tri par `sortOffers`, puis 4 offres affichées). Si la 0032 n’est pas encore passée, il garde l'ancien comportement.
- Vérifié : les 30 migrations rejouées sur un Postgres 16 vierge sans erreur. Après la 0032 : 20 fournisseurs proposés en électricité, 17 en gaz, 19 en mobile, 12 en box, 22 en auto, 18 en habitation, 22 en mutuelle, 10 en banque.
- Reste : les **prix des offres** restent vides (aucun tarif inventé) ; les doublons de casse existants (MACIF/Macif, ilek/Ilek, SwissLife/Swiss Life) ne sont pas fusionnés (des factures peuvent y être liées). **Pas encore en production** : appliquer la 0032 (workflow des migrations) puis déployer `compare-bill`.
- Migrations renumérotées **0031** (hebdo) et **0032** (fournisseurs) : la branche `notifications-premium` occupe déjà 0029 (`0029_engagement_notifications.sql`) ; 0030 laissé libre.
- **Déployé en production le 9 déc. (19:39)** : workflow « Supabase — déploiement » (exécution 48388325126, depuis `claude/sharp-turing-948c9r`, succès). Migrations 0031 (mise à jour chaque lundi) et 0032 (fournisseurs) appliquées ; toutes les fonctions redéployées, dont `compare-bill` et `refresh-market-prices`. Premier passage automatique des nouveaux prix INSEE : lundi 14 déc., 06:00 UTC. Reste : fusionner la branche dans `main`.

## 63. Mise en ligne complète (9 déc., 19:45)
- Branche `claude/sharp-turing-948c9r` **fusionnée dans `main`** (avance rapide, `4b22cb5`). Vercel a publié le site : la page **CGU avec « Usage raisonnable »** est en ligne sur https://www.myfakt.fr/cgu (vérifié).
- `refresh-market-prices` lancé à la main en production (réponse `ok`) : gaz 0,20626 €/kWh, électricité 0,2001 €/kWh, **mobile 24,69 €/mois, box 42,14 €, assurance auto 67,14 €, habitation 17,61 €, mutuelle 50,52 €** (réindexation INSEE). Ensuite : chaque lundi à 06:00 UTC.
- **Problème découvert : l'eau ne se met plus à jour.** L'API Hub'Eau « Indicateurs des services » utilisée pour les prix de l'eau par département a été **fermée le 10 sept. 2026** (réponse « 410 Gone »). Les données passent sur le site SISPEA (services.eaufrance.fr), sans API de remplacement connue. Rien n'est cassé (la fonction n'écrit rien et garde les anciennes valeurs, 2024), mais les 96 prix départementaux vieillissent. À faire : brancher les fichiers de téléchargement SISPEA (ou le jeu de données data.gouv « Services publics d'eau potable »). L'eau n'est pas comparée à des offres (monopole local), l'impact est limité à l'analyse.

## 64. Prix de l'eau : nouvelle source SISPEA (9 déc.)
- L'API Hub'Eau étant fermée (section 63), les prix de l'eau par département viennent maintenant des **fichiers officiels SISPEA (OFB)** : `https://www.services.eaufrance.fr/documents/tarifsDescriptions/tarifs_AEP_<année>.xls` et `tarifs_AC_<année>.xls`, onglet « Détail tarifaire » (département, population desservie, prix TTC au m³ pour 120 m³ : D102.0 eau potable, D204.0 assainissement).
- Calcul (`supabase/scripts/refresh_water_prices.py`) : par département, moyenne **pondérée par la population** des services (eau potable) + idem (assainissement). Garde-fous identiques à `_shared/water_prices.ts` (composante 0,2–8 €/m³, total 1–12 €/m³, ≥ 3 services) ; rien d'écrit sous 50 départements. Prend l'exercice le plus récent exploitable (2026 vide pour l'instant → **2025 : 92 départements**, ex. Paris 4,61 €/m³, Bouches-du-Rhône 4,12, Maine-et-Loire 4,94, Gironde 4,82, Rhône 4,20).
- Trop lourd pour une Edge Function (~30 Mo d'Excel) : tourne dans GitHub Actions (`.github/workflows/water-prices.yml`, le 3 de chaque mois à 05:23 UTC + lancement manuel) et écrit via l'API Supabase (`SUPABASE_ACCESS_TOKEN`). La ligne nationale `FR` n'est pas touchée.
- `refresh-market-prices` n'appelle plus Hub'Eau (code mort retiré).
- **Premier passage en production le 9 déc.** (workflow « Prix de l'eau (SISPEA) », exécution 48394572624, succès) : 92 départements écrits (exercice 2025). La version déployée de `refresh-market-prices` contient encore l'appel Hub'Eau (sans effet, il note juste « indisponible ») : il partira au prochain déploiement des fonctions.

## 65. Marketing : scripts vidéo v2 (9 déc.)
- `marketing/01_scripts_videos.md` réécrit (TikTok / Reels / Shorts) : 10 scripts, banque d'accroches inspirée de la vidéo sur les séries (résultat immédiat, progrès visible, petite action, optimisme, mascotte Fakto), plan de test sur 4 semaines, checklist de tournage, règles de marque.
- Promesses corrigées : « 20 secondes » (ce que dit l'app) au lieu de « 10 » ; plus de montants inventés (que des vrais scans filmés) ; formulation confidentialité alignée mot pour mot sur `landing/confidentialite.html`.
- **Découverte** : l'app réécrite **ne génère plus de lettre de résiliation**, alors que l'ancien script V2 et `docs/09_plan_lancement_marketing.md` (message d'appui n°3) la promettent. Retiré des scripts ; `docs/09`, le kit presse et la fiche App Store sont à vérifier sur ce point.
- Scripts V7 (import PDF depuis Fichiers) et V8 (série mensuelle) marqués « prochain build ».

## 66. Instagram + référencement Google (9 déc.)
- **Posts Instagram** : `marketing/instagram/make_posts.js` génère 9 posts (1080×1350) + 1 story (1080×1920) dans `marketing/instagram/posts/` (charte, captures App Store, Fakto). Légendes, hashtags et calendrier J-2 → J+7 : `marketing/instagram/legendes.md`.
- **SEO du site** : canonical, og:url, JSON-LD et sitemap pointaient vers `myfakt.fr/...html`, adresses redirigées vers `www.myfakt.fr/...` → Google voyait des pages « redirigées ». Tout est aligné sur `https://www.myfakt.fr` (URL propres), sitemap régénéré, `robots.txt` → sitemap www, JSON-LD `WebSite` avec `alternateName` (« My Fakt », « Fakt ») pour la recherche « myfakt ».
- **À faire par Valentin** : Google Search Console (propriété domaine `myfakt.fr`, enregistrement TXT DNS, envoi du sitemap, demande d'indexation de l'accueil). Le jour J : remplacer les 12 `__APPSTORE_URL__` du site par le lien App Store.
- **Vertical TikTok / stories** : `marketing/tiktok/make_vertical.js` génère 11 visuels 1080×1920 (carrousel photo TikTok T1–T5, stories S1–S6 avec emplacements pour stickers compte à rebours / sondage / lien) + 2 diaporamas MP4 muets (13 s et 11 s, son à ajouter dans TikTok). Calendrier et légendes : `marketing/tiktok/legendes.md`.
- **Buffer connecté (9 déc.)** : comptes faktinapp Instagram (pro) + TikTok reliés à Buffer (offre gratuite, 10 publications en attente par compte). Programmés pour le **10 déc. 12 h 30** : carrousel Instagram « comment ça marche » (3 images) et carrousel TikTok T1–T5 (mention « contenu promotionnel »). Aussi programmés : Instagram « trop cher » 12 déc. 18 h 30, sources 14 déc., données 16 déc., Fakto 18 déc. ; TikTok vidéo « sources et données » 14 déc. 18 h 30. En brouillon (à publier le jour de la validation Apple) : Instagram « C'est sorti » et TikTok vidéo « comment ça marche ».
- **Calendrier « à fond » (9 déc.)** : `marketing/tiktok/make_hooks.js` génère 7 vidéos TikTok à accroches différentes (mobile, assurance, créateur, tout, box, élec, Fakto). Files Buffer pleines (10/10 par compte) : TikTok 1 vidéo par jour du 12 au 20 déc. à 19 h (H8 mutuelle le 20) ; Instagram + 2 Reels (13 et 15 déc. 12 h 30) et 3 stories (13, 15, 17 déc. 19 h).
- **Remplissage automatique quotidien** : règles dans `marketing/social/REFILL.md`. Une tâche programmée (chaque soir 21 h 13, heure de Paris) crée de nouveaux contenus et remet les files Buffer à 10/10 sur Instagram et TikTok.

## 69. Ménage Buffer (9 déc., 22 h)
- **Remplissage automatique annulé** (tâche quotidienne de 21 h 13 supprimée) à la demande de Valentin.
- **14 publications supprimées** : les 13 vidéos « accroche » (H1–H13) étaient presque identiques (même Fakto, même grand vide, mêmes 4 slides T2–T5) et jugées moches ; le brouillon TikTok du jour J reprenait le carrousel du 10 déc.
- **Reste programmé** : Instagram = carrousel 10 déc., posts 02 (12 déc.), 06 (14 déc.), 07 (16 déc.), 08 (18 déc.) + brouillon « C'est sorti » ; TikTok = carrousel 10 déc. + vidéo sources (14 déc.).
- Les vidéos H* restent dans `marketing/tiktok/visuels/` mais ne doivent plus être publiées telles quelles.
- **TikTok 14 déc.** : l'ancienne vidéo « sources » (diaporama) est supprimée de Buffer. Nouvelle vidéo animée image par image (`marketing/tiktok/make_motion.js` → `visuels/VIDEO_sources_motion.mp4`, 13,5 s) : « Comparé à quoi ? », cartes CRE / INSEE / SISPEA, « mis à jour chaque semaine », écran de l'app, fin avec Fakto. Validée par Valentin, avec musique originale générée (`make_music.py` : pop électro 120 BPM + bruitages calés sur l'animation, aucun droit d'auteur). **Programmée sur TikTok le 14 déc. à 18 h 30** (post 6b19ca0c…).

## 70. HyperFrames (HeyGen) pour les vidéos
- Installé dans le dépôt avec `npx skills add heygen-com/hyperframes --agent claude-code` : skills `hyperframes`, `hyperframes-cli`, `hyperframes-registry` (≈450 blocs : transitions, titres animés, sous-titres…), `media-use` (musique, bruitages, voix). Les 5 autres skills du paquet (figma, slideshow, reverse-any-video, style-sampling, remotion-to-hyperframes) ont été retirés pour ne pas alourdir les sessions.
- CLI vérifiée : `npx hyperframes` 0.10.29, `hyperframes doctor` OK (ffmpeg, Chrome).
- Les prochaines vidéos TikTok/Reels se feront avec HyperFrames ; `make_motion.js` + `make_music.py` restent en secours.
- Site internet : refonte « motion design » abandonnée à la demande de Valentin.
- **Comparaison HyperFrames** : même vidéo « Comparé à quoi ? » refaite avec HyperFrames (`marketing/tiktok/hf_sources/`, rendu `visuels/VIDEO_sources_hyperframes.mp4`, côte à côte `visuels/COMPARAISON_sans_avec_hyperframes.mp4`). Apports : `hyperframes check` (zones sûres TikTok, contraste, durée de lecture des textes, erreurs de rendu), règles de mouvement (titres mot par mot, ressorts, transition « iris » depuis la pastille, flou de mouvement), image 0 = accroche lisible. Musique du catalogue HeyGen : nécessite la connexion gratuite `npx hyperframes auth login` (pas faite) ; en attendant, même musique générée que la version manuelle. La vidéo programmée le 14 déc. reste la version manuelle tant que Valentin n'a pas choisi.
- Verdict : HyperFrames meilleur, mais centrage à revoir sur les prochaines ; c'était un essai, la version manuelle reste programmée le 14 déc.

## 71. Stratégie réseaux sociaux (10 déc., décision de Valentin)
- **TikTok : des vidéos « 10 fois meilleures »**, motion design à fond avec HyperFrames. Cas principal : Valentin envoie ses rushes (face caméra, écran), je fais un montage hyper clean (coupes des blancs, zooms, sous-titres mot par mot, motion design au-dessus de sa tête : cartes de prix, sources, écran de l'app, Fakto ; transitions, musique et bruitages). Sinon, vidéos 100 % motion design. Qualité avant quantité, aperçu validé par Valentin avant toute programmation.
- **Instagram : un post par jour en continu** (posts et carrousels variés, sans doublon) pour relancer la clientèle, et **des Reels de temps en temps** montés à partir des vidéos de Valentin.
- Procédure, règles de qualité (centrage, zones sûres) et règles de marque : `marketing/social/REFILL.md` (réécrit). Rushes bruts dans `marketing/rushes/` (ignoré par git).
- Le remplissage automatique reste arrêté tant que Valentin n'a pas validé sa relance.
- **Instagram tous les jours (10 déc.)** : 6 nouveaux posts créés (`marketing/instagram/make_daily.js`) et programmés à 18 h 30 pour combler les jours vides : 11 (3 factures jamais vérifiées), 13 (vrai/faux : changer de fournisseur d'électricité ne coupe pas le courant), 15 (POV facture illisible), 17 (les 3 parts d'une facture d'électricité), 19 (checklist avant janvier), 20 (vrai/faux : résiliation des assurances après 1 an). Instagram a maintenant un post chaque jour du 11 au 20 déc. (10/10 dans Buffer).

## 72. Google Search Console + liens réseaux (10 déc.)
- Propriété « Domaine » `myfakt.fr` validée par Valentin (enregistrement CNAME chez Vercel DNS). Sitemap à envoyer avec l'URL complète `https://www.myfakt.fr/sitemap.xml`, indexation de `https://www.myfakt.fr/` demandée.
- Fiche d'établissement Google (Business Profile) écartée : réservée aux entreprises avec accueil physique.
- `landing/index.html` : `sameAs` Instagram + TikTok (@faktinapp) ajoutés au JSON-LD Organization, et liens Instagram / TikTok dans le pied de page (rel="me"), pour aider Google à relier site et réseaux (knowledge panel).

## 73. Vidéo « 12 testeurs Android » (10 déc.)
- **V2 (refaite après « tu peux faire 10 fois mieux »)** : projet HyperFrames `marketing/tiktok/hf_testeurs/`, 20,5 s, 1080×1920, calée sur un tempo de 128 BPM.
  1. « On cherche 12 » : un 12 en vraie 3D (three.js, métal vert, studio de softbox), qui pivote, fait un tour complet sur le temps 4, puis la caméra plonge dans le « 1 » → son vert devient le monde suivant.
  2. Monde vert : « MyFakt / arrive / sur » claquent un par temps (échelle 2,6 → 1 + secousse caméra), lettres d'ANDROID qui tombent, pilule « MAIS… », lame noire en diagonale → « Google exige 12 testeurs pendant 14 jours », le 12 tourne comme une machine à sous puis file vers le haut.
  3. Le 12 devient le compteur : 12 places arrivent du fond en 3D, la n°7 se retourne (« TOI ? »), la caméra avance et la place grandit jusqu'à remplir l'écran.
  4. Monde vert : « Ce que tu y gagnes », 3 avantages en coups de fouet verticaux (avant-première, 100 % gratuit, ton avis compte) avec numéro fantôme 01→03 ; l'icône de message devient le monde noir.
  5. Conversation sur téléphone (« On cherche 12 testeurs Android » → « Je veux tester ! » → « Top ! Je t'envoie le lien »), puis flash, Fakto, « Envoie-moi un message — en privé sur @faktinapp », logo (tenu plus de 2 s).
- Musique originale 128 BPM + bruitages sur chaque action. Fichier : `marketing/tiktok/visuels/VIDEO_testeurs_android.mp4` (V1 remplacée).
- Aucun chiffre inventé : 12 places libres (exigence Google : 12 testeurs pendant 14 jours), pas de faux inscrits.
- Recentrée (V2.1) : tout est centré sur le milieu de l'écran (x = 540) et descendu d'environ 100 px pour être au centre vertical, à la demande de Valentin. Règle pour les prochaines vidéos : centrer sur le vrai milieu, pas sur la zone sûre TikTok décalée à gauche.
- Pas encore programmée dans Buffer (attente du feu vert de Valentin).

## 74. Sons des vidéos : Openverse + Earshot (10 déc.)
- Règle de Valentin : à partir de maintenant, toutes les vidéos utilisent la musique d'**Openverse** (CC0 de préférence, CC BY crédité dans la légende) et les bruitages d'**Earshot** (générés en local, libres d'usage). `make_music.py` n'est plus utilisé.
- Outils dans `marketing/tiktok/sound/` : `SOURCES.md` (procédure + crédits), `sfx/` (13 bruitages Earshot), `music/` (extraits), `mix_testeurs.py` (mixage calé sur les actions).
- Vidéo « 12 testeurs Android » re-sonorisée : « Free EDM Song » de Seth_Makes_Sounds (CC0, Freesound via Openverse), accélérée de 123 à 128 BPM pour tomber pile sur le montage (le drop arrive au passage au monde vert, 2,82 s) + bruitages Earshot sur chaque action.
- **Version sans musique (10 déc.)** : `marketing/tiktok/visuels/VIDEO_testeurs_android_SANS_MUSIQUE.mp4` (bruitages Earshot seuls, `python3 sound/mix_testeurs.py --sans-musique`). Valentin ajoute un son tendance dans l'app TikTok / Instagram au moment de publier (comptes pro : seulement les sons « usage commercial » ; tendances via TikTok Creative Center). Buffer ne sait pas ajouter ces sons → publication depuis le téléphone pour ces vidéos.

## 75. Hors MyFakt : pub « 12 testeurs Android » pour M'Hair Studio (11 déc.)
- Faite dans le dépôt `LSSHRTT/COIFFURE`, branche `claude/mhair-testeurs-android`, dossier `marketing/` (voir son README).
- Story Instagram 1080×1920 (22 s) + post 1080×1350, aux couleurs de M'Hair Studio (ivoire, encre, or ; Cormorant, Parisienne, Manrope), « 12 » doré en 3D.
- Mêmes règles que MyFakt : HyperFrames, centrage x=540, musique Openverse CC0 (« Melodic Deep House Loop », Duisterwho), bruitages Earshot.

## 76. Vraies offres mobiles relevées sur les sites des opérateurs (11 déc.)
- **Bug signalé par Valentin** : après un scan de forfait mobile, l'app affichait « Offres moins chères » alors qu'il existait bien moins cher. Cause : la table `providers` n'a **aucun prix** ; la liste était triée par nom, pas par prix.
- **Correctif** :
  - Workflow `mobile-offers.yml` (chaque lundi 04:17 UTC + lancement manuel) : un vrai navigateur lit 17 pages officielles (`supabase/scripts/offers/sources.json` : Free, Sosh, RED, B&You, Orange, SFR, Prixtel, Lebara, YouPrice ×3, NRJ, La Poste Mobile, Coriolis, Auchan, Cdiscount, Syma). Pour les configurateurs (RED, B&You), il clique chaque volume et note le prix affiché.
  - Les pages vont dans `offer_pages` ; la fonction `ingest-offers` (une page par appel) fait extraire les offres par l'IA (modèle texte Groq, quota séparé des scans), puis `_shared/offers.ts` ne garde que les offres dont **le prix et le volume figurent tels quels sur la page** ; offres avec téléphone ou réservées aux abonnés box exclues. Résultat dans `market_offers` (migration 0033).
  - `compare-bill` : si des offres relevées depuis moins de 3 semaines existent, il propose les moins chères **avec au moins autant de Go** que le forfait scanné, une par opérateur, classées par coût réel sur 12 mois (promo puis prix normal), et calcule l'économie face à la moins chère. Sinon, ancien comportement.
  - Tests : `offers.test.ts` (9 tests) ; 96 tests au total.
- Essai local du navigateur : 16 pages sur 17 lues (Cdiscount Mobile ne répond pas). L'extraction par l'IA n'a pas encore tourné : elle a besoin du déploiement.
- À faire : déployer (migrations + fonctions), lancer « Offres mobiles », vérifier `market_offers`. Ensuite : box internet et énergie sur le même modèle.

## 77. Offres mobiles : relevé quotidien + forfaits illimités (11 déc.)
- Retour de Valentin : son forfait Free « tout illimité » était jugé bien placé alors que NRJ Mobile propose moins cher.
- Cause : un forfait illimité n'a pas de volume (`data_go` null), donc toutes les offres (même 1 Go) comptaient comme équivalentes et l'économie face à la meilleure offre n'était pas calculée : repli sur la moyenne du marché.
- Correctif :
  - extraction : nouveau champ `consumption.data_unlimited` (prompt, schéma zod/Gemini, colonne `bills.data_unlimited` ajoutée à la migration 0033 non encore déployée, miroir dans `eval/run_extraction.py`) ;
  - `userDataFromBill` (offers.ts) : drapeau illimité, sinon Go, sinon nom du forfait (« Tout illimité », « Data illimitée » ; « Appels illimités 100 Go » reste 100 Go) ;
  - forfait illimité → seules les offres illimitées sont comparées, économie calculée face à la moins chère (« Comparé à l'offre illimitée la moins chère »).
- Relevé des offres : **tous les jours** à 04:17 UTC au lieu du lundi ; les prix de plus de **7 jours** ne sont plus affichés (au lieu de 21).
- Qualité du réseau : non affichée, on n'invente rien. Piste : afficher le réseau hôte (Orange/SFR/Bouygues) seulement s'il est écrit sur la page de l'offre, ou les mesures ARCEP « Mon réseau mobile ».
- Déployé et relevé lancé le 11 déc. (soir). Le premier relevé a révélé une erreur : chez NRJ, les prix sont écrits « 17 » puis « €49 » sur deux lignes, l'IA lisait 17,00 € (tous les prix NRJ sous-évalués). Corrigé : `normalizePrices` recolle les prix (« 17,49 € ») avant l'IA et la vérification, un prix rond n'est plus validé s'il est suivi de centimes.
- Autres corrections : bascule « Abonné Freebox » non bloquante (Free 5G+ 350 Go 19,99 € et Free Max illimité 29,99 € désormais relevés), nouvel essai sans format JSON forcé si l'API refuse (Orange relu), « illimité » doit être écrit sur la page, offres réservées (18-26 ans, étudiants, clients box) écartées (`isRestrictedOffer`).
- Récapitulatif lisible : workflow « Offres mobiles » avec l'option « rapport_seul » (`supabase/scripts/offers/report.py`) — liste les offres actives et ce que l'IA a lu page par page.
- Résultat vérifié (11 déc.) : environ 60 offres de 13 opérateurs. Cas de Valentin : Free Max illimité 29,99 € → NRJ Mobile illimité 17,49 € (≈ 150 €/an d'économie).
- Limites : Auchan Telecom (0 offre gardée) et Cdiscount Mobile (site injoignable) restent sans offres ; un opérateur qui refait son site peut ne plus être lu (visible dans le récapitulatif).
- Tests : 119/119.

## 78. Accueil et onboarding : le résultat, pas les fonctionnalités (12 déc.)
- Demande de Valentin : « on n'achète pas une perceuse, on achète des trous ». Les textes mettent en avant ce que l'utilisateur gagne (argent, tranquillité, certitude du juste prix) au lieu de ce que fait l'app (scanner, lire, comparer).
- Site (`landing/index.html`, en ligne via Vercel) : titres « Tu paies trop. / Zéro paperasse. / Rien à décoder. / Le juste prix. / 216 € par an. » avec des sous-titres orientés bénéfice ; descriptions Google / réseaux sociaux réécrites (et « dix secondes » corrigé en « 20 secondes », le chiffre annoncé partout ailleurs).
- App (nouveau build nécessaire) :
  - écran de connexion : « Tu paies trop. Récupère ton argent. » + pastilles « Plus d'argent chaque mois · Zéro paperasse · Le juste prix » (au lieu de Scanne / Compare / Économise) ;
  - onboarding : « On va faire baisser tes factures », code postal « pour savoir ce que tu pourrais vraiment payer en moins là où tu vis », bouton « Commencer à économiser » ;
  - accueil : carte de scan « Combien tu paies en trop ? — une photo de ta facture, la réponse en 20 secondes ».

## 79. Onboarding : objectif d'épargne (12 déc.)
- Nouvelle étape entre le prénom et le code postal : « Et avec l'argent récupéré ? » — Des vacances 🏖️, Mettre de côté 🐷, Me faire plaisir 🍽️, Souffler en fin de mois 😮‍💨, Un projet 🏠. Facultative (bouton « Passer »).
- L'accueil remplace « Prêt à faire baisser tes factures ? » par « Objectif : des vacances 🏖️ » quand un objectif est choisi.
- Stockage : `profiles.savings_goal` (migration `0034_savings_goal.sql`, déployée en production le 12 déc.). L'enregistrement est séparé et ne bloque jamais l'inscription si la colonne manque ; le profil est lu avec `select()` (toutes les colonnes).
- Liste des objectifs : `app/lib/savings_goal.dart`. Page Confidentialité : « objectif d'épargne (optionnel) » ajouté aux données du profil.
- Tests : `flutter analyze` sans erreur, 31 tests Flutter (dont `onboarding_goal_test.dart` : étape facultative, pas de débordement sur iPhone SE).
- Pas encore : changer d'objectif depuis l'écran Compte.

## 80. Forfaits mobiles et box : comparer à l'équivalent, jamais à 1 Go (12 déc.)
- Retours de Valentin : son Free 5G+ (illimité car abonné Freebox) se voyait proposer des forfaits de 1 Go ; sa facture Freebox affichait des forfaits mobiles.
- Diagnostic (nouveau workflow en lecture seule « Diagnostic factures télécom », `supabase/scripts/diagnostic_bills.py`) :
  - Free 5G+ : l'IA avait pris **10,24 Go consommés** pour la taille du forfait, et ignoré la « Remise abonné Freebox » (-10 €) ;
  - facture Freebox : rangée en « forfait mobile » sous le nom « Forfait Free 5G+ ».
- Lecture (extract-bill) : `data_go` = volume INCLUS, consommation dans le nouveau champ `data_used_go` ; remises en lignes négatives ; toute facture Freebox/Livebox/Bbox/fibre = box. Garde-fous déterministes (`_shared/telecom.ts`) : volume du nom du forfait prioritaire, volume égal à la consommation → inconnu, indices de box → `telecom_internet` (« Remise abonné Freebox » ne compte pas comme indice).
- Comparaison (compare-bill) : prix réellement payé (remises déduites des lignes de la facture) ; volume retenu seulement s'il est fiable (choisi par l'utilisateur > nom du forfait > lecture nouvelle version) ; volume inconnu → aucune offre proposée et `needs_data_volume`.
- App : carte « Ton forfait » sur le résultat (5 / 20 / 50 / 100 / 200 / 350 Go / Illimité) → enregistre le choix (`bills.data_set_by_user`, migration 0035) et recompare aussitôt ; lien « Ce n'est pas un forfait mobile ? C'est une box internet » (et l'inverse).
- Rappel : rouvrir une facture depuis l'historique recalcule déjà la comparaison avec les offres du jour (pas besoin de rescanner).
- Tests : 122 tests serveur, 33 tests Flutter (dont `plan_facts_test.dart`), `flutter analyze` sans erreur.
- Déployé en production le 12 déc. (migration 0035 + fonctions). Tant que le nouveau build n'est pas sorti, l'ancien affiche « Comparaison indisponible » pour un forfait au volume inconnu (au lieu de forfaits de 1 Go).

## 81. Diagnostic énergie et mutuelles (12 déc.)
- Workflow « Diagnostic factures » étendu à toutes les catégories (`supabase/scripts/diagnostic_bills.ts`) : ce que l'IA a lu, la référence utilisée et le calcul de compare-bill. En base : 1 facture d'énergie (EDF Tarif Bleu, 412 kWh, 94,30 € — la facture d'exemple du site), aucune mutuelle.
- **Biais énergie corrigé** : la facture était comptée tout compris (abonnement + taxes) mais la référence sans abonnement → une facture au Tarif Bleu affichait 145 €/an « d'économie » face au Tarif Bleu lui-même. Désormais : facture TTC annualisée face à abonnement + kWh du tarif de référence, pour la même consommation (→ « bien placé »).
  - Électricité : TRVE option Base de la CRE pour la puissance du compteur (3/6/9/12/15 kVA, lue sur la facture : `contract.power_kva`, 6 kVA par défaut).
  - Gaz : prix repère CRE par profil (cuisson/eau chaude < 4 MWh/an, sinon chauffage), feuille « Grilles CP » ; avant, un prix moyen tous profils.
  - `refresh-market-prices` écrit ces références (`trve_fixe_/trve_var_<kVA>`, `prvg_fixe_/prvg_var_<profil>`).
- **Mutuelles** : la référence (≈ 50 €/mois) est PAR PERSONNE ; une mutuelle familiale paraissait toujours trop chère. L'IA lit `contract.insured_persons` ; sinon l'app demande « Personnes couvertes » (1 à 6+, colonne `bills.insured_persons`, migration 0036). Reste indicatif : l'âge et le niveau de garanties ne sont pas pris en compte.
- Non traité : énergie « duale » (élec + gaz sur une facture), heures creuses (comparées à l'option Base), assurances auto/habitation (moyenne nationale indicative).
- Tests : 125 tests serveur, 34 tests Flutter. Déployé le 12 déc. (migration 0036 + fonctions) et références rafraîchies : TRVE 3→15 kVA (ex. 6 kVA : 190,81 €/an + 0,2001 €/kWh), gaz cuisson 152,46 €/an + 0,2096 €/kWh, chauffage 360,79 €/an + 0,1771 €/kWh. Vérifié : la facture EDF Tarif Bleu sort « bien placée » (1 147 €/an contre 1 194 €/an au tarif réglementé), au lieu de 145 € de fausse économie.
- Petit correctif en attente du prochain déploiement : lecture du prix repère gaz moyen (ancienne référence) qui prenait la ligne d'évolution en % du fichier CRE (valeur ignorée par le garde-fou, aucun effet).
- **Build iOS TestFlight (12 déc.)** : workflow « iOS — TestFlight » #26 lancé depuis `main` (c454465), réussi et envoyé à App Store Connect. Contient : objectif d'épargne à l'onboarding, nouveaux textes accueil/connexion, carte « Ton forfait » (choix des Go), bascule box/mobile, « Personnes couvertes » pour les mutuelles.

## 82. « Trouver une offre » : chercher sans facture (12 déc.)
- **Besoin** : quelqu'un sans facture (ex. un proche jeune conducteur) ouvre l'app, dit ce qu'il cherche et reçoit les meilleures offres.
- **Accueil** : carte « Tu cherches un nouveau contrat ? » sous le scan ; la bande des catégories (« Trouver une offre ») est cliquable.
- **Écran** `app/lib/screens/search_screen.dart` : catégorie → 1 ou 2 questions en chips (avec le « pourquoi » de chaque question) → résultats. Réponses gardées dans `profiles.search_profile` (migration 0037) et préremplies la fois suivante. Page Confidentialité mise à jour.
- **Serveur** `supabase/functions/search-offers` + logique pure `_shared/search.ts` (5 tests, ajoutés à la CI). Aucun prix inventé :
  - Mobile : vraies offres relevées chaque jour (Go minimum ou illimité, budget max), triées par coût réel sur 12 mois, une par opérateur, offres réservées exclues. Lien carte Arcep « Mon réseau mobile ».
  - Box : fournisseurs + prix moyen + carte Arcep « Ma connexion internet ».
  - Électricité / gaz : coût annuel au tarif réglementé (CRE) pour la puissance et la consommation choisies + fournisseurs + comparateur officiel du Médiateur national de l'énergie.
  - Assurance auto : les assureurs ne publient pas de prix (devis seulement). Jeune conducteur → uniquement les assureurs dont la page « jeune conducteur » officielle a été vérifiée (`providers.young_driver_url` : Matmut, AXA, Allianz, Direct Assurance, GMF, Macif, L'olivier, Crédit Agricole, Ornikar), règles légales de la surprime (100/50/25 %, 50/25 % avec conduite accompagnée, art. A121-1) + comparateurs multi-assureurs (LeLynx, LesFurets, Assurland) pour de vrais devis chiffrés en un formulaire.
  - Habitation / mutuelle : coût moyen (× personnes pour la mutuelle) + assureurs + comparateurs.
  - Eau : monopole communal, prix moyen du département (SISPEA).
- **Gratuit / Premium** : gratuit = 3 meilleures offres ; Premium = toute la liste (« Voir les N autres offres avec Premium » ouvre le paywall). Pas de vente forcée : on montre d'abord la vraie économie.
- **Déployé (12 déc.)** : migration 0037 et fonction search-offers en production ; build iOS « iOS — TestFlight » n° 27 (commit 20ebe5f) envoyé à App Store Connect.
- **Pistes étudiées pour de vrais prix d'assurance** : API LeMultiservice (auto seulement, 2 assureurs, F CFA : hors marché français) ; distribuer des devis nécessite une immatriculation ORIAS (art. L512-1 Code des assurances) ; programmes d'affiliation des comparateurs (rémunération au devis/contrat) = piste à ouvrir par Valentin.
- **Démarchage des comparateurs (12 déc.)** : 2 brouillons Gmail préparés, NON envoyés (attente du feu vert de Valentin) : Assurland (Olivier Moustacakis, DG, adresse publiée sur assurland.com/presse.html) et LeLynx (contact@lelynx.fr, à transmettre à l'équipe partenariats). LesFurets : programme d'affiliation via Awin (inscription éditeur à faire par Valentin).

## 83. Qualité-prix réseau + accueil épuré (12 déc.)
- **Forfaits mobiles classés par qualité-prix** (par défaut), « Meilleur réseau » ou « Prix le plus bas » (question « Ce qui compte le plus ? »). La 1re offre porte le badge « Meilleur choix ».
  - Note réseau sur 100 = moyenne de 4 mesures **Arcep 2026** (communiqué du 17/11/2026) : appels parfaits (tous territoires) + navigation < 5 s, streaming quasi parfait et débit > 8 Mbit/s en zone rurale. Orange 87, Free 83, SFR 83, Bouygues Telecom 81.
  - Réseau de chaque offre : certain pour Orange/Sosh, SFR/RED, Bouygues/B&You, Free ; YouPrice d'après l'adresse de la page ; Lebara (SFR) et Auchan Telecom (Bouygues) d'après leur page (relevé du 12/12). Sinon « réseau non précisé par l'opérateur », compté comme le moins bon par prudence.
  - Qualité-prix : chaque point Arcep sous le meilleur réseau ajoute 2 % au prix pour le classement (le prix affiché reste le vrai prix).
- **Accueil épuré** (`home_tab.dart`) : salutation, héros « Économies trouvées » (un chiffre, une ligne), deux grands boutons côte à côte **Scanner** / **Chercher**, une seule ligne de quota, série en une bande (12 traits + jokers), catégories, dernières factures. Supprimés : grande carte scan, carte « Tu cherches… », compteur détaillé, texte de série, paliers.
- **Déployé (12 déc.)** : serveur redéployé, build iOS **148** envoyé (exécution 48983701643).

## 84. Recherche guidée « une seule meilleure offre » + animations premium (12 déc.)
- **Recherche (`search_screen.dart` réécrit)** : catégories rangées en 3 groupes (Téléphone et internet, Énergie, Assurances) ; puis **une question à la fois** (avance toute seule, barre de progression, vibration), radar d'analyse, et **une seule carte « Notre choix pour toi »** avec les raisons du choix et un bouton vers l'offre. Les autres options sont repliées (« Voir N autres options »), Premium débloque la liste complète.
- **Questions pour chaque contrat** : mobile (priorité, data, budget), box (fibre), électricité (logement, puissance), gaz, auto (jeune conducteur, conduite accompagnée), **habitation (locataire/propriétaire, appartement/maison)**, mutuelle (personnes), eau.
- **Fini les moyennes nationales** : box, habitation et mutuelle n'affichent plus « coût moyen en France ». Assurances et énergie : le comparateur (LeLynx / comparateur officiel énergie-info) est proposé comme meilleure option tant qu'aucun partenariat ne donne de vrais devis.
- **Serveur** : `search-offers` renvoie la meilleure offre en premier avec `reasons` ; `search.ts` gagne `toolAsOffer` et `mobileReasons`.
- **Animations (`ui/premium.dart`)** : apparitions flou → net, carte d'économies vivante (halos qui dérivent + reflet), faisceau lumineux sur « Scanner », icônes qui défilent sur « Chercher », radar, parallaxe au défilement, vibrations. Respecte « réduire les animations ».
- Vérifié : `flutter analyze` propre, 37 tests app + tests serveur OK. Build 149.
- **Correctif (build 150)** : le bouton « Scanner » était rétréci à son contenu et le faisceau lumineux débordait à côté (gris). Les effets de `premium.dart` passent toute la largeur à leur contenu (`StackFit.passthrough`) : Scanner et Chercher ont la même largeur.

## 85. Box et électricité : vraies offres dans l'app, plus aucun comparateur (12 déc.)
- **Demande de Valentin** : la box ne posait qu'une question et ne trouvait pas la moins chère ; énergie et assurances renvoyaient vers un comparateur (LeLynx, energie-info) → le client part chez eux. Il doit rester dans l'app.
- **Box** : relevé chaque jour des pages officielles de Free, Orange, SFR, Bouygues Telecom, Sosh, RED by SFR et B&You (même chaîne que le mobile : `crawl_offers.mjs` → `ingest-offers` avec un prompt box → `validateBoxOffer`, prix, prix après promo et frais de mise en service retrouvés tels quels sur la page). Nouvelles colonnes `market_offers` : `speed_mbps`, `tech`, `tv`, `setup_fee` (migration 0038).
  - Questions : fibre (oui / non / je ne sais pas), priorité (débit-prix, débit, prix), TV, budget (facultatif).
  - Classement sur le coût réel de la 1re année (promo + frais de mise en service sur 12 mois), une box par opérateur. Qualité-prix : +5 €/mois de malus sous 300 Mb/s, +2 € sous 1 Gb/s (le prix affiché reste le vrai).
- **Électricité** : toutes les offres du comparateur officiel du Médiateur national de l'énergie, relevées chaque semaine et publiées en open data (Licence Ouverte 2.0, jeu « Offres de fourniture d'électricité relevées chaque semaine », data.gouv.fr). Import quotidien (workflow « Offres d'électricité », `refresh_energy_offers.py`, table `energy_offers`, réseau Enedis). Questions : logement (kWh), puissance, option base / heures creuses (40 % en heures creuses), verte ou non. La meilleure offre est désignée avec l'économie face au tarif réglementé ; le bouton ouvre le site du fournisseur (19 sites vérifiés).
- **Gaz** : aucune donnée ouverte des offres → repère CRE + fournisseurs, sans « meilleure offre ».
- **Assurances** : plus de comparateur. Les assureurs ne publient pas de prix : liste des assureurs (offre jeune conducteur vérifiée si besoin), sans « meilleure offre » inventée. L'app n'affiche la carte « Notre choix » que si le serveur la désigne (`highlight`).
- Tests : 137 serveur (dont 5 nouveaux box/électricité), 38 app.
- **Premier relevé box (12 déc.)** : 16 offres fibre gardées chez Free, Orange, SFR, Sosh, RED et B&You (ex. RED Box 7 22,99 €, Boîte Sosh Fibre 24,99 € + 39 € de frais, Freebox Pop 29,99 € puis 39,99 €). Bouygues écarté (prix jugés conditionnels par l'IA). Ajout des pages ADSL / box 4G / 5G (Bouygues, Free, Orange) pour les foyers sans fibre ; un débit non écrit n'est plus pénalisé.
- **Second relevé (12 déc.)** : 26 box, dont Bouygues (Bbox fit, must, ultym), box 4G/5G (Bouygues, Free) et 5G+ Home (Orange). Les offres box + forfait mobile sont désormais écartées. Limite : une page ADSL d'Orange a été lue comme « fibre » par l'IA. Build iOS 151.

## 86. Une seule offre, toujours (12 déc.)
- **Demande de Valentin** : ne jamais proposer de liste, une seule offre. Mobile, box et électricité ne renvoient plus que la meilleure (`onlyBest`) : plus de « Voir N autres options » ni de liste Premium dans la recherche.
- **Assurances** (choix de Valentin : partenariat devis) : en attendant un partenaire qui donne un vrai prix (ex. programme partenaires Leocare), un seul assureur conseillé par une règle annoncée : 100 % en ligne, prix en quelques minutes (auto : Leocare ; jeune conducteur : Direct Assurance, offre dédiée vérifiée ; habitation : Leocare ; mutuelle : Alan). L'app dit clairement que ce n'est pas garanti le moins cher.
- **Gaz** (choix de Valentin : relever les sites) : aucune donnée ouverte → le workflow « Offres mobiles, box et gaz » lit chaque jour les pages EDF (Avantage Gaz 2 ans, Optimisé) et les grilles PDF d'Octopus (lien suivi, l'adresse change chaque mois), TotalEnergies, Ohm Énergie, ilek et Plenitude (`pdftotext`). L'IA extrait les prix TTC zone 1 par tranche ; `validateGasOffer` ne garde que l'abonnement et le kWh retrouvés tels quels (kWh en euros ou centimes). Table `gas_offers` (migration 0039). La recherche donne UNE offre : la moins chère pour ta consommation, avec l'écart au prix repère CRE. Non couverts : Engie (prix en blocs à additionner), Ekwateur, Mint (fermé), Gaz de Bordeaux (formulaire), Alterna (grille par commune).
  - **Premier relevé (12 déc.)** : Octopus (Gaz Fixe -5 % : 12,70 €/mois + 0,19133 €/kWh jusqu'à 4 000 kWh ; 30,07 € + 0,15961 € au-delà), Ohm Classique, ilek ÉnRFixe+, Plenitude Plenifix 1 an : tous les prix retrouvés dans les grilles. EDF bloque les serveurs de GitHub (403). TotalEnergies : grille trop longue pour l'IA → l'extrait commence maintenant à la partie gaz. Build iOS 152.

## 87. Liens partenaires Awin (12 déc.)
- Compte éditeur Awin accepté.
- Table `affiliate_programs` (migration 0040) : `provider`, `merchant_id` (awinmid), `publisher_id` (awinaffid), `active`. Vide tant que les annonceurs n'ont pas accepté.
- `_shared/affiliate.ts` : après le classement, l'URL de l'offre d'un fournisseur partenaire devient un lien profond Awin (`awin1.com/cread.php?awinmid=…&awinaffid=…&ued=…`). Le classement n'en tient jamais compte. Appliqué dans `search-offers` et `compare-bill`.
- Champ `partner: true` sur l'offre ; l'app affiche « Lien partenaire : MyFakt peut toucher une commission, sans surcoût pour toi. Le classement n'en tient pas compte. » (nouveau build nécessaire).
- ID éditeur Awin (awinaffid) : 3185829.
- Reste à faire (Valentin) : postuler dans Awin aux programmes des marques que l'app recommande (opérateurs, fournisseurs d'énergie, assureurs en ligne), puis me donner l'ID éditeur et l'ID de chaque annonceur accepté.

## 88. Google Ads : textes et images (13 déc.)
- Textes (titres 30 car., titres longs et descriptions 90 car.) donnés dans la conversation : 3 scans offerts, 20 secondes, prix officiels CRE/INSEE ; aucun chiffre d'économie.
- Images : `marketing/google_ads/make_ads.js` → `marketing/google_ads/images/` (paysage 1200×628, carré 1200×1200, portrait 960×1200, logo 1200×1200), charte des posts Instagram.
- Conseil : campagne en pause tant qu'Apple n'a pas validé l'app (le site affiche « Bientôt sur l'App Store »).

## 89. Refus Apple : plantage à l'ouverture du scanner (13 déc.)
- Apple (examen accéléré, iPad Air M3, iPadOS 27.2.1, build 144) : plantage en touchant « Ouvrir le scanner ».
- Rapport de plantage : `TCC` — « l'Info.plist doit contenir NSCameraUsageDescription ». La clé manquait.
- Cause : `tool/prepare_ios.sh` écrivait les textes avec PlistBuddy ; l'apostrophe de « l'appareil photo » cassait la commande, rien n'était écrit. Touchait tous les builds (iPhone compris), pas seulement l'iPad.
- Correctif : écriture avec `plutil -replace`, et garde-fou qui arrête le build si NSCameraUsageDescription ou NSPhotoLibraryUsageDescription manque.

## 90. Notifications, partage, avis, objectif, économies vérifiées (13 déc.)
- **Notifications push** : plugin local `app/packages/apns_token` (Swift, sans Firebase) → jeton APNs → RPC `register_device_token`. Proposé sur l'écran résultat juste après un scan (« Activer les alertes »), une seule fois ; renouvelé au lancement si déjà accepté. `prepare_ios.sh` ajoute `Runner.entitlements` (aps-environment = production) et `CODE_SIGN_ENTITLEMENTS`, avec garde-fou.
- **Alertes serveur** (`generate-smart-alerts`, réécrite pour l'app actuelle, `_shared/watch.ts` + `watch.test.ts`) :
  - *Forfait mobile moins cher* : dernière facture mobile de chaque utilisateur ; repère `bills.best_offer_monthly` (migration 0041, posé par `compare-bill`) ; alerte si une offre équivalente passe ≥ 1 €/mois sous le repère et ≥ 2 €/mois sous ce que paie l'utilisateur ; le repère descend ensuite.
  - *Rappel de série* : à partir du 25 du mois, entre 18 h et 21 h (Paris), si aucune facture scannée ce mois-ci (une fois par mois).
  - *Fin d'engagement* : 30 jours avant `engagement_end_date`.
  - Retirés (bruyants ou hérités de l'ancienne app) : échéance de paiement, « économie repérée » juste après le scan, courriers, factures attendues, récap.
- **Partager ma trouvaille** (si économie) : carte 9:16 aux couleurs MyFakt avec le vrai chiffre, exportée en PNG (`share_card.dart`, `share_plus`).
- **Avis App Store** : `in_app_review`, 4 s après un résultat avec économie (iOS limite à 3 fois par an).
- **Objectif modifiable** dans Compte → Profil.
- **Économies vérifiées** (onglet Économies) : deux factures successives de la même catégorie chez deux fournisseurs différents, la nouvelle moins chère → (ancien − nouveau) × 12 (`confirmed_savings.dart`, 3 tests).
- Pas fait : zone tarifaire du gaz par commune (il faut la table officielle commune → zone et des prix par zone) ; parrainage (mis de côté par Valentin).
- À déployer : migration 0041 + fonctions (workflow « Supabase — déploiement »), puis un build iOS pour tester sur TestFlight.
- **Build 154 échoué (13 déc.)** : « Module 'apns_token' not found ». Cause : `app/.gitignore` ignorait tout dossier `ios/`, donc le code iOS du plugin local `packages/apns_token/ios/` n'était pas sur GitHub. Correctif : la règle devient `/ios/` (seul le projet iOS régénéré reste ignoré) et le plugin est ajouté au dépôt. Build 154 réussi et envoyé sur TestFlight (run 49154186396).

## 91. Nouveau Premium : « le gardien de tes factures » (13 déc.)
- Constat : Premium ne vendait que des scans illimités ; or on vérifie ses factures une fois, et 3 scans gratuits par mois suffisent. Ce qu'un utilisateur ne peut pas faire seul (ni avec Google ou une IA) : surveiller dans le temps et être prévenu au bon moment.
- **Gratuit** : scanner ses factures (3 par mois), voir la meilleure offre, série mensuelle et son rappel de fin de mois.
- **Premium (2,99 €/mois, 24,99 €/an)** : alerte offre moins chère (mobile, relevé quotidien), hausse de prix repérée (facture suivante plus chère, toutes catégories), rappel 30 jours avant la fin d'engagement, analyses illimitées.
- Serveur : `generate-smart-alerts` et `watch-prices` n'écrivent ces alertes que pour `profiles.is_premium` (`premiumUserIds` dans `_shared/watch.ts`). Le repère de prix mobile reste calculé pour tous : l'alerte marche dès l'abonnement. Alerte de hausse en français (« Ta facture de box internet a augmenté »). `watch-prices` passe du lundi à **chaque jour à 07:10 UTC** (migration `0042_watch_prices_daily.sql`).
- App : écran Premium « Le gardien de tes factures » (4 avantages : offre moins chère, hausses, échéances, analyses illimitées). Carte d'alertes du résultat : sans Premium, bouton « Activer la surveillance · Premium » qui ouvre le paywall puis demande l'autorisation des notifications.
- `docs/15` : nouvelles descriptions d'abonnement et texte App Store à recopier dans App Store Connect.
- Tests : 150 serveur, 42 app, analyse sans erreur. Déployé le 13 déc. (Supabase, run 49157550483) ; build 155 envoyé sur TestFlight (run 49157552550).
- **Maquette validée en cours (13 déc.)** : écran Premium inversé, avantages d'abord (une ligne chacun), puis les formules Mensuel et Annuel juste au-dessus du bouton, Fakto plus petit. Tout tient sans défiler sur un iPhone 6,1 pouces. Livré dans le build 156 (run 49160000469).

## 92. Alerte « offre moins chère » étendue à la box et à l'électricité (13 déc.)
- But : tenir la promesse Premium (« on te prévient dès qu'une offre équivalente coûte moins cher »), qui ne valait que pour le forfait mobile.
- `_shared/watch.ts` : règle commune `decide` (repère posé sans alerte la première fois ; alerte si la meilleure offre passe d'au moins 1 €/mois sous le repère ET coûte au moins 3 €/mois de moins que ce que paie l'utilisateur ; 2 €/mois pour le mobile, inchangé).
  - **Box** (`watchBox`) : même technologie que la facture (fibre ou non, lue dans le nom du forfait ou l'extraction : `boxLineFromBill`) ; coût réel la 1re année (promo et frais de mise en service). Technologie inconnue : aucune alerte, pour ne jamais proposer la fibre à qui ne peut pas l'avoir.
  - **Électricité** (`watchElectricity`) : offres du dernier relevé officiel (comparateur du Médiateur, open data) pour la même puissance et la même option (base ou heures creuses), à la consommation annuelle de la facture. Il faut la consommation et les dates de la période, sinon rien.
- `generate-smart-alerts` : une table de surveillants par catégorie (mobile, box, électricité), dernière facture de chaque utilisateur par catégorie ; repère tenu à jour pour tous, alerte seulement pour Premium.
- App : la carte « surveillance » du résultat parle d'« offre équivalente » pour mobile, box et électricité.
- Tests : 155 serveur (5 nouveaux), 42 app, analyse sans erreur. Déployé le 13 déc. (run 49173629249) ; texte de la carte livré au prochain build.

## 93. Écran de résultat refait (13 déc., maquette validée)
- La meilleure offre juste sous l'économie : carte « Ta meilleure option » (nom, volume, « Aujourd'hui X €/mois → Avec l'offre Y €/mois », bouton « Voir l'offre », mention partenaire si besoin).
- « Toi vs le marché » seulement quand aucune offre n'est proposée (évite deux chiffres d'économie différents).
- Ordre : économie, offre, correction du forfait, surveillance Premium, partage, « Et maintenant ? », détails. « Abonnement mensuel » masqué s'il est égal au montant. Autres offres éventuelles en bas.
- Tests app : 42, analyse sans erreur. Livré dans le build 157 (run 49174916528).

## 94. Retouches visuelles (maquette du 14 déc.)
- Tour complet des écrans (connexion, onboarding, factures, compte, accueil vide, grande police) : connexion, onboarding, factures et compte jugés propres.
- Accueil au premier lancement : la carte « 0 € par an » devient « Combien tu paies en trop ? » + « Scanner ma première facture › » (toute la carte lance le scan). Le bloc « Dernières factures » est masqué tant qu'il n'y a aucune facture (message en double).
- Carte « Économies trouvées » cliquable, avec « Voir le détail › » : ouvre l'onglet Économies (`HomeTab.onOpenSavings`).
- Ligne du quota gratuit un peu plus grande (13,5).
- Série mensuelle : le titre et « Mois validé » sur deux lignes (n'est plus tronqué en grande police).
- « Trouver une offre » : noms de catégorie sur une ligne (rétrécis si besoin), hauteur adaptée à la taille du texte. Plus de débordement en grande police (× 1,5).
- Onglet Économies : phrase sous le cercle (« 3 factures sur 4 peuvent baisser ») ; « Par catégorie » masqué quand il répète la liste « Meilleures pistes » (une facture par catégorie).
- Contraste du gris mesuré : environ 9:1 sur le fond, suffisant ; pas modifié.
- Tests : 42 app, analyse sans erreur. Poussé sur `main` le 14 déc., build TestFlight réussi (run 49205522113).

## 95. Rafale de 8 notifications « Économie repérée » (14 déc.)
- Constat : en activant les notifications, Valentin a reçu 8 « Économie repérée — Changez et économisez ~90 €/an (90 €/an estimés) » d'un coup.
- Cause : alertes créées par l'ANCIENNE version de `generate-smart-alerts` (type retiré le 13 déc.), restées « pending » faute d'iPhone inscrit ; dès le jeton APNs reçu, `dispatch-alerts` (toutes les 5 min, 10 par passage) a tout envoyé.
- Correctif (migration `0043_alerts_no_backlog.sql`) :
  - nettoyage : alertes en attente depuis plus de 48 h, et toutes les « Économie repérée », passées en « skipped » ;
  - `claim_pending_alerts` : une alerte en attente depuis plus de 48 h n'est plus envoyée ; au plus 1 alerte par personne et par passage ; pas plus d'une notification par personne toutes les 6 heures.
- Testé sur un Postgres local (cas : ancienne alerte, 8 alertes d'un coup, alerte envoyée il y a 1 h).
- Déployé en production le 14 déc. (run 49207001316, migration 0043 appliquée).

## 96. Sortie sur l'App Store (15 déc. 2026)
- MyFakt est en ligne : https://apps.apple.com/fr/app/myfakt-analyse-tes-factures/id6785421193 (id 6785421193, version 1.0).
- Site : `__APPSTORE_URL__` remplacé par le vrai lien sur les 8 pages ; bannière Safari (`apple-itunes-app`) ; lien App Store ajouté aux données Google (`downloadUrl`, `installUrl`, `sameAs`).
- Choix de Valentin : visuels dessinés par le moteur d'images d'OpenAI (GPT Image, via Treg, payant à l'image) ; toute la file Buffer à refaire ; pub payante TikTok (Spark Ads) et Instagram (Booster) mais après 1 à 2 semaines sans payer pour repérer le meilleur contenu.
- Scripts face caméra pour Valentin : `marketing/02_scripts_face_camera.md` (8 scripts, règles, conseils de tournage, prompt ChatGPT pour d'autres idées).

## 97. Nouvelle série réseaux après la sortie (15 déc.)
- 7 illustrations générées par GPT Image 2 (OpenAI, via Treg/Replicate, qualité medium, ~0,33 $ au total), sans texte.
- Textes posés par `marketing/social/serie_sortie/compose.py` (police Sora, couleurs MyFakt) : formats Instagram 1080x1350 et TikTok 1080x1920.
- Posts : P1 sortie App Store, P2 « Combien tu paies en trop ? », P3 vrai/faux fournisseur (FAUX), P4 3 factures avant janvier, P5 Premium gardien, P6 Fakto, P7 données.
- En attente de validation de Valentin avant de remplacer la file Buffer.
- 15 déc. : Instagram programmé du 16 au 22 déc. à 18 h 30 (7 posts image). TikTok : le post image du 16 a été supprimé.
- **Règle Valentin : sur TikTok, uniquement des vidéos (démo, motion design, face caméra), jamais d'image fixe.** Écrite dans `marketing/social/REFILL.md`.
- Vidéo TikTok n°1 « sortie App Store » (motion design HyperFrames, 18 s) : storyboard proposé par ChatGPT (gpt-4.1 via Treg, ~0,006 $), adapté (pas de logos d'opérateurs, aucun chiffre). Projet `marketing/tiktok/hf_sortie`, rendu `marketing/tiktok/visuels/VIDEO_sortie_appstore.mp4`, son `sound/mix_sortie.py` (musique CC0 Openverse + bruitages Earshot). En attente de validation, pas programmée.

## 98. ChatGPT connecté via Codex (15 déc.)
- Les projets « Claudex » de GitHub font tourner Claude Code sur les modèles d'OpenAI : écartés. Solution retenue : **Codex CLI officiel d'OpenAI** (`@openai/codex`, installé dans le scratchpad de la session), connecté au compte ChatGPT de Valentin par `codex login --device-auth` (code saisi par Valentin sur auth.openai.com ; mot de passe jamais partagé). Connexion valable pour cette session uniquement.
- Usage : `codex exec --skip-git-repo-check -s workspace-write "<prompt>" < /dev/null` (sans `< /dev/null`, Codex attend l'entrée standard et bloque). Génération d'images incluse dans l'abonnement (fonction `image_generation`), images dans `~/.codex/generated_images/`.
- Vidéo TikTok n°1 v2 « Tu paies trop ? » : storyboard 7 plans écrit par GPT via Codex, illustrations par le moteur d'images de ChatGPT (sans texte ni personnage), Fakto réel ajouté par-dessus. Projet `marketing/tiktok/hf_sortie2` (20 s, 128 BPM, sans voix off, texte cinétique), son `sound/mix_sortie2.py`.
- Rendu : `marketing/tiktok/visuels/VIDEO_tu_paies_trop.mp4` (20 s, 1080x1920, avec son). Zones sûres TikTok respectées (contenu centré, entre y 330 et y 1280). En attente de validation de Valentin, pas programmée.
- 15 déc. : vidéo « Tu paies trop ? » programmée sur TikTok le 16 déc. à 19 h (Buffer, post 6b214e3350540622365304cf).
- **Série de 6 vidéos TikTok de plus** (17 → 22 déc., 19 h) faites avec un générateur maison `marketing/tiktok/kit/make_video.py` : une spec JSON par vidéo (scènes, illustration, mots, mouvement de caméra, Fakto, tampon, transition), CTA commun, son généré automatiquement (musique CC0 + bruitages calés). Specs dans `kit/specs/`, illustrations ChatGPT dans `kit/img/`, légendes dans `kit/LEGENDES.md`. Sujets : vrai/faux électricité, 3 factures avant janvier, Premium gardien (2,99 €/mois), Fakto, données (jamais vendues, suppression dans l'app), forfait mobile (prix relevés chaque jour). Aucun chiffre d'économie inventé.
- 15 déc. : les 6 vidéos rendues (13,8 s chacune, avec son) et **programmées sur TikTok via Buffer**, à 19 h du 17 au 22 déc. TikTok a donc une vidéo par jour du 16 au 22 déc.

## 99. Skills vidéo et outils audio installés (16 déc.)
- Skills ajoutés dans `.claude/skills/` (disponibles dans les prochaines sessions) : **cinetic** (Leonxlnx, MIT, films de lancement Remotion), **reanimate** (NiazMorshed2007, MIT, recopier une animation vue sur un site ou une vidéo), **motionmaxxing** (Tejashmakwana, Apache-2.0, direction motion design + contrôles qualité ; dossier docs/media exclu).
- Vérification : pas de code malveillant repéré ; scripts locaux (Chrome, ffmpeg), téléchargements limités aux banques de sons/images libres et npm.
- Outils Python (session uniquement, à réinstaller si besoin) : **librosa** (détection du tempo et des temps forts pour caler les coupes) et **whisperX** (transcription mot à mot pour les sous-titres des vidéos face caméra), dans un environnement virtuel du dossier temporaire.

## 100. Épisode 1 YouTube + 5 clips verticaux (16 déc.)
- Source : vidéo face caméra de Valentin (IMG_7680.MOV, 4K 60 i/s, 8 min 58), récupérée depuis Google Drive.
- Transcription whisperX (français, mot par mot). Version YouTube : silences de plus de 0,7 s coupés et passage répété retiré, 7 min 44, 4K 60 i/s (H.264, CRF 17, son normalisé à -14 LUFS).
- 5 clips verticaux 1080×1920 60 i/s (recadrage sur le visage, sans agrandissement), sous-titres mot par mot en Sora ExtraBold avec le mot prononcé en vert, accroche les 3 premières secondes, mention « MyFakt · gratuit sur l'App Store » à la fin.
- Titres, description, chapitres, sous-titres SRT et scripts : `marketing/youtube/episode1/`. Les vidéos elles-mêmes ne sont pas dans le dépôt (trop lourdes).

## 101. Version 1.2.1 soumise à Apple (22 déc.)
- Fiche 1.2.1 créée dans App Store Connect, build 1.2.1 (TestFlight du 18 déc.) et texte « Nouveautés » ajoutés, soumise par Valentin. En attente de vérification.

## 102. Mesures d'usage (22 déc.)
- Table `app_events` (migration `0045_app_events.sql`) : l'app ne peut qu'insérer, personne ne relit depuis l'app. Événements limités à une liste fixe, sans lien avec le compte (identifiant d'installation aléatoire renouvelé tous les 13 mois), purge automatique après 13 mois (mesure d'audience interne exemptée de consentement CNIL).
- App (`lib/services/analytics.dart`) : ouverture, code envoyé, connexion, profil terminé, scan lancé/réussi/échoué (catégorie, économie oui/non), résultat vu, lien d'offre ouvert (domaine), écran Premium vu, achat lancé/résultat, partage, alertes activées. Envoi sans bloquer, erreurs ignorées. Analyse Flutter OK, 98 tests OK.
- Bilan : workflow « Bilan des mesures d'usage » chaque lundi 7 h 17 (et à la demande), entonnoir des 7 derniers jours dans le résumé du run.
- Page Confidentialité mise à jour (ligne « Mesure d'audience »).
- Déployé en production le 22 déc. (migration 0045 appliquée, run 51172448453) ; bilan testé sur main (tableau à 0, normal avant le prochain build).
- Reste : inclure l'app dans le prochain build (après validation de la 1.2.1), et déclarer dans App Store Connect → Confidentialité : « Données d'utilisation – Interaction avec le produit », non liées à l'identité, non utilisées pour le suivi.
- Workflow « État App Store » (asc-status.yml, lecture seule) : le 22 déc. au soir, 1.2.1 en IN_REVIEW. Vérification automatique toutes les 3 h ; dès validation, passage en 1.2.2 et build iOS avec les mesures (accord de Valentin).
- 23 déc. : 1.2.1 validée et en vente (READY_FOR_SALE). Passage en 1.2.2+1 et build iOS lancé (mesures d'usage incluses).
- 23 déc. : build 1.2.2 réussi et envoyé à App Store Connect (run 51208996946). À soumettre par Valentin après la mise à jour de la rubrique Confidentialité.

## 103. Verdict clair après chaque scan (23 déc.)
- Demande de Valentin : « l'application est encore super flou sur les résultats ». Validé sur diagnostic et 4 maquettes (« Lancer avec moyennes »). Conception : `docs/superpowers/specs/2026-12-23-verdict-clair-design.md`, plan : `docs/superpowers/plans/2026-12-23-verdict-clair.md`.
- **Résultat mesuré sur 22 factures d'exemple** : avant, 7 donnaient une réponse claire. Après, 20 donnent un chiffre (12 « Tu paies trop », 3 « Bien placé », 5 situées par rapport à une moyenne), dont 5 après une réponse au doigt et 1 après deux. Les 2 dernières ont une sortie claire (échéancier, électricité + gaz sur la même facture).
- **Écran de résultat** : une phrase, le montant par an, la place entre la moins chère et la plus chère, une seule offre, « Ce qui change », « Ce que j'ai lu » avec « Corriger ». Une question remplace chaque impasse.
- **Scan** : jusqu'à 12 pages en un seul scan (avant, une 2e page photographiée était perdue sans prévenir), carte « Ce que je lis » pendant l'analyse, page ajoutée après coup sans nouveau scan décompté (3 fois au plus).
- **Comparaisons** : gaz comparé aux grilles du jour ; box avec TV comparée aux box avec TV (Livebox Classic : 180 €, pas 228 €) ; engagement en cours affiché avec sa date ; moyennes sourcées pour les 3 assurances, la banque et l'eau, jamais comptées comme une économie.
- **Gaz** : les grilles d'Ohm Énergie et de Plenitude n'étaient plus relues depuis le 12 déc. (tableau coupé avant la lecture). Corrigé et testé sur les vraies grilles : Ohm est la moins chère pour le chauffage (63 € par an de moins qu'Octopus à 11 000 kWh).
- **Alertes Premium** : même calcul que l'écran ; pas d'alerte « offre moins chère » pendant un engagement ni avec une valeur supposée ; seuil du forfait mobile porté de 2 à 3 € par mois.
- **App 1.2 en vente** : réponse inchangée, sauf deux corrections (TV des box, offres réservées).
- Serveur : `_shared/facts.ts`, `quotes.ts`, `verdict.ts`, `market_sources.ts`, migration `0046_bill_user_facts.sql`. App : `verdict.dart`, `questions.dart`, `ui/verdict_cards.dart`, `screens/correct_sheet.dart`. Version `1.3.0`.
- Page Confidentialité : réponses et corrections ajoutées à une facture.
- **Relecture indépendante, corrigée le 23 déc.** (chaque correction a son test, vu en échec avant) :
  - Facture d'énergie trop légère pour l'année (gaz en été) : plus de prix inventé, l'app demande une facture d'hiver ou annuelle. Avant : jusqu'à 565 € d'économie annoncée pour 53 € réels.
  - « C'est bon » garde le prix remisé affiché (avant : 192 € annoncés au lieu de 72 €).
  - Box + mobile avec une remise : l'app demande le prix de la box, remises déduites, au lieu de proposer les lignes brutes.
  - Ajout de pages : il faut un scan décompté, 6 essais au plus par scan, comptés dans `scan_usage.additions` (écrit par le serveur seulement, migration 0046).
  - Pages d'un autre fournisseur ou d'un autre type de contrat refusées ; la vraie facture remplace l'échéancier ; une valeur vérifiée n'est plus réécrite ; une réponse perdue après un ajout ne bloque plus.
  - Dates : dernier jour compris (« du 1er au 30 juin »), plus de 13 mois redemandé. « Sur un an » se corrige aussi pour l'électricité. Page Confidentialité : mesures d'usage complétées.
- Contrôles : 279 tests serveur, 250 tests app, analyse sans erreur, 44 migrations rejouées, bancs sur un vrai Postgres ; les 22 exemples donnent les mêmes résultats.
- **Mise en ligne (23 déc., accord « Faire les deux »)** : branche copiée sur `main`, Supabase déployé (run 51405240046, migration 0046 appliquée).
  - Vraie lecture avec une facture EDF inventée de 2 pages, sur le compte de démonstration : montant, kWh, puissance, option et consommation annuelle bien lus ; fausse facture supprimée après.
  - Défaut trouvé : la page 2 porte un autre numéro (client, contrat, compteur), l'app y voyait un doute et cachait l'économie. Corrigé : le même numéro de facture sur les pages prouve que c'est la même facture. Seule une empreinte de 8 caractères est gardée (`invoice_key`), jamais le numéro. 292 tests serveur.
  - Correction déployée (run 51406151761) et même essai refait : après la page 2, l'app répond « Bien placé » (33 € d'écart par an). Build iPhone 1.3.0 (165) envoyé sur TestFlight le 23 déc. (run 51406488140, 2e essai : la première fois, GitHub n'avait pas de machine macOS libre). Avertissement d'Apple : à partir d'avril 2027, il faudra le SDK iOS 27 (Xcode 27) ; aujourd'hui iOS 26.2 sur la machine `macos-15`.
  - Prix de l'électricité : relevé lancé chaque jour, mais la source officielle n'a rien publié depuis le 18 déc.

## 104. Skills Claude demandés le 23 déc. (compte claude.ai, rien dans le dépôt)
- **Matt Pocock** (« Skills For Real Engineers », annuaire officiel des plugins) : dépôt relu, des consignes en texte et deux modèles de script, rien de suspect. Carte « Ajouter » envoyée à Valentin.
- **Karpathy, LLM Wiki** : le lien est une note d'idées, pas un skill. Emballée en plugin `llm-wiki` (texte d'origine et mode d'emploi en français), fichier envoyé à Valentin avec « Save plugin ».
- **gstack** (Garry Tan, MIT) : installé par le script de démarrage de l'environnement cloud MYFAKT, version figée 1.113.3.0 (commit `6d3a8cb`). 11 skills (`/office-hours`, `/autoplan`, `/plan-ceo-review`, `/plan-eng-review`, `/review`, `/qa`, `/gstack-ship`, `/careful`, `/freeze`, `/unfreeze`, `/gstack-upgrade`).
  - Options : pas de hooks, télémétrie, recherche de mises à jour et relecture par Codex coupées. Variable `GSTACK_CHROMIUM_PATH` pour le navigateur déjà présent.
  - Testé ici : installation à neuf en 13 s, diagnostic gstack sans erreur, navigateur intégré ouvre myfakt.fr. À confirmer dans une session neuve.

## 105. App simple, version 1.4.0 (23 déc., sur la branche seulement)
- Demande de Valentin : trop d'informations, des utilisateurs se perdent. Maquette corrigée acceptée (« Faire les deux »). Conception : `docs/superpowers/specs/2026-12-23-app-simple-design.md`.
- **Accueil** : ce que tu peux récupérer (par an et par mois, « Estimation »), « Commence par celle-ci » avec un seul bouton, une alerte seulement si utile (hausse d'au moins 1 €/mois sur 60 jours, sinon fin d'engagement dans les 60 jours), « Chercher une offre sans facture ». Première ouverture : une carte, un bouton.
- **Barre** : Accueil, Scanner (avec son nom), Factures. Le compte s'ouvre par le rond de l'accueil.
- **Factures** remplace aussi Économies : « Peuvent baisser » du plus gros au plus petit, puis « Autres factures ». « Abonnements et échéances » (ancien Radar, Fakto compris) et « Déjà récupéré » en haut. Filtres et mois à partir de 8 factures.
- **Scan** : une phrase et trois boutons, analyses restantes, « Tes données sont protégées ». Conseils photo et accord des proches au premier scan ; l'accord reste aussi dans la fiche sur les données.
- **Compte** : reçoit la série de mois et les jokers. L'œil masque maintenant les montants dans toute l'app.
- Retiré : cercle et barres par catégorie, bouton « Par mois / Par an » de l'accueil, raccourcis par catégorie, factures en double.
- Contrôles : 268 tests app (18 nouveaux, dont un parcours complet de la vraie app), analyse sans erreur, captures sur iPhone 15 et SE, texte doublé. Pas encore vu sur un vrai iPhone.
- **Avant la sortie** : accord de Valentin, essai TestFlight, remplacer « Radar » dans `landing/support.html`, refaire les captures App Store de l'accueil. Ne pas copier la branche sur `main` avant : le build iPhone part de `main`.

## 106. Journal des changements importants (23 déc.)
- Demande de Valentin : garder tous les changements importants dans un fichier. `CHANGEMENTS.md`, à la racine : langage simple, le plus récent en haut, état de chaque version et liste « À faire ». À compléter à chaque changement important, en plus de `plan.md`. Dépôt public : rien de sensible dedans.
- Règle ajoutée dans `CLAUDE.md` (accord de Valentin) : les prochaines sessions tiennent aussi ce journal.
- `CLAUDE.md` et `CHANGEMENTS.md` copiés seuls sur `main` le 23 déc. (commit 3f8e1c2, accord de Valentin). Le reste de la branche (1.4.0) n'y est pas.
- `docs/15` : « analyses illimitées » remplacé par « 100 analyses par mois » (la vraie limite, déjà dans l'app et les CGU). À recopier dans App Store Connect.

## 107. Fiche App Store refaite (23 déc., prête, pas en ligne)
- Demande de Valentin : « Préparer la fiche ». Textes dans `docs/15` (§ 3 et 6), à recopier avec la 1.3.0 : nom, sous-titre, mots-clés, description et captures ne se changent qu'avec une nouvelle version.
- **Étude** (suggestions et résultats de l'App Store français, 23 déc.) : « facture » = apps de facturation (milliers d'avis). « gestion abonnement », « suivi abonnements », « résilier abonnement » : 1 à 7 avis en médiane sur les 10 premières. « forfait mobile » : « Quel forfait ? » est 3e avec 26 avis. Concurrent direct : « Le Portier : Défie ta facture » (8 avis). Le volume exact des recherches n'est pas connu (outil Apple Ads).
- **Positions de départ** (API de recherche iTunes, indicatif) : comparateur mutuelle 4/5, comparateur électricité 4/22, comparateur forfait mobile 5/10, comparateur énergie 9/42, comparateur assurance 9/14, facture électricité 24/88, scan factures 47/92, scan facture 125/141 ; absente sur forfait mobile, box internet, gestion abonnement, suivi abonnements, résiliation, mutuelle, électricité. À refaire 2 à 3 semaines après la mise en ligne.
- **Retenu** : nom « MyFakt : factures, abonnements » (30), sous-titre « Paie moins : forfait, box, gaz » (30), mots-clés 98/100. « résiliation » retiré : l'app ne résilie pas. Pas de fiche en anglais : l'app n'existe qu'en français.
- **Captures** (`store/screenshots/`, 6 images, aussi en 6,3 pouces) : vrais écrans du code 1.3.0, données d'exemple, aucun nom de fournisseur. Sources : `store/captures/`. Pour la 1.4.0, refaire la 4 (« Mon radar » change de nom). La fiche utilise l'emplacement **6,3 pouces (1206×2622)** : les fichiers 1320×2868 y sont refusés (erreur vue par Valentin, document corrigé).
- **Langue** : la fiche affiche « anglais », car le projet iOS généré par Flutter est déclaré en anglais. Corrigé dans `app/tool/prepare_ios.sh` (`CFBundleDevelopmentRegion` et `CFBundleLocalizations` en `fr`, garde-fou si absents). Les écrans d'Apple (scanner, choix de photo) devraient aussi passer en français. Copié seul sur `main` le 23 déc. (commit ce9745a, accord « Relancer le build »), build 1.3.0 relancé (run 51436111157, annulé : aucun Mac Apple libre chez GitHub), puis sur Mac Intel (run 51440892334, accord « Essayer un autre Mac ») : **réussi, build 166 envoyé sur TestFlight le 23 déc.** en 14 minutes, langue `fr` vérifiée dans le fichier envoyé. La ligne « Langue » de l'App Store est à vérifier après la mise en vente. Le workflow « iOS — TestFlight » a maintenant un choix `runner` : `macos-15` (par défaut) ou `macos-15-intel`.

## 108. Page Facebook MyFakt : rattrapage d'Instagram (23 déc.)
- Demande de Valentin : reprendre sur la page Facebook tout ce qui est passé sur Instagram. 10 publications envoyées dans Buffer (maximum de l'offre gratuite). Prévues du 24 au 28 déc., elles sont en fait toutes parties le 23 déc. vers 22 h 45, une par une (sans doute « Publier maintenant » dans Buffer) : sortie App Store, 15 € de moins (vidéo), Fakto, « ça part tout seul » (vidéo), combien tu paies en trop, vrai/faux coupure, 3 factures avant janvier, premier commentaire (vidéo), gardien Premium, données.
- Textes adaptés : lien App Store cliquable à la place de « lien en bio », moins de hashtags.
- Non repris : les 5 visuels d'avant la sortie (« Illimité avec Premium », anciennes sources, sujets refaits depuis), les stories, le teaser. En attente : les 2 Reels publiés à la main (test de l'app à 24,99 €, « je commence à 5 h »), car Buffer n'a pas les fichiers, et la vidéo « 12 testeurs Android » (à confirmer).
- Au 23 déc. au soir, plus rien n'est programmé sur Facebook, Instagram ni TikTok.

## 109. Version gratuite : on garde 3 scans par mois (23 déc.)
- Décision de Valentin, après une remarque de sa famille (« 3 scans offerts, c'est énorme »). Raison : très peu d'utilisateurs pour l'instant, et Premium vend la surveillance, pas le nombre de scans.
- À revoir avec les mesures d'usage, vers une centaine d'utilisateurs. Piste si presque personne ne s'abonne : 3 scans au début, puis 1 par mois, pour les nouveaux inscrits seulement. Il faudrait alors changer le serveur, l'app, le site, la fiche App Store et les publications qui disent « 3 scans offerts chaque mois ».
- Build iPhone 1.4.0 (n° **167**) envoyé à TestFlight le 23 déc. depuis la branche (run 51448112972 réussi, accord de Valentin). `main` et la 1.3.0 (build 166) ne changent pas.

## 110. Série « pubs 3D » pour Instagram et Facebook, 24 déc. – 2 janv. (en cours)
- Demande de Valentin (23 déc.) : une nouvelle série, avec plus de vidéos que de publications, dans l'esprit de la vidéo « Ça part tout seul » du 22 déc. (style « le bureau ») : **s'inspirer du style, ne pas refaire la même chose**. Donc même famille (objets en vraie 3D, lumière chaude, gros mots jaunes en relief, voix, sous-titres), mais un décor, des objets et une histoire différents à chaque vidéo.
- Prévu : 7 vidéos et 3 publications. Vidéos : 24 déc. le jeu de Noël · 26 la promo box qui disparaît après un an · 27 le tiroir aux vieux contrats · 29 assurance auto/habitation, partir quand on veut après un an · 30 mutuelle, même règle · 1er janv. la bonne résolution · 2 janv. le défi des 10 minutes. Publications : 25 déc. Joyeux Noël · 28 les 3 lignes à regarder sur sa facture de box · 31 fin d'année.
- **Premier essai refusé (24 déc.)** : « pourquoi c'est pas un iPhone », « le décor est super moche », « plus propre, plus de détails ». Refait de zéro : vrai modèle d'iPhone, salon et table de Noël détaillés, vrais écrans de l'app, quatre personnages dessinés.
- **Fabrique : `marketing/pub3d/`** (three.js, rendu image par image dans Chromium, sans carte graphique). `src/studio.js` = textes en relief, caméra, flou, sous-titres ; `src/objets.js` = iPhone, vaisselle, sapin, cadeaux, étiquettes ; `src/decor_salon.js` = le salon et ses lumières ; `films/*.js` = un fichier par film ; `films/*.son.json` + `sons/mix.py` = bande-son.
- Avant le premier rendu : `npm install`, puis `python3 telecharge.py` et `python3 flou.py`. Ils téléchargent les modèles et photos de Poly Haven (licence CC0, libres même pour la pub) dans `objets/` (260 Mo, pas dans le dépôt).
- Rendu : `node render.mjs noel --n 7 --procs 4 --tmp <dossier>` (environ 40 min pour 20 s). Pour les mouvements rapides, effacer leurs images et relancer avec `--n 15 --reprise`, sinon l'image se dédouble. Ensuite, `bash monte.sh noel <dossier>/f <sortie.mp4>` (son à -14 LUFS). Essai rapide : `node render.mjs noel --images 1.5,8.8 --n 4 --tmp <dossier>`.
- Images : `images/` = personnages inventés, dessinés par GPT Image ; `ecrans/` = vrais écrans de l'app avec des données d'exemple.
- Son : voix « Puck » (Gemini 3.8 Flash TTS par Treg, 0,004 $ la vidéo), bruitages Earshot, musique « Jingle Bells » de la fanfare des Marines américains (domaine public, archive.org/details/JingleBells_903).
- Publication du 25 déc. refaite dans le nouveau décor. Vidéo du 24 déc. refaite aussi (20 s, son à -14 LUFS, voix vérifiée par transcription). Les deux sont dans `marketing/social/serie_3d/`. **Validées et programmées dans Buffer (24 déc.)** : vidéo le 24 à 17 h 30 sur Instagram, Facebook et TikTok ; image le 25 à 10 h sur Instagram et Facebook. Suite : les 6 autres vidéos et les 2 images, à montrer avant de programmer.
- LinkedIn : pas relié à Buffer (3 comptes maximum en gratuit). Les textes sont donnés dans la discussion, à publier à la main. **25 déc.** : 6 pubs de la série choisies pour LinkedIn (2 images, 4 vidéos), avec un texte propre à LinkedIn pour chacune, du 28 déc. au 28 janv. : `marketing/social/LINKEDIN.md`. La mention « créée avec l'aide de l'IA » est dans chaque texte. Publication : programmation intégrée de LinkedIn, gratuite, jusqu'à 3 mois à l'avance. Valentin préfère un outil comme Buffer : **Typefully** proposé (gratuit : 10 posts par mois, vidéos, premier commentaire, connexion à Claude), à brancher par lui avec le connecteur MCP `https://mcp.typefully.com/mcp` (accès réseau vérifié depuis la session). Branché le 25 déc. sur le profil de Valentin ; les 6 posts LinkedIn sont programmés à 17 h 30 (28 et 31 déc., 7, 14, 21 et 28 janv.). À vérifier le 28 déc. : le premier commentaire automatique. Limite constatée : 10 Mo par vidéo en gratuit, donc copies allégées (recette dans `marketing/social/LINKEDIN.md`).
- Vidéo du 26 déc. : contrôle avant envoi, le mot « PROMO » était décalé et coupé sur le ballon. Il fait maintenant toujours face à la caméra (`films/box.js`) ; images 0 à 9,6 s recalculées. Fichier final : `marketing/social/serie_3d/VIDEO_26dec_la_promo_de_la_box.mp4` (20,4 s, 1080×1920, −14 LUFS). Programmée dans Buffer le 26 déc. à 18 h 30 (accord de Valentin) : Instagram `6b2d1fe3f4651c6202feb8dd`, TikTok `6b2d1ff02880381f195cbfaf`, Facebook `6b2d1ff2f3f624c49fe4476f`, couverture à 2 s.
- **Vidéo du 27 déc., « Le tiroir aux vieux contrats »** (histoire validée par Valentin le 24 déc.) : la nuit, un tiroir s'ouvre ; trois vieux contrats (Gaz, Forfait, Assurance) y dorment en bonnet de nuit et se servent dans le portefeuille. Clic, la lampe s'allume : « Grillés ! ». On scanne la facture de gaz (exemple : 93 € de trop par an, vrai écran de l'app). Film : `films/tiroir.js`, objets : `src/objets_tiroir.js`. Décor : modèles et pièce Poly Haven (CC0). Musique originale sur « Au clair de la lune » (domaine public), `musique/compose_tiroir.py` ; grincement et interrupteur fabriqués (`sons/grince.wav`, `sons/clic.wav`). Voix : environ 0,006 $. Fichier : `marketing/social/serie_3d/VIDEO_27dec_le_tiroir_aux_vieux_contrats.mp4` (20,4 s, 1080×1920, −14 LUFS, voix vérifiée par transcription). Programmée dans Buffer le 27 déc. à 18 h 30 (demande de Valentin) : Instagram `6b2d2aa267f0b7807895dda5`, TikTok `6b2d2aa519ced2050abe3177`, Facebook `6b2d2aa7ff9810dc9c1c3d19` ; couverture à 10,9 s (« Grillés ! »).
- **Image du 28 déc., « 3 lignes à regarder »** (1080×1350) : la box, derrière sa facture, tient une loupe. Fin de la promo, fin d'engagement, options payantes. La fin d'engagement doit figurer sur la facture (Code de la consommation, art. L224-36, vérifié par une source secondaire : Legifrance refuse l'accès automatique). Film : `films/carte_box.js`, rendu `node render.mjs carte_box --n 32 --procs 1 --images 0.5`, puis recadrage de y = 300 à 1650. Fichier : `marketing/social/serie_3d/POST_28dec_3_lignes_facture_box.jpg`. Programmée dans Buffer le 28 déc. à 18 h 30 (accord de Valentin) : Instagram `6b2d2ce6675ba4bda7495ac2`, Facebook `6b2d2ce8a2e9933895e7e1a0`. Pas sur TikTok (vidéos seulement).
- **Vidéo du 29 déc., « Le cadenas déjà ouvert »** (histoire validée par Valentin le 24 déc.) : au lever du soleil, une voiture et une maison sont enchaînées à un boulet « ASSURANCE ». Un oiseau tape sur le cadenas « CONTRAT » : il s'ouvre, elles s'en vont. On scanne l'avis d'échéance. Film : `films/cadenas.js`, personnages et rue : `src/objets_rue.js`, musique « Frère Jacques » (air traditionnel) : `musique/compose_cadenas.py`. Fichier : `marketing/social/serie_3d/VIDEO_29dec_le_cadenas_deja_ouvert.mp4` (23,2 s, 1080×1920, −14 LUFS, voix relue par transcription). Programmée dans Buffer le 29 déc. à 18 h 30 (accord de Valentin) : Instagram `6b2d3938a2e9933895ecf6fd`, TikTok `6b2d393a7d6a8c0c2276f9ed`, Facebook `6b2d393b7d6a8c0c2276fa3b`.
  - `monte.sh` limite maintenant les pointes du son (le « clac » saturait).
  - Règle dite dans la vidéo : après un an, on quitte son assurance auto ou habitation quand on veut (loi Hamon ; sources MAIF et La Banque Postale). L'arrêt prend effet un mois après la demande : à mettre dans la légende.
  - Pas de promesse d'économie : pour une assurance, l'app donne une moyenne comme repère. L'écran montré est le vrai (« Au-dessus de la moyenne », « C'est un repère, pas une économie promise »), avec la mention « Exemple de résultat ».
- **Vidéo du 30 déc., « Même pas mal ! »** (histoire validée par Valentin le 24 déc.) : dans un cabinet de docteur en jouet, un ours en peluche a une mutuelle collée sur le ventre comme un pansement. Il a très peur de l'enlever : trois, deux, un… même pas mal ! Le pansement finit sur la tête du canard. On scanne l'échéancier. Film : `films/pansement.js`, ours (fourrure en couches), pansement, thermomètre et pièce : `src/objets_cabinet.js`, musique « Sur le pont d'Avignon » (air traditionnel) : `musique/compose_pansement.py`. Fichier : `marketing/social/serie_3d/VIDEO_30dec_meme_pas_mal.mp4` (23,2 s, 1080×1920, −14 LUFS). À montrer à Valentin avant de la programmer (mercredi 30 déc., 18 h 30).
- **Programmée le 25 déc.** (accord de Valentin) : « Même pas mal ! », mercredi 30 déc. à 18 h 30, Instagram, TikTok et Facebook, couverture à 12,4 s. Vérifié le même jour : la vidéo du 24 et l'image « Joyeux Noël » du 25 sont bien parties. Reste : 31 déc. (image), 1er et 2 janv. (vidéos).
- **Image du 31 déc., « À laisser en 2026 »** (1080×1350, idée validée par Valentin le 25 déc.) : à minuit moins une, trois papiers en chapeau de fête restent dans un carton « 2026 · Ne pas rouvrir » : la promo terminée, l'option oubliée, le contrat jamais relu. Film : `films/carte_2026.js`, objets neufs : `src/objets_reveillon.js` (horloge, carton, chapeaux, serpentins, confettis, flûte, guirlande), personnages repris de `src/objets_tiroir.js` (bandeau sur deux lignes, chapeau au choix, moue ; la vidéo du 27 est inchangée, vérifié). Rendu : `node render.mjs carte_2026 --n 32 --procs 1 --images 0.5`, puis recadrage de y = 300 à 1650. Fichier : `marketing/social/serie_3d/POST_31dec_a_laisser_en_2026.jpg`. **Programmée le 25 déc.** (accord de Valentin) : jeudi 31 déc. à 18 h 30, Instagram `6b2e4e7c6a8dfd2bf7bd625d` et Facebook `6b2e4e7e6a8dfd2bf7bd6263`, pas TikTok.
  - Rendu plus long à cause de la fourrure (environ 1 h pour 696 images).
  - Règle dite : depuis le 1er décembre 2020, après un an, on quitte sa mutuelle quand on veut et sans frais (sources Aésio et Selectra). **Exception** : la mutuelle obligatoire de l'entreprise. La vidéo dit donc « ta mutuelle perso » ; la légende doit rappeler l'exception et le délai d'un mois.
  - Écran montré : le vrai, 62 €/mois pour une personne contre 51 € en moyenne (exemple), « C'est un repère, pas une économie promise ».
- Ce qui revient dans chaque film (écran de scan, laser, feuille, carte de fin) est maintenant dans `src/commun.js`.
- Les instruments communs aux musiques sont dans `musique/instruments.py` (la musique du 26 déc., régénérée avec, est identique).
- **Vidéo du 1er janv., « La bonne résolution »** (histoire validée par Valentin le 25 déc.) : une tirelire cochon rate le sport, le footing et la salade dans une mini salle de sport. Il reste une ligne sur son tableau : « Scanner une facture ». Exemple montré : forfait à 21,99 €, 156 € de trop par an (vrai écran de l'app, mention « Exemple de résultat »). Film : `films/resolution.js` (24,9 s), personnages et salle : `src/objets_sport.js`.
  - Musique : « Galop infernal » d'Offenbach (1858, domaine public), rejouée avec nos instruments : `musique/compose_resolution.py`. Bruitages faits maison (sifflet, flûte à coulisse, ressort, moteur, salade croquée) : `sons/compose_bruits.py`.
  - « TENUE ! » placé sous la zone des boutons de TikTok ; le choc de l'haltère baissé, car il couvrait le mot « sport ».
  - Fichier : `marketing/social/serie_3d/VIDEO_1erjanv_la_bonne_resolution.mp4` (24,9 s, 1080×1920, −14 LUFS, 26 Mo). Contrôlé : planches des 747 images, images isolées, voix de la vidéo finale relue par transcription.
  - État : montrée à Valentin le 25 déc. Il demande une grosse amélioration visuelle, pour celle-ci et les suivantes : **rien n'est programmé**. Date visée : vendredi 1er janvier à 18 h 30 sur Instagram, TikTok et Facebook.
- **Mention « contenu IA » (demande de Valentin, 25 déc.)** : retirée des 6 posts LinkedIn et des images Instagram des 28 et 31 déc. Gardée sur les vidéos à voix IA (26, 27, 29 et 30 déc., Instagram et TikTok), car Meta et TikTok l'exigent pour une voix réaliste. Détail : `marketing/social/REFILL.md`. Piste pour les prochaines : la vraie voix de Valentin.
- **LinkedIn** : le post « 3 lignes à regarder » est avancé au 25 déc. à 17 h 30. **Publié à l'heure, sans erreur** (contrôlé dans Typefully).
- **Nouveau rendu réaliste (validé par Valentin le 25 déc., pour les vidéos des 1er et 2 janvier et les suivantes)** : même scène, calculée par Blender (Cycles) au lieu de three.js. Vraie lumière de fenêtre, porcelaine, poils du bandeau, bois, reflets.
  - `vers_blender.mjs` : prépare chaque image (scène GLB + caméra, lampes et positions au début et à la fin de la pose, pour le flou de mouvement). `blender_rendu.py` : lumière, matières, calcul en continu, étalonnage. `calcule.sh` enchaîne les deux et reprend où il s'est arrêté : `bash calcule.sh resolution <dossier> v/bin/python "159 207" "0 674"`. Blender s'installe sans rien payer : `uv venv -p 3.13 v && uv pip install -p v/bin/python bpy==5.3.1 pillow numpy`. Matières en plus (Poly Haven, CC0) : painted_plaster_wall, plywood, terry_cloth, rubberized_track.
  - Couleurs : la vue « AgX » de Blender ternit tout (vert et tableau gris). Garder « Khronos PBR Neutral ».
  - Temps mesuré : 48 s par image en 1080×1920 (12 échantillons, éclairage indirect rapide, 4 cœurs). La vidéo du 1er janvier a 674 images à calculer (la carte de fin est en 2D) : environ 9 h, à 30 images par seconde.
  - Défaut trouvé et corrigé au passage : les pommes tombées étaient à moitié enfoncées dans le tapis, et deux se traversaient.
  - Calcul lancé le 25 déc. vers 15 h 30. Extrait (images 159 à 206, l'haltère) fini à 16 h 13, contrôlé et montré à Valentin, avec la comparaison avant / maintenant. Le reste (images 0 à 673) tourne : fin prévue dans la nuit, à relancer toutes les 2 h avec la même commande (elle reprend où elle s'est arrêtée).
  - `calques.mjs` sort les sous-titres, la pastille « Exemple » et la carte de fin en PNG transparents, à poser sur les images de Blender. Ils se recalent sur la voix sans refaire le calcul 3D.
  - **26 déc., 2 h 30 : les 674 images du 1er janvier sont calculées et contrôlées.** Montage : `bash monte_blender.sh resolution <images> <calques> <sortie.mp4>` (images Blender + calques + son à −14 LUFS). Version complète montée avec la voix d'essai (24,9 s, −14,1 LUFS, pic −2,4 dBFS). Copie du rendu sans texte ni son : `marketing/pub3d/rendus/resolution_sans_texte.mp4` (41 Mo), pour refaire les sous-titres sans refaire 9 h de calcul. Reste : la voix de Valentin, son accord, Buffer.
  - Le calcul du 2 janvier a démarré dans la foulée : environ 60 s par image en pleine taille, donc 11 à 12 h (et non 7).
- **2 janvier, « Le défi des 10 minutes » (histoire validée par Valentin le 25 déc.)** : jeu télé miniature animé par un minuteur de cuisine ; la candidate, « la Flemme », scanne trois factures (forfait, box, électricité) sans quitter son fauteuil, son bras s'étire jusqu'au téléphone ; il reste neuf minutes, elle gagne. Rappelle les 3 analyses gratuites par mois.
  - Fichiers : `films/defi.js`, `src/objets_jeu.js` (minuteur, Flemme, fauteuil capitonné, chrono, lampes, enseigne, rideaux, public, coupe), `musique/compose_defi.py` (générique swing original), `films/defi.son.json`, `voix/defi_temoin.flac` (voix IA d'essai, à remplacer par celle de Valentin), `ecrans/d_liste.jpg` (vrai écran Factures de la 1.4.0, trois factures d'exemple), `images/facture_elec.jpg` (facture inventée).
  - Blender : un film peut donner sa lumière (`studio3d.plateau` : projecteurs, contre-jours, rayons visibles). Longue fourrure et velours ajoutés dans `blender_rendu.py`. Nombre de poils désormais fixe d'une image à l'autre (sinon la fourrure fourmille).
  - Légende (Instagram, TikTok) : « La Flemme relève le défi des 10 minutes 🛋️⏱️ / Trois factures à scanner : forfait, box, électricité. Sans quitter son fauteuil. / Résultat : il lui restait 9 minutes. / Et toi, tu relèves le défi ? 👇 / Gratuit sur l'App Store · lien en bio / #defi #flemme #factures #budget #myfakt ». Facebook : même texte, vrai lien de l'App Store. Date visée : samedi 2 janvier à 18 h 30, après l'accord de Valentin.
  - **25 déc. au soir** : maquette animée complète montée (25,6 s, voix d'essai, musique, bruitages) et quatre images réalistes montrées à Valentin. Cadrages repris pour que les sous-titres ne passent pas sur les visages. Rendu mesuré : 34 à 39 s par image, 689 images à calculer (la carte de fin est en 2D), donc environ 7 h.
  - `monte.sh` : options TNS, PNS et IS de l'encodeur AAC coupées et débit à 256 kbit/s (elles créaient des pics isolés au-dessus de 0 dB sur ce film). Les vidéos déjà programmées ont été contrôlées : pas de défaut.
  - **Maquette validée par Valentin le 25 déc. (19 h 40).** Les repères `T` sont donc figés : le calcul Blender part dès que celui du 1er janvier est fini, sans attendre la voix. Sa voix se pose ensuite phrase par phrase aux mêmes moments (`defi.son.json`) ; si une phrase déborde, on ne recalcule que son passage.
  - Étapes restantes : calcul (689 images), voix de Valentin, sous-titres (`calques.mjs`), montage, contrôle, accord de Valentin, Buffer.
- **Voix de Valentin (accord du 25 déc.)** : les prochaines vidéos prennent sa vraie voix, enregistrée à l'iPhone, donc plus de mention IA à cocher pour la voix. Texte du 1er janvier donné dans la discussion (12 phrases). L'enregistrement brut ne va pas dans le dépôt public ; seule la vidéo finie y va.
- 26 déc., 12 h 50 : 542 images sur 689 calculées pour le 2 janvier. **Erreur corrigée** (`films/defi.js`, fonction `analyse`) : après chaque scan, l'écran « Analyse en cours » du téléphone montrait une facture de gaz ; il montre maintenant la facture scannée (forfait, box ou électricité). 33 images à recalculer (354-360, 394-400, 443-461). La vidéo du 1er janvier n'a pas ce défaut.
- 26 déc., 16 h 40 : **2 janvier calculé en entier** (689 images, les 33 corrigées comprises), monté avec la voix d'essai (25,6 s, 1080×1920, −14,2 LUFS, crête −2,2 dBFS) et envoyé à Valentin. Copie sans texte ni son : `marketing/pub3d/rendus/defi_sans_texte.mp4`, pour refaire sous-titres et voix sans recalculer. Reste : sa voix pour les deux vidéos, son accord, puis Buffer.
- 26 déc., 19 h : **images des vidéos des 1er et 2 janvier validées par Valentin.** Reste sa voix pour les deux. « La promo de la box » est sortie à 17 h 44 sur Instagram, TikTok et Facebook, sans erreur. Sur LinkedIn, rien n'était prévu ce jour-là (la même vidéo y est programmée le 21 janv.) : avancée au soir même avec son accord (publication lancée à 20 h 23 dans Typefully). Publiée sans erreur. « Le tiroir aux vieux contrats » avancé du 28 janv. au 27 déc. à 17 h 30 (accord de Valentin). Reste programmé sur LinkedIn : 31 déc., 7 et 14 janv. ; rien après, une suite est à préparer.
- **28 déc., 23 h 50 : vidéos des 1er et 2 janvier programmées dans Buffer à 18 h 30, avec la voix d'essai** (réponse « oui » de Valentin à la question voix / voix d'essai).
  - 1er janv. « La bonne résolution » : vidéo `6b32e774b9f28b2a71443b04`, couverture 6,4 s. Instagram `6b32e7a46e77178542f6ca58`, TikTok `6b32e7a6b998d6803b054163`, Facebook `6b32e7a887798c4a5e5e7fc0`.
  - 2 janv. « Le défi des 10 minutes » : vidéo `6b32e77438c905d7d849f433`, couverture 5,7 s. Instagram `6b32e7b787798c4a5e5e8237`, TikTok `6b32e7bdb998d6803b05521e`, Facebook `6b32e7c0b998d6803b055340`.
  - Mention « contenu IA » cochée sur Instagram et TikTok (voix artificielle réaliste).
  - Si sa voix arrive avant mercredi 30 déc. au soir : refaire le son et les sous-titres, remplacer les vidéos avec `edit_post`, décocher la mention.

## 111. Mode fêtes dans l'app (1.4.0, 24 déc.) — codé sur la branche, pas en ligne
- Demande de Valentin : décorer l'app pour Noël. Maquette montrée (`docs/maquettes/noel_app/maquette.jpg`), puis « code le mode fêtes ».
- **`app/lib/ui/fete.dart`** : dates (`Fete`), neige (`Neige`), neige posée sur une carte (`NeigePosee`), sapin (`Sapin`). S'allume et s'éteint tout seul selon la date du téléphone, du 1er déc. au 6 janv., chaque année.
- Neige légère sur tous les écrans, dessinée avec le fond animé (`AuroraBackground`) : même horloge, donc figée pendant le défilement et si « Réduire les animations » est activé.
- Accueil : carte du haut enneigée, sapin jusqu'au 26 déc., « Joyeux Noël » du 24 au 26 déc., « Bonne année » du 1er au 6 janv. L'objectif choisi reste affiché.
- Fakto : bonnet et écharpe quand il est content ou fait la fête (`assets/mascot/noel_happy.png`, `noel_celebrate.png`).
- Tests : `test/fete_test.dart` et 5 tests d'accueil (dates, petit iPhone, texte doublé, prénom long). `test/flutter_test_config.dart` fixe la date des autres tests en juin, sinon ils changeraient en décembre.
- Build **168** (1.4.0) envoyé à TestFlight le 24 déc., fabriqué sur un Mac Intel : aucun Mac Apple n'était libre chez GitHub (3 essais). À vérifier par Valentin sur son iPhone : fluidité, lisibilité avec la neige.
- Limite : visible par les utilisateurs seulement après une mise à jour validée par Apple. Pas possible pour le 25 déc. ; au Nouvel An si Apple valide à temps.

## 112. Écran « Mes fichiers » refait (24 déc.)
- Demande de Valentin, capture à l'appui : la page était vide, avec trois phrases d'explication pour un seul fichier.
- L'app regarde maintenant le fichier avant l'analyse, sur le téléphone et sans rien envoyer (`InvoiceFile.peek`, `pdfPeek`, `pdfThumbnails`).
- Un fichier : grand aperçu (toucher pour agrandir), nom, nombre de pages. « Choisir les pages » et « Séparer les factures » n'apparaissent que si le PDF a plusieurs pages.
- Plus de 12 pages : l'app le dit tout de suite et le bouton du bas devient « Choisir les pages » (avant : erreur après avoir lancé l'analyse).
- PDF illisible ou protégé : signalé tout de suite, bouton « Choisir un autre fichier ».
- Choix des pages et séparation : une grille d'images au lieu d'une liste « Page 1, Page 2 ».
- Plusieurs fichiers : une carte chacun, avec son image ; les fichiers illisibles ou trop longs ne sont pas cochés.
- Analyse d'un seul fichier : même écran que pour une photo (`ScanProgress`). En cas d'échec, « Réessayer ».
- Tests : `app/test/import_screen_test.dart` (9), 286 au total. Vérifié aussi en petit iPhone et grand texte. L'ouverture de vrais PDF ne se teste que sur iPhone.
- Reste : build TestFlight, avec l'accord de Valentin.
- Build iPhone 1.4.0 n° **169** envoyé à TestFlight le 24 déc. (run 51591978554, Mac Intel, accord de Valentin). À tester avec de vrais PDF.

## 113. Fiche App Store de la 1.4.0 (24 déc.)
- Demande de Valentin : « prépare la fiche app store pour la 1.4.0 ».
- **Constat du 24 déc. (workflow « État App Store » + iTunes) : la 1.3.0 est en vente** depuis le 24 déc. à 5 h 40 UTC, langue FR, nouveau nom, nouveau sous-titre, 6 captures. La description et les nouveautés en ligne sont restées les anciennes (« analyses illimitées » : faux, 100 par mois).
- Donc nouveautés écrites par rapport à la 1.3.0 (accueil, Factures, import de fichiers, œil, fêtes), pas par rapport à la 1.2.1.
- Textes et liste d'étapes dans `docs/15` (« Mettre la 1.4.0 en ligne », § 6 et 7). Longueurs vérifiées.
- Captures : `store/screenshots/` (7, 6,9 pouces) et `store/screenshots/6.3/` (7, 1206×2622). Vrais écrans 1.4.0, sans décor de fêtes, contrats d'exemple sans marque. Sources : `store/captures/`.
- `landing/support.html` : « Radar » → « Abonnements et échéances ». Sur la branche ; à publier quand la 1.4.0 sera en vente.
- Rien n'a été envoyé à Apple.

## 114. Factures d'énergie à plusieurs périodes de prix : lecture vérifiée par le calcul (25 déc.) — en ligne
- **Signalé par Valentin** : une facture annuelle d'électricité (heures creuses, trois périodes de prix, 5 pages) affichait une grosse économie qui n'existait pas. Avec la bonne consommation, elle est déjà moins chère que toutes les offres comparées.
- **Reproduit** le 25 déc. sur le vrai moteur avec une facture inventée de même forme (compte de démonstration, tout effacé après). Trois causes :
  1. Aucun total de kWh n'est imprimé : l'IA l'inventait, et ce total passait devant les lignes du tableau.
  2. « Déjà réglé » pouvait être lu à la place de « Total TTC » ; un centime d'arrondi entre deux pages créait aussi un doute.
  3. L'app demandait « C'est bien ça ? » : un « C'est bon » validait des kWh que la personne ne peut pas vérifier d'un coup d'œil.
- **Correction (serveur seulement, aucun nouveau build)** :
  - `_shared/bill_arith.ts` (nouveau) : l'IA recopie chaque ligne (`energy_lines` : HP/HC/Base, kWh, prix, montant), le code vérifie quantité × prix = montant et additionne. Le total n'est sûr que si le sous-total du tableau ou les kWh taxés (`taxed_kwh`) le confirment.
  - `settleTotal` : le total TTC se vérifie avec hors taxes + TVA, le taux de 20 %, et déjà réglé − crédit. Une ligne lue de travers n'est corrigée que si deux calculs indépendants désignent le même montant.
  - `bill_merge.ts` : champs vérifiés dans `scan.checked` ; une page ajoutée qui prouve la consommation lève l'ancien doute.
  - `verdict.ts` et `facts.ts` : des kWh douteux se tapent, ils ne se confirment plus. Vaut aussi pour les factures déjà « confirmées ». Une facture de 360 à 370 jours vaut un an : même montant en haut et dans le calcul.
  - Nom du fournisseur en minuscules (« octopus energy ») écrit normalement.
- **Vérifié** : 309 tests, bancs d'essai de la lecture et de la comparaison ; résultats identiques avant/après sur les autres factures d'exemple.
- **En ligne le 25 déc.** (accord de Valentin) : `main` 8604b86, déploiement Supabase 51756481952.
- **Relu par la vraie IA** (factures inventées, compte de démonstration, tout effacé) : total TTC et kWh justes sur la facture à trois périodes ; facture heures creuses de 2 pages entièrement juste. Trois retouches trouvées :
  1. Deux lignes rangées dans la mauvaise tranche : le prix tranche désormais (l'heure pleine est la plus chère), sinon la répartition reste « estimée ».
  2. Une date de la page des paiements faisait poser une question : des dates comprises dans la période du récapitulatif ne la contredisent plus.
  3. Gaz : l'IA n'avait pas recopié les lignes. Les kWh de l'accise servent alors de consommation, et la consigne dit quoi faire pour le gaz.
- **Retouches en ligne le 25 déc.** (accord de Valentin) : `main` 4ca8d51, déploiement Supabase 51770537280, CI verte, 314 tests.
- **Relu après déploiement par la vraie IA** : facture à trois périodes → total, kWh, heures pleines/creuses justes, « Bien placé », aucune question ; facture de gaz → 4 050 kWh lus dans les lignes, seule reste la question utile sur l'usage du gaz (facture de 6 mois). Tout effacé.
- **Reste** : Valentin supprime et scanne à nouveau sa facture ; les factures d'énergie lues avant le 25 déc. gardent leur ancienne lecture.
- Piste pour plus tard : lire directement le texte des PDF au lieu de leur image (demande un nouveau build).

## 115. Nouvelle direction artistique : « La vie secrète de tes factures » (27 déc.) — style validé le 28 déc.
- Demandes de Valentin (27 déc.) : « améliore les détails et donne-toi à fond pour la DA des prochaines vidéos », puis « les vidéos doivent avoir plus de vues […] le sujet doit être mieux tourné, plus attractif à voir ».
- **Constat** (chiffres Buffer des 57 publications, donnés dans la discussion, pas ici : dépôt public) : sur les pubs 3D, les gens partent dans les 1,4 à 3 premières secondes. Le problème est l'ouverture et le sujet, plus que la beauté des images. Les vidéos personnelles de Valentin retiennent deux fois plus longtemps. Les images fixes sont presque invisibles.
- **Idée** : une mini-série. Une facture vivante, face caméra dans une salle d'interrogatoire, avoue une chose qu'elle te cache. Une blague toutes les 3 secondes, MyFakt seulement à la fin. Le guide complet (personnages, règles d'image et de son, 7 épisodes écrits, légendes, rythme, fabrication) : `marketing/pub3d/da/DA.md`.
- **Atelier `marketing/pub3d/da/`** : scènes construites directement dans Blender (plus de passage par three.js). `atelier.py` (matières, papier froissé, yeux, bras en accordéon, lumières, rendu), `imprimes.py` (factures, contrat, étiquettes gravées), `accessoires.py`, `fakto.py`.
  - Images clés : `ep1_bocal.py` (la main dans le bocal), `ep2_planque.py` (l'option sous le canapé), `affiche.py` (les suspectes), `fin_matin.py` (carte de fin), `aveux.py` (salle d'interrogatoire, personnage animable).
  - Animation image par image, 12 images par seconde : deux fois moins d'images à calculer, et un vrai style.
  - Blender : `uv venv -p 3.13 v && uv pip install -p v/bin/python bpy==5.3.1 pillow numpy`. Objets et matières libres de droits : `python3 telecharge.py` (Poly Haven et ambientCG, CC0).
- **Épisode pilote, « Ton forfait avoue tout »** (13,9 s) : `da/jeu_forfait.py` (jeu calé sur la voix), `da/monte_aveux.py` (étiquettes, sous-titres, plans rapprochés, son), `films/aveux_forfait.*.json`, `musique/compose_aveux.py` (musique originale). Voix IA d'essai, moins de 0,01 $ (`voix/aveux_forfait_temoin.flac`).
- **Contrôle du texte (28 déc.)** : la première version disait « tu paies 200 Go, tu en utilises 12 ». L'app lit bien `data_used_go`, mais ne s'en sert pas : `mobileQuotes` compare à volume au moins égal. Texte changé pour ce que l'app fait : « Tu paies 20 euros. Et le même existe à 10. » (mention « exemple, par mois »). **Piste pour l'app** : quand la facture montre les Go utilisés, proposer aussi un forfait plus petit.
- **Titres gravés pour les vidéos déjà prêtes** : `da/titre_video.py` pose deux étiquettes sur les 2,2 premières secondes, sans toucher au son. Proposé pour les 29 déc. (« Ton assurance / te coince ? ») et 30 déc. (« Ta mutuelle / te colle ? »). **En place dans Buffer depuis le 28 déc., 14 h 45** (accord de Valentin : « Oui aux deux ») : seule la vidéo a changé sur les 6 publications (Instagram, TikTok, Facebook) ; textes, heures, couvertures et réglages relus et identiques. Les versions LinkedIn (7 et 14 janv.) restent sans titre.
- **Images finies en pleine qualité** (gardées dans `marketing/pub3d/rendus/da/`) : l'affiche des suspectes, la main dans le bocal, la planque, et les deux images de la carte de fin (la facture épinglée rouvre un œil).
- **28 déc., 5 h (Paris)** : pilote monté en taille réduite (13,9 s, −14,1 LUFS, crête −2,8 dBFS, voix relue par transcription) et envoyé à Valentin avec les images. **Version nette finie le 28 déc. à 6 h 36 (Paris)** : 118 images en 1080×1920, 12 échantillons, 90 min de calcul ; vidéo de 13,9 s, −14,1 LUFS, crête −2,8 dBFS. Images sans texte gardées dans `rendus/da/aveux_forfait_sans_texte.mp4` ; pour remonter sans recalculer : extraire ces images dans un dossier `f/` (`ffmpeg -i … f/%04d.png`, à partir de 0000) puis `da/monte_aveux.py` (les textes sont dans `films/aveux_forfait.textes.json`). La mention « exemple, par mois » est passée au-dessus des étiquettes : elle recouvrait le mot « MOBILE » dans les gros plans.
- **Épisodes vérifiés un par un avec le code de l'app** (28 déc.) : forfait, hausse de janvier, box, contrat, gaz et électricité, assurance. En attente, car l'app ne sait pas encore le faire : l'option oubliée et les Go inutiles.
- **28 déc. : Valentin valide le style de la série.**
- **Pilote programmé le 28 déc.** (accord de Valentin : « go ») : mardi 5 janvier 2027, 18 h 30, sur Instagram (Reel), TikTok et Facebook (Reel). Couverture à 0,75 s (titre, grimace, Fakto). Voix d'essai artificielle : la mention « contenu IA » reste cochée sur Instagram et TikTok. Publications Buffer `6b3271599805f48aad2d73ed`, `6b32715dbef58d560bc83389`, `6b327160c365997e4308174c`.
- Reste : sa voix pour la phrase de fin (une seule fois pour toute la série) ; si elle arrive avant le 5 janvier, remplacer la vidéo et décocher la mention.

- **Épisode 2, « La hausse de janvier » : maquette faite le 28 déc.** (`da/ep_janvier.py`, accessoires dans `da/fete.py`). Trois moments, deux décors : les aveux avec chapeau de fête et sifflet, la cuisine à minuit (feu d'artifice, horloge 00:00, main dans le bocal), puis la facture de décembre qui la dénonce pendant le scan. Vérifié dans le code : l'accueil affiche « … a augmenté, +X € par mois depuis la dernière facture » dès la deuxième facture scannée (`price_watch.ts`, `home_tab.dart`). **Maquette animée** avec voix d'essai (13,9 s, −14,4 LUFS) : `da/voix_janvier.py` puis `da/maquette_janvier.py` ; bruits ajoutés : `pouet`, `feu_artifice`. Le pilote a été recalculé pour contrôle : identique. **Accord de Valentin le 28 déc.** (« go »).
  - **Animation image par image** (28 déc.) : `da/jeu_janvier.py` (jeu d'acteur calé sur la voix, 119 images) et `da/film_janvier.py` (la suspecte et son sifflet, la voleuse en pied avec jambes et pièces, décembre qui surgit, feux d'artifice et confettis animés). Rythme commun aux futurs épisodes : `da/rythme.py`. Étiquettes poussées par le personnage (`bouge`) et hauteur des sous-titres par scène (`y_textes`) dans `da/monte_aveux.py`.
  - Calcul fait dans la session : Colab attend toujours le code de connexion de Valentin (il a dit « go » en le sachant). Réglage `VITE=1` : environ 30 % de temps en moins, même rendu à l'œil. Vrai rythme : 80 s par image, donc à peu près 2 h 45 pour tout le film.
  - Vérifié dans le code de l'app : la hausse s'affiche gratuitement sur l'accueil, dès 1 € de plus par mois. Seule l'alerte automatique est réservée à Premium.
  - Brouillon animé complet (petite définition, avec le son) contrôlé et montré à Valentin le 28 déc. vers 16 h 10. 
  - **Version nette finie le 28 déc. à 18 h 41** : 119 images en 1080 × 1920, calculées en 2 h 45. Toutes regardées une par une. Volume −14,5 LUFS, crête −2,7 dBTP, 13,9 s.
  - Retouches au montage : sous-titre remonté pendant le vol des pièces (il cachait l'étiquette « vacances »), trois bruits baissés (ils couvraient « Toi » et « celle »).
  - Dans le dépôt : `rendus/da/janvier_sans_texte.mp4`, `fin_janvier.png`, `fin_janvier_oeil.png`. Quand la voix de Valentin arrive, seul le montage est à refaire (1 minute).
  - Leçon : prévenir que le brouillon est en petite définition ne suffit pas. Valentin l'a trouvé « de mauvaise qualité ». Envoyer avec chaque brouillon une image nette de la même scène.
  - **Programmé dans Buffer le jeudi 7 janvier 2027 à 18 h 30** (accord de Valentin le 28 déc. au soir) : Instagram `6b32e0cbbea32627000d8a20`, TikTok `6b32e66a6e77178542f66e8d`, Facebook `6b32e67b87798c4a5e5e19c7`. Vidéo `6b32b58f366ceb3c11b31056`, couverture à 5,4 s (le vol des pièces : le titre du début serait coupé sur la grille du profil). Mention « contenu IA » sur Instagram et TikTok, à cause de la voix d'essai.
  - Pour les prochains épisodes : placer les étiquettes du début plus bas (sous 300 px), pour qu'elles ne soient pas coupées sur la grille du profil.
  - Gants de couleur pour les personnages dont les mains passent devant le papier (`gant` dans `Suspect`) : blanc sur blanc, le geste ne se voyait pas.

- **Épisode 3, « La box » : maquette faite le 29 déc.** (accord de Valentin : « oui prépare la maquette de l'épisode 3 »). Scènes dans `da/ep_box.py` : la salle, la page 47 grise sur gris, le salon du treizième mois, l'arrivée de Fakto avec sa loupe géante. Image de fin : `QUI=box python da/fin_matin.py`.
  - Vérifié dans le code de l'app : pour une offre avec promo, le résultat affiche « Après N mois · X € par mois » (`app/lib/verdict.dart`), et la promo est déjà comptée dans le classement (`_shared/search.ts`). **À ne pas promettre** : l'app ne donne pas la date de fin de la promo que la personne a déjà.
  - Voix d'essai : le crédit Treg (0,04 $) ne suffisait plus pour la voix habituelle ; prise faite avec la version allégée de la même voix (0,005 $). Il reste 0,036 $ : **assez pour une dernière prise** avec la version allégée. Ensuite : la voix de Valentin, ou une voix libre et gratuite installée ici.
  - Fabrique commune aux prochaines maquettes : `da/voix.py` et `da/maquette.py`, avec un plan par épisode (`films/box13.voix.json`, `.maquette.json`, `.son.json`).
  - Couleur fuchsia au lieu du violet de l'affiche : le violet est déjà pris par la facture de janvier (épisode 2).
  - Rien n'est programmé. Le calcul complet attend l'accord de Valentin, sur Colab si la connexion est faite.

## 116. Calculs lourds sur Google Colab (28 déc.) — prêt, en attente de la connexion de Valentin
- **Demande de Valentin** : tous les rendus 3D et les calculs gourmands vont désormais sur Google Colab, dans tous ses projets. Règle écrite dans `CLAUDE.md`.
- **`colab-mcp` (l'outil demandé, github.com/googlecolab/colab-mcp)** : lu et sûr (code officiel de Google, court, jeton à usage unique, liaison `localhost` seulement). Mais il ouvre un onglet dans le navigateur et lui parle sur la même machine : **il ne peut pas marcher dans une session cloud**, seulement quand Claude tourne sur l'ordinateur de Valentin. Essayé pour de vrai ici : il démarre, attend 60 s un navigateur, puis répond « non connecté ». Attention : le paquet `colab-mcp` de PyPI n'est pas de Google.
- **Ce qui marche ici : `google-colab-cli` 0.8.1**, officiel aussi (github.com/googlecolab/google-colab-cli) : demande une machine avec carte graphique, y lance un script, rapporte les fichiers, rend la machine. Réseau de la session vérifié (HTTPS et liaison directe).
- **Connexion à droits réduits** : `connexion.py` ne demande que « Colab » et l'adresse e-mail, alors que l'outil demande par défaut Google Cloud et Drive. Lien → code à usage unique (PKCE) → jeton gardé dans la machine temporaire, jamais dans le dépôt. À refaire à chaque nouvelle session.
- **Plugin personnel `calcul-colab`** (`outils/calcul-colab/`) : le mode d'emploi et la connexion, pour tous les projets. À enregistrer par Valentin avec le bouton du fichier `calcul-colab.plugin`.
- **Fabrique 3D prête** : `marketing/pub3d/carte_graphique.py` (`GPU=1` : Cycles sur OptiX ou CUDA ; sinon rien ne change), `colab/machine.py` (installe tout sur une machine neuve : 33 s ici) et `colab/rendu.py` (demande la machine, calcule, rapporte les images par lots, reprend après une coupure, rend toujours la machine). La machine prend le code public sur GitHub : **pousser la branche avant de lancer**.
- **Contrôles** : image calculée dans un dossier neuf identique à la nôtre (écart moyen 0,0001 sur 255) ; chaîne complète, reprise et erreur testées avec un faux Colab. **Pas encore testé** : la vraie carte graphique, faute de compte connecté.
- **Limites de la version gratuite** (FAQ de Colab) : carte graphique non garantie, 12 h au plus, contrôle à distance de type SSH interdit. Rien n'est acheté sans accord. On n'y envoie que du public ou de l'inventé (jamais de vraie facture ni de voix brute).
