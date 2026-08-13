-- Fakt — notifications intelligentes Supabase (backend uniquement).
-- Toutes les créations sont idempotentes et les jobs sont ignorés quand
-- pg_cron/pg_net ne sont pas disponibles (Postgres nu de CI).

-- ============ Types ============
do $$ begin
  create type smart_alert_type as enum (
    'price_increase',
    'savings_opportunity',
    'contract_deadline',
    'bill_expected',
    'monthly_digest',
    'letter_followup',
    'quota_reset'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type alert_digest_frequency as enum ('immediate', 'daily', 'weekly', 'monthly', 'off');
exception when duplicate_object then null; end $$;

do $$ begin
  create type alert_lifecycle_status as enum (
    'pending', 'queued', 'sent', 'read', 'dismissed', 'actioned', 'failed', 'skipped'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type push_platform as enum ('ios', 'android', 'web');
exception when duplicate_object then null; end $$;

-- ============ Préférences utilisateur ============
create table if not exists notification_preferences (
  user_id                    uuid primary key references auth.users(id) on delete cascade,
  enabled_types              smart_alert_type[] not null default array[
    'price_increase', 'savings_opportunity', 'contract_deadline',
    'bill_expected', 'monthly_digest', 'letter_followup', 'quota_reset'
  ]::smart_alert_type[],
  digest_frequency           alert_digest_frequency not null default 'immediate',
  scan_reminders_enabled     boolean not null default true,
  deadline_reminders_enabled boolean not null default true,
  price_threshold_percent    numeric(7,2) not null default 5
    check (price_threshold_percent between 0 and 1000),
  price_threshold_amount     numeric(12,2) not null default 1
    check (price_threshold_amount >= 0),
  quiet_hours_start          time,
  quiet_hours_end            time,
  timezone                   text not null default 'UTC' check (length(timezone) between 1 and 100),
  created_at                 timestamptz not null default now(),
  updated_at                 timestamptz not null default now(),
  check ((quiet_hours_start is null) = (quiet_hours_end is null))
);

create or replace function public.validate_notification_timezone()
returns trigger language plpgsql set search_path = public, pg_catalog as $$
begin
  if not exists (select 1 from pg_timezone_names where name = new.timezone) then
    raise exception 'invalid timezone';
  end if;
  return new;
end $$;
drop trigger if exists validate_notification_timezone on notification_preferences;
create trigger validate_notification_timezone
  before insert or update of timezone on notification_preferences
  for each row execute function public.validate_notification_timezone();

-- ============ Appareils push ============
create table if not exists device_tokens (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references auth.users(id) on delete cascade,
  token          text not null check (length(token) between 16 and 4096),
  platform       push_platform not null,
  is_active      boolean not null default true,
  last_seen_at   timestamptz not null default now(),
  invalidated_at timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (user_id, platform, token),
  unique (platform, token)
);
create index if not exists device_tokens_active_user_idx
  on device_tokens (user_id, platform) where is_active;

-- En cas de changement de compte sur un même appareil, cette RPC atomique
-- transfère le token présenté par l'app sans exposer les tokens d'autres users.
create or replace function public.register_device_token(
  p_token text,
  p_platform push_platform
)
returns device_tokens
language plpgsql security definer set search_path = public as $$
declare
  current_user_id uuid := auth.uid();
  registered device_tokens;
begin
  if current_user_id is null then raise exception 'authentication required'; end if;
  if length(p_token) < 16 or length(p_token) > 4096 then raise exception 'invalid token'; end if;

  insert into device_tokens (user_id, token, platform, is_active, last_seen_at, invalidated_at)
  values (current_user_id, p_token, p_platform, true, now(), null)
  on conflict (platform, token) do update
    set user_id = excluded.user_id,
        is_active = true,
        last_seen_at = now(),
        invalidated_at = null,
        updated_at = now()
  returning * into registered;

  -- Borne stricte : au plus 10 installations conservées par compte. Le token
  -- tout juste enregistré est le plus récent et ne peut donc pas être supprimé.
  delete from device_tokens
   where user_id = current_user_id
     and id in (
       select id from device_tokens
        where user_id = current_user_id
        order by last_seen_at desc, created_at desc
        offset 10
     );
  return registered;
end $$;
revoke all on function public.register_device_token(text, push_platform) from public;
grant execute on function public.register_device_token(text, push_platform) to authenticated;

-- Révocation idempotente utilisable après une déconnexion hors ligne. Le token
-- APNs/FCM est un secret à forte entropie ; cette RPC ne révèle aucune ligne et
-- ne permet qu'une suppression, jamais une lecture ou un transfert.
create or replace function public.revoke_device_token(
  p_token text,
  p_platform push_platform
)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if length(p_token) < 16 or length(p_token) > 4096 then return; end if;
  delete from device_tokens where token = p_token and platform = p_platform;
end $$;
revoke all on function public.revoke_device_token(text, push_platform) from public;
grant execute on function public.revoke_device_token(text, push_platform) to anon, authenticated;

-- ============ Alertes génériques ============
create or replace function public.is_allowed_alert_deep_link(value text)
returns boolean language sql immutable as $$
  select value ~ '^/(|scan|alertes|premium|notifications)(\?[A-Za-z0-9_=&%.-]+)?$'
$$;

create table if not exists alerts (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references auth.users(id) on delete cascade,
  type            smart_alert_type not null,
  idempotency_key text not null check (length(idempotency_key) between 1 and 240),
  title           text not null check (length(title) between 1 and 180),
  body            text not null check (length(body) between 1 and 1000),
  deep_link       text not null default '/alertes'
    check (public.is_allowed_alert_deep_link(deep_link)),
  refs            jsonb not null default '{}'::jsonb check (jsonb_typeof(refs) = 'object'),
  payload         jsonb not null default '{}'::jsonb check (jsonb_typeof(payload) = 'object'),
  status          alert_lifecycle_status not null default 'pending',
  scheduled_for   timestamptz not null default now(),
  expires_at      timestamptz,
  attempt_count   integer not null default 0 check (attempt_count >= 0),
  generated_at    timestamptz not null default now(),
  queued_at       timestamptz,
  sent_at         timestamptz,
  read_at         timestamptz,
  dismissed_at    timestamptz,
  actioned_at     timestamptz,
  failed_at       timestamptz,
  suppressed_at   timestamptz,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  unique (user_id, type, idempotency_key),
  check (expires_at is null or expires_at > generated_at)
);
create index if not exists alerts_dispatch_idx
  on alerts (scheduled_for, created_at) where status = 'pending';
create index if not exists alerts_user_feed_idx on alerts (user_id, created_at desc);

-- Claim concurrent : SKIP LOCKED évite qu'un second dispatcher livre le même lot.
create or replace function public.claim_pending_alerts(p_limit integer default 100)
returns setof alerts
language plpgsql security definer set search_path = public as $$
begin
  update alerts
     set status = 'failed', failed_at = now(), updated_at = now()
   where status in ('pending', 'queued') and expires_at <= now();

  -- Une exécution interrompue après le dernier claim ne doit jamais laisser
  -- l'alerte bloquée indéfiniment en queued.
  update alerts
     set status = 'failed', failed_at = now(), updated_at = now()
   where status = 'queued'
     and attempt_count >= 5
     and updated_at < now() - interval '15 minutes';

  return query
  with candidates as (
    select id
      from alerts
     where (status = 'pending' or (status = 'queued' and updated_at < now() - interval '15 minutes'))
       and scheduled_for <= now()
       and read_at is null
       and dismissed_at is null
       and (expires_at is null or expires_at > now())
       and attempt_count < 5
     order by scheduled_for, created_at
     for update skip locked
     limit least(greatest(p_limit, 1), 500)
  )
  update alerts a
     set status = 'queued', queued_at = now(), attempt_count = a.attempt_count + 1,
         updated_at = now()
    from candidates c
   where a.id = c.id
  returning a.*;
end $$;
revoke all on function public.claim_pending_alerts(integer) from public;
grant execute on function public.claim_pending_alerts(integer) to service_role;

create table if not exists alert_deliveries (
  id                  uuid primary key default gen_random_uuid(),
  alert_id            uuid not null references alerts(id) on delete cascade,
  device_token_id     uuid references device_tokens(id) on delete set null,
  platform            push_platform not null,
  provider            text not null check (provider in ('apns', 'fcm')),
  attempt_number      integer not null check (attempt_number > 0),
  status              text not null check (status in ('sent', 'failed', 'skipped')),
  provider_status     integer,
  provider_message_id text,
  error_code          text,
  error_detail        text,
  attempted_at        timestamptz not null default now(),
  delivered_at        timestamptz,
  unique (alert_id, device_token_id, attempt_number)
);
create index if not exists alert_deliveries_alert_idx
  on alert_deliveries (alert_id, attempted_at desc);

-- ============ Économies réellement confirmées ============
create table if not exists confirmed_savings (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references auth.users(id) on delete cascade,
  action_id      uuid not null references savings_actions(id) on delete cascade,
  amount         numeric(12,2) not null check (amount >= 0),
  currency       text not null default 'EUR' check (currency ~ '^[A-Z]{3}$'),
  period_start   date,
  period_end     date,
  evidence       jsonb not null default '{}'::jsonb check (jsonb_typeof(evidence) = 'object'),
  confirmed_at   timestamptz not null default now(),
  created_at     timestamptz not null default now(),
  unique (user_id, action_id),
  check (period_end is null or period_start is null or period_end >= period_start)
);

create or replace function public.validate_confirmed_saving_owner()
returns trigger language plpgsql set search_path = public as $$
begin
  if not exists (
    select 1 from savings_actions sa
     where sa.id = new.action_id and sa.user_id = new.user_id
  ) then
    raise exception 'action_id does not belong to user_id';
  end if;
  return new;
end $$;
drop trigger if exists validate_confirmed_saving_owner on confirmed_savings;
create trigger validate_confirmed_saving_owner
  before insert or update on confirmed_savings
  for each row execute function public.validate_confirmed_saving_owner();

-- Suivi séparé et compatible : generated_letters reste inchangée.
create table if not exists letter_followups (
  id                  uuid primary key default gen_random_uuid(),
  user_id             uuid not null references auth.users(id) on delete cascade,
  generated_letter_id uuid not null references generated_letters(id) on delete cascade,
  status              text not null default 'pending'
    check (status in ('pending', 'completed', 'dismissed')),
  follow_up_at        timestamptz not null,
  completed_at        timestamptz,
  metadata            jsonb not null default '{}'::jsonb check (jsonb_typeof(metadata) = 'object'),
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  unique (generated_letter_id, follow_up_at)
);
create index if not exists letter_followups_pending_idx
  on letter_followups (follow_up_at) where status = 'pending';

create or replace function public.validate_letter_followup_owner()
returns trigger language plpgsql set search_path = public as $$
begin
  if not exists (
    select 1 from generated_letters gl
     where gl.id = new.generated_letter_id and gl.user_id = new.user_id
  ) then
    raise exception 'generated_letter_id does not belong to user_id';
  end if;
  return new;
end $$;
drop trigger if exists validate_letter_followup_owner on letter_followups;
create trigger validate_letter_followup_owner
  before insert or update on letter_followups
  for each row execute function public.validate_letter_followup_owner();

-- ============ Historique de prix append-only ============
-- market_prices conserve son contrat de table « courante » ; chaque INSERT,
-- UPDATE ou DELETE est audité ici afin de ne casser aucun consommateur existant.
create table if not exists market_price_history (
  id              uuid primary key default gen_random_uuid(),
  market_price_id uuid,
  category        bill_category not null,
  region_code     text,
  metric          text not null,
  avg_value       numeric(12,5) not null,
  p25_value       numeric(12,5),
  currency        text not null,
  valid_from      date not null,
  source          text,
  operation       text not null check (operation in ('backfill', 'insert', 'update', 'delete')),
  recorded_at     timestamptz not null default now()
);
create index if not exists market_price_history_lookup_idx
  on market_price_history (category, region_code, metric, valid_from desc, recorded_at desc);

insert into market_price_history (
  market_price_id, category, region_code, metric, avg_value, p25_value,
  currency, valid_from, source, operation
)
select mp.id, mp.category, mp.region_code, mp.metric, mp.avg_value, mp.p25_value,
       mp.currency, mp.valid_from, mp.source, 'backfill'
  from market_prices mp
 where not exists (
   select 1 from market_price_history h
    where h.market_price_id = mp.id and h.operation = 'backfill'
 );

create or replace function public.audit_market_price_history()
returns trigger language plpgsql set search_path = public as $$
declare row_data market_prices%rowtype;
begin
  if tg_op = 'DELETE' then row_data := old; else row_data := new; end if;
  if tg_op = 'UPDATE' and new is not distinct from old then return new; end if;

  insert into market_price_history (
    market_price_id, category, region_code, metric, avg_value, p25_value,
    currency, valid_from, source, operation
  ) values (
    row_data.id, row_data.category, row_data.region_code, row_data.metric,
    row_data.avg_value, row_data.p25_value, row_data.currency,
    row_data.valid_from, row_data.source, lower(tg_op)
  );
  if tg_op = 'DELETE' then return old; else return new; end if;
end $$;
drop trigger if exists audit_market_price_history on market_prices;
create trigger audit_market_price_history
  after insert or update or delete on market_prices
  for each row execute function public.audit_market_price_history();

create or replace function public.prevent_market_price_history_mutation()
returns trigger language plpgsql as $$
begin
  raise exception 'market_price_history is append-only';
end $$;
drop trigger if exists market_price_history_append_only on market_price_history;
create trigger market_price_history_append_only
  before update or delete on market_price_history
  for each row execute function public.prevent_market_price_history_mutation();

-- ============ RLS ============
alter table notification_preferences enable row level security;
alter table device_tokens enable row level security;
alter table alerts enable row level security;
alter table alert_deliveries enable row level security;
alter table confirmed_savings enable row level security;
alter table letter_followups enable row level security;
alter table market_price_history enable row level security;

drop policy if exists own_preferences on notification_preferences;
create policy own_preferences on notification_preferences for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists own_device_tokens on device_tokens;
drop policy if exists own_device_tokens_read on device_tokens;
create policy own_device_tokens_read on device_tokens for select
  using (auth.uid() = user_id);
drop policy if exists own_device_tokens_delete on device_tokens;
create policy own_device_tokens_delete on device_tokens for delete
  using (auth.uid() = user_id);
drop policy if exists own_alerts_read on alerts;
create policy own_alerts_read on alerts for select using (auth.uid() = user_id);
drop policy if exists own_delivery_audit_read on alert_deliveries;
create policy own_delivery_audit_read on alert_deliveries for select using (
  exists (select 1 from alerts a where a.id = alert_id and a.user_id = auth.uid())
);
drop policy if exists own_confirmed_savings on confirmed_savings;
drop policy if exists own_confirmed_savings_read on confirmed_savings;
create policy own_confirmed_savings_read on confirmed_savings for select
  using (auth.uid() = user_id);
drop policy if exists own_letter_followups on letter_followups;
create policy own_letter_followups on letter_followups for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists read_market_price_history on market_price_history;
create policy read_market_price_history on market_price_history for select using (true);

-- Le client ne peut modifier que le cycle de lecture via cette RPC.
create or replace function public.mark_own_alert(p_alert_id uuid, p_action text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if p_action not in ('read', 'dismiss', 'action') then
    raise exception 'invalid alert action';
  end if;

  update alerts
     set status = case
                    when status = 'pending' then 'skipped'::alert_lifecycle_status
                    else status
                  end,
         read_at = case
                     when p_action in ('read', 'dismiss', 'action')
                       then coalesce(read_at, now())
                     else read_at
                   end,
         dismissed_at = case when p_action = 'dismiss' then coalesce(dismissed_at, now()) else dismissed_at end,
         actioned_at = case when p_action = 'action' then coalesce(actioned_at, now()) else actioned_at end,
         updated_at = now()
   where id = p_alert_id and user_id = auth.uid();
  if not found then raise exception 'alert not found'; end if;
end $$;
revoke all on function public.mark_own_alert(uuid, text) from public;
grant execute on function public.mark_own_alert(uuid, text) to authenticated;

-- ============ Jobs cron idempotents ============
do $migration$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron')
     or not exists (select 1 from pg_available_extensions where name = 'pg_net') then
    raise notice '0024: pg_cron/pg_net indisponibles - planification ignoree (CI)';
    return;
  end if;

  create extension if not exists pg_cron;
  create extension if not exists pg_net;

  if exists (select 1 from cron.job where jobname = 'generate-smart-alerts-hourly') then
    perform cron.unschedule('generate-smart-alerts-hourly');
  end if;
  perform cron.schedule(
    'generate-smart-alerts-hourly',
    '17 * * * *',
    $job$
    select net.http_post(
      url := rtrim(coalesce(
        (select decrypted_secret from vault.decrypted_secrets where name = 'project_url' limit 1),
        current_setting('app.settings.api_external_url', true)
      ), '/') || '/functions/v1/generate-smart-alerts',
      headers := jsonb_build_object(
        'content-type', 'application/json',
        'x-cron-secret', coalesce(
          (select decrypted_secret from vault.decrypted_secrets where name = 'smart_alerts_cron_secret' limit 1),
          ''
        )
      ),
      body := '{}'::jsonb
    );
    $job$
  );

  if exists (select 1 from cron.job where jobname = 'dispatch-smart-alerts') then
    perform cron.unschedule('dispatch-smart-alerts');
  end if;
  perform cron.schedule(
    'dispatch-smart-alerts',
    '*/5 * * * *',
    $job$
    select net.http_post(
      url := rtrim(coalesce(
        (select decrypted_secret from vault.decrypted_secrets where name = 'project_url' limit 1),
        current_setting('app.settings.api_external_url', true)
      ), '/') || '/functions/v1/dispatch-alerts',
      headers := jsonb_build_object(
        'content-type', 'application/json',
        'x-cron-secret', coalesce(
          (select decrypted_secret from vault.decrypted_secrets where name = 'smart_alerts_cron_secret' limit 1),
          ''
        )
      ),
      body := '{"limit":10}'::jsonb
    );
    $job$
  );
end $migration$;
