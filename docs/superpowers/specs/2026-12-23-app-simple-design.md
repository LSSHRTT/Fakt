# App simple (1.4.0) — document de conception

Demande de Valentin (23 déc.) : « l'application est pas trop bourrée d'informations ? beaucoup d'utilisateurs se perdent », puis « tu as pas supprimé de chose importante ! ». Maquette corrigée envoyée et acceptée (« Faire les deux »).

## But
À l'ouverture, une personne sait en 3 secondes quoi faire. Rien d'important ne disparaît.

**À ne pas faire :** toucher à l'écran de résultat (déjà clair en 1.3.0), changer les calculs, mettre en ligne sans accord.

## Approches étudiées
1. **Trois entrées, une priorité par écran (choisie).** Accueil, Scanner, Factures ; le compte s'ouvre par le rond. Économies rejoint Factures.
2. Garder 4 onglets et seulement alléger l'accueil : les mêmes factures restent à 3 endroits.
3. Un seul écran, tout en liste : trop long dès 5 factures.

## Écrans
**Accueil**
- Avec économies : « Tu peux récupérer 491 € », par an et par mois, « Estimation sur 5 factures », « Déjà récupéré » s'il y en a, œil pour masquer. Puis « Commence par celle-ci » : la facture qui rapporte le plus, un bouton « Voir l'offre moins chère ».
- Factures sans économie : « Rien de moins cher trouvé », puis la dernière facture à rouvrir.
- Première ouverture : une carte « Combien tu paies en trop ? », un bouton « Scanner ma première facture », les analyses gratuites, « Je n'ai pas de facture sous la main ».
- Une seule ligne d'alerte, seulement si utile : hausse de prix, sinon fin d'engagement dans les 60 jours.
- « Chercher une offre sans facture ».
- Analyses : rappel seulement quand il en reste 1 ou 0 (gratuit) ou 0 (Premium). Au-delà, elles sont dans la feuille de scan.

**Barre** : Accueil · Scanner (bouton avec son nom) · Factures.

**Factures**
- « Abonnements et échéances » (l'ancien Radar, tout son contenu, Fakto compris) et « Déjà récupéré » (détail avant / après) en haut.
- « Peuvent baisser », de la plus grosse économie à la plus petite, avec le total ; puis « Autres factures » (pas « rien de moins cher » : une facture peut attendre une réponse ou être un ancien mois).
- À partir de 8 factures : filtres par type et titres par mois. Glisser pour supprimer, comme avant.

**Scan** : une phrase, « Prendre en photo », Photos, Fichiers, analyses restantes, « Tes données sont protégées ». Conseils photo, import multiple et accord des proches : au premier scan. L'accord des proches reste aussi dans « Tes données sont protégées ».

**Compte** : ouvert par le rond de l'accueil, avec retour. Reçoit la série de mois et les jokers. Se déconnecter ou supprimer le compte ferme l'écran.

## Ce qui disparaît
Cercle et barres par catégorie, bouton « Par mois / Par an » de l'accueil, raccourcis par catégorie, dernières factures en double, mots « Radar » et « pistes ».

## Contrôles
iPhone SE, grand iPhone, texte agrandi ×2, montants masqués, 0 / 1 / 5 / 12 factures, erreur réseau, facture en devise étrangère.
