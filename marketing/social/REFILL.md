# Réseaux sociaux MyFakt : stratégie et procédure

> **Stratégie fixée par Valentin le 10 déc. 2026.** TikTok = qualité avant quantité, motion design
> à fond avec HyperFrames. Instagram = **un post chaque jour**, en continu, plus des Reels de temps en temps.
> Pas de tâche automatique (arrêtée le 9 déc.) : le remplissage se fait à la demande de Valentin.
> Plus jamais de vidéo H* (accroche + mêmes images T2–T5) ni de diaporama d'images fixes.
>
> **Règle absolue (Valentin, 15 déc.) : sur TikTok, UNIQUEMENT de la vidéo** (démo de l'app, motion design
> animé, face caméra, avec son). **Jamais d'image fixe ni de carrousel photo sur TikTok.** Instagram : images
> et vidéos acceptées.

## Comptes Buffer
- Organisation : « My organization » (`6b19bdc65307c68e7137f7ca`), fuseau Europe/Paris.
- Instagram `faktinapp` (business) : `6b19bf3b5ead0a865d74294e`
- TikTok `faktinapp` : `6b19c0385ead0a865d743191`
- **Style depuis le 23 déc. (Valentin)** : plus de vidéos que de publications ; pubs en 3D dans l'esprit de « Ça part tout seul » (voir `marketing/pub3d/` et plan.md § 110), en s'inspirant du style sans refaire la même scène. Exigence du 24 déc. : vrai modèle d'iPhone, vrais écrans de l'app, décor détaillé et réaliste (`src/objets.js`, `src/decor_salon.js`).
- LinkedIn n'est pas relié à Buffer : donner les textes à Valentin dans la discussion.
- Facebook, page « MyFakt » (connectée le 23 déc.) : `6b2c3f6201be4a856cd04e6f`. Reprendre ce qui passe sur Instagram ; pas de « lien en bio » : mettre le vrai lien App Store. Vidéo = `type: reel`, image = `type: post`.
- Offre gratuite : 10 publications programmées max par compte.

## 1. TikTok : des vidéos 10 fois meilleures
Outil imposé : **HyperFrames** (skills `.claude/skills/hyperframes*` et `media-use`, CLI
`node .claude/skills/hyperframes/scripts/plugin-cli.mjs <commande>`). Un projet par vidéo :
`marketing/tiktok/hf_<sujet>/`, rendu dans `marketing/tiktok/visuels/`.

### a) Montage des vidéos de Valentin (cas principal)
Valentin envoie ses rushes (lui face caméra, écran du téléphone…). Rushes bruts dans
`marketing/rushes/` (ignoré par git, trop lourd). Montage « hyper clean » :
- **Couper** blancs, hésitations et ratés ; rythme TikTok (plans de 1 à 3 s, relance toutes les 2 à 4 s).
- **Zooms (punch-ins)** sur les phrases fortes, jump cuts propres.
- **Sous-titres mot par mot** (`transcribe`), mot clé en vert `#19FF8C`, dans la zone sûre, jamais sur le visage.
- **Motion design au-dessus de la tête et autour** : cartes de prix, logos des sources (CRE, INSEE,
  SISPEA), écran de l'app qui glisse, Fakto qui réagit, flèches, compteurs, icônes animées (pas d'emoji
  système). Chercher d'abord dans le registre (`catalog`, ~450 blocs).
- **Transitions avec une cause** (iris, objet qui devient le décor, whip), 3 à 5 types par vidéo.
- **Son** : musique du catalogue HeyGen (connexion gratuite `auth login` à faire par Valentin, sinon
  `make_music.py`), bruitages sur les actions visibles, voix toujours audible (musique ~0,14 sous la voix),
  mix vers −14 LUFS.
- Étalonnage via `media-treatment` si l'image est terne.

### b) Vidéos 100 % motion design (sans rushes)
Comme `hf_sources/` (« Comparé à quoi ? ») : accroche lisible dès l'image 0, textes mot par mot,
cartes, téléphone en 3D, Fakto, fin avec logo et « Lien en bio ».

