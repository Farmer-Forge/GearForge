# Plan adversary: ralphloop/task.md (Task 16), round 1, 2026-11-28

**Verdict:** 0 High, 3 Med, 3 Low. Architect can fix: 4. Decision for Shawn: 2.

## Findings

### F1. No test can fail if `gear.save_location` stops checking that the parent, or the location it saves, is a location
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 16, Step 1 (`02000_locations.test.sql` tests 17, 27, 28 and 31 to 33), and Review Focus 24
- **Failure:** Test 17 ("a parent that is no location", named `TEST In a kit`) passes `:garage + 100000`, an id that doesn't exist, and 27 and 28 use Sam, who can't see Pat's rows. If you drop `and c.collection_type_id = v_type_id` from the parent check or from the `update`, every one of the 35 tests still passes (17 still finds no row, and 27 and 28 still see nothing). The app would then let Pat put a location inside one of his own kits, or rename or re-parent a kit, through `save_location`. ForgeDB's `collection_contents` follows `parent_collection_id`, so the gear in that location would then show up in the kit's list and its weight. Review Focus 24 cites "17, 27" for "a parent that isn't a location" and "31 to 33" for both functions refusing never-set-up callers, but no test calls `save_item_with_location` as Lee.
- **Fix:** After the kit is created, add `throws_ok(save_location('TEST In a kit', :kit), '22023')`, `throws_ok(save_location('TEST Kit renamed', null, :kit), '22023')` and an `is()` that the kit's name and parent haven't changed. Optionally add Lee calling `save_item_with_location`. Rename test 17's fixture name, then update `plan(35)`, the Verify's `Tests=35`, the 603 total, Review Focus 24's numbers and the break-test list (add "type dropped from the parent check" and "from the update").
- **Evidence:** reasoning only (I traced each of tests 17, 27 and 28 against the migration with the type condition removed. Each still raises `22023`, from "no row" or from RLS, not from the type check.)

### F2. After you delete the location chosen in the add form's Inside picker, the next Add is refused with a raw id
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 16, Step 2 (`LocationsPage.tsx`: the `parentId` state, the add form, and the delete `run`)
- **Failure:** After an add, the form clears only `name`, so `parentId` keeps the last choice. Steps: add Shelf 2 inside Garage (Inside stays "Garage"), delete Garage, then add Bin. The Inside select now points at an option that's gone, so it shows blank, and `addLocation` sends the deleted id. The user gets "Couldn't save: there is no location 57 to put it in." The locations check never adds anything after a delete, so it can't catch this.
- **Fix:** Reset the picker when its location disappears. Either use `const inside = locations.byId.has(Number(parentId)) ? parentId : ''` both as the select's value and in `addLocation`, or `setParentId('')` in the delete action when it removes the chosen parent. Add a check case: after the delete, add a location with Inside left alone and expect it at the top level.
- **Evidence:** reasoning only (from the extracted `LocationsPage.tsx` and `Select.tsx`: the select is controlled, `run` reloads after the delete, and nothing touches `parentId`)

### F3. The delete warning counts only active gear, so it can say "No gear is in it." while archived gear loses its location
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 16, Step 2 (`LocationsPage.tsx`: `deleteText`), and the locations check case "deleting asks first, saying what happens"
- **Failure:** `deleteText` counts `itemIds.filter((id) => active.has(id))`, but the link cascades for every item, archived ones included. D58 keeps an archived item's location (the gear form shows it). Delete a location that holds one archived tent: the dialog says "No gear is in it." and the tent's location quietly disappears. The text is also two sentences ("… will have no location. The locations inside it move up a level."), not spec section 5's one sentence ("…will have no location, and the locations inside it move up a level.").
- **Fix:** Count every item in `location.itemIds` in the warning, as the spec's "The 3 items in it" reads. The row's count can stay active-only per D58. Or name the archived ones ("3 items, 1 of them archived"). Match the spec's sentence, or record the wording change, and update the check's expected string.
- **Evidence:** reasoning only (from the extracted `deleteText` and the `item_collection_collection_id_fkey` cascade in `20261109000600_create_collection.sql`)

### F4. The cycle refusal and its plain sentence are never exercised, though the spec's browser check asks for "a refused move into its own child"
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 16, Step 3 (`locations-check.mjs`), and `LocationsPage.tsx` `plainError`
- **Failure:** The Move picker hides the location and everything inside it (case 7), so the UI can only reach ForgeDB's `23514` when the page is out of date (another tab, or a move made elsewhere). No case triggers it. If someone breaks the `23514` mapping, or changes "A location can't go inside itself or a location inside it.", nothing fails, and spec section 7's "a refused move into its own child" isn't checked anywhere.
- **Fix:** Add a case: open Move for `CHECK Attic`, move `CHECK Garage` inside `CHECK Attic` with `psql`, choose `CHECK Garage` and Save, and expect the Alert's sentence with the tree unchanged. Or note in the Self-Review spec-coverage list that the database refusal is covered only by `02000` 13 and 14.
- **Evidence:** reasoning only (from the 25 `ok()` calls in the heredoc. None of them looks for the sentence.)

