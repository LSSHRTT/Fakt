-- Volume de data du forfait mobile confirmé par l'utilisateur dans l'app
-- (« Ton forfait : 200 Go / Illimité »). Prime sur la lecture de la facture.
alter table public.bills add column if not exists data_set_by_user boolean not null default false;
