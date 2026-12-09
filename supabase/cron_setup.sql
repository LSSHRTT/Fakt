-- ============================================================================
-- Planification du rafraîchissement automatique des prix de référence.
-- À exécuter UNE FOIS dans Supabase → SQL Editor, APRÈS avoir activé les
-- extensions pg_cron et pg_net (Dashboard → Database → Extensions).
--
-- Ce job appelle la fonction Edge `refresh-market-prices` le 1er de chaque mois.
-- La fonction ne fabrique aucun prix : elle FETCH des sources officielles
-- (configurées via les secrets GAS_PRICE_SOURCE_URL / ELEC_PRICE_SOURCE_URL),
-- valide les valeurs, et signale les références périmées. Sans source, elle se
-- contente de surveiller la péremption (sans risque).
-- ============================================================================

-- 1) Activer les extensions (si pas déjà fait via le Dashboard).
create extension if not exists pg_cron;
create extension if not exists pg_net;

-- 2) (Ré)planifier le job : chaque lundi à 06:00 UTC (cf. migration 0031).
select cron.unschedule('refresh-market-prices-weekly')
  where exists (select 1 from cron.job where jobname = 'refresh-market-prices-weekly');

select cron.schedule(
  'refresh-market-prices-weekly',
  '0 6 * * 1',
  $$
  select net.http_post(
    url     := 'https://uwdmdgzjbkxhxyrwpjqe.supabase.co/functions/v1/refresh-market-prices',
    headers := '{"content-type":"application/json"}'::jsonb,
    body    := '{}'::jsonb
  );
  $$
);

-- Vérifier : select * from cron.job;
-- Historique : select * from cron.job_run_details order by start_time desc limit 10;
-- Lancer à la main pour tester : select net.http_post(
--   url := 'https://uwdmdgzjbkxhxyrwpjqe.supabase.co/functions/v1/refresh-market-prices',
--   headers := '{"content-type":"application/json"}'::jsonb, body := '{}'::jsonb);

-- ============================================================================
-- 3) Surveillance 24/7 des prix (Premium) : job HEBDOMADAIRE qui appelle la
--    fonction Edge `watch-prices`. Elle recompare la dernière facture de chaque
--    catégorie à la précédente et écrit une alerte dans `price_alerts` en cas
--    de hausse notable (dédupliquée -> aucun spam même en tournant souvent).
--    Si le secret WATCH_CRON_SECRET est posé côté fonction, ajoute l'en-tête
--    correspondant ci-dessous.
-- ============================================================================
select cron.unschedule('watch-prices-weekly')
  where exists (select 1 from cron.job where jobname = 'watch-prices-weekly');

select cron.schedule(
  'watch-prices-weekly',
  '0 7 * * 1',                       -- tous les lundis à 07:00 UTC
  $$
  select net.http_post(
    url     := 'https://uwdmdgzjbkxhxyrwpjqe.supabase.co/functions/v1/watch-prices',
    headers := '{"content-type":"application/json"}'::jsonb,
    body    := '{}'::jsonb
  );
  $$
);
