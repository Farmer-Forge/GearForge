-- v1.6 (spec 2026-12-12, sections 4 and 5): the logbook. Every event on the
-- household's gear in one list, with its item's name, archived flag and
-- primary type, and a lower-case search text. GearForge's own view and
-- function, in gear (no ForgeDB change, no new table).
--
-- Both run as the caller (a security_invoker view, a security invoker
-- function), so gear.item_event's household-only read policy (D80) and
-- forge.item's own policy decide what anyone sees: a person a collection is
-- shared with sees none of its items' events here, as on the item's page.

create view gear.logbook with (security_invoker = true) as
select
  e.id,
  e.item_id,
  i.name as item_name,
  i.is_active as item_is_active,
  t.name as type_name,
  e.kind,
  e.occurred_on,
  e.title,
  e.notes,
  e.cost,
  e.performed_by,
  e.care_task_id,
  e.created_at,
  pg_catalog.lower(i.name || pg_catalog.chr(10) || e.title || pg_catalog.chr(10) || coalesce(e.notes, '')) as search_text
from gear.item_event e
join forge.item i on i.id = e.item_id
left join forge.item_type it on it.item_id = i.id and it.is_primary
left join forge.type t on t.id = it.type_id;
comment on view gear.logbook is 'Every event the caller can read, with its item''s name, archived flag and primary type: the logbook.';
revoke all on gear.logbook from public, anon;
grant select on gear.logbook to authenticated, service_role;

-- The search is a literal substring, never a pattern: %, _, \ and * match
-- only themselves (ilike was rejected, spec section 4). A null or blank
-- query returns every row. The page filters the kind, orders and pages the
-- result through the API, so this is the logbook's only read.
create function gear.logbook_entries(p_query text default null)
returns setof gear.logbook
language sql
stable
security invoker
set search_path = ''
as $$
  select l.*
  from gear.logbook l
  where pg_catalog.btrim(coalesce(p_query, '')) = ''
     or pg_catalog.strpos(l.search_text, pg_catalog.lower(pg_catalog.btrim(p_query))) > 0;
$$;
comment on function gear.logbook_entries(text) is 'The logbook, optionally narrowed to entries whose gear name, title or notes contain the query (a literal, case-insensitive substring).';
revoke execute on function gear.logbook_entries(text) from public, anon;
grant execute on function gear.logbook_entries(text) to authenticated, service_role;
