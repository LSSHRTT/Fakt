-- Fakt — Migration initiale
-- Exécuter via : supabase db push  (ou coller dans le SQL Editor)
-- Voir docs/02_schema_base_de_donnees.md

-- ============ Extensions ============
create extension if not exists "uuid-ossp";

-- ============ Enums ============
do $$ begin
  create type bill_category as enum (
    'electricite','gaz','energie_duale','telecom_mobile','telecom_internet',
    'assurance_auto','assurance_habitation','assurance_sante','banque','eau','autre'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type document_status as enum ('uploaded','processing','extracted','needs_review','failed');
exception when duplicate_object then null; end $$;

do $$ begin
  create type action_status as enum ('suggested','in_progress','done','dismissed');
exception when duplicate_object then null; end $$;

-- ============ profiles ============
create table if not exists profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text,
  postal_code text,
  created_at  timestamptz not null default now()
);

-- ============ documents ============
create table if not exists documents (
  id           uuid primary key default uuid_generate_v4(),
  user_id      uuid not null references auth.users(id) on delete cascade,
  storage_path text not null,
  image_hash   text,
  status       document_status not null default 'uploaded',
  ocr_provider text,
  created_at   timestamptz not null default now(),
  unique (user_id, image_hash)
);

-- ============ providers ============
create table if not exists providers (
  id            uuid primary key default uuid_generate_v4(),
  name          text not null,
  category      bill_category not null,
  website       text,
  affiliate_url text,
  unique (name, category)
);

-- ============ bills ============
create table if not exists bills (
  id                     uuid primary key default uuid_generate_v4(),
  document_id            uuid not null references documents(id) on delete cascade,
  user_id                uuid not null references auth.users(id) on delete cascade,
  provider_id            uuid references providers(id),
  schema_version         text not null default '1.0',
  category               bill_category not null,
  provider_raw_name      text,
  currency               text not null default 'EUR',
  total_amount_incl_tax  numeric(12,2),
  total_amount_excl_tax  numeric(12,2),
  vat_amount             numeric(12,2),
  issue_date             date,
  due_date               date,
  period_start           date,
  period_end             date,
  plan_name              text,
  subscription_monthly   numeric(12,2),
  engagement_end_date    date,
  option_type            text,
  energy_kwh             numeric(12,2),
  data_go                numeric(12,2),
  unit_price_kwh         numeric(12,5),
  confidence_overall     numeric(4,3),
  confidence_amount      numeric(4,3),
  extraction_notes       text,
  raw_extraction         jsonb,
  created_at             timestamptz not null default now()
);
create index if not exists bills_user_idx on bills (user_id);
create index if not exists bills_category_idx on bills (category);

-- ============ bill_line_items ============
create table if not exists bill_line_items (
  id      uuid primary key default uuid_generate_v4(),
  bill_id uuid not null references bills(id) on delete cascade,
  label   text not null,
  amount  numeric(12,2)
);

-- ============ market_prices ============
create table if not exists market_prices (
  id          uuid primary key default uuid_generate_v4(),
  category    bill_category not null,
  region_code text,
  metric      text not null,
  avg_value   numeric(12,5) not null,
  p25_value   numeric(12,5),
  currency    text not null default 'EUR',
  valid_from  date not null default now(),
  source      text
);
create index if not exists market_prices_lookup_idx on market_prices (category, region_code, metric);

-- ============ savings_actions ============
create table if not exists savings_actions (
  id                      uuid primary key default uuid_generate_v4(),
  bill_id                 uuid not null references bills(id) on delete cascade,
  user_id                 uuid not null references auth.users(id) on delete cascade,
  action_type             text not null,
  title                   text not null,
  estimated_savings       numeric(12,2),
  recommended_provider_id uuid references providers(id),
  status                  action_status not null default 'suggested',
  created_at              timestamptz not null default now()
);
create index if not exists savings_actions_user_idx on savings_actions (user_id, status);

-- ============ generated_letters ============
create table if not exists generated_letters (
  id           uuid primary key default uuid_generate_v4(),
  user_id      uuid not null references auth.users(id) on delete cascade,
  bill_id      uuid references bills(id) on delete set null,
  action_id    uuid references savings_actions(id) on delete set null,
  letter_type  text not null,
  storage_path text,
  created_at   timestamptz not null default now()
);

-- ============ RLS ============
alter table profiles          enable row level security;
alter table documents         enable row level security;
alter table bills             enable row level security;
alter table bill_line_items   enable row level security;
alter table savings_actions   enable row level security;
alter table generated_letters enable row level security;
alter table providers         enable row level security;
alter table market_prices     enable row level security;

drop policy if exists own_profile on profiles;
create policy own_profile on profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists own_rows on documents;
create policy own_rows on documents
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists own_rows on bills;
create policy own_rows on bills
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists own_rows on savings_actions;
create policy own_rows on savings_actions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists own_rows on generated_letters;
create policy own_rows on generated_letters
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists own_via_bill on bill_line_items;
create policy own_via_bill on bill_line_items
  for all using (exists (select 1 from bills b where b.id = bill_id and b.user_id = auth.uid()));

drop policy if exists read_all on providers;
create policy read_all on providers for select using (true);

drop policy if exists read_all on market_prices;
create policy read_all on market_prices for select using (true);

-- Note : les écritures sur providers / market_prices passent par le service_role (back-office),
-- qui contourne la RLS. Aucune policy d'écriture publique n'est définie volontairement.
