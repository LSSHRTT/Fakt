# MyFakt — Google Play : fiche, formulaires et mise en ligne

> Limites Google Play : **Nom 30**, **Description courte 80**, **Description complète 4000**.
> Identifiant (définitif) : **`com.valentindelaunay.fakt`** — le même que l'App ID iOS.
> Compte développeur personnel récent : avant la production, Google exige un **test fermé
> avec au moins 12 testeurs inscrits pendant 14 jours d'affilée**.

---

## 1. Créer l'application (fait le 10 déc. 2026)

| Champ | Valeur |
|---|---|
| Nom | `MyFakt : analyse tes factures` (29) |
| Nom du package | `com.valentindelaunay.fakt` |
| Langue par défaut | Français (France) – fr-FR |
| Appli ou jeu | Appli |
| Sans frais / payant | **Sans frais** (Premium = abonnement intégré) |

## 2. Fiche Play Store (Développer la croissance › Présence sur le Store › Fiche principale)

**Nom** (≤ 30)
```
MyFakt : analyse tes factures
```

**Description courte** (≤ 80)
```
Scanne une facture, compare-la au marché et découvre combien tu peux économiser.
```

**Description complète** (≤ 4000)
```
MyFakt, c'est le « Photomath » de tes factures.

Électricité, gaz, box, mobile, assurances… tes factures sont illisibles et tu ne sais jamais si tu paies le juste prix. MyFakt règle ça en trois étapes : Scan → Analyse → Économie.

COMMENT ÇA MARCHE
1. Scanne ta facture (ou importe une photo).
2. MyFakt lit automatiquement le fournisseur, le montant, ton offre et ta consommation.
3. Tu vois tout de suite combien tu paies, le prix moyen pour un profil comme le tien, et ce que tu pourrais économiser chaque année.

PASSE À L'ACTION
• Les meilleures offres du moment pour ta catégorie.
• Les étapes concrètes pour changer d'offre.
• Toutes tes factures et tes économies au même endroit.

POURQUOI MYFAKT
• Rapide : quelques secondes entre la photo et le résultat.
• Clair : fini le jargon, tu comprends enfin ce que tu paies.
• Honnête : des prix de référence sourcés (CRE, ARCEP…), jamais d'économie inventée.

TES DONNÉES T'APPARTIENNENT
Tes factures sont chiffrées, jamais vendues, et ne servent pas à entraîner des modèles tiers. Tu peux supprimer une facture ou ton compte à tout moment, directement dans l'app.

GRATUIT ET PREMIUM
• Gratuit : 3 analyses par mois, sans limite de durée.
• Premium : analyses illimitées pour 2,99 € par mois ou 24,99 € par an. Sans engagement, annulable à tout moment dans Google Play.

Télécharge MyFakt et reprends le contrôle de tes dépenses.
```

**Visuels**
- Icône 512 × 512 : `store/google_play_icone_512.png`.
- Image de présentation 1024 × 500 : `store/google_play/image_presentation_1024x500.png`.
- Captures téléphone : `store/google_play/capture_1.png` à `capture_5.png`, en 1434 × 2868 (rapport 2,0, le maximum de Google Play). Elles viennent des captures App Store (1320 × 2868, rapport 2,17, trop allongées). Rien n'est coupé : chaque côté est élargi de 57 px en prolongeant la couleur du bord.
- Pour régénérer : `store/google_play/generer_visuels.ps1 -Repo <dossier du dépôt>` (Windows PowerShell).

**Catégorie** : Finance. **E-mail** : contact@myfakt.fr. **Site** : https://myfakt.fr

## 3. Contenu de l'application (Règles › Contenu de l'appli)

