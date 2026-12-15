# Plan adversary: ralphloop/task.md (GearForge v1.9, Tasks 23 to 27), round 1, 2026-12-15

> **Status:** this report describes the first draft (`e45d9db`). Every finding in it has been fixed since; the v1.9 Self-Review Notes in `ralphloop/task.md` say how.

**Verdict:** 0 High, 8 Med, 3 Low. Architect can fix: 8. Decision for the gate: 3.

## Findings

### F1. After a lost answer, anything the person changes before saving again is thrown away, and the page says their kits were saved
- **Severity:** Med
- **For:** decision for the gate
- **Where:** Task 26, Step 1 (`kitStart.ts`, the draft's `requestId`) and Step 2 (`StartKitsPage.tsx`, `create()`)
- **Failure:** The first call commits but its answer is lost. The person goes Back, adds the Vehicle kit (or fixes a tick or a weight) and presses Create: the request id is unchanged, so the function ignores the new lists and returns the first kits, `forgetKitDrafts()` erases the choices, and the page says "Your kits had already been saved". The Vehicle kit is never made. The same happens if they leave, see the kits on Kits, and later reuse the still-kept draft in that tab. Also, step 3's fields stay editable while busy, so typing while `loadStartSummary()` runs saves the draft again, with its used id, after it was forgotten.
- **Fix:** Question: what happens to choices changed after a save whose answer was lost? Options: (a) keep the lists that were sent; if the answer is `was_already_done` and the draft differs from them, say which changes were not saved and keep the unmade kits in a new draft with a new id; (b) freeze the choices after a failure with no answer, so only Try again is possible; (c) accept it and make the last page say that later changes were not saved. The plan's default is the spec's one sentence, which doesn't cover changed choices. In every case, disable step 3's fields while busy, or forget the draft again when `done` is set.
- **Evidence:** confirmed for the id and the lists (ran the plan's `kitStart.ts`: adding a kit to a built draft keeps `requestId`, and the request then names the new kit); the function's early return and the page's handling were read

### F2. Pounds can't be typed on an iPhone, because the weight field asks for the decimal keypad
- **Severity:** Med
- **For:** decision for the gate
- **Where:** Task 26, Step 1 (`WeightInput.tsx`, `weight.ts`; D132)
- **Failure:** D132 replaces the spec's two fields (lb and oz) with one that understands "28 lb 8 oz", but the input keeps `inputMode="decimal"`. An iPhone then shows digits and a separator only, with no letters or space, so on a phone a kayak's weight must still be worked out in ounces, the case D132 exists to fix. The start check can't see it: it types with `fill()`, at 1440.
- **Fix:** Question: how are pounds entered on a phone? Options: (a) `inputMode="text"` for imperial, and a check of the attribute; (b) the spec's two number fields, lb and oz. The architect's default is one field (D132); it needs (a) to work.
- **Evidence:** reasoning only (the attribute is in the plan's file; the keypad's layout is known iOS behaviour, not tested on a device)

### F3. Task 27's text and QC describe a New trip page that its code, its check and the spec contradict
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 27, Step 1 (first paragraph) and the Task 27 QC, third item
- **Failure:** Step 1 says that ticking a kit makes its small kits "show ticked and can't be changed", and the QC says "its small kits tick with it". `NewTripPage.tsx` gives each kit its own independent, never disabled checkbox, as spec section 8 asks ("so they can be ticked alone"), and the Robin check requires that only the two parent kits are ticked. Ratify is given the section's steps and QC and told to break every criterion, so it can reject a correct build, and a person following the QC sees a failure.
- **Fix:** Change both sentences to what the spec and code do: the small kits come along without being ticked, the line under the list says so, and any kit can also be ticked alone.
- **Evidence:** confirmed (compared lines 40699 and 41881 with `NewTripPage.tsx` line 109 and the first Robin check case)

### F4. No Review Focus item names Tasks 23 to 27, so ratify gets none for the iteration with the new definer function
- **Severity:** Med
- **For:** architect can fix
- **Where:** Review Focus (it ends at item 28)
- **Failure:** The loop cuts Review Focus down to the items that name the task and gives ratify the result. For all five tasks that is "(No Review Focus item names Task N.)". The riskiest parts (`gear.clear_item_ticks`, another household's `item_id` read through a share, repeated request ids, the weight rule written twice) reach ratify with no attack named.
- **Fix:** Add item 29, naming Tasks 24 to 27, with those attacks, the tests and checks that hold each one, and what was break-tested.
- **Evidence:** confirmed (ran the loop's own `review_focus_for_task` on the plan for Tasks 23 to 27)

### F5. A kept draft keeps an old "have it" answer for gear whose need changed meanwhile
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 26, Step 1 (`kitStart.ts`, `refreshDraft` and `settle`) and Step 2 (`StartLine.tsx`, `isFixed`)
- **Failure:** The draft found a GPS unit that was still needed (`isHad: false`). The person opens My gear, presses Got it and comes back: the line is unticked and disabled, says "You have this already.", and is counted in "things go on your Still need list". The other way round, gear marked as still needed meanwhile comes back ticked beside "It's on your Still need list.", and creating the kits removes the need without the person choosing that.
- **Fix:** In `refreshDraft`, compare each `found` or `picked` piece with the item as it is now: not needed means `isHad` true; newly needed means `isHad` false. Keeping the need state seen at the last load with the piece tells a real tick from a stale one.
- **Evidence:** confirmed (ran both cases through the plan's `kitStart.ts`; the display was read from `StartLine.tsx`)

### F6. New trip's "try again goes on from what was saved" gets stuck after a half-saved date or a lost answer
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 27, Step 1 (`NewTripPage.tsx`, `submit()`; D137)
- **Failure:** `saveTripDates` inserts the start date, then the end date. If the second request fails, the retry starts again from "no dates" and inserts the start date again, which is a duplicate key (23505) on every later try. `addKits` does the same when its insert was saved but the answer was lost. The person can never finish, and the trip is left without its kits (first case) or is complete but reported as failed (second). A name changed between tries is also ignored, because the trip already has the old one. The Robin check only aborts the kits' request before it is sent, so it passes.
- **Fix:** On a retry, read the trip's current dates and kits (`loadTripDates` and its `collection_member` rows) and write only the difference, and rename the trip if the name changed. Add a check case that lets the kits' insert through and drops its answer, and one that fails the second date.
- **Evidence:** reasoning only (read `saveTripDates`, `addKits` and the two tables' primary keys; not run)

### F7. Choosing a second library item on Add item keeps the first one's name
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 26, Step 3 (`ItemFormPage.tsx`, `chooseLibraryItem`)
- **Failure:** The person picks "Headlamp" by mistake, presses Clear and picks "1-person tent". Clear leaves "Headlamp" in Name, and the second choice fills Name only when it is blank, so the form saves a tent named "Headlamp" with a tent's typical weight. The spec says choosing an item fills in the name.
- **Fix:** Remember the name the form filled in, and replace it on the next choice (or empty it on Clear) when the person hasn't edited it. Add the case to the start check.
- **Evidence:** reasoning only (read lines 289 to 298 of the file and `LibrarySearch.tsx`)

### F8. Nothing checks that a kept draft drops gear that is gone, or that a refused save recovers
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 26, Step 4 (the start check)
- **Failure:** Spec section 7 says restored lines whose gear or library item is gone are dropped. The start check reloads only a draft whose gear is all still there, and never gets a 22023 from the function. A `refreshDraft` that returns the draft unchanged passes all 38 cases; a person who archived a chosen item would then be refused on every Try again.
- **Fix:** Add two cases: archive a found item through SQL while the draft is at step 2, reload, and expect the line gone with the "left out" notice; archive one at step 3, press Create, and expect the refusal, the notice, and a second press that saves.
- **Evidence:** confirmed for the missing cases (searched the check for the notice, 22023 and archiving); the passing wrong version is reasoning

### F9. "Mark as still needed" erases the item's ticks on every trip, past ones included, with no warning
- **Severity:** Low
- **For:** decision for the gate
- **Where:** Task 25, Step 2 and Task 26, Step 3 (`ItemFormPage.tsx`, the card with Archive)
- **Failure:** One press on a button beside Archive deletes the item's ticks on all lists for good; Got it, the way to undo the press, doesn't bring them back. The spec asks for the ticks to go, but nothing on the page says so.
- **Fix:** Question: should the page say it? Options: (a) a sentence in that card; (b) a confirm dialog when the item has ticks; (c) leave it. The architect's default is (c), by omission.
- **Evidence:** reasoning only (read the button's handler and the trigger; `02600` proves that the ticks go and don't return)

### F10. "The connection was lost" isn't said on every page, as D138 claims
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 23, Step 1 (`AccountForm.tsx`) and Task 26, Step 2 (`RequireAuth.tsx`); D138
- **Failure:** Both files format errors themselves (`err instanceof Error ? err.message : String(err)`) instead of calling `errorMessage`. A connection lost on setup's Continue, the first step of the first run, still shows "TypeError: Failed to fetch".
- **Fix:** Use `errorMessage` in both files, which this plan already replaces (the new wording takes effect with Task 26's `errors.ts`), or narrow D138's wording.
- **Evidence:** confirmed (searched the plan's versions of both files)

### F11. New trip can be created without the chosen kits when the kits failed to load
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 27, Step 1 (`NewTripPage.tsx`, the Create button and `submit()`)
- **Failure:** Coming from "Plan a trip with these", if `loadKitChoices` fails, the button is blocked only while loading, so Create trip makes a trip with no kits and opens it; the `?kit=` choices are dropped. An alert about the list is on the page, but nothing says the trip will be empty.
- **Fix:** Block Create while the address names kits and the list hasn't loaded, or offer to load it again.
- **Evidence:** reasoning only (read the `disabled` condition, and `kits` being empty in the error state)

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | Clean. Read: RLS, grants and policies of the 7 new tables; `create_kits_from_templates` with another household's item (also one readable through membership), archived gear, existing kits as children, suspended, never-set-up and signed-out callers, and another person's request id; the linking attack on `item_source` and `item_need`. `gear.clear_item_ticks` (D126) deletes only ticks of the row's own item, after that row's policy, and no API role can execute it: no way found to abuse it |
| 2 Interfaces | Clean: the app files type-check and lint after every app step, in plan order (Tasks 23 to 27) |
| 3 Dark code | F3 |
| 4 Verification | F2, F4, F6, F8 |
| 5 Snippets | TypeScript: `tsc` and the project's ESLint pass after each app step, on a scratch copy, with the generated types from the GearForge-v19 worktree. Library content: the five checksums in `02500`, recomputed from the data file, match. `kitStart.ts`: 4,000 random runs found no request naming one item twice in a kit, a missing ref, or a repeated kit name. SQL, pgTAP and the browser checks: not run, because the caller ruled out the loop server and any database |
| 6 Loop fit | F3, F4. Otherwise clean: one PR per task, the rules' tests land with the rules, nothing touches hosted infrastructure |
| 7 Defaults and retro | N/A: no `create-new-project.md` or `retro-findings.md` was given. `forge/db-conventions.md` is followed, except the definer rule that D126 asks about |
| 8 Blast radius | Clean. Nothing on `auth.users` or in `public`. Nine rows are added to the shared `forge.type`, by key, leaving an admin's own type alone. `save_item_with_location` keeps its old calls working, and the changed list functions only gain columns, so `main` works between Tasks 24 and 25. Between Tasks 26 and 27, "Plan a trip with these" opens New trip with nothing ticked, as the plan says |
| 9 Free pass | F1, F5, F7, F9, F10, F11 |
