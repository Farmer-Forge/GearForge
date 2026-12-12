# GearForge: maintenance (the event log, care tasks and what's due) (design)

- Date: 2026-11-30
- Status: **approved by Shawn, 2026-11-30**: in GearForge's own `gear` schema ("A"); a Maintenance page plus a "due" badge on My gear ("your pick"); and the other proposals as offered (event kinds, logging from the item's page, care tasks per item and per type, marking a task done logs an event, two tasks). Every call below that isn't his is marked **(the planner's call)**.
- Piece 3 of 5 of the gear record extensions (tongs `TODO.md`). Builds on Task 16 (v1.4, `main` `8376aa1`). Piece 4 (the logbook) reads the same event log.
- Built by: GearForge's loop as **Task 17 (the event log)** and **Task 18 (care tasks and what's due)**, one plan (v1.5), architect → adversary → `chain.sh` (it merges each `RATIFIED` task; the planner checks each).
- Inputs (kept outside the repository): the 2026-11-27 draft SQL (sections 1 and 2) and the concept log.

## 1. What and why

A long-time owner keeps two things about each piece of gear: **what happened to it** (re-proofed, inspected, patched, modified) and **what it needs and when** (re-apply DWR every year; inspect the gel coat every six months). Shawn wants both, and to see at a glance what's overdue.

- **Task 17, the event log:** one row per thing that happened to an item, listed and added on the item's page.
- **Task 18, care tasks and what's due:** instructions with an optional interval, for one item or as a default for every item of a type in the household; each one's next due date comes from the last time it was done; a Maintenance page lists what's overdue and due soon; My gear marks overdue gear.

## 2. Goals, non-goals, anti-goals

**Goals**
- Log, edit and delete events on an item; see its history newest first.
- Add, edit and delete care tasks for an item, or for all gear of its type; "Log it" on a task records an event tied to the task, which moves its due date.
- A Maintenance page: overdue, then due in the next 30 days, across all the household's gear.
- A "due" badge on My gear for gear with an overdue task.

**Non-goals (later)**
- Reminders by email or push.
- The logbook timeline across all gear (piece 4), photos of events (piece 5), loans as their own table.
- Editing the due date by hand (the draft's `next_due_on` override).
- An event kind "retired": gear out of use is archived (D44's reasoning).
- Sharing events or tasks between households.

**Anti-goals**
- **Another household seeing or touching** an event or task.
- **A task's events on the wrong item:** an event tied to a care task is always for an item that task covers.
- **A ForgeDB change.** New tables are in `gear`.
- **Anything else changing:** saving gear, locations, kits, trips, weights, the sort.

## 3. Approaches

- **A. In GearForge's `gear` schema (chosen, Shawn 2026-11-30).** One plan, no ForgeDB release; access built on ForgeDB's helpers (`forge_private.can_read_item`, `forge_private.is_household_member`). Another ForgeDB app couldn't reuse it without moving it later.
- **B. In ForgeDB, as v0.3.0.** Rejected for now: twice the work (a ForgeDB plan, loop and release, then a copy), and no other app needs it yet.
- **Due list on the item page only.** Rejected by Shawn in favour of a Maintenance page and a badge.

## 4. Data (all in `gear`)

**`gear.item_event`** (Task 17): `id`; `item_id` → `forge.item` (cascade: an event means nothing without its item); `kind` (`maintenance`, `inspection`, `repair`, `modification`, `purchase`, `loan`, `milestone`, `note`); `occurred_on` date (default today); `title` (1 to 120 characters, trimmed); `notes` (up to 4,000); `cost` numeric(10,2) ≥ 0; `performed_by` (up to 120); `created_by` → `public.profile` (set null); `created_at`, `updated_at` with the touch trigger. Index on (`item_id`, `occurred_on` desc). Task 18 adds `care_task_id` → `gear.care_task` (set null: the history stays when a task is deleted).

**`gear.care_task`** (Task 18): `id`; `household_id` → `forge.household` (cascade); exactly one of `item_id` → `forge.item` (cascade) or `type_id` → `forge.type` (block: vocabulary never vanishes under its users); `title` (1 to 120); `instructions` (up to 4,000); `interval_days` (1 to 3,650; null = "as needed", never due); `starts_on` (the day it was added, in the person's own calendar; **the planner's call, plan review**); `created_by`, `created_at`, `updated_at`. A task for an item must be in that item's household (a trigger: `23514`).

**Access (row level security, both tables):** only members of the item's (or task's) household read, add, change and delete. A person one of the household's collections is shared with sees the item, but none of its events, tasks or due dates. **(Codex gate, 2026-12-12:** the first version let anyone who can reach the item read them, which broke the anti-goal "another household seeing an event or task"; see D80.) Every write also requires the caller to be set up and not suspended (`gear.is_caller_set_up()`, `gear.is_caller_suspended()`), like GearForge's functions. **(the planner's call)** Grants name their columns; `created_at` and `updated_at` aren't writable (`01000` test 13). Writes are plain inserts, updates and deletes from `src/lib/`, like list entries.

**An event tied to a task** (`care_task_id` set) must be for an item the task covers: the task's own item, or an item of the task's type in the task's household (`23514`, a trigger on `gear.item_event`).

**What's due — `gear.care_due` (a `security_invoker` view, Task 18):** one row per task and item it covers, with whether the item is archived: an item task covers its item; a type task covers every item in its household whose primary type is that type. The Maintenance page and the badge leave archived gear out; its own page still shows its dates. **(the planner's call, plan review)** For each: `last_done_on` = the latest `occurred_on` of an event tied to that task on that item; `next_due_on` = (`last_done_on`, else the item's `purchase_date` trait, else the task's `starts_on`) + `interval_days`; null when the task is "as needed". **(the planner's call:** a brand-new task doesn't make every matching item overdue at once; a purchase date, when known, is the better start.)

## 5. Behaviour

**Item page (existing items only), Task 17:** a **History** card under the form: the item's events, newest first (by date, then newest entry), each with its date, kind, title, cost (as `$12.50`) and who did it, the notes under it, and **Edit** and **Delete** (Delete asks first). A **Log an event** form: Date (today), Kind (select, Maintenance first), What happened (the title), Notes, Cost (USD), Done by. Titles are trimmed by the app. **(the planner's call, plan review: the labels follow the screen)** No events yet: "Nothing logged yet."

