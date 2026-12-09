-- Rappels d'engagement : relances Premium (gratuits avec accord) et rappels de
-- scan (gratuits sans accord et Premium). Logique : functions/_shared/engagement.ts.
-- Idempotente.

-- Nouveaux types d'alerte. ADD VALUE est accepté dans une transaction tant que
-- la nouvelle valeur n'y est pas utilisée (PostgreSQL 12+).
alter type smart_alert_type add value if not exists 'premium_nudge';
alter type smart_alert_type add value if not exists 'scan_reminder';

-- Accord explicite pour les notifications commerciales (App Store 4.5.4) :
-- désactivé par défaut, activé seulement quand l'utilisateur l'accepte dans l'app.
alter table notification_preferences
  add column if not exists marketing_opt_in boolean not null default false;
alter table notification_preferences
  add column if not exists marketing_opt_in_at timestamptz;

-- Date de l'accord tenue à jour par la base, jamais par l'app.
create or replace function public.stamp_marketing_opt_in()
returns trigger language plpgsql set search_path = public, pg_catalog as $$
begin
  if new.marketing_opt_in and (tg_op = 'INSERT' or not old.marketing_opt_in) then
    new.marketing_opt_in_at := now();
  elsif not new.marketing_opt_in then
    new.marketing_opt_in_at := null;
  elsif tg_op = 'UPDATE' then
    new.marketing_opt_in_at := old.marketing_opt_in_at;
  end if;
  return new;
end $$;
drop trigger if exists stamp_marketing_opt_in on notification_preferences;
create trigger stamp_marketing_opt_in
  before insert or update of marketing_opt_in on notification_preferences
  for each row execute function public.stamp_marketing_opt_in();

-- Le calcul du plafond hebdomadaire lit les rappels récents par type. Pas de
-- filtre sur les nouveaux types : ils ne peuvent pas servir dans la même
-- transaction que leur création.
create index if not exists alerts_user_type_recent_idx
  on alerts (user_id, type, created_at desc);