| Formulaire | Réponse |
|---|---|
| Règles de confidentialité | https://myfakt.fr/confidentialite |
| Accès à l'appli | **Certaines fonctionnalités sont restreintes** → identifiants de démo : e-mail `demo@myfakt.fr`, code à 6 chiffres affiché dans `app/lib/services/auth_service.dart` (`kDemoReviewCode`). Instructions : « Saisir l'e-mail, toucher Recevoir le code, saisir le code. » |
| Annonces | **Non**, l'appli ne contient pas d'annonces |
| Classification du contenu | Catégorie « Utilitaires, productivité, communication ou autre » ; toutes les réponses **Non** (pas de violence, pas de contenu généré par les utilisateurs partagé, pas d'achat de produits numériques hors abonnement…). Achats intégrés : **Oui**. |
| Public cible | **18 ans et plus** (appli de gestion de dépenses ; évite le programme Familles) |
| Appli d'actualités | Non |
| Applis gouvernementales | Non |
| Fonctionnalités financières | « Mon appli ne propose aucune de ces fonctionnalités financières » (pas de prêt, banque, paiement, crypto ; MyFakt compare des factures) |
| Santé | Non |
| Suppression du compte | Oui, dans l'app (Compte › Supprimer mon compte) + URL : https://myfakt.fr/suppression-compte |

### Sécurité des données

- Collecte de données : **Oui**. Chiffrées en transit : **Oui**. Suppression possible : **Oui**.
- Partage avec des tiers : **Non** (Supabase et Google Gemini sont des sous-traitants : Google ne compte pas ça comme un partage).

| Type de données | Collecté | Obligatoire | Finalités |
|---|---|---|---|
| Infos perso › Adresse e-mail | Oui | Oui | Fonctionnement de l'appli, gestion du compte |
| Infos perso › Adresse (code postal seulement) | Oui | Oui | Fonctionnement de l'appli |
| Infos financières › Historique des achats (abonnement Premium) | Oui | Non | Fonctionnement de l'appli |
| Infos financières › Autres infos financières (montants, fournisseurs lus sur les factures) | Oui | Oui | Fonctionnement de l'appli |
| Photos et vidéos › Photos (factures scannées) | Oui | Oui | Fonctionnement de l'appli |

Pas de SDK d'analytics, de pub ni de suivi. Pas de localisation, contacts ni identifiant publicitaire.
**Permissions de l'app Android** : Internet et facturation Google Play. Pas de caméra ni de
stockage : le scanner de Google (ML Kit) prend la photo lui-même.

## 4. Abonnements (Monétiser › Produits › Abonnements)

Créer **les mêmes identifiants qu'iOS** (l'app et le serveur les attendent) :

| ID produit | Forfait de base | Prix | Renouvellement |
|---|---|---|---|
| `myfakt_premium_monthly` | ID libre (ex. `mensuel`) | 2,99 € | Mensuel, renouvelable automatiquement |
| `myfakt_premium_yearly2` | ID libre (ex. `annuel`) | 24,99 € | Annuel, renouvelable automatiquement |

Pas d'essai gratuit (décision du 9 déc. : les 3 analyses gratuites par mois servent d'essai).
Les abonnements ne sont créables qu'**après** le premier .aab téléversé (qui déclare la facturation).

Validation serveur : compte de service Google Cloud → clé JSON → secret GitHub
`GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`, puis relancer « Supabase — déploiement ». Inviter ce compte
dans Play Console › Utilisateurs et autorisations (afficher les données financières, gérer les
commandes et abonnements).

## 5. Build et test fermé (14 jours)

1. Secrets GitHub (voir `Documents\MyFakt-android\LISEZ-MOI-secrets.txt` sur le PC de Valentin) :
   `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
2. Actions → **« Android — Google Play »** → Run workflow → télécharger l'artefact `aab`.
3. Play Console → Tester › **Test fermé** → créer une piste (« Alpha ») → Testeurs : une liste
   d'e-mails (≥ 12 comptes Google) → Créer une release → téléverser `app-release.aab`
   (accepter la **Signature d'application Play**) → Pays : France → Envoyer pour examen.
4. Partager le lien d'inscription aux testeurs : ils doivent **s'inscrire et garder l'appli
   installée** ; le compteur des 14 jours démarre quand 12 testeurs sont inscrits.
5. Au bout de 14 jours : Tableau de bord → « Demander l'accès à la production ».

Les builds suivants peuvent partir tout seuls sur la piste (secret
`GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` dans GitHub) : Google exige seulement que le **premier**
.aab soit téléversé à la main.
