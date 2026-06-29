# MyFakt — Architecture Flutter (MVP)

> Objectif UX rappelé : **< 3 clics entre le scan et l'affichage des économies**. L'architecture sert cette rapidité, pas l'inverse. Approche **feature-first** : on regroupe par fonctionnalité, pas par type de fichier.

---

## 1. Stack & packages recommandés

| Besoin | Choix | Raison |
|---|---|---|
| State management | **Riverpod** | Simple, testable, pas de boilerplate ; idéal MVP |
| Navigation | **go_router** | Routes déclaratives, deep links |
| Caméra / scan | **cunning_document_scanner** ou `camera` + détection de bords | Recadrage auto natif |
| Backend | **supabase_flutter** | Auth + DB + Storage en un SDK |
| Modèles immuables | **freezed** + **json_serializable** | Colle au schéma JSON d'extraction |
| HTTP (appels Edge Functions) | client Supabase / **dio** | Appel du moteur d'extraction |
| Génération PDF (lettres) | **pdf** + **printing** | Lettres de résiliation |
| Env / secrets | **flutter_dotenv** | Clés API hors du code |

> Le moteur d'extraction (OCR + LLM) tourne **côté serveur** (Supabase Edge Function), pas dans l'app : on ne met jamais de clé API LLM dans le binaire mobile.

---

## 2. Arborescence

```
lib/
├── main.dart
├── app.dart                      # MaterialApp.router, thème, ProviderScope
│
├── core/                         # transverse, sans logique métier
│   ├── config/
│   │   ├── env.dart              # lecture .env (URL Supabase, anon key)
│   │   └── supabase_client.dart  # init du client
│   ├── router/
│   │   └── app_router.dart       # go_router : routes + redirections auth
│   ├── theme/
│   │   ├── app_theme.dart
│   │   └── app_colors.dart
│   ├── errors/
│   │   └── failure.dart
│   └── widgets/                  # boutons, loaders, états vides réutilisables
│
├── features/
│   │
│   ├── auth/
│   │   ├── data/auth_repository.dart
│   │   ├── application/auth_controller.dart      # Riverpod
│   │   └── presentation/
│   │       ├── login_screen.dart
│   │       └── onboarding_screen.dart
│   │
│   ├── scan/                     # ÉTAPE CLÉ : capture + envoi
│   │   ├── data/scan_repository.dart             # upload image → Storage
│   │   ├── application/scan_controller.dart
│   │   └── presentation/
│   │       ├── scan_screen.dart                  # caméra + détection bords
│   │       └── scan_preview_screen.dart          # validation rapide 1 tap
│   │
│   ├── extraction/               # appel du moteur serveur + suivi statut
│   │   ├── data/extraction_repository.dart       # invoke Edge Function
│   │   ├── domain/bill.dart                      # modèle freezed = schéma JSON
│   │   ├── domain/extraction_result.dart
│   │   ├── application/extraction_controller.dart
│   │   └── presentation/correction_screen.dart   # facture needs_review : correction manuelle
│   │
│   ├── result/                   # "Vous payez X, moyenne Y, économie Z"
│   │   ├── data/comparison_repository.dart       # join market_prices
│   │   ├── application/result_controller.dart
│   │   └── presentation/
│   │       ├── result_screen.dart                # écran économies
│   │       └── widgets/savings_card.dart
│   │
│   ├── actions/                  # résiliation / changement / réclamation
│   │   ├── data/letter_repository.dart           # génération PDF
│   │   ├── application/actions_controller.dart
│   │   └── presentation/action_screen.dart
│   │
│   ├── history/                  # liste des factures scannées
│   │   ├── data/history_repository.dart
│   │   ├── application/history_controller.dart
│   │   └── presentation/history_screen.dart
│   │
│   └── account/                  # compte : réglages, déconnexion, suppression
│       ├── data/account_repository.dart          # signOut + deleteAccount
│       └── presentation/settings_screen.dart     # suppression RGPD/Apple (confirmation)
│
└── shared/
    └── models/                   # modèles partagés entre features
```

