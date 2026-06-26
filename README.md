# Fakt

Le « Photomath des factures » : scanne une facture (énergie, télécom, assurance…), Fakt l'analyse, la compare au marché et te dit comment économiser. **Scan → Analyse → Économie.**

## Structure du dépôt

```
Fakt/
├── plan.md                      # Vision, décisions, avancement
├── docs/                        # Conception (à lire avant de coder)
│   ├── 01_moteur_extraction.md      Prompt OCR→JSON + contrat v1.0
│   ├── 02_schema_base_de_donnees.md Schéma Supabase + RLS
│   ├── 03_arborescence_flutter.md   Architecture app
│   ├── 04_moteur_comparaison.md     Calcul d'économie
│   ├── 05_lettres_resiliation.md    Templates + cadre légal
│   ├── 06_politique_confidentialite.md
│   └── 07_fiche_app_store_aso.md
├── supabase/
│   ├── migrations/0001_init.sql     Schéma exécutable
│   └── functions/
│       ├── extract-bill/index.ts    Image → JSON → bills
│       ├── compare-bill/index.ts    Calcul d'économie
│       └── delete-account/index.ts  Suppression compte + données (RGPD/Apple)
├── flutter/                     # Application mobile (iOS/Android)
└── landing/                     # Page d'atterrissage + politique de confidentialité
```

---

## Déploiement — pas à pas

### 0. Prérequis
- [Flutter](https://docs.flutter.dev/get-started/install) (SDK ≥ 3.3) et Xcode/Android Studio.
- [Supabase CLI](https://supabase.com/docs/guides/cli) (`npm i -g supabase` ou Homebrew).
- Une clé API LLM (Anthropic) avec l'option « pas d'entraînement sur les données ».
- Un compte Apple Developer pour la publication.

### 1. Projet Supabase
```bash
# Connexion + lien au projet
supabase login
supabase link --project-ref <ton-project-ref>

# Appliquer le schéma (tables, enums, RLS)
supabase db push        # applique supabase/migrations/0001_init.sql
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
> Le code Flutter enregistre les images sous `bills/<user_id>/<hash>.jpg` (voir `scan_repository.dart`).

### 3. Edge Functions
```bash
# Secrets (côté serveur, jamais dans l'app)
supabase secrets set ANTHROPIC_API_KEY=sk-ant-...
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
Remplir `market_prices` avec des valeurs réelles (voir docs/04 §4) avant que la comparaison soit pertinente :
```sql
insert into market_prices (category, region_code, metric, avg_value, p25_value, source) values
  ('electricite','FR','unit_price_kwh', 0.00, 0.00, 'a_renseigner');
-- etc. (ne pas inventer les valeurs)
```
Renseigner aussi `providers` (et `affiliate_url` si dispo) pour les recommandations.

### 7. Landing & politique de confidentialité
- Héberger le dossier `landing/` (Vercel, Netlify, GitHub Pages…).
- Récupérer l'URL publique de `confidentialite.html` → la renseigner dans App Store Connect (champ requis).
- Mettre à jour les liens « Télécharger sur l'App Store » dans `landing/index.html`.

### 8. Publication App Store
- Compléter la fiche avec `docs/07_fiche_app_store_aso.md` (nom, sous-titre, mots-clés, description).
- Déclarer les étiquettes « App Privacy » (annexe du doc 06).
- Préparer les captures d'écran (mettre l'écran « économie » en premier).

---

## Checklist avant prod
- [ ] Migration appliquée + RLS vérifiée (chaque user ne voit que ses données).
- [ ] Bucket `bills` privé + policies storage.
- [ ] Edge Functions déployées, secret `ANTHROPIC_API_KEY` configuré.
- [ ] Deep link `io.fakt://login-callback` testé (connexion par e-mail).
- [ ] `market_prices` rempli pour au moins énergie + télécom.
- [ ] Politique de confidentialité complétée (champs `[…]`), relue, hébergée.
- [ ] Golden set d'extraction testé (doc 01 §7) — exactitude du montant.

> Sécurité : la clé `service_role` et `ANTHROPIC_API_KEY` ne doivent **jamais** apparaître dans l'app Flutter ni dans le dépôt. Seules `SUPABASE_URL` et `SUPABASE_ANON_KEY` vont dans `.env` côté app.
