# Plan adversary: ralphloop/task.md (GearForge v1.10, Tasks 28 to 30), round 2, 2026-12-21

**Verdict:** 0 High, 1 Med, 7 Low. Architect can fix: 4. Decision for the gate: 4.

Scope: the draft at `c1b1e4d` (branch `plan/v1.10`, base `main` at `455bca5`): Tasks 28 to 30, the v1.10 header lines, Global Constraints 4, 7, 9, 13, 16, 17 and 18, Review Focus 30, and the v1.10 Self-Review Notes (the `@@REPLAY@@` marker not reviewed). Checked against spec `docs/superpowers/specs/2026-12-20-gearforge-library-admin-and-start-over-design.md`, decisions D145 to D156, round 1's report, and the code on `main` that the new tasks call or replace.

| Round 1 finding | Status |
|---|---|
| F1 (stray photo file blocks Start over) | fixed: the guard counts only files `gear.is_photo_path_mine()` accepts (migration `20261220000200`), D146 updated, and `02900` plants two strays (tests 13 and 19) |
| F2 (moved kit not last in its new group) | fixed: a group change takes the highest sort order of all plus one (line 42533); `02800` tests 78 and 79 move the older `backpacking` and find it last in Camping |
| F3 (small-kit half of "offered" untested) | fixed: the library admin check builds `CHECK Shell kit` and checks both pages with the small kit active, retired and with only retired gear; Review Focus 30 now cites that check |
| F4 (kit name index untested) | fixed: `02800` test 104 |
| F5 (Up after a removal untested) | fixed: `02800` tests 100 and 101 move a line across the gap |
| F6 ("restore it instead" for an active holder) | fixed for the active holder (test 32 names it); the retired message still names only the key, see F16 |
| F7 (Interfaces names) | fixed: Task 29 says "the eleven library functions" and `loadAdminTypes` (`admin.ts`), and Task 30 no longer lists `allRows` |
| F8 (0.7 s head start in the race check) | fixed: `held()` polls `pg_stat_activity` for the first session's `pg_sleep(2)`, for up to 10 s |

## Findings

### F9. Start over removes the household's photo files before the server can refuse, so a refused Start over still deletes every photo, including a co-member's
- **Severity:** Med
- **For:** decision for the gate
- **Where:** Task 30, Step 1 (`src/lib/startOver.ts`, `startOver()`) and Step 3 (the setup-again check, "Refused: someone else shares the household", line 46540, and `ok('and nothing was deleted', …)`, line 46549)
- **Failure:** `startOver()` lists and removes every photo file the caller can reach, then calls `gear.admin_start_over()`. When the function refuses (another member shares the household, the caller belongs to a second household, or isn't the owner), the files are already gone and the rows stay, so the household's gear shows broken photos for good. In a shared household those are the other member's photos too, which is the "Start over reaches someone else's data" anti-goal and the case Review Focus 30 says is covered. Today a second membership can be made only through `forge.create_household()` (the admin's own household); a co-member needs a future invite flow or another app in the shared project. The check can't see the loss: its refusal case runs on a household with no photo, and "and nothing was deleted" counts only items and the settings row.
- **Fix:** Question: should the app stop before removing files when the server will refuse? Options: (a) a read-only precheck in `startOver.ts`: read the caller's memberships and the default household's members (`forge.household_member` is readable by members), and throw the function's own sentence before touching Storage; (b) a new admin-checked `gear.admin_start_over_check()` that returns the refusal reason, called first (one more function for `01000` and `01800`); (c) keep the spec's order, and say on the card that photos are removed first. The current draft is (c) without the sentence. Whatever is chosen, give the refusal case in the setup-again check a photo file and assert it is still in Storage afterwards.
- **Evidence:** reasoning only (read `startOver.ts`, the guard's order in `gear.admin_start_over`, the `forge.household_member` grants and policies in `20261109000200` and `20261109000900`, and the check's refusal case)

### F10. The Start over card never says to try again, though spec section 7 says it does
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 30, Step 1 (`src/components/account/StartOverCard.tsx`, `go()` and the error Alert)
- **Failure:** Spec 7, Failure: "If the function fails after the files are gone … trying again finishes. It's admin test data, and the page says to try again." The card shows only "Couldn't start over: " plus the raw message, so after a lost connection the admin sees, say, "Failed to fetch" next to a count that still says N photos that no longer exist, and nothing tells them a second press finishes.
- **Fix:** When the error comes from the function call and isn't one of the four `22023` refusals, add "Your photo files were removed. Press Start over again to finish." (keep the refusal sentences as they are, since trying again can't help there). D152 lists the card's wording, so update it too.
- **Evidence:** reasoning only (grepped Tasks 28 to 30 for "try again": no match)

