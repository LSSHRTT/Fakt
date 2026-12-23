# MyFakt — Moteur de comparaison & calcul d'économie

> Produit l'écran clé : **« Vous payez X. La moyenne pour votre profil est Y. Vous pouvez économiser Z. »** Le calcul doit être honnête et défendable — un chiffre d'économie gonflé détruit la confiance.

---

## 0. État actuel : le verdict (23 décembre 2026)

Conception : `docs/superpowers/specs/2026-12-23-verdict-clair-design.md`. Les sections 1 à 3 décrivent le premier moteur, gardées pour l'historique.

`compare-bill` appelé avec `v: 2` renvoie un objet `verdict` ; sans numéro de version, il répond comme aux apps 1.2.

| Statut | Ce que voit la personne |
|---|---|
| `overpaying` | « Tu paies trop » : l'écart sur 12 mois et **une seule** offre |
| `well_placed` | « Bien placé » : moins de 36 € d'écart par an avec la moins chère |
| `above_average`, `average`, `below_average` | Sa place par rapport à une moyenne sourcée (assurances, banque, eau). Jamais une économie |
| `question` | La seule information qui manque, réponse au doigt, puis recalcul |
| `blocked` | Une sortie claire : ajouter une page, corriger, chercher une offre |

- **Offres équivalentes** (`_shared/quotes.ts`) : même volume de données, même technologie de box, TV comparée à TV, même puissance et mêmes heures creuses, même consommation de gaz. Coût sur 12 mois, promo et frais compris. Offres réservées et relevés de plus de 7 jours écartés.
- **Verdict** (`_shared/verdict.ts`) : `counted` vaut vrai seulement pour une économie sûre (offre réelle, pas d'engagement en cours, rien de supposé). Elle seule entre dans « À récupérer », le partage et la demande d'avis.
- **Réponses et corrections** (`_shared/facts.ts`, colonne `bills.user_facts`, migration `0046`) : appliquées par-dessus la lecture, jamais mélangées avec elle.
- **Alertes** (`_shared/price_watch.ts`) : même calcul que le verdict, donc l'écran et l'alerte ne peuvent pas se contredire.

---

## 1. Principe

On compare une facture à une **référence de marché** (`market_prices`, doc 02) sur la **bonne métrique** selon la catégorie. La comparaison se fait à profil comparable (catégorie + zone + niveau de consommation), pas dans l'absolu.

| Catégorie | Métrique comparée | Pourquoi |
|---|---|---|
| électricité / gaz | `unit_price_kwh` (€/kWh) | Neutralise la conso : on compare le prix, pas le volume |
| télécom mobile | `subscription_monthly` à data ~équivalente | Le forfait est mensuel et standardisé |
| télécom internet | `subscription_monthly` | Idem |
| assurances | `subscription_monthly` (prime mensualisée) | Comparable à garanties proches |
| autre | `monthly_avg` | Référence générique |

> **Limite honnête** : pour les assurances, le prix seul ne dit pas tout (niveau de garanties). On affiche donc une fourchette « à garanties comparables » et un avertissement, pas une promesse ferme.

> **Implémentation** : côté `market_prices`, la métrique stockée est `unit_price_kwh` pour l'énergie et `monthly_avg` (€/mois TTC) pour tout le reste (télécom/assurance). Le champ de facture comparé est `unit_price_kwh` (énergie) ou `subscription_monthly`/`total_amount` annualisé. Voir `supabase/functions/_shared/comparison.ts` (`metricFor`).

---

## 2. Calcul de l'économie annuelle

```
# Entrée : bill (facture extraite), ref (ligne market_prices correspondante)

1. Ramener la facture à une base annuelle :
   - Énergie : coût_annuel_user ≈ unit_price_kwh_user * conso_annuelle_estimée
       conso_annuelle = energy_kwh * (365 / nb_jours_periode)
   - Abonnement (télécom/assurance) : coût_annuel_user = subscription_monthly * 12

2. Calculer le coût annuel "marché" sur la même base :
   - Énergie : coût_annuel_ref = ref.avg_value (p25 pour le "meilleur") * conso_annuelle
   - Abonnement : coût_annuel_ref = ref.avg_value * 12

3. Économie = coût_annuel_user - coût_annuel_ref
   - On affiche l'économie vs la MOYENNE (prudent) ET vs le P25 (le meilleur réaliste).
   - Si économie <= 0 → message "Vous êtes déjà bien placé" (ne jamais inventer d'économie).

4. Positionnement : percentile de l'utilisateur vs la distribution (p25/avg).
```

### Garde-fous obligatoires
- **Économie jamais négative affichée comme positive.** Si l'utilisateur paie moins que la moyenne → on le félicite, pas d'action de changement.
- **Pas de référence fiable** (`market_prices` manquant pour la zone/catégorie) → on n'affiche **pas** de chiffre d'économie, juste l'analyse de la facture. Mieux vaut « comparaison indisponible » qu'un chiffre faux.
- Toujours indiquer **la base** du calcul (« estimation sur 12 mois à consommation constante »).
- Arrondir l'économie à l'€ près, ne pas afficher de faux précis (« 247,83 € » → « ~250 €/an »).

---

## 3. Edge Function `compare-bill` (pseudocode)

```ts
// Supabase Edge Function — appelée après extraction réussie
export async function compareBill(billId: string) {
  const bill = await db.bills.get(billId);
  const profile = await db.profiles.get(bill.user_id);

  const ref = await db.market_prices.findOne({
    category: bill.category,
    region_code: regionFrom(profile.postal_code),   // fallback 'FR'
    metric: metricFor(bill.category),               // table section 1
    validBefore: today,                             // version la plus récente
  });

  if (!ref) return { comparison_available: false };

  const annualUser = annualCost(bill);              // section 2, étape 1
  const annualAvg  = annualRef(bill, ref.avg_value);
  const annualP25  = ref.p25_value ? annualRef(bill, ref.p25_value) : null;

  const savingsAvg = Math.max(0, annualUser - annualAvg);
  const savingsP25 = annualP25 ? Math.max(0, annualUser - annualP25) : null;

  return {
    comparison_available: true,
    annual_cost_user: round(annualUser),
    market_avg_annual: round(annualAvg),
    savings_vs_avg: round(savingsAvg),
    savings_vs_best: savingsP25 ? round(savingsP25) : null,
    is_well_positioned: savingsAvg <= 0,
    basis: "Estimation sur 12 mois à consommation constante",
  };
}
```

---

## 4. Seed `market_prices` — état actuel (sourcé)

Implémenté dans les migrations, avec des valeurs **publiques sourcées** (jamais inventées) :
- `0003_market_prices_seed.sql` — électricité (TRVE), gaz (prix repère CRE), mobile (ARCEP).
- `0006_market_prices_internet_assurance.sql` — internet box (ARCEP), assurance habitation, assurance auto.
- `0007_market_prices_mobile_ttc.sql` — correctif : passage du prix mobile en base TTC.

**Règle de base fiscale (critique, cf. §2 « jamais surévaluer ») :** la facture de
l'utilisateur est en **TTC**, donc toutes les références non-énergie sont stockées en
**€/mois TTC**. L'ARCEP publiant en HT, on convertit ×1,20 (TVA 20 %). Une référence
stockée en HT (< TTC) ferait paraître le marché moins cher et **gonflerait** l'économie.

| Catégorie | Métrique | Valeur (juin 2026) | Source |
|---|---|---|---|
| électricité | `unit_price_kwh` | 0,194 €/kWh TTC | TRVE EDF Base 3-6 kVA |
| gaz | `unit_price_kwh` | 0,1528 €/kWh TTC | Prix repère CRE |
| mobile | `monthly_avg` | 21,46 €/mois TTC | ARCEP T4 2025 (17,88 HT ×1,20) |
| internet box | `monthly_avg` | 44,40 €/mois TTC | ARCEP 2025 (37 HT ×1,20) |
| assurance habitation | `monthly_avg` | 17,00 €/mois | Moyenne FR 2025 (~204 €/an) |
| assurance auto | `monthly_avg` | 62,50 €/mois | Assurland 2025 (~751 €/an, fourchette haute) |

> `assurance_auto` : on retient la **fourchette haute** sourcée (le prix seul ne reflète pas
> les garanties) → choix conservateur qui ne surévalue pas l'économie. `p25_value` est laissé
> à NULL partout (pas de source fiable pour le « meilleur quart » — on n'invente pas).

**À actualiser périodiquement** (job planifié) : TRVE (fév/août), prix repère gaz (mensuel),
observatoires ARCEP et baromètres assurance. Mettre à jour `valid_from` à chaque rafraîchissement.

> Pour aller plus loin : brancher une API de comparateur ou des grilles tarifaires officielles,
> en gardant `market_prices` comme **source unique de vérité**.

---

## 5. De la comparaison à l'action

Quand `savings_vs_avg > seuil` (ex. 50 €/an), créer automatiquement une `savings_action` :

```
action_type = selon catégorie:
   énergie/télécom  → 'changement'  (+ recommended_provider_id, affiliate_url)
   assurance        → 'changement' ou 'resiliation'
montant_estimé      = savings_vs_avg
title               = "Changez et économisez ~X €/an"
```

Cette action alimente directement le bouton de l'écran résultat → génération de lettre (doc 05) ou lien d'affiliation.

---

## 6. KPI à suivre
- % de factures avec comparaison disponible (couverture de `market_prices`).
- Économie médiane affichée (doit rester crédible).
- Taux de clic sur l'action proposée.