### F5. Two locations with the same name in the same place can't be told apart in any picker
- **Severity:** Low
- **For:** decision for Shawn
- **Where:** Task 16, Step 1 (`gear.save_location`), and Step 2 (`locationOptions`, the gear form's Location select)
- **Failure:** Nothing stops a second "Bin" inside "Garage › Shelf 2". Both then show as "Garage › Shelf 2 › Bin" in the gear form's Location select, the Inside select and the Move select, and both have the same `aria-label` in the tree, so a person can't tell which one they picked. The spec doesn't address duplicate names.
- **Fix:** Shawn, pick one. (a) Allow it, as the plan does today, and the architect records it as a D-line. (b) `save_location` refuses a name already used by a sibling (trimmed, case-insensitive, `23505` with a plain sentence), plus a test. (c) Allow it, and the pickers add something to tell them apart (for example the item count).
- **Evidence:** reasoning only (from the migration, which has no uniqueness check, and from `forge.collection`, which has no unique constraint on name)

### F6. D59 drops Task 15's whole details check, so nothing re-tests the detail fields through the new save call
- **Severity:** Low
- **For:** decision for Shawn
- **Where:** Task 16, Step 3 intro and its rerun line, and decisions file D59
- **Failure:** Every gear form save now goes through `gear.save_item_with_location`. The only regression check of the result is locations-check case 13, and it reads brand and weight on one item. Dates, the condition option, lengths in cm and the manual link, which are what the details check covers, are no longer exercised end to end. Yet only the field-order case fails.
- **Fix:** Shawn, pick one. (a) Keep D59 as it is. (b) Take D59's "Other": rerun `details-check` and expect exactly one FAIL line, naming the field-list case, with every other case passing. The architect writes that expectation (exit 1, *n−1* PASS, 1 FAIL).
- **Evidence:** reasoning only (from the Step 3 intro and the rerun line, which extracts only `gear-check`, `paging-check` and `sort-check`)

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | F1 (own household only). Otherwise clean. No table, grant or policy changes. Both functions are `security invoker` with `search_path = ''`, revoked from PUBLIC and anon and granted to authenticated (01000 and the Verify's privilege line check this). Linking attack: another household's parent or location is invisible, so `22023`, and ForgeDB's same-household trigger would refuse it anyway (`23514`). Another household's item: `gear.save_item` refuses it. Audit columns are set by ForgeDB's triggers. Deletes go through ForgeDB's admin-and-owner policy. |
| 2 Interfaces | clean. `gear.is_caller_suspended`/`is_caller_set_up` (Task 9), `gear.save_item(text, text, jsonb, int)`, `countItemEntries`, `useLoad`, `errorCode`, `ConfirmDialog`, `EmptyState` and `Select` all exist with the signatures used. `ItemDraft` is built only in `ItemFormPage.tsx`, which this task replaces. |
| 3 Dark code | F5. All 12 files are given byte for byte, so the worker has nothing to invent. |
| 4 Verification | F1, F4, F6. Test numbering checked: 35 assertions = `plan(35)`, and Review Focus 24's other numbers match. The spec's "anon refused" is covered by `01000` ("anon can execute no gear function"), not `02000`. Locations-check cases 17, 23 and 24 would fail if their defence went missing. |
| 5 Snippets | not run: this machine has no Node or Docker, and the caller ruled out the loop server, so I relied on the architect's stack run as stated. I did run, read-only: the Verify's own `plan_match` awk extracts a non-empty block for each of the 12 files (13 "with exactly this content" lines in Task 16: 12 blocks plus the Verify's own command). The 8 replaced files differ from `main` only by the intended changes. |
| 6 Loop fit | clean. One PR via `doloop.sh` (D63). The migration and its tests are in Step 1, and app code that needs the generated types is in Step 2. There's no browser-only step inside the loop (QC is after). Verify cleans up after itself (`0,0,0`). No real infrastructure is touched. |
| 7 Defaults and retro | N/A: the repo has no `create-new-project.md` or `retro-findings.md`. `forge/db-conventions.md` is followed: vocabulary by key and added as data with `on conflict do nothing` (like `kit` and `trip`), no new table where `item_collection` already fits, and tests by key with their own users inside a rolled-back transaction. |
| 8 Blast radius | No new finding. `forge.collection_type` is project-wide vocabulary: a `location` key from another ForgeDB app on the same project would be reused, and its locations would show on GearForge's page for a shared household. That falls under D54's rule (decide collisions when a second app arrives). `forge.item_collection` now holds location links. I checked every reader: `countItemEntries` is fixed, `lists.ts` filters by list id or type, `gear.list_contents` walks from a root, and the admin counts filter by `kit`/`trip` key. Admin "last active" now includes location edits, which is harmless. The console check's 25-page budget is shared with earlier coverage (D62). The seed, the loop files and `config.toml` are unchanged. |
| 9 Free pass | F2, F3. As an attacker with a login: nothing beyond F1, which is limited to your own household. As the worker: the steps can be built literally. The concurrency comment in `save_item_with_location` holds, because `gear.save_item` updates the item row before the location delete and insert. |
