-- Objectif d'épargne choisi à l'onboarding (« des vacances », « mettre de côté »…),
-- rappelé sur l'accueil de l'app. Facultatif.
alter table public.profiles add column if not exists savings_goal text;
