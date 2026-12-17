-- PostgreSQL local de CI après application des migrations. Chaque écriture,
-- y compris le remplacement de la fonction auth.uid() simulée, est annulée.
begin;
do $$
begin
  if exists (
    select 1 from information_schema.columns
     where table_schema = 'auth' and table_name = 'users' and column_name <> 'id'
  ) then
    raise exception 'Ce test nécessite le schéma auth factice de la CI';
  end if;
end $$;

create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
insert into auth.users(id) values
 ('00000000-0000-0000-0000-000000000001'),
 ('00000000-0000-0000-0000-000000000002');
insert into public.documents(id,user_id,storage_path)
  select id,id,'test-radar-' || id::text from auth.users
   where id in ('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000002');
insert into public.bills(id,user_id,document_id,category)
  select ('10000000-0000-0000-0000-00000000000' || n)::uuid,u.id,u.id,'telecom_mobile'
  from generate_series(1,4) n
  join auth.users u on u.id = ('00000000-0000-0000-0000-00000000000' || (case when n = 4 then 2 else 1 end))::uuid;

insert into public.alerts(user_id,type,idempotency_key,title,body,refs,status) values
 ('00000000-0000-0000-0000-000000000001','contract_deadline','deadline','Test','Test',
  '{"bill_id":"10000000-0000-0000-0000-000000000001"}','pending'),
 ('00000000-0000-0000-0000-000000000001','price_increase','increase','Test','Test',
  '{"current_bill_id":"10000000-0000-0000-0000-000000000003","previous_bill_id":"10000000-0000-0000-0000-000000000002"}','queued'),
 ('00000000-0000-0000-0000-000000000001','savings_opportunity','sent','Test','Test',
  '{"bill_id":"10000000-0000-0000-0000-000000000001"}','sent'),
 ('00000000-0000-0000-0000-000000000001','bill_expected','reminder','Test','Test','{}','pending'),
 ('00000000-0000-0000-0000-000000000002','contract_deadline','other','Test','Test',
  '{"bill_id":"10000000-0000-0000-0000-000000000004"}','pending');
insert into public.price_alerts(user_id,category,current_bill_id,previous_monthly,current_monthly,delta_monthly,delta_pct)
  values ('00000000-0000-0000-0000-000000000001','telecom_mobile','10000000-0000-0000-0000-000000000002',10,12,2,0.2);

do $$
begin
  assert not has_function_privilege('anon','public.get_radar_archives()','execute');
  assert not has_function_privilege('anon','public.set_radar_archive(text,uuid[],boolean,boolean)','execute');
  assert not has_function_privilege('authenticated','public.claim_pending_alerts(integer)','execute');
  assert not has_table_privilege('authenticated','public.radar_archive_bills','insert');
  assert not has_table_privilege('authenticated','public.radar_watch_bills','select');
  assert not has_table_privilege('anon','public.radar_watch_bills','select');
end $$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001';
do $$
declare
  g text := repeat('a',64);
  a uuid := '10000000-0000-0000-0000-000000000001';
  b uuid := '10000000-0000-0000-0000-000000000002';
  foreign_bill uuid := '10000000-0000-0000-0000-000000000004';
begin
  assert public.get_radar_archives() = '[]'::jsonb;
  begin
    perform public.set_radar_archive(g,array[a,foreign_bill],true);
    raise exception 'Facture étrangère acceptée';
  exception when insufficient_privilege then null;
  end;
  assert public.get_radar_archives() = '[]'::jsonb, 'Écriture partielle';
  begin
    perform public.set_radar_archive('invalide',array[a],true);
    raise exception 'Groupe non conforme accepté';
  exception when invalid_parameter_value then null;
  end;
  assert public.set_radar_archive(g,array[a,a],true);
  assert public.set_radar_archive(g,array[b],true,true);
  assert public.set_radar_archive(g,array[b],true,true);
  assert public.get_radar_archives() = jsonb_build_array(jsonb_build_object('group_id',g,'bill_ids',array[a,b]));
end $$;

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000002';
do $$
begin
  assert public.get_radar_archives() = '[]'::jsonb;
  assert public.set_radar_archive(repeat('a',64),'{}',false);
end $$;
reset role;

-- Une ancienne exécution qui crée une alerte après l'archivage ne la livrera pas.
insert into public.alerts(user_id,type,idempotency_key,title,body,refs) values
 ('00000000-0000-0000-0000-000000000001','price_increase','late','Test','Test',
  '{"current_bill_id":"10000000-0000-0000-0000-000000000002"}');
update public.alerts set status='pending' where idempotency_key='late';
insert into public.price_alerts(user_id,category,current_bill_id,previous_monthly,current_monthly,delta_monthly,delta_pct)
  values ('00000000-0000-0000-0000-000000000001','telecom_mobile','10000000-0000-0000-0000-000000000001',10,12,2,0.2),
         ('00000000-0000-0000-0000-000000000001','telecom_mobile','10000000-0000-0000-0000-000000000003',10,12,2,0.2);
do $$
begin
  assert (select count(*) from public.radar_watch_bills where radar_archived) = 2;
  assert (select count(*) from public.radar_watch_bills where not radar_archived) = 2;
  assert (select count(*) from public.alerts where status='skipped' and suppressed_at is not null) = 3;
  assert (select count(*) from public.alerts where status='sent') = 1;
  assert (select count(*) from public.price_alerts where status='dismissed') = 1;
  assert (select current_bill_id from public.price_alerts where status='new') = '10000000-0000-0000-0000-000000000003'::uuid;
  assert (select array_agg(idempotency_key order by idempotency_key)
            from public.claim_pending_alerts(100)) = array['other','reminder'];
end $$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001';
do $$
declare
  g text := repeat('a',64);
  a uuid := '10000000-0000-0000-0000-000000000001';
begin
  assert public.set_radar_archive(g,'{}',false);
  assert not public.set_radar_archive(g,array[a],true,true), 'Restauration distante écrasée';
  assert public.get_radar_archives() = '[]'::jsonb;
end $$;
reset role;
do $$
begin
  assert (select count(*) from public.radar_watch_bills where not radar_archived) = 4;
  assert (select count(*) from public.alerts where status='skipped') = 3;
end $$;
rollback;
