-- ============ Réponses de la personne sur sa facture ============
-- Quand la facture n'écrit pas la technologie de la box, la puissance ou la
-- consommation annuelle, l'app pose la question. La réponse complète la lecture
-- sans l'écraser. La personne écrit seulement sur ses factures (RLS « own_rows »).
alter table public.bills add column if not exists user_facts jsonb not null default '{}'::jsonb;

-- Petit objet JSON, jamais un document. Le contenu est revérifié à la lecture.
alter table public.bills drop constraint if exists bills_user_facts_check;
alter table public.bills add constraint bills_user_facts_check
  check (jsonb_typeof(user_facts) = 'object' and octet_length(user_facts::text) <= 2000);

-- La vue de surveillance fige la liste des colonnes de `bills` : la recréer pour
-- que les alertes suivent les mêmes réponses. Mêmes droits que dans 0044.
drop view if exists public.radar_watch_bills;
create view public.radar_watch_bills with (security_invoker = true) as
select b.*, (a.bill_id is not null) as radar_archived
from public.bills b
left join public.radar_archive_bills a on a.user_id = b.user_id and a.bill_id = b.id;
revoke all on public.radar_watch_bills from public, anon, authenticated, service_role;
grant select on public.radar_watch_bills to service_role;

-- Essais d'ajout de pages après un scan, refus compris. `scan_usage` est écrit par le
-- serveur seulement : remettre `bills` à zéro ne redonne pas de lecture gratuite.
alter table public.scan_usage add column if not exists additions smallint not null default 0;
