-- Les identifiants de groupe du Radar restent opaques. Le client fournit les
-- UUID de ses factures, jamais les noms ni les numéros de contrat. La suppression
-- d'une facture ou du compte supprime aussi les liens devenus inutiles.
create table if not exists public.radar_archive_bills (
  user_id uuid not null references auth.users(id) on delete cascade,
  bill_id uuid not null references public.bills(id) on delete cascade,
  group_id text not null check (group_id ~ '^[0-9a-f]{64}$'),
  primary key (user_id, bill_id)
);
create index if not exists radar_archive_group_idx
  on public.radar_archive_bills (user_id, group_id);
create index if not exists radar_archive_bill_idx on public.radar_archive_bills (bill_id);

alter table public.radar_archive_bills enable row level security;
-- 0027 accorde des droits par défaut, y compris sur les nouvelles fonctions.
revoke all on public.radar_archive_bills from public, anon, authenticated, service_role;
grant select on public.radar_archive_bills to service_role;

-- Le rappel de série a besoin de TOUS les scans, même d'un ancien contrat.
-- Les deux surveillances, elles, utilisent les seules lignes non archivées.
create or replace view public.radar_watch_bills with (security_invoker = true) as
select b.*, (a.bill_id is not null) as radar_archived
from public.bills b
left join public.radar_archive_bills a on a.user_id = b.user_id and a.bill_id = b.id;
revoke all on public.radar_watch_bills from public, anon, authenticated, service_role;
grant select on public.radar_watch_bills to service_role;

-- Résultat JSON unique pour éviter la pagination implicite de PostgREST.
create or replace function public.get_radar_archives()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(g order by g.group_id), '[]'::jsonb)
  from (
    select a.group_id, array_agg(a.bill_id order by a.bill_id) as bill_ids
      from public.radar_archive_bills a
      where a.user_id = auth.uid()
      group by a.group_id
  ) g;
$$;
revoke all on function public.get_radar_archives() from public, anon, authenticated, service_role;
grant execute on function public.get_radar_archives() to authenticated;

-- Un ancien message price_increase n'a que current_bill_id. Les nouveaux
-- messages mémorisent aussi la facture précédente, à exclure au même titre.
create or replace function public.radar_alert_archived(p_user_id uuid, p_refs jsonb)
returns boolean language sql stable security invoker set search_path = '' as $$
  select exists (
    select 1 from public.radar_archive_bills a
     where a.user_id = p_user_id
       and a.bill_id::text in (p_refs->>'bill_id', p_refs->>'current_bill_id', p_refs->>'previous_bill_id')
  );
$$;
revoke all on function public.radar_alert_archived(uuid,jsonb) from public, anon, authenticated, service_role;
grant execute on function public.radar_alert_archived(uuid,jsonb) to service_role;

create or replace function public.set_radar_archive(
  p_group_id text, p_bill_ids uuid[], p_archived boolean, p_only_if_archived boolean default false
) returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_ids uuid[];
  v_count integer;
begin
  if v_user is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;
  if p_group_id is null or p_group_id !~ '^[0-9a-f]{64}$'
     or p_archived is null or p_only_if_archived is null
     or p_bill_ids is null or cardinality(p_bill_ids) > 1000
     or (p_archived and cardinality(p_bill_ids) = 0) then
    raise exception 'invalid archive request' using errcode = '22023';
  end if;

  -- Un seul auteur à la fois par compte. Une synchronisation tardive ne
  -- doit jamais ressusciter une archive restaurée sur un autre appareil.
  perform pg_advisory_xact_lock(hashtextextended(v_user::text, 0));
  if not p_archived then
    delete from public.radar_archive_bills where user_id = v_user and group_id = p_group_id;
    return true;
  end if;
  if p_only_if_archived and not exists (
    select 1 from public.radar_archive_bills where user_id = v_user and group_id = p_group_id
  ) then
    return false;
  end if;

  -- Refuser le lot entier si une facture est absente, invalide ou étrangère.
  v_ids := array(select distinct id from unnest(p_bill_ids) as u(id));
  perform b.id from public.bills b
   where b.user_id = v_user and b.id = any(v_ids)
   order by b.id for key share;
  get diagnostics v_count = row_count;
  if v_count <> cardinality(v_ids) then
    raise exception 'invalid bill selection' using errcode = '42501';
  end if;

  -- Union avec les pages déjà synchronisées. En cas de correction de la
  -- facture, elle reste rattachée à un seul groupe.
  insert into public.radar_archive_bills as a (user_id, bill_id, group_id)
    select v_user, id, p_group_id from unnest(v_ids) as u(id)
    on conflict (user_id, bill_id) do update set group_id = excluded.group_id
    where a.group_id <> excluded.group_id;

  update public.alerts a
     set status = 'skipped', suppressed_at = now(), updated_at = now()
   where a.user_id = v_user and a.status in ('pending','queued')
     and public.radar_alert_archived(a.user_id, a.refs);
  update public.price_alerts
     set status = 'dismissed'
   where user_id = v_user and current_bill_id = any(v_ids) and status = 'new';
  return true;
end;
$$;
revoke all on function public.set_radar_archive(text,uuid[],boolean,boolean) from public, anon, authenticated, service_role;
grant execute on function public.set_radar_archive(text,uuid[],boolean,boolean) to authenticated;

-- Couvrir un cron commencé avant l'archivage ainsi que les réessais. Une
-- restauration ne rejoue pas les notifications déjà écartées.
create or replace function public.radar_filter_alert()
returns trigger language plpgsql security invoker set search_path = '' as $$
begin
  if public.radar_alert_archived(new.user_id, new.refs) then
    new.status := 'skipped';
    new.suppressed_at := now();
  end if;
  return new;
end;
$$;
revoke all on function public.radar_filter_alert() from public, anon, authenticated, service_role;
drop trigger if exists radar_filter_alert on public.alerts;
create trigger radar_filter_alert
  before insert or update of status, refs on public.alerts for each row
  when (new.status in ('pending','queued'))
  execute function public.radar_filter_alert();

-- Le flux historique ne mémorise que la facture courante. Une insertion
-- tardive ne doit pas faire réapparaître une hausse sur un contrat archivé.
create or replace function public.radar_filter_price_alert()
returns trigger language plpgsql security invoker set search_path = '' as $$
begin
  if exists (
    select 1 from public.radar_archive_bills
     where user_id = new.user_id and bill_id = new.current_bill_id
  ) then
    return null;
  end if;
  return new;
end;
$$;
revoke all on function public.radar_filter_price_alert() from public, anon, authenticated, service_role;
drop trigger if exists radar_filter_price_alert on public.price_alerts;
create trigger radar_filter_price_alert before insert on public.price_alerts
  for each row when (new.status = 'new' and new.current_bill_id is not null)
  execute function public.radar_filter_price_alert();

-- La fonction existante de réservation des envois est interne au dispatcher.
revoke all on function public.claim_pending_alerts(integer) from public, anon, authenticated;
grant execute on function public.claim_pending_alerts(integer) to service_role;
