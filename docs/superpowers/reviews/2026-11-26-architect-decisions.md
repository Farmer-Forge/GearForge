# GearForge v1.2: architect decisions (2026-11-26)

For `ralphloop/task.md`, Task 14, on the `plan/task-14` branch, revised after plan-adversary round 1 (0 High, 2 Med, 1 Low; `docs/superpowers/specs/2026-11-26-gearforge-v1.2-plan-adversary-r1.md`). Silence counts as yes for every **Default stands** line. Numbering continues from v1.1's file (D1 to D30).

The spec's own decisions (`docs/superpowers/specs/2026-11-26-gearforge-gear-sort-design.md`, sections 3 and 4) are recorded in `task.md` as facts, not repeated here: clickable headers for Name, Type, Brand and Weight; ascending first, the sorted header reversing; the sort in the address as `sort` and `desc=1`, left out for the default; blanks last in both directions; ties in name order; weight by grams; case-insensitive text; paging and the back link following the sort; front-end only.

## Must answer before doloop.sh

None. The spec settles the scope and every rule a user would notice, and Task 14 touches no database, auth, loop or infrastructure file.

## Default stands unless you object

D31: **Run with `doloop.sh`, Task 14 alone,** as the spec says; Shawn QCs it on the review app and merges the PR. `chain.sh` would also work (it stops after the last task), but there is nothing to chain. (task.md: the v1.2 header paragraph.)

D32: **The text comparison's locale is fixed to `'en'`** (`localeCompare(…, 'en', { sensitivity: 'base' })`), so the order is the same in every browser, whatever its language. Other: the browser's own locale, which could order a few names differently for someone with another language set. (task.md: Task 14 Step 1, `gearFilter.ts` `compareValues`.)

D33: **Name sorts by the order `loadItems()` already gives** (the database's collation, then id), and Name descending is that order reversed, so the default list is exactly today's. Type and brand use D32's comparison. Other: sort names in the browser like the other columns, which could move a few rows in today's default list. (task.md: `sortRows`.)

D34: **A brand that is only spaces counts as blank** (it goes last). Other: sort it as an empty string, first. (task.md: `sortValue`.)

D35: **The headers are buttons, not links.** A sort changes this page; it doesn't go to another one (Design.md's Button vs ButtonLink rule). It also keeps the console check's crawl as it is: Pat's 27 item links already use its 25-link budget, and 4 sort links per page would take budget from them. Other: links to `?sort=…`. (task.md: `SortTh`, and Design.md's new entry.)

D36: **The arrow shows on the sorted column only, and Name shows ▲ by default.** Unsorted headers keep the arrow's space (invisible), so headers don't shift when the sort changes. Other: no arrow until someone picks a sort. (task.md: `SortTh`.)

D37: **Another column always starts ascending.** Nothing remembers that Weight was last descending. (task.md: `GearListPage`'s `sortBy`.)

D38: **Name descending is `/gear?desc=1`** (no `sort`, since `name` is the default). (task.md: `filterParams`.)

D39: **The README isn't changed.** Sorting is ordinary list behaviour and needs no section. Other: a line under the v1.1 notes. (task.md: Task 14's Files line.)

D40: **The Verify reruns two earlier checks, v1's gear check and v1.1's paging check,** because they're the ones that read My gear. The planner ran all seven earlier checks on the Task 14 app, and all passed (Self-Review Notes, v1.2). Other: all seven, as Task 13 did (about 5 more minutes per Verify). (task.md: Task 14 Step 3.)

D41: **The sort check's expected orders are written out from the seed.** If a later task changes Pat's seeded gear, that task's plan has to update the lists (or leave the sort check out of its reruns). Other: compute them in the check, which would repeat the code under test. (task.md: `sort-check.mjs`.)

D42: **Name descending keeps same-named items in id order** (adversary F1, a decision for Shawn, demoted here because the plan works under either answer and it changes only two rows that share a name). The spec said both "that order reversed" and "ties keep the load order in both directions"; the draft follows the tie rule, so paging steps through two same-named items in the same order either way. Other: a plain reverse (higher id first when descending), with the spec's tie rule saying it doesn't apply to Name. (task.md: `gearFilter.ts` `reverseByName`; the sort rules check's same-name cases; the spec copy's section 4.)

D43: **The sort rules check runs `gearFilter.ts` straight in Node 22** (`--experimental-strip-types`), with the Supabase client stubbed by a loader hook, under `LC_ALL=sv_SE.UTF-8`, so the fixed-locale rule can fail. It isn't committed: like the browser checks, it lives in the Verify only. Other: commit it as a test with a test runner, which the app doesn't have (Global Constraints 8: no new packages). (task.md: Task 14 Step 3.)
