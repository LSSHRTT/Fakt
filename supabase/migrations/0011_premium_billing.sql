-- ============ Facturation Premium (achats intégrés) ============
-- Complète 0010 (is_premium + premium_since) avec les métadonnées d'abonnement
-- et surtout DURCIT l'écriture : seul le service_role (webhook validate-purchase)
-- peut accorder/retirer le premium. Un client authentifié ne doit PAS pouvoir
-- se déclarer premium en modifiant sa propre ligne `profiles` (own_profile de
-- 0001 l'y autoriserait sinon).

-- 1) Métadonnées d'abonnement (best-effort, alimentées par le webhook).
alter table profiles add column if not exists premium_product_id text;
alter table profiles add column if not exists premium_expires_at  timestamptz;
alter table profiles add column if not exists premium_platform     text; -- 'ios' | 'android'

-- 2) Garde-fou : neutralise toute tentative d'un rôle non-privilégié de modifier
--    les colonnes premium. Le service_role (clé secrète, côté serveur) est le
--    seul à pouvoir les changer. On compare `current_user` : PostgREST exécute
--    la requête sous le rôle du JWT ('authenticated'/'anon'), tandis que le
--    webhook utilise la clé service_role. Fonction NON security-definer pour
--    que `current_user` reflète bien le rôle appelant.
create or replace function public.guard_premium_columns()
returns trigger
language plpgsql
as $$
begin
  if current_user is distinct from 'service_role' then
    -- On force le maintien des valeurs existantes (pas d'auto-attribution).
    new.is_premium         := old.is_premium;
    new.premium_since      := old.premium_since;
    new.premium_product_id := old.premium_product_id;
    new.premium_expires_at := old.premium_expires_at;
    new.premium_platform   := old.premium_platform;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_guard_premium_columns on profiles;
create trigger trg_guard_premium_columns
  before update on profiles
  for each row
  execute function public.guard_premium_columns();
