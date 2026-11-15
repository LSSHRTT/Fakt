# Fakt — Design system premium (v2 — historique)

> **Statut (2026-09-22)** : ce document décrit la direction **v2** (émeraude + or
> + nav glass), qui a été **remplacée** par la v4 « Grand livre ».
> Sources de vérité actuelles :
> - `UI_GUIDELINES.md` — système d'interface v4 (palette, typo, mouvement, composants) ;
> - `docs/11_audit_refonte_visuelle.md` — audit et journal de la refonte v4 ;
> - code : `core/theme/app_theme.dart` (`FaktTheme`), `core/theme/tokens.dart`
>   (`FaktGlass`…), `core/widgets/fakt_ui.dart`, `core/widgets/fakt_nav_bar.dart`,
>   `core/widgets/motion.dart`, `features/boot/presentation/boot_splash.dart`.
>
> Les références ci-dessous à `core/widgets/glass_nav_bar.dart` et à la mascotte
> sont périmées : la nav signature est `core/widgets/fakt_nav_bar.dart` (4
> onglets + scan central) et la marque est le monogramme `FaktMark`.
> Conservé pour mémoire des décisions.

## 1. Positionnement (la décision la plus importante)

**Fintech néon dark** (`#0A1020` + mint néon `#4ADE80`) est daté. Ça dit "app crypto 2021", pas "conseiller financier français 2026". Le sage calme du concept v1 manquait de punch pour un produit de conversion.

**Direction retenue** : *vert émeraude vibrant, orienté conversion*.

- Émeraude vibrante en signature : `#10B981` (dark) / `#0E9F6E` (light), surfaces teintées vert.
- Or réservé **exclusivement** à Premium : `#EABF52` (dark) / `#B5894A` (light). Jamais d'or hors monétisation.
- La mascotte Fakt est la marque : logo officiel, placements hero. Pas de mascotte dans les écrans denses en données.
- Nav bar glassmorphism pill = le composant signature de l'app.
- Un seul élément monumental par écran — pas de "bloc de cartes".
- Nombres parlent en premier : display serif, taille chirurgicale.

Inspiration produits : *Linear*, *Reflect*, *Arc*, *Things 3*, *Stripe apps*, *Apple Numbers iOS*.

## 2. Philosophie produit (à graver)

1. **Hiérarchie radicale** : chaque écran a UN héro. Tout le reste est silence.
2. **Typographie éditoriale** : serif display pour les nombres/dates montants, grotesk pour l'UI.
3. **Espaces généreux** : minimum 24 px de marge latérale, 32 px entre sections. Mieux vaut un écran vide qu'un écran chargé.
4. **Honnêteté spatiale** : aucune décoration derrière un chiffre (pas de gradient/illustration). Chiffre = sacré.
5. **Micro-animations** : 120–480 ms, `transform`/`opacity` uniquement, isolées par `RepaintBoundary`, toutes conditionnées par `MediaQuery.disableAnimations`. Pas de bounce. Pas de parallax. Pas de confettis gadget.
6. **Composants physiques** : cartes ont une bordure 1 px subtile + ombre offset bas, **pas** de fond coloré typé. Surface = paper-2.

## 3. Tokens

### 3.1 Typography

- **Display serif** : `Fraunces` (Google Fonts, libre) en attendant *GT Sectra Fine* ou *Tiempos Headline* en prod. Utilisé pour les montants et les dates.
- **UI grotesk** : `Inter` (Google Fonts, libre) en attendant *Söhne* en prod. Utilisé pour les libellés, boutons, listes.
- **Mono** : `JetBrains Mono` pour les delta/évolution (ex `+62 €`).

> ⚠️ Licence prod : valider le budget typo. `Inter` est libre, OK. `Fraunces` aussi (SIL OFL). Si OK pour 2-3 k€ on passe à GT Sectra/Söhne.

Échelle (mobile, 360 dp ref) :

