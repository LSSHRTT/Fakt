# MyFakt

![CI](https://github.com/LSSHRT/Fakt/actions/workflows/ci.yml/badge.svg)

Le « Photomath des factures » : scanne une facture (énergie, télécom, assurance…), MyFakt l'analyse, la compare au marché et te dit comment économiser. **Scan → Analyse → Économie.**

> 👀 **Aperçu sans rien installer** : ouvre `prototype/index.html` dans un navigateur — maquette cliquable du parcours complet (accueil → scan → résultat → lettre/réglages).

## Structure du dépôt

```
Fakt/
├── plan.md                      # Vision, décisions, avancement (tenu à jour)
├── docs/                        # Conception (à lire avant de coder)
│   ├── 01_moteur_extraction.md      Vision directe → JSON (contrat v1.0)
│   ├── 02_schema_base_de_donnees.md Schéma Supabase + RLS
│   ├── 03_arborescence_flutter.md   Architecture app
│   ├── 04_moteur_comparaison.md     Calcul d'économie (références TTC)
│   ├── 05_lettres_resiliation.md    Templates + cadre légal
│   ├── 06_politique_confidentialite.md
│   ├── 07_fiche_app_store_aso.md
│   ├── 08_securite_conformite.md    RGPD/Apple + check-list soumission
│   └── 09_plan_lancement_marketing.md
├── supabase/
│   ├── migrations/              0001 schéma · 0002 waitlist · 0003·0006·0007 prix
│   │                            marché · 0004 policies Storage · 0005 providers
│   └── functions/
│       ├── _shared/             logique pure testée (node --test)
│       ├── extract-bill/        Image → JSON → bills (vision Gemini + JSON forcé)
│       ├── compare-bill/        Calcul d'économie
│       └── delete-account/      Suppression compte + données (RGPD/Apple)
├── flutter/                     # App mobile iOS/Android (Flutter 3.44)
│   ├── lib/core/                theme v6 « Nuit / Brume » · router · widgets
│   │                            (montant composé, rouleau de chiffres, dock
│   │                            flottant, logos fournisseurs) · assets/logos/
│   ├── lib/features/            boot (lancement) · auth · scan · extraction · result ·
│   │                            actions · home · budget · history · account · premium
│   ├── test/                    tests widget & logique · flutter analyze 0 issue
│   └── android/  ios/           cibles natives (flutter create)
├── eval/                        # Harnais d'évaluation de l'extraction (KPI #1)
├── landing/                     # Atterrissage + politique + liste d'attente
├── marketing/                   # Scripts vidéos, e-mails, presse, SEO
├── prototype/                   # Maquette web cliquable (démo)
└── .github/workflows/ci.yml     # CI : éval, tests Edge, Flutter, SQL
```

---

## Déploiement — pas à pas

### 0. Prérequis
- [Flutter](https://docs.flutter.dev/get-started/install) (SDK ≥ 3.3) et Xcode/Android Studio.
- [Supabase CLI](https://supabase.com/docs/guides/cli) (`npm i -g supabase` ou Homebrew).
- Une clé API **Google Gemini** ([Google AI Studio](https://aistudio.google.com) — palier gratuit pour démarrer ; passer en payant/Vertex pour la confidentialité max).
- Un compte Apple Developer pour la publication.

### 1. Projet Supabase
```bash
# Connexion + lien au projet
supabase login
supabase link --project-ref <ton-project-ref>

# Appliquer le schéma + seeds (tables, enums, RLS, prix marché, providers, policies Storage)
supabase db push        # applique toutes les migrations supabase/migrations/*.sql (0001→0007)
```

### 2. Bucket de stockage (images de factures)
Dans le dashboard Supabase → Storage → New bucket :
- Nom : **`bills`**
- **Privé** (non public).

Politique d'accès (SQL Editor) — chaque utilisateur n'accède qu'à son dossier :
```sql
create policy "own_files_read" on storage.objects for select
  using (bucket_id = 'bills' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "own_files_write" on storage.objects for insert
  with check (bucket_id = 'bills' and (storage.foldername(name))[1] = auth.uid()::text);
```
> Ces deux policies sont aussi dans `supabase/migrations/0004_storage_policies.sql` (appliquées par `supabase db push`) — il reste juste à **créer le bucket `bills` (privé)** à la main. Le code Flutter enregistre les images sous `bills/<user_id>/<hash>.jpg` (voir `scan_repository.dart`).

### 3. Edge Functions
```bash
# Secrets (côté serveur, jamais dans l'app) — choisir UN moteur :
# Option 0 — Passerelle compatible OpenAI (ex. kimchi.dev) — prioritaire si défini :
supabase secrets set OPENAI_API_KEY=... OPENAI_BASE_URL=https://llm.kimchi.dev/openai/v1 OPENAI_MODEL=kimi-k2.7
# (le modèle DOIT supporter la vision : kimi-k2.7 ou minimax-m3)
# Option A — Vertex AI (utilise les crédits Google Cloud, pas de réutilisation des données) :
supabase secrets set GCP_SERVICE_ACCOUNT_JSON="$(cat service-account.json)"
supabase secrets set GCP_PROJECT_ID=<id-projet> GCP_LOCATION=us-central1
# Option B — Google AI Studio (clé simple, palier gratuit) :
supabase secrets set GEMINI_API_KEY=AIza...
# SUPABASE_URL et SUPABASE_SERVICE_ROLE_KEY sont injectés automatiquement.

# Déploiement
supabase functions deploy extract-bill
supabase functions deploy compare-bill
supabase functions deploy delete-account   # suppression de compte (RGPD art.17 + exigence Apple)
```
> `delete-account` identifie l'appelant via son JWT, purge ses fichiers Storage,
> puis supprime l'utilisateur auth (cascade sur toutes les tables). Accessible
> dans l'app via **Réglages → Supprimer mon compte**.

### 4. Authentification (lien magique)
Dashboard → Authentication → URL Configuration :
- Ajouter l'URL de redirection : **`io.fakt://login-callback`** (deep link de l'app).
- Configurer le provider e-mail (modèle de mail OTP/magic link).

Côté app, déclarer le scheme `io.fakt` :
- iOS : `ios/Runner/Info.plist` → `CFBundleURLSchemes` = `io.fakt`.
- Android : intent-filter dans `android/app/src/main/AndroidManifest.xml`.

### 5. Application Flutter
```bash
cd flutter
cp .env.example .env        # puis renseigner SUPABASE_URL et SUPABASE_ANON_KEY
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # génère Bill.freezed/g.dart
flutter run                 # sur simulateur/appareil
```

### 6. Données de référence (comparaison)
`market_prices` et `providers` sont **déjà alimentés par les migrations** avec des valeurs publiques sourcées (voir docs/04 §4) :
- `0003` électricité (TRVE), gaz (prix repère CRE), mobile (ARCEP) ;
- `0006` internet box (ARCEP), assurances habitation/auto — **références TTC** pour ne jamais surévaluer l'économie ;
- `0007` correctif base TTC du mobile ;
- `0005` fournisseurs par catégorie (recommandations).

À faire ensuite : **rafraîchir** ces valeurs périodiquement (les prix évoluent) et remplacer les `affiliate_url` (sites officiels) par de vrais liens d'affiliation.
> Règle d'or : ne jamais inventer une valeur — toujours la sourcer.

### 7. Landing & politique de confidentialité
- Héberger le dossier `landing/` (Vercel, Netlify, GitHub Pages…).
- Récupérer l'URL publique de `confidentialite.html` → la renseigner dans App Store Connect (champ requis).
- Mettre à jour les liens « Télécharger sur l'App Store » dans `landing/index.html`.

### 8. Publication App Store
- Compléter la fiche avec `docs/07_fiche_app_store_aso.md` (nom, sous-titre, mots-clés, description).
- Déclarer les étiquettes « App Privacy » (annexe du doc 06).
- Préparer les captures d'écran (mettre l'écran « économie » en premier).

---

## Tests & CI

```bash
# Logique pure des Edge Functions (comparaison, validation, compte) — 26 tests
cd supabase/functions && node --test

# Harnais d'évaluation de l'extraction, KPI #1 — 7 tests + chaîne mock
cd eval && python -m unittest test_evaluate
python run_extraction.py golden_set.example.json out.json --mock
python evaluate.py golden_set.example.json out.json --gate 0.95

# App Flutter (nécessite le SDK Flutter)
cd flutter && flutter test
```

La **CI GitHub Actions** (`.github/workflows/ci.yml`) rejoue tout à chaque push : éval extraction (gate montant), tests Edge `node --test`, `flutter analyze` + `flutter test` + build_runner, et validation des migrations SQL sur Postgres.

---

## Checklist avant prod
- [ ] Migrations appliquées + RLS vérifiée (chaque user ne voit que ses données).
- [ ] Bucket `bills` privé créé (policies dans `0004`).
- [ ] Edge Functions déployées (`extract-bill`, `compare-bill`, `delete-account`), secret `GEMINI_API_KEY` configuré.
- [ ] Deep link `io.fakt://login-callback` testé (connexion par e-mail).
- [x] `market_prices` seedé (énergie, gaz, mobile, internet, assurances) — à rafraîchir périodiquement.
- [ ] Politique de confidentialité : champs d'identité éditeur `[…]` complétés, relue, hébergée (durées/tracking/mineurs déjà renseignés).
- [ ] Golden set d'extraction étoffé avec de vraies factures (doc 01 §7) — exactitude du montant.

> Sécurité : la clé `service_role` et `GEMINI_API_KEY` ne doivent **jamais** apparaître dans l'app Flutter ni dans le dépôt. Seules `SUPABASE_URL` et `SUPABASE_ANON_KEY` vont dans `.env` côté app.