### F11. Any household owner, admin or not, can already delete their own household through the API, so "Start over is admin-only and checked on the server" guards only the function
- **Severity:** Low
- **For:** decision for the gate
- **Where:** Review Focus 30 and Global Constraints 18 (the admin-only claim); spec section 2, anti-goal "An ordinary user can delete their data"
- **Failure:** `forge` is in the API's schemas (`supabase/config.toml`), `authenticated` has `delete` on `forge.household`, and ForgeDB's policy "owners delete their household" allows it. So Pat can send `DELETE /rest/v1/household?id=eq.<his>` with `Accept-Profile: forge` and lose all his gear, kits, trips, history and photo rows, leaving his files orphaned in Storage and his `gear.profile_setting` in place. This predates v1.10 and needs a crafted call, so it's the person's own data, but the plan claims the anti-goal is met.
- **Fix:** Question: what to do about ForgeDB's own household delete? Options: (a) accept it, and have Review Focus 30 and the README say that Start over is the only path in the app, while ForgeDB still lets an owner delete a household through the API; (b) ask ForgeDB upstream to drop the delete grant in a later release; (c) a GearForge restrictive policy on `forge.household`, which Global Constraints 7 and the spec's "ForgeDB objects are never edited" rule out. Suggested default: (a).
- **Evidence:** confirmed by reading (`grant select, delete on forge.household to authenticated` in `20261109000200_create_household.sql`; the delete policy in `20261109000900_create_policies.sql`; `schemas = [… "forge", "gear"]` in `config.toml`); not run

### F12. Two branches of the kit functions have no test: changing a kit without moving it, and changing a line that isn't in the kit
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 28, Step 1, `02800` tests 74 to 80 (line 43336) and 81 to 92 (line 43349)
- **Failure:** Every `admin_update_kit_template` call in `02800` and in the library admin check changes the group. A version that always sends the kit to the end (dropping the `if v_group <> v_old_group`) passes both, and then renaming "Day hike kit" moves it after every other Hiking kit in the wizard. `admin_update_kit_entry`'s "that library item is not in this kit" refusal (`22023`, Global Constraints 9) is also never called.
- **Fix:** After test 75, update `day_hike`'s description only, with the same group, and expect `pg_temp.kit_order()` unchanged. After test 92, expect `gear.admin_update_kit_entry('test_lake_kit', 'whistle', 1, false)` to throw `22023`. Bump `plan()` and the Verify counts (1056 becomes 1058).
- **Evidence:** confirmed (read every `admin_update_kit_template` and `admin_update_kit_entry` call in `02800` and the library admin check)

