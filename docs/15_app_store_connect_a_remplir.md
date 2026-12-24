# MyFakt : tout ce qu'il faut remplir dans App Store Connect (déc. 2026)

> Remplace les textes de `07_fiche_app_store_aso.md` et `10_soumission_app_store.md`, qui datent de juin.
> Ils promettaient des choses que l'app ne fait plus (lettres de résiliation, essai de 7 jours, surveillance des prix) et parlaient au « vous » alors que l'app dit « tu ».
> Apple refuse une fiche qui décrit des fonctions absentes (règle 2.3.1).
>
> App : `https://appstoreconnect.apple.com/apps/6785421193` · Bundle ID `com.valentindelaunay.fakt` · iPhone uniquement.

> **État au 24 déc. 2026 : la 1.3.0 est en vente.** Les parties 1 à 5 servent de référence. Pour la mise à jour 1.4.0, il suffit de la liste ci-dessous.

## Mettre la 1.4.0 en ligne

1. [ ] **Tester le dernier build 1.4.0 sur TestFlight** : connexion, scan, import d'un PDF, résultat, écran Premium avec les 2 prix.
2. [ ] App Store Connect → MyFakt → **Distribution** → **+** à côté de « iOS App » → `1.4.0`.
3. [ ] **Nouveautés** : coller le texte de la partie 6.
4. [ ] **Description** : tout remplacer par celle de la partie 6. Celle en ligne est restée l'ancienne et promet des « analyses illimitées », ce qui est faux (100 par mois).
5. [ ] **Texte promotionnel** et **mots-clés** : vérifier qu'ils correspondent à la partie 6.
6. [ ] **Captures 6,3 pouces** : supprimer les 6 en place, ajouter les 7 de `store/screenshots/6.3/`, dans l'ordre.
7. [ ] **Notes pour la review** : coller celles de la partie 7 (les anciennes citent des onglets qui n'existent plus et des analyses illimitées).
8. [ ] **Abonnement mensuel** : description `Surveillance des prix, alertes, 100 analyses/mois`.
9. [ ] **Build** : choisir le **169** (ou un build 1.4.0 plus récent), pas le 166.
10. [ ] **Diffusion** : automatique, pour que « Bonne année » arrive le plus tôt possible. Puis **Ajouter pour vérification** → **Soumettre**.

Ordre conseillé pour une première mise en place : **1 → 2 → 3** d'abord (sinon les abonnements ne marchent pas chez le testeur d'Apple, ce qui donne un refus 2.1), puis le reste.

---

## 1. Contrats, taxes et banque (À FAIRE EN PREMIER)

App Store Connect → **Business** (ou « Accords, taxes et banque »).

- [ ] **Paid Apps Agreement** (accord des apps payantes) : statut **Active**.
- [ ] Compte bancaire renseigné.
- [ ] Formulaires fiscaux remplis (W-8BEN pour un particulier en France).

Sans accord actif, l'App Store ne renvoie aucun abonnement. L'app affiche alors « Offres indisponibles » au testeur, et Apple refuse pour « App Completeness » (2.1). C'est une cause très probable du refus de la 1.0.

---

## 2. Abonnements

App Store Connect → ton app → **Monétisation → Abonnements**.

Groupe d'abonnements : `MyFakt Premium` (nom affiché : `MyFakt Premium`).

