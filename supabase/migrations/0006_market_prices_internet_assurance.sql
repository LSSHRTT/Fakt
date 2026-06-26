-- ============ Seed market_prices — internet box + assurances (sources juin 2026) ============
-- Complète 0003 (qui laissait ces catégories « À RENSEIGNER »).
-- Règle (docs/04 §4) : NE JAMAIS inventer. Chaque ligne est sourcée publiquement.
--
-- BASE TTC (important, docs/04 §2 « économie jamais surévaluée ») :
--   La facture de l'utilisateur (subscription_monthly / total) est en TTC.
--   On stocke donc des références TTC. L'ARCEP publie en HT -> on convertit ×1,20 (TVA 20 %).
--   Si la réf était stockée HT (< TTC), la comparaison surévaluerait l'économie. À éviter.
--
-- Métrique : 'monthly_avg' (€/mois TTC) pour télécom et assurances (cf. comparison.ts:metricFor).

insert into market_prices (category, region_code, metric, avg_value, p25_value, valid_from, source) values
  -- Internet box : facture mensuelle moyenne ARCEP 2025 = 37 €/mois HT (stable) -> 44,40 € TTC.
  ('telecom_internet', 'FR', 'monthly_avg', 44.40, null, current_date,
   'ARCEP Observatoire marchés 2025 (T1-T4) : 37 €/mois HT par abonnement HD/THD fixe, converti TTC (×1,20)'),

  -- Assurance habitation : prix moyen national 2025 ≈ 200-206 €/an -> ~17 €/mois.
  --   Dispersion réelle (appartement ~216 €/an, maison ~372 €/an) : valeur nationale conservatrice.
  ('assurance_habitation', 'FR', 'monthly_avg', 17.00, null, current_date,
   'Prix moyen MRH France 2025 ≈ 204 €/an — Meilleurtaux/LesFurets/LegAssur (moyenne nationale)'),

  -- Assurance auto : sources 2025 dispersées (600 → 795 €/an selon méthodo et garanties).
  --   ⚠ docs/04 §1 : le prix seul ne suffit pas (niveau de garanties). On retient la fourchette
  --   HAUTE sourcée (≈ 750 €/an = 62,50 €/mois) -> choix conservateur (ne surévalue pas l'économie).
  ('assurance_auto', 'FR', 'monthly_avg', 62.50, null, current_date,
   'Prix moyen assurance auto France 2025 ≈ 751 €/an — Assurland (fourchette haute, choix conservateur)')
;
