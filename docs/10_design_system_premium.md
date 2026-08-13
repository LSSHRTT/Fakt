# Fakt — Design system premium (concept v1)

> **Statut** : concept à valider. Maquette HTML interactive : `prototype/premium-redesign.html`.
> **Auteur** : senior PM/designer (self). Cible : remplacer l'actuel `app_theme.dart` + refonte `refactor/visual-green-redesign` si validé.

## 1. Positionnement (la décision la plus importante)

**Fintech néon dark** (`#0A1020` + mint néon `#4ADE80`) est daté. Ça dit "app crypto 2021", pas "conseiller financier français 2026".

**Direction retenue** : *éditorial financier calme*.

- Comme lire un magazine finance sérieux (The Economist / Feuillet) sur téléphone.
- Sage green (`#2F5D3F`), papier warm (`#F8F6F0`), or premium (`#B5894A`), encre profonde `#1A1E1F`.
- Un seul élément monumental par écran — pas de "bloc de cartes".
- Nombres parlent en premier : display serif, taille chirurgicale.

Inspiration produits : *Linear*, *Reflect*, *Arc*, *Things 3*, *Stripe apps*, *Apple Numbers iOS*.

## 2. Philosophie produit (à graver)

1. **Hiérarchie radicale** : chaque écran a UN héro. Tout le reste est silence.
2. **Typographie éditoriale** : serif display pour les nombres/dates montants, grotesk pour l'UI.
3. **Espaces généreux** : minimum 24 px de marge latérale, 32 px entre sections. Mieux vaut un écran vide qu'un écran chargé.
4. **Honnêteté spatiale** : aucune décoration derrière un chiffre (pas de gradient/illustration). Chiffre = sacré.
5. **Mouvement utile** : `easeOutExpo` 600–1000 ms. Pas de bounce. Pas de parallax. Pas de confettis gadget.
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
| `--paper` | `#F8F6F0` | `#0F1115` | fond écran |
| `--paper-2` | `#F1EEE5` | `#161A1F` | surface carte |
| `--line` | `#E5E0D3` | `#252A30` | bordures, hairlines |
| `--ink` | `#1A1E1F` | `#ECEAE3` | texte primaire |
| `--ink-2` | `#465059` | `#B2B7BC` | texte secondaire |
| `--ink-3` | `#7E878F` | `#6E757B` | caption, eyebrow |
| `--accent` | `#2F5D3F` | `#6FAF85` | marque, action principale |
| `--accent-2` | `#6FAF85` | `#9DCBA8` | hover, focus |
| `--gold` | `#B5894A` | `#D4A968` | premium, monetization |
| `--gold-2` | `#D4A968` | `#E5C58A` | premium hover |
| `--danger` | `#A8412D` | `#D77060` | hausse de prix, erreurs |
| `--warning` | `#C2873A` | `#D89B5A` | alertes |

Règle : `--accent` est **sage forestier**, pas menthe néon. Plus aucun `#4ADE80` du tout.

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

| token | duración | courbe |
|---|---|---|
| `motion.quick` | 150 ms | `easeOutQuad` |
| `motion.base` | 300 ms | `easeOutCubic` |
| `motion.slow` | 700 ms | `easeOutExpo` (compteur Résultat) |
| `motion.cinematic` | 1100 ms | `easeOutExpo` (confettis sobre) |

Pas de `easeInBack`, pas de bounce.

## 4. Composants

### 4.1 AppBar
- Hauteur : 56 px, padding 24, fond transparent.
- `Brand` à gauche : `Fakt.` (Fraunces 600, 22 px, point en `--accent`).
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
- Flottant bas-centre, pill : `Scan` + icône caméra.
- Bg `--ink`, color `--paper`. Non vert.
- Pas de notch : repose à 22 px du bas + 22 px du bas d'écran. Tab bar à droite (3 items miniatures).

### 4.5 Tab bar
- Repositionné : **pas plein-largeur**, flottant à droite (3 onglets mini `Accueil / Historique / Profil`).
- `paper-2` + bord.
- Item actif : fond `paper` + ombre shadow-1.
- Vrai gain : libère l'écran, supprime le centre pour le FAB.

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

- Logo `Fakt.` 64 px en haut + phrase en Fraunces italic 18 px `paper-2`.
- Action unique en dessous.
- **Pas** d'illustration mascotte sur les empty states critiques (résultat, scan). Vraie émotion vient de la sobriété.

## 6. Règles de non-régression

À intégrer après validation de la maquette :

1. **Plus de mascotte au cœur des flux**. Garder la mascotte pour l'onboarding (1 fois) et les célébrations (1 fois). Pas dans le Dashboard.
2. **Plus de gradient derrière les chiffres**. Chiffre = papier.
3. **Plus de bordures ombres sur les cartes**. Bordure 1 px + ombre fine. Pas les deux en compétition.
4. **Pas de motifs techniques** dans les fonds. Juste `var(--noise)` très subtil.
5. **Composants partagés** : `FaktCard` / `FaktButton` v2 / `FaktHeroNumber` / `AppBar` — ré-exportés depuis `core/widgets/fakt_ui.dart` v2. Pas de divergence d'API publique.
6. **Thèmes light/dark** : utiliser CSS variables (Flutter : `Color` resolved from theme). **Aucune** valeur en dur dans les widgets.

## 7. Plan d'intégration (post-validation)

| Phase | Quote | Livrables |
|---|---|---|
| **0. Validation spec + HTML** | 0,5 j | Présent doc + maquette. Recueil retours. |
| **1. Tokens & theme** | 0,5 j | `app_theme.dart` v2 (AppColors v2, TextTheme v2, Radii/Shadows). |
| **2. Widgets core** | 1 j | `FaktCard` v2, `FaktButton` v2, `FaktHeroNumber`, `AppBar`. |
| **3. Dashboard** | 1 j | Application directe. |
| **4. Result** | 1 j | Application directe (la valeur du produit). |
| **5. Scan + Empty** | 1 j | Last resort. |

Total estimé : **5 jours**. À comparer aux 6+ passes de refonte cosmétique qui n'ont rien changé : ROI évident.

## 8. Annexes

- Maquette HTML : `prototype/premium-redesign.html`
- Avant/après rapide :
  - **Avant** : néon `#0A1020` + mint `#4ADE80`, mascotte omniprésent, cartes gradient, blocs multiples.
  - **Après** : paper `#F8F6F0` + sage `#2F5D3F`, serif display monumental, un élément par écran, données en première ligne.
- Validation ouverte : ouvre `prototype/premium-redesign.html` dans un navigateur, toggle clair/sombre en haut.
