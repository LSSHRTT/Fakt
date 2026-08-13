# MyFakt — Schéma de base de données (Supabase / PostgreSQL)

> Conçu pour le MVP : simple, mais prêt pour la comparaison de prix et la génération de lettres. Sécurité par **Row Level Security (RLS)** : chaque utilisateur ne voit que ses données. `auth.users` est géré par Supabase Auth.

---

## 1. Vue d'ensemble

```
auth.users (Supabase)
   │ 1
   │
   ▼ n
profiles ──1───n── documents ──1───1── bills ──1───n── bill_line_items
                                   │
                                   ├──n── savings_actions
                                   └──n── generated_letters

providers ───1───n── market_prices   (données de référence, lecture seule pour l'utilisateur)
```

- **documents** = le fichier scanné (image + statut OCR).
- **bills** = les données structurées extraites (1 par document exploitable).
- **providers / market_prices** = base de référence pour la comparaison.
- **savings_actions / generated_letters** = les actions proposées et produites.

---

## 2. SQL (à exécuter dans Supabase SQL Editor)

```sql
-- ============ Extensions ============
create extension if not exists "uuid-ossp";

-- ============ Enums ============
create type bill_category as enum (
  'electricite','gaz','energie_duale','telecom_mobile','telecom_internet',
  'assurance_auto','assurance_habitation','assurance_sante','banque','eau','autre'
);
create type document_status as enum (
  'uploaded','processing','extracted','needs_review','failed'
);
create type action_status as enum ('suggested','in_progress','done','dismissed');

-- ============ profiles ============
-- Étend auth.users avec les infos métier.
create table profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  full_name    text,
  postal_code  text,                       -- suffit pour la comparaison marché
  created_at   timestamptz not null default now()
);

-- ============ documents ============
create table documents (
  id           uuid primary key default uuid_generate_v4(),
  user_id      uuid not null references auth.users(id) on delete cascade,
  storage_path text not null,              -- chemin dans le bucket chiffré
  image_hash   text,                       -- évite la double extraction
  status       document_status not null default 'uploaded',
  ocr_provider text,                       -- 'google_vision' | 'textract'
  created_at   timestamptz not null default now(),
  unique (user_id, image_hash)
);

-- ============ providers (référence) ============
create table providers (
  id        uuid primary key default uuid_generate_v4(),
  name      text not null,                 -- forme canonique : 'EDF', 'Orange'
  category  bill_category not null,
  website   text,
  affiliate_url text,                      -- lien d'affiliation si dispo
  unique (name, category)
);

-- ============ bills (données extraites) ============
create table bills (
  id                     uuid primary key default uuid_generate_v4(),
  document_id            uuid not null references documents(id) on delete cascade,
  user_id                uuid not null references auth.users(id) on delete cascade,
  provider_id            uuid references providers(id),
  schema_version         text not null default '1.0',
  category               bill_category not null,
  provider_raw_name      text,
  -- billing
  currency               text not null default 'EUR',
  total_amount_incl_tax  numeric(12,2),
  total_amount_excl_tax  numeric(12,2),
  vat_amount             numeric(12,2),
  issue_date             date,
  due_date               date,
  period_start           date,
  period_end             date,
  -- contract
  plan_name              text,
  subscription_monthly   numeric(12,2),
  engagement_end_date    date,
  option_type            text,
  -- consumption
  energy_kwh             numeric(12,2),
  data_go                numeric(12,2),
  unit_price_kwh         numeric(12,5),
  -- méta extraction
  confidence_overall     numeric(4,3),
  confidence_amount      numeric(4,3),
  extraction_notes       text,
  raw_extraction         jsonb,            -- le JSON brut du LLM (audit / re-traitement)
  created_at             timestamptz not null default now()
);
create index on bills (user_id);
create index on bills (category);

-- ============ bill_line_items ============
create table bill_line_items (
  id       uuid primary key default uuid_generate_v4(),
  bill_id  uuid not null references bills(id) on delete cascade,
  label    text not null,
  amount   numeric(12,2)
);

-- ============ market_prices (référence comparaison) ============
-- Prix moyen de marché par catégorie / zone / profil. Alimenté par toi.
create table market_prices (
  id              uuid primary key default uuid_generate_v4(),
  category        bill_category not null,
  region_code     text,                    -- ex. préfixe code postal, ou 'FR'
  metric          text not null,           -- 'unit_price_kwh' | 'monthly_avg' ...
  avg_value       numeric(12,5) not null,
  p25_value       numeric(12,5),           -- pour situer l'utilisateur
  currency        text not null default 'EUR',
  valid_from      date not null default now(),
  source          text
);
create index on market_prices (category, region_code, metric);

-- ============ savings_actions ============
create table savings_actions (
  id               uuid primary key default uuid_generate_v4(),
  bill_id          uuid not null references bills(id) on delete cascade,
  user_id          uuid not null references auth.users(id) on delete cascade,
  action_type      text not null,          -- 'resiliation' | 'changement' | 'reclamation'
  title            text not null,
  estimated_savings numeric(12,2),         -- € / an
  recommended_provider_id uuid references providers(id),
  status           action_status not null default 'suggested',
  created_at       timestamptz not null default now()
);
create index on savings_actions (user_id, status);

-- ============ generated_letters ============
create table generated_letters (
  id          uuid primary key default uuid_generate_v4(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  bill_id     uuid references bills(id) on delete set null,
  action_id   uuid references savings_actions(id) on delete set null,
  letter_type text not null,               -- 'resiliation' ...
  storage_path text,                       -- PDF généré
  created_at  timestamptz not null default now()
);
```

