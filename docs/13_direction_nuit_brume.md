# Fakt — direction visuelle v6 « Nuit / Brume »

> Décidée le 2026-09-22 après ce retour : *« on dirait une application
> écolière »* sur la v5 « Bordereau ». Maquette de référence : `index.html`
> (deux variantes commutables).
> Statut : **direction validée et portée dans l'app** (les deux variantes,
> bascule dans Réglages → Apparence ; Nuit par défaut).

## 1. Pourquoi la v5 faisait « écolier »

La v5 était rigoureuse mais elle empilait les codes du **formulaire administratif** :

| Signal v5 | Ce que ça raconte |
|---|---|
| Monospace partout (montants, boutons, onglets, libellés) | une app d'outil, pas un produit |
| Sections numérotées `01 / 02 / 03` | un devoir à rendre |
| Filets fins gris sur blanc froid | une photocopie |
| Ombres dures de 3 px, angles 2–6 px | un tampon encreur |
| Sceau circulaire en pointillés | un cachet de mairie |
| Micro-libellés en capitales de 8,5 px | une notice |

Ce n'était pas un problème de goût : c'était un **vocabulaire de document
imprimé** appliqué à une interface tactile. Le bon langage est celui d'un
produit logiciel contemporain — profondeur, couleur, hiérarchie typographique —
avec une seule chose empruntée au document : la précision des chiffres.

## 2. Les règles v6

1. **Une seule écriture d'interface** : Inter. Le monospace disparaît de l'UI ;
   il ne reste que les chiffres tabulaires (`tabular-nums`).
2. **Le serif est un accent, pas une police** : Fraunces 300 sert uniquement au
   chiffre monumental (un par écran). Partout ailleurs, Inter.
3. **Un seul accent lumineux** (émeraude) réservé à l'argent qui bouge et aux
   actions. Le bronze/ambre reste à Premium, le rouge aux hausses.
4. **Profondeur douce** : surfaces translucides ou pleines, rayons 22 px,
   ombres larges à faible opacité, halo radial derrière le chiffre. Jamais
   d'ombre dure, jamais d'angle vif.
5. **Hiérarchie par l'espace et la taille**, pas par les filets ni les numéros.
6. **Navigation contemporaine** : dock flottant en verre dépoli, quatre
   destinations, action de scan en pastille flottante — pas de barre opaque.
7. **Mouvement utile** : révélation en cascade (14 px, 500 ms), tracé de la
   courbe, montée des chiffres, remplissage des mesures. Rien en boucle.

## 3. Les deux variantes

Même structure, même typographie, même géométrie : seule la lumière change.
La bascule est en haut de la maquette (et dans Réglages → Thème sombre).

| | **Nuit** (proposée par défaut) | **Brume** |
|---|---|---|
| Fond | `#070C0A` avec halo émeraude | `#F5F7F5` très légèrement vert |
| Surfaces | verre `rgba(255,255,255,.045)` | blanc pur, ombre large |
| Texte | `#F1F7F3` / `#A9BAB2` | `#0B1512` / `#4E605A` |
| Accent | `#3FE0A0` (menthe) | `#0E8A63` (émeraude profond) |
| Effet | produit nocturne, premium, mémorable | produit clair, calme, très lisible |
| Risque | moins consensuel en capture App Store | plus proche du clair standard |

## 4. Ce qui change concrètement

| Élément | v5 | v6 |
|---|---|---|
| Chiffre principal | serif 66–78 à l'encre, sceau à côté | serif 92, halo, pastille de tendance `+34 € / mois` |
| Sections | `01 · TOTAL DES ÉCONOMIES` | `Économies réalisées` + espace |
| Lignes de dépense | conducteurs pointillés, mesure au trait | tuile d'icône, nom + note, montant, barre dégradée |
| Boutons | rectangle, caps mono, ombre dure | pilule 22 px, dégradé, ombre colorée douce |
| Navigation | bandeau encre + 4 onglets mono | dock verre + FAB scan, icônes 21 px |
| Lancement | couverture imprimée en négatif | halo menthe, tuile dégradée, wordmark serré |
| Preuve de confiance | sceau « vérifié » en pointillés | pastille de tendance + phrase courte |

## 4 bis. v6.2 — typographie, palette et détail

Troisième retour : *« va plus loin, meilleure police, plus de détail, plus de
jeux de couleurs »*. Trois ajouts structurants.

### Typographie

Quatrième retour : *« la typographie ne va pas avec la direction artistique
moderne »*. Juste — le duo Instrument Serif + Space Grotesk était un collage :
un serif de magazine contre un grotesque d'atelier, deux voix qui s'annulent.

**Décision : une seule famille, Manrope (200 → 800), et tout le contraste dans
la graisse et l'interlettrage.** Aucun serif.

| Rôle | Graisse | Réglage |
|---|---|---|
| Chiffre monumental | **200** | 94 px, interlettrage `-0.055em`, `tabular-nums`, dégradé de texte |
| Nom du compte, titres de feuille | 600 | `-0.035em` |
| Titres de carte / alertes | 600 | `-0.02em` |
| Corps | 400–500 | normal |
| Micro-libellés, puces | 500–600 | capitales, `+0.06em` |

Pourquoi pas de serif : dans un produit financier contemporain, un serif signe
un parti éditorial (magazine). Posé sur du verre, des dégradés et des tuiles
colorées, il détonne. La modernité d'une interface vient du **contraste de
graisse extrême** (200 pour le chiffre, 600–700 pour le reste), d'un
**interlettrage négatif** maîtrisé, et d'une famille géométrique aux chiffres
soignés — pas d'un changement de famille.

