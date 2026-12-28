# Journal des changements importants — MyFakt

Ce fichier raconte, en langage simple, ce qui a changé et pourquoi. Le plus récent est en haut.
Le détail technique est dans `plan.md` (le numéro de section est indiqué à chaque fois).

*Dernière mise à jour : 29 décembre 2026.*

## Où on en est

| Quoi | État |
|---|---|
| Version en vente sur l'App Store | **1.3.0** (résultats plus clairs), depuis le 24 décembre, en français, avec le nouveau nom et les 6 nouvelles captures |
| Version 1.4.0 (app simplifiée, mode fêtes, « Mes fichiers ») | Build iPhone **169** envoyé sur TestFlight le 24 décembre ; il remplace le 168. À tester, puis à envoyer à Apple. **Pas en ligne** |
| Version 1.2.2 | Sautée : la 1.3.0 contient tout |

## À faire

- [ ] Vérifier dans App Store Connect que « Confidentialité de l'app » est bien rempli : Données d'utilisation → Interaction avec le produit, usage Analyses, **non** liées à l'identité, **non** utilisées pour le suivi.
- [ ] Tester la 1.4.0 sur TestFlight, puis l'envoyer à Apple en suivant la liste « Mettre la 1.4.0 en ligne » de `docs/15_app_store_connect_a_remplir.md`.
- [ ] **Important :** remplacer la description en ligne. C'est encore l'ancienne, avec « analyses illimitées » alors que la limite est de 100 par mois. Même correction pour l'abonnement mensuel.
- [ ] Après la mise en ligne de la 1.4.0 : publier la page d'assistance du site (le Radar s'appelle « Abonnements et échéances »).
- [ ] Avant avril 2027 (à faire par Claude) : passer à Xcode 27 pour fabriquer l'app, sinon Apple refusera les nouvelles versions.
- [ ] Donner les numéros des marques Awin qui acceptent MyFakt, pour activer leurs liens partenaires.

## 29 décembre 2026

