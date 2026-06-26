# Politique de confidentialité — Fakt

> **À compléter avant publication** : les champs entre crochets `[…]` doivent être renseignés (raison sociale, contact, etc.). Cette politique est requise par l'App Store et par le RGPD. Faire relire par un juriste avant mise en ligne — ce document est une base sérieuse, pas un avis juridique.

**Dernière mise à jour : [date]**

---

## 1. Qui sommes-nous ?

L'application **Fakt** est éditée par **[Raison sociale / Nom de l'éditeur]**, **[forme juridique]**, dont le siège est situé **[adresse]**, immatriculée sous le n° **[SIREN/SIRET]**.

Responsable du traitement : **[nom]**.
Contact pour toute question relative aux données : **[email, ex. privacy@fakt.app]**.
**[Le cas échéant : Délégué à la protection des données (DPO) : nom + contact]**.

---

## 2. Quelles données collectons-nous ?

| Catégorie | Données | Origine |
|---|---|---|
| Compte | Adresse e-mail, identifiant (connexion par **lien magique** : pas de mot de passe) | Vous, à l'inscription |
| Profil | Nom (optionnel), **code postal** | Vous |
| Documents | Photos de factures que vous scannez | Vous |
| Données extraites des factures | Fournisseur, montants, dates, période, consommation, n° de contrat, type d'offre | Extraites automatiquement de vos factures |
| Usage technique | Type d'appareil, version d'app, données de diagnostic/plantage | Automatique |

> Vos factures peuvent contenir des données personnelles sensibles au sens large (situation financière). Nous les traitons avec un niveau de protection renforcé (voir §6).

---

## 3. Pourquoi (finalités) et sur quelle base légale ?

| Finalité | Base légale (RGPD) |
|---|---|
| Créer et gérer votre compte | Exécution du contrat (art. 6.1.b) |
| Analyser vos factures (OCR + IA) et calculer vos économies | Exécution du contrat (service demandé) |
| Générer des modèles de lettres | Exécution du contrat |
| Vous proposer des offres / liens partenaires | Intérêt légitime / consentement selon le cas |
| Améliorer l'application et la fiabilité de l'extraction | Intérêt légitime |
| Mesure d'audience / diagnostics | Consentement (si traceurs non essentiels) |

Nous **n'utilisons pas** vos données de factures pour de la publicité ciblée et nous **ne les vendons pas**.

---

## 4. Traitement par l'OCR et l'intelligence artificielle

Pour transformer la photo de votre facture en données exploitables, le texte est traité par :
- un service d'**OCR** (reconnaissance de texte) : **[Google Cloud Vision / AWS Textract]** ;
- un modèle d'**IA** d'extraction : **[OpenAI / Anthropic]**.

Mesures appliquées :
- **Minimisation** : avant envoi à l'IA, nous masquons autant que possible les identifiants directs (nom complet, adresse précise, n° de contrat). Le **code postal** suffit à la comparaison de marché.
- **Pas d'entraînement tiers** : nos contrats avec ces prestataires (usage API/entreprise) interdisent l'utilisation de vos données pour entraîner leurs modèles.
- **Transit chiffré** (HTTPS/TLS) et traitement à la demande.

---

## 5. Avec qui partageons-nous les données (sous-traitants) ?

Nous recourons à des sous-traitants agissant pour notre compte, encadrés par des accords conformes au RGPD :

| Prestataire | Rôle | Localisation des données |
|---|---|---|
| **[Supabase / hébergeur]** | Hébergement, base de données, stockage | **[UE / préciser]** |
| **[Google Vision / AWS]** | OCR | **[préciser]** |
| **[OpenAI / Anthropic]** | Extraction IA | **[préciser]** |
| **[Outil d'analytics / crash]** | Diagnostic | **[préciser]** |

En cas de transfert hors UE, il est encadré par des **clauses contractuelles types** de la Commission européenne ou un mécanisme équivalent.

---

## 6. Sécurité

- Chiffrement **en transit** (TLS) et **au repos** des documents et de la base.
- Cloisonnement par utilisateur (chaque compte n'accède qu'à ses propres données — Row Level Security).
- Accès restreint et journalisé pour notre équipe.
- Stockage des images dans un espace privé, accessible uniquement via liens temporaires signés.

---

## 7. Combien de temps conservons-nous vos données ?

| Donnée | Durée |
|---|---|
| Compte | Tant que le compte est actif |
| Factures et données extraites | Jusqu'à suppression par vous, ou **36 mois** après la dernière activité |
| Données de diagnostic | **13 mois** |
| Après suppression du compte | Données applicatives **effacées immédiatement** (suppression en cascade) ; copies de sauvegarde purgées sous **30 jours**, hors obligations légales de conservation |

> Durées proposées par défaut (alignées sur les recommandations CNIL). À confirmer par l'éditeur selon ses besoins et obligations.

Vous pouvez supprimer une facture ou l'intégralité de votre compte à tout moment depuis l'application (**Réglages → Supprimer mon compte**) ; la suppression du compte est **immédiate et irréversible**.

---

## 8. Vos droits (RGPD)

Vous disposez des droits d'**accès**, de **rectification**, d'**effacement**, de **limitation**, d'**opposition** et de **portabilité** de vos données, ainsi que du droit de **retirer votre consentement** à tout moment.

Pour les exercer : **[email de contact]**. Nous répondons sous un mois.
Vous pouvez aussi introduire une réclamation auprès de la **CNIL** (www.cnil.fr).

---

## 9. Mineurs

Fakt n'est pas destinée aux personnes de moins de **15 ans** (âge du consentement numérique en France, RGPD art. 8) et nous ne collectons pas sciemment leurs données.

---

## 10. Modifications

Nous pouvons mettre à jour cette politique. En cas de changement important, nous vous en informerons dans l'application. La date en haut indique la dernière version.

---

## 11. Contact

**[Nom de l'éditeur]** — **[email]** — **[adresse postale]**.

---

## Annexe — Étiquettes de confidentialité App Store (« App Privacy »)

À déclarer dans App Store Connect (cohérent avec ce document) :

- **Données liées à vous** : Coordonnées (e-mail), Informations financières (données de factures), Identifiants (compte), Données d'usage, Diagnostics.
- **Finalités** : Fonctionnalité de l'app, (le cas échéant) Analytics.
- **Suivi (Tracking)** : **« Non »** — Fakt n'intègre **aucun SDK de suivi publicitaire** (vérifié dans `pubspec.yaml` : pas d'analytics/attribution tiers). À revérifier si un SDK est ajouté.
- **Chiffrement en transit** : Oui. Possibilité de demander la suppression des données : Oui.