### F13. Four sentences around the code say something the code doesn't do, which ratify takes literally
- **Severity:** Low
- **For:** architect can fix
- **Where:** Global Constraints 17 (v1.10 sentence), Global Constraints 18 (the "never an item, kit or trip name" sentence), Task 29 Interfaces, Task 29 Step 3 (line 45268)
- **Failure:** (1) GC17 says the library admin pages "read the library's tables directly … all from `src/lib/libraryAdmin.ts`", but the item list comes from `gear.admin_list_library_items()` (D149), and `AdminKitPage.tsx` reads the active items through `loadLibraryItems` from `library.ts`. (2) GC18 still says the admin sees "never an item, kit or trip name", while `admin_list_library_items` returns library item names and the kit pages show ready-made kit names (`01800`'s message was updated, the constraint wasn't). (3) Task 29's Interfaces lists `loadLibraryItems` and `KitTemplate` (`library.ts`) as "all unchanged", but Task 29 replaces `library.ts`. (4) The library admin check's expect line says "(as the admin, Pat and Sam)", and the check never signs in as Sam. A ratify reading GC17 or GC18 literally can reject a correct PR.
- **Fix:** GC17: "read the kits from the library's tables and the items through `gear.admin_list_library_items()`, and write only through the `gear.admin_*` library functions, from `src/lib/libraryAdmin.ts`; the kit page's search reads the active items with `loadLibraryItems`". GC18: add "**v1.10:** library item and ready-made kit names are product data, not anyone's gear, and the library admin functions return them." Interfaces: move `loadLibraryItems` and `KitTemplate` out of "unchanged". Expect line: "(as the admin and Pat)".
- **Evidence:** confirmed (grepped the blocks for imports and calls)

