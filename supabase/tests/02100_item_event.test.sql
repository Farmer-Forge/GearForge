-- v1.5 (spec 2026-11-30, sections 4 and 5): the event log. Pat logs events
-- on his gear; Sam is in another household; Sue is suspended; Lee never
-- finished setup.
begin;
select plan(25);

select tests.create_user('ev-pat@example.test') as pat \gset
select tests.create_user('ev-sam@example.test') as sam \gset
select tests.create_user('ev-sue@example.test') as sue \gset
select tests.create_user('ev-lee@example.test') as lee \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'sue'::uuid);

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Rain jacket', 'rain_gear') as jacket \gset
select gear.save_item('TEST Tarp', 'tarp') as tarp \gset
select tests.clear_authentication();
select tests.authenticate_as(:'sue'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sue tent', 'tent') as sue_tent \gset
select tests.clear_authentication();
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;

-- Pat logs, reads, changes and deletes.
select tests.authenticate_as(:'pat'::uuid);
insert into gear.item_event (item_id, kind, occurred_on, title, notes, cost, performed_by)
values (:jacket, 'maintenance', '2026-05-01', 'TEST Re-proofed', 'Nikwax, two coats', 12.5, 'me')
returning id as ev1 \gset
insert into gear.item_event (item_id, kind, occurred_on, title) values (:jacket, 'repair', '2026-08-15', 'TEST Seam taped')
returning id as ev2 \gset
select is((select string_agg(kind || ':' || occurred_on || ':' || title, ',' order by occurred_on desc, id desc) from gear.item_event where item_id = :jacket),
  'repair:2026-08-15:TEST Seam taped,maintenance:2026-05-01:TEST Re-proofed', 'Pat logs events on his gear and reads them back');
select is((select cost::text || ':' || performed_by || ':' || notes from gear.item_event where id = :ev1), '12.50:me:Nikwax, two coats',
  'with a cost, who did it and notes');
select is((select created_by from gear.item_event where id = :ev1), :'pat'::uuid, 'the author is the caller');
insert into gear.item_event (item_id, title) values (:jacket, 'TEST Today') returning id as ev_today \gset
select is((select occurred_on::text || ':' || kind from gear.item_event where id = :ev_today), current_date::text || ':maintenance',
  'the date defaults to today, and the kind to maintenance');
select lives_ok(format($$update gear.item_event set title = 'TEST Seam re-taped', cost = 4 where id = %s$$, :ev2), 'Pat changes an event');
select is((select title || ':' || cost from gear.item_event where id = :ev2), 'TEST Seam re-taped:4.00', 'and it changes');
select lives_ok(format($$delete from gear.item_event where id = %s$$, :ev2), 'Pat deletes an event');
select is((select count(*) from gear.item_event where id = :ev2), 0::bigint, 'and it is gone');

-- The rules on a value.
select throws_ok(format($$insert into gear.item_event (item_id, kind, title) values (%s, 'retired', 'TEST x')$$, :jacket), '23514', null,
  'a kind that is not on the list is refused (retired gear is archived)');
select throws_ok(format($$insert into gear.item_event (item_id, title) values (%s, '   ')$$, :jacket), '23514', null, 'a blank title is refused');
select throws_ok(format($$insert into gear.item_event (item_id, title) values (%s, %L)$$, :jacket, repeat('x', 121)), '23514', null,
  'and one over 120 characters');
select throws_ok(format($$insert into gear.item_event (item_id, title, cost) values (%s, 'TEST x', -1)$$, :jacket), '23514', null,
  'a negative cost is refused');
select throws_ok(format($$update gear.item_event set item_id = %s where id = %s$$, :tarp, :ev1), '42501', null,
  'an event never moves to another item, even one of Pat''s own (no update on item_id)');
select throws_ok(format($$update gear.item_event set created_at = now() - interval '1 day' where id = %s$$, :ev1), '42501', null,
  'nor are its times writable');
select tests.clear_authentication();

-- Another household: sees nothing, changes nothing.
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select is((select count(*) from gear.item_event where item_id = :jacket), 0::bigint, 'another household sees none of Pat''s events');
select throws_ok(format($$insert into gear.item_event (item_id, title) values (%s, 'TEST Sneaky')$$, :jacket), '42501', null,
  'and cannot log one on Pat''s gear');
update gear.item_event set title = 'TEST Sneaky' where id = :ev1;
delete from gear.item_event where id = :ev1;
select tests.clear_authentication();
select is((select title from gear.item_event where id = :ev1), 'TEST Re-proofed', 'nor change or delete one');

-- Suspended, never set up, and anon.
update gear.profile_setting set is_suspended = false where profile_id = :'sue'::uuid;
select tests.authenticate_as(:'sue'::uuid);
insert into gear.item_event (item_id, title) values (:sue_tent, 'TEST Sue before') returning id as sue_ev \gset
select tests.clear_authentication();
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;
select tests.authenticate_as(:'sue'::uuid);
select throws_ok(format($$insert into gear.item_event (item_id, title) values (%s, 'TEST Blocked')$$, :sue_tent), '42501', null,
  'a suspended person cannot log an event');
select throws_ok(format($$update gear.item_event set title = 'TEST Blocked' where id = %s$$, :sue_ev), '42501', null,
  'nor change one');
delete from gear.item_event where id = :sue_ev;
select is((select title from gear.item_event where id = :sue_ev), 'TEST Sue before', 'nor delete one');
select tests.clear_authentication();
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();
insert into forge.item (household_id, name)
select m.household_id, 'TEST Lee tent' from forge.household_member m where m.profile_id = :'lee'::uuid
returning id as lee_tent \gset
select tests.authenticate_as(:'lee'::uuid);
select throws_ok(format($$insert into gear.item_event (item_id, title) values (%s, 'TEST Uninvited')$$, :lee_tent), '42501', null,
  'someone never set up cannot log an event, even on their own gear');
select tests.clear_authentication();
select ok(not has_table_privilege('anon', 'gear.item_event', 'select'), 'anon cannot read events');

-- Deleting the item deletes its history.
select tests.authenticate_as(:'pat'::uuid);
delete from forge.item where id = :jacket;
select tests.clear_authentication();
select is((select count(*) from gear.item_event where item_id = :jacket), 0::bigint, 'deleting an item deletes its events');
select is((select count(*) from gear.item_event where id = :sue_ev), 1::bigint, 'and nobody else''s');
select has_index('gear', 'item_event', 'item_event_item_id_idx', 'an item''s events are found by an index');

select * from finish();
rollback;
