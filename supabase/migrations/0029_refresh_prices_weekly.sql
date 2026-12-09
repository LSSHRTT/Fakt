-- ============ Prix de référence : rafraîchissement HEBDOMADAIRE ============
-- Avant : le 1er du mois. L'INSEE publie l'IPC vers le milieu du mois et la CRE
-- change ses tarifs à des dates variables : une fois par mois laissait jusqu'à
-- ~6 semaines de retard. Désormais chaque lundi à 06:00 UTC : un nouvel indice
-- ou un nouveau tarif est pris en compte dans les 7 jours. Sans risque : la
-- fonction recalcule toujours depuis l'ancre (pas de dérive) et n'écrit rien
-- si une source manque.
-- Idempotent et tolérante aux environnements sans pg_cron/pg_net (CI).

do $mig$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron')
     or not exists (select 1 from pg_available_extensions where name = 'pg_net') then
    raise notice '0029: pg_cron/pg_net indisponibles - planification ignoree (environnement de test)';
    return;
  end if;
  create extension if not exists pg_cron;
  create extension if not exists pg_net;

  if exists (select 1 from cron.job where jobname = 'refresh-market-prices-monthly') then
    perform cron.unschedule('refresh-market-prices-monthly');
  end if;
  if exists (select 1 from cron.job where jobname = 'refresh-market-prices-weekly') then
    perform cron.unschedule('refresh-market-prices-weekly');
  end if;
  perform cron.schedule(
    'refresh-market-prices-weekly',
    '0 6 * * 1',
    $job$
    select net.http_post(
      url     := 'https://uwdmdgzjbkxhxyrwpjqe.supabase.co/functions/v1/refresh-market-prices',
      headers := '{"content-type":"application/json"}'::jsonb,
      body    := '{}'::jsonb
    );
    $job$
  );
end $mig$;
