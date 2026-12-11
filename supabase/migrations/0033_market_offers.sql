-- ============ Vraies offres du marché (relevées chaque semaine) ============
-- Remplies par la fonction ingest-offers à partir des pages officielles des
-- opérateurs (workflow GitHub « Offres mobiles »). Chaque prix a été retrouvé
-- tel quel sur la page source (voir _shared/offers.ts). Lecture : service_role
-- uniquement (compare-bill), d'où RLS activée sans politique.
create table if not exists market_offers (
  id                bigint generated always as identity primary key,
  category          text not null,
  provider          text not null,
  name              text not null,
  monthly_price     numeric(8,2) not null,
  promo_months      int,
  price_after_promo numeric(8,2),
  data_go           numeric(8,2),            -- null = data illimitée
  network           text,
  commitment_months int not null default 0,
  url               text not null,
  active            boolean not null default true,
  first_seen        timestamptz not null default now(),
  checked_at        timestamptz not null default now(),
  unique nulls not distinct (category, provider, name, monthly_price, data_go)
);
create index if not exists market_offers_cat_active on market_offers (category, active, checked_at desc);
alter table market_offers enable row level security;

-- Pages brutes déposées par le workflow (texte visible de la page), traitées une
-- par une par ingest-offers. On garde le résultat pour vérifier ce qui a été lu.
create table if not exists offer_pages (
  id           bigint generated always as identity primary key,
  category     text not null,
  provider     text not null,
  url          text not null,
  page_text    text not null,
  fetched_at   timestamptz not null default now(),
  processed_at timestamptz,
  result       jsonb
);
create index if not exists offer_pages_pending on offer_pages (processed_at, fetched_at);
alter table offer_pages enable row level security;

-- Forfait à données illimitées (data_go reste null) : comparé uniquement aux offres illimitées.
alter table public.bills add column if not exists data_unlimited boolean not null default false;
