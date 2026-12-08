-- ============ Jobs cron : rafraîchissement des prix + surveillance 24/7 ============
-- Version « migration » de supabase/cron_setup.sql (aucun secret embarqué :
-- l'URL du projet est publique, les fonctions gèrent leur propre garde).
-- Idempotent, et TOLÉRANTE aux environnements sans pg_cron/pg_net (la CI valide
-- les migrations sur un Postgres nu) : hors Supabase, on ne planifie rien.

do $mig$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron')
     or not exists (select 1 from pg_available_extensions where name = 'pg_net') then
    raise notice '0021: pg_cron/pg_net indisponibles - planification ignoree (environnement de test)';
    return;
  end if;

  create extension if not exists pg_cron;
  create extension if not exists pg_net;

  -- 1) Prix de référence : le 1er de chaque mois à 06:00 UTC.
  if exists (select 1 from cron.job where jobname = 'refresh-market-prices-monthly') then
    perform cron.unschedule('refresh-market-prices-monthly');
  end if;
  perform cron.schedule(
    'refresh-market-prices-monthly',
    '0 6 1 * *',
    $job$
    select net.http_post(
      url     := 'https://uwdmdgzjbkxhxyrwpjqe.supabase.co/functions/v1/refresh-market-prices',
      headers := '{"content-type":"application/json"}'::jsonb,
      body    := '{}'::jsonb
    );
    $job$
  );

  -- 2) Surveillance des prix (Premium) : tous les lundis à 07:00 UTC.
  if exists (select 1 from cron.job where jobname = 'watch-prices-weekly') then
    perform cron.unschedule('watch-prices-weekly');
  end if;
  perform cron.schedule(
    'watch-prices-weekly',
    '0 7 * * 1',
    $job$
    select net.http_post(
      url     := 'https://uwdmdgzjbkxhxyrwpjqe.supabase.co/functions/v1/watch-prices',
      headers := '{"content-type":"application/json"}'::jsonb,
      body    := '{}'::jsonb
    );
    $job$
  );
end $mig$;
