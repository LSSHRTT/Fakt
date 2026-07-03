-- ============================================================================
-- 0017 — Alertes de surveillance des prix (« Surveillance 24/7 », Premium)
-- ----------------------------------------------------------------------------
-- La fonction Edge `watch-prices` (cron) recompare périodiquement la dernière
-- facture de chaque catégorie à la précédente et écrit ici une alerte quand une
-- hausse notable est détectée. L'app lit ces alertes (feed in-app) et, plus
-- tard, les pousse en notification.
--
-- Dé-duplication : une seule alerte par (user, catégorie, facture courante)
-- grâce à la contrainte unique -> le cron peut tourner en boucle sans spammer.
-- ============================================================================

create table if not exists price_alerts (
  id               uuid primary key default uuid_generate_v4(),
  user_id          uuid not null references auth.users(id) on delete cascade,
  category         bill_category not null,
  current_bill_id  uuid references bills(id) on delete cascade,
  previous_monthly numeric(12,2) not null,
  current_monthly  numeric(12,2) not null,
  delta_monthly    numeric(12,2) not null,
  delta_pct        numeric(6,4)  not null,
  previous_provider text,
  previous_date    date,
  -- new = à afficher ; seen = vue par l'utilisateur ; dismissed = ignorée.
  status           text not null default 'new' check (status in ('new','seen','dismissed')),
  created_at       timestamptz not null default now(),
  unique (user_id, category, current_bill_id)
);
create index if not exists price_alerts_user_idx on price_alerts (user_id, status);

alter table price_alerts enable row level security;

-- L'utilisateur lit et met à jour (seen/dismissed) SES alertes. Les écritures
-- de création passent par le service_role (fonction watch-prices), qui
-- contourne la RLS ; aucune policy d'insert publique n'est définie
-- volontairement (l'utilisateur ne fabrique pas ses propres alertes).
drop policy if exists own_read on price_alerts;
create policy own_read on price_alerts
  for select using (auth.uid() = user_id);

drop policy if exists own_update on price_alerts;
create policy own_update on price_alerts
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
