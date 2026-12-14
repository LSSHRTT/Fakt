-- ============ Notifications : plus jamais de rafale ============
-- Cas réel (14 déc.) : en activant les notifications, un utilisateur a reçu 8
-- « Économie repérée » d'un coup. C'étaient des alertes créées par l'ancienne
-- version de generate-smart-alerts, restées « pending » faute d'iPhone inscrit,
-- puis toutes envoyées dès que le jeton est arrivé.
--
-- 1. Nettoyage : les alertes en attente de plus de 48 h sont abandonnées
--    (« skipped »), ainsi que toutes celles de l'ancien type « Économie repérée ».
-- 2. claim_pending_alerts :
--    - une alerte en attente depuis plus de 48 h n'est plus envoyée (périmée) ;
--    - au plus UNE alerte par personne et par passage ;
--    - et pas plus d'une notification par personne toutes les 6 heures.

update alerts
   set status = 'skipped', suppressed_at = now(), updated_at = now()
 where status in ('pending', 'queued')
   and (created_at < now() - interval '48 hours' or title = 'Économie repérée');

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

  -- Périmée : une alerte qui attend depuis plus de 48 h n'a plus de sens.
  update alerts
     set status = 'skipped', suppressed_at = now(), updated_at = now()
   where status = 'pending'
     and coalesce(scheduled_for, created_at) < now() - interval '48 hours';

  return query
  with eligible as (
    select a.id, a.user_id,
           row_number() over (partition by a.user_id order by a.scheduled_for, a.created_at) as rn
      from alerts a
     where (a.status = 'pending' or (a.status = 'queued' and a.updated_at < now() - interval '15 minutes'))
       and a.scheduled_for <= now()
       and a.read_at is null
       and a.dismissed_at is null
       and (a.expires_at is null or a.expires_at > now())
       and a.attempt_count < 5
       and not exists (
         select 1 from alerts s
          where s.user_id = a.user_id
            and s.sent_at > now() - interval '6 hours'
       )
  ),
  candidates as (
    select a.id
      from alerts a
      join eligible e on e.id = a.id and e.rn = 1
     order by a.scheduled_for, a.created_at
     for update of a skip locked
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
