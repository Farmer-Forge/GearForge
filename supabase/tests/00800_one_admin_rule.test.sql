-- v0.2.1: forge.is_current_user_admin() and forge_private.is_app_admin() give
-- the same answer for every caller, because the first asks the second.
begin;
select plan(10);

select tests.create_user('a-admin@example.test') as admin \gset
select tests.create_user('a-plain@example.test') as plain \gset
update public.profile set is_admin = true where id = :'admin'::uuid;

select ok(
  (select pg_catalog.pg_get_functiondef('forge.is_current_user_admin()'::regprocedure)) like '%forge_private.is_app_admin()%',
  'is_current_user_admin() asks forge_private.is_app_admin()');
select ok(
  (select pg_catalog.pg_get_functiondef('forge.is_current_user_admin()'::regprocedure)) not like '%public.profile%',
  'is_current_user_admin() no longer reads public.profile itself (one rule, in one place)');

select ok((select p.prosecdef from pg_catalog.pg_proc p where p.oid = 'forge.is_current_user_admin()'::regprocedure),
  'is_current_user_admin() is still security definer');
select is(
  (select pg_catalog.btrim(pg_catalog.regexp_replace(p.prosrc, '\s+', ' ', 'g')) from pg_catalog.pg_proc p
   where p.oid = 'forge.is_current_user_admin()'::regprocedure),
  'begin -- Authorization: answers only about the caller; no signed-in user means false. if auth.uid() is null then return false; end if; return forge_private.is_app_admin(); end;',
  'the body is exactly the guard plus the call (so nothing can widen it unseen)');

select tests.clear_authentication();
select is(forge.is_current_user_admin(), false, 'no signed-in user: is_current_user_admin() is false');
select is(forge_private.is_app_admin(), false, 'no signed-in user: is_app_admin() is false');

select tests.authenticate_as(:'plain'::uuid);
select is(forge.is_current_user_admin(), forge_private.is_app_admin(), 'a non-admin gets the same answer from both');
select is(forge.is_current_user_admin(), false, 'and it is false');

select tests.authenticate_as(:'admin'::uuid);
select is(forge.is_current_user_admin(), true, 'an admin gets true from is_current_user_admin()');

select tests.clear_authentication();

select ok(
  has_function_privilege('authenticated', 'forge.is_current_user_admin()', 'execute')
  and not has_function_privilege('anon', 'forge.is_current_user_admin()', 'execute'),
  'grants unchanged: authenticated may call it, anon may not');

select * from finish();
rollback;
