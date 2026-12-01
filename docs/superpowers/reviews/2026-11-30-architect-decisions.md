# GearForge v1.5: architect decisions (2026-11-30)

For `ralphloop/task.md`, Tasks 17 and 18, on the `plan/tasks-17-18` branch. Silence counts as yes for every **Default stands** line. Numbering continues from v1.4's file (D55 to D64).

The spec's own decisions (`docs/superpowers/specs/2026-11-30-gearforge-maintenance-design.md`) are recorded in `task.md` as facts, not repeated here: the tables in `gear`, not ForgeDB (Shawn's pick, A); a Maintenance page and a due badge (Shawn's pick); the event kinds; care tasks per item or per type in the household; Log it records a maintenance event tied to the task; two tasks.

**Who decided:** Shawn approved the scope and approach (2026-11-30: "A", "your pick", then "continue the best you can using your own recommendations"), and the planner merges plans and tasks (owner, 2026-11-27). Every line below is the planner's call, for Shawn to check afterwards.

## Must answer before chain.sh

None. The authorization rules are the spec's (section 4): a person reads the events and tasks of items they can reach and of their household; members of the household write; every write needs the caller set up and not suspended. No loop file, grant on an existing table, or infrastructure changes.

## Default stands unless you object

D65: Any household member may delete events and care tasks, not only household admins (task.md: Tasks 17 and 18, the policies). ForgeDB lets only admins and owners delete items and collections; an event or task is smaller and easier to put back. Other: admins and owners only.

D66: An event's item, and a care task's item, type and household, are set once (no update grant on them), so an event never moves to another item (task.md: the grants). Other: allow moving, with the same checks.

D67: When a care task has never been done, its first due date counts from the item's purchase date, else from the day the task was made (task.md: Task 18, `gear.care_due`). A brand-new "every 365 days" default doesn't make all matching gear overdue at once. Other: due at once; or never due until first done.

D68: Archived gear is never due and doesn't appear on the Maintenance page or carry the badge, but keeps its tasks and history (task.md: Task 18, `gear.care_due` joins active items only).

D69: "Due soon" is the next 30 days, and "today" is the viewer's local date; the due badge on My gear marks only overdue gear (task.md: Task 18, `care.ts`). Other: a badge for due soon too.

D70: The event and care forms are disabled while a save runs (a `fieldset`), so nothing typed meanwhile is lost when the form starts over (found while testing: typing during a save emptied the next entry). Task 17's events check depends on it.

D71: The History and Care cards refresh each other by being drawn afresh (a React `key`) when the other changes: logging a task adds an event to History, and changing or deleting an event in History moves the Care dates (task.md: Task 18, `ItemFormPage.tsx`).

D72: `Textarea` is created in Task 17, exactly as `Design.md` has described it since v1 (it was listed but never built).

D73: v1.3's details check and v1.4's locations check are rerun by both tasks; the details check still fails exactly its one field-list case (D59). Task 18 also reruns Task 17's events check.

D74: Run with `chain.sh` for Tasks 17 and 18 (it merges each `RATIFIED` task in turn); the planner checks each merged PR (files byte-identical to the plan, own boxes only) and refreshes the review app.

D75: No seed change: the review app starts with no events or care tasks; the checks make and remove their own.
