# Plan adversary: ralphloop/task.md (GearForge v1.10, Tasks 28 to 30), round 1, 2026-12-20

**Verdict:** 0 High, 3 Med, 5 Low. Architect can fix: 7. Decision for the gate: 1.

Scope: Tasks 28 to 30, the v1.10 sentences in the header and Global Constraints 4, 7, 9, 13, 16, 17 and 18, Review Focus 30, and the v1.10 Self-Review Notes (their `@@…@@` markers not reviewed). Checked against spec `docs/superpowers/specs/2026-12-20-gearforge-library-admin-and-start-over-design.md`, decisions D145 to D156, `main` at `455bca5`, and the built branch the plan's blocks come from.

## Findings

### F1. One stray photo file whose gear is gone blocks Start over for good, and the admin can't remove it
- **Severity:** Med
- **For:** decision for the gate
- **Where:** Task 28, Step 1 (`20261220000200_create_admin_start_over.sql`, the Storage guard; D146) and Task 30, Step 1 (`src/lib/startOver.ts`, `householdFiles`)
- **Failure:** The bucket's select and delete policies (`gear.is_photo_path_mine`, v1.7) only match a file whose `forge.item` still exists, but the definer guard counts every object under `<household>/`. Such a file can be left behind today: `addPhoto` uploads first, then ignores the result of its cleanup `remove` when the row is refused (a 21st photo, or the tab closes), and `removeItemPhotoFiles` removes only files that have a row before the item is deleted. After that, the admin's `list()` can't see the file, `remove()` can't delete it, and every Start over ends with "remove the photo files first". The spec's "trying again finishes" isn't true, and nothing in the app can fix it.
- **Fix:** Question: what should the guard do about files the admin can't see? Options: (a) count only files under an item still in the household (`gear.is_photo_path_mine`-shaped), and accept that the item-less strays stay; (b) the function removes those strays' `storage.objects` rows itself (the bytes stay in the storage backend); (c) keep the guard, and the message says the files have to be removed by hand. The architect's default is the current guard (D146), which is (c) without the message. Whatever is chosen, add a 02900 case with a file under a deleted item's folder.
- **Evidence:** reasoning only (read the three storage policies and `is_photo_path_mine` in `20261212000200_create_item_photo.sql`, `addPhoto` and `removeItemPhotoFiles` in `src/lib/photos.ts`, and the guard; nothing was run)

### F2. A kit moved to another group isn't put last there when it is older than that group's last kit, and both checks would pass anyway
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 28, Step 1 (`gear.admin_update_kit_template`, and the same max-sort rule in `gear.admin_add_kit_template`); `02800` test 75; the library admin check's "goes last in its new group"
- **Failure:** On a group change the kit gets the new group's highest `sort_order`, which ties with that group's last kit, and the tie is broken by `id`. v1.9's kits have sort orders 1 to 16 in id order, so moving Backpacking kit (id 1) to Camping gives it RV kit's 4, and the order becomes car_camping, backpacking, rv: second to last, not last as D150 says. Test 75 and the browser check both move the newest kit (`test_lake_kit`, `check_lake_kit`), whose id wins every tie, so a wrong rule passes both.
- **Fix:** For an existing group (add and move), use `max(sort_order) + 1` over all kits: the group's first kit is unchanged, so groups keep their order, and the kit sorts after every kit in its group. Add a 02800 case that moves an older v1.9 kit (Backpacking into Camping) and expects it last in Camping, with Camping still before Paddling.
- **Evidence:** reasoning only (read the function, the v1.9 sort orders in `20261215000200_load_library.sql`, and test 75; not run)

