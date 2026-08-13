-- ============ Storage policies — bucket 'bills' (privé) ============
-- README §2 : chaque utilisateur n'accède qu'à ses fichiers.
-- Convention de chemin : bills/<user_id>/<hash>.jpg (scan_repository.dart).

drop policy if exists "own_files_read" on storage.objects;
create policy "own_files_read" on storage.objects for select
  using (bucket_id = 'bills' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "own_files_write" on storage.objects;
create policy "own_files_write" on storage.objects for insert
  with check (bucket_id = 'bills' and (storage.foldername(name))[1] = auth.uid()::text);
