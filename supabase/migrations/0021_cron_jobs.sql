-- ============ Jobs cron : rafraîchissement des prix + surveillance 24/7 ============
-- Version « migration » de supabase/cron_setup.sql (aucun secret embarqué :
-- l'URL du projet est publique, les fonctions gèrent leur propre garde).
-- Idempotent : unschedule si le job existe déjà, puis (re)schedule.

create extension if not exists pg_cron;
create extension if not exists pg_net;

-- 1) Prix de référence : le 1er de chaque mois à 06:00 UTC.
select cron.unschedule('refresh-market-prices-monthly')
  where exists (select 1 from cron.job where jobname = 'refresh-market-prices-monthly');

select cron.schedule(
  'refresh-market-prices-monthly',
  '0 6 1 * *',
  $$
  select net.http_post(
    url     := 'https://oekfkpqxacliyzxzisbm.supabase.co/functions/v1/refresh-market-prices',
    headers := '{"content-type":"application/json"}'::jsonb,
    body    := '{}'::jsonb
  );
  $$
);

-- 2) Surveillance des prix (Premium) : tous les lundis à 07:00 UTC.
select cron.unschedule('watch-prices-weekly')
  where exists (select 1 from cron.job where jobname = 'watch-prices-weekly');

select cron.schedule(
  'watch-prices-weekly',
  '0 7 * * 1',
  $$
  select net.http_post(
    url     := 'https://oekfkpqxacliyzxzisbm.supabase.co/functions/v1/watch-prices',
    headers := '{"content-type":"application/json"}'::jsonb,
    body    := '{}'::jsonb
  );
  $$
);