Manrope est retenue pour trois raisons : ses chiffres (parfaitement tabulaires
et un peu plus larges que ceux d'Inter), ses terminaisons légèrement adoucies
qui empêchent le côté « technique », et sa plage 200–800 qui permet tout le
système sans seconde police.

Le chiffre principal est en **dégradé de texte** (blanc → menthe → teal), signe
€ en menthe à 300, remonté à hauteur de capitale.

### Palette (7 teintes)

| Teinte | Rôle | Nuit | Brume |
|---|---|---|---|
| mint | économie, action, série | `#3BE8A8` | `#0B7A57` |
| teal | assurance, secondaire | `#17B9A8` | `#0E8C7A` |
| lime | télécom, vitalité | `#C2E86B` | `#62803A` |
| sky | internet, information | `#79C4F2` | `#2A6E9E` |
| plum | banque, apparence | `#C6A8F0` | `#6A4E9E` |
| amber | Premium, échéance | `#F3C983` | `#A9762A` |
| coral | hausse, destruction | `#FF8B72` | `#B4462F` |

Règle : une teinte = une famille de données. Chaque catégorie garde la même
teinte partout (tuile, barre, donut, puce de facture). Trois nappes floutées
(mint, teal, ambre) donnent la profondeur du fond, jamais derrière un chiffre.

### Détail ajouté

- **Accueil** : segmentation 6 / 12 / tout, deux pastilles de tendance, une
  puce « 3 hausses évit��es », trois repères avec sparkline intégré, courbe à
  double série (toi vs marché) avec point final et bulle de valeur, anneau de
  répartition (donut) + légende en pourcentage, lignes de dépense avec tuile
  colorée, mesure et delta, ancre Premium à liseré dégradé avec liste de
  bénéfices et prix.
- **Budget** : jauge de potentiel confirmé, filtres avec compteurs, alertes
  étiquetées (Hausse / Économie / Échéance) avec pastille colorée et actions
  en pilules, seconde courbe en ambre→corail (ta facture vs meilleure offre).
- **Factures** : trois indicateurs de synthèse (pièces, total TTC, moyenne),
  total par mois, puces de catégorie sur chaque ligne.
- **Réglages** : avatar à anneau conique, nom en serif, jauge de quota,
  tuiles colorées par action, interrupteur dégradé.
- **Lancement** : trois orbes colorés, tuile dégradée, point de marque en
  dégradé, barre de progression lumineuse.
- **Scan** : pastille flottante avec anneau pulsé, feuille à angle 32 et titre
  en serif italique.

## 5. Décision prise et portage

**Les deux variantes sont retenues** : Nuit et Brume cohabitent, la bascule est
dans Réglages → Apparence (`ThemeController`), Nuit est la direction par défaut.
Le choix est persisté ; le mode « Système » reste offert.

Porté dans `flutter/` (voir plan.md §35) :

1. `core/theme/tokens.dart` — rayons 14/20/26, mouvements 160–380 ms, échelle
   typographique mono-famille.
2. `core/theme/app_theme.dart` — `FaktTheme.dark` / `FaktTheme.light`, les sept
   teintes, `context.mono` en chiffres tabulaires, `context.serif` en Manrope 200.
3. `core/widgets/fakt_ui.dart` — `FaktMoney`, `FaktMoneyHero` (rouleau de
   chiffres), `FaktChip`, `FaktRepTile`, `FaktCard` en verre ; plus de sceau ni de
   section numérotée.
4. `core/widgets/fakt_nav_bar.dart` — dock flottant + pastille de scan.
5. `core/widgets/provider_logo.dart` — marques fournisseurs (`assets/logos/`).
6. L'Accueil, les en-têtes des trois autres onglets et le lancement, dans la
   même passe.

La v5 « Bordereau » n'existe plus dans l'app : elle reste documentée dans
`docs/12_direction_bordereau.md` comme direction écartée.



## 4 ter. v6.4 — comment un montant se lit

Un montant ne s'écrit pas, il se **compose**. Quatre niveaux, dans cet ordre de
lecture :

| Niveau | Style | Rôle |
|---|---|---|
| signe | 700, menthe ou corail | le sens avant le chiffre (`+`, `−`) |
| entier | 700, `-0.045em` | l'information |
| centimes | 500, `0.68em`, `--text-3` | la précision, présente mais en retrait |
| unité `€` | 600, `0.72em`, `--text-3` | le contexte, jamais au même poids |

Et pour les deux seuls montants monuments de l'app (Accueil, Budget) : un
**rouleau de chiffres**. Chaque chiffre est une colonne 0→9 qui roule jusqu'à
sa valeur à l'entrée sur l'onglet (950 ms + 170 ms par rang, courbe
`cubic-bezier(.16,.84,.24,1)`). Les centimes et la pastille € sont posés à
côté, hors du rouleau : un rouleau de centimes serait du bruit.

C'est la même leçon que la typographie : pas de nouvelle police, pas d'effet
gratuit — de la hiérarchie. Le chiffre qui compte est gros, léger et roulant ;
le détail est petit, gris et immobile.

### Logos fournisseurs

Les sept familles de dépense portent désormais la marque réelle du fournisseur
(EDF, Free, Sosh, MAIF, Veolia, BNP Paribas, Harmonie Mutuelle, Orange, Engie,
TotalEnergies) dans une tuile blanche, avec la pastille de catégorie colorée en
coin — la couleur reste le code de la donnée, le logo celui de la source.

Ces fichiers (`logos/`, service de favicons Google, 16–128 px) suffisent pour
une maquette, pas pour une sortie. Avant publication : demander les SVG
officiels aux chartes de marque, vérifier les règles d'usage de chacune
(notamment EDF et TotalEnergies, strictes sur la couleur et l'isolement) et les
poser dans `flutter/assets/logos/` via `pubspec.yaml`.