### F3. Nothing checks the small-kit half of the "offered" rule, though spec section 8 asks for it and Review Focus 30 says it is checked
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 29, Step 1 (`isOffered` in `library.ts`, `isKitOffered` in `libraryAdmin.ts`) and Step 3 (the library admin check); Review Focus 30; Self-Review "One rule for offered"
- **Failure:** Spec 8.3: "A kit whose only content is an active small kit with items is offered, and it stops being offered once that small kit is retired, or once every item in that small kit is retired." No test or check makes such a kit: `02800` has no offered case at all (the rule lives in the app, D148), and the library admin check covers only an empty kit, one with only retired gear, and a retired kit. `isOffered = (t) => t.entries.length > 0` (dropping the small-kit branch) passes every check, because each v1.9 parent kit holds gear of its own. Review Focus 30 cites "`02800`, the library admin check" for all three cases, so ratify is told the cases are tested.
- **Fix:** In the library admin check, give a `CHECK` kit no entries and one `kit_template_member` row (SQL, since small kits are migration-only) pointing at a small kit with active items: expect it offered in the wizard and no "Not offered" badge; retire the small kit and expect it gone; restore it and retire its items, and expect it gone again; clean all of it up. Correct Review Focus 30's citation.
- **Evidence:** confirmed for the missing cases (searched Tasks 28 to 30 for every small-kit and offered case); the passing wrong version is reasoning

### F4. The kit name index has no test, though Review Focus 30 says direct inserts are checked
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 28, Step 1 (`kit_template_name_lower_key`) and `02800` test 98; Review Focus 30
- **Failure:** Test 98 checks the direct insert against `library_item_name_lower_key` only. Tests 65 and 76 hit the function's own `exists` check, and 66 the key, so a migration without the kit index passes all 98 tests. The spec's "two admins racing can't both win" then holds for items only, and Review Focus 30's "for a direct insert too (`02800`)" overstates.
- **Fix:** Add a test as the table owner: insert a `gear.kit_template` row named `'  day HIKE kit '` with a new key, and expect `23505`. Bump `plan()` and the Verify counts.
- **Evidence:** confirmed (read tests 59 to 77 and 98)

### F5. Up and Down after a removal aren't tested, so a move function without its renumbering passes
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 28, `gear.admin_move_kit_entry` and `02800` tests 90 to 96; the library admin check
- **Failure:** Every move in both checks runs on a kit whose lines are already numbered 1, 2, 3 with no gaps. The removals come after the moves. Without the renumbering `update`, a kit with a gap (1, 3 after a Remove) lets the line at 3 move "up" to 2. Nothing visibly changes, and the page says "Moved … up". The checks can't catch it.
- **Fix:** In `02800`, after test 95's removal, add a line and move it up past the gap, then check the order.
- **Evidence:** reasoning only

### F6. The "restore it instead" message is wrong when the item or kit holding the key is active
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 28, `gear.admin_add_library_item` and `gear.admin_add_kit_template` (the key-taken `23505`)
- **Failure:** Keys never change, so if an admin renames "Stove" to "Old stove" and then adds "Stove", or adds "Tent 2p" next to "Tent (2p)", the second is refused with "…the key stove (restore it instead)". The key's holder is active, and its name differs, so the admin doesn't know which item is meant or why.
- **Fix:** Say which item holds the key and whether it is retired, for example "the key stove belongs to Old stove (active)", and say "restore it" only when it is retired. Tests 32 and 66 assert no message, so they stand.
- **Evidence:** reasoning only