**Item page, Task 18:** a **Care** card above History: the tasks that cover this item (its own, and its type's defaults, marked "all <Type>"), each with its interval ("every 365 days" or "as needed"), last done and next due (overdue in the warning colour), and **Log it** (a small inline form: date, today; notes), **Edit**, **Delete**. **Add a care task**: Task (the title), Instructions, Every (days, empty = as needed), and **For every <Type> item** (a checkbox; off = this item only). "Log it" adds a `maintenance` event titled with the task's title, tied to the task.

**Maintenance page (`/maintenance`, in the nav after Locations), Task 18:** **Overdue** (next due before today, oldest first), then **Due in the next 30 days** (soonest first); each line: the item (a link to its page), the task, the due date, last done, and **Log it**. Nothing due: "Nothing is due. Care tasks with an interval show here when they come due."

**My gear, Task 18:** a **due** badge (warning tone) on gear with an overdue task, next to the existing badges.

**Dates:** shown as `Nov 30, 2026` (the existing trip date format). "Today" is the browser's local date. **(the planner's call)**

## 6. Glossary (`CONTEXT.md`)

**Event**: something that happened to an item (maintenance, an inspection, a repair…), on a date. **Care task**: what an item needs, with an optional interval; for one item, or for all gear of a type. **Due**: a care task's next date has come (overdue) or comes within 30 days (due soon). **(the planner's call)**

## 7. Where it lands

- **Task 17:** migration `20261130000100_create_item_event.sql`; test `02100_item_event.test.sql`; `src/lib/events.ts`; `src/pages/gear/ItemHistory.tsx`; `ItemFormPage.tsx`; `Design.md` (the history list); `CONTEXT.md` (event); an events browser check.
- **Task 18:** migration `20261130000200_create_care_task.sql` (the table, `item_event.care_task_id` and its trigger, `gear.care_due`); test `02200_care_task.test.sql`; `src/lib/care.ts`; `src/pages/gear/ItemCare.tsx`; `src/pages/maintenance/MaintenancePage.tsx`; `App.tsx`, `Nav.tsx`, `GearListPage.tsx`, `ItemFormPage.tsx`; `Design.md`; `CONTEXT.md`; a care browser check.
- **Not changed:** ForgeDB, the seed, `gear.save_item*`.
- **Earlier checks rerun:** gear, paging, sort, locations; details with its one expected failure (D59).

## 8. Left to the builder (plan)

- File and component names, test numbering, exact markup.
- How the due rows are fetched for the badge (the view, filtered).
