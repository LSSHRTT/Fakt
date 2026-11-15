# Fakt — direction visuelle v5 « Bordereau »

> Décidée le 2026-09-22 après ce retour : *« j'ai l'impression que ça ressemble à
> toutes les applications déjà existantes »*. Le diagnostic était juste.
> Maquette de référence : `index.html` (à la racine).

## 1. Pourquoi la v4 était générique

La v4 n'était pas mauvaise : elle était **attendue**. Elle empilait les sept
signaux qui font qu'une app ressemble à Revolut, N26, Lydia ou Copilot :

| Signal | Ce que ça raconte |
|---|---|
| Une carte arrondie par information | l'app est un dashboard |
| Ombre douce sous chaque carte | les surfaces flottent |
| Vert émeraude en aplat partout | « fintech », lu mille fois |
| Pill flottante + bouton central surélevé | le code visuel des néobanques |
| Inter pour tout | la police par défaut de la startup |
| Un CTA répété sur chaque écran | on me vend quelque chose |
| Sections sans hiérarchie imprimée | rien ne raconte le produit |

Le produit, lui, n'a rien de banal : **c'est une autopsie de facture**. Le
langage visuel devait venir du document — pas du tableau de bord.

## 2. La direction : un bordereau, pas un dashboard

Fakt est une **ligne de relevé**. Tout l'écran emprunte à l'imprimé de gestion :
en-tête de document, sections numérotées, chiffres à l'encre, conducteurs
pointillés, total au filet, sceau de vérification.

### Les six règles

1. **Pas de cartes.** Des blocs posés sur le papier, délimités par un filet de
   1 px. Aucune ombre douce, aucun dégradé de surface.
2. **Deux écritures.** Serif éditorial (Fraunces) pour le titre de document et
   l'unique chiffre monumental ; **monospace** (JetBrains Mono) pour tout le
   reste — montants, dates, micro-libellés, boutons, onglets.
3. **L'encre d'abord.** Le noir est la couleur dominante. Le vert n'apparaît que
   là où l'argent bouge : le signe €, l'action, une économie. Le bronze est
   réservé à Premium, le rouge aux hausses.
4. **Des sections numérotées** (`01`, `02`, `03`) : la page se lit comme un
   relevé, et la hiérarchie est visible sans cartes.
5. **Un tableau, pas une liste de cartes.** Libellé → conducteurs pointillés →
   montant aligné à droite, chiffres tabulaires.
6. **Géométrie vive.** Rayons 2 à 6 px, boutons rectangles avec ombre dure de
   3 px (un tampon), pas de pilules.

### Mouvement

Le document s'**imprime** : les filets se tracent, les montants montent une fois,
les mesures se remplissent. 160–520 ms, opacité/transformation seulement,
désactivé par « Réduire les animations ». Pas de rebond, pas de boucle.

### Ce qui est interdit désormais

- Une carte arrondie avec ombre floue.
- Une barre de navigation flottante à bouton central surélevé.
- Un titre de section sans numéro.
- Un montant en Inter (les chiffres doivent être en monospace tabulaire).
- Un texte de bouton en casse normale (capitales + interlettrage).
- Un aplat vert décoratif : le vert ne décore pas, il signale l'argent.

## 3. Ce que ça change concrètement

| Écran | Avant (v4) | Maintenant (v5) |
|---|---|---|
| Lancement | splash dégradé + wordmark Inter | couverture à l'encre : en-tête mono, sceau, `FAKT.` en capitales espacées, filet tracé |
| Accueil | salutation + carte héros + barres | `Relevé de tes économies` + chiffre à l'encre + sceau + `01/02/03` + lignes pointillées + total au filet |
| Budget | héros compact + cartes d'alerte | relevé de surveillance : chiffre, alertes en paragraphes à filet coloré, colonnes imprimées |
| Factures | lignes denses | bordereau : en-têtes de mois mono, montants mono, cadenas bronze |
| Réglages | carte membre + tuiles | blocs `01 Abonnement` … `04 Zone sensible`, lignes à filet |
| Navigation | pilule flottante + FAB | bandeau d'action à l'encre + quatre onglets numérotés mono |

## 4. Implémentation

- `core/theme/app_theme.dart` : palette encre/papier, rayons 2–10,
  `context.mono()` et `context.serif()` (les deux écritures),
  `FaktTheme.isDark`, `faktReduceMotion`.
- `core/widgets/glass_pane.dart` : le « bloc imprimé » (filet + fond papier,
  ombre dure optionnelle).
- `core/widgets/fakt_ui.dart` : `FaktScreenHeader` (masthead), `FaktSectionHeader`
  (numéroté), `FaktLine` (conducteurs pointillés), `FaktStamp` (sceau),
  `FaktHeroNumber` (chiffre à l'encre), `FaktButton` (rectangle à ombre dure),
  `PremiumBadge` (bronze mono).
- `core/widgets/fakt_nav_bar.dart` : bandeau d'action + onglets numérotés.
- `core/widgets/fakt_brand.dart` : la marque est un **sceau**, plus une tuile
  d'application.
- `features/boot/presentation/boot_splash.dart` : couverture imprimée.

## 5. Ce qui reste ouvert

- Le papier est blanc froid. Une variante légèrement ivoire (`#FBFAF6`) est
  possible, mais le steering interdit de revenir au beige : à trancher avec le
  positioning marketing.
- Les icônes de la barre pourraient disparaître au profit des seuls numéros
  (`01 ACCUEIL`) pour pousser le côté « formulaire » — à tester en main.
