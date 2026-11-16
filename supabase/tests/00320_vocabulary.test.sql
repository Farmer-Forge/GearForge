-- Vocabulary tables: shape, key rules, immutable key.
begin;
select plan(16);

select has_table('forge', 'type', 'forge.type exists');
select has_table('forge', 'trait', 'forge.trait exists');
select has_table('forge', 'trait_option', 'forge.trait_option exists');
select has_table('forge', 'type_trait', 'forge.type_trait exists');
select has_table('forge', 'collection_type', 'forge.collection_type exists');

insert into forge.type (key, name) values ('test_drill', 'TEST drill');
select throws_ok($$insert into forge.type (key, name) values ('test_drill', 'TEST again')$$, '23505', null, 'a type key is unique');
select throws_ok($$insert into forge.type (key, name) values ('Test Drill', 'TEST bad key')$$, '23514', null, 'a key must be lowercase snake_case');
select throws_ok($$insert into forge.trait (key, label, data_type) values ('test_colour', 'TEST colour', 'colour')$$, '23514', null, 'data_type must be one of the five');

-- Vocabulary that other vocabulary uses can't be deleted (it blocks).
insert into forge.trait (key, label, data_type) values ('test_grade', 'TEST grade', 'option'), ('test_brand', 'TEST brand', 'text');
insert into forge.trait_option (trait_id, value) select id, 'good' from forge.trait where key = 'test_grade';
insert into forge.type_trait (type_id, trait_id) select ty.id, tr.id from forge.type ty, forge.trait tr where ty.key = 'test_drill' and tr.key = 'test_brand';
select throws_ok($$delete from forge.trait where key = 'test_grade'$$, '23503', null, 'a trait with options cannot be deleted');
select throws_ok($$delete from forge.trait where key = 'test_brand'$$, '23503', null, 'a trait a type offers cannot be deleted');
select throws_ok($$delete from forge.type where key = 'test_drill'$$, '23503', null, 'a type that offers traits cannot be deleted');
delete from forge.type_trait where type_id = (select id from forge.type where key = 'test_drill');
select lives_ok($$delete from forge.trait where key = 'test_brand'$$, 'an unlinked, unused trait can be deleted');

select tests.create_user('v-user@example.test') as v_user \gset
select tests.authenticate_as(:'v_user'::uuid);
select throws_ok($$insert into forge.type (key, name, created_at) values ('test_old', 'TEST old', '2000-01-01')$$, '42501', null, 'created_at cannot be supplied by a client');
select throws_ok($$update forge.type set key = 'test_other'$$, '42501', null, 'type.key cannot be changed');
select throws_ok($$update forge.trait set key = 'test_other'$$, '42501', null, 'trait.key cannot be changed');
select throws_ok($$update forge.collection_type set key = 'test_other'$$, '42501', null, 'collection_type.key cannot be changed');
select tests.clear_authentication();

select * from finish();
rollback;