---

## 3. Row Level Security (obligatoire avant la prod)

```sql
-- Activer RLS sur toutes les tables utilisateur
alter table profiles          enable row level security;
alter table documents         enable row level security;
alter table bills             enable row level security;
alter table bill_line_items   enable row level security;
alter table savings_actions   enable row level security;
alter table generated_letters enable row level security;

-- Politique générique "propriétaire only" (à répéter par table avec user_id)
create policy "own_rows" on documents
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "own_rows" on bills
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "own_rows" on savings_actions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "own_rows" on generated_letters
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "own_profile" on profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

-- bill_line_items : via la facture parente
create policy "own_via_bill" on bill_line_items
  for all using (
    exists (select 1 from bills b where b.id = bill_id and b.user_id = auth.uid())
  );

-- providers & market_prices : lecture seule pour tous les utilisateurs connectés
alter table providers      enable row level security;
alter table market_prices  enable row level security;
create policy "read_all" on providers     for select using (true);
create policy "read_all" on market_prices for select using (true);
-- (les écritures restent réservées au service_role / back-office)
```

---

## 4. Notes de conception

- `raw_extraction jsonb` conserve la sortie brute du LLM : indispensable pour re-traiter d'anciennes factures quand le prompt s'améliore, sans rescanner.
- `numeric` (pas `float`) pour tous les montants → pas d'erreurs d'arrondi.
- La comparaison marché se fait en joignant `bills` (catégorie, code postal du profil, `unit_price_kwh` ou `subscription_monthly`) à `market_prices`. Garder les deux découplés permet de mettre à jour les prix de référence sans toucher aux factures.
- Stockage des images : bucket Supabase Storage **privé**, accès signé temporaire. Le chiffrement au repos est assuré par Supabase ; `storage_path` ne contient pas de données sensibles. Les politiques d'accès sont dans `0004_storage_policies.sql` (chaque utilisateur n'accède qu'à `bills/<uid>/`).
- `market_prices` est alimenté par migrations sourcées (`0003`, `0006`, `0007`) — voir doc 04 §4.
- **Suppression de compte (RGPD art.17 + exigence Apple)** : toutes les tables utilisateur référencent `auth.users(id) on delete cascade`. Supprimer l'utilisateur auth efface donc en cascade `profiles`, `documents`, `bills`, `bill_line_items`, `savings_actions`, `generated_letters`. L'Edge Function `delete-account` purge en plus les fichiers Storage de l'utilisateur (pas de cascade automatique côté Storage). Voir doc 08.
