---
inclusion: always
---

# Langage visuel financier MyFakt

Toute nouvelle interface MyFakt doit évoquer immédiatement la finance personnelle, les factures et la maîtrise du budget.

## Motifs à privilégier

- grilles comptables horizontales et verticales, structurées et discrètes ;
- courbes d’évolution de dépenses et zones de tendance ;
- histogrammes, barres de budget et comparaisons avant/après ;
- montants, pourcentages, catégories, reçus et documents ;
- progressions segmentées et étapes numérotées ;
- vert émeraude vibrant comme couleur de marque (`#10B981` dark / `#0E9F6E` light, surfaces teintées vert), or réservé exclusivement à Premium (`#EABF52` dark / `#B5894A` light), rouge réservé aux hausses ;
- la mascotte Fakt (`FaktMascot` / `FaktLogo`, `core/widgets/fakt_brand.dart`) comme logo officiel et placements hero (onboarding, empty states, célébrations) — sans jamais encombrer les écrans denses en données ;
- nav bar pill glassmorphism 4 onglets avec bouton Scan central (`core/widgets/glass_nav_bar.dart`, tokens `FaktGlass`) comme composant de navigation signature.

## Motifs à éviter

Ne pas utiliser d’orbites, étoiles, constellations, radars circulaires, réseaux de nœuds libres, trajectoires spatiales ou lignes diagonales décoratives. Les halos restent possibles uniquement comme profondeur lumineuse secondaire, jamais comme thème spatial.

Ne pas revenir à l’ancienne palette sage (`#2F5D3F`) ni au néon crypto daté (`#4ADE80`), ne pas employer l’or hors des éléments Premium, et ne pas remplacer la nav bar glass par une barre opaque.

## Mouvement et accessibilité

Les animations doivent expliquer une donnée ou révéler une hiérarchie : construction d’une courbe, remplissage d’un budget, progression d’étapes. Elles restent courtes (120–480 ms), n’utilisent que transform et opacité, sans boucle décorative permanente, respectent `MediaQuery.disableAnimations` et sont isolées avec `RepaintBoundary` lorsque nécessaire.

## Honnêteté des données

Les graphiques décoratifs ne doivent pas être présentés comme des données réelles. Les montants, pourcentages et comparaisons visibles par l’utilisateur proviennent exclusivement des données métier. Les motifs de fond abstraits restent suffisamment discrets pour ne pas être interprétés comme une mesure.