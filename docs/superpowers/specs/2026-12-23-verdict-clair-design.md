# Verdict clair après chaque scan : conception

Validé par Valentin le 23 décembre 2026 (« Lancer avec moyennes »), sur diagnostic et 4 maquettes.

## Pourquoi

Valentin trouve que l'app est « encore super flou sur les résultats ». Mesure : 22 factures d'exemple
passées dans le vrai moteur, **7 seulement** donnent une réponse chiffrée. Les autres finissent sur un
message à copier ou une impasse. On veut qu'après chaque scan, la personne sache en une phrase si elle
paie trop, de combien, et quoi faire.

## Ce qu'on construit

1. **Un verdict en une phrase.** « Tu paies trop » (gros montant de trop par an) ou « Bien placé » (moins de
   3 € d'écart par mois). Une échelle montre la place de la facture entre le moins cher et le plus cher.
   Une seule offre, toujours, même quand on est bien placé (bouton discret).
2. **Une question à la place d'une impasse.** Une réponse au doigt, le résultat se recalcule aussitôt.
3. **Un scan de plusieurs pages** (12 au plus, un seul scan décompté), qui montre ce qu'il lit et ce qui
   manque. Une erreur de lecture se corrige. On peut ajouter une page après coup sans nouveau scan décompté.
4. **Le gaz comparé** aux grilles relevées chaque jour.
5. **Engagement en cours** : l'économie possible et la date à partir de laquelle partir.
6. **Des moyennes comme repère** pour les 3 assurances, la banque et l'eau, avec leur source.
7. **Correction TV** : une box vendue avec la TV se compare à des box avec TV (Livebox Classic : 180 €, pas 228 €).

### Non-objectifs
Pas de recherche internet à chaque scan, pas de liste d'offres, pas de nouvelle catégorie, pas de changement du
quota (3 gratuits, 100 Premium), pas de nouvelle alerte Premium.

### Ce qui serait un échec, même si ça marche
- Une économie annoncée qui n'existe pas. Dans le doute, on demande ou on le dit.
- Une moyenne présentée ou comptée comme une économie.
- L'app 1.2.1 déjà en vente qui affiche autre chose qu'aujourd'hui, hors deux corrections : TV des box et offres réservées (voiture électrique, solaire, forfait lié à une box).

## Approches

| | Approche | Verdict |
|---|---|---|
| A | Réécrire seulement les textes de l'écran | Rapide, mais les 15 impasses restent. Écartée. |
| B | **Nouveau verdict calculé par le serveur, questions et corrections dans l'app** | Retenue. Une seule source de calcul, testée sans téléphone, et l'ancienne app continue de marcher. |
| C | Recherche internet en direct à chaque scan | Plus lente, moins fiable que nos relevés quotidiens, coûteuse. Écartée. |

## Règles de calcul

- **Coût actuel** : mobile et box, prix mensuel net × 12. Énergie, total TTC ramené à 12 mois. Si la consommation
  annuelle est écrite ou donnée, on garde l'abonnement tel quel et on ne projette que les kWh.
- **Facture trop légère** : une facture de moins de 300 jours qui compte moins des deux tiers des kWh attendus pour sa durée
  (gaz en été, chauffage électrique) ne donne aucun prix. Quelques euros d'écart y deviendraient des centaines sur l'année.
  L'app demande une facture d'hiver ou celle qui fait le bilan de l'année.
- **Garde-fous** : un prix du kWh loin du tarif de référence, ou une année plus petite que la facture, se vérifie avant le calcul.
  « Du 1er au 30 juin » compte 30 jours. Plus de 13 mois : la durée est redemandée.
- **« C'est bon »** ne change jamais une valeur affichée. Seul un prix tapé est pris tel quel, sans redéduire les remises.
- **Remise temporaire** : on prend le prix remisé (prudent : l'économie n'est jamais gonflée) et on prévient que le prix remontera.
- **Meilleure offre** : même règles d'équivalence qu'aujourd'hui (Go au moins égaux, même technologie, débit s'il est
  écrit, même puissance et option), plus la TV. Frais de mise en service et promo comptés sur 12 mois.