### F14. An active small kit whose items are all retired doesn't make a kit offered, but is still copied as an empty kit when its parent is picked
- **Severity:** Low
- **For:** decision for the gate
- **Where:** Task 29, Step 1 (`isOffered`, `library.ts`), and v1.9's `buildKits` in `src/lib/kitStart.ts` (not in any v1.10 Files line)
- **Failure:** Until v1.10 only a migration could retire an item. Now an admin who retires the three items in "Backpacking repair kit" leaves it active and empty. `isOffered` rightly ignores it, but `buildKits` copies every small kit of a picked parent, and `gear.create_kits_from_templates` accepts a kit with no entries, so everyone who picks Backpacking kit gets an empty "Backpacking repair kit" inside it unless they notice it and leave it out in step 2.
- **Fix:** Question: should the wizard skip a small kit with no active items, the same way it skips a retired one? Options: (a) leave it: the person can leave it out in step 2, and the admin page already marks the small kit "Not offered: holds nothing"; (b) in `buildKits`, skip small kits whose `template.entries` is empty (adds `kitStart.ts` to Task 29's Files, plus a case in the library admin check). Suggested default: (a), noted in the README's v1.10 paragraph.
- **Evidence:** reasoning only (read `buildKits` and `kitRequest` in `kitStart.ts` and every `raise` in `20261215000400_create_kits_from_templates.sql`: none refuses an empty kit)

### F15. A group typed in another case or with different spacing makes a second group
- **Severity:** Low
- **For:** decision for the gate
- **Where:** Task 28, Step 1 (`gear.admin_add_kit_template`, `gear.admin_update_kit_template`: `k.group_name = v_group` and `v_group <> v_old_group`)
- **Failure:** The datalist offers "Camping", but an admin who types "camping" gets a new group "camping", which goes last of all. The wizard and the admin page then show two Camping headings, and the browser check's group order ("Hiking|Camping|Paddling|Vehicle|Small kits") would gain a sixth. Kit and item names ignore case (the unique indexes), but group names don't.
- **Fix:** Question: should a group that matches an existing one ignoring case and spaces at the ends take the existing spelling? Options: (a) yes, in both functions (look up `lower(btrim(group_name))` first), with an `02800` case; (b) no, an exact match only, as now. Suggested default: (a).
- **Evidence:** reasoning only

### F16. The retired-key refusal names only the key, not the retired item to restore
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 28, Step 1 (`gear.admin_add_library_item`, line 42318, and the same message in `gear.admin_add_kit_template`); `02800` test 56 (line 43309)
- **Failure:** If "Stove" was renamed "Old burner" and then retired, adding "Stove" says "there is already a retired library item with the key stove (restore it instead)". The Library items page never shows keys, and searching "stove" with Show retired on doesn't find "Old burner", so the admin can't tell which item to restore. Round 1's F6 asked for the holder's name in both cases, and only the active-holder message got it.
- **Fix:** Name the holder in the retired message too ("… the key stove: Old burner, which is retired (restore it instead)"), for items and kits, and update test 56's expected text.
- **Evidence:** reasoning only

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | F9, F11. Otherwise clean: all twelve functions pin `search_path = ''`, start with the admin check and then the paused check, revoke `public` and `anon` and grant `authenticated` only; no write grant or policy is added to the library tables (test 25 and the v1.9 policies, all `for select … using (true)`). Start over takes no argument, reads the target only from the caller's own `forge.profile_setting`, takes the `ensure_profile` lock (the key matches `20261109000300` line 25), locks the household row, then checks. The file guard and the bucket's select and delete policies now use the same rule, so the app sees exactly the files the guard counts. Cascades: `forge.collection`'s deferred self-reference and `forge_private.reparent_children()` handle cascaded deletes (statement-level, per its comment), and `gear.after_item_photo_delete` skips promotion when the item is gone, so nested kits and several photos don't block it (reasoning; neither `02900` nor the browser check has nested kits). |
| 2 Interfaces | F13 (wording only). Function names, arguments and return types in Task 28's Produces match `libraryAdmin.ts`, `startOver.ts`, `01800` test 22 and the migration. `loadAdminTypes`, `AdminType`, `saveAccount`, `AccountForm`, `forgetKitDrafts`, `useLoad().reload` (returns a Promise) exist on `main` as used. |
| 3 Dark code | F14, F15. Ordering ties are stated (kits: sort order, then id; lines: sort order, then item id; groups by first appearance, as `StartPickStep` and `AdminKitsPage` both do). |
| 4 Verification | F9, F12. Counts tallied by hand: `02800` 104, `02900` 32 (1056 in all), the library admin check 41 passes plus its catch line, the setup-again check 20 plus its catch line. Spec 8.5's "plus the new ones" is covered by v1.9's start and robin checks running the same wizard for a set-up person: acceptable. |
| 5 Snippets | Not run on a database: the caller ruled out the loop server, Docker and every Supabase stack for this round. Instead: `libraryAdmin.ts`, `library.ts` and `startOver.ts` parsed after Node 24's type stripping; both browser checks pass `node --check`; the race script passes `bash -n`; the `01000`, `01800`, `library.ts`, `App.tsx`, `AdminPage.tsx`, `ProfilePage.tsx`, `README.md`, `CONTEXT.md` and `Design.md` blocks were diffed against `main` (only the intended lines change). The TSX pages weren't compiled: no TypeScript or esbuild on this machine. |
| 6 Loop fit | Clean. One PR per task, merged by the planner after the Codex gate (`doloop.sh`); 11 open boxes, all in Tasks 28 to 30; tests land with their rules in Task 28; no human-only step inside a task; the browser checks make and delete their own rows, files and accounts. |
| 7 Defaults and retro | N/A: the repo has no `create-new-project.md` or `retro-findings.md`. `forge/db-conventions.md`: followed (timestamp migrations, `search_path = ''`, authorization first, nothing in `public`). The two new indexes end `_key` rather than `_idx`, matching Postgres's unique-constraint names: no finding. |
| 8 Blast radius | Unchanged from round 1: Start over relies on ForgeDB's household cascade and its owner and default triggers; in the shared project the cascade reaches anything any app hangs off `forge.household`, and any app's admin (`forge_private.is_app_admin()`) may Start over their own household. `storage.objects` is read by the definer function, read only. The setup-again check's `clean()` removes non-owner members from every household Pat belongs to; the seed has none, but on a review database with a member added by hand it would remove them. Task 30's QC has Shawn Start over as the seed admin on the review database. |
| 9 Free pass | F10, F16. As an attacker with a valid login: the functions refuse a non-admin with `42501`, the library tables refuse writes, `RequireAdmin` guards the pages, and Start over can't be pointed at another household; F11 is ForgeDB's own path. As the worker building literally: every file is given whole, `plan_match` finds each block (no `~~~` inside the Markdown blocks), and nothing needs inventing. |
