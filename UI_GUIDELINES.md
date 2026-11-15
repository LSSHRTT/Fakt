# Fakt — système visuel v5 « Bordereau » (2026-09-22)

> Pourquoi cette direction, et pourquoi la v4 était générique :
> `docs/12_direction_bordereau.md`. Historique de l'audit : `docs/11_audit_refonte_visuelle.md`.
> Maquette de référence : `index.html`.
> Code : `core/theme/app_theme.dart`, `core/theme/tokens.dart`,
> `core/widgets/fakt_ui.dart`, `core/widgets/fakt_nav_bar.dart`,
> `core/widgets/fakt_brand.dart`, `features/boot/presentation/boot_splash.dart`.

## 1. L'idée en une phrase

Fakt n'est pas un tableau de bord de plus : c'est **une ligne de relevé**. Tout
écran emprunte à l'imprimé de gestion — filets, monospace, sections numérotées,
montants alignés, sceau de vérification.

## 2. Les six règles

1. **Pas de cartes.** Des blocs posés sur le papier, filet 1 px. Aucune ombre
   douce, aucun dégradé de surface. L'ombre dure (3 px, sans flou) est une
   exception, pas un défaut.
2. **Deux écritures, jamais trois.** Serif (Fraunces) pour le titre de document
   et l'unique chiffre monumental ; monospace (JetBrains Mono, chiffres
   tabulaires) pour les montants, dates, micro-libellés, boutons et onglets.
3. **L'encre d'abord.** Le noir domine. Le vert ne décore pas : il signale
   l'argent qui bouge (signe €, action, économie). Bronze = Premium uniquement.
   Rouge = hausse, erreur, destruction.
4. **Sections numérotées** (`01`, `02`, `03`) : la hiérarchie se lit sans cartes.
5. **Montants en tableau.** Libellé → conducteurs pointillés → montant aligné à
   droite, chiffres tabulaires. Jamais un montant au milieu d'une phrase.
6. **Géométrie vive.** Rayons 2–10 px. Boutons rectangles à ombre dure. Pas de
   pilule, pas de bouton rond, pas de barre flottante.

## 3. Couleurs

| Rôle | Papier | Encre |
|---|---|---|
| `canvas` | `#F7F9F8` | `#06110D` |
| `surface` | `#FFFFFF` | `#10241D` |
| `border` | `#D8E1DC` | `#23443A` |
| `text` | `#0C1714` | `#E9F3EE` |
| `muted` | `#5B6A64` | `#93A79E` |
| `primary` | `#0B7A56` (5.3:1) | `#34D399` |
| `premium` | `#8A6A2F` | `#E3BE6E` |
| `danger` | `#B42318` | `#F27262` |
| `warning` | `#A15C05` | `#E5A93C` |

Interdits : violet, or hors Premium, aplat vert décoratif, retour au sage
`#2F5D3F` ou au néon `#4ADE80`, beige.

## 4. Typographie

