-- Proves the user-switching helpers (00000_test_helpers.test.sql) do what the
-- model's tests will rely on: the role changes, auth.uid() follows, row-level
-- security sees the right user, anon gets nothing, and switching back works.
-- It builds a throwaway table inside this transaction, so it needs no part of
-- the model and leaves nothing behind.
begin;
select plan(16);

create schema tests_proof;
create table tests_proof.note (
  id int generated always as identity primary key,
  owner_id uuid not null,
  body text not null
);
alter table tests_proof.note enable row level security;
create policy "owners read their own notes" on tests_proof.note
  for select to authenticated using (owner_id = auth.uid());
grant usage on schema tests_proof to anon, authenticated, service_role;
grant select on tests_proof.note to authenticated;
grant select on tests_proof.note to service_role;

select tests.create_user('alice@example.test') as alice \gset
select tests.create_user('bob@example.test') as bob \gset
insert into tests_proof.note (owner_id, body) values
  (:'alice', 'alice one'), (:'alice', 'alice two'), (:'bob', 'bob one');

select is(current_user::text, 'postgres', 'starts as the connecting role');
select is((select count(*) from auth.users where email in ('alice@example.test', 'bob@example.test')), 2::bigint, 'create_user inserted both users');
select is((select confirmation_token from auth.users where id = :'alice'::uuid), '', 'GoTrue token columns are empty strings, not NULL');

select tests.authenticate_as(:'alice'::uuid);
select is(current_user::text, 'authenticated', 'authenticate_as switches to the authenticated role');
select is(auth.uid(), :'alice'::uuid, 'auth.uid() is the chosen user');
select is((select count(*) from tests_proof.note), 2::bigint, 'RLS shows alice only her own notes');

select tests.authenticate_as(:'bob'::uuid);
select is(auth.uid(), :'bob'::uuid, 'switching directly to another user works');
select is((select string_agg(body, ',') from tests_proof.note), 'bob one', 'RLS shows bob only his');

select tests.authenticate_as_anon();
select is(current_user::text, 'anon', 'authenticate_as_anon switches to anon');
select is(auth.uid(), null::uuid, 'anon has no auth.uid()');
select throws_ok($$select * from tests_proof.note$$, '42501', null, 'anon cannot read a table it has no grant on');

select tests.authenticate_as_service_role();
select is(current_user::text, 'service_role', 'authenticate_as_service_role switches to service_role');

select tests.clear_authentication();
select is(current_user::text, 'postgres', 'clear_authentication returns to the connecting role');
select is(auth.uid(), null::uuid, 'and auth.uid() is null again');
select is((select count(*) from tests_proof.note), 3::bigint, 'the connecting role sees every row');

select tests.authenticate_as(:'alice'::uuid);
select tests.clear_authentication();
select is(current_setting('request.jwt.claim.sub', true), '', 'clearing leaves no user claim behind');

select * from finish();
rollback;