> **Cible vs implémenté** : l'arborescence ci-dessus est la **structure cible**. L'implémentation actuelle est plus simple — pas (encore) de couche `application/` Riverpod (les écrans appellent directement les `*_repository`), config dans `core/config/supabase_client.dart`, thème dans `core/theme/app_theme.dart` (`AppColors`), pas de `core/errors/` ni `shared/`. **`core/widgets/fakt_brand.dart`** existe (logo + mascotte + animations en CustomPaint). Features réelles : `auth` (+ `onboarding`), `scan` (+ lisibilité `scan_quality`), `extraction` (`Bill` + `correction_screen`), `result`, `actions` (lettres), `history`, `account` (réglages + suppression + export RGPD), **`premium`** (paywall). Cibles natives `android/` + `ios/` générées (`flutter create`). **`core/theme/bill_category_style.dart`** centralise l'identité visuelle par catégorie (icône + couleur + libellé), utilisée par l'historique, le résultat et la correction. Validé : `flutter analyze` 0 issue, `flutter test` **55 ✅** (Flutter 3.44).

---

## 3. Modèle de données aligné sur le schéma JSON

`features/extraction/domain/bill.dart` doit **refléter exactement** le schéma JSON du moteur d'extraction (doc 01) et les colonnes de la table `bills` (doc 02).

```dart
@freezed
class Bill with _$Bill {
  const factory Bill({
    @JsonKey(name: 'schema_version') required String schemaVersion,
    required BillCategory category,
    ProviderInfo? provider,
    required Billing billing,
    Contract? contract,
    Consumption? consumption,
    @JsonKey(name: 'line_items') @Default([]) List<LineItem> lineItems,
    required Confidence confidence,
    @JsonKey(name: 'extraction_notes') String? extractionNotes,
  }) = _Bill;

  factory Bill.fromJson(Map<String, dynamic> json) => _$BillFromJson(json);
}
```

→ Le même JSON circule : LLM → Edge Function → app, sans transformation manuelle. Génération via `dart run build_runner build`.

---

## 4. Parcours « < 3 clics » (le test ergonomique)

```
Écran d'accueil
   │  [TAP 1] bouton "Scanner une facture"
   ▼
Scan (détection auto des bords, capture)
   │  [TAP 2] "Valider la photo"
   ▼
Loader extraction (appel Edge Function, ~3-6 s)
   ▼
Écran Résultat : "Vous payez X / Moyenne Y / Économie Z"   ← 0 clic, automatique
   │  [TAP 3] "Générer ma lettre" ou "Changer de fournisseur"
   ▼
Action
```

3 taps utiles, l'analyse s'affiche **sans action supplémentaire**. C'est la contrainte à défendre dans toutes les décisions de design.

---

## 5. Flux technique d'un scan

1. `scan_screen` capture → image locale.
2. `scan_repository.upload()` → Supabase Storage (bucket privé) + crée une ligne `documents` (status `uploaded`).
3. `extraction_repository.run(documentId)` → **invoke Edge Function** `extract-bill`.
4. Edge Function : OCR → prompt LLM (doc 01) → validation → écrit `bills` → status `extracted` / `needs_review`.
5. L'app écoute le statut (Supabase Realtime ou polling court) puis charge le `Bill`.
6. `result_controller` joint `market_prices` et calcule l'économie → `result_screen`.

---

## 6. Ordre de construction suggéré (MVP)

1. **Auth + Supabase branché** (login/onboarding).
2. **Scan + upload** (capture, recadrage, Storage).
3. **Edge Function `extract-bill`** + modèle `Bill` (le cœur — voir doc 01).
4. **Écran Résultat** avec comparaison basique (`market_prices` rempli à la main).
5. **Actions** : génération PDF de la lettre de résiliation.
6. **Historique** + polissage UX.

Brancher l'affiliation et l'API de comparaison externe **après** que la boucle scan→économie fonctionne de bout en bout.