| Token | ttf | Police | usage |
|---|---|---|---|
| `display.xxl` | 124 px | Fraunces 500 | chiffre d'économie (Résultat) |
| `display.xl` | 88 px | Fraunces 500 | chiffre d'écran (Dashboard) |
| `display.lg` | 36 px | Fraunces 500 | KPI |
| `display.md` | 26 px | Fraunces 400 | titre H1 page |
| `display.sm` | 18 px | Fraunces 400 italic | sous-titre |
| `ui.lg` | 16 px | Inter 600 | nom facture / bouton |
| `ui.md` | 14 px | Inter 500/600 | corps appuyé |
| `ui.sm` | 13 px | Inter 400 | corps secondaire |
| `ui.xs` | 11 px | Inter 600 UPPER | eyebrow / légende |
| `mono.sm` | 11 px | JetBrains Mono 500 | delta |

Toutes les hierarchies en `letter-spacing` négatif (-.02em à -.05em) sur display, **zéro** sur UI.

### 3.2 Color (light + dark)

| Token | Light | Dark | Usage |
|---|---|---|---|
| `--paper` | `#F8F6F0` | `#0F1115` | fond écran (rehaussé de surfaces teintées vert) |
| `--paper-2` | `#F1EEE5` | `#161A1F` | surface carte |
| `--line` | `#E5E0D3` | `#252A30` | bordures, hairlines |
| `--ink` | `#1A1E1F` | `#ECEAE3` | texte primaire |
| `--ink-2` | `#465059` | `#B2B7BC` | texte secondaire |
| `--ink-3` | `#7E878F` | `#6E757B` | caption, eyebrow |
| `--accent` | `#0E9F6E` | `#10B981` | marque, action principale — émeraude vibrant |
| `--accent-2` | `#10B981` | `#34D399` | hover, focus |
| `--gold` | `#B5894A` | `#EABF52` | premium, monetization — **exclusivement** |
| `--gold-2` | `#D4A968` | `#E5C58A` | premium hover |
| `--danger` | `#A8412D` | `#D77060` | hausse de prix, erreurs |
| `--warning` | `#C2873A` | `#D89B5A` | alertes |

Règle : `--accent` est **émeraude vibrant** (`FaktTheme.dark.primary = #10B981`, `light.primary = #0E9F6E`). Pas de retour au sage forestier ni au néon crypto daté. L'or ne sort jamais du périmètre Premium.

### 3.3 Spacing & radius

```
section 24 | gap-1 4 | gap-2 8 | gap-3 12 | gap-4 16 | gap-5 20 | gap-6 24 | gap-7 32
radius: sm 8 | md 14 | lg 20 | pill 999
```

Cartes : `radius: md (14)`, **pas** 16 ou 20. Coins plus serrés = plus premium.

### 3.4 Shadows

- `--shadow-1` (carte) : `0 1px 0 rgba(ink,.04), 0 8px 24px -16px rgba(ink,.18)` — repos.
- `--shadow-2` (FAB, modal) : `0 1px 0 rgba(ink,.04), 0 24px 48px -32px rgba(ink,.30)` — élevé.
- Sombre mode : opacités sur noir plus fortes.

### 3.5 Motion

| token | durée | usage |
|---|---|---|
| `motion.fast` | 150 ms | press, toggles |
| `motion.medium` | 240 ms | indicateur nav, micro-interactions |
| `motion.sheet` | 320 ms | feuilles, panneaux |
| `motion.slow` | 380 ms | transitions d'écran |

Plage globale : **120–480 ms**. `transform` et `opacity` uniquement, `RepaintBoundary` sur tout élément animé, tout est désactivable via `MediaQuery.disableAnimations`. Pas de `easeInBack`, pas de bounce, pas d'animations longues.

## 4. Composants

### 4.1 AppBar
- Hauteur : 56 px, padding 24, fond transparent.
- `Brand` à gauche : `FaktLogo` (mascotte vectorielle `FaktMascot`, cf. §6 règle 1) ou le mot `Fakt.` (Fraunces 600, 22 px, point en `--accent`).
- Bouton icône à droite : 36×36, bordure 1 px `--line`, fond transparent.
- **Pas** de titre central, **pas** de Material AppBar par défaut.

