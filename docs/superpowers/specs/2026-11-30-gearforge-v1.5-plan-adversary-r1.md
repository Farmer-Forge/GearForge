# Plan adversary: ralphloop/task.md (v1.5, Tasks 17 and 18), round 1, 2026-12-03

**Verdict:** 0 High, 2 Med, 6 Low. Architect can fix: 8. Decision for Shawn: 0.

## Findings

### F1. The event's care-task trigger fires on every update, so after an item's type changes its logged events can't be edited, and deleting their author's account fails
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 18, Step 1 (`20261130000200_create_care_task.sql`: `item_event_check_care_task`, `before insert or update on gear.item_event`)
- **Failure:** Pat logs "Re-apply DWR" (a rain_gear type task) on Shell B, then changes Shell B's type on the gear form (`gear.save_item` deletes and re-adds its `item_type` row). The event's `care_task_id` no longer covers the item, so any later update of that row raises `23514`. Editing the event's notes in History shows "Couldn't save: care task 12 does not cover item 34". Deleting Pat's auth user cascades to `public.profile`, then sets `item_event.created_by` to null. That RI update fires the same BEFORE UPDATE trigger, which raises, and the account deletion fails. The project is shared with other apps (ADR 0003), so a user deletion started from any of them is blocked. Ratify is told that "any hole … the task's own checks don't catch is a rejection", so if it tries this the chain stalls.
- **Fix:** Make it `before insert or update of care_task_id, item_id on gear.item_event`. Neither column is update-granted, so in practice it checks only on insert. A stale tie is harmless because `care_due` joins only the items a task covers. Add `02200` tests: change `:shell_b` to `tent` with `gear.save_item`, then `lives_ok` an update of the tied event's notes, and `lives_ok` deleting the author's profile as the owner. Update `plan(28)`, the Verify's `Tests=28`, the totals and Review Focus 25.
- **Evidence:** reasoning only (`20261121000400` lines 145 to 148 replace the primary type; `public.profile.id` references `auth.users on delete cascade`, `20261109000100` line 28; RI set-null actions fire user row triggers on the referencing table)

