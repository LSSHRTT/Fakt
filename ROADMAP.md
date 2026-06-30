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
- **Offres à considérer** : la compa renvoie désormais les fournisseurs (nom + lien officiel) quand il y a une économie — *UI à brancher (voir plus bas)*.
- **Fiches** App Store / ASO / soumission prêtes ([`docs/07`](docs/07_fiche_app_store_aso.md), [`docs/10`](docs/10_soumission_app_store.md)).

## 🔁 À rebuild (code déjà poussé, attend un build Codemagic)
- Correctif **écrans vides** + nouvelle **icône** + **compression**.
- Correctif **génération PDF** lettre de résiliation (police Unicode + ordre).
- **UI « Offres à considérer »** sur l'écran résultat (backend + front prêts ✅, dépendance `url_launcher`).
- **Fix bouton « Générer ma lettre »** sans effet (contexte de navigation périmé après le scan).
- **Import PDF/photo** depuis l'écran de scan (en plus de la caméra) — `file_picker` + rendu PDF via `printing`.

## 🧑‍💻 À TOI (ne nécessite pas de code)
- [ ] **Tester l'extraction** sur 2-3 vraies factures (élec, mobile, assurance) → valider la qualité.
- [ ] **Compte de démo OTP** pour l'App Review (boîte mail accessible — sinon rejet Apple). Voir [`docs/10` §7](docs/10_soumission_app_store.md).
- [ ] **Champs juridiques** dans `confidentialite.html` / `cgu.html` (raison sociale, SIREN, adresse).
- [ ] **E-mail de support réel** (remplacer `support@myfakt.app`).
- [ ] **Captures d'écran** (textes prêts dans `docs/10` §8) + éventuelle vidéo App Preview.
- [ ] **Cron prix** : activer pg_cron + pg_net (Dashboard) puis `supabase/cron_setup.sql` (si pas déjà fait).
- [ ] **Liens d'affiliation** : ouvrir des comptes partenaires → remplacer les sites officiels par les vrais liens d'affiliation (`0005_providers_seed`).

## 🛠️ À coder (sur ton feu vert — nécessitent rebuild + test)
- **Caméra de scan custom MyFakt** aussi performante que le natif (détection de bords) — cf. `plan.md` « Reste à faire ».
- **Plus de catégories de comparaison** (banque, santé, eau) — quand une source fiable est trouvée (jamais d'invention).

## 📌 Ordre conseillé
1. **Rebuild** (écrans + icône + PDF) → app propre.
2. **Tester** quelques factures.
3. **Brancher l'UI des offres** (data déjà prête) — gros gain produit.
4. Préparer **soumission App Store** (démo OTP + captures + juridique).
5. Polish : **caméra custom**, affiliation.