- **Le plus cher** : parmi les offres équivalentes, hors offres spéciales (voiture électrique, panneaux solaires…).
- **Bien placé** : écart de moins de 36 € par an. Cet écart n'est pas compté dans « À récupérer ».
- **Gaz** : le chauffage se concentre l'hiver, donc une facture de moins de 300 jours n'est jamais multipliée. On utilise la
  consommation annuelle écrite, sinon on demande l'usage (cuisson, appartement, maison : 2 000, 10 000, 17 000 kWh, comme « Trouver une offre »).
  Un usage choisi au doigt donne un résultat, jamais compté dans « À récupérer ».
- **Engagé** : le calcul se fait quand même. L'économie est montrée avec sa date, jamais comptée avant.
- **Moyennes** : « Au-dessus », « Dans » ou « En dessous de la moyenne », avec la même tolérance de 3 € par mois. Jamais
  dans « À récupérer », jamais partageables. Eau : prix au m³ du département, à volume égal. Mutuelle : par personne couverte.

## Questions et sorties

| Il manque | Ce que l'app propose |
|---|---|
| Technologie de la box | Fibre, ADSL, 4G ou 5G, je ne sais pas (toutes comparées, fibre à vérifier, économie non comptée) |
| TV de la box, si ni la facture ni notre catalogue ne le disent | Je garde la TV, je m'en passe |
| Go du forfait, personnes couvertes | Comme aujourd'hui |
| Puissance, option électrique | Ajouter une page, choisir, je ne sais pas (6 kVA, Base, annoncé comme tel) |
| Consommation | Ajouter une page, saisir les kWh, ou l'usage pour le gaz |
| Prix ou total | Ajouter une page, saisir le montant |
| Frais bancaires sans période | Sur un an, sur un mois |
| Box et mobile sur la même facture | Choisir la ligne de la box ou saisir son prix. Avec une remise : saisir le prix, remises déduites |
| Montant lu avec un doute, pages qui se contredisent | Vérifier et confirmer ce qui a été lu |
| Électricité et gaz ensemble | Comparer l'une ou l'autre avec « Trouver une offre » |
| Échéancier sans total | Dit clairement qu'il faut la facture, et propose de l'ajouter : elle prend alors sa place |
| Facture trop légère pour l'année | Dit pourquoi, et laquelle scanner |

## Où vont les données

- `compare-bill` reçoit `v: 2` de la nouvelle app et renvoie en plus un objet `verdict`. Sans `v`, réponse et
  enregistrements d'aujourd'hui.
- Corrections d'un champ existant (prix, total, dates, kWh, Go, option…) : dans la colonne de la facture, pour que l'accueil et le Radar suivent.
  Le reste (technologie, TV, puissance, kWh par an, champs confirmés) : une colonne `bills.user_facts` (migration 0046).
- La lecture demande trois choses de plus à l'IA : technologie, TV comprise, consommation annuelle écrite.
- Ajouter une page : `extract-bill` relit seulement la nouvelle page et la fusionne avec la lecture gardée. 3 ajouts au plus par
  facture, 12 pages en tout. Une page d'une autre facture est refusée. Les photos restent supprimées après lecture.
- Les alertes Premium « offre moins chère » suivent les mêmes réponses (technologie, TV, puissance).

## Vérification

- Le banc de 22 factures repasse : chacune doit donner un chiffre ou une question qui y mène, ou une sortie claire.
- Tests serveur et app, écrans vérifiés sur un petit iPhone (375 × 667, texte agrandi) et comparés aux maquettes.
- Ordre de mise en ligne : serveur d'abord, app ensuite. Rien ne part sans l'accord de Valentin.