| | Mensuel | Annuel |
|---|---|---|
| **Product ID** (doit être identique à l'app) | `myfakt_premium_monthly` | `myfakt_premium_yearly2` |
| Nom de référence | `Premium mensuel` | `Premium annuel` |
| Durée | 1 mois | 1 an |
| Prix (France), réglés dans App Store Connect | 2,99 € | 24,99 € |
| Nom affiché (localisation FR) | `Premium mensuel` | `Premium annuel` |
| Description (localisation FR, ≤ 55) | `Surveillance des prix, alertes, 100 analyses/mois` | `Surveillance et alertes, 2 mois offerts` |

Pour **chacun des deux** :
- [ ] **Offre d'introduction : supprimée** (décision du 9 déc. : pas d'essai gratuit). Sinon la feuille de paiement d'Apple propose encore la semaine gratuite.
- [ ] Disponibilité : tous les pays où l'app est vendue (au moins la France).
- [ ] **Capture pour la review** : une capture du paywall (une vraie capture de l'écran Premium).
- [ ] Note pour la review : `Débloque la surveillance quotidienne des prix (alertes offre moins chère, hausse de prix, fin d'engagement) et 100 analyses par mois (3 en gratuit).`
- [ ] Statut **« Prêt à soumettre »**.

Lors de la soumission de la version (étape 8), **cocher les deux abonnements** dans la section « Achats intégrés et abonnements » de la page de version. Un premier abonnement ne peut être soumis qu'avec une version de l'app.

> Le product ID annuel est bien `myfakt_premium_yearly2` (avec le 2), voir `app/lib/services/billing_service.dart`.

---

## 3. Informations sur l'app (App Information)

| Champ | À coller |
|---|---|
| Nom (≤ 30) | `MyFakt : factures, abonnements` (30) |
| Sous-titre (≤ 30) | `Paie moins : forfait, box, gaz` (30) |
| Catégorie principale | Finance |
| Catégorie secondaire | Utilitaires (à vérifier : la fiche en ligne n'affiche que Finance) |
| Langue principale | Français (France) |
| Droits d'auteur | `2026 Valentin Delaunay` |
| Contenu tiers | Non |
| Politique de confidentialité | `https://www.myfakt.fr/confidentialite` |
| CLUF / EULA | Laisser l'EULA standard d'Apple (le lien vers nos CGU est dans la description) |

### Classification d'âge
Répondre **Non / Aucun** à tout (pas de violence, pas de contenu généré par d'autres utilisateurs, pas de chat, pas de jeux d'argent, pas de contenu médical, pas de navigateur web ouvert). Résultat attendu : **4+**.

### Chiffrement (export compliance)
Déjà déclaré dans le binaire (`ITSAppUsesNonExemptEncryption = false`, posé par `app/tool/prepare_ios.sh`). Si la question apparaît quand même : **Aucun des algorithmes mentionnés / chiffrement standard uniquement**.

---

## 4. Tarifs et disponibilité

- [ ] Prix de l'app : **Gratuit** (0 €).
- [ ] Pays : France (ou plus, mais la fiche n'existe qu'en français).
- [ ] Mac Apple Silicon et Vision Pro : **décocher** (app pensée pour iPhone ; évite qu'Apple la teste sur Mac).

---

## 5. Confidentialité de l'app (App Privacy)

« Collectez-vous des données ? » → **Oui**. Aucune donnée n'est utilisée pour le **suivi** (tracking) : répondre **Non** partout à « utilisée pour vous suivre ».

| Type de donnée (Apple) | Liée à l'identité | Finalité à cocher |
|---|---|---|
| Coordonnées → **Adresse e-mail** | Oui | Fonctionnalités de l'app |
| Localisation → **Localisation approximative** (code postal saisi) | Oui | Fonctionnalités de l'app |
| Contenu utilisateur → **Photos ou vidéos** (photo de facture, supprimée après analyse) | Oui | Fonctionnalités de l'app |
| Infos financières → **Autres infos financières** (fournisseur, montants, conso) | Oui | Fonctionnalités de l'app |
| Achats → **Historique d'achats** (statut Premium vérifié côté serveur) | Oui | Fonctionnalités de l'app |
| Données d'utilisation → **Interaction avec le produit** (mesures d'usage) | **Non** | Analyses |

**Ne pas cocher** « Diagnostics / données de plantage » : l'app n'embarque aucun outil de suivi de plantages (ni Sentry, ni Crashlytics). Les rapports de plantage d'Apple ne comptent pas.

---

## 6. Page de la version 1.4.0 (textes)

> Refaits le 23 déc. 2026 après étude des recherches de l'App Store français (`plan.md`, § 107), adaptés à la 1.4.0 le 24 déc. (§ 113). Nom, sous-titre, mots-clés, description et captures ne se changent qu'avec une nouvelle version. Le texte promotionnel se change à tout moment.

### Texte promotionnel (≤ 170)
```
Nouvelle année, nouveaux prix : prends ta facture en photo et sache si tu paies trop. 3 analyses gratuites chaque mois, sans carte bancaire.
```
(140 caractères)

### Mots-clés (≤ 100, virgules sans espace)
```
comparateur,gestion,suivi,électricité,énergie,mobile,internet,assurance,mutuelle,économie,scan,eau
```
(98 caractères. Les mots du nom et du sous-titre n'y sont pas répétés, Apple les compte déjà. Pas de marque : Apple l'interdit.)

### Description (≤ 4000)
```
Tu paies peut-être trop cher, et tes factures ne te le disent pas. Prends-en une en photo : MyFakt te répond en une phrase, « tu paies trop » ou « tu es bien placé ».

Forfait mobile, box internet, électricité, gaz, assurances, mutuelle, banque, eau : une seule app pour toutes tes factures.

COMMENT ÇA MARCHE
1. Scanne ta facture, ou importe un PDF ou une photo. Plusieurs pages, c'est un seul scan.
2. Fakto lit le montant, ton offre et ta consommation. Une erreur ? Tu corriges.
3. Tu vois ce que tu paies en trop par an, et une seule offre : la moins chère qu'on a relevée à service équivalent.

DES PRIX VÉRIFIÉS
• Forfait mobile, box, gaz : prix relevés chaque jour sur les sites des fournisseurs.
• Électricité : les offres du comparateur officiel du Médiateur national de l'énergie.
• Assurances, mutuelle, banque et eau : ta facture face à une moyenne, comme repère.
• Ton prix est déjà bon ? On te le dit aussi.

TOUT AU MÊME ENDROIT
• Dès l'ouverture : ce que tu peux récupérer, et la facture par laquelle commencer.
• Tes abonnements, ce qu'ils te coûtent et leurs dates à ne pas rater.
• Les factures qui augmentent.
• Pas de facture sous la main ? Réponds à quelques questions et trouve une offre.

TES DONNÉES T'APPARTIENNENT
Tes factures sont chiffrées et cloisonnées sur ton compte. La photo est supprimée après l'analyse. Tes données ne sont jamais vendues et ne servent pas à entraîner des modèles d'IA. Tu peux supprimer une facture ou ton compte à tout moment, directement dans l'app.

GRATUIT OU PREMIUM
• Gratuit : 3 analyses par mois, sans limite de durée et sans carte bancaire.
• MyFakt Premium, le gardien de tes factures : jusqu'à 100 analyses par mois, alerte quand une offre équivalente coûte moins cher (mobile, box, électricité), alerte quand une facture augmente et rappel avant une fin d'engagement. 2,99 € par mois ou 24,99 € par an.
L'abonnement est débité sur ton compte Apple et se renouvelle automatiquement au même prix, sauf annulation au moins 24 heures avant la fin de la période. Tu le gères ou l'annules dans les réglages de ton compte Apple.

Certains liens vers des offres peuvent être des liens partenaires. Ils ne changent jamais le classement.

Conditions d'utilisation : https://www.myfakt.fr/cgu
Confidentialité : https://www.myfakt.fr/confidentialite
```

### Nouveautés de cette version (1.4.0)
```
MyFakt devient plus simple.

• Un accueil allégé : ce que tu peux récupérer, et la facture par laquelle commencer.
• Toutes tes factures au même endroit, avec celles qui peuvent baisser en premier. Tes abonnements et tes échéances sont juste à côté.
• Tu importes un PDF ? Tu vois ta facture avant de lancer l'analyse, et tu choisis les pages en images.
• Plusieurs factures dans un même PDF ? Sépare-les en quelques touches.
• Un fichier trop long ou protégé est signalé tout de suite.
• Masque tes montants dans toute l'app avec l'œil.

Et pour les fêtes, Fakto a sorti son bonnet. Bonne année !
```

### URLs de la version
| Champ | URL |
|---|---|
| URL d'assistance (obligatoire) | `https://www.myfakt.fr/support` |
| URL marketing | `https://www.myfakt.fr/` |

### Captures d'écran
- **Emplacement utilisé par la fiche : iPhone 6,3 pouces (1206×2622)** : les 7 de `store/screenshots/6.3/` (`MyFakt_AppStore_6.3_1.png` à `_7.png`), dans l'ordre. **Supprimer d'abord les 6 en place** : la 4 montre « Mon radar », qui a changé de nom.
- **iPhone 6,9 pouces** (facultatif, 1320×2868) : `store/screenshots/`, mêmes 7 images. Dans l'emplacement 6,3 pouces, Apple les refuse : « les dimensions du fichier ne sont pas valides ».
- Pas d'iPad (app iPhone uniquement).
- Les captures ne doivent montrer que ce que l'app fait vraiment : c'est le cas (vrais écrans, données de démo).

### Build
- [ ] Choisir le **dernier build 1.4.0** (onglet TestFlight → il doit être « Prêt à soumettre »).

---

## 7. Informations pour la review (App Review Information)

**Connexion requise : Oui.**

| Champ | À mettre |
|---|---|
| Nom d'utilisateur | `demo@myfakt.fr` |
| Mot de passe | `246810` |
| Contact (prénom, nom, téléphone, e-mail) | Tes coordonnées (e-mail : `contact@myfakt.fr`) |

Ce compte a un code de connexion fixe (pas besoin de recevoir d'e-mail) et contient déjà 2 factures (EDF et Sosh). Il n'est pas Premium : Apple peut tester l'achat en sandbox. Voir migration `supabase/migrations/0022_demo_review_account.sql`.

**Notes (en anglais, c'est plus sûr pour le testeur) :**
```
Sign-in is passwordless (6-digit code sent by e-mail).
For review, use the demo account:
1. Enter demo@myfakt.fr and tap Continue.
2. Enter the code 246810 (fixed code for this account only, no e-mail needed).
The account already contains 2 analysed bills (Accueil and Factures tabs).
To test a scan, tap Scanner: any photo of a bill or document works (camera, photo library or a PDF from Files). For an imported file, nothing is uploaded until the user taps "Analyser ma facture".
Free plan: 3 analyses per month. Premium (auto-renewable subscription, monthly or yearly) gives up to 100 analyses per month plus price alerts. The paywall opens from Account (round button, top right of Accueil). Restore Purchases is on the paywall.
Account deletion: Account > Supprimer mon compte.
From December 1 to January 6 the app shows a light seasonal decoration (snow, greeting). It is visual only.
The app is in French and available on iPhone only.
```

---

## 8. Après la validation

- [ ] Vérifier sur l'App Store : version 1.4.0, nouvelle description (plus de « illimité »), 7 captures.
- [ ] Publier la page d'assistance du site, qui parle de « Abonnements et échéances » au lieu du Radar.
- [ ] Deux à trois semaines plus tard, comparer les positions de recherche avec celles notées dans `plan.md`, § 107.
