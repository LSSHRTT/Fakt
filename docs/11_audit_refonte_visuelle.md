# Fakt — audit et refonte visuelle v4 « Grand livre »

> Date : 2026-09-22 · Périmètre : application Flutter (`flutter/lib`), écrans
> natifs de lancement (iOS/Android), tests widget, documentation de design.
> Statut : **livré**, à valider par la CI (`flutter analyze` + `flutter test`).

---

## 1. Audit — ce qui n'allait pas

### 1.1 Bloquant : l'application ne compilait pas

| # | Fichier | Constat |
|---|---|---|
| 1 | `features/home/presentation/home_screen.dart:785` | `const SizeFromHeight(52)` — ce constructeur n'existe pas (`Size.fromHeight`). Erreur de compilation, donc `flutter analyze` et `flutter test` en échec. |
| 2 | `core/widgets/fakt_ui.dart:648` | `AppColors.black` utilisé alors qu'`AppColors` ne le déclarait pas. |
| 3 | `features/result/presentation/result_screen.dart:884` | Même symbole manquant (`AppColors.black`). |

Ces trois points suffisaient à rendre la CI rouge : la refonte commence par eux.

### 1.2 Navigation : la barre ne correspondait pas aux écrans

`features/shell/presentation/main_shell.dart` déclarait **cinq** entrées de barre
(Accueil · Budget · **Scan** · Factures · Réglages) pour **quatre** écrans
(Accueil · Budget · Historique · Réglages) :

- « Scan » n'était pas un écran : il affichait silencieusement l'historique ;
- « Factures » affichait les réglages ;
- « Réglages » (index 4) sortait des bornes de l'`IndexedStack` → assertion ;
- le vrai scan n'était accessible que par le FAB flottant, lui-même superposé à
  la barre (régression de l'audit UI de septembre, cf. `UI_GUIDELINES.md`).

### 1.3 Documentation et code divergents

`docs/10_design_system_premium.md` et `.kiro/steering/finance-visual-language.md`
décrivent une **nav bar glass 4 onglets + bouton Scan central** dans
`core/widgets/glass_nav_bar.dart`. Ce fichier contenait 3 lignes de commentaire
disant qu'il avait été supprimé (idem `visual_signature.dart`). La barre réelle
était une barre opaque réimplémentée localement dans le shell.

### 1.4 Incohérences visuelles mesurées

- **Trois en-têtes différents** pour la même fonction : logo + wordmark (Accueil),
  `FaktBrandHeader(status:)` (Budget, Profil), en-tête maison (Factures).
- **Accueil sans zone sûre haute** : le `CustomScrollView` ne tenait pas compte
  de l'encoche (padding fixe de 12), l'en-tête passait sous la barre d'état.
- **Padding bas hétérogène** pour une barre flottante : 120 (Profil), 132
  (Accueil, Factures), 48 (Budget) → le dernier contenu de Budget était masqué.
- **Contraste** : le vert de marque `#10B981` sur blanc = **2.56:1**, et blanc sur
  bouton vert = 2.56:1. La dette était documentée dans `UI_GUIDELINES.md` §2
  (« contraste à trancher ») sans jamais être tranchée.
- **Couleur hors charte** : `premium` = violet `#8B5CF6`, alors que le steering
  réserve **l'or/bronze** à Premium et que le commit `9d6cbee` annonçait « purge
  de toutes les couleurs non vertes ».
- **Trois systèmes d'entrée concurrents** sur un même écran (cascade `staggered`,
  `FadeSlideIn` spécifique, `AnimatedSwitcher` 180 ms) et un squelette en boucle
  infinie (`repeat()`), donc un ticker permanent pendant l'attente réseau.

### 1.5 Code mort

~800 lignes de widgets publics jamais instanciés hors de leur propre fichier :
`premium_teaser.dart` (335 l.), `FaktButton`, `FaktEmptyState`, `FaktHeroNumber`,
`FaktPageFrame`, `FaktStepIndicator`, `FaktIconBadge`, `FaktPill`, `FaktMoneyText`,
`FaktSectionHeader`, `PremiumUpsellBanner`, `FaktBrandHeader`, `buildLightAppTheme`,
`BillCategoryStyle.rowAccent`, `_HeroChip`. Deux fichiers coquilles vides.

### 1.6 Tests désynchronisés du produit

`test/home_screen_test.dart` attendait un « odometer » (`find.text('4')`,
`find.text('7')`) et un `ListView` : l'écran ne rendait plus ni l'un ni l'autre
(`CustomScrollView` + un seul `Text` pour le montant). Deux tests étaient rouges
indépendamment des erreurs de compilation.

---

## 2. La refonte

### 2.1 Direction

**« Grand livre »** : un registre financier contemporain. Papier clair, encre
profonde, un seul vert de signature, du bronze strictement réservé à Premium.
Les montants sont écrits en **Fraunces** (display éditorial), l'interface en
**Inter**. Le fond porte des filets horizontaux à peine visibles — le papier
d'un grand livre, jamais une donnée déguisée.

Trois règles, appliquées partout :

1. **Le chiffre est sacré** — aucun gradient, aucune ombre, aucune illustration
   derrière un montant.
2. **Une hairline, une ombre de contact** — jamais deux effets en concurrence.
3. **Le mouvement explique** — 120–480 ms, opacité et transformation, désactivé
   par « Réduire les animations ».

### 2.2 Palette (contrastes AA)