### Maquette de l'épisode 3, « La box » (§ 115) — à valider, pas en ligne
- **Quoi :** la box avoue que son petit prix durait 12 mois. C'était écrit… en gris, sur du gris, page 47. Au 13e mois, elle jaillit d'un paquet cadeau avec 10 € de plus.
- **Pourquoi :** c'est une situation que beaucoup de gens connaissent, et l'app montre vraiment le prix d'une offre après la promo.
- **État :** maquette seulement (images fixes, voix d'essai). La vraie vidéo se fera après l'accord de Valentin.

## 28 décembre 2026

### Un titre au début des vidéos des 29 et 30 décembre (§ 115) — programmé
- **Quoi :** « Ton assurance te coince ? » et « Ta mutuelle te colle ? » s'affichent pendant les 2 premières secondes. Les vidéos sont remplacées dans Buffer, sur Instagram, TikTok et Facebook.
- **Pourquoi :** les gens partent dans les premières secondes. Avec le titre, on comprend tout de suite de quoi ça parle.
- **Pas changé :** les textes, les heures et les couvertures.
- **État :** sorties prévues les 29 et 30 décembre à 18 h 30.

### Les calculs lourds vont passer sur Google Colab (plan.md, section 116)
- **Pourquoi :** une vidéo en 3D demande de 1 h 30 à plusieurs heures de calcul dans la session. Google Colab prête des ordinateurs avec une carte graphique, faite pour ça.
- **Quoi :** l'outil officiel de Google est installé et testé, notre fabrique de vidéos sait s'en servir, et la règle est écrite dans `CLAUDE.md`. Un petit plugin est prêt pour les autres projets.
- **Sécurité :** connexion avec le strict minimum de droits (Colab seulement). Version gratuite, aucun achat. Aucun document personnel n'y est envoyé.
- **Reste :** que Valentin connecte son compte Google, puis un premier essai pour mesurer le vrai gain de temps.
- **État :** prêt, pas encore utilisé pour de vrai. Rien ne change pour l'app.

## 27 et 28 décembre 2026

### Les vidéos des 1er et 2 janvier sont programmées (§ 110)
- **Quoi :** « La bonne résolution » sort le vendredi 1er janvier et « Le défi des 10 minutes » le samedi 2 janvier, à 18 h 30 sur Instagram, TikTok et Facebook.
- **Voix :** c'est la voix d'essai, donc la mention « contenu IA » est cochée sur Instagram et TikTok. Si Valentin enregistre la sienne à temps, les vidéos seront remplacées.

### Une nouvelle idée pour les prochaines vidéos : « La vie secrète de tes factures » (§ 115) — 1er épisode programmé
- **Quoi :** une mini-série courte. Dans chaque épisode, une facture vivante avoue ce qu'elle te cache, assise dans une salle d'interrogatoire. MyFakt n'arrive qu'à la fin.
- **Pourquoi :** nos vidéos sont belles, mais les gens partent dans les toutes premières secondes. Le sujet et le début comptent plus que le décor.
- **Prêt :** un épisode pilote de 14 secondes (« Ton forfait avoue tout »), l'affiche de la série, des images clés et le texte des épisodes. Tout est dans `marketing/pub3d/da/DA.md`.
- **Aussi proposé :** un titre court au début des vidéos des 29 et 30 décembre, pour qu'on comprenne le sujet dès la première image.
- **Corrigé avant de montrer :** la première version disait « tu paies 200 Go, tu en utilises 12 ». L'app ne sait pas encore le dire. L'épisode parle maintenant de ce qu'elle fait vraiment : trouver le même forfait moins cher.
- **L'épisode pilote est fini en pleine qualité** (28 décembre au matin).
- **Validé par Valentin le 28 décembre.** Le premier épisode, « Ton forfait avoue tout », est programmé le mardi 5 janvier à 18 h 30 sur Instagram, TikTok et Facebook.
- **Épisode 2, « La hausse de janvier » :** vidéo finie et validée. Programmée le jeudi 7 janvier à 18 h 30 sur Instagram, TikTok et Facebook. Une facture avoue qu'elle a pris 2 € à minuit, pendant la fête. Dans l'app, il suffit de scanner la facture de décembre puis celle de janvier pour voir la hausse.

## 26 décembre 2026

### Les vidéos des 1er et 2 janvier sont calculées en version réaliste (§ 110)
- **Quoi :** « La bonne résolution » et « Le défi des 10 minutes » sont montées avec une voix d'essai et envoyées à Valentin.
- **Corrigé :** dans la vidéo du 2 janvier, le téléphone affichait « Facture de gaz » après chaque scan. Il montre maintenant la facture scannée.
- **Validé :** les images des deux vidéos, par Valentin, le 26 décembre.
- **Reste :** la voix de Valentin, un dernier accord, puis la programmation sur Instagram, TikTok et Facebook.

## 25 décembre 2026

### Vidéos : un rendu beaucoup plus réaliste, et la vraie voix de Valentin (§ 110) — en préparation
- **Quoi :** les mêmes scènes, calculées avec Blender, un logiciel gratuit de film d'animation. Vraie lumière de fenêtre, porcelaine, bois, tissu.
- **Pourquoi :** Valentin veut une grosse amélioration visuelle, pour la vidéo du 1er janvier et les suivantes.
- **À savoir :** c'est gratuit, mais il faut environ 9 heures de calcul par vidéo.
- **Validé par Valentin le 25 décembre**, avec sa vraie voix à la place de la voix IA.
- **26 décembre :** la vidéo du 1er janvier est entièrement recalculée avec ce rendu et montée avec une voix d'essai. Il reste à y mettre la voix de Valentin. Rien n'est programmé.
- **Vidéo du 2 janvier, « Le défi des 10 minutes » :** histoire et maquette animée validées par Valentin le 25 décembre (un jeu télé miniature). Calcul réaliste terminé le 26 décembre. Pas encore publiée.

### Vidéo « La bonne résolution » pour le 1er janvier (§ 110) — première version prête, pas programmée
- **Quoi :** une tirelire cochon rate le sport, le footing et la salade. Il lui reste une résolution facile : scanner une facture.
- **Pourquoi :** commencer l'année avec une histoire drôle, et montrer que scanner une facture prend 20 secondes.
- **Musique :** l'air du French Cancan (1858, libre de droits), rejoué pour la vidéo.
- **Quand :** prévue le vendredi 1er janvier à 18 h 30 sur Instagram, TikTok et Facebook, après l'accord de Valentin.

### Mention « fait par une IA » retirée là où elle n'est pas obligatoire (§ 110) — fait
- **Quoi :** enlevée des 6 posts LinkedIn et des 2 images Instagram à venir. Gardée sur les vidéos dont la voix est fabriquée par une IA.
- **Pourquoi :** Valentin pense qu'elle freine les publications. Mais Instagram et TikTok l'exigent pour une voix réaliste, et peuvent limiter une vidéo non signalée.
- **Pour les prochaines vidéos :** avec la vraie voix de Valentin, plus besoin de cette mention.

### LinkedIn : 6 publications avec Typefully (§ 110) — la première est publiée (25 déc., 17 h 30), les 5 autres sont programmées
- **Quoi :** 2 images et 4 vidéos de la série, avec un texte écrit pour LinkedIn et le lien de l'App Store en premier commentaire.
- **Pourquoi :** la version gratuite de Buffer s'arrête à 3 comptes, déjà pris par Instagram, TikTok et Facebook. Typefully fait la même chose pour LinkedIn, gratuitement (10 publications par mois).
- **Quand :** à 17 h 30, les 25 et 31 décembre, puis les 7 et 14 janvier. À la demande de Valentin, « La promo de la box » (prévue le 21 janvier) a été publiée le 26 décembre au soir, et « Le tiroir aux vieux contrats » (prévu le 28 janvier) sort le 27 décembre.
- **À savoir :** la version gratuite refuse les vidéos de plus de 10 Mo. Elles partent donc en copies plus légères, sans différence visible.
- **À vérifier le 25 décembre au soir :** que le premier commentaire automatique est bien parti.

### Image « À laisser en 2026 » pour le 31 décembre (§ 110) — programmée, pas encore publiée
- **Quoi :** à minuit moins une, trois papiers vexés restent dans le carton « 2026 » : la promo terminée, l'option oubliée et le contrat jamais relu.
- **Pourquoi :** finir l'année avec une idée simple, et une question pour faire réagir : « Et toi, tu laisses quoi en 2026 ? »
- **Quand :** jeudi 31 décembre à 18 h 30, sur Instagram et Facebook.

### Factures d'électricité à plusieurs périodes : fausse économie corrigée (§ 114) — en ligne
- **Le problème :** sur une facture d'un an avec plusieurs lignes de consommation, l'app se trompait dans les kWh et annonçait une économie qui n'existait pas.
- **Pourquoi :** la facture n'écrit pas le total des kWh, et l'IA l'inventait. Elle pouvait aussi confondre « Déjà réglé » et « Total TTC ».
- **La correction :** l'IA recopie les lignes, et c'est le code qui additionne et vérifie avec les autres chiffres de la facture. En cas de doute, l'app demande de taper les kWh : un « C'est bon » ne suffit plus.
- **État :** en ligne depuis le 25 décembre, sans nouveau build iPhone. Relu avec la vraie IA sur des factures inventées : le total et les kWh sont justes.
- **Retouches, en ligne le même jour :** heures pleines et creuses mieux rangées, une question inutile sur les dates en moins, kWh du gaz mieux lus.
- **À savoir :** une facture d'énergie scannée avant le 25 décembre garde son ancienne lecture. Il faut la supprimer et la scanner à nouveau.

## 24 décembre 2026

### Vidéo « Même pas mal ! » sur la mutuelle (§ 110) — programmée, pas encore publiée
- **Quoi :** un ours en peluche a une mutuelle qui colle comme un pansement. Il a peur de l'enlever, et ça ne fait pas mal du tout. 23 secondes.
- **Pourquoi :** après un an, on peut quitter sa mutuelle perso quand on veut et sans frais. Beaucoup de gens l'ignorent.
- **Attention :** la règle ne vaut pas pour la mutuelle obligatoire d'une entreprise, et la vidéo ne promet pas d'économie.
- **Quand :** mercredi 30 décembre à 18 h 30, sur Instagram, TikTok et Facebook.

### Vidéo « Le cadenas déjà ouvert » (§ 110) — programmée, pas encore publiée
- **Quoi :** une voiture et une maison sont enchaînées à leur assurance. Un oiseau tape sur le cadenas : il était déjà ouvert. 23 secondes.
- **Pourquoi :** beaucoup de gens ignorent qu'après un an, ils peuvent quitter leur assurance auto ou habitation quand ils veulent.
- **Attention :** la vidéo ne promet pas d'économie. Pour une assurance, l'app donne seulement un repère.
- **Quand :** mardi 29 décembre à 18 h 30, sur Instagram, TikTok et Facebook.

### Image « 3 lignes à regarder » sur la facture de box (§ 110) — programmée, pas encore publiée
- **Quoi :** le petit personnage de la box montre, loupe à la main, la fin de la promo, la fin d'engagement et les options payantes.
- **Pourquoi :** une publication utile, à garder.
- **Quand :** lundi 28 décembre à 18 h 30, sur Instagram et Facebook.

### Vidéo « Le tiroir aux vieux contrats » (§ 110) — programmée, pas encore publiée
- **Quoi :** une vidéo de 20 secondes. La nuit, de vieux contrats dorment dans un tiroir et se servent dans le portefeuille, jusqu'à ce que la lumière s'allume.
- **Pourquoi :** donner envie de ressortir ses vieilles factures et de les scanner. Aucun fournisseur n'est nommé, et le résultat montré est un exemple.
- **Quand :** dimanche 27 décembre à 18 h 30, sur Instagram, TikTok et Facebook.

### Fiche App Store de la 1.4.0 (§ 113) — prête, pas en ligne
- **Quoi :** 7 captures avec les vrais écrans de la 1.4.0 (dont le nouvel accueil et la page Factures), texte des nouveautés, description et notes pour Apple.
- **Pourquoi :** la 1.3.0 a été validée plus vite que prévu. La 1.4.0 part donc comme une simple mise à jour.
- **Erreur corrigée :** les notes pour Apple parlaient encore d'analyses illimitées et d'onglets supprimés.

### Page « Mes fichiers » refaite (§ 112) — sur TestFlight (1.4.0, build 169), pas en ligne
- **Quoi :** quand tu importes une facture, tu la vois en grand avec son nombre de pages. Les options ne s'affichent que si elles servent, et on choisit les pages sur des images.
- **Pourquoi :** la page était presque vide et ses explications étaient trop longues.
- **Reste à faire :** l'essayer sur un iPhone avec de vrais PDF.

### Mode fêtes dans l'app (§ 111) — sur TestFlight (1.4.0, build 168), pas en ligne
**Pourquoi :** Valentin veut une app aux couleurs des fêtes.
- Neige légère, Fakto en bonnet, « Joyeux Noël » du 24 au 26 décembre, puis « Bonne année » du 1er au 6 janvier.
- Tout s'allume et s'éteint tout seul, du 1er décembre au 6 janvier, chaque année.
- Les utilisateurs ne le verront qu'après une mise à jour validée par Apple, donc pas pour ce Noël.

### Vidéo du 26 décembre « La promo de la box » (§ 110) — programmée
- **Quoi :** une box fait la fête avec son ballon « PROMO ». Douze mois passent, le ballon éclate et le prix grimpe. On scanne alors la facture avec MyFakt.
- **Pourquoi :** suite de la série en 3D, avec un nouveau décor. Musique composée pour la vidéo, aucun opérateur nommé.
- **Quand :** le 26 décembre à 18 h 30 sur Instagram, TikTok et Facebook.

### Pub de Noël et image du 25 décembre refaites (§ 110) — programmées
**Pourquoi :** Valentin a refusé la première version : le téléphone ne ressemblait pas à un iPhone et le décor était pauvre.
- Nouveau décor : un salon de Noël avec une table en bois, du sapin, des bougeoirs et des cadeaux.
- De vrais iPhone en 3D, avec les vrais écrans de l'app.
- Vidéo le 24 décembre à 17 h 30 sur Instagram, Facebook et TikTok. Image le 25 à 10 h sur Instagram et Facebook.

## 23 décembre 2026

### Nouvelle fiche App Store (§ 107) — prête, pas en ligne
**Pourquoi :** trop peu de gens voyaient l'app. Sur l'App Store, ceux qui tapent « facture » cherchent surtout à créer des factures. Les recherches sur les abonnements ont peu de concurrents.
- **Nom :** « MyFakt : factures, abonnements ». **Sous-titre :** « Paie moins : forfait, box, gaz ».
- Nouveaux mots-clés, nouvelle description et 6 captures avec les vrais écrans de la 1.3.0.
- **Erreurs corrigées :** « analyses illimitées » (la limite est de 100 par mois) et l'app annoncée « en anglais ». La langue est corrigée dans le build 166.

### Nouvelle série de pubs en 3D (§ 110) — en préparation
**Pourquoi :** plus rien n'était programmé sur les réseaux, et les vidéos marchent mieux que les images.
- 7 vidéos et 3 publications prévues du 24 décembre au 2 janvier, dans l'esprit de la vidéo « Ça part tout seul », avec une histoire différente à chaque fois.
- Rien n'est programmé : Valentin valide d'abord le style.

### Page Facebook (§ 108) — publiée
**Pourquoi :** la page était vide alors qu'Instagram avait déjà ses publications.
- 10 publications reprises d'Instagram, avec le lien de l'App Store. Elles étaient prévues du 24 au 28 décembre, mais sont toutes parties le 23 au soir.

### App simplifiée, version 1.4.0 (§ 105) — pas en ligne
**Pourquoi :** trop d'informations, des utilisateurs se perdaient.
- **Accueil :** ce que tu peux récupérer, puis une seule facture à traiter en premier.
- **Menu du bas :** 3 entrées au lieu de 5 (Accueil, Scanner, Factures). Le compte s'ouvre avec le rond en haut à droite.
- **Factures** remplace aussi l'onglet Économies. Le Radar s'appelle maintenant « Abonnements et échéances ».
- **Scan :** une phrase et trois boutons. Les conseils s'affichent au premier scan.
- **Retiré :** le grand cercle, les barres par catégorie, le bouton « Par mois / Par an » de l'accueil, les raccourcis par catégorie et les dernières factures en double.

### Résultat clair après chaque scan, version 1.3.0 (§ 103)
**Pourquoi :** sur 22 factures d'exemple, 7 seulement donnaient une réponse claire. Maintenant, 20 donnent un chiffre.
- Un verdict en une phrase : « Tu paies trop » ou « Bien placé ».
- S'il manque une information, l'app pose une question au lieu de s'arrêter.
- On peut scanner plusieurs pages et corriger ce qui a été mal lu.
- Le gaz est comparé aux prix relevés.
- Assurances, banque et eau : une moyenne sert de repère, jamais comptée comme une économie.
- **Erreurs corrigées :** des économies trop élevées (565 € annoncés au lieu de 53 €, par exemple) et des prix du gaz qui n'étaient plus relus depuis le 12 décembre.
- **Corrigé après l'essai réel :** une page 2 avec un autre numéro (client, compteur) ne bloque plus le résultat.

## 22 décembre 2026

### Mesures d'usage (§ 102)
**Pourquoi :** savoir où les gens s'arrêtent dans l'app.
- L'app compte les étapes (ouverture, scan, résultat, abonnement), sans montant, sans contenu de facture et sans lien avec le compte.
- Un bilan est calculé chaque lundi. Il se remplira avec la 1.3.0.

### Version 1.2.1 envoyée à Apple (§ 101)
- Acceptée et mise en vente dans la nuit du 22 au 23 décembre.

## 15 au 18 décembre 2026

- **15 décembre : MyFakt sort sur l'App Store** (§ 96). Le site renvoie vers la fiche.
- **Version 1.1.0 :** Fakto en 3D et archivage des vieux contrats.
- **Versions 1.2.0 et 1.2.1 :** import de plusieurs factures à la fois, factures jusqu'à 12 pages, une seule recommandation.
- **Vidéos :** l'épisode 1 YouTube et 5 clips verticaux sont montés (§ 100).

## 13 et 14 décembre 2026

- **Refus d'Apple corrigé** (§ 89) : l'app plantait à l'ouverture du scanner, car il manquait l'autorisation d'utiliser l'appareil photo.
- **Nouveau Premium, « le gardien de tes factures »** (§ 91 et 92) : alerte quand une offre équivalente coûte moins cher (mobile, box, électricité), quand une facture augmente et avant une fin d'engagement. Prix : 2,99 €/mois ou 24,99 €/an.
- **Notifications, partage du résultat, avis App Store et économies vérifiées** (§ 90).
- **Rafale de 8 notifications corrigée** (§ 95).

## 11 et 12 décembre 2026

- **De vraies offres au lieu d'une simple liste de noms** (§ 76, 77, 80, 85). **Pourquoi :** l'app ne proposait pas le forfait le moins cher.
  - Mobile, box et gaz : prix lus chaque jour sur les sites des fournisseurs.
  - Électricité : comparateur officiel du Médiateur national de l'énergie, vérifié chaque jour et publié environ une fois par semaine.
- **Une seule offre, toujours** (§ 86). Assurances : un seul assureur conseillé par une règle annoncée, sans promettre que c'est le moins cher.
- **Chercher une offre sans facture** (§ 82 et 84).
- **Objectif d'épargne** choisi à l'inscription (§ 79).
- **Liens partenaires Awin** prêts (§ 87). Ils ne changent jamais le classement des offres.

## 9 et 10 décembre 2026

- **Première version envoyée à Apple** (§ 56).
- **Lecture des factures par Groq**, gratuit, avec plusieurs clés de secours (§ 52 et 55).
- **Prix de référence mis à jour tout seuls** : énergie, mobile, box, assurances (§ 57 et 61), eau (§ 64).
- **Limite Premium de 100 analyses par mois**, pour éviter les abus (§ 60).
- **Série mensuelle** et **import depuis Fichiers** (§ 58 et 59).
- **Google Search Console** et liens Instagram et TikTok sur le site (§ 72).

## 8 décembre 2026

- **App réécrite de zéro** (§ 37) avec un nouveau serveur (§ 38).
- **Nouveau style :** aurore boréale et effet verre, avec la mascotte Fakto (§ 39 et 41).
- **Abonnement Premium** ajouté (§ 43).

---

**Comment ce journal est tenu :** chaque changement important y est ajouté avec sa date, sa raison et son état (en ligne ou non). Les petites retouches restent seulement dans `plan.md`.
