-- ============ Vraies offres box et électricité, dans l'app ============
-- Box : relevées chaque jour sur les pages des opérateurs (même chaîne que les
-- forfaits mobiles : crawl_offers.mjs → offer_pages → ingest-offers).
alter table market_offers add column if not exists speed_mbps int;          -- débit descendant max
alter table market_offers add column if not exists tech text;               -- fibre | adsl | 4g | 5g
alter table market_offers add column if not exists tv boolean;              -- TV incluse
alter table market_offers add column if not exists setup_fee numeric(8,2);  -- frais de mise en service

-- Électricité : toutes les offres du comparateur officiel du Médiateur national de
-- l'énergie, relevées chaque semaine et publiées en open data (Licence Ouverte 2.0,
-- jeu « Offres de fourniture d'électricité relevées chaque semaine », data.gouv.fr).
-- Importées chaque jour par le workflow « Offres d'électricité ». Lecture : service_role.
create table if not exists energy_offers (
  id            bigint generated always as identity primary key,
  energy        text not null default 'electricite',
  provider      text not null,
  offer         text not null,
  kva           int not null,
  option        text not null,            -- base | hp_hc
  price_type    text,
  green         boolean not null default false,
  green_pct     int,
  sub_month     numeric(8,2) not null,    -- abonnement € TTC / mois
  kwh_base      numeric(8,5),
  kwh_hp        numeric(8,5),
  kwh_hc        numeric(8,5),
  trv_sub_month numeric(8,2),
  trv_kwh_base  numeric(8,5),
  trv_kwh_hp    numeric(8,5),
  trv_kwh_hc    numeric(8,5),
  surveyed_on   date not null,
  imported_at   timestamptz not null default now()
);
create index if not exists energy_offers_lookup on energy_offers (energy, kva, option, surveyed_on desc);
alter table energy_offers enable row level security;