### F7. Two Interfaces lines name things the code doesn't use
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 29 and Task 30, Interfaces
- **Failure:** Task 29 says it consumes "the twelve functions" and `loadTypes`. Its code calls eleven (Start over is Task 30's), and calls `loadAdminTypes` from `admin.ts`. Task 30 lists `allRows`, which `startOver.ts` doesn't import. A worker or ratify that takes the Interfaces line literally can stall or reject over a name that isn't in the code.
- **Fix:** Say "the eleven library functions" and `loadAdminTypes` in Task 29, and drop `allRows` from Task 30.
- **Evidence:** confirmed (grepped the blocks and `src/lib/admin.ts`)

### F8. The two-session check depends on a 0.7-second head start
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 28, Step 2 (`/tmp/gf-checks/start-over-race.sh`)
- **Failure:** Each order assumes the background `psql` has connected and taken the lock within `sleep 0.7`. On a busy loop server, Start over can run first in order 1. Then the background `ensure_profile()` makes a new household, and the check prints "START OVER DID NOT WAIT" and "memberships after start over: 1". That is a false failure, and Global Constraints 3 sends the loop to `BLOCKED:` over it.
- **Fix:** Before starting the second session, poll `pg_locks` (advisory lock, granted, with the first session's pid) for up to a few seconds, rather than sleeping a fixed time.
- **Evidence:** reasoning only (the architect reports two clean runs; the risk is under load)

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | F1. Otherwise clean: all twelve functions pin `search_path = ''`, start with the admin check and then the suspended check (01000 test 16 enforces it), and revoke `public` and `anon`. No write grant or policy is added to the library tables (02800 test 25). Start over takes no argument, reads the target only from `forge.profile_setting`, locks before checking, and refuses a co-member, a non-owner and a second membership. The default can only point at a household the caller belongs to (ForgeDB policy). Cascades checked: every FK to `forge.household` cascades, and no FK references `gear.profile_setting`. `require_same_household` means no other household's list can hold the deleted gear. `collection_share` has no UI in GearForge. |
| 2 Interfaces | F7. The function names, arguments and return types in Task 28's Produces match `libraryAdmin.ts`, `startOver.ts` and `01800` test 22. |
| 3 Dark code | Clean. Every file is given whole. Ordering ties are stated: D150 states the kit and line order, but F2 shows the tie rule fails for moved kits. |
| 4 Verification | F2, F3, F4, F5, F8. Spec 8.2's "found by Add item's search" is met through the kit page's `LibrarySearch`, which uses the same `loadLibraryItems`, and retired-item search is unchanged v1.9 code: acceptable. |
| 5 Snippets | Not run: this review was read-only, with no database, Docker or SSH, and this machine has no GearForge `node_modules`. Instead: every block was compared byte for byte with the built branch (`MATCH` for all 22; Task 29's `App.tsx` matches that branch's Task 29 commit), the 01000 and 01800 replacements were diffed against `main` (only the lists, messages and header notes change), and the assertion counts were tallied: 02800 has 98, 02900 has 31, and the browser checks have 38 and 20 passes plus the catch line. The coordinator reports that the architect's replay from the plan's text passed every Verify block twice. |
| 6 Loop fit | Clean. One PR per task, merged by the planner after the Codex gate (`doloop.sh`, not `chain.sh`). Tests land with their rules in Task 28. No browser-only step inside a task. The browser checks make and delete their own rows and accounts. F8 is a flake risk. |
| 7 Defaults and retro | N/A: the repo has no `create-new-project.md` or `retro-findings.md`. `forge/db-conventions.md` is followed: timestamp migrations, nothing in `public` (public grep), and new functions in `gear`. |
| 8 Blast radius | `forge.household` cascades and ForgeDB's owner and default triggers: Start over relies on them, as the spec intends. In the shared project (outdoor-db, later re-pin), the delete cascades to anything any app hangs off `forge.household`. Campsites uses `public`, not `forge`, so today nothing (reasoning only). `forge_private.is_app_admin()` is shared across apps there, so any app's admin may Start over their own Gear household. `storage.objects` is read by a definer function: read only. `ensure_profile`'s advisory lock key is shared on purpose. The review app: Task 30's QC has Shawn Start over as the seed admin on the review database, which deletes that admin's seed household until the next reseed. No other check depends on it. |
| 9 Free pass | F6. As an attacker with a valid login, a non-admin reaches nothing new: the functions refuse with `42501`, the tables refuse writes, and `RequireAdmin` guards the pages. As the worker building literally, nothing needs inventing beyond F7's names. |
