-- Fakt — Table liste d'attente (capture e-mail pré-lancement)
-- Utilisée par landing/liste-attente.html
-- Exécuter via : supabase db push

create table if not exists waitlist (
  id         uuid primary key default uuid_generate_v4(),
  email      text not null,
  source     text,                 -- ex. 'landing', 'reddit', 'tiktok'
  created_at timestamptz not null default now()
);

-- Dédoublonnage par e-mail (insensible à la casse).
create unique index if not exists waitlist_email_unique
  on waitlist (lower(email));

alter table waitlist enable row level security;

-- Autoriser l'insertion par les visiteurs anonymes (clé anon), mais RIEN d'autre.
-- Pas de policy SELECT/UPDATE/DELETE => lecture réservée au service_role (back-office),
-- qui contourne la RLS. Les e-mails collectés ne sont donc pas lisibles publiquement.
drop policy if exists waitlist_anon_insert on waitlist;
create policy waitlist_anon_insert on waitlist
  for insert
  to anon, authenticated
  with check (true);

-- Note : pour éviter l'énumération/abus, on peut ajouter un rate-limit côté edge
-- ou un captcha. La contrainte d'unicité empêche déjà les doublons.
