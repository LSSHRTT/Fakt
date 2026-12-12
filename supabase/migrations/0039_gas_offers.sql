-- ============ Vraies offres de gaz (relevées chaque jour) ============
-- Aucune donnée ouverte n'existe pour les offres de gaz : le workflow « Offres mobiles,
-- box et gaz » lit les pages et grilles PDF officielles des fournisseurs, ingest-offers
-- en extrait les prix TTC (zone tarifaire 1, ou la première zone de la grille) et ne
-- garde que ceux retrouvés tels quels dans le document. Une ligne = une tranche de
-- consommation d'une offre. Lecture : service_role (search-offers).
create table if not exists gas_offers (
  id          bigint generated always as identity primary key,
  provider    text not null,
  offer       text not null,
  min_kwh     int not null default 0,
  max_kwh     int,                       -- null = sans plafond
  sub_year    numeric(8,2) not null,     -- abonnement € TTC / an
  kwh_price   numeric(8,5) not null,     -- € TTC / kWh
  price_type  text,                      -- fixe | indexé | null
  url         text not null,
  active      boolean not null default true,
  checked_at  timestamptz not null default now()
);
create index if not exists gas_offers_active on gas_offers (active, checked_at desc);
alter table gas_offers enable row level security;
