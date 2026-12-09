# MyFakt — Prix et revenus

> Décidé le 2026-09-22. Remplace les prix posés par défaut (4,99 € / 19,99 €) et
> met fin à l'incohérence avec l'ancre Premium de l'Accueil (29 €).

## 1. Le prix retenu

| Offre | Prix | Par mois | Rôle |
|---|---|---|---|
| **Annuel** (principale) | **24,99 € / an** | 2,08 € | l'offre mise en avant, badge « Meilleure offre » |
| Mensuel | **2,99 € / mois** | 2,99 € | tester sans engagement |

- **Pas d'essai gratuit** (décision du 9 déc. 2026) : les 3 scans gratuits par mois
  servent d'essai. Facturation à l'achat, annulation en un geste.
- L'annuel coûte **30 % de moins** que 12 mois au mensuel (35,88 €) : c'est ce
  qui justifie le badge, sans discours culpabilisant.
- Gratuit : **3 scans et 1 lettre par mois**, sans limite de durée
  (`kFreeScansPerMonth` / `kFreeLettersPerMonth`).

### Pourquoi ces chiffres

- Un abonnement de plus dans un budget, c'est un arbitrage difficile : sous
  3 € par mois, la décision de télécharger n'est plus bloquée par le prix.
- L'annuel doit se rembourser avec **la première économie trouvée** : une
  économie de 200 à 400 € par an rend 24,99 € évident. C'est le message du
  paywall (« Premium se rembourse dès ta 1ʳᵉ résiliation »).
- Prix dans la fourchette basse du marché des apps de budget. Il aide la
  conversion mais rapporte peu par abonné : environ **2,08 € brut par mois**,
  soit ~1,77 € net après la commission des stores à 15 %.

### Ce que ça implique

- Environ **565 abonnés annuels** pour 1 000 € bruts par mois (~700 pour
  1 000 € nets). Le revenu passif vient de l'audience, pas du prix.
- Pour tester 29 €/an plus tard, il faudra le mesurer sur un échantillon, pas
  le changer à l'aveugle : un changement de prix touche les abonnés existants
  au renouvellement.

## 2. Ce qui reste à faire côté App Store

- Les prix affichés dans l'app sont des **chaînes** (`paywall_screen.dart`,
  `home_screen.dart`). Les vrais prix vivent dans App Store Connect / Play
  Console : il faut y créer les deux produits et fixer 24,99 € et 2,99 € au
  même palier, sinon l'app affichera un prix qui n'est pas celui débité.
- À terme, lire le prix localisé depuis StoreKit (`Product.price`) plutôt que
  d'écrire « 24,99 € » en dur : la conversion affichée divergera dès qu'Apple
  ajuste un palier ou qu'un utilisateur est hors zone euro.
- Identifiants produits déjà attendus par `store_verify.ts` :
  `myfakt_premium_monthly` / `myfakt_premium_yearly`.

## 3. Le second revenu : l'affiliation

- Le schéma prévoit déjà `providers.affiliate_url` (docs/02, docs/04 §5) : la
  comparaison crée une action « changer » qui pointe vers l'offre.
- **Ce qui manque** : ce sont aujourd'hui des liens vers les sites officiels,
  pas des liens d'affiliation. Obtenir des programmes (énergie, box, mobile,
  assurance) est une démarche commerciale à faire, hors du code.
- Règle produit : afficher **« offre partenaire »** sur chaque lien rémunéré,
  et ne jamais recommander un fournisseur qui n'est pas réellement mieux placé
  pour l'utilisateur. Une commission qui fausse la recommandation détruit la
  confiance, qui est le seul actif de l'app.
- Le revenu est **par contrat signé**, pas récurrent : il dépend du trafic
  mensuel, pas d'une base installée.

## 4. Le discours (corrigé le même jour)

« Gratuit » sans nuance est risqué : le plan gratuit est limité à 3 scans par
mois, et une promesse trompeuse gêne la validation App Store. Partout où le
mot apparaissait seul, il est désormais qualifié :

- landing (meta, FAQ JSON-LD, FAQ visible, bloc final, CTA collant) ;
- scripts vidéos, calendrier social, séquence e-mail, kit presse ;
- fiche App Store (docs/07) : bloc « Gratuit et Premium » explicite, comme
  Apple l'attend pour un achat intégré.

## 5. Scénarios de revenu (hypothèses, à mesurer)

| Étape | Utilisateurs actifs | Abonnés Premium (2 %) | Revenu Premium net / mois |
|---|---|---|---|
| Lancement (objectif docs/09) | ~1 200 | ~24 | ~40 € |
| Un an | ~10 000 | ~200 | ~350 € |

L'affiliation s'ajoute, et dépend entièrement des accords obtenus. Aucun de ces
chiffres n'est mesuré : ce sont des ordres de grandeur pour piloter, pas des
promesses.
