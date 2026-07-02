-- ============ Métriques dédiées banque (frais annuels) & eau (€/m³) ============
-- Règle (docs/04 §4) : NE JAMAIS inventer de valeur. Chaque ligne est sourcée
-- publiquement. Sources consultées le 2026-07-02.
--
-- banque : la comparaison porte sur les FRAIS BANCAIRES ANNUELS (pas un
--   abonnement) -> métrique `annual_fees`, avg_value/p25_value en €/an.
-- eau : monopole local, PAS d'offres de changement (0008) — mais on peut situer
--   la facture vs le prix moyen national -> métrique `unit_price_m3` (€TTC/m³,
--   eau potable + assainissement). La comparaison exige le volume (bills.water_m3),
--   extrait des factures d'eau (contrat v1.0 étendu).

-- Volume d'eau (m³) extrait des factures d'eau.
alter table bills add column if not exists water_m3 numeric(12,2);

insert into market_prices (category, region_code, metric, avg_value, p25_value, valid_from, source) values
  -- Frais bancaires : moyenne française 2026 (Panorabanques, 99 banques).
  -- p25 = banques en ligne quasi gratuites (la moins chère : 2,78 €/an, même étude).
  ('banque', 'FR', 'annual_fees', 191.90, 2.78, current_date,
   'Panorabanques — étude tarifs bancaires 2026 (99 banques) : frais moyens 191,90 €/an (+1,5 %) ; banque la moins chère 2,78 €/an'),

  -- Eau : prix moyen national eau potable + assainissement collectif.
  -- p25 laissé NULL : fortes disparités locales (4,22 à 5,41 €/m³ selon région)
  -- et aucun « meilleur quart atteignable » (on ne choisit pas son service d'eau).
  ('eau', 'FR', 'unit_price_m3', 4.69, null, date '2024-01-01',
   'SISPEA/OFB — prix moyen au 01/01/2024 : 4,69 €TTC/m³ (2,32 eau + 2,37 assainissement), rapport juin 2025 — services.eaufrance.fr')
;
