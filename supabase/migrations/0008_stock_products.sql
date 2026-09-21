-- =============================================================================
-- 0008_stock_products.sql
-- Table `products` + bucket `stock` pour le scanner de codes-barres / inventaire.
-- RLS : chaque utilisateur ne voit/modifie que ses propres produits.
-- =============================================================================

-- Table des produits en stock
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  barcode text not null,
  name text not null,
  quantity int not null default 0 check (quantity >= 0),
  photo_path text,
  category text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, barcode)
);

-- Index pour recherche rapide par code-barres
create index if not exists idx_products_user_barcode
  on public.products (user_id, barcode);

-- RLS : isolation stricte par utilisateur
alter table public.products enable row level security;

create policy "Users can view own products"
  on public.products for select
  using (auth.uid() = user_id);

create policy "Users can insert own products"
  on public.products for insert
  with check (auth.uid() = user_id);

create policy "Users can update own products"
  on public.products for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Users can delete own products"
  on public.products for delete
  using (auth.uid() = user_id);

-- Bucket Storage privé pour les photos de produits
insert into storage.buckets (id, name, public)
values ('stock', 'stock', false)
on conflict (id) do nothing;

-- Politiques Storage : chaque utilisateur accède uniquement à stock/<uid>/
create policy "Users can upload own product photos"
  on storage.objects for insert
  with check (bucket_id = 'stock' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "Users can view own product photos"
  on storage.objects for select
  using (bucket_id = 'stock' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "Users can update own product photos"
  on storage.objects for update
  using (bucket_id = 'stock' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "Users can delete own product photos"
  on storage.objects for delete
  using (bucket_id = 'stock' and (storage.foldername(name))[1] = auth.uid()::text);