# Sources de prix — configuration `refresh-market-prices`

La fonction `refresh-market-prices` (cron mensuel) met à jour les références de
marché **uniquement depuis des sources officielles configurées**. Règle d'or du
projet : **on n'invente jamais un prix**. Sans source valide, la valeur reste
inchangée (repli sûr).

## Ce qui est déjà automatique (sources branchées)

| Catégorie | Métrique | Source | Secret |
|---|---|---|---|
| Électricité | `unit_price_kwh` | TRVE / CRE (CSV Open Data) | `ELEC_PRICE_SOURCE_URL` |
| Gaz | `unit_price_kwh` | Prix repère CRE (XLSX Open Data) | `GAS_PRICE_SOURCE_URL` |
| Eau | `unit_price_m3` (par département) | Hub'Eau / SISPEA (API publique, sans clé) | *(aucun — automatique)* |

## Nouveau : catégories à métrique mensuelle (à brancher)

Chaque secret ci-dessous est une **URL** qui renvoie soit un **nombre**, soit un
JSON `{ "value": <nombre> }`, exprimé en **€/mois TTC**. La valeur est validée
par une fourchette de plausibilité ; hors bornes ⇒ ignorée.

| Catégorie | Secret | Fourchette (garde-fou) | Piste de source officielle |
|---|---|---|---|
| Mobile | `MOBILE_PRICE_SOURCE_URL` | 5–60 €/mois | ARCEP, Observatoire des marchés (facture moyenne, **convertir HT→TTC ×1,20**) |
| Internet box | `INTERNET_PRICE_SOURCE_URL` | 15–80 €/mois | ARCEP, dépense mensuelle moyenne par abonnement fixe (HT→TTC) |
| Assurance auto | `ASSURANCE_AUTO_PRICE_SOURCE_URL` | 20–150 €/mois | Assurland / France Assureurs (prime moyenne annuelle ÷ 12) |
| Assurance habitation | `ASSURANCE_HAB_PRICE_SOURCE_URL` | 5–60 €/mois | France Assureurs / observatoires MRH (annuel ÷ 12) |
| Mutuelle santé | `ASSURANCE_SANTE_PRICE_SOURCE_URL` | 10–200 €/mois | DREES / observatoires mutuelles (cotisation moyenne mensuelle) |

### Format attendu de la source

Le plus simple : héberger un petit fichier/endpoint JSON que **tu** mets à jour
à partir du chiffre officiel (avec la conversion TTC si nécessaire) :

```json
{ "value": 21.46, "source": "ARCEP T4 2025 (17,88 € HT ×1,20)", "updated": "2026-07-03" }
```

La fonction ne lit que `value` (le reste est pour ta traçabilité). Un nombre
brut (`21.46`) ou une chaîne (`"21,46"`) sont aussi acceptés.

### Poser un secret puis (re)déployer

```bash
supabase secrets set MOBILE_PRICE_SOURCE_URL="https://.../mobile.json"
supabase functions deploy refresh-market-prices
# test manuel :
#   select net.http_post(url := '.../functions/v1/refresh-market-prices',
#     headers := '{"content-type":"application/json"}'::jsonb, body := '{}'::jsonb);
```

## Rappels honnêteté (docs/04)

- **Base TTC** obligatoire (la facture utilisateur est TTC). L'ARCEP publie en HT
  → convertir ×1,20, sinon l'économie serait surévaluée.
- **`p25` (meilleure offre)** : ne pas seeder de prix **promotionnel** (il expire)
  comme « meilleur quart ». À ne remplir que si une source publie une vraie
  statistique de dispersion (ex. banque : Panorabanques « la moins chère »).
- **Eau** : comparaison **informative** seulement (monopole local, pas d'offres).
