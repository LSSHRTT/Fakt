-- ============ Parrainage ============
-- Chaque profil reçoit un CODE de parrainage unique (généré à la création, et
-- backfillé pour les profils existants). Un filleul saisit le code de son
-- parrain : on enregistre le lien et on récompense les DEUX (+30 j Premium),
-- appliqué côté serveur (Edge Function redeem-referral, service_role).

-- 1) Colonnes sur profiles
alter table profiles add column if not exists referral_code text;
alter table profiles add column if not exists referred_by  uuid references auth.users(id);

-- Unicité du code (plusieurs NULL autorisés le temps du backfill).
create unique index if not exists profiles_referral_code_key
  on profiles (referral_code) where referral_code is not null;

-- 2) Générateur de code court unique (hex majuscule, 6 caractères).
--    md5(random)+clock_timestamp : pas d'extension requise (dispo en core).
create or replace function public.gen_referral_code() returns text
language plpgsql as $$
declare code text;
begin
  loop
    code := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6));
    exit when not exists (select 1 from profiles where referral_code = code);
  end loop;
  return code;
end;
$$;

-- 3) Attribue un code à la création du profil s'il n'en a pas.
create or replace function public.set_referral_code() returns trigger
language plpgsql as $$
begin
  if new.referral_code is null then
    new.referral_code := public.gen_referral_code();
  end if;
  return new;
end;
$$;

drop trigger if exists trg_set_referral_code on profiles;
create trigger trg_set_referral_code
  before insert on profiles
  for each row execute function public.set_referral_code();

-- 4) Backfill des profils existants.
update profiles set referral_code = public.gen_referral_code()
where referral_code is null;

-- 5) Table des parrainages (1 filleul = 1 seul parrainage : unique referred_id).
create table if not exists referrals (
  id           uuid primary key default uuid_generate_v4(),
  referrer_id  uuid not null references auth.users(id) on delete cascade,
  referred_id  uuid not null references auth.users(id) on delete cascade,
  reward_days  int  not null default 0,
  created_at   timestamptz not null default now(),
  unique (referred_id)
);
create index if not exists referrals_referrer_idx on referrals (referrer_id);

alter table referrals enable row level security;

-- Lecture : parrain ou filleul concerné. Écriture : service_role uniquement
-- (via l'Edge Function) -> aucune policy d'insertion publique (volontaire).
drop policy if exists own_referrals on referrals;
create policy own_referrals on referrals
  for select using (auth.uid() = referrer_id or auth.uid() = referred_id);
