-- Compteur d'analyses indépendant des factures.
-- L'app permet désormais de supprimer une facture : le quota gratuit
-- (3 analyses / mois) ne doit donc plus compter les lignes de `bills`,
-- sinon supprimer une facture redonnerait une analyse.
-- Écrit uniquement par l'Edge Function extract-bill (service_role) ;
-- l'utilisateur peut seulement lire ses propres lignes (compteur dans l'app).

create table if not exists scan_usage (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references auth.users(id) on delete cascade,
  bill_id    uuid,
  created_at timestamptz not null default now()
);

create index if not exists scan_usage_user_idx on scan_usage (user_id, created_at);

alter table scan_usage enable row level security;

drop policy if exists read_own on scan_usage;
create policy read_own on scan_usage
  for select using (auth.uid() = user_id);

grant select on scan_usage to authenticated;
grant all on scan_usage to service_role;

-- Reprise : les analyses déjà faites ce mois-ci comptent.
insert into scan_usage (user_id, bill_id, created_at)
select b.user_id, b.id, b.created_at
from bills b
where b.created_at >= date_trunc('month', now())
  and not exists (select 1 from scan_usage s where s.bill_id = b.id);