### 4.2 Card (`FaktCard` v2)
- Fond `--paper-2`.
- Bordure 1 px `--line`.
- `radius: md` (14).
- `padding: 14`.
- Ombre `--shadow-1` (light = subtile, dark = plus prononcée).
- **Pas** de `LinearGradient`, **pas** de fond vert sur les cartes premium.

### 4.3 Button (`FaktButton` v2)
- `pill` (999), `padding: 16 20`, Inter 600 15 px.
- 3 variantes :
  - **primary** : bg `--ink`, color `--paper`.
  - **accent** : bg `--accent`, color `#FFFFFF`.
  - **ghost** : bg transparent, bord 1 px `--line`, color `--ink`.
- Press : scale `.99` + haptic très léger (`HapticFeedback.selectionClick`).
- **CTA principal** = bouton accent. **CTA secondaire** = bouton ghost aligné à droite (sans bord bg paper-2).

### 4.4 FAB Scan
- Pill centrale **intégrée à la nav bar glass** : gradient vert émeraude, icône caméra + `Scan`.
- C'est le point de conversion principal de l'app : il reste vert et centré.

### 4.5 Nav bar glass (composant signature)
- 4 onglets : **Accueil / Budget / Factures / Profil**, bouton Scan gradient vert au centre.
- Pill flottante glassmorphism (`core/widgets/glass_nav_bar.dart`) : `BackdropFilter` sigma 14, surface translucide, hairline 1 dp, indicateur d'onglet actif coulissant.
- Tokens : `FaktGlass` (`core/theme/tokens.dart`) — sigma 14, alphas surface 0.55 dark / 0.65 light, hairline 0.18, radius pill, hauteur 64.
- Ne pas la remplacer par une `BottomNavigationBar` Material opaque.

### 4.6 Hero number
- Display `display.xxl` (124 px) en `--accent` toujours. Pas de gradient. Pas d'ombre. Pas de stroke.
- Suffixe `€` à `28 px` en `--accent` (même couleur, contraste size).
- Suffixe `/an` à `14 px` Inter 500 `--ink-3`.

### 4.7 Chart
- Hauteur max 110 px.
- Path votre = plein `--accent` (opacity 10% en fill, 100% en stroke 1.6 px).
- Path marché = `stroke-dasharray` `--ink-3`.
- Axes = 3 lines (bottom + 2 dashed) `--line`, **pas** de labels Y.
- Légende en dessous : texte mono 11 px + swatch 10×2 px.

## 5. Spécifications écrans (pré-remplissage HTML visible)

### 5.1 Dashboard

- **Eyebrow** : "Janvier — Décembre 2026" (eyebrow xs).
- **H1** : "{Prénom}, vous avez *économisé*" — Fraunces 26 px, mot "économisé" italique vert.
- **Chiffre monumental** : `247 €` Fraunces 88 px. Le seul élément qui occupe la place.
- **Chart sous-jacent** : courbe pleine sur 4 trimestres. Petit point à la fin.
- **2 KPI** : "Factures 12 · +3" et "Hausses 1 · détectée" (rouge).
- **"Dernières factures"** : 3 lignes, `billrow` avec pastille catégorie lettre (`É/F/A`) colorée via accent/danger/gold selon catégorie.

### 5.2 Result

- **Eyebrow** : "EDF — Électricité · Mensuel".
- **Chiffre monumental** : `240 €/an` — Fraunces 124 px sage, suffixe €.
- **Sous-titre** : "Vous payez X. Le prix moyen pour votre profil est Y." (Fraunces 18 px).
- **Compare** : "Vous payez 47,80 €  ⇋  27,80 € Marché".
- **Chart** : vous (avec changement) vs marché (dash). 3 lignes d'axes.
- **Actions** : primary "Générer ma lettre de résiliation" accent + ghost "Voir meilleures offres".
- **Pas** d'autre contenu. Pas de footer info, pas de mention RGPD. Toujours ailleurs.

### 5.3 Scan (futur — caméra custom)

- Plein écran noir.
- ROI cadre en coins arrondis `paper`, 1.5 px.
- Texte centré sous le cadre "Centrez la facture" en Fraunces italic.
- Bouton capture rond, paper, icône quick en accent — pas de gradient.

