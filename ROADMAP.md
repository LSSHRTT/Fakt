# MyFakt — Roadmap de lancement

> Vue d'ensemble « où on en est → publication ». Détail technique dans [`plan.md`](plan.md).
> Maj 2026-06-30.

## ✅ Fait & en production
- **App iOS sur TestFlight** (build cloud Codemagic, sans Mac).
- **Auth** par code à 6 chiffres (OTP e-mail, SMTP Brevo).
- **Scan → IA Gemini → catégorie → comparaison → écran économie** (validé sur facture réelle).
- **Backend Supabase** en prod (migrations, RLS, 3 Edge Functions, bucket privé).
- **Moteur IA** : Gemini 2.5-flash, palier payant (RGPD ok), crédits Google.
- **Prix de référence élec + gaz AUTO-rafraîchis** (Open Data CRE, cron mensuel).
- **Stockage optimisé** : image supprimée après extraction (anti-surstock).
- **Compression image** avant upload (capacité ×5-8, coût IA réduit).
- **Site** : accueil + support + CGU + confidentialité + suppression (myfakt.fr / Cloudflare).
- **Offres à considérer** : la compa renvoie les fournisseurs (nom + lien officiel) et l'**UI est branchée** (écran résultat : liste d'offres avec badge/prix/lien, discours adapté si déjà bien placé).
- **Fiches** App Store / ASO / soumission prêtes ([`docs/07`](docs/07_fiche_app_store_aso.md), [`docs/10`](docs/10_soumission_app_store.md)).

## 🔁 À rebuild (code déjà poussé, attend un build Codemagic)
- Correctif **écrans vides** + nouvelle **icône** + **compression**.
- **Vague 2026-07-01** (poussée, à rebuild + tester) :
  - **Lettre PDF pro** : vraie mise en page commerciale (blocs expéditeur/destinataire, objet gras, LRAR, corps justifié, signature, pied de marque).
  - **Meilleures offres du moment sur chaque scan** — même quand on est bien placé (discours adapté), avec label/prix/badge. Sources fournisseurs massivement enrichies (dont **banque** + **santé**).
  - **Historique re-consultable (Premium)** : rouvrir n'importe quelle facture (résultat rejoué depuis le JSON conservé) ; upsell pour les comptes gratuits.
  - **Pop-ups de rétention** : célébration 1re économie, upsell premium contextualisé, demande de note (`in_app_review`), rappel « reviens scanner ».
- **Vague 2026-07-01 (bis)** (poussée, à rebuild + tester) :
  - **Facturation Premium réelle** : achats intégrés `in_app_purchase` (abonnements mensuel/annuel) + webhook `validate-purchase` qui bascule `profiles.is_premium` via service_role, **protégé par un trigger anti auto-attribution**. Bouton « Restaurer mes achats ». *Fait (2026-07-02)* : produits App Store Connect créés (`myfakt_premium_monthly` / `myfakt_premium_yearly2` — l'ID annuel d'origine a été brûlé par une suppression), vérif de reçu durcie + secrets posés (`APPLE_SHARED_SECRET`, `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`), fonctions déployées, **contrat « Applications payantes » actif**. *Reste : test d'achat sandbox (attendre la propagation StoreKit ~qq heures) + produits Play Console (Android, plus tard).*
  - **Alertes de hausse de prix** : détection au scan (bannière si +5 % et +1 €/mois vs facture précédente de la catégorie). Surveillance 24/7 en fond = évolution Premium.

