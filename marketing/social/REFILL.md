> ⛔ **Remplissage automatique ARRÊTÉ le 9 déc.** : ne rien ajouter dans Buffer sans demande explicite de Valentin. Ne jamais réutiliser les vidéos H* (accroche + mêmes slides T2–T5) : jugées doublons et moches.

> 🎬 **Style vidéo imposé** (outil : **HyperFrames**, skills dans `.claude/skills/hyperframes*` et `media-use`, CLI `npx hyperframes`) : toujours des vidéos animées image par image comme `make_motion.js` (textes qui arrivent, cartes, téléphone, Fakto, flash final), avec la musique originale de `make_music.py` calée sur les animations. Plus jamais de diaporama d'images fixes. Verdict de Valentin (9 déc.) : la version HyperFrames est meilleure, mais soigner le **centrage** (tout était calé à gauche dans la zone sûre).

# Remplissage quotidien de Buffer (Instagram + TikTok)

Objectif : **10 publications programmées en permanence** sur chaque compte Buffer
(offre gratuite = 10 max par compte). Lancé chaque soir par une tâche programmée.

## Comptes Buffer
- Organisation : « My organization » (`6b19bdc65307c68e7137f7ca`), fuseau Europe/Paris.
- Instagram `faktinapp` (business) : `6b19bf3b5ead0a865d74294e`
- TikTok `faktinapp` : `6b19c0385ead0a865d743191`

## Déroulé
1. `list_posts` (status scheduled) → compter par compte. Places libres = 10 − programmées.
   Lister aussi les posts `sent` récents pour ne pas répéter une accroche déjà publiée.
2. Pour chaque place libre, créer un **nouveau** contenu (jamais deux fois la même accroche) :
   - TikTok : vidéo 9:16. Ajouter une accroche dans `marketing/tiktok/make_hooks.js`
     (liste `hooks`, nom `H<n>_<sujet>`), puis `node marketing/tiktok/make_hooks.js`
     (depuis la racine, `TMPDIR` = dossier temporaire). Vidéo : `marketing/tiktok/visuels/VIDEO_<nom>.mp4`.
   - Instagram : alterner Reel (mêmes vidéos, autre légende), post 4:5 ou carrousel
     (ajouter un visuel dans `marketing/instagram/make_posts.js` si besoin) et story 9:16.
   - Vérifier chaque visuel en le regardant (planche contact) avant envoi.
3. `upload_asset` (fichier : nom + taille exacte, puis `curl -X PUT --data-binary`), attendre `ready`.
4. `create_post` `mode: customScheduled`, `schedulingType: automatic` :
   - TikTok : 1 par jour à 19 h, à la suite du dernier créneau programmé ; `isBrandOrganic: true`.
   - Instagram : 1 par jour, alterner 12 h 30 et 18 h 30 ; stories à 19 h.
5. Committer les nouveaux visuels/scripts, mettre à jour `plan.md`, pousser sur la branche de travail puis `main`.

## Règles de marque (obligatoires)
- Aucun chiffre inventé. Seuls chiffres autorisés : ceux des captures App Store ou des sources officielles.
- Toujours « 20 secondes ». Jamais de lettre de résiliation (fonction absente).
- Confidentialité : « jamais vendues, jamais utilisées pour entraîner une IA, supprimables en un geste ».
- Pas de dénigrement nommé d'un fournisseur.
- **Sortie App Store** : si `landing/index.html` contient encore `__APPSTORE_URL__`, l'app n'est pas
  sortie → écrire « Bientôt sur l'App Store », jamais « Gratuit sur iPhone / disponible ».
- Pas de musique dans les vidéos (le son tendance s'ajoute dans l'app TikTok).

## Banque de sujets (piocher, varier)
forfait mobile · box internet · électricité · gaz · eau · assurance auto · assurance habitation ·
mutuelle · « j'ai créé une app » (créateur) · Fakto et ses humeurs · série mensuelle (1 scan par mois) ·
import PDF depuis Fichiers · sources officielles (CRE, INSEE, SISPEA) · confidentialité ·
rituel du mois · « POV : tu ouvres ta facture » · avant/après (sans montant inventé) · quiz « vrai ou faux » ·
astuces budget de fin d'année · rentrée/janvier = renégocier ses contrats.
