-- ============ Seed market_prices — assurance santé (mutuelle) ============
-- Complète les catégories comparables. Règle (docs/04 §4) : NE JAMAIS inventer.
--
-- ⚠ DISPERSION FORTE : la cotisation d'une complémentaire santé dépend surtout
--   de l'ÂGE (une personne de 60 ans paie 2-3× une de 25 ans) et du niveau de
--   garanties. Une moyenne nationale reste donc indicative. On la stocke en
--   choix CONSERVATEUR (ne surévalue pas l'économie) et l'UI affiche
--   « à garanties comparables ». p25 laissé NULL (pas de source fiable → pas d'invention).
--
-- Base TTC / mensuelle (metric monthly_avg, cf. comparison.ts:metricFor).

insert into market_prices (category, region_code, metric, avg_value, p25_value, valid_from, source) values
  -- Complémentaire santé individuelle : cotisation moyenne ≈ 50 €/mois (moyenne
  --   nationale tous âges ; forte variabilité selon l'âge et les garanties).
  ('assurance_sante', 'FR', 'monthly_avg', 50.00, null, current_date,
   'Cotisation moyenne complémentaire santé individuelle France 2024-2025 ≈ 50 €/mois — DREES / observatoires mutuelles (indicatif, forte dispersion par âge)')
  -- eau : PAS de référence marché — non switchable (monopole local) + conso en m³
  --   absente du modèle facture. Analyse seule, aucune comparaison « changer ».
  -- banque : comparaison = frais de tenue de compte (annuels), pas un abonnement
  --   mensuel homogène. À modéliser proprement (métrique dédiée) avant de comparer ;
  --   en attendant, on affiche les banques en ligne « sans frais » comme offres.
;
