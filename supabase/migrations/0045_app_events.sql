-- ============ Mesures d'usage (entonnoir : ouverture → scan → résultat → Premium) ============
-- Une ligne par étape clé. Aucune donnée de facture ni montant précis : seulement le nom
-- de l'étape et quelques infos (catégorie, économie oui/non, source). Aucun lien avec le compte :
-- seul un identifiant d'installation aléatoire (renouvelé tous les 13 mois) relie les étapes
-- (mesure d'audience interne, conditions d'exemption de consentement de la CNIL).
-- L'app peut seulement INSÉRER ses propres lignes ; personne ne peut les relire depuis l'app
-- (lecture réservée au service / au bilan hebdomadaire). Purge automatique après 13 mois.

create table if not exists public.app_events (
  id         bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  install_id uuid not null,
  event      text not null check (event in (
    'app_open','login_code_sent','login_success','onboarding_done',
    'scan_started','scan_succeeded','scan_failed','result_viewed','link_opened',
    'paywall_viewed','purchase_started','purchase_result','share_done','alerts_enabled'
  )),
  props      jsonb not null default '{}'::jsonb check (pg_column_size(props) <= 1000),
  platform   text check (platform in ('ios','android','other'))
);

create index if not exists app_events_created_idx on public.app_events (created_at);
create index if not exists app_events_event_idx on public.app_events (event, created_at);

alter table public.app_events enable row level security;

drop policy if exists app_events_insert on public.app_events;
create policy app_events_insert on public.app_events
  for insert to anon, authenticated
  with check (true);

revoke all on public.app_events from anon, authenticated;
grant insert on public.app_events to anon, authenticated;

-- Entonnoir des 7 derniers jours : nombre d'installations distinctes par étape.
create or replace view public.analytics_funnel_7d with (security_invoker = true) as
select e.event,
       count(distinct e.install_id) as installations,
       count(*) as total
from public.app_events e
where e.created_at >= now() - interval '7 days'
group by e.event;

revoke all on public.analytics_funnel_7d from anon, authenticated;

do $mig$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice '0045: pg_cron indisponible - purge non planifiee (environnement de test)';
    return;
  end if;
  if exists (select 1 from cron.job where jobname = 'purge-app-events') then
    perform cron.unschedule('purge-app-events');
  end if;
  perform cron.schedule('purge-app-events', '20 3 * * 0',
    $job$ delete from public.app_events where created_at < now() - interval '13 months'; $job$);
end
$mig$;
