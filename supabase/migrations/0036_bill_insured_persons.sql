-- Mutuelle : nombre de personnes couvertes par le contrat, confirmé par l'utilisateur
-- dans l'app (la référence de marché est une cotisation PAR PERSONNE).
alter table public.bills add column if not exists insured_persons smallint;
