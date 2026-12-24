# GearForge v1.11: architect decisions (2026-12-24)

Plan: `ralphloop/task.md`, Task 31. Spec: `docs/superpowers/specs/2026-12-23-gearforge-gear-list-fold-design.md`. Numbering continues from `2026-12-20-architect-decisions.md` (D160).

## Must answer before the loop runs

- [x] D168: May the group check delete rows by name in Pat's household? Options: keep the name-based cleanup (every `forge.item` named `CHECK bottle`, any case, and every kit named `CHECK kit A` or `CHECK kit B`, only in Pat's household, before setup and after) | track this run's ids in a file outside the process and delete only those. Draft assumes the first (task.md: Task 31 Step 3, `cleanup` in the group check). If wrong: a `CHECK bottle` that someone made by hand in the dev seed's Pat household on a local stack would be deleted by a run. The first matches every earlier check (Global Constraints 10: checks name their rows `CHECK …` in the seed users' households and delete them by name), and it is what clears a run that stopped half way, whose ids are gone. Plan adversary round 2, F1. **Codex gate round 1 ruled: the second option.** The group check now keeps the ids it makes in `/tmp/gf-checks/group-check-ids.json` and deletes only those, and only while they still carry the check's names in Pat's household, so an id a reset gave to other gear is safe (gate round 2) (task.md: Task 31 Step 3).

## Default stands unless you object

D161: The grouping function's name. Draft: `groupSameName` (task.md: Task 31 Step 1, Interfaces), because `src/lib/lists.ts` already exports a different `groupRows`. Other: `groupRows`, as the spec's Design section names it.

D162: The folded line's accessible name. Draft: its visible text, "Antihistamine ×3", with the ▸ or ▾ hidden from screen readers and `aria-expanded` for open or closed (task.md: Task 31 Step 2), so the spoken name matches what a person sees (WCAG 2.5.3, label in name). Other: an `aria-label` such as "Show the 3 Antihistamine", the spec's example.

D163: The folded line's typical-weight mark. Draft: the total carries "~" when any weight in it is a library typical weight (task.md: `groupRow`), like a single row with a typical weight. Other: "~" only when every weight in it is typical.

D164: The folded line links to nothing. Draft: only its button; each piece of gear's link is on its own row once the line is open (task.md: `groupRow`). Other: the name links to the first row's item.

D165: Three earlier browser checks meet folded rows, on purpose, and get swaps in Task 31's regression line, in addition to Task 30's. Draft (task.md: Task 31 Step 3): the paging check opens "CHECK twin ×2" before it reads the two links; the start check opens every folded line on Still need and counts item links (the needed gear, one link each) instead of table rows; the robin check opens every folded line and reads weights only from rows with a link. Every other earlier check runs exactly as Task 30 ran it, plus the setup-again check. Other: leave the three checks unswapped and expect their failures by name.

D166: The archive. Draft: plan v1.10 (title "v1, …, then v1.10") is archived as `ralphloop/archive/task-v1.10.md` and `activity-v1.10.md`. It ran with `doloop.sh` only, so it has no QC checklist PR to wait for. Global Constraints 1 to 18 and Review Focus 1 to 30 carry over unchanged, and Review Focus 31 is new.

D167: The indent of an open line's rows. Draft: `pl-6` on the name cell's contents (task.md: `itemRow`). Other: a different indent, or a left border.
