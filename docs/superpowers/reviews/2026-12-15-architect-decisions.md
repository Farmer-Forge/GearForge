# GearForge v1.9: architect decisions (2026-12-15)

The gear library, ready-made kits and the first run, Tasks 23 to 27 (spec `docs/superpowers/specs/2026-12-15-gearforge-library-and-kits-design.md`, content `docs/superpowers/specs/2026-12-15-gearforge-library-data.txt`). Numbering continues from `2026-12-13-architect-decisions.md` (D111 to D125). The Codex gate rules on each item as part of its review of the plan; Shawn approves deploys only.

## Must answer before chain.sh

- [ ] D126: May `gear.clear_item_ticks()` be `security definer`? Options: (a) yes, as the one definer function in `gear` that isn't an admin function | (b) no: ForgeDB gets a release that lets a household member delete ticks. Draft assumes (a) (task.md: Task 24 Step 2, migration `20261215000300`; `01000` tests 9 and 20; Global Constraints 18). Why: marking gear as needed must untick it on every list (spec section 6), and `authenticated` has no delete grant on `forge.collection_check`, on purpose. The function is a trigger function with no arguments, so it can't be called directly; it runs only after the `item_need` row's own policy has passed, deletes ticks for that row's item only, and `execute` is revoked from everyone. It doesn't check for a signed-in caller, because deleting an account deletes its items, and so their needs, with nobody signed in. If wrong: under (b), v1.9 waits for a ForgeDB release.

## Default stands unless you object

D127: Five tasks, not the spec's four. Draft: Task 23 the v1.8 fixes and the phone type filter; Task 24 all the SQL and its tests; Task 25 typical weights and needs on the pages; Task 26 the ready-made kits, Add item's library search and Rename; Task 27 New trip's kits, Robin, the README and the full regression (task.md: Tasks 23 to 27). Why: the spec's second task held four migrations and fourteen app files, too much for one PR to be reviewed well, and app code needs the generated types, which appear after the migrations' step. Other: the spec's four.

D128: The content tests compare checksums. Draft: `02500` holds an md5 of every type, item, template, entry and nested kit as the data file gives them, beside the counts, so one wrong gram fails the test. A later migration that corrects the library also replaces those lines of `02500` (task.md: Task 24 Step 1). Other: 285 entries written out a second time in the test.

D129: Photo file names on a plain `http` address. Draft: `newUuid()` in `src/lib/ids.ts` uses `crypto.randomUUID` where there is one and `crypto.getRandomValues` otherwise (task.md: Task 23 Step 1). Why: browsers offer `randomUUID` only on `https` and `localhost`, so on the review app's network address adding a photo failed, and the ready-made kits need an id too. Other: leave photos broken on that address.

D130: What Display name's help says. Draft: "Optional. Gear's admins see it next to your email." Why: "Shown at the top of every page." stopped being true in v1.8, and the admin's user list is the one place it shows besides Profile (task.md: `AccountForm.tsx`). Other: no help line.

D131: `~` on totals. Draft: in the Kits and Trips lists a total has `~` when any weight in it is typical; the weight panel has none, because its note already says how many are typical (task.md: Task 25 Step 2; Design.md: Weight panel). Other: `~` in both places, or neither.

D132: Pounds in a weight field. Draft: with imperial units, "28 lb 8 oz", "28 lb" and "28lb 8" are understood as well as ounces, everywhere a weight is typed; the error line gives the example (task.md: `weight.ts`, `WeightInput.tsx`, Task 26 Step 1). With imperial units the field opens a phone's full keyboard, because the number pad has no letters. Why: step 3 asks what a kayak weighs, and nobody knows that in ounces; the spec's sketch has two fields, lb and oz, and one field keeps the same WeightInput everywhere. Other: the sketch's two number fields.

D133: When a library item's link is dropped on Add item. Draft: choosing another type by hand drops it, because a tent isn't a headlamp any more; changing the name keeps it. An item already saved keeps its link whatever its type (task.md: `ItemFormPage.tsx`, Task 26 Step 3). Other: keep the link and let the typical weight be wrong.

