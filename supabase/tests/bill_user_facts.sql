-- PostgreSQL local de CI après application des migrations. Tout est annulé.
begin;
insert into auth.users(id) values ('00000000-0000-0000-0000-000000000009');
insert into public.documents(id,user_id,storage_path)
  values ('00000000-0000-0000-0000-000000000009','00000000-0000-0000-0000-000000000009','test-facts');
insert into public.bills(id,user_id,document_id,category)
  values ('10000000-0000-0000-0000-000000000009','00000000-0000-0000-0000-000000000009','00000000-0000-0000-0000-000000000009','telecom_internet');
do $$
declare
  b uuid := '10000000-0000-0000-0000-000000000009';
  bad text;
begin
  assert (select user_facts from public.bills where id = b) = '{}'::jsonb;
  update public.bills set user_facts = '{"box_tech":"fibre","confirmed":["amount_ttc"]}' where id = b;
  assert (select user_facts->>'box_tech' from public.radar_watch_bills where id = b) = 'fibre',
    'les alertes doivent voir les réponses';
  foreach bad in array array['[]', '"fibre"', 'null', jsonb_build_object('x', repeat('a', 2000))::text] loop
    begin
      update public.bills set user_facts = bad::jsonb where id = b;
      raise exception 'accepté à tort';
    exception when check_violation or not_null_violation then null;
    end;
  end loop;
  assert not has_table_privilege('authenticated','public.radar_watch_bills','select');
  assert not has_table_privilege('anon','public.radar_watch_bills','select');
  assert has_table_privilege('service_role','public.radar_watch_bills','select');
end $$;
rollback;
