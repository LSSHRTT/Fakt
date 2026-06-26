-- ============ Correctif : base TTC du prix mobile (audit de 0003) ============
-- 0003 stockait 17,88 €/mois pour telecom_mobile sans préciser la base fiscale.
--
-- Audit (juin 2026) : l'ARCEP exprime ses montants en HT ; « la facture mensuelle
-- moyenne d'un forfait mobile s'établit à 17,88 € au T4 2025 » est un montant de
-- revenu opérateur (HT). Or :
--   - la facture de l'utilisateur (subscription_monthly / total) est en TTC,
--   - les autres références sont en TTC (énergie, et internet/assurances dans 0006).
-- Stocker une référence HT (< TTC) ferait paraître le marché moins cher qu'il ne l'est
-- et SUREVALUERAIT l'économie -> interdit (docs/04 §2 « économie jamais surévaluée »).
--
-- Conversion : 17,88 HT × 1,20 (TVA 20 %) = 21,46 €/mois TTC.
update market_prices
   set avg_value  = 21.46,
       valid_from = current_date,
       source     = 'ARCEP Observatoire T4 2025 : facture mobile moyenne 17,88 €/mois HT, convertie TTC (×1,20)'
 where category = 'telecom_mobile'
   and metric = 'monthly_avg'
   and region_code = 'FR';
