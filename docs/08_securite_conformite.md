# MyFakt — Sécurité & conformité (RGPD / Apple)

> Les factures contiennent des données personnelles et financières. La confiance est le produit. Ce document récapitule la posture sécurité et conformité **réellement implémentée** dans le code, et la check-list à valider **avant publication**. Base sérieuse, pas un avis juridique : faire relire par un·e juriste (voir doc 06).

---

## 1. Principes

1. **Minimisation** — on ne demande que le strict nécessaire (e-mail + **code postal** ; le nom est optionnel). Le code postal suffit à la comparaison de marché.
2. **Pas de secret dans l'app** — le moteur LLM (OCR + extraction) tourne **côté serveur** (Edge Functions). Aucune clé API dans le binaire mobile.
3. **Cloisonnement par utilisateur** — chaque compte n'accède qu'à ses propres données (RLS + politiques Storage).
4. **Économie jamais surévaluée** — un chiffre faux détruit la confiance (cf. doc 04 §2).
5. **Effaçabilité** — l'utilisateur peut supprimer son compte et toutes ses données à tout moment, depuis l'app.

---

## 2. Authentification

- **Lien magique (OTP e-mail)** — pas de mot de passe à stocker ni à compromettre (`auth_repository.dart`).
- Redirection deep link `io.fakt://login-callback` (à déclarer dans Supabase Auth, voir README).
- Les Edge Functions sensibles (ex. `delete-account`) identifient l'appelant **par son JWT**, jamais par un identifiant passé dans le corps de la requête.

---

## 3. Cloisonnement des données (RLS + Storage)

### Base de données — Row Level Security
Toutes les tables utilisateur ont RLS activé avec une politique « propriétaire uniquement » (`auth.uid() = user_id`). Détail dans `0001_init.sql` et doc 02 §3. `providers` / `market_prices` sont en lecture seule pour tous ; les écritures passent par le `service_role` (back-office).

### Storage — bucket privé `bills`
- Bucket **privé** ; accès uniquement via liens signés temporaires.
- Convention de chemin : `bills/<user_id>/<hash>.jpg` (`scan_repository.dart`).
- Politiques d'accès (`0004_storage_policies.sql`) : un utilisateur ne peut lire/écrire que dans **son** dossier (`(storage.foldername(name))[1] = auth.uid()`).

### Chiffrement
- **En transit** : HTTPS/TLS partout (app ↔ Supabase ↔ API LLM).
- **Au repos** : assuré par l'hébergeur (Supabase) pour la base et le Storage.

---

## 4. Traitement par l'IA

- Image → OCR/LLM **vision** côté serveur (`extract-bill`), sortie JSON structurée validée (Zod, contrat v1.0 — doc 01).
- **Pas d'entraînement tiers** : les contrats API (usage entreprise) doivent interdire l'usage des données pour entraîner les modèles du prestataire — à confirmer et tracer (doc 06 §4).
- Le JSON brut est conservé (`bills.raw_extraction`) pour re-traitement, pas pour de la publicité.

---

## 5. Suppression de compte & droit à l'effacement (RGPD art. 17)

**Exigence double** : l'App Store impose que toute app permettant la création de compte permette aussi sa **suppression** ; le RGPD garantit le **droit à l'effacement**.

Implémentation :
- UI : **Réglages → Supprimer mon compte**, avec **confirmation explicite** (irréversible) — `features/account/presentation/settings_screen.dart`.
- Backend : Edge Function **`delete-account`** (`supabase/functions/delete-account/`) :
  1. identifie l'appelant via son **JWT** ;
  2. purge ses fichiers **Storage** (`bills/<uid>/`) — pas de cascade automatique côté Storage ;
  3. `auth.admin.deleteUser(uid)` → **cascade** (FK `on delete cascade`) sur `profiles`, `documents`, `bills`, `bill_line_items`, `savings_actions`, `generated_letters`.
- Logique pure testée (`_shared/account.ts` + `account.test.ts`).

> Délai d'effacement à documenter dans la politique (doc 06 §7) ; les sauvegardes résiduelles s'effacent selon leur cycle de rétention.

---

## 6. Droits RGPD couverts

| Droit | Comment |
|---|---|
| Accès / portabilité | Données consultables dans l'app (factures, historique) **+ export JSON** en un geste (Réglages → « Exporter mes données », `export_repository.dart` / `data_export.dart`). |
| Rectification | Écran de correction de facture (`correction_screen.dart`) pour les champs clés. |
| Effacement | Suppression de compte (§5) + suppression d'une facture. |
| Opposition / retrait du consentement | Lien magique = pas de profilage ; pas de pub ciblée. |
| Réclamation | Mention CNIL dans la politique (doc 06 §8). |

---

## 7. Check-list App Store (Apple) — à valider avant soumission

- [x] **Suppression de compte** in-app (Guideline 5.1.1(v)). → Réglages.
- [ ] **URL publique** de la politique de confidentialité (héberger `landing/confidentialite.html`).
- [ ] **App Privacy labels** renseignés dans App Store Connect, cohérents avec doc 06 (annexe).
- [x] **Tracking** : « Non » — aucun SDK de suivi publicitaire dans `pubspec.yaml` (vérifié). Re-vérifier si un SDK est ajouté.
- [ ] **Chiffrement** : déclaration export (HTTPS standard → généralement exempt, à confirmer).
- [ ] Permissions (caméra) avec **chaîne d'usage** claire dans `Info.plist`.
- [ ] Comptes de **test** fournis à la revue Apple (lien magique → prévoir un accès de démo).

---

## 8. Reste à faire (sécurité / conformité)

- Compléter les champs `[…]` de la politique (raison sociale, contacts, durées) + relecture juridique (doc 06).
- Export de données (portabilité RGPD) ✅ implémenté (Réglages). Reste : permettre aussi un **export à la demande hors app** (e-mail) si exigé.
- Confirmer et **tracer** les clauses « pas d'entraînement » des prestataires IA/OCR.
- Durées de conservation : **défauts proposés** (alignés CNIL) renseignés dans doc 06 §7 ✅ — à **valider** par l'éditeur selon ses obligations.
- Journalisation des accès back-office (`service_role`) et politique de gestion des secrets.

---

> Voir aussi : doc 02 (schéma & RLS), doc 04 (comparaison honnête), doc 06 (politique de confidentialité), README (déploiement des Edge Functions et du bucket).