### Règles de qualité
- **Sons (10 déc.)** : musique via **Openverse** (API `https://api.openverse.org/v1/`, licence CC0 de préférence ; CC BY → créditer l'auteur dans la légende) et bruitages via **Earshot** (`earshot make "…"`). Plus de musique synthétisée maison. Crédits et procédure : `marketing/tiktok/sound/SOURCES.md`.
- **Centrage** sur le **vrai milieu de l'écran** : x = 540, bloc de contenu centré vers y = 900–960.
  Ne pas décaler à gauche pour les boutons TikTok (retours de Valentin les 9 et 10 déc. : « pas bien centré »).
  Garder seulement les textes hors du haut (< 288 px) et du très bas (> 1350 px).
- `check` sans erreur, `snapshot` et relecture des images clés avant tout rendu.
- **Aperçu envoyé à Valentin avant programmation.**

## 2. Instagram
- **Un post par jour, en continu**, à 18 h 30, pour relancer la clientèle : posts 4:5 et carrousels
  (`marketing/instagram/make_daily.js`, charte de `make_posts.js`). Sujets variés (banque ci-dessous),
  jamais deux fois la même accroche ni le même visuel. Pas d'emoji dans les visuels (rendu gris).
- **Reels de temps en temps**, montés à partir des vidéos de Valentin (même exigence que TikTok). Une
  vidéo TikTok peut être reprise en Reel avec une autre légende ; jamais deux fois sur le même réseau.
- Stories avec stickers (sondage, compte à rebours, lien) : au téléphone par Valentin.

## Procédure Buffer
1. `list_posts` (scheduled + sent récents) : jours vides, accroches déjà utilisées.
2. Créer le contenu et le vérifier en image (planche contact).
3. `upload_asset` (nom + taille exacte, puis `curl --fail-with-body -X PUT --data-binary @fichier "<url>"`).
4. `create_post` `mode: customScheduled`, `schedulingType: automatic` ; TikTok : `isBrandOrganic: true`.
5. Committer scripts et rendus (pas les rushes), mettre à jour `plan.md`, pousser sur la branche puis `main`.

## Règles de marque (obligatoires)
- Aucun chiffre inventé : seulement captures App Store, vrais scans filmés ou sources officielles.
- Toujours « 20 secondes ». Jamais de lettre de résiliation (fonction absente).
- **Case « contenu IA »** (demande de Valentin, 25 déc. 2026 : ne plus la cocher). Règle retenue après lecture des textes officiels :
  - images et animations de style dessin animé 3D : ne pas cocher, ce n'est pas exigé ; LinkedIn : aucune mention dans le texte ;
  - vidéo avec une **voix fabriquée par IA** : Meta et TikTok exigent la mention pour un son réaliste, et peuvent limiter ou retirer un post non signalé. La garder pour celles-là. Pour s'en passer : voix enregistrée par Valentin, ou vidéo sans voix (musique et sous-titres).
- Confidentialité : « jamais vendues, jamais utilisées pour entraîner une IA, supprimables en un geste ».
- Pas de dénigrement nommé d'un fournisseur. Données personnelles floutées dans les rushes.
- **Sortie App Store (15 déc. 2026)** : MyFakt est disponible. Écrire « Gratuit sur l'App Store · lien en bio ».
  Lien : https://apps.apple.com/fr/app/myfakt-analyse-tes-factures/id6785421193
- Visuels : dessinés par le moteur d'images d'OpenAI (GPT Image, via Treg), choix de Valentin du 15 déc. ;
  annoncer le coût total avant chaque série.

## Banque de sujets (cocher ce qui est déjà publié)
Déjà faits : comment ça marche · trop cher, on te le prouve · sources (comparé à quoi) · données ·
Fakto · 3 factures jamais vérifiées · vrai/faux coupure d'électricité · POV facture illisible ·
détail facture d'électricité · checklist avant janvier · vrai/faux résiliation après 1 an.
À faire : gaz (repère CRE) · eau par département · box : prix après la 1re année (sans chiffre) ·
mutuelle · assurance auto · « j'ai créé une app » (créateur) · coulisses du développement ·
réponses aux commentaires · janvier = renégocier ses contrats · quiz « tu paies combien ? » (sondage).
