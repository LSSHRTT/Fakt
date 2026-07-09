-- ============ Correctif compte démo : tokens GoTrue non-NULL ============
-- L'insert manuel de 0022 laissait à NULL des colonnes token que GoTrue lit
-- comme des chaînes -> « Database error querying schema » (500) à CHAQUE login
-- du compte. On les force à '' (comportement des comptes créés par l'API).
-- (0022 est amendée pour les futures bases ; ce correctif répare la prod.)
-- Tolérante aux environnements sans schéma auth complet (CI : Postgres nu).

do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'auth' and table_name = 'users' and column_name = 'confirmation_token'
  ) then
    raise notice '0023: schema auth Supabase absent - correctif ignore (environnement de test)';
    return;
  end if;

  update auth.users set
    confirmation_token         = coalesce(confirmation_token, ''),
    recovery_token             = coalesce(recovery_token, ''),
    email_change               = coalesce(email_change, ''),
    email_change_token_new     = coalesce(email_change_token_new, ''),
    email_change_token_current = coalesce(email_change_token_current, ''),
    phone_change               = coalesce(phone_change, ''),
    phone_change_token         = coalesce(phone_change_token, ''),
    reauthentication_token     = coalesce(reauthentication_token, '')
  where email = 'demo@myfakt.fr';
end $$;
