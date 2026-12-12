# GearForge v1.5: architect decisions (2026-11-30)

For `ralphloop/task.md`, Tasks 17 and 18, on the `plan/tasks-17-18` branch, revised after plan-adversary round 1 (0 High, 2 Med, 6 Low; `docs/superpowers/specs/2026-11-30-gearforge-v1.5-plan-adversary-r1.md`). Silence counts as yes for every **Default stands** line. Numbering continues from v1.4's file (D55 to D64).

The spec's own decisions (`docs/superpowers/specs/2026-11-30-gearforge-maintenance-design.md`) are recorded in `task.md` as facts, not repeated here: the tables in `gear`, not ForgeDB (Shawn's pick, A); a Maintenance page and a due badge (Shawn's pick); the event kinds; care tasks per item or per type in the household; Log it records a maintenance event tied to the task; two tasks.

**Who decided:** Shawn approved the scope and approach (2026-11-30: "A", "your pick", then "continue the best you can using your own recommendations"), and the planner merges plans and tasks (owner, 2026-11-27). Every line below is the planner's call. Since 2026-12-12 the Codex gate rules on them, not Shawn (he approves only deploys).

## Must answer before chain.sh

None. The authorization rules are the spec's (section 4): a person reads the events and tasks of items they can reach and of their household; members of the household write; every write needs the caller set up and not suspended. No loop file, grant on an existing table, or infrastructure changes.

## Default stands unless you object

D65: Any household member may delete events and care tasks, not only household admins (task.md: Tasks 17 and 18, the policies). ForgeDB lets only admins and owners delete items and collections; an event or task is smaller and easier to put back. Other: admins and owners only.

D66: An event's item, and a care task's item, type and household, are set once (no update grant on them), so an event never moves to another item (task.md: the grants). Other: allow moving, with the same checks.

D67 (revised, round 1 F5): When a care task has never been done, its first due date counts from the item's purchase date, else from the task's `starts_on`, the day it was added in the person's own calendar (the app sends their local date; the database's default is its own date) (task.md: Task 18, `gear.care_task.starts_on`, `gear.care_due`). A brand-new "every 365 days" default doesn't make all matching gear overdue at once. Other: due at once; or never due until first done.

D68 (revised, round 1 F4): Archived gear is never on the Maintenance page and never carries the badge, but keeps its tasks, history and dates: `gear.care_due` covers it with `item_is_active = false`, the Maintenance page and the badge read active items only, and its own page shows its dates (task.md: Task 18, `gear.care_due`, `care.ts`).

D69: "Due soon" is the next 30 days, and "today" is the viewer's local date; the due badge on My gear marks only overdue gear (task.md: Task 18, `care.ts`). Other: a badge for due soon too.

D70: The event and care forms are disabled while a save runs (a `fieldset`), so nothing typed meanwhile is lost when the form starts over (found while testing: typing during a save emptied the next entry). Task 17's events check depends on it.

D71 (revised, round 1 F3): The History and Care cards refresh each other by reloading their data when the other changes (a `refresh` count each), never by being drawn afresh, so a half-typed form or an open Log it survives: logging a task adds an event to History, and changing or deleting an event in History moves the Care dates (task.md: Task 18, `ItemFormPage.tsx`, `ItemCare.tsx`, `ItemHistory.tsx`).

D72: `Textarea` is created in Task 17, exactly as `Design.md` has described it since v1 (it was listed but never built).

D73: v1.3's details check and v1.4's locations check are rerun by both tasks; the details check still fails exactly its one field-list case (D59). Task 18 also reruns Task 17's events check.

D74 (revised 2026-12-12): Run Tasks 17 and 18 with `doloop.sh`, one at a time. Each ends in a PR; the planner checks it (files byte-identical to the plan, own boxes only), gets a Codex gate `APPROVE`, merges, then refreshes the review app. `chain.sh` isn't used because it merges `RATIFIED` tasks itself, and since 2026-12-12 every merge needs the Codex gate first (Shawn).

D75: No seed change: the review app starts with no events or care tasks; the checks make and remove their own.

D76 (round 1, F6): The due badge and the Maintenance page read `gear.care_due` without paging, so the API's row limit (1,000 by default) caps them; a household would need more than 1,000 overdue or soon-due task-and-item pairs to notice. Other: page through the rows, or a function that returns only item ids.

D77 (round 1, F8): The two trigger functions (`gear.check_care_task_household`, `gear.check_item_event_care_task`) are `security invoker`, not `security definer` as `forge/db-conventions.md` has ForgeDB's own trigger functions: they only look at rows the caller may see, so a task or item the caller can't see reads as not covering, which is the refusal wanted; and `01000` test 9 allows no other gear definer function. Both fire only when the columns they judge change (round 1, F1).

D78 (round 1, F8): `created_by` on `gear.item_event` and `gear.care_task` is set by a column default (`auth.uid()`) and kept out of the insert and update grants, instead of ForgeDB's `stamp_audit_columns` trigger: the effect is the same for API callers, and it keeps GearForge's tables free of ForgeDB's private trigger functions.

D79 (round 1, F7): The form labels follow the screens, not the spec's column names: an event's title is "What happened", a care task's is "Task", and the type option reads "For every <Type> item" (the spec copy says so now). Titles are trimmed by the app before saving; the database refuses a blank one and one over 120 characters, but doesn't trim.

D80 (Codex gate, 2026-12-12, PR #33 blocked): Care tasks and events are read by the household only. Task 18's migration narrows both read policies: `gear.care_task` to `is_household_member(household_id)`, and `gear.item_event` (Task 17's rule was `can_read_item`) to members of the item's household. Before, a person a collection was shared with could read the shared items' tasks and events, and those tasks reached their Maintenance page and due badge. That broke the spec's anti-goal ("another household seeing or touching an event or task") and its non-goal (no sharing of events or tasks between households). Four `02200` tests cover it (43 in all). PR #33 is closed, and Task 18 re-runs from the fixed plan.
