-- ============ Compte de démonstration App Review (guideline 2.1(a)) ============
-- Apple ne reçoit pas nos e-mails OTP -> l'app accepte pour CE compte un code
-- fixe (voir auth_repository.dart) qui ouvre une session par mot de passe.
-- Le compte est confirmé, pré-rempli (2 factures + historique rejouable via
-- raw_extraction) et confiné par la RLS à ses propres données.
-- Idempotent : ne recrée rien si le compte existe déjà.

do $$
declare
  demo_id uuid := 'a0000000-0000-4000-8000-000000000001';
  doc1 uuid := 'd0000000-0000-4000-8000-000000000001';
  doc2 uuid := 'd0000000-0000-4000-8000-000000000002';
begin
  -- Hors Supabase (CI : Postgres nu avec un stub auth.users réduit à `id`),
  -- le schéma auth complet n'existe pas -> on ne crée rien.
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'auth' and table_name = 'users' and column_name = 'encrypted_password'
  ) then
    raise notice '0022: schema auth Supabase absent - compte demo non cree (environnement de test)';
    return;
  end if;

  if not exists (select 1 from auth.users where email = 'demo@myfakt.fr') then
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      -- GoTrue exige des chaînes VIDES (pas NULL) sur ces colonnes token,
      -- sinon tout login échoue en « Database error querying schema ».
      confirmation_token, recovery_token, email_change, email_change_token_new,
      email_change_token_current, phone_change, phone_change_token, reauthentication_token
    ) values (
      '00000000-0000-0000-0000-000000000000', demo_id, 'authenticated', 'authenticated',
      'demo@myfakt.fr',
      extensions.crypt('Demo!MyFakt-Review-2026', extensions.gen_salt('bf')),
      now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now(),
      '', '', '', '', '', '', '', ''
    );
    insert into auth.identities (
      id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) values (
      gen_random_uuid(), demo_id, demo_id::text,
      jsonb_build_object('sub', demo_id::text, 'email', 'demo@myfakt.fr', 'email_verified', true),
      'email', now(), now(), now()
    );
  end if;

  -- Profil (code postal parisien -> comparaisons régionales OK)
  insert into profiles (id, full_name, postal_code)
  values (demo_id, 'Compte Démo', '75011')
  on conflict (id) do update set postal_code = excluded.postal_code;

  -- Documents porteurs (status extracted : l'image n'est jamais re-téléchargée,
  -- l'anti-doublon d'extract-bill renvoie la facture existante).
  insert into documents (id, user_id, storage_path, status) values
    (doc1, demo_id, 'demo/facture-edf.jpg', 'extracted'),
    (doc2, demo_id, 'demo/facture-sosh.jpg', 'extracted')
  on conflict (id) do nothing;

  -- Facture 1 : électricité EDF (comparable au TRV -> écran économie parlant)
  insert into bills (
    id, document_id, user_id, schema_version, category, provider_raw_name, currency,
    total_amount_incl_tax, issue_date, period_start, period_end,
    plan_name, subscription_monthly, energy_kwh, unit_price_kwh,
    confidence_overall, confidence_amount, raw_extraction
  ) values (
    'b0000000-0000-4000-8000-000000000001', doc1, demo_id, '1.0', 'electricite', 'EDF', 'EUR',
    94.30, '2026-06-03', '2026-05-01', '2026-05-31',
    'Tarif Bleu', null, 412, 0.2290,
    0.96, 0.98,
    '{"schema_version":"1.0","document_type":"facture","category":"electricite",
      "provider":{"name":"EDF","raw_name":"EDF"},
      "customer":{"name":"Compte Démo","postal_code":"75011","contract_number":"1-89B-455210"},
      "billing":{"currency":"EUR","total_amount_incl_tax":94.30,"total_amount_excl_tax":78.58,
        "vat_amount":15.72,"issue_date":"2026-06-03","due_date":"2026-06-18",
        "period_start":"2026-05-01","period_end":"2026-05-31"},
      "contract":{"plan_name":"Tarif Bleu","subscription_monthly":null,
        "engagement_end_date":null,"option_type":"base"},
      "consumption":{"energy_kwh":412,"data_go":null,"unit_price_kwh":0.2290,"water_m3":null},
      "line_items":[{"label":"Abonnement","amount":13.60},{"label":"Consommation","amount":80.70}],
      "confidence":{"overall":0.96,"total_amount":0.98,"provider":0.99,"period":0.97},
      "extraction_notes":null}'::jsonb
  )
  on conflict (id) do nothing;

  -- Facture 2 : mobile Sosh (catégorie télécom, bien placée)
  insert into bills (
    id, document_id, user_id, schema_version, category, provider_raw_name, currency,
    total_amount_incl_tax, issue_date, period_start, period_end,
    plan_name, subscription_monthly, data_go,
    confidence_overall, confidence_amount, raw_extraction
  ) values (
    'b0000000-0000-4000-8000-000000000002', doc2, demo_id, '1.0', 'telecom_mobile', 'Sosh', 'EUR',
    11.99, '2026-06-02', '2026-06-01', '2026-06-30',
    'Forfait Sosh 40 Go', 11.99, 40,
    0.97, 0.99,
    '{"schema_version":"1.0","document_type":"facture","category":"telecom_mobile",
      "provider":{"name":"Sosh","raw_name":"Sosh"},
      "customer":{"name":"Compte Démo","postal_code":"75011","contract_number":null},
      "billing":{"currency":"EUR","total_amount_incl_tax":11.99,"total_amount_excl_tax":9.99,
        "vat_amount":2.00,"issue_date":"2026-06-02","due_date":null,
        "period_start":"2026-06-01","period_end":"2026-06-30"},
      "contract":{"plan_name":"Forfait Sosh 40 Go","subscription_monthly":11.99,
        "engagement_end_date":null,"option_type":null},
      "consumption":{"energy_kwh":null,"data_go":40,"unit_price_kwh":null,"water_m3":null},
      "line_items":[{"label":"Forfait Sosh 40 Go","amount":11.99}],
      "confidence":{"overall":0.97,"total_amount":0.99,"provider":0.99,"period":0.98},
      "extraction_notes":null}'::jsonb
  )
  on conflict (id) do nothing;
end $$;
