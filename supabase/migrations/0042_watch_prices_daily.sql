-- ============ Premium « gardien de tes factures » : surveillance des hausses chaque jour ============
-- La détection des hausses (fonction watch-prices) passe de chaque lundi à chaque jour,
-- 07:10 UTC. Elle n'écrit plus d'alerte que pour les abonnés Premium (filtre dans la fonction).
-- Tolérante aux environnements sans pg_cron/pg_net (CI sur Postgres nu).

do $mig$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron')
     or not exists (select 1 from pg_available_extensions where name = 'pg_net') then
    raise notice '0042: pg_cron/pg_net indisponibles - planification ignoree (environnement de test)';
    return;
  end if;

  if exists (select 1 from cron.job where jobname = 'watch-prices-weekly') then
    perform cron.unschedule('watch-prices-weekly');
  end if;
  if exists (select 1 from cron.job where jobname = 'watch-prices-daily') then
    perform cron.unschedule('watch-prices-daily');
  end if;
  perform cron.schedule(
    'watch-prices-daily',
    '10 7 * * *',
    $job$
    select net.http_post(
      url     := 'https://uwdmdgzjbkxhxyrwpjqe.supabase.co/functions/v1/watch-prices',
      headers := '{"content-type":"application/json"}'::jsonb,
      body    := '{}'::jsonb
    );
    $job$
  );
end $mig$;
