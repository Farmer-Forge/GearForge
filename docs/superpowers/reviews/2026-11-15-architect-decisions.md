# GearForge v1: architect decisions (2026-11-15)

For `ralphloop/task.md` on the `plan/task-md` branch. Tick every **Must answer** box before `chain.sh`. Silence counts as yes for every **Default stands** line.

The settled decisions from the plan brief are recorded in `task.md` as facts, not repeated here: the task order of spec section 11, Task 3 as the first security-bearing task with the ratify proof, the ForgeDB v0.2.0 copy by the planner, migration timestamps from `20261117000000`, the loop's app contract, the three dev users and their dev-only passwords, the stack, `forge.ensure_profile()`, grams with a per-person weight unit, Tick all through `forge.set_item_checked`, "+ Kit" offering only kits, the shortest-route override, and spec section 12 as out of scope.

## Must answer before chain.sh

- [ ] D1: The planner copies ForgeDB v0.2.0's three migrations (`20261116000100_add_item_collection_quantity.sql`, `20261116000200_create_item_collection_trait.sql`, `20261116000300_extend_trait_value_guards.sql`) and its test `00700_link_quantity_and_traits.test.sql` from the tag `v0.2.0` (commit `331fe24`) onto `main`, byte for byte, in a PR Shawn merges after Task 3 and before Task 4. Options: the planner copies them before Task 4 | the copy becomes a loop step. Draft assumes the planner copies them (task.md: Task 4 header and Step 1, which checks all 30 ForgeDB files against embedded sha256 values, and that there are exactly 14 ForgeDB-era migrations and 16 ForgeDB tests, and stops with `BLOCKED:` otherwise). ForgeDB v0.2.1 (one migration and test `00800`) is not needed by this plan: copy it after Task 8, or, if it is copied earlier, update Task 4 Step 1's sha256 list and counts in the same PR. If wrong: workers can't reach GitHub, so a loop step could only paste the files from the plan's text, and nothing would prove they match the tag.
- [ ] D2: Task 3 is run by Shawn by hand with `ralphloop/ratify-proof.md` (plant: the read policy on `gear.profile_setting` as `using (true)`, with tests 12 and 13 of `01100_profile_setting.test.sql` removed and `plan(16)`), then `chain.sh` runs Tasks 4 to 8. Tasks 2 and 3 can run while nothing else is waiting; Task 2 by `doloop.sh` or `chain.sh`. Options: as drafted | skip the proof. Draft assumes the proof runs (task.md: header, Task 3's "How this task is run", Task 4 Step 1). If wrong: Task 4 Step 1 finds no `REJECTED: Task 3` / `RATIFIED: Task 3` pair in `activity.md` and blocks the chain.
- [ ] D3: The sample data (spec section 10) arrives with **Task 4**, not Task 8, and Sam gets a small set of his own (5 items, Day kit holding Snack bag, and the trip Lake day). Options: Task 4, with Sam's set | Task 8, as the spec's order says. Draft assumes Task 4 (task.md: Task 4 Step 6, Task 8's intro, Review Focus 11). Why: the gate's console check crawls only pages it can reach by links, at most 25 per person. With no data until Task 8, the kit and trip pages would never be crawled while Tasks 6 and 7 build them; and Pat's 27 item links alone use up his 25-page budget, so only Sam's crawl reaches a kit or a trip page. If wrong: the console check can't catch an error on a detail page until Task 8, after those tasks have merged.

## Default stands unless you object

D4: No fix latitude for the worker on any file, not only security files: if a check fails with every file matching the plan, it logs `BLOCKED:`. Draft: none (task.md: Global Constraints 3). Other: allow "the smallest change that fixes" an app file. Every file was run through lint, typecheck, build and the console check at every step, so a failure means something outside the plan changed.

D5: Each task's Verify runs a **plan-match check** that compares every file the task gives with the plan's block, byte for byte. Draft: yes (task.md: Global Constraints 2, every Verify). Other: rely on ratify's reading of the diff.

D6: Package versions, pinned exactly: React 19.3.1, Vite 8.3.8 with `@vitejs/plugin-react` 6.3.0, Tailwind 4.3.5, TypeScript **6.0.3** (`typescript-eslint` 8.72 supports TypeScript below 6.1, so not 7.0), **React Router 7.18.5** (not 8.5, whose API the plan doesn't use), supabase-js 2.119.0, ESLint 10.15.0 with `typescript-eslint` and `eslint-plugin-react-hooks` 7.1.1 (its recommended set, including the React Compiler rules). `npm install` runs once, in Task 2 Step 1, and writes `package-lock.json`. (task.md: Task 2 Step 1.) Other: newer majors.

D7: First-time setup is "has a `gear.profile_setting` row". `RequireAuth` runs `forge.ensure_profile()` on every load, not only during setup (ForgeDB's README asks for it after every sign-in), then sends anyone without the row to `/setup`. Setup inserts the row; the profile page updates it. There is no API upsert, because `profile_id` has no update grant. (task.md: `src/auth/account.ts`, `RequireAuth.tsx`.) Other: a `gear.save_weight_unit()` function.

D8: A signed-in visit to `/` goes to **My gear** (Task 5 on; the profile page until then). (task.md: `HomePage.tsx`.) Other: Trips.

D9: `Design.md` gains three patterns, each with its component: **Button link** (`ButtonLink.tsx`: navigation drawn as a Button, so the console check can follow it) and **Page header** in Task 2, **Chip** (the type filter) in Task 5. `Table.tsx` also exports `THead`, `TBody` and `Tr`, and Badge's neutral tone also marks **archived**. (task.md: Task 2 Step 3, Task 5 Step 2.) Other: different patterns.

D10: Copy and small UI calls: "My gear", "Add item", "New kit", "New trip", "+ Kit", "+ Item", "Tick all", "Trip only", "Edit", "Remove", "Archive kit", "Delete trip"; empty states such as "No gear yet. Add your first item."; a kit's own entries sit under a heading with the kit's name, first; on a trip the kits come first by name and "Trip only" last; Tick all is turned off once every row under it is ticked (there is no "untick all"). (task.md: the pages in Tasks 5 to 7.) Other: different wording.

D11: Only a list's own entries are edited on its page: on a kit, its own rows (quantity, worn, remove); on a trip, its trip-only rows. A nested kit's rows are edited on that kit, which its heading links to. "Remove" sits on the heading of a kit that is directly on this list. (task.md: `KitDetailPage.tsx`, `TripDetailPage.tsx`.) Other: edit every row in place.

D12: No rename for kits and trips, and no item description field (the spec lists neither). Kits and trips are archived or deleted from their detail page, with a confirm that says what else is affected. (task.md: Tasks 6 and 7.) Other: add rename.

D13: Saving an item is several API calls (the item, then its type, then its trait values, which are deleted and inserted again on each save), not one transaction. A false boolean is stored as no row. (task.md: `src/lib/items.ts`.) Other: a `gear.save_item()` function.

D14: The type list is sorted by name with Other last, not grouped by area. Display names include "Knife or tool", "PFD", "Water container". (task.md: `20261117000200_create_gear_vocabulary.sql`, `vocabulary.ts`.) Other: grouped by area.

D15: Weights: metric input in whole grams, imperial input in ounces only (one decimal shown), both stored as whole grams; the display rules are `Design.md`'s. An unweighed row shows "—" and a "no weight" badge. (task.md: `src/lib/weight.ts`, `WeightInput.tsx`.) Other: pounds and ounces input.

D16: Trips are listed newest first by start date, with undated trips last; dates show as "Jun 12–16, 2026". (task.md: `TripListPage.tsx`, `src/lib/dates.ts`.) Other: by name.

D17: GearForge's own catalog test (`01000_gear_conventions.test.sql`) adds one rule the spec only implies: **no `gear` function is security definer** (ForgeDB's functions do the access checks). (task.md: Task 3 Step 2.) Other: allow definer functions with an explicit check.

D18: The seed's sample data, in detail: Pat has 27 items (Duct tape unweighed), Base kit, Cook kit holding Fuel bag, Boundary Waters (Jun 12–16, 2026; 4 rows ticked; trip-only worn rain jacket and boots, food and paddling gear) and Superior Hiking Trail (Aug 20–27, 2026). Pat and Admin are imperial, Sam metric. (task.md: Task 4 Step 6.) Other: different sample data.

D19: The browser checks in Verify are written to `/tmp` from the plan's text and are not committed (no app test suite in v1, spec section 13); Task 8 takes them out of `task.md` again for its regression pass. (task.md: Tasks 3, 5, 6, 7, 8.) Other: commit them under `scripts/`.

D20: ADR 0003 named the planning machine ("… re-checks those before every hosted `db push`"), which the private-details grep over `docs/` catches in every Verify. This plan's commit changes that word to "the planner", as the spec copy already says. Draft: changed (`docs/adr/0003-nothing-in-public-on-the-shared-project.md`). Other: exclude `docs/adr/` from the grep.
