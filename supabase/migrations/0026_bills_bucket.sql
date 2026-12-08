-- Bucket privé des photos de factures (l'app enregistre bills/<user_id>/<hash>.jpg).
-- Avant, il était créé à la main dans le dashboard : on le crée ici pour qu'un
-- nouveau projet Supabase soit complet avec un simple `supabase db push`.
insert into storage.buckets (id, name, public)
values ('bills', 'bills', false)
on conflict (id) do nothing;
