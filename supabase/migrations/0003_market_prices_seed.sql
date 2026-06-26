-- ============ Seed market_prices — références de marché sourcées (juin 2026) ============
-- Règle (docs/04 §4) : NE JAMAIS inventer de valeur. Chaque ligne est sourcée publiquement.
-- Sources consultées le 2026-06-25. Les prix évoluent (TRVE fév/août, prix repère gaz mensuel) :
-- → recharger et mettre à jour valid_from + avg_value périodiquement (job planifié, doc 04 §4).
--
-- Métrique par catégorie (docs/04 §1) :
--   énergie (élec/gaz)  -> unit_price_kwh (€/kWh TTC)  : neutralise la conso
--   télécom             -> monthly_avg (€/mois TTC)
--
-- p25_value = meilleur quart du marché (ce qu'un utilisateur mal placé pourrait atteindre).
--             Laissé à NULL quand aucune source fiable (pas d'invention).

insert into market_prices (category, region_code, metric, avg_value, p25_value, valid_from, source) values
  -- Électricité : TRVE EDF option Base 3-6 kVA (juin 2026)
  ('electricite', 'FR', 'unit_price_kwh', 0.19400, null, current_date,
   'TRVE EDF option Base 3-6 kVA, juin 2026 — ENGIE/HelloWatt/délibération CRE 14/01/2026'),

  -- Gaz : prix repère de vente CRE moyen TTC (juin 2026, baisse -4,8 %)
  ('gaz', 'FR', 'unit_price_kwh', 0.15280, null, current_date,
   'Prix repère CRE gaz TTC moyen, juin 2026 — CRE/Lesfurets/service-public.fr'),

  -- Mobile : facture moyenne forfait mobile (ARCEP, observatoire T4 2025 publié avril 2026)
  ('telecom_mobile', 'FR', 'monthly_avg', 17.88, null, current_date,
   'ARCEP Observatoire marchés T4 2025 (publié 10/04/2026) — dépense moyenne -5 %/an')

  -- Internet box : À RENSEIGNER (aucune valeur sourcée à ce stade, ne pas inventer).
  --   Piste : ARCEP "dépense mensuelle moyenne par abonnement internet" + Ariase/ZoneADSL.
  -- ('telecom_internet', 'FR', 'monthly_avg', /*€/mois moy*/, /*€/mois p25*/, current_date, 'source'),

  -- Assurance auto : À RENSEIGNER. Note (docs/04 §1) : le prix seul ne suffit pas
  --   (niveau de garanties) -> afficher une fourchette « à garanties comparables ».
  --   Piste :barème moyen ASSU 2000 / fédération française de l'assurance.
  -- ('assurance_auto', 'FR', 'monthly_avg', /*€/mois moy*/, /*€/mois p25*/, current_date, 'source')
;