### F2. Two `02200` tests can't fail when the household conditions they appear to test are removed, and several write rules have no test
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 18, Step 1 (`02200_care_task.test.sql` tests 22 and 25), Task 17 and 18 tests in general, and Review Focus 25
- **Failure:** Test 22 ("Pat's rain gear default doesn't cover Sam's rain gear") and test 25 ("nor log Pat's task on his own gear") run as Sam, who can't see Pat's task under RLS. Both still pass if `i.household_id = t.household_id` is dropped from `care_due` or from `check_item_event_care_task`. The Self-Review admits this. Also untested: a never-set-up caller writing a care task, a suspended caller updating or deleting a care task, and deleting an item or household that has an item task with tied events. `forge/db-conventions.md` asks for cascaded-delete tests ("Test a parent and child deleted in one statement, and a household deleted with nested collections").
- **Fix:** As the owner (after `tests.clear_authentication()`, where RLS doesn't hide rows), assert `count(*) from gear.care_due where care_task_id = :dwr and item_id = :sam_shell` = 0, and `throws_ok` inserting an event on `:sam_shell` tied to `:dwr` with `23514`. Add a never-set-up user (Lee) for `care_task` insert, Sue's update (`42501`) and delete (no-op), and a `lives_ok` delete of an item (and of a household) that has an item task with tied events. Update the counts and Review Focus 25.
- **Evidence:** reasoning only (traced tests 22 and 25 against the view and trigger with the household condition removed; both still return 0 or raise from RLS invisibility)

### F3. Each card redraws the other with a new `key`, which throws away whatever was being typed there
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 18, Step 2 (`ItemFormPage.tsx`: `careKey`/`historyKey`; D71)
- **Failure:** Type a care task's instructions in the Care form, then log or edit an event in History. `onChange` bumps `careKey`, `ItemCare` remounts, and the draft (and any open Log it form) is gone. The same happens the other way: Log it remounts History and clears a half-typed event. No check covers it.
- **Fix:** Pass a refresh counter prop instead of a `key`, and in each card call `reload()` from a `useEffect` on that counter, so the list updates and the form state stays. Record it in D71.
- **Evidence:** reasoning only (`useLoad` keeps state per mount; a key change remounts the whole card)

### F4. On an archived item the Care card says "Not done yet" even right after Log it
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 18, Step 2 (`care.ts` `loadItemCare`, `ItemCare.tsx`)
- **Failure:** The card lists tasks from `gear.care_task` but takes its dates from `gear.care_due`, which joins active items only (D68). An archived item shows its tasks with "Not done yet". Log it succeeds and History gains the event, but the card still says "Not done yet", which invites logging it again. A type task from another household the person belongs to would show the same way, and its Log it would fail with `23514`.
- **Fix:** For an archived item, show the last done date from History's events tied to the task (or say "archived: never due" instead of the date line). Filter type tasks to the item's household. Add a check case: archive the jacket, Log it, and expect "Last done …".
- **Evidence:** reasoning only (from the extracted `care.ts`, `ItemCare.tsx` and the view's `on i.is_active`)

### F5. A new task's first due date counts from its UTC creation date, while "today" is the viewer's local date
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 18, Step 1 (`care_due`: `(t.created_at at time zone 'utc')::date`), and the care check case "a task for every item of the type shows its badge, interval and next due date"
- **Failure:** In the US evening (after 16:00 to 19:00 local), the UTC date is already tomorrow, so an "every 30 days" task made then is first due one day later than the person expects (D69 says "today" is local). The care check compares against Node's local `TODAY + 365`. It passes only because the worker image (`node:22-slim`, no `TZ`) runs in UTC, an assumption the plan doesn't state, so a rerun on a non-UTC host fails at those hours.
- **Fix:** Record the UTC creation date as a D-line, or pin `TZ=UTC` in the check's command. An alternative: let the app send a local start date. That is a schema change, so pick it only if Shawn wants it.
- **Evidence:** reasoning only (`ralphloop/worker.Dockerfile` is `FROM node:22-slim` and nothing in it or `doloop.sh` sets `TZ`)

### F6. The due badge and the Maintenance page silently stop at 1,000 rows
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 18, Step 2 (`care.ts`: `loadOverdueItemIds`, `loadDue`)
- **Failure:** `supabase/config.toml` has `max_rows = 1000`. `care_due` returns one row per task and item, so a household with a few type tasks over a few hundred items can pass 1,000 overdue rows. Some gear then loses its badge, and the Maintenance page drops rows, with no error. This depends on a large household, which the plan doesn't assume.
- **Fix:** Order and page these reads (`.range()` until short), or state the limit in the spec's non-goals.
- **Evidence:** reasoning only (`supabase/config.toml` line 18)

### F7. Some labels and one rule differ from the binding spec without a decision line
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 17, Step 2 (`ItemHistory.tsx`), Task 18, Step 2 (`ItemCare.tsx`), Task 17, Step 1 (the `title` check)
- **Failure:** The spec (section 5) names the fields Title (event), Title (care task) and "For all <Type> gear". The plan uses "What happened", "Task" and "For every <Type> item". Spec section 4 says `title` is "trimmed", but the database only refuses a blank title: a REST insert keeps leading and trailing spaces. Ratify compares the work with the spec and may flag the mismatch.
- **Fix:** Match the spec's labels, or add a D-line recording the new labels. Either trim in the database (`check (title = pg_catalog.btrim(title) …)`) or record that the app trims.
- **Evidence:** reasoning only (spec sections 4 and 5 against the extracted files)

### F8. Review Focus 25 cites the wrong tests, and the two deliberate exceptions to the DB conventions aren't recorded
- **Severity:** Low
- **For:** architect can fix
- **Where:** Review Focus 25, Task 18, Step 1, and the decisions file
- **Failure:** Review Focus 25 says the item-task household trigger is `02200` test 25. It is test 24; 25 is the event trigger. Its `02100` list ("1 to 18, 22 to 24") leaves out 19 to 21, the suspended and never-set-up refusals. `forge/db-conventions.md` says "Triggers that judge other rows are `security definer`" and that audit columns are set by a trigger. The plan's triggers are invoker (forced by `01000` test 9, and fail-closed) and `created_by` uses `default auth.uid()` with no insert grant. The plan says neither is a deliberate exception. Ratify reads both Review Focus and the conventions, so either could turn into a rejection.
- **Fix:** Correct the numbers. Add a D-line: invoker triggers because `01000` test 9 allows no new definer function, fail-closed under RLS, and run as the table owner from RI actions; `created_by` is safe because it isn't insert-granted.
- **Evidence:** reasoning only (counted the assertions in both test files; `forge/db-conventions.md` lines 56 and 94)

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | F1 (a cascade blocked by a trigger). Otherwise clean. Both tables have RLS on. `anon` has no grant (`01000` and both tests check this). Grants name their columns: `item_id`, `household_id`, `type_id`, `care_task_id`, `created_by` and the times aren't updatable, and `created_by` and the times aren't insertable. Linking attacks: an event on another household's item fails the insert policy. Another household's task, or a task not covering the item, fails the event trigger (`23514`). An item task for another household's item fails the household trigger. `household_id` set to another household fails the policy. Both trigger functions are invoker with `search_path = ''` and revoked from PUBLIC and anon; they can only run as triggers. `care_due` is `security_invoker`. Share recipients reading events and item tasks via `can_read_item` is what the spec says. Last-owner and self-escalation: N/A (no role or admin columns). |
| 2 Interfaces | clean. `gear.is_caller_set_up`/`is_caller_suspended` (Task 9, `20261121000100`, granted to authenticated), `forge_private.get_default_household_id` (granted to authenticated), `can_read_item`, `is_household_member`, `touch_updated_at`, `GearItem.typeId`/`typeName`, `useLoad`'s `{ state, reload }`, `inputToAmount` and `MeasureInput` all exist as used. Task 18's `ItemHistory({ itemId, onChange })` matches its Produces. Small wording slip: Task 17 calls the gear helpers "ForgeDB, Task 9"; they are GearForge's. |
| 3 Dark code | clean. Every file is given byte for byte (22 blocks), and plan-match pins each one. Ordering ties are explicit (events by date then id; due rows by date, name, task id). |
| 4 Verification | F2 and F5. Test counts match `plan(25)` and `plan(28)`, and the events (17) and care (23) case counts match their `ok()` calls. Because plan-match pins every file, a wrong implementation can't get past Verify; the gaps matter for regressions and for ratify. The D70 fieldset is exercised by the events check's back-to-back logs, since Playwright's `fill` waits for an enabled field. |
| 5 Snippets | not run: the caller ruled out the throwaway stack, and this machine has no `node_modules`, so no esbuild or typecheck. I relied on the architect's stated run (631 and 659 tests, app check, events 17/17, care 23/23). Read-only checks I did run: I extracted all 22 "with exactly this content" blocks from Tasks 17 and 18, and diffed the replaced files against `main`. `dates.ts`, `ItemFormPage.tsx`, `Design.md`, `CONTEXT.md`, `App.tsx`, `Nav.tsx` and `GearListPage.tsx` change only by the intended lines. |
| 6 Loop fit | clean, apart from the ratify-rejection risks in F1, F7 and F8. One PR per task. The migration and tests are in Step 1, and code using the generated types is in Step 2. Task 18 adds its own migration and doesn't edit Task 17's. Each Verify cleans up after itself (`0` and `0,0`). No human or browser-only step is inside a task (QC comes after the merge). No real infrastructure is touched. |
| 7 Defaults and retro | N/A for defaults and retro: the repo has no `create-new-project.md` or `retro-findings.md`. `forge/db-conventions.md`: followed for names, commented and indexed foreign keys, `text` plus check (not enums), touch triggers and policy sentences. Not followed or not recorded: definer triggers, the audit trigger and cascaded-delete tests (F2, F8). |
| 8 Blast radius | F1. `public.profile` and `auth.users` are shared with the other apps on the project, and their delete cascade now reaches GearForge's trigger. `forge.item` deletes cascade into both new tables, and the care task cascade sets `item_event.care_task_id` to null (fine, the trigger ignores null). `forge.type` gains a `restrict` reference; no code path deletes types today. `forge.item_type` changes from `save_item` now affect event updates (F1). The seed, `config.toml`, the loop files and ForgeDB files are unchanged. The Nav adds one link, and the console crawl gains `/maintenance` for every dev user (checked). |
| 9 Free pass | F3, F4, F6, F7. As an attacker with a login: nothing beyond your own household. A far-future `occurred_on` set over REST could make `care_due` overflow a date and break your own household's My gear page; that only hurts yourself, so it isn't listed. As the worker: every step can be built literally. |
