# Fakt — Système d'interface v3 (audit UI/UX 2026-09-19)

## 1. Audit : problèmes mesurés

- **Contraste WCAG en échec mesuré** (corrigé en `083575f`) : muted clair 2.71:1, muted2 clair 2.51:1, muted2 sombre 2.80:1 → tous relevés ≥ 4.5:1.
- **Texte trop petit** (corrigé en `336aede`) : 40+ occurrences de fontSize 10–13.5 → plancher 14 pt (11 pt réservé aux badges décoratifs).
- **Bouton scan flottant superposé à la nav** (corrigé en `49002b8`) : supprimé.
- **Colonnes fixes** coupant le scroll sur tous les onglets (corrigé §16) : headers en overlay + slivers.
- **Thème sombre par défaut** beige/brun peu lisible (corrigé §18) : clair vert/blanc par défaut.

## 2. Design tokens (implémentés)

### Couleurs — mode clair (par défaut)
- `canvas` #FAF9F6 · `surfaceLow` #F5F0E8 · `surface` #FEFDFB · `border` #E5DFD1
- `text` #2C2418 (14.53:1) · `textSoft` #6B5E4F · `muted`/`muted2` #6F6455 (5.49:1)
- `primary` #087A4C (5.12:1, CTA/scan/tab active) · `onPrimary` #FFFFFF (5.39:1)
- `success` #0A8754 · `warning` #D97706 · `danger` #DC2626 · `premium` #B08D57 (or, accent unique secondaire)

### Couleurs — mode sombre
- `canvas` #16130E · `surface` #241E15 · `text` #F5F0E8 (16.33:1) · `muted2` #94886F (4.73:1)
- `primary` #4CC38A (7.46:1) · `onPrimary` #0E2018

### Typographie
- Titre écran : 22–28 pt w800 · Heading carte : 16–17 pt w700 · **Corps : ≥14 pt** · Métadonnées : 14 pt muted · Badges : 11 pt w800 uppercase, letterSpacing 0.8–1.2
- Chiffres : tabularFigures partout

### Espacement (grille 8 pt — tokens AppSpace)
- xxs 2 · xs 4 · sm 8 · md 12 · lg 16 · xl 24 · xxl 32 · xxxl 48
- Marges écran : 16–20 pt · Gap intra-carte : 4–8 · Séparation entre sections : ≥24 (2× intra)

### Rayons / ombres
- Rayons : xs 4 · sm 6 · md 8 · lg 10 · xl 14 · xxl 18 · pill 999
- Ombres : alpha ≤ 0.08, jamais de glow ni gradient gratuit

### Composants standardisés
- **Carte** : GlassPane, radius lg/xl, padding 16–20, hauteur min 48
- **Bouton primaire** : FilledButton plein largeur, hauteur 48, w700, rayon sm — un seul par écran
- **Bouton plat** : TextButton, hauteur tap ≥44
- **Bannière premium** : style unique (icône or + titre + chevron), or = seul accent secondaire
- **Zone sensible** (Supprimer le compte) : danger, isolée en bas de section, séparée par ≥32 pt

### Safe areas iOS
- Rien sous la barre d'état (SafeArea top), padding bas des listes ≥120 pt pour dégager la nav flottante (déjà appliqué)

## 3. Règles par écran

- **Accueil** : hero économies + CTA unique « Scanner ma facture » (libellé contextuel), bande métrique, dépenses, teaser premium, footer. Un seul CTA visible en permanence.
- **Budget** : hero économies/an + CTA scan si vide, alertes actionnables, repères. Header en overlay.
- **Scan** : hero éditorial + 2 cartes d'action (scanner / importer).
- **Factures** : recherche + tri qui défilent avec la liste (slivers), empty state avec CTA plein largeur.
- **Réglages** : sections séparées ≥24 pt, zone destructive isolée en bas.

## 4. Textes (ton Fakt — tutoiement, concis)

- Empty Budget : « Tes économies apparaîtront ici dès ton premier scan. » + « Scanner ma facture »
- Empty Factures : « Ta première facture atterrit ici. Scanne-la : je te dirai si tu paies trop cher. »
- Messages techniques simplifiés : « source indisponible » → « Certains chiffres sont partiels — réessaie plus tard. »