| Token | Clair | Sombre | Usage |
|---|---|---|---|
| `canvas` | `#F7F9F8` | `#06110D` | fond d'écran |
| `surface` | `#FFFFFF` | `#10241D` | cartes |
| `border` | `#E1E9E5` | `#23443A` | hairlines |
| `text` | `#0C1714` | `#E9F3EE` | texte |
| `muted` | `#5B6A64` | `#93A79E` | métadonnées |
| `primary` | `#0B7A56` (5.3:1) | `#34D399` (9.8:1) | marque, action |
| `premium` | `#8A6A2F` (5.0:1) | `#E3BE6E` | **Premium uniquement** |
| `danger` | `#B42318` (6.5:1) | `#F27262` | hausses, destruction |
| `warning` | `#A15C05` | `#E5A93C` | partiel, quota |

### 2.3 Lancement

- `features/boot/presentation/boot_splash.dart` : `FaktSplash` (monogramme →
  wordmark → promesse → filet de progression, une seule passe de 1,1 s) et
  `FaktBoot` (garde qui affiche le splash par-dessus l'app puis l'efface en
  380 ms).
- **Le lancement est toujours en encre**, quel que soit le thème : plus de flash
  entre l'écran natif et Flutter.
- Écrans natifs alignés sur la même encre `#06110D` : `LaunchScreen.storyboard`
  (iOS), `launch_background.xml` ×2 et `styles.xml` ×2 (Android).

### 2.4 Navigation

- `core/widgets/fakt_nav_bar.dart` : **4 destinations + 1 action** (le scan),
  pilule en verre dépoli (sigma 14, désactivée si animations réduites), bouton
  circulaire de 56 pt posé au centre, indicateur d'onglet animé (240 ms),
  haptique de sélection, libellés toujours visibles.
- `core/widgets/motion.dart` : `FaktTabStack` remplace `IndexedStack` — l'état
  des onglets est conservé, l'entrée se fait en fondu + 1 % de translation.
- Le FAB flottant de l'Accueil est supprimé : le scan vit dans la barre.

### 2.5 Les quatre onglets

| Onglet | Refonte |
|---|---|
| **Accueil** | En-tête éditorial partagé (marque, salutation, alertes, partage), héros avec **un** chiffre monumental animé, trois repères (factures, série, scans), action unique de scan, dépenses annualisées en barres construites sur les vraies données, ancre Premium bronze, filets de confiance. Zone sûre haute respectée. |
| **Budget** | En-tête partagé (`FaktScreenHeader`) au lieu du logo répété ; titre du héros dédoublonné ; padding bas porté à 144 pt pour dégager la barre. |
| **Factures** | En-tête partagé avec le tri en action unique ; même profondeur de liste et même barre. |
| **Réglages** | En-tête partagé, fond aligné sur le canvas, padding bas 144 pt. |

### 2.6 Animations (une seule politique)

| Geste | Durée | Mise en œuvre |
|---|---|---|
| Pression | 160 ms | `Pressable` : échelle 0.97 + opacité 0.82 + haptique de sélection |
| Entrée d'écran | 380 ms | `app_router` : fondu + 3.5 % de translation, sortie en recul de 6 % |
| Changement d'onglet | 240 ms | `FaktTabStack` (fondu + 1 %) |
| Révélation de contenu | 380 ms | `FadeSlideIn` / `staggered` |
| Montée d'un montant | 520 ms | `FaktCountUp`, `FaktHeroNumber.count` |
| Barres de dépense | 520 ms | `TweenAnimationBuilder` sur la part réelle |
| Squellette | 700 ms | **une seule** brillance, puis statique |
| Lancement | 1 100 ms | une seule passe, jamais en boucle |

Tout est conditionné par `MediaQuery.disableAnimations` (exposé via
`context.faktReduceMotion`) et isolé dans un `RepaintBoundary`.

### 2.7 Nettoyage

- Suppression de `glass_nav_bar.dart`, `visual_signature.dart`,
  `premium_teaser.dart`.
- `fakt_ui.dart` réduit de 1 091 à ~880 lignes **utiles** : seuls les composants
  réellement employés restent (`FaktBackground`, `FaktScreenHeader`, `FaktMark`,
  `FaktCard`, `FaktSectionHeader`, `FaktNotice`, `FaktSettingsGroup`,
  `FaktHeroNumber`, `PremiumBadge`, `FaktButton`, `FaktCountUpText`).
- `_HeroChip` (widget mort) supprimé de l'écran Budget.
- `buildLightAppTheme`, `BillCategoryStyle.rowAccent` conservé seulement parce
  qu'il documente la variante « ligne » ; `AppColors` réduit aux alias réellement
  utilisés (plus de gammes `gray`/`slate`/`emerald`/`violet` mortes).
- Commentaires d'écrans corrigés (plus de référence à une mascotte disparue).

### 2.8 Tests

- `test/home_screen_test.dart` réécrit sur la composition v4 (7 tests : héros,
  repères, montant, alertes, état vide, erreur, confidentialité).
- `test/fakt_nav_bar_test.dart` (nouveau) : exactement 4 destinations, aucun
  onglet « Scan », sélection remontée, action centrale.
- `test/boot_splash_test.dart` (nouveau) : le lancement s'efface et laisse l'app.

---

## 3. À vérifier en CI

Rien n'a pu être compilé sur l'appareil (pas de SDK Flutter ici). La CI
(`flutter analyze` + `flutter test`) reste la source de vérité pour :

1. la compilation (les trois erreurs bloquantes sont corrigées) ;
2. les 7 tests Accueil, les 3 tests de barre et le test de lancement ;
3. l'absence de `unused_element` / `unused_import` après le nettoyage.

## 4. Suites possibles

- Migrer `PriceAlertsScreen` (2 100 lignes, 4 responsabilités) en trois écrans :
  budget, alertes, repères.
- Même traitement pour `SettingsScreen` (900 lignes) : compte, préférences,
  confidentialité.
- Captures d'écran App Store à refaire avec la nouvelle palette (`marketing/`).