## 🧑‍💻 À TOI (ne nécessite pas de code)
- [ ] **Tester l'extraction** sur 2-3 vraies factures (élec, mobile, assurance) → valider la qualité.
- [ ] **Compte de démo OTP** pour l'App Review (boîte mail accessible — sinon rejet Apple). Voir [`docs/10` §7](docs/10_soumission_app_store.md).
- [x] **Champs juridiques** dans `confidentialite.html` / `cgu.html` (raison sociale, SIREN, adresse).
- [ ] **E-mail de support réel** (remplacer `support@myfakt.app`).
- [ ] **Captures d'écran** (textes prêts dans `docs/10` §8) + éventuelle vidéo App Preview.
- [ ] **Cron prix** : activer pg_cron + pg_net (Dashboard) puis `supabase/cron_setup.sql` (si pas déjà fait).
- [ ] **Liens d'affiliation** : ouvrir des comptes partenaires → remplacer les sites officiels par les vrais liens d'affiliation (`0005_providers_seed`).
- [ ] **Secrets vérification de reçu** (avant de facturer de vrais users) : `supabase secrets set APPLE_SHARED_SECRET=…` (App Store Connect → Abonnements → secret partagé d'app) et `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON="$(cat sa.json)"` (compte de service Play Developer API), puis `supabase functions deploy validate-purchase`. Sans ces secrets, un achat est **refusé** (sauf `IAP_TRUST_CLIENT=true`, bêta uniquement).

## 🛠️ À coder (sur ton feu vert — nécessitent rebuild + test)
- **Caméra de scan custom MyFakt** aussi performante que le natif (détection de bords) — cf. `plan.md` « Reste à faire ».
- **Plus de catégories de comparaison** : **santé** ✅, **banque** ✅ (offres banques en ligne + **métrique dédiée `annual_fees`** : frais moyens 191,90 €/an, Panorabanques 2026), **eau** ✅ (**métrique `unit_price_m3`** : 4,69 €TTC/m³ SISPEA 01/2024 — comparaison informative seulement, jamais d'action « changement » ni d'offres : monopole local). L'extraction capture désormais le volume d'eau (`water_m3`, contrat v1.0 étendu, migration `0014`). *Fait 2026-07-02, déployé.*
- **Facturation Premium** : `in_app_purchase` branché (abonnements mensuel/annuel) + Edge Function `validate-purchase` (webhook service_role) qui bascule `profiles.is_premium`. Migration `0011` durcit l'écriture (trigger anti auto-attribution). **Vérification de reçu serveur implémentée ✅** (Apple `verifyReceipt` + Google Play Developer API, refus par défaut si non vérifiable, expiration réelle du store utilisée — logique pure testée `_shared/store_verify.ts`, 12 tests node). **Reste (toi)** : créer les produits dans App Store Connect / Play Console (`myfakt_premium_monthly`, `myfakt_premium_yearly`), **configurer les secrets** (`APPLE_SHARED_SECRET`, `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`, éventuellement `ANDROID_PACKAGE_NAME`), puis redéployer `validate-purchase`.
- **Alertes de hausse de prix** : détection branchée sur chaque scan (comparaison mensuelle normalisée vs la facture précédente de la même catégorie) → bannière sur l'écran résultat. **Cerveau serveur livré (2026-07-03)** : logique PURE `_shared/price_watch.ts` (port fidèle de la détection Flutter, 9 tests node), Edge Function `watch-prices` (recompare toutes les factures ≤ 18 mois, écrit des alertes dédupliquées dans la table `price_alerts` — migration `0017`, RLS), job cron **hebdomadaire** (`cron_setup.sql`). **Reste (bloqué, ressources externes)** : voir « Chantiers bloqués » ci-dessous.

## 🚧 Chantiers bloqués (dépendances externes / matériel)
> Codés/scaffoldés mais **non finalisables ni vérifiables** dans l'environnement de dev actuel.

- **Livraison push de la surveillance 24/7** : les alertes serveur sont écrites dans `price_alerts` (feed in-app), mais l'app n'utilise que des notifications **locales** (`flutter_local_notifications`) et n'enregistre **aucun token FCM/APNs**. Pour une vraie push « app fermée », il faut : (1) intégrer Firebase Cloud Messaging (Android) + APNs (iOS), (2) enregistrer le token appareil dans une table `device_tokens`, (3) faire envoyer la push par `watch-prices` après écriture de l'alerte. *Bloqué : nécessite un projet FCM + certificats APNs + build sur appareil réel.*
- **Caméra de scan custom MyFakt** (détection de bords) : nécessite un **appareil physique** pour valider la détection en conditions réelles — non testable en CI/dev headless. En attendant, `cunning_document_scanner` (natif) reste en place.
- **Billing Android** : le code `in_app_purchase` est prêt (partagé iOS/Android) mais les **produits Play Console** (`myfakt_premium_monthly`, `myfakt_premium_yearly`) et le compte de service Play Developer API doivent être créés côté Google + testés sur appareil Android.

## 📌 Ordre conseillé
1. ~~Rebuild~~ ✅ (fait 2026-07-02) → **valider le test d'achat sandbox** dès la propagation StoreKit.
2. **Tester** quelques factures réelles avec le nouveau build.
3. ~~Brancher l'UI des offres~~ ✅ (déjà dans le build).
4. Préparer **soumission App Store** (démo OTP + captures + juridique).
5. Polish : **caméra custom**, affiliation. (LaunchScreen brandé ✅ iOS + Android, og:image landing ✅ — au prochain build.)