D134: Step 3's form. Draft: one line for each new thing they have, with **Add details** opening its name, brand and weight; the buttons of every step stay at the bottom of the window (task.md: `StartDetailStep.tsx`, `StartActions.tsx`, Task 26 Step 2). Why: three kits make about a hundred things, and with every field open the page was the long form the spec's anti-goals name. Other: all fields open.

D135: Where **Got it** sits on My gear. Draft: under the item's name (task.md: `GearListPage.tsx`, Task 25 Step 2). Why: the table's last column is off the screen on a phone. Other: the last column.

D136: A kit inside two kits. Draft: New trip lists it under both; ticking either ticks the one kit, and it is linked once (task.md: `loadKitChoices`, Task 27 Step 1). Other: under the first one only.

D137: A new trip that half fails. Draft: the trip, its dates and its kits are three requests, as they were two; if one fails, **Create trip** goes on with the trip that was made, looks at which dates and kits it has, and writes only the difference. The one case left is an answer lost for the very first request, which can make a second, empty trip, as it can today (task.md: `NewTripPage.tsx`, Task 27 Step 1). Other: a new SQL function that does all three.

D138: Words for a lost connection. Draft: where the app showed the browser's "TypeError: Failed to fetch", it says "the connection was lost", on every page (task.md: `errors.ts`, Task 26 Step 1). Why: the first run is built to survive that case, so its message should make sense. Other: only on the new pages.

D139: The choices are kept in `sessionStorage`, per person, until they finish, skip or sign out (spec section 7 asks only that a reload keeps them). Draft: `gearforge.kit-start.<user id>`; a sign-out from any page removes everyone's (task.md: `kitDraft.ts`, `RequireAuth.tsx`, Task 26). Other: `localStorage`, which would keep them for whoever uses the browser next.

D140: How the earlier browser checks are rerun. Draft: as D118, plus the look check, with these swaps and no others. From Task 25: the gear, paging, sort and care checks read a name from its link (`td a`), because the kits an item is in now show under it. From Task 26: the setup check expects `/kits/start` after Continue. Task 27 counts Robin's care tasks and events in the leftover check (task.md: each Verify). Other: rewrite the old checks in place, which the plan never does.

D141: The four new browser checks (task.md: Verify of Tasks 23, 25, 26 and 27). Draft: the phone check (Pat at 390 and 1440, and ids without `crypto.randomUUID`), the needs check (Sam, with gear it makes and deletes), the start check (two people with fresh invites, at 1440 and 390; it deletes their accounts and households), and the Robin check (a trip from its kits, Robin's, Pat's and the admin's pages). Two overlapping sessions with one request id are checked with two `psql` connections (Task 24). Other: more cases in the older checks.

D142: The planner's own changes in this PR, outside the tasks: Robin in the console check's and review app's logins and in the ratify prompt; `CONTEXT.md`; ADR 0004. The console check signs in only as the users the database has, so it passes before Task 27 adds Robin. Other: wait for Task 27, which may not touch `ralphloop/`.

D143: Choices changed after a save with no answer. Draft: once the kits were sent and no answer came, step 3 keeps the choices exactly as they were sent, also after a reload: the fields and **Back** are off, and only **Try again** is on, with a line in the button bar that says why (v1.9.1: it was under the list, out of view). They open again once the function says the kits aren't there; an answer that can't say so (signed out, paused) keeps them. Why: the request id may already be used, so a changed choice would be thrown away without a word (task.md: `kitStart.ts` `isSent`, `StartKitsPage.tsx`, `StartDetailStep.tsx`, Task 26). Other: let them change, and say afterwards which changes weren't saved.

D144: **Mark as still needed** takes the item's ticks off every trip for good. Draft: the card says so beside the button (task.md: `ItemFormPage.tsx`, Task 25 Step 2). Other: ask first when the item has ticks, or say nothing.
