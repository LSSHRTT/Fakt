-- ============ Premium (entitlement) sur profiles ============
-- Statut premium de l'utilisateur. Par défaut false. Sera basculé par le
-- webhook de facturation (App Store / RevenueCat) lors de l'intégration des
-- achats intégrés. En attendant, permet de gater les fonctionnalités premium
-- (ex. re-consultation de l'historique des scans).
alter table profiles add column if not exists is_premium    boolean not null default false;
alter table profiles add column if not exists premium_since  timestamptz;

-- RLS : own_profile (0001) couvre déjà lecture/écriture par le propriétaire.
-- Note : en prod, l'écriture de is_premium devra passer par le service_role
-- (webhook), pas par le client — à durcir avec une policy dédiée le moment venu.