- **Serif** — `context.serif(size:, height:)`. Titre de document 27 px (mot
  d'accent en italique vert via `FaktScreenHeader.emphasis`), chiffre
  monumental 66–78 px, poids 400, interlettrage négatif.
- **Mono** — `context.mono(size:, weight:, caps:, color:)`. Micro-libellés 8,5–10
  (capitales, interlettrage `.14`), montants 13–16 (jamais en capitales),
  boutons 11 capitales, onglets 9 capitales.
- **Sans** — Inter reste pour les phrases de contenu (13–16 px).
- Chiffres : toujours `FontFeature.tabularFigures()`.

## 5. Espaces, rayons, filets

- Grille 4 pt : 4 · 8 · 12 · 16 · 20 · 24 · 32 · 48 · 64.
- Marges d'écran : 16 pt (< 390 pt de large), 20 pt au-delà.
- Rayons : 2 · 3 · 4 · 6 (bloc) · 8 (chiffre/bloc large) · 10.
- Filets : 1 px `border` entre lignes, 2 px `text` sous un masthead et au-dessus
  d'un total, 2 px `primary` sur l'onglet actif.
- Zones sûres : tout écran onglet applique la zone haute ; le pied de page est
  opaque et occupe sa propre bande (aucun contenu ne passe dessous).

## 6. Composants

- **`FaktScreenHeader`** — masthead : ligne de référence mono (avec le sceau
  si `brand`), titre serif + mot d'accent italique vert, sous-titre mono
  capitales, filet 2 px. Actions (alertes, partage) sur la ligne de référence.
- **`FaktSectionHeader`** — `01` + titre mono capitales + action à droite, filet.
- **`FaktLine`** — la ligne de facture : libellé, conducteurs pointillés peints,
  montant mono, unité discrète, cadenas bronze si verrouillé, `detail` sous la
  ligne (mesure, action).
- **`FaktHeroNumber`** — chiffre à l'encre, signe € en vert, variante `.count`.
- **`FaktStamp`** — sceau incliné « vérifié » ; un seul par écran.
- **`FaktButton`** — rectangle, libellé mono capitales, ombre dure 3 px.
  Variantes : primaire (vert), premium (bronze), danger, secondaire (contour),
  fantôme.
- **`GlassPane` / `FaktCard`** — bloc imprimé : filet 1 px, fond papier,
  `accent` pour teinter la nature (bronze, vert, rouge).
- **`FaktNavBar`** — bandeau d'action à l'encre (« SCANNER UNE FACTURE ») +
  quatre onglets mono capitales, filet vert sur l'actif. Opaque, jamais flottant.
- **`PremiumBadge`** — bronze, mono capitales, angles vifs.
- **`Pressable`** — enfoncement 0.97 + haptique ; c'est la seule interaction.

## 7. Mouvement

| Geste | Durée |
|---|---|
| Pression | 160 ms |
| Changement d'onglet | 240 ms |
| Entrée d'écran / révélation | 380 ms |
| Chiffres, mesures | 520 ms |
| Lancement | ~1 050 ms, une passe |

`transform`/`opacity` uniquement, `RepaintBoundary`, tout coupé par
`context.faktReduceMotion`. Le document s'imprime : filets qui se tracent,
montants qui montent, mesures qui se remplissent.

## 8. Règles par écran

- **Lancement** — couverture à l'encre : en-tête mono, sceau, `FAKT.` capitales
  espacées, filet tracé, pied de page. Toujours en négatif (continuité native).
- **Accueil** — `Relevé de tes économies` : masthead, `01 Total` (chiffre +
  sceau), repères, `02 Dépenses` (lignes pointillées + total au filet),
  `03 Surveillance` (bloc bronze). Pas de CTA : le scan est dans le pied de page.
- **Budget** — `Relevé de surveillance` : économies estimées, alertes en
  paragraphes à filet coloré, colonnes imprimées pour l'évolution des prix.
- **Factures** — `Bordereau des factures` : recherche + tri, en-têtes de mois
  mono, lignes denses, montants mono, cadenas bronze.
- **Réglages** — `Compte & conditions` : `01 Abonnement`, `02 Données`,
  `03 Préférences`, `04 Zone sensible` (rouge, en bas).

## 9. Textes

Tutoiement, phrases courtes. Les micro-libellés sont en capitales à l'écran
(le texte source reste en casse normale). Exemples :

- Économies vides : « Scan ta première facture pour voir où part ton argent. »
- Partiel : « Chiffres partiels — certaines sources n'ont pas répondu. »
- Erreur : « Impossible de charger ton relevé. Vérifie ta connexion. »

## 10. Non-régression

1. Aucune carte arrondie avec ombre douce.
2. Aucune barre flottante à bouton central ; le pied de page est le bandeau + 4 onglets.
3. Aucun titre de section sans numéro.
4. Aucun montant hors monospace tabulaire.
5. Aucun bouton en casse normale.
6. Aucun dégradé derrière un chiffre, aucun vert décoratif.
7. Aucune couleur hors palette.
8. Toute nouvelle surface se construit avec `GlassPane`/`FaktCard` et `FaktLine`.