### 5.4 Empty states

- Logo `FaktLogo` (mascotte vectorielle, `core/widgets/fakt_brand.dart`) 64 px en haut + phrase en Fraunces italic 18 px.
- Action unique en dessous.
- La mascotte est la bienvenue comme accueil chaleureux (hero, empty states, célébrations) — un seul exemplaire par écran, jamais superposée à des données.

## 6. Règles de non-régression

Règles actées par la refonte — ne pas les inverser :

1. **La mascotte est la marque.** `FaktMascot` (CustomPainter vectoriel porté du SVG landing) est le logo officiel : `FaktLogo` la rend, `MascotHero` l'affiche en placement hero (raster `assets/icon/app_icon.png` avec `cacheWidth`). Autorisée : logo, hero, empty states, onboarding, célébrations. Interdite : duplication dans les dashboards denses en données — les chiffres passent en premier.
2. **Émeraude vibrant = conversion.** `#10B981` (dark) / `#0E9F6E` (light) + surfaces teintées vert. Pas de retour au sage `#2F5D3F` ni au néon crypto daté.
3. **Or strictement Premium.** `#EABF52` (dark) / `#B5894A` (light), uniquement via `PremiumBadge` / `PremiumUpsellBanner` et les écrans Premium.
4. **Glass nav obligatoire.** La nav bar pill glassmorphism (4 onglets + Scan central) est le composant signature ; tokens `FaktGlass`. Ne pas la réimplémenter en surface opaque.
5. **Micro-animations seulement.** 120–480 ms, transform/opacity, `RepaintBoundary`, conditionnées par `MediaQuery.disableAnimations`. Pas d'animations longues ou décoratives en boucle.
6. **Plus de gradient derrière les chiffres**. Chiffre = papier.
7. **Plus de bordures ombres sur les cartes**. Bordure 1 px + ombre fine. Pas les deux en compétition.
8. **Pas de motifs techniques** dans les fonds. Juste `var(--noise)` très subtil.
9. **Composants partagés** : `FaktCard` / `FaktButton` v2 / `FaktHeroNumber` / `AppBar` / `PremiumBadge` / `PremiumUpsellBanner` — ré-exportés depuis `core/widgets/fakt_ui.dart`. Marque : `core/widgets/fakt_brand.dart`. Nav : `core/widgets/glass_nav_bar.dart`. Pas de divergence d'API publique.
10. **Thèmes light/dark** : utiliser les tokens (`FaktTheme`, `FaktGlass`). **Aucune** valeur en dur dans les widgets.

## 7. Intégration (appliquée)

La refonte est livrée dans l'app — toute évolution UI doit partir de cet état :

1. **Tokens & theme** : `app_theme.dart` (`FaktTheme` émeraude + or), `tokens.dart` (`FaktGlass`, `FaktMotion`, `FaktRadii`…).
2. **Widgets core** : `FaktCard`, `FaktButton`, `FaktHeroNumber`, `AppBar`, `PremiumBadge`, `PremiumUpsellBanner` (`core/widgets/fakt_ui.dart`).
3. **Marque** : `FaktMascot` / `FaktLogo` / `MascotHero` (`core/widgets/fakt_brand.dart`).
4. **Navigation** : nav bar glass 4 onglets + Scan central (`core/widgets/glass_nav_bar.dart`).

## 8. Annexes

- Maquette HTML historique (concept v1) : `prototype/premium-redesign.html`
- Trajectoire :
  - **v0 (avant)** : néon `#0A1020` + mint `#4ADE80`, mascotte omniprésente, cartes gradient, blocs multiples.
  - **v1 (concept éditorial)** : paper `#F8F6F0` + sage `#2F5D3F`, mascotte bannie.
  - **v2 (actuel)** : émeraude vibrant `#10B981` / `#0E9F6E` + surfaces teintées vert, or strictement Premium (`#EABF52` / `#B5894A`), mascotte = logo officiel (`FaktMascot`), nav bar glassmorphism signature, micro-animations 120–480 ms.
