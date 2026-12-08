-- Droits d'accès de l'API (PostgREST) aux tables du schéma public.
-- Les anciens projets Supabase les accordaient automatiquement ; les nouveaux
-- non (« permission denied for table … »). On rétablit le comportement par
-- défaut historique : la sécurité ligne à ligne (RLS, migrations précédentes)
-- reste ce qui limite chaque utilisateur à ses propres données.
grant usage on schema public to anon, authenticated, service_role;

grant all on all tables    in schema public to anon, authenticated, service_role;
grant all on all sequences in schema public to anon, authenticated, service_role;
grant all on all functions in schema public to anon, authenticated, service_role;

alter default privileges in schema public grant all on tables    to anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to anon, authenticated, service_role;
alter default privileges in schema public grant all on functions to anon, authenticated, service_role;
