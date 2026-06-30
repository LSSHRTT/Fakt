# MyFakt — Fiche prête à soumettre (App Store Connect)

> Compagnon de [`07_fiche_app_store_aso.md`](07_fiche_app_store_aso.md) (textes/ASO) : ici, **tout ce qui se colle tel quel** dans App Store Connect + les points spécifiques à MyFakt (confidentialité, OTP, suppression de compte). Coche au fur et à mesure.

---

## 1. Informations de l'app

| Champ | Valeur à coller |
|---|---|
| **Nom** | `MyFakt : analyse tes factures` |
| **Sous-titre** | `Scanne, compare, économise` |
| **Bundle ID** | `com.valentindelaunay.fakt` |
| **Catégorie principale** | Finance |
| **Catégorie secondaire** | Utilitaires (optionnel) |
| **Classification d'âge** | 4+ |
| **Langue principale** | Français (France) |
| **Droits d'auteur** | `2026 Valentin Delaunay` *(ou la raison sociale finale)* |

## 2. URLs (déjà en ligne sur la landing)

| Champ App Store | URL |
|---|---|
| **URL d'assistance** (obligatoire) | `https://myfakt.fr/support.html` |
| **URL marketing** | `https://myfakt.fr/` |
| **Politique de confidentialité** (obligatoire) | `https://myfakt.fr/confidentialite.html` |

> ⚠️ Avant soumission publique : vérifier que `myfakt.fr` pointe bien sur la landing Cloudflare (sinon utiliser l'URL `*.pages.dev`).

## 3. Textes (voir doc 07 pour les versions complètes)
- **Texte promotionnel** (≤170) et **Description** (≤4000) : copier depuis `07_fiche_app_store_aso.md` §4 et §5.
- **Mots-clés** (≤100, virgules sans espace) : copier depuis doc 07 §3.
- **Nouveautés** : doc 07 §6.

## 4. Conformité au chiffrement (export compliance)
- Réponse : **Non** — l'app n'utilise que du chiffrement standard (HTTPS/TLS).
- Déjà déclaré dans le binaire : `ITSAppUsesNonExemptEncryption = false` (Info.plist) → Apple ne reposera pas la question.

---

## 5. App Privacy — étiquettes de confidentialité (à déclarer)

> App Store Connect → *App Privacy*. Déclarer **exactement** ce que l'app collecte. MyFakt **ne vend pas** les données, **ne fait pas** de pub ni de tracking tiers.

| Donnée collectée | Catégorie Apple | Liée à l'identité ? | Tracking ? | Finalité |
|---|---|---|---|---|
| Adresse e-mail | *Contact Info → Email Address* | **Oui** | Non | Fonctionnement de l'app (authentification) |
| Code postal | *Location → Coarse Location* (ou *Other Data*) | **Oui** | Non | Fonctionnement de l'app (comparaison au marché local) |
| Photos de factures | *User Content → Photos or Videos* | **Oui** | Non | Fonctionnement de l'app (extraction) — **supprimées après analyse** |
| Données financières extraites (fournisseur, montants…) | *Financial Info → Other Financial Info* | **Oui** | Non | Fonctionnement de l'app (analyse, comparaison) |
| Diagnostics / plantages | *Diagnostics → Crash Data / Performance Data* | Non | Non | Amélioration de l'app |

- **« Suivi » (App Tracking Transparency)** : **Non** — aucun suivi inter-apps/inter-sites.
- **Identifiants publicitaires** : aucun.
- Réponse globale « Collectez-vous des données ? » : **Oui** (cf. tableau).

> Cohérent avec la politique (`confidentialite.html`) : chiffrement transit + repos, cloisonnement par utilisateur, **image supprimée après extraction**, suppression compte à tout moment.

---

## 6. Suppression de compte (exigence Apple depuis 2022)
- **Dans l'app** : Réglages → « Supprimer mon compte » (immédiat, via Edge Function `delete-account`).
- **Sur le web** : `https://myfakt.fr/suppression-compte.html`.
- À indiquer dans les notes de review (« account deletion available in Settings »).

---

## 7. ⚠️ Notes pour l'App Review (POINT CRITIQUE — connexion OTP)

L'app se connecte par **code à 6 chiffres envoyé par e-mail** (pas de mot de passe). Le testeur Apple doit pouvoir se connecter → **il faut lui donner un moyen de recevoir le code**. Deux options :

- **Option recommandée — boîte e-mail de démo accessible** : créer un compte e-mail dédié (ex. `review@…`), fournir **e-mail + mot de passe de la boîte** dans *App Review Information → Sign-In required → Demo Account*, et expliquer : « Connexion par code OTP : saisir l'e-mail ci-dessous, récupérer le code à 6 chiffres dans cette boîte, le saisir dans l'app. »
- **Option alternative** : prévoir un **e-mail de test à code fixe** côté backend (bypass review) — plus de dev, à éviter si possible.

Exemple de **Review Notes** :
```
Connexion sans mot de passe (OTP e-mail).
1. Entrer l'e-mail du compte de démo fourni.
2. Un code à 6 chiffres est envoyé à cet e-mail (boîte accessible avec les identifiants fournis).
3. Saisir le code pour accéder à l'app.
Suppression de compte : Réglages → Supprimer mon compte.
Aucune donnée de facture réelle requise : une photo de facture quelconque suffit pour tester le scan.
```

---

## 8. Captures d'écran (obligatoires)
- Tailles requises : **6,7"** (iPhone 15/16 Pro Max) et **6,5"** ; idéalement aussi **5,5"**.
- Bonus conversion : **App Preview** (vidéo 15-30 s du parcours scan→résultat).

**Ordre + bandeaux marketing (texte à incruster en haut de chaque capture)** — la 1ʳᵉ et la 2ᵉ sont décisives :

| # | Écran | Titre (gros) | Sous-titre (petit) |
|---|---|---|---|
| 1 | **Résultat / économie** | `Tu paies trop ? Vois-le en 1 photo` | `Ta facture comparée au prix du marché` |
| 2 | **Scan** | `Scanne ta facture` | `Une photo, c'est tout` |
| 3 | **Analyse** | `L'IA lit tout pour toi` | `Fournisseur, montant, offre, conso` |
| 4 | **Lettre de résiliation** | `Change en 1 clic` | `Lettre de résiliation prête à envoyer` |
| 5 | **Accueil / tableau de bord** | `Tes économies, au même endroit` | `Reprends le contrôle de tes dépenses` |

> Règle : bandeau court, fort contraste, garde le vert menthe MyFakt. Montre de **vraies données plausibles** (pas de chiffres mirobolants → cohérence avec « jamais surévaluer »).

---

## 9. Check-list avant « Submit for Review »
- [ ] Build TestFlight validé (écrans OK, icône OK, scan→résultat OK).
- [ ] Nom / sous-titre / mots-clés / description / promo collés (doc 07).
- [ ] URLs assistance + confidentialité accessibles (myfakt.fr).
- [ ] App Privacy déclarée (§5).
- [ ] Compte de démo + Review Notes OTP renseignés (§7) ← **ne pas oublier**.
- [ ] Captures d'écran (économie en 1ʳᵉ).
- [ ] Champs juridiques `[…]` complétés dans `confidentialite.html` / `cgu.html` (raison sociale, SIREN, adresse).
- [ ] Adresse e-mail de support **réellement relevée** (remplace `support@myfakt.app`).
- [ ] Qualité d'extraction validée sur plusieurs vraies factures (énergie, mobile, assurance).

---

*Maj 2026-06-30. Limites de caractères Apple : voir doc 07 §8.*
