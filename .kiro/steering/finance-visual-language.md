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
- palette sombre menthe/cyan, or réservé à Premium, rouge réservé aux hausses.

## Motifs à éviter

Ne pas utiliser d’orbites, étoiles, constellations, radars circulaires, réseaux de nœuds libres, trajectoires spatiales ou lignes diagonales décoratives. Les halos restent possibles uniquement comme profondeur lumineuse secondaire, jamais comme thème spatial.

## Mouvement et accessibilité

Les animations doivent expliquer une donnée ou révéler une hiérarchie : construction d’une courbe, remplissage d’un budget, progression d’étapes. Elles restent courtes, sans boucle décorative permanente, respectent `disableAnimations` et sont isolées avec `RepaintBoundary` lorsque nécessaire.

## Honnêteté des données

Les graphiques décoratifs ne doivent pas être présentés comme des données réelles. Les montants, pourcentages et comparaisons visibles par l’utilisateur proviennent exclusivement des données métier. Les motifs de fond abstraits restent suffisamment discrets pour ne pas être interprétés comme une mesure.