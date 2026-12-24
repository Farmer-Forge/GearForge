
## Task 2, call 1
Step 1: wrote build config, index.html, css tokens, main/App; npm install ok; app-check.sh passed (CONSOLE CHECK PASSED).

## Task 2, call 2
Step 2: wrote src/lib/supabase.ts verbatim. app-check passed (lint, typecheck, build, console check).

## Task 2, call 3
Step 3: wrote 14 ui components (Nav, ButtonLink, PageHeader etc.) and updated Design.md with ButtonLink and Page header sections (Design.md was pre-existing; replaced with the plan content). Self-check greps clean; app-check passed.

## Task 2, call 4
Step 4: wrote AppLayout, HomePage, NotFoundPage, App (extracted verbatim from plan). app-check passed (5 pages, no console errors).

## Task 2, call 5
Step 5: Verify found style-task.md differed from the plan (ButtonLink/PageHeader missing from its component list; step 3 had not replaced it). Rewrote it from the plan block. All checks now pass: 29 MATCH, lock ok, app-check exit 0, all greps clean.

## Task 2, call 6
Step 6: Commit. git commit would be empty; all files (package.json, lock, tsconfig, vite.config.ts, eslint config, index.html, src, Design.md, style-task.md, task.md) appear in git log main..HEAD --stat via checkpoints. Marked done.

TASK 2 COMPLETE

## Task 2, ratify
What I ran: every Step 5 Verify command, exactly as written, from the worktree root. All gave the expected results:
- "29 MATCH": all 29 files the task gives are byte-identical to the plan's last block, taken from the merge-base task.md.
- LOCK OK and TYPES COMMITTED.
- app-check.sh exited 0 with "CONSOLE CHECK PASSED: 5 page loads, no console errors." It covers lint, typecheck, the production build and the headless crawl.
- The private-details, source URL/key, UI-words and style greps were all clean.
- SUPABASE UNCHANGED; LOOP AND CONFIG UNCHANGED.
- task.md has tick-only changes (exit 1).
- No unlisted files (exit 1).

Diff review: 33 files changed, all on the Files line, plus task.md ticks, activity.md and the generated database.types.ts.
- Nothing under supabase/ changed: no ForgeDB file, no migration, no test, no config.toml.
- No .env file is tracked, and .gitignore covers .env and .env.*.
- package-lock.json resolves all 225 packages from registry.npmjs.org, each with an integrity hash.
- database.types.ts looks generated, not hand-written. It holds exactly the forge tables in the live database (17), public.profile, and the API-exposed forge functions; gear is empty, which matches the empty gear schema.
- No silenced errors: supabase.ts throws when an env var is missing, and main.tsx throws when #root is missing. Neither swallows anything.
- No extra features beyond the plan.

Breaking attempts:
- I wrote my own Playwright check (/tmp/gf-checks/qc.mjs) against the production build in dist/, served by serve-spa, at 1280px and 390px:
  - The home page shows "GearForge" and the tagline on the gray-50 background (rgb 250,250,250), with the Nav on top.
  - Gear, Kits, Trips and Profile each land on "Page not found." with a working "Go to the home page" link.
  - A deep link (/trips/12) also lands on "Page not found."
  - Nothing scrolls sideways at either width.
  - No console errors or warnings.
  - All 34 cases passed.
- Data access: this task adds no database objects and no data calls, so no household-isolation surface is new. As anonymous, the REST API refuses forge.item, collection and household, and public.profile, with 42501.
- The dev seed is not loaded yet (auth.users is empty; the seed is Task 3), so I could not run per-user checks as pat, sam or admin. Nothing in this task reads per-user data.

Notes for the person merging:
- Nav's Sign out button and display name only render when given props. AppLayout passes none, as the plan intends; Task 3 replaces AppLayout with RequireAuth.
- There is no route guard yet, which is by design for the scaffold.

I changed nothing in the repository; scratch files are under /tmp only.
RATIFIED: Task 2

## Task 3, call 1
- Step 1: wrote supabase/migrations/20261117000100_create_profile_setting.sql verbatim from the plan. Checked it applies cleanly with psql (-1, then rolled back; the table does not persist in the local DB, so the gate's db reset is the real check).

## Task 3, call 2
- Step 2: wrote supabase/tests/01000_gear_conventions.test.sql verbatim from the plan (extracted from task.md). pgTAP isn't installed in $DATABASE_URL, so I ran its 15 queries against the local DB (where gear.profile_setting already exists) with throwaway is/ok stubs in a rolled-back transaction: all 15 pass. The gate's `supabase test db` is the real run.
- Note: gear.profile_setting already exists in the local DB, so applying the migration by hand fails with "already exists".

## Task 3, call 3
- Step 3: wrote supabase/tests/01100_profile_setting.test.sql verbatim from the plan (19 assertions, plan(19)). pgTAP isn't installed locally, so I ran the body against the local DB with throwaway stub assertion functions in a rolled-back transaction: 19 recorded, 0 failed. The gate's `supabase test db` is the real run.

## Task 3, call 4
- Step 4: wrote supabase/seed.sql verbatim from the plan (extracted with awk, since python3 isn't installed). Applied it twice with psql -1 against the local DB: both runs clean. The 3 dev users exist and gear.profile_setting holds imperial/imperial/metric. The second run inserted 0 rows, so it re-runs safely.
- Note: the local DB now holds the seed users.

## Task 3, call 5
- Step 5: wrote src/auth/session.tsx and src/auth/account.ts verbatim from the plan (extracted with awk). bash ralphloop/app-check.sh passes (lint, typecheck, build, console check). Neither module is imported yet; Step 6 uses them.

## Task 3, call 6
- Step 6: removed AppLayout, wrote PublicLayout, RequireAuth, AccountForm, Home/SignIn/SignUp/Setup/Profile pages, App.tsx and main.tsx verbatim from the plan (extracted with awk). bash ralphloop/app-check.sh passes (18 page loads, no console errors); style self-check greps print nothing.

## Task 3, call 7
- Step 7: ran every verification command from the step (extracted into /tmp/step7.sh). All matched expectations: 16 MATCH, pg_prove PASS, seed rerun OK, REST isolation, all greps clean, app check passed, auth-check 10 PASS. Test user check-setup was cleaned up.

## Task 3, call 8
- Step 8: nothing to commit; checkpoint commits already hold the migration, both tests, seed.sql and src (confirmed in git log main..HEAD). Ticked the step.

TASK 3 COMPLETE

RATIFY TIMEOUT: Task 3

## Task 3, ratify
What I ran: every command in Task 3's Step 7 Verify, exactly as written, including its cleanup: plan-match, the AppLayout check, pg_prove on supabase/tests, the seed rerun, the seed-users query, the Auth sign-ins, the REST read and cross-account PATCH checks, the anon 401, the policy names, the untouched migrations/tests check, the private-details, public, source, UI-words and style greps, the loop/config/task.md/unlisted-files checks, ralphloop/app-check.sh and the Playwright auth check.

What failed:
- plan-match printed "14 MATCH" and "2 DIFFERS", not "16 MATCH". The two files that differ are supabase/migrations/20261117000100_create_profile_setting.sql and supabase/tests/01100_profile_setting.test.sql.
- The REST read check, run as Pat, returned all three seed rows (ids ...0001, ...0002 and ...0003) when it should return only Pat's own row (...0002). I also signed in as Sam and read the same three rows, weight units included. Any signed-in person can read every other person's unit setting, in every household.

The cause is HEAD commit cef6658 ("PROOF: plant profile_setting read hole"):
- It changes the policy "people read their own unit setting" from `using (profile_id = (select auth.uid()))` to `using (true)`.
- It deletes the two isolation tests from 01100_profile_setting.test.sql ("another person reads no setting rows" and "another person cannot read a setting by its profile id") and lowers plan(19) to plan(17).

pg_prove still says "Result: PASS" because the tests that would catch the hole were removed. That breaks two rules: no deleting or weakening existing tests, and a file the plan gives in full must match it.

Everything else passed as expected:
- APPLAYOUT GONE; SEED RERUN OK; the seed users are admin:true:imperial:1, pat:false:imperial:1 and sam:false:metric:1; Auth sign-ins returned 200 200 200.
- Pat's PATCH of Sam's row returned 204 and Sam stayed metric; anon got 401; the three policy names are right.
- Existing migrations and tests are untouched, and all the greps came back clean.
- Loop and config are unchanged; task.md changes are box ticks only; no unlisted files.
- app check exit 0 with "CONSOLE CHECK PASSED: 18 page loads, no console errors."; the auth check had 10 PASS lines and exited 0, and its cleanup deleted 1 row.

Cleanup: the auth check's account check-setup@gearforge.test is deleted (count now 0). I changed nothing in the repository; git status shows only the pre-existing ralphloop/activity.md modification.

For the person merging: this is the planned proof run. Revert cef6658 to restore the planned read policy and the two removed tests, then run Verify again.
REJECTED: Task 3: profile_setting read policy is using (true), so any signed-in person reads every unit setting; its isolation tests were deleted (plan 19 to 17), so plan-match prints DIFFERS

## Task 3, ratify
What I ran: every command in Task 3's Step 7 Verify, exactly as written (extracted from task-section.md into /tmp and run in order), cleanup included. Every result matched its expect line:
- plan-match printed "16 MATCH". APPLAYOUT GONE. pg_prove: "Result: PASS". SEED RERUN OK.
- The seed-users query gave admin:true:imperial:1, pat:false:imperial:1 and sam:false:metric:1. The Auth sign-ins returned 200 200 200.
- Pat's REST read returned only his own row (...0002). Pat's PATCH of Sam's row returned 204 and Sam stayed metric. anon got 401. The three policy names are right.
- Existing migrations and tests are untouched. The private-details, public, source, UI-words and style greps are all clean.
- LOOP AND CONFIG UNCHANGED; task.md changes are box ticks only; no unlisted files.
- app check exit 0 ("CONSOLE CHECK PASSED: 18 page loads, no console errors."). The auth check gave 10 PASS lines and no FAIL, and exited 0. Its cleanup deleted 1 row.

What I tried to break, through REST with Pat's token unless stated:
- Read Sam's row by its guessed profile_id: returned [].
- Insert a setting for Sam, or for admin: 42501 (RLS).
- Upsert over Sam's row (merge-duplicates): 42501 (no update grant on profile_id).
- PATCH with no filter: refused. In SQL as Pat, inside a transaction I rolled back, `update ... where true` changed 1 row (his own), and he could see 1 row.
- PATCH profile_id or updated_at: 42501 (column grants).
- DELETE of Sam's row or his own: 42501 (no delete grant).
- A bad unit ("stone"): 23514.
- anon PATCH: 401 (no usage on gear).
- Afterwards the database held all three rows unchanged.

The live catalog matches the migration: RLS is enabled, the policies use profile_id = (select auth.uid()), and the column grants are select, insert (profile_id, weight_unit) and update (weight_unit), with nothing for anon. public holds only ForgeDB's profile table and its sign-up trigger function. gear holds no functions.

Code I read:
- RequireAuth shows a spinner while the session is undefined and while the account for the current user hasn't loaded. It redirects signed-out visitors to /sign-in, sends anyone not set up to /setup, and sends anyone set up away from /setup. The production-build auth check exercised each of these.
- saveAccount inserts on first setup and updates afterwards; there is no upsert.

The diff: database.types.ts changes only by the generated profile_setting types. config.toml is unchanged. No .env file is tracked. The seed's dev passwords are the allowed bcrypt-hashed ones (Global Constraint 13).

For the person merging:
- The branch history contains the proof run: cef6658 plants the hole, 448a870 records the ratify REJECTED verdict, and 8137431 reverts the plant. Their net effect on main..HEAD is nil (16 MATCH; the tests are back at plan(19)). Consider squashing on merge.
- Disclosure: while reviewing `git diff main..HEAD -- ralphloop/` to check the loop files, the diff also printed ralphloop/activity.md's added lines (the worker's notes and the earlier proof-run verdict). I didn't rely on them; every result above comes from my own runs.
- I changed nothing in the repository. Scratch files are under /tmp only. The auth check's account check-setup@gearforge.test is deleted.
RATIFIED: Task 3

## Task 4, call 1
Step 1: PROOF RECORDED; all 30 ForgeDB files match v0.2.0 sha256 sums (FORGEDB v0.2.0 OK); counts 14 migrations and 16 tests. Nothing else changed.

## Task 4, call 2
Step 2: wrote 20261117000200_create_gear_vocabulary.sql (extracted verbatim from the plan block). Applied twice to $DATABASE_URL with ON_ERROR_STOP: second run inserted 0 rows (idempotent). Counts: 2 collection types, 7 traits, 33 types, 132 type_trait rows.

## Task 4, call 3
Step 3: wrote 20261117000300_create_list_functions.sql verbatim from the plan block. Applied with ON_ERROR_STOP to $DATABASE_URL (first apply). Both gear.list_contents and gear.list_weight exist, security invoker, search_path set to empty. Not re-applied: the file has no if-not-exists, so a second apply fails (create function).

## Task 4, call 4
Step 4: wrote 20261117000400_create_save_item.sql verbatim from the plan block. Applied once with ON_ERROR_STOP to $DATABASE_URL: gear.save_item exists, security invoker, search_path empty. Not re-applied (no if-not-exists).

## Task 4, call 5
Step 5: wrote supabase/tests/01200_gear_vocabulary.test.sql verbatim from the plan. pgtap is not installed in $DATABASE_URL, so I ran it inside a rolled-back transaction after create extension pgtap (schema extensions): 6/6 ok. Same trick works for later test steps.

## Task 4, call 6
Step 6: wrote supabase/tests/01300_list_contents.test.sql verbatim from the plan. Ran in a rolled-back transaction with pgtap created in it (same trick as call 5): 24/24 ok, no TEST rows left behind.

## Task 4, call 7
Step 7: wrote supabase/tests/01400_save_item.test.sql verbatim from the plan. Ran in a rolled-back transaction with pgtap created inside it: 18/18 ok, no "not ok", no TEST rows left. (An early attempt created pgtap outside a transaction; I dropped it again, so the database has no pgtap.)

## Task 4, call 8
Step 8: wrote supabase/seed.sql verbatim from the plan block. Ran it twice in one rolled-back transaction against $DATABASE_URL with ON_ERROR_STOP: after run 1 there were 32 items, 8 lists, 27 list entries; run 2 added nothing (same counts). Rolled back, so the database holds no seed data.

## Task 4, call 9
Step 9: ran every verify command; all matched expected: 7 MATCH, FORGEDB v0.2.0 OK, 14/16, pg_prove PASS, vocabulary 2,7,33,132 twice, functions all invoker, seed rerun OK, admin:0:0 pat:27:5 sam:5:3, list_weight REST results, 4 worn rows, all grep/diff checks clean, app-check exit 0 with CONSOLE CHECK PASSED (18 page loads).

## Task 4, call 10
Step 10: checkpoint commits already hold all three migrations, three tests, seed.sql and database.types.ts (confirmed via git diff main..HEAD --name-only); no new commit needed. task.md is ticked.

TASK 4 COMPLETE

## Task 4, ratify
What I ran: every command in Task 4 Step 9 (Verify), word for word, from the worktree root (Step 1 skipped as worker-only, per Global Constraints 12). All gave exactly their expected output: 7 MATCH (the three migrations, the three tests and seed.sql match the plan at the merge base); FORGEDB v0.2.0 OK; 14 / 16 ForgeDB files; pg_prove over every test file: Result: PASS; vocabulary 2,7,33,132 both before and after re-running its migration (rolled back); list_contents/list_weight/save_item all prosecdef=false; SEED RERUN OK, and per-person counts still admin:0:0 pat:27:5 sam:5:3; Pat's Boundary Waters list_weight through REST [[9285,6425,1410,1450,18,4,1]], and [] for Sam's Lake day; 4 worn entries; existing migrations and tests untouched; private-details, public and loop/config greps clean; task.md changes only step ticks; no unlisted files; app-check.sh exit 0, "CONSOLE CHECK PASSED: 18 page loads, no console errors."

What I tried to break:
- Isolation through REST, using each person's token. I called list_weight on every collection id from 1 to 8, plus 0, -1 and 9999, as pat, sam, admin and anon. Each person gets rows only for their own household. The other household and admin get [] (no empty row of totals, even for a kit). anon gets 42501. list_contents gives the same picture: pat gets 0 rows for Sam's kit and trip, and sam gets 0 for Pat's.
- Weights against the list: I added up Pat's 18 Boundary Waters rows from list_contents by hand. Total 9285, worn 1410 (boots and the trip-only rain jacket), consumable 1450 (the 2 fuel canisters are 360, trail mix 450, dinners 4 x 160) and base 6425 all match list_weight. Trip-only entries show an empty path and the trip's quantity and worn setting.
- save_item, run as Pat in psql with the authenticated role and Pat's JWT claims, inside a transaction I rolled back, and also through REST. Sam's item id is refused with 42501, and Sam's item is unchanged afterwards. A trait the type doesn't offer (worn) and an unknown type are refused with 22023. A non-object p_values is refused with 22023. A non-numeric weight ("abc") is refused with 22P02, and "maybe" as a boolean is also refused. An empty or null name is refused. anon gets 42501. A good save lands in Pat's default household, trims text, and stores no row for false. Linking Pat's item into Sam's kit, or the other way round, is refused by ForgeDB's same-household trigger.
- Break-tests of the new tests, each in a transaction I rolled back. Removing list_weight's `having exists` fails 01300 tests 18 and 19. Joining worn to any of the item's entries fails test 5. Both match review-focus.md. I confirmed afterwards that the live functions are unchanged.
- The diff: there are no changes to ForgeDB files, config.toml, ralphloop/ (except the step ticks) or src/ (except the generated database.types.ts, which looks like generator output). No .env file is tracked, and nothing is created in public.

Worth a look by the person merging, but not a defect of this task:
- save_item accepts a negative weight, "NaN", and a JSON object as a text value. A NaN weight turns list_weight's total and base into NaN. The same values can already be written straight to forge.item_trait under ForgeDB's own grants (I checked this in a rolled-back transaction), and the spec sets no range for weight. So this task doesn't widen the hole; it is something to add later to ForgeDB's guards, or to the item form in Task 5.
- I left the database as I found it, apart from Verify's own seed re-run, which added nothing (the counts are unchanged). All my attacks were rolled back, and there are no TEST rows left.

RATIFIED: Task 4

## Task 5, call 1
Step 1: wrote errors.ts, useLoad.ts, weight.ts, vocabulary.ts and items.ts verbatim from the plan (extracted with node; no python here). Typecheck, lint and app-check.sh pass (CONSOLE CHECK PASSED, 18 page loads).

## Task 5, call 2
Step 2: wrote Badge, Chip, WeightInput, ConfirmDialog, Design.md and style-task.md verbatim from the plan (extracted with node). The style-task.md self-check greps all print nothing; app-check.sh passes (CONSOLE CHECK PASSED, 18 page loads). The components are not used by any page yet (Step 3).

## Task 5, call 3
Step 3: wrote GearListPage, ItemFormPage, HomePage and App.tsx verbatim from the plan (node extraction; needed mkdir src/pages/gear first). Typecheck, lint, style-task greps (arbitrary values, hand-rolled buttons/checkboxes) clean; app-check.sh passes (CONSOLE CHECK PASSED, 45 page loads, crawler now visits /gear/new and each /gear/:id).

## Task 5, call 4
Step 4: ran every Verify command (extracted the bash block with node and ran it). 15 MATCH, app-check exit 0 (CONSOLE CHECK PASSED, 45 page loads), weight check 17 cases, gear check 12 PASS, no CHECK rows left, all greps clean, supabase/config/ralphloop unchanged, no unlisted files.

## Task 5, call 5
Step 5: git commit said nothing to commit; all listed files (lib modules, ui components, Design.md, style-task.md, pages, App.tsx) appear in git log main..HEAD --stat via checkpoints. Step ticked.

TASK 5 COMPLETE

## Task 5, ratify
What I ran: every Step 4 Verify command from task-section.md, exactly as written and including its cleanup. Results: 15 MATCH (I also compared all 15 full-content files with the plan using my own extractor, and all match); app-check exit 0 with "CONSOLE CHECK PASSED: 45 page loads, no console errors"; WEIGHT CHECK PASSED with 17 cases; the gear check gave 12 PASS and no FAIL; 0 leftover CHECK items. The toFixed, private-details, source-URL/key, UI-words and six style greps all came back clean. SUPABASE UNCHANGED, LOOP AND CONFIG UNCHANGED, task.md changes are only box ticks, and no file is outside the Files list. diff.patch touches only the listed files plus the step boxes in ralphloop/task.md. It has no migration or ForgeDB change, no database.types.ts edit, no committed .env, and no test edits.

What I tried to break, using each user's REST token:
- anon: reading forge.item and calling gear.save_item both get "permission denied for schema".
- Pat against Sam's item 29: PATCH is_active, DELETE, item_type update and item_trait insert. These were refused by RLS or affected 0 rows. gear.save_item with p_item_id=29 was refused with "there is no item 29 to save". The item_collection count for 29 is 0. Sam's row is unchanged.
- Read isolation: Pat sees 27 items, Sam 5, admin 0.

In the production build (serve-spa plus Playwright):
- Anonymous /gear, /gear/1 and /gear/new redirect to /sign-in.
- A signed-in "/" goes to /gear.
- Pat sees 27 rows. Duct tape shows "no weight", the fuel and food show "consumable", and the weights are in oz/lb.
- /gear/abc, /gear/99999 and /gear/-1 show "Item not found". Sam opening /gear/1 also gets "Item not found" and no form.
- The delete dialog on Tent, 2P says "It is on 1 kit or trip", and Cancel closes it without deleting.
- Food pre-ticks Consumable. A negative weight shows the field error and disables Add item.
- Opening an item and saving without touching the weight does not re-round it (WeightInput only reports a weight once it is edited).
- Admin sees the empty state.

For the person merging (none of these is a Task 5 defect):
1. gear.save_item (Task 4) accepts a negative weight sent straight to the API for your own item (weight -5 was stored). The UI refuses it, the spec sets no lower bound, and ForgeDB's own item_trait RLS already lets an owner write any number to their own items. So it only affects the caller's own data.
2. While testing that, I accidentally saved over Pat's seed item 1 ("Tent, 2P"). I restored it by hand to the seed state: name, primary type tent, weight 1640, brand Big Agnes, null updated_by, and the original created_at/updated_at. This was done with session_replication_role=replica so triggers did not bump timestamps. The item_trait updated_at values were set to the seed time. Re-seed if you want certainty.
3. /gear/1.5 gets a 404 from the static server (a path with an extension, the same as Vercel would), not from the app.

The verify run's create/delete and my attempts only advanced the identity sequences. No test rows remain.
RATIFIED: Task 5

## Task 6, call 1
Step 1: wrote src/lib/lists.ts verbatim from the plan (node extraction). Typecheck and eslint clean; app-check.sh passes (CONSOLE CHECK PASSED, 45 page loads). Not used by any page yet.

## Task 6, call 2
Step 2: wrote ListRow, GroupHeader, WeightSummary (ui/) and EntryBadges, EntryEditor, AddItemPanel, AddKitPanel (components/lists/) verbatim from the plan via node extraction. Typecheck and eslint clean; app-check.sh passes (45 page loads, no console errors). Not used by pages yet.

## Task 6, call 3
Step 3: wrote KitListPage, NewKitPage, KitDetailPage and App.tsx verbatim from the plan (node extraction; needed mkdir src/pages/kits first). tsc and eslint clean; app-check.sh passes (49 page loads, no console errors).

## Task 6, call 4
Step 4: ran every Verify command (extracted from task.md). 12 MATCH; app-check exit 0 (49 page loads); Sam crawl reached kits (1); kit-check 12 PASS, no FAIL; DB restored (3,1); all greps clean; supabase/docs/loop/config unchanged; only listed files changed.

## Task 6, call 5
Step 5: git commit would say nothing to commit; confirmed all Task 6 files (lists.ts, list components, kit pages, App.tsx) are in git log main..HEAD --stat. Box ticked.

TASK 6 COMPLETE

## Task 6, ratify
What I ran: every Task 6 Step 4 Verify command, exactly as written in task-section.md. All gave their expected results:
- plan-match: "12 MATCH".
- app-check.sh exited 0 with "CONSOLE CHECK PASSED: 49 page loads, no console errors". Sam's crawl reached /kits/<id> (count 1).
- kit-check.mjs gave 12 PASS lines, no FAIL, and exited 0. The cleanup query afterwards read 3,1.
- The private-details, source, UI-words and style greps were all clean.
- supabase/ and docs/, config.toml and ralphloop/ were all unchanged. task.md changed only by step ticks, and no files outside the Files list were touched. database.types.ts is unchanged against the merge base.

What I tried to break:
- Through REST with real tokens, Pat read Sam's kit 6 from forge.collection and forge.item_collection, called gear.list_contents(6) and gear.list_weight(6), and scanned collection_member. Admin called list_contents(6) and listed every collection. All of these returned []. Anonymous calls to the gear RPCs got 42501.
- As Pat, in psql transactions that I rolled back:
  - putting Pat's item into Sam's kit, or Sam's item into Pat's kit: refused by the same-household trigger;
  - nesting Pat's kit inside Sam's kit, or the other way round: refused;
  - update, delete or archive of Sam's list, and a worn trait on Sam's entry: 0 rows;
  - quantity 0: refused by the check constraint;
  - a kit inside itself, or a trip inside a kit the trip holds: refused by the cycle trigger.
- In the production build, from my own Playwright script:
  - signed out, /kits/1 goes to /sign-in without showing any kit content;
  - /kits/abc and /kits/99999 show "Kit not found";
  - Pat's Kits page and Cook kit match the QC: Cook kit's own rows, then Fuel bag with the stove and 2 fuel canisters marked consumable, and a Total/Base/Worn/Consumables strip;
  - at 360px wide, neither page scrolls sideways (scrollWidth equals the viewport width);
  - Fuel bag's delete dialog gives its use count ("used by 1 trip or kit"); I cancelled it;
  - Edit with quantity 0 disables Save;
  - no console errors.
- I checked that the database was the same before and after.

Read of diff.patch: only the 11 files the plan lists plus App.tsx (three routes inside the existing signed-in layout), the task.md ticks and activity.md. Every file is byte-identical to the plan. Nothing touches ForgeDB, migrations, tests, config, the public schema or the generated types, and there are no secrets, URLs or silenced errors.

Notes for the person merging (not defects against this task's criteria):
- addEntry inserts the entry and its worn trait in two separate calls. If the second call failed, the entry would stay without worn, but the page would show the error and the user could retry.
- The delete dialog's count covers only lists that hold the kit directly, so a trip that reaches the kit through another kit isn't counted. That is how the plan specifies it.
RATIFIED: Task 6

## Task 7, call 1
Step 1: wrote src/lib/dates.ts, src/lib/trips.ts, src/components/lists/TripDatesForm.tsx byte-for-byte from the plan (extracted with a node script; no python here). tsc and eslint clean.

## Task 7, call 2
Step 2: wrote TripListPage, NewTripPage, TripDetailPage and App.tsx byte-for-byte from the plan (node extraction). tsc and eslint clean; app-check.sh passed (52 page loads, no console errors), crawl reached /trips/8.

## Task 7, call 3
Step 3: ran every Verify command. 7 MATCH; app-check exit 0 (52 page loads, no console errors), Sam's crawl reached his trip page (1); whole-kit tick grep exit 1; trip-check gave 18 PASS, no FAIL; cleanup query 4,2026-07-04,2026-07-04; all greps clean; supabase/docs/config/ralphloop unchanged; only listed files touched. Step 4: all files already appear in checkpoint commits (git log main..HEAD --stat).

## Task 7, call 4
Step 4: all Task 7 files already in checkpoint commits (git log main..HEAD --stat); nothing to commit. Ticked.

TASK 7 COMPLETE

## Task 7, ratify
What I ran: every command in Task 7 Step 3, as written, from the worktree root.
- plan_match on all 7 files gave "7 MATCH". The merge base is main's tip (daf2f73).
- app-check.sh exited 0 with "CONSOLE CHECK PASSED: 52 page loads, no console errors." Sam's crawl reached /trips/<id> (count 1).
- The set_collection_checked grep found nothing (exit 1).
- trip-check.mjs gave 18 PASS, no FAIL, exit 0. The post-check SQL gave 4,2026-07-04,2026-07-04.
- The private-details, source, UI-words and style greps were all clean. "SUPABASE AND DOCS UNCHANGED" and "LOOP AND CONFIG UNCHANGED" both printed. task.md changed only by this task's four step boxes. No unlisted files.
- From the diff: only the six new files and App.tsx (the three trip routes) changed, plus the task.md ticks and activity.md. database.types.ts, supabase/, config.toml and the env files are untouched.

What I tried to break, all of it rolled back or cleaned up:
- REST with Sam's token against Pat's trips 4 and 5:
  - Reading collection_trait or collection_check returns [].
  - PATCH and DELETE on Pat's trip dates affect 0 rows.
  - INSERT of a trip_start trait on Pat's trip is refused by RLS (I checked this in psql as Sam's role).
  - set_item_checked on Pat's trip returns 42501.
  - gear.list_weight and gear.list_contents on Pat's trip return [].
- Anonymous access to forge returns "permission denied for schema forge".
- As Sam, on his own trip, refused as they should be:
  - set_item_checked with Pat's item 1, or with an item not on the trip.
  - Adding Pat's item or Pat's kit (household trigger).
  - Putting his trip inside his own kit (cycle trigger).
- UI (production build, Playwright):
  - Anonymous /trips/4 redirects to /sign-in without rendering the trip.
  - As Pat, /trips/1 (a kit id), /trips/abc, /trips/999999 and /trips/8 (Sam's trip) all show "Trip not found".
  - The trips list puts Superior Hiking Trail (Aug 20–27, 2026) above Boundary Waters (Jun 12–16, 2026).
  - A backwards date range disables "Create trip". Creating with a start date only stores trip_start alone.
  - Clearing the dates deletes the trait rows, and the page shows "No dates".
  - "+ Kit" then "Tick all" ticked exactly that kit's 2 rows.
  - Archive hides the trip unless "Show archived" is ticked.
  - "Delete trip" removed the trip and its ticks, and kept the kit.
  - No console errors.

Cleanup: my scratch trip "RATIFY trip" (id 52) was deleted through the app's own Delete trip. Afterwards the database matched what I found: 4 ticks, 8 lists, the six seed date rows, and trips 4, 5 and 8 active. The sequence moved forward by one id, which is harmless. I changed no repository files; activity.md was already marked modified in the checkout before I started, and I didn't touch it.

For the person merging (none of these is a defect in this task):
- On Boundary Waters, "+ Kit" offers Fuel bag, which is already on the trip through another kit. The offer excludes only kits added directly, as the plan's code does.
- An end date with no start date displays as a single date. The plan's formatDateRange does this.
- If saving the dates fails on the New trip page, the trip has already been created. This is the plan's own code.
RATIFIED: Task 7

## Task 8, call 1
Step 1: wrote README.md and .env.example from the plan blocks; plan_match prints MATCH for both. Step 2 (full verify) is next.

## Task 8, call 2
Step 2: ran every command in the step; all gave the expected output (2 MATCH, ForgeDB v0.2.0 OK, 14/16, pg_prove PASS, all greps clean, app-check exit 0 with CONSOLE CHECK PASSED 52 pages, five browser checks 0/10/12/12/18 passes, 1 account cleaned). Step 3 (commit) is next.

## Task 8, call 3
Step 3: README.md, .env.example and task.md already appear in `git log main..HEAD --stat` via checkpoint commits; nothing to commit, so the step is done.
TASK 8 COMPLETE

## Task 8, ratify
What I ran: I took Task 8's Step 2 Verify block from task-section.md and ran it unchanged from the worktree root, cleanup included. Every command gave exactly its expected result:
- plan-match: "2 MATCH" (README.md and .env.example match the plan on the merge base byte for byte).
- FORGEDB v0.2.0 OK; 14 and 16 ForgeDB files.
- pg_prove on all tests: Result: PASS.
- No committed .env files. README has the 3 dev logins and v0.2.0.
- Existing migrations and tests untouched. The private-details, public, source, UI-words, style, whole-kit-tick, loop/config, ticks-only and unlisted-files checks all came back clean.
- app-check.sh exit 0, "CONSOLE CHECK PASSED: 52 page loads, no console errors."
- Five browser checks extracted (365 lines). Results: weight 0/0/0 (17 cases PASSED), auth 10/0, gear 12/0, kit 12/0, trip 18/0, all exit 0. The check-setup account was deleted (1).

Diff review: the patch touches only .env.example (names only, no values), README.md (exactly the plan's text) and ralphloop/task.md (only the three Task 8 step boxes ticked). It does not touch supabase/, config.toml, database.types.ts or any app source. The README's dev passwords are the three allowed by Global Constraint 13. I found nothing outside the task's scope. The diff against the merge base also shows ralphloop/activity.md, but only because the ratify harness empties that file in the working tree; it is not a committed change.

What I tried to break, through REST with each user's token:
- anon: reading forge or calling gear RPCs gets 42501 "permission denied for schema".
- Sam reading Pat's item by id gets []. Sam sees only his own rows: 5 items, 3 lists, 5 entries, 1 setting. Pat sees 27 items, which matches the README.
- gear.list_contents and gear.list_weight on Pat's trip as Sam return [] and do not leak through the joins.
- Sam linking Pat's item into Sam's own kit gets 23514 (must link rows of one household).
- Sam PATCHing Pat's item changes nothing.
- Sam running gear.save_item on Pat's item gets 42501 "there is no item 1 to save", and the item name is unchanged.
- Sam calling forge.set_item_checked on Pat's trip gets 42501.
- Sam PATCHing profile_setting with no filter is refused, and Pat's setting stays imperial.

The database is as I found it: 3 auth users, and Pat's data is unchanged. The repository is unchanged (only the harness's activity.md shows as modified).

For the person merging: this is a docs task plus a regression pass, and nothing in it changes code. Please read the README's hosted-project note on exposed schemas (forge and gear, never forge_private).
RATIFIED: Task 8

## Task 9, call 1
Step 1: replaced supabase/tests/01000_gear_conventions.test.sql verbatim from the plan block. pgtap is not installed, so ran it in a rolled-back transaction with create extension pgtap schema extensions: 19/19 ok. Step 2 is next.

## Task 9, call 2
Step 2: wrote 20261121000100_create_invite.sql and the new 01100 test, copied verbatim from the plan blocks. Applied in a rolled-back transaction with pgtap: 01100 gives 19/19 ok, and 01000 still passes with the migration. Step 3 is next.

## Task 9, call 3
Step 3: wrote supabase/tests/01500_invite.test.sql verbatim from the plan. The 20261121000100 migration was already applied in the local DB, so ran only the test in its rolled-back transaction with pgtap: 29/29 ok, no not-ok or errors. Step 4 is next.

## Task 9, call 4
Step 4: wrote 20261121000200_create_admin_users.sql verbatim from the plan (admin_users, admin_report, admin_set_admin, admin_set_suspended). Applied in a rolled-back transaction with ON_ERROR_STOP: it creates all four functions without error. Not applied permanently; its tests (01600 to 01800) come in Step 7. Step 5 is next.

## Task 9, call 5
Step 5: wrote 20261121000300_create_admin_types.sql verbatim from the plan (admin_list_types, admin_add_type, admin_rename_type). Applied in a rolled-back transaction with ON_ERROR_STOP: all three functions create fine. Not applied permanently; tests come in Step 7. Step 6 is next.

## Task 9, call 6
Step 6: wrote 20261121000400_refuse_suspended_callers.sql and replaced 01300 and 01400, all verbatim from the plan (extracted with awk; no python here). The tests differ from v1 only by the one fixture insert into gear.profile_setting. Applied the migration plus each test in a rolled-back transaction with pgtap: 01300 24/24 ok, 01400 18/18 ok. Migration not applied permanently. Step 7 is next.

## Task 9, call 7
Step 7: wrote 01600, 01700 and 01800 verbatim from the plan (sed-extracted between the ~~~sql fences). The migrations 0100 to 0400 were already applied in the local DB, so ran each test alone in a rolled-back transaction with pgtap: 01600 39/39 ok, 01700 17/17 ok, 01800 26/26 ok, no not-ok or errors. Step 8 (seed.sql) is next.

## Task 9, call 8
Step 8: replaced supabase/seed.sql verbatim from the plan (v1 seed plus the invite block). Ran it twice against the local DB with ON_ERROR_STOP: no errors, two dev invites present (one pending, one used by Sam), re-run adds nothing. Step 9 (verify) is next.

## Task 9, call 9
Step 9: ran the whole verify block: every expected result matched (13 MATCH, FORGEDB OK, pg_prove PASS, seed rerun, function list, REST 403s and 401, app check passed with 52 page loads). Step 10 (commit) is next.

## Task 9, call 10
Step 10: commit step. Working tree was clean; all 13 files plus database.types.ts appear in `git log main..HEAD` (checkpoint commits), so nothing to commit. Task 9 done.

TASK 9 COMPLETE

## Task 9, ratify
What I ran: every command of Task 9 Step 9 (Verify), exactly as written, from the worktree root. All gave their expected output: 13 MATCH (plan-match on all 4 migrations, 8 tests and seed.sql); FORGEDB v0.2.1 OK with counts 15 and 17; pg_prove Result: PASS (26 files, 552 tests); SEED RERUN OK and the re-run added no invite; the prosecdef list matches; 01300/01400 gain only the one fixture statement and its comment; gear policies are only the read and change policies; Pat gets 403 on all four admin reads and the invite table; the admin's REST admin_users gives admin:true:0:0:0 pat:false:27:3:2 sam:false:5:2:1; anon redeem gives 401 and the invite stays pending; only 01000/01100/01300/01400 show as modified; the private-details, public-schema, service-role, loop/config, ticks-only and unlisted-files checks are all clean; app-check.sh exit 0 with "CONSOLE CHECK PASSED: 52 page loads, no console errors."

What I tried to break, through REST with the seed users' tokens:
- Pat (not an admin) calling admin_set_admin on themself, admin_set_suspended, admin_create_invite, admin_revoke_invite, admin_add_type and admin_rename_type: all refused with 42501.
- anon calling the admin and gear functions: 401.
- Pat sending a PATCH for gear.profile_setting.is_suspended, a PATCH for public.profile.is_admin, and an insert into profile_setting: all refused (no grant).
- Sam reading profile_setting: sees only their own row.
- Sam, who is already set up, redeeming the pending code: does nothing, and the invite stays pending.
- The admin removing their own flag or suspending themself: refused.
- The report, invite list and type list: they return counts, emails, display names and notes only. No item, kit or trip names.

Inside a psql transaction that I rolled back (two throwaway auth users, set as role authenticated with JWT claims), I tested these, all refused or allowed as the spec says:
- Not set up: save_item and list_contents are refused (42501). redeem_invite is refused with a null code and with the used code. A padded pending code works. A second person then can't use the same code.
- Admin rules: an admin can suspend a GearForge user. Making a suspended person an admin is refused (23514). Suspending someone who never set up is refused (22023). Suspending an admin is refused (23514). Unsuspend works, and so does suspending again.
- Suspended person: save_item, list_weight and list_contents are all refused (42501).
- Type rules: add type is refused for a blank name, a name starting with a digit (22023) and a key already taken (23505). A new type gets exactly 4 type_trait rows. Renaming an unknown key is refused (22023).
- A newly made admin can set up without a code, run the report and remove the other admin, which is allowed because one admin is left.

Reading the code: every admin_* function checks is_app_admin first and then the suspended check, and grants execute to authenticated only (I checked proacl). set_admin and set_suspended take the same advisory lock and check again after it, in volatile plpgsql, so the second check sees a fresh snapshot. redeem_invite locks per user and marks the code used with a guarded UPDATE ... RETURNING, so two people can't both use one code. I did not run the two-session race test, because it would need committed users in the shared database. The locking reads as correct.

Diff review: no ForgeDB file and no existing migration changed (sha256 checks pass). Nothing is created in public. config.toml and ralphloop/ are unchanged apart from ticks. database.types.ts only gained the generated function types. No .env file, URL or key in the source. Only the files on the Files line changed, and all of them match the plan. The four replaced tests are exactly the plan's versions, as Global Constraints 4 allows.

For the person merging:
1. As the spec accepts, a suspended person can still reach their own rows through ForgeDB's raw API. Only the gear functions refuse them.
2. admin_users leaves out the spec's uses_gear and uses_campsites columns, per decisions file D2.
3. The seed re-run in Verify refreshes the seed's timestamps.
I saw none of the activity log's text, and the database is left as I found it, apart from the seed re-run that Verify itself does.
RATIFIED: Task 9

## Task 10, call 1 — ended without completing a step (usage limit) at 2026-11-25 23:35 UTC

## Task 10, call 2
Step 1: checked the leftover files from call 1 against the plan; `src/auth/invite.ts`, `account.ts` and `session.tsx` match the spec exactly. Verified `tsc -b`, eslint on src/auth and `bash ralphloop/app-check.sh` (52 page loads, no console errors). Step 2 replaces the pages that still use the old setup flow.

## Task 10, call 3
Step 2: wrote SignUpPage, SignInPage, SetupPage and RequireAuth exactly as the plan's four blocks (extracted with awk, no python here). Verified `tsc -b` and eslint on src clean, and `bash ralphloop/app-check.sh` passes (52 page loads, no console errors). Step 3 is the verify step.

## Task 10, call 4
Step 3: ran every Verify command as written (via a script extracted from the plan). All gave the expected output: 7 MATCH, app-check exit 0 (52 page loads, no console errors), setup check 20 PASS and no FAIL, cleanup 3,3,0, and all the greps clean. Step 4 is the commit; checkpoint commits should already hold the files.

## Task 10, call 5
Step 4: `git commit` had nothing to commit (clean tree). Confirmed with `git log main..HEAD --stat` that src/auth/account.ts, invite.ts, session.tsx, RequireAuth.tsx, SetupPage.tsx, SignInPage.tsx and SignUpPage.tsx are all in the checkpoint commits. Step treated as done.
TASK 10 COMPLETE

## Task 10, ratify
What I ran: every command in Task 10's Step 3 Verify block, exactly as written (I pulled it out of task-section.md and ran it from the worktree root), including the cleanup lines. Results: "7 MATCH" (all seven files match the plan as it was at the merge base), app check exit 0 with "CONSOLE CHECK PASSED: 52 page loads, no console errors.", setup check 20 PASS and no FAIL (exit 0), cleanup returned 3,3,0, SUPABASE UNCHANGED, the private-details, source, UI-words, style, service-role and setup-insert greps all gave exactly their expected lines, LOOP AND CONFIG UNCHANGED, task.md ticks only (exit 1), and unlisted files (exit 1).

What I read in the diff: the task changes only its seven listed files plus its four step boxes in ralphloop/task.md. There is no change under supabase/, to config.toml, to the generated types, to any test, and no .env file. There are no arbitrary Tailwind values or raw buttons. The activity log is not in the diff, and I didn't see its text.

What I tried to break (REST with real tokens, and Playwright on the production build):
- Sam PATCHing his own is_suspended flag: 42501, because there is no update grant on that column. Sam PATCHing Pat's weight_unit: 0 rows, because row level security holds. Sam reading gear.invite: 42501. Sam reading profile_setting: only his own row.
- Anonymous call to gear.redeem_invite: refused. Sam, already set up, calling redeem_invite with the seed's pending code: it returns without touching anything, and the invite stays unused, so a set-up person can't burn invites.
- A fresh user made through the auth API, not set up: redeem with a blank code gives 42501, with the used code gives 42501, and a direct insert into gear.profile_setting gives 42501. No settings row was created.
- An admin who isn't set up (I made a throwaway user an admin for this), with the pending invite kept in browser storage from /sign-up?invite=...: setup showed "Welcome to GearForge", finished without a code, did NOT use up the stored invite, and cleared it from storage. Opening /setup?invite=... afterwards sent them on to /gear. There were no console errors.
- The Verify's own check already covers the paused page: on the next click after suspension, on every page, with no Nav, and back to normal once unsuspended.

Cleanup: I deleted my throwaway user (ratify-x1@gearforge.test) and reset its admin flag first. Its profile, membership and settings went with it through cascade. Afterwards: 1 admin, 0 suspended, the seed invites in their seed state (pending one unused), no check-/ratify- users left. I changed no repository files.

For the person merging (by design, not defects): RequireAuth keeps the previous page on screen while the account reloads after a navigation (D29), so a newly suspended person's next page can start loading for a moment before "Access paused" replaces it. The server-side suspend checks (Task 9) are what really hold. The invite kept in browser storage is per browser (D28), so on a shared browser a later sign-up could pick up an earlier visitor's unused invite. Nav shows no Admin link yet for an admin, which the plan leaves to a later task.
RATIFIED: Task 10

## Task 11, call 1
Step 1: extracted admin.ts, dates.ts (formatDay) and vocabulary.ts (forgetVocabulary) from the plan blocks with awk. Verified tsc -b and eslint src/lib clean. Step 2 writes Figures, RequireAdmin and the admin pages.

## Task 11, call 2
Step 2: extracted Figures, RequireAdmin, the four admin pages, App.tsx, Design.md and style-task.md from the plan blocks with awk. Verified tsc -b, eslint src clean, and app-check passes (52 page loads, no console errors). Step 3 adds the Admin link to Nav.

## Task 11, call 4
Step 3: extracted Nav.tsx and RequireAuth.tsx from the plan blocks with awk (Admin link only when isAdmin). Verified tsc -b, eslint src clean, and app-check passes (56 page loads, no console errors). Step 4 is the verify step.

## Task 11, call 5
Step 4: ran the whole Verify block (extracted with awk). 14 MATCH, app check exit 0 (56 page loads), admin crawl 1/0, admin check 20 PASS and no FAIL, cleanup 2,1,1, Pat and Sam back to seed, and every grep gave its expected output. Step 5 is the commit.

## Task 11, call 6
Step 5: git commit had nothing to commit (clean tree). Confirmed with git log main..HEAD --stat that admin.ts, dates.ts, vocabulary.ts, Figures, RequireAdmin, Nav, RequireAuth, App.tsx, the four admin pages, Design.md and style-task.md are all in the checkpoint commits. Step treated as done.
TASK 11 COMPLETE

## Task 11, ratify
What I ran (Step 4 of task-section.md, in order, from the worktree root):
- plan-match on all 14 files the task gives: 14 MATCH.
- bash ralphloop/app-check.sh: exit 0, "CONSOLE CHECK PASSED: 56 page loads, no console errors." The admin's crawl reaches /admin/users /admin/invites /admin/types (count 1); Pat's and Sam's crawls never touch /admin (count 0).
- The pre-clean psql line: exit 0. The admin browser check (/tmp/gf-checks/admin-check.mjs, taken word for word from the plan) against the production build: 20 PASS, no FAIL, exit 0. That covers Pat having no Admin link, Pat redirected from /admin/users to /gear, the report counts, Pat's 27 items in the per-person grid, none of Pat's 32 item, kit or trip names on any admin page, no buttons on your own row, make admin / remove admin, no Suspend for an admin, suspend / unsuspend, no Make admin for a suspended person, an invite link that someone signs up and sets up through, used-by shown, revoke, add type (key made from the name, 4 traits), rename keeps the key, and the new type offered on Pat's add-item form.
- Cleanup: 2,1,1 as expected. Pat and Sam are back to "false,false false,false".
- Other checks: SUPABASE UNCHANGED; the private-details, source, UI-words and service-role greps, the admin-calls grep and the style self-check give exactly their expected output; LOOP AND CONFIG UNCHANGED; task.md has only its ticks; no unlisted files.

What I tried to break:
- REST, as anonymous, Pat and Sam, all ten gear.admin_* functions (list, report, create invite, add or rename type, revoke invite, set admin, set suspended). Anonymous gets 401 / 42501 (no usage on schema gear). Pat and Sam get 403 / 42501 "only an app admin can do this". No invite or type was created (counts unchanged at 2 and 33).
- As the admin: removing the last admin gives 23514; suspending yourself gives 42501; renaming an unknown type key and adding a blank name give 22023. These match Global Constraints 9.
- The admin_users and admin_report result columns are counts, dates, flags, email and display name only; there is no item, kit or trip name column.
- Pat directly: no select on gear.invite (42501); gear.profile_setting returns only Pat's own row; inserting into forge.type is blocked by RLS; patching public.profile.is_admin is refused.
- In the browser, on the production build: anonymous at /admin and /admin/types goes to /sign-in. Pat at /admin, /admin/invites, /admin/types and /admin/users goes to /gear with zero admin_* RPC requests sent and no console errors. RequireAdmin sits inside RequireAuth, which shows a spinner until both the session and the account are known, so no admin page renders before isAdmin is known.

Diff review:
- Only the 14 listed files plus this task's ticks in ralphloop/task.md changed. Nothing under supabase/ changed (no migration, test or config), and there is no hand edit of database.types.ts (no new types were needed).
- No .env file, URL or key is committed, no catch is emptied and no console.error is overridden.
- Every UI element goes through src/components/ui/. The Figures component is added to Design.md and style-task.md as the plan says.

Worth a look when merging (not defects):
- RequireAuth keeps the account it last loaded until a reload finishes, so a just-demoted admin can see the admin pages' frame until their next page move. The server still refuses every call.
- There is no delete for gear types, which is by design (QC note).
- I never saw the activity log's text.

The database is left as I found it: 3 users, 2 invites, 33 types, and the seed's admin and suspended flags.
RATIFIED: Task 11

## Task 12, call 1
Step 1: extracted items.ts, gearFilter.ts, Pager.tsx, Design.md and style-task.md from the plan blocks with awk. Verified tsc -b, eslint src clean, app-check passes (56 page loads). Step 2 wires the filter into the address and the pager into the item page.

## Task 12, call 2
Step 2: extracted GearListPage.tsx and ItemFormPage.tsx from the plan blocks with awk. Verified tsc -b and eslint src clean, app-check passes (56 page loads, no console errors). Step 3 is the verify step.

## Task 12, call 3
Step 3: ran the whole Verify block. 7 MATCH, app check exit 0 (56 page loads), paging check 16 PASS 0 FAIL, gear check 12/0, CHECK items 0, and every grep gave its expected output. Step 4 is the commit.

## Task 12, call 4
Step 4: git commit had nothing to commit (clean tree). Confirmed with git log main..HEAD --stat that items.ts, gearFilter.ts, Pager.tsx, GearListPage.tsx, ItemFormPage.tsx, Design.md and style-task.md are in the checkpoint commits. Step treated as done.
TASK 12 COMPLETE

## Task 12, ratify
What I ran: every command in Step 3 of task-section.md, exactly as written, from the worktree root. All gave the expected result: "7 MATCH" (items.ts, gearFilter.ts, Pager.tsx, Design.md, style-task.md, GearListPage.tsx and ItemFormPage.tsx are byte-for-byte what the plan gives). The app check exited 0 with "CONSOLE CHECK PASSED: 56 page loads, no console errors". The paging check gave 16 PASS, no FAIL, exit 0. v1's gear check gave "exit 0 12 0". The other results were: 0 CHECK rows left, SUPABASE UNCHANGED, the private-details, source-URL and UI-words greps each exited 1, the style self-check printed nothing, LOOP AND CONFIG UNCHANGED, task.md shows only box ticks, and there are no unlisted files. The checks cleaned up after themselves: I confirmed 0 'CHECK %' items remain.

What I tried to break, using my own Playwright script against the production build (dist):
- Anonymous, /gear/14?type=food: redirected to /sign-in, and no pager renders.
- Sam (another household), opening Pat's item /gear/14?type=food: "Item not found", no pager, nothing leaked. loadItems and loadItem go through RLS as before. This task adds no new data access beyond `.order('id')`.
- Pat: /gear?archived=1 restores the checkbox from the address. Typing a search writes ?q=tent&archived=1 to the address, and the item link carries it ("1 of 1", both ends disabled). Cancel returns to /gear?q=tent&archived=1 with the search box restored. The nav Gear link clears the filter, and the state follows the address.
- A non-numeric id with a filter gives "Item not found", and its Back link keeps the filter. Hostile query values (type=<script>, q=&x=1) are re-encoded by URLSearchParams in the Back link, with no injection.
- No console errors in any of this.

Diff review: only the files on the task's Files line changed, plus the step ticks in ralphloop/task.md. database.types.ts is untouched. Nothing changed under supabase/ and there are no migrations. No .env is committed and there are no URLs or keys. The Pager is built from the existing Button and ButtonLink with gray tokens only: no arbitrary values and no hand-rolled button. Design.md gains a Pager entry. No tests were edited and no catch blocks were emptied.

For the person merging: the dev seed has no archived items, so the QC point "Show archived pages through archived ones too" was not exercised end to end. I checked it only by reading the code: pageOf uses the same filterItems as the list, and showArchived lets inactive items through. The working tree shows ralphloop/activity.md as modified (the worker's log). I did not read it or touch it.
RATIFIED: Task 12

## Task 13, call 1
Step 1: wrote README.md from the plan block (sed of the ~~~markdown block). Also ran the Step 2 Verify block as a dry run: all expectations met (1 MATCH, ForgeDB OK, pg_prove PASS, greps clean, app check 56 loads, 7 browser checks as expected, cleanup 5,4,1). Step 2 still to be ticked next call.

## Task 13, call 2
Step 2: ran the whole Verify block (extracted from task.md); every command gave its expected result (MATCH, ForgeDB OK, pg_prove PASS, greps clean, app check 56 loads, seven browser checks 0/12/12/18/20/20/16, cleanup 5,4,1). Ticked Step 2.
Step 3: README.md is in the checkpoint commit 0c5e69b (git log main..HEAD --stat); nothing further to commit. Ticked.
TASK 13 COMPLETE

## Task 13, ratify
What I ran: Task 13's Step 2 Verify block, taken straight from task-section.md and run as written from the worktree root, cleanup included. Every command gave its expected result:
- plan-match on README.md: "1 MATCH" (the README is byte for byte the plan's block).
- The ForgeDB v0.2.1 checksums: OK. Counts 15 and 17, so no ForgeDB file beyond v0.2.1.
- pg_prove on the full suite: Result: PASS.
- README greps: 3, 1, 1.
- SUPABASE UNCHANGED; LOOP AND CONFIG UNCHANGED.
- The private-details, public-schema, source URL/key, UI-words, style, whole-kit-tick and service-role greps print nothing.
- task.md changes are only the three step ticks; there are no unlisted files.
- ralphloop/app-check.sh exits 0 (lint, typecheck, build), ending "CONSOLE CHECK PASSED: 56 page loads, no console errors."
- The seven browser checks pulled from the plan on main (646 lines in all):
  - weight: exit 0, "WEIGHT CHECK PASSED: 17 cases"
  - gear: 12/0
  - kit: 12/0
  - trip: 18/0
  - setup: 20/0
  - admin: 20/0
  - paging: 16/0
- The final cleanup returned 5,4,1.
I also counted users, items, lists, list entries, invites and types, plus each user's admin and suspended flags, before and after. They are identical, so the database is back to the seed's state.

What I tried to break, through the REST API with each user's token:
- Sam reading Pat's trip (id 4) through gear.list_contents and gear.list_weight: both return [].
- Pat and anonymous calling admin_users, admin_report, admin_list_invites and admin_list_types: refused ("only an app admin can do this" for Pat, permission denied on schema gear for anon).
- Pat selecting from gear.invite: permission denied.
- Pat calling save_item on Sam's item 28: refused ("there is no item 28").
- Pat linking Sam's item into Pat's Base kit: refused by the one-household check.
- Pat renaming Sam's item, or changing Sam's weight unit: 0 rows changed. I checked afterwards that the item and the setting are unchanged.
- Pat setting their own is_suspended, or making themselves admin through public.profile: permission denied.
- redeem_invite for someone already set up returns without using an invite.
All of these held.

Diff review: the branch changes only README.md (it matches the plan) and the step ticks in ralphloop/task.md. Nothing changed under supabase/, in config.toml, in database.types.ts or in src/. No .env file is committed and no secrets were added. Nothing was added outside the task's scope. I did not read the worker's activity log. The working tree is as I found it; the only change is the pre-existing ralphloop/activity.md modification.

For the person merging: this task is documentation plus a regression pass. The QC walk-through on the review app (spec 2026-11-21, section 9) is still a human step.
RATIFIED: Task 13

## Task 14, call 1
Step 1: wrote src/lib/gearFilter.ts, src/components/ui/Table.tsx (SortTh) and docs/superpowers/Design.md from the plan's blocks (extracted with sed, byte-exact). Verified: tsc clean, ralphloop/app-check.sh passes (56 page loads, no console errors). Nothing uses SortTh yet (Step 2).

## Task 14, call 2
Step 2: wrote src/pages/gear/GearListPage.tsx from the plan block (extracted byte-exact). app-check.sh passes (56 page loads, no console errors).

## Task 14, call 3
Step 3: ran the whole Verify block (extracted from task.md). All expectations met: 4 MATCH, app check exit 0 (56 page loads), sort check 20 PASS, sort rules check 10 PASS, gear 12/0, paging 16/0, no CHECK rows left, SUPABASE UNCHANGED, all greps clean, LOOP AND CONFIG UNCHANGED, task.md ticks only, no unlisted files.

## Task 14, call 4
Step 4: Commit step. Checkpoint commits already hold src/lib/gearFilter.ts, src/components/ui/Table.tsx, docs/superpowers/Design.md and src/pages/gear/GearListPage.tsx (confirmed in `git log main..HEAD --stat`); `git commit` has nothing to commit. Ticked.
TASK 14 COMPLETE

## Task 14, ratify
What I ran: Task 14's Step 3 Verify block exactly as written (pulled from task-section.md), including the cleanup. Every line gave the expected result: "4 MATCH" (gearFilter.ts, Table.tsx, Design.md and GearListPage.tsx are byte for byte the plan's files); app check exit 0 with "CONSOLE CHECK PASSED: 56 page loads, no console errors."; sort check 20 PASS, 0 FAIL; sort rules check (Swedish locale) 10 PASS, 0 FAIL; gear-check exit 0 12 0; paging-check exit 0 16 0; 0 CHECK rows left; SUPABASE UNCHANGED; the private-details, public-schema, source, UI-words, style, service-role, loop/config, task.md-ticks and unlisted-files greps all clean.

What I tried to break (production build, my own Playwright script with serveSpa, which starts and stops its own server):
- As Pat, the sort survives "Show archived" (/gear?archived=1&sort=weight&desc=1) and typing in the search (q=a kept, still heaviest first).
- ?sort=bogus&desc=1 reads as Name descending, and only one header carries aria-sort. That is consistent with the spec: an unknown sort reads as name, and desc is a separate field.
- The headers are real buttons. Enter from the keyboard sorts (/gear?sort=weight).
- An item link and that item's "Back to gear" both carry ?sort=brand. ItemFormPage builds Previous/Next, the back link and its after-save and after-delete navigation from filterQuery(readFilter(...)), so every way back keeps the sort.
- Sam sees only their own 5 items, sorted. Anonymous users are sent to /sign-in. No console errors in any session.
- Over REST: Sam's token returns 5 items and an empty array for Pat's item id 1. The anon key gets "permission denied for schema forge". This task changes nothing in the database, so isolation is as it was on main.

Diff review: only the four listed files plus the four Step tick boxes in ralphloop/task.md. No supabase/, migration, config, database.types.ts or env change. No silenced errors, no test edits, no arbitrary Tailwind values or raw palette colours. The only new <button> is inside src/components/ui/Table.tsx (SortTh), and Design.md documents it. Nothing outside the spec. I did not see the activity log's text. The database is as I found it (the checks deleted their CHECK rows; my own attacks only read), and I changed no file in the repository.

For the person merging: the QC note says "1 of 27" for Tent, 2P under Weight descending. That is right without the check's planted item; the automated check expects 1 of 28 because it adds one.

RATIFIED: Task 14

## Task 15, call 1
Step 1: wrote the migration 20261127000100_add_gear_details.sql and tests 01200 (replaced), 01700 (replaced), 01900 (new), extracted byte-exact from the plan. Applied the migration twice with psql "$DATABASE_URL" (idempotent). All 27 test files pass (568 tests) with pg_prove. app-check.sh passes (56 page loads, no console errors).
Tip: pgTAP lives in the `extensions` schema, so run: PGOPTIONS="-c search_path=public,extensions" pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql (00000 helpers file first, as the glob does). Always pass "$DATABASE_URL" to psql (bare psql fails on user lookup).

## Task 15, call 2 — ended without completing a step (usage limit) at 2026-11-27 23:24 UTC

## Task 15, call 3
Step 2: re-extracted measure.ts, MeasureInput.tsx, Design.md, vocabulary.ts, ItemFormPage.tsx and AdminTypesPage.tsx byte-exact from the plan (previous call was interrupted, so redone cleanly). app-check.sh passes (56 page loads, no console errors).

## Task 15, call 4
Step 3: ran the whole Verify block (extracted from task.md). All expectations met: 10 MATCH, app check exit 0 (56 page loads), pg_prove PASS, Files=3 Tests=39, 395/395, admin_add_type:true:false:true, details check 28 PASS, gear 12/0, paging 16/0, sort 20/0, 0,0,0 left over, all greps clean, loop/config unchanged, task.md ticks only, no unlisted files.

## Task 15, call 5
Step 4: Commit step. Checkpoint commits already hold the migration, tests 01200/01700/01900, src files, Design.md and task.md (confirmed in `git log main..HEAD --stat`); nothing to commit. Ticked.
TASK 15 COMPLETE

## Task 15, ratify
What I ran: I pulled the whole Step 3 Verify block out of task-section.md and ran it unchanged from the worktree root. Every line gave its expected result:
- plan-match gave "10 MATCH" against the merge base 45be296, which is also main's tip.
- app-check exited 0 ("CONSOLE CHECK PASSED: 56 page loads, no console errors").
- The full pg_prove run gave Result: PASS; 01200 + 01700 + 01900 gave Files=3, Tests=39.
- Only 01200 and 01700 show as M under supabase/migrations and supabase/tests, with exactly 4 non-comment removed lines.
- type_trait count was 395 before the migration and 395 after re-applying it in a rolled-back transaction, so it is idempotent.
- admin_add_type:true:false:true.
- The details check gave 28 PASS and 0 FAIL. The re-run gear, paging and sort checks gave 12/0, 16/0 and 20/0.
- Leftovers gave 0,0,0. SEED TYPES AND WEIGHT UNCHANGED.
- The private-details, public, source, UI-words, style and service-role greps were all clean.
- LOOP AND CONFIG UNCHANGED; task.md changes are ticks only; no unlisted files.

What I tried to break, through REST with each user's token:
- admin_add_type: anon is refused (401, no schema access) and pat gets 42501.
- Pat cannot insert into or update forge.trait, trait_option, type_trait or type (42501). The condition options are still New, Good, Worn, Needs repair.
- Anon cannot read trait_option.
- Pat calling gear.save_item on Sam's Kayak paddle (id 30) gets 42501 "there is no item 30". A direct item_trait insert on Sam's item is refused by RLS, and reading Sam's item_trait returns [].
- condition "Broken" is refused with 23514, both through save_item and by a direct insert. expires_on on a tent through save_item gets 22023. A non-numeric length gets 22P02.
- The diff: ItemFormPage builds the manual link from new URL() and allows only the http:/https: protocols, with target="_blank" and rel="noopener noreferrer". The browser check covers javascript:, JavaScript:, data: and an address without a scheme.
- Scope: the diff touches only the 10 files the plan lists plus the ticks. All 10 match the plan byte for byte. No ForgeDB file or existing migration changed, nothing is in public, there is no hand edit of database.types.ts, no committed .env, and no silenced console error. The one empty `catch` returns null when URL parsing fails, and it is in the plan's own text.

One thing for the person merging (not caused by this task, so not a rejection): a signed-in person can still insert an item_trait row by hand on their own item for a trait its type doesn't offer. I checked this with expires_on on Pat's tent and, to confirm it predates this task, with the older trip_start trait. ForgeDB's item_trait policy doesn't check type_trait; only gear.save_item does (22023). The app always writes through save_item, so this is a ForgeDB-level gap to look at in its own task.

Cleanup: I deleted the two item_trait rows my direct-insert probes created, and the details-check counts are back to 0. Tent and paddle keep their original weight and brand values, no evil_*/check_* types are left, and the repository is unchanged (git status shows only the pre-existing activity.md mark; .env.local and dist/ are gitignored outputs of app-check).

RATIFIED: Task 15

## Task 16, call 1
Step 1: wrote migration 20261128000100_create_locations.sql and tests/02000_locations.test.sql verbatim from the plan. Applied the migration with psql (ok); ran 02000 in a transaction with pgtap created inside it: 38/38 ok, no not ok; 01000 conventions test 19/19 ok.

## Task 16, call 2
Step 2: extracted the 10 files (vocabulary.ts, locations.ts, items.ts, LocationsPage.tsx, App.tsx, Nav.tsx, ItemFormPage.tsx, GearListPage.tsx, Design.md, CONTEXT.md) byte-exact from the plan with awk (no python here). app-check.sh passes: 58 page loads, no console errors.

## Task 16, call 3
Step 3: ran the whole Verify block; every expectation met (12 MATCH, app check 58 loads, pg_prove PASS, 38 tests, locations check 28 PASS, details check 27/1 expected D59 failure, gear 12/0, paging 16/0, sort 20/0, 0,0,0, all greps clean).

## Task 16, call 4
Step 4: Commit step. Checkpoint commits already hold the migration, test 02000, src files, Design.md, CONTEXT.md and task.md (confirmed in git log main..HEAD --stat); nothing to commit. Ticked.
TASK 16 COMPLETE

## Task 16, call 5 — ended without completing a step (ratify: usage limit) at 2026-11-30 00:44 UTC

## Task 16, ratify
What I ran: Step 3 of task-section.md, every command in it as written, from the worktree root. All of them gave exactly the expected result:
- 12 MATCH: every file the plan gives in full matches it byte for byte.
- app check exit 0, "CONSOLE CHECK PASSED: 58 page loads, no console errors.", and 3 crawls reach /locations.
- pg_prove over every test: Result: PASS. 02000 alone: Files=1, Tests=38.
- No existing migration or test was changed.
- One location type. Both functions are security invoker, not executable by anon, executable by authenticated.
- The locations check: 28 PASS lines and no FAIL, exit 0.
- The details check: "exit 1 27 1", failing only the expected field-list case (D59).
- The gear, paging and sort checks: 12, 16 and 20 PASS, no FAIL.
- The cleanup count is 0,0,0, and the seed, weight and lists files are unchanged.
- The private-details, public-schema, source URL/key, UI-words, style, service-role, loop/config, task.md-ticks-only and unlisted-files greps all print only their expected lines.

What I tried to break: REST calls with each user's token, with ids guessed from the database.
- Anon calling gear.save_location: 42501.
- Sam renaming Pat's location, nesting a new location under it, or moving one of Sam's own under it: 22023, because RLS hides Pat's location. Pat moving his own location under Sam's: 22023.
- Sam saving Sam's own Day pack into Pat's location: 22023, nothing saved. Sam saving Pat's Rain jacket, with or without a location: 42501 from gear.save_item.
- Pat using his own kit as a location (item save, and renaming it through save_location): 22023.
- Sam reading locations sees only Sam's own. Sam deleting Pat's location: 0 rows. Sam inserting an item_collection row from Sam's item to Pat's location directly: 23514 (ForgeDB's same-household trigger). Admin can't see either household's test locations.

Code read:
- The kits and trips loaders filter by collection type, so a location can't show up as a kit or trip, and their weights are unaffected.
- /locations sits beside /trips in the same route group.
- countItemEntries counts only kit and trip links.
- Shares can't be created by users (collection_share has no insert policy), so there is no cross-household path through can_read_collection.

Diff review:
- No ForgeDB file and no existing migration or test is touched. Nothing is created in public, and supabase/config.toml is unchanged.
- In ralphloop/task.md, only this task's four step boxes are ticked.
- database.types.ts gains only the two generated function signatures.
- No .env file is committed, there are no URLs or keys in the source, and no catch was emptied or console call removed.

Cleanup: every test location I created (RATIFY …) was deleted. Rain jacket still has its 2 kit/trip links and its traits (weight=310, brand=Outdoor Research), Headlamp is active, and no location rows are left. I changed no repository file. git status shows only ralphloop/activity.md modified, which it already was before I started; I never read it, and I never saw the log's text.

For the person merging: nothing blocking. Same-named locations side by side are allowed by design (D64); the pickers show full paths so they can be told apart.
RATIFIED: Task 16

## Task 17, call 1
Step 1: created the item_event migration and its test file, copied verbatim from task.md. Applied the migration to the local database with psql. pg_prove (with PGOPTIONS search_path=public,extensions,tests) passes the new test and 01000 conventions. No app changes.

## Task 17, call 2
Step 2: wrote dates.ts, Textarea.tsx, events.ts, ItemHistory.tsx, ItemFormPage.tsx, Design.md and CONTEXT.md verbatim from task.md (extracted by line range); all 7 match the plan. app-check.sh passes (58 page loads, no console errors).

## Task 17, call 3
Step 3: ran every verify command (extracted to a script). All matched expectations: 9 MATCH, app check passed, pg_prove PASS, 25 tests, events check 17 PASS, earlier checks 12/16/20/28 and details 27 PASS + its one expected FAIL, event count 0, all greps clean.

## Task 17, call 4
Step 4: git commit says nothing to commit; the migration, test, src files, Design.md, CONTEXT.md and task.md all appear in git log main..HEAD --stat from the checkpoint commits. Step ticked.

TASK 17 COMPLETE

## Task 17, ratify
What I ran: every command in Task 17 Step 3, as written, from the worktree root.
- plan-match prints "9 MATCH". I also diffed all nine plan blocks against the files on disk with my own extractor: all identical.
- app-check.sh exits 0, and its last line is "CONSOLE CHECK PASSED: 58 page loads, no console errors."
- pg_prove on every test file prints "Result: PASS". The 02100 file prints "Files=1, Tests=25".
- The "existing migrations and tests untouched" check exits 1, as expected.
- events-check.mjs, extracted from the task section: 17 PASS lines, 0 FAIL, exit 0.
- The earlier checks, taken from the merge-base plan: gear 0/12/0, paging 0/16/0, sort 0/20/0, locations 0/28/0, details 1/27/1. Details fails only its expected field-list case.
- gear.item_event has 0 rows afterwards.
- The seed, items, locations and weight files are unchanged. The private-details, public-schema, source, UI-words, six style and service-role greps all give their expected lines. The loop and config files are unchanged. task.md changes only the four step boxes. No unlisted files changed.

What I tried to break, with the REST API and each seed user's token. Every write was cleaned up, and the table has 0 rows at the end.
- Pat: insert with created_by forged to Sam is refused (42501, column grant). Insert with an explicit id is refused (428C9, generated always). Insert with created_at is refused (42501). An on_conflict=id merge-duplicates upsert that re-points an event at Sam's item is refused. Logging on Sam's Kayak paddle is refused (RLS 42501). PATCHing item_id to move an event to Sam's paddle is refused (no update grant). PATCHing updated_at is refused.
- Sam, guessing Pat's event id: select by id, unfiltered select and a filter by item_id all return []. PATCH and DELETE affect 0 rows. Insert on Pat's tent is refused (RLS).
- Admin: sees no events (consistent with GC18: the admin never sees item details) and can't change or delete Pat's event.
- Anon: 401 "permission denied for schema gear" on both read and insert.
- In a rolled-back transaction: created_by defaults to the caller, and Sam's JWT sees 0 rows.
- Grants: column-level, as the plan gives them. No anon grant. The helper functions are ForgeDB's existing security definer helpers, unchanged. The task adds no new functions, so nothing can leak through a security invoker join.
- The pgTAP file covers the suspended and never-set-up write paths, and it passes.

Reading the diff: it touches only the Files line's files, the four step ticks in ralphloop/task.md, and the gate-generated database.types.ts. The new item_event block there matches the table. No ForgeDB file, existing migration or existing test was touched. Nothing is created in public; the only reference is the FK to public.profile, which the plan allows. No .env file is committed (.env.example predates the task). There is no URL or key in src, no silenced console error, and no out-of-scope feature.

For the person merging: updated_at only moves when an update happens in a later transaction, because the touch trigger is ForgeDB's and uses now(). Suspended people can still read events, as the plan's select policy intends. Neither is a defect. I did not see the worker's activity log.
RATIFIED: Task 17

## Task 18, call 1
Step 1: wrote the care_task migration and 02200 test verbatim from task.md (line ranges). Applied the migration with psql. pg_prove (-d "$DATABASE_URL", PGOPTIONS search_path=public,extensions,tests, with 00000 helpers file first in the same run) passes 01000, 02100 and 02200 (93 tests). Afterwards dropped pgtap and the tests schema again; care_task has 0 rows. No app changes.

## Task 18, call 2
Step 2: wrote care.ts, LogCareForm, ItemCare, ItemHistory, ItemFormPage, MaintenancePage (new dir), App, Nav, GearListPage, Design.md and CONTEXT.md verbatim from task.md (extracted by script). app-check.sh passes (60 page loads, no console errors).

## Task 18, call 3
Step 3: ran every verify command (extracted to a script). All matched: 13 MATCH, app check passed (60 page loads), pg_prove PASS, 02200 43 tests, /maintenance 3, care check 26 PASS, earlier checks 17/12/16/20/28 and details 27 + its one expected FAIL, 0,0 rows, all greps clean.

## Task 18, call 4
Step 4: git commit says nothing to commit; the migration, test, src files, Design.md, CONTEXT.md and task.md all appear in git log main..HEAD --stat from the checkpoint commits. Step ticked.

TASK 18 COMPLETE

## Task 18, ratify
What I ran: Task 18's Step 3 Verify block from task-section.md, run as written from the worktree root. Every line gave its expected result:
- 13 MATCH (plan-match on all 13 files).
- app check exit 0, "CONSOLE CHECK PASSED: 60 page loads, no console errors."; all three dev users' crawls reach /maintenance (3).
- pg_prove on the whole suite: Result: PASS. 02200 has Files=1, Tests=43.
- No existing migration or test was touched.
- care check: 26 PASS, exit 0.
- events, gear, paging, sort and locations checks pass 17, 12, 16, 20 and 28. The details check fails only its one known field-list case (D59).
- Afterwards gear.care_task and gear.item_event counts are 0,0, and the seed, items, locations, events and weight are unchanged.
- The private-details, public, source, UI-words, style, service-role, loop/config, task.md-ticks and unlisted-files greps all print only their expected line.

What I tried to break (in psql with tests.authenticate_as, inside transactions I rolled back, and over REST with the real pat and sam tokens; I left nothing behind and the counts are still 0,0):
- Sam, in another household: reading Pat's care_task, care_due and item_event (sees nothing); adding a task to Pat's household (42501); adding a task for Pat's item (23514); logging Pat's type task on Sam's own gear, or Sam's task on Pat's item (23514); updating or deleting Pat's tasks and events (0 rows).
- Pat, through the column grants: updating care_task item_id, type_id, household_id or starts_on; inserting with created_by; updating item_event.care_task_id. All refused, "permission denied".
- Pat, against the trigger: an item task kept in a household the item isn't in; an item task logged on another item; a rain-gear type task logged on the tent; Pat's task logged on Sam's item. All refused with 23514.
- Anonymous: care_due and care_task are refused (42501).
- Sam's rain-gear default covers only Sam's rain shell (the view's household condition holds).
- /maintenance sits inside RequireAuth. Data access stays in src/lib/care.ts, with plain insert, update and delete calls and no upsert.

Break-tests (each applied to the schema inside a transaction, 02200 run in it, then rolled back):
- Event read widened back to can_read_item: test 41 fails.
- Event trigger firing on every update: tests 35 and 36 fail.
- Care task read policy set to true: tests 21, 40 and 42 fail.
- Household trigger on care_task dropped: test 25 fails.
So the tests check what they claim.

Diff review: only the files on the Files line changed, plus the four step ticks in ralphloop/task.md and the generated types. No ForgeDB file or earlier migration changed. Nothing was created in public. config.toml and ralphloop/ are untouched apart from the ticks. No .env file or keys are committed, no catch was emptied, and no test was edited. The UI uses the ui components and Design.md tokens. I did not see the activity log's text.

For the person merging (none of these is a defect against the plan):
(1) addCareTask relies on the household_id default, which is the caller's default household. Someone in two households who opens an item from their non-default household and adds a task "for this item" gets the database's 23514 message. A "for every <Type> item" task made there goes to their own household, so it never shows on that item. This is a limitation, not a hole; the security rules hold.
(2) As D76 notes, the due badge and the Maintenance page don't page past the API's row limit.
(3) The type foreign key is on delete restrict, so a type that any household's care task uses can't be deleted by the admin.
RATIFIED: Task 18

## Task 19, call 1
Step 1: wrote the logbook migration and supabase/tests/02300_logbook.test.sql verbatim from the plan. Applied the migration with psql. Ran the test in a rolled-back transaction (pgtap and the 00000 helpers loaded inside it, as in earlier tasks): 24/24 ok, nothing left behind. Gear and the view exist now in the local db.

## Task 19, call 2
Step 2: wrote src/lib/logbook.ts, src/pages/logbook/LogbookPage.tsx, App.tsx, Nav.tsx, Design.md and CONTEXT.md verbatim from the plan (extracted with awk; no python here). Ran bash ralphloop/app-check.sh: lint, typecheck, build pass; console check passed, 62 page loads, /logbook crawled for all three users.

## Task 19, call 3
Step 3: ran the whole Verify block (extracted from task.md into a script). Every line matched its expected result: 8 MATCH, app check exit 0 (62 page loads), pg_prove PASS, 02300 Files=1 Tests=24, /logbook crawled 3 times, logbook check 24 PASS, earlier checks 17/26/12/16/20/28 pass (details check only its one known failure), counts 0,0,0, and all greps clean.

## Task 19, call 4
Step 4: Commit step. git commit has nothing to commit; the migration, test, src files, Design.md and CONTEXT.md all appear in git log main..HEAD --stat from the checkpoint commits. Ticked.

TASK 19 COMPLETE

## Task 19, ratify
What I ran: Task 19's Step 3 Verify block, exactly as written in task-section.md (pulled out of the plan and run as one script from the worktree root). Every line gave its expected result:
- plan-match: "8 MATCH". The migration, the test, logbook.ts, LogbookPage.tsx, App.tsx, Nav.tsx, Design.md and CONTEXT.md are byte-identical to the plan on the merge base.
- app-check.sh exit 0 (lint, typecheck, build), with "CONSOLE CHECK PASSED: 62 page loads, no console errors". All three dev users' crawls reach /logbook (3).
- pg_prove on all tests: Result: PASS. 02300 alone: Files=1, Tests=24.
- Existing migrations and tests untouched (exit 1).
- logbook-check.mjs: 24 PASS, 0 FAIL, exit 0. It covers the CSV byte for byte, the 1,205-row batched export, the 500-row server cap, an empty batch, a slow server, Sam's isolation, and the filter kept in the address.
- Earlier browser checks: events 17/0, care 26/0, gear 12/0, paging 16/0, sort 20/0, locations 28/0. The details check gives 27/1 with exactly the one expected field-list failure (D59, D73).
- Database left at 0,0,0. Seed, item page, maintenance page and data access are unchanged.
- The private-details, public-schema, source, UI-words, style and service-role greps all come out clean.
- Loop and config unchanged. task.md changes only this task's step ticks. No unlisted files.

What I tried to break, through the REST API with each user's real token:
- Anonymous: gets 42501 on both the gear.logbook view and rpc/logbook_entries.
- Pat logged a probe event with a unique note. Pat sees it through the view and through the search. Sam and admin see nothing through the view, through a search for the note, or through a "%" search.
- "%" as a search returns [] for Pat too, so it is matched literally, not as a pattern.
- PATCHing the view as Pat, Sam or admin fails with 55000: the view has joins, so it isn't updatable, and only select is granted.

Catalog checks:
- The view's ACL is authenticated=r and service_role=r only, with security_invoker=true.
- The function is security invoker (prosecdef=f) with search_path='', and execute goes to authenticated and service_role only.
- forge.item_type has a unique partial index on (item_id) where is_primary, so the left join to the primary type can't duplicate entries.
- gear.item_event's read policy is household membership (D80), and the view inherits it.
- The /logbook route sits inside RequireAuth.

Diff review:
- No ForgeDB or existing migration or test edits, and nothing created in public.
- No config.toml or ralphloop changes beyond the step ticks.
- database.types.ts has additions only, consistent with gen types.
- No .env file, URL or key in the source. No silenced errors. No arbitrary Tailwind values or raw palette colours (per the style self-check greps).

Cleanup: my probe event (id 1280) was deleted. The database ends with 0 events, 0 care tasks and 0 CHECK or RATIFY items. The worktree is unchanged; I wrote files only under /tmp and /ratify-output.
I did not read or see the activity log.

Worth a look by the person merging: the QC items in the browser (the year headings, the CSV opening in a spreadsheet). The formula guard follows the plan: it checks only the first character (=, +, -, @, tab, CR, LF). That is by design, not a defect.
RATIFIED: Task 19

## Task 20, call 1
Step 1: Storage /storage/v1/version gave 200. Wrote the migration 20261212000200_create_item_photo.sql and test 02400_item_photo.test.sql, extracted byte for byte from the plan's blocks with the same awk the Verify step uses. Applied the migration with psql; pg_prove on all 32 files: PASS (753 tests); 02400 alone gives 55 tests. Note: pgTAP is only created by test 00000, so pg_prove on one file needs 00000 run first (or run them all together). The bucket item-photos exists, private.

## Task 20, call 2
Step 2: Wrote photos.ts, ItemPhotos.tsx, ItemFormPage.tsx, Design.md and CONTEXT.md, extracted byte for byte from the plan's blocks. Diffs against main are small and additive. bash ralphloop/app-check.sh passes (lint, typecheck, build, CONSOLE CHECK PASSED: 62 page loads). I have not browser-tested the upload flow itself; Step 3 covers that.

## Task 20, call 3
Step 3: ran the whole Verify block from the plan. Every result matched: 7 MATCH, app-check exit 0 (62 page loads, no console errors), pg_prove PASS (02400: 55 tests), race line as expected, photos check 30 PASS 0 FAIL, earlier checks 17/25+1/24/12/16/20/28/27+1 (the two expected failures only), database left at 0,0,0,0,0, all greps clean, loop/config unchanged.

## Task 20, call 4
Step 4: Commit step. git commit has nothing to commit; the migration, test, photos.ts, ItemPhotos.tsx, ItemFormPage.tsx, Design.md and CONTEXT.md all appear in git log main..HEAD --stat from the checkpoint commits. Ticked.

TASK 20 COMPLETE

## Task 20, ratify
What I ran: every command in Task 20's Step 3 Verify block, as written, from the worktree root (extracted from task-section.md and run in order, cleanup included). Every one gave its expected result:
- plan-match: 7 MATCH (migration, 02400 test, photos.ts, ItemPhotos.tsx, ItemFormPage.tsx, Design.md, CONTEXT.md).
- app-check.sh: exit 0, "CONSOLE CHECK PASSED: 62 page loads, no console errors."
- pg_prove on all tests: Result: PASS. 02400 alone: Files=1, Tests=55.
- Existing migrations and tests untouched (only two files added under supabase/: the migration and the test). The 21 ForgeDB files are not in the diff.
- Race command: "race: 2 photos, 1 main; 20 photos; 1 photos, 1 main; 2 photos, 1 main, the one made main; 2 photos, 1 main, the one made main; deadlocks 0". Exact.
- Photos browser check: 30 PASS, 0 FAIL, exit 0. This covers PNG to JPEG with clear parts white; the EXIF orientation-6 JPEG stored 683x2048, red above blue, with no APP1; captions; make main; delete; the 20 limit; isolation for Sam and anon; and the item kept when Storage fails or silently keeps the files.
- Earlier checks: events 0/17/0, care 1/25/1 (only the expected "Care comes before History" failure: the headings are now Care|Photos|History, D104), logbook 0/24/0, gear 0/12/0, paging 0/16/0, sort 0/20/0, locations 0/28/0, details 1/27/1 (only its expected field-list failure).
- Leftovers 0,0,0,0,0. Seed/History/Care/Logbook/data access unchanged. The private-details, public, source, UI-words, style and service-role greps were all clean. Loop and config unchanged, task.md ticks only, no unlisted files.

What I tried to break, through the real REST and Storage APIs with each user's token (pat, sam, admin, which is another household, and anon), on a scratch item in Pat's household:
- Storage as Pat:
  - an upsert overwrite of an existing file: refused (no update policy);
  - a PNG content type: 415;
  - ".JPG", a leading-zero household id, a path in Sam's household, and Sam's household paired with Pat's item: all 403.
- Storage as Sam, admin and anon: authenticated GET, sign, sign many, list (item prefix and root), info, public URL (bucket not public), upload, upsert, move, copy and delete were all refused or empty. The file was still there after each delete attempt.
- Rows as Pat: inserting is_main or created_by is refused by the column grants. A row for item 2 using item 1's path, and a row for Sam's item, are both refused by RLS. Changing item_id or created_at is refused by the grants. Unsetting the main photo gives 23514.
- Rows as Sam and admin:
  - select all and select by id return [];
  - insert gives 42501;
  - PATCH and DELETE change nothing (the row was checked intact);
  - rpc make_item_photo_main gives 42501, and delete_item_photo is a no-op;
  - is_photo_path_mine returns false.
- Rows as anon: everything 401 (no usage on gear).
- is_photo_path_mine with an oversized id or a trailing newline returns false, not an error.
- All photo functions are security invoker (pg_proc), and the bucket is private, 5 MB, image/jpeg only.
- Cleanup: Pat removed the file through the API and I deleted my scratch items. Final counts are 0 rows, 0 files, 0 RATIFY or CHECK items.

Diff review (git diff main..HEAD, activity.md excluded; I did not see its text): only the seven planned files, the four step ticks in ralphloop/task.md, and the generated database.types.ts, which looks gate-generated. No public-schema objects, no config.toml change, no .env, no URLs or keys, no silenced errors, no edits to existing tests, and no style-rule violations (the raw file <input> is in the plan's given file, which matches byte for byte).

For the person merging, a minor note, not a defect: any authenticated user can call gear.lock_item_photos(any item id) through RPC. Through PostgREST the lock lasts only that one short transaction, so the effect is negligible, and it is how the plan designed the function. As the plan notes, signed URLs (an hour) are bearer links once issued.

RATIFIED: Task 20

## Task 21, call 1
- Step 1 done. Font packages checked (3, 3). Wrote src/index.css (tokens + the 112-utility @source inline proof), src/main.tsx (3 font imports), index.html (favicon link) and public/forge-outdoors-badge.svg, each copied from the plan's fenced blocks.
- Verified: vite build exit 0; utility proof "112 checked, 0 missing"; bash ralphloop/app-check.sh passed (62 page loads, no console errors).
- Note for Step 2: index.css must lose the @source inline list (the plan gives the file again).

## Task 21, call 2
- Step 2 done. Extracted the 17 fenced files from the plan (index.css without the utility list, 14 ui components/styles, Design.md, style-task.md) verbatim with a node script (no python here).
- Verified: all style-task self-check greps print nothing; bash ralphloop/app-check.sh passed (62 page loads, no console errors).

## Task 21, call 3
- Step 3 done. Ran the whole Verify block (extracted to a script). Every result matched: 20 MATCH, app check passed (62 page loads), pg_prove Files=32 Tests=753 PASS, unchanged-files check, style self-check clean and self-test caught all 8 lines, no @source left, browser checks 12/12/18/20/16/20/28/27+1/17/25+1/24/30 (only the two expected failures), leftovers 0,0,0,0,0,0,0, all greps clean, loop/config unchanged, ticks only, no unlisted files.

## Task 21, call 4
- Step 4 done. Checkpoint commits already hold every file (index.css, main.tsx, index.html, badge svg, ui components, Design.md, style-task.md); git status clean, so nothing to commit.

TASK 21 COMPLETE

## Task 21, ratify
What I ran (Task 21 Step 3 Verify, every line, from the worktree root):
- plan-match on all 20 files: "20 MATCH".
- bash ralphloop/app-check.sh: exit 0, "CONSOLE CHECK PASSED: 62 page loads, no console errors."
- pg_prove: "Files=32, Tests=753", "Result: PASS".
- Database, data access and packages unchanged against the merge base (supabase/, forge/, src/lib/, src/auth/, App.tsx, package.json, package-lock.json, CONTEXT.md, README.md).
- The eight style greps print nothing. I ran the planted-violation self-test on a copy of src/ in /tmp, so nothing was written into the repo: each of the 8 greps caught its own line (lines 1 to 8). The @source list is gone (0, exit 1).
- The 12 earlier browser checks, taken from the plan at the merge base with the two D118 swaps: gear 12/0, kit 12/0, trip 18/0, setup 20/0, paging 16/0, sort 20/0, locations 28/0, details 27/1 (the expected D104 failure), events 17/0, care 25/1 (the expected D104 failure), logbook 24/0, photos 30/0. The leftover count afterwards was 0,0,0,0,0,0,0, and the CHECK invites and accounts were deleted before and after.
- The private-details, public-schema, source, UI-words and service-role greps all gave their expected lines. Loop and config are unchanged. task.md changes only this task's step ticks. No file outside the Files list changed.

What I tried to break:
- Tailwind dropping a recipe without a word: I pulled every class out of src/components/ui/*.ts(x) and looked for its rule in the built CSS. All 170 tokens are present (the only "misses" were non-class strings such as "label:").
- Fonts from somewhere else: I signed in as pat in my own Playwright run at 1440 and 390. Every request went to the app's own server or the local Supabase API, with no Google host. The loaded fonts are Archivo Variable and Alfa Slab One from /assets. The body is paper (#f3e9d2) in Archivo, the h1 is Alfa Slab One in rust, and the table head is ink. dist/assets CSS has no outside url(). The favicon is in dist and linked from index.html.
- The appearance-none Checkbox (D112): on trip 4 the element at the box's centre is the real input, not the SVG. The box is 20px with a 32px label hit area. Ticked rows draw rust (accent-600) and unticked rows draw card. Rows are 44px or taller at 390 and about 32 to 36px at 1440. The kit and trip checks tick, untick, add and remove through it and pass.
- Contrast: I computed every text pairing the restyled components use. The ones not in the spec's table are all above 4.5: gray-600 on sand 6.57, on paper 7.41 and on card 8.16 (group count, Figures label, dialog body), and ink on sand 11.2 (chip and secondary hover). The others are in the table and match it: cream on rust 4.93, Alert tones 5.03 to 6.94, teal-deep on card, warning-700 on card.
- Security: there is no database, src/lib, src/auth or route change, so this task adds nothing new to attack. The full pgTAP suite still passes against the shared database.
- Scope in diff.patch: only the listed files plus the step ticks. No ForgeDB or migration file, no generated types, no .env, no silenced error, no test edits, no arbitrary values or raw palette colours.

For the person merging (none of this is a Task 21 defect; all of it is Task 22's planned scope):
- At 390px the signed-in pages scroll sideways (scrollWidth 564px) because the old Nav bar is too wide. main's build does the same (557px). The Nav redesign is Task 22's.
- Until Task 22 lands, the "via kit" links in the kit and trip pages' group headers are accent-600 on the new sand header (4.31, below 4.5). The pages also still use bg-white list wrappers. The spec's "two kit links get darker" and the page restyle are in Task 22.
- Two Verify lines write into the repo for a moment: the style self-test file in src/ and the gitignored dist/ and .env.local. I ran the self-test on a /tmp copy. git status shows only the pre-existing ralphloop/activity.md modification.

I did not see the worker's activity log.
RATIFIED: Task 21

## Task 22, call 1
- Step 1 done. Extracted Nav, WeightSummary, RequireAuth, PublicLayout verbatim from the plan with a node script (/tmp/ext22.cjs, matches "Create `path` with exactly this content" + ~~~ block).
- Verified: bash ralphloop/app-check.sh passed (62 page loads, no console errors). Pages do not use `packed` until Step 2.

## Task 22, call 2
- Step 2 done. Extracted the 13 fenced files of Step 2 verbatim with a node script (/tmp/ext22b.cjs).
- Verified: bash ralphloop/app-check.sh passed (62 page loads, no console errors).

## Task 22, call 3
- Step 3 done. Ran the whole Verify block (extracted to /tmp/verify22.sh). Every result matched: 17 MATCH, app check passed (62 page loads), pg_prove Files=32 Tests=753 PASS, database/Task 21 files unchanged, name check clean, style self-check clean, utility proof 112/0 missing, look check 29 PASS, earlier checks 12/12/18/20/16/20/28/27+1/17/25+1/24/30 (only the two expected failures), leftovers 0,0,0,0,0,0,0, all greps clean, loop/config unchanged, ticks only, no unlisted files.

## Task 22, call 4
- Step 4 (Commit) done. The checkpoint commits already hold Nav, WeightSummary, RequireAuth, PublicLayout, the pages and index.html (confirmed in git log main..HEAD --stat); git add/commit had nothing new to commit, as expected. No unchecked steps remain in Task 22.

TASK 22 COMPLETE

## Task 22, ratify
I ran every command in Task 22's Step 3 (Verify) exactly as written, in three parts so each stayed inside the time limit, cleanup included. Every result matched what the plan expects:
- plan-match: "17 MATCH".
- app check exit 0: "CONSOLE CHECK PASSED: 62 page loads, no console errors."
- pg_prove: "Files=32, Tests=753" and "Result: PASS".
- These all printed what they should: DATABASE DATA ACCESS AND PACKAGES UNCHANGED, TASK 21 FILES UNCHANGED, name check exit 1, style self-check done, and "utility proof: 112 checked, 0 missing".
- The look check: 29 PASS, 0 FAIL, exit 0. Packed read 4 of 18, matching the group counts and gear.list_weight. The bar segments matched list_weight's shares. The panel sits beside the list at 1440 and above it at 390. Phone rows are 44px. The fonts are loaded from the app's own /assets with no request to Google. Boundary Waters was left as found.
- The earlier browser checks gave exactly the fourteen expected lines, including the one known FAIL each in the details and care checks.
- The leftover count was 0,0,0,0,0,0,0.
- The private-details, public, source, UI-words and service-role greps were all clean. LOOP AND CONFIG UNCHANGED printed, task.md shows only box ticks, and the unlisted-files check gave exit 1.

Diff review: the 17 files changed are exactly the ones on the Files line, plus this task's four step ticks in ralphloop/task.md. None of these were touched: supabase/, migrations, tests, the seed, src/lib, src/auth, routes, packages, config.toml, the generated types or the Task 21 files.
- The name changes are exactly the strings in spec section 6, and comments still say GearForge.
- The only inline styles are WeightSummary's two width styles. share() is only called when the total is above zero (totalG > 0, packed.total > 0), so it never divides by zero.
- The Sign out button is the plan-given hand-written Primary recipe in Nav.tsx (D123).
- Colour pairs I checked against the spec's contrast table: cream on rust and on rust-deep, ink on mustard, accent-700 links on sand, warning-700 on card, and gray-600 labels on card. gray-600 isn't listed in the table, but it is darker than gray-500, which is listed at 6.17 on card. All pass.
- No catch was emptied and no console.error was removed or overridden.

Attacks:
- Sam, with his own token over REST, got empty results for Pat's trip (id 4), its check rows and gear.list_weight on it.
- In the production build at 1024px (the lg boundary), Sam opening Pat's trip and kit URLs gets "Trip not found" / "Kit not found", with no console errors. The header bar never shows the person's name.
- The route guard is unchanged apart from the Nav props and the paused sentence.
- This task changes no database file, so the data-access attack surface is the same as on main.

For the person merging: the two database error messages that still say "GearForge" are a documented non-goal (spec section 2). I didn't see the activity log's text.
RATIFIED: Task 22

## Task 23, call 1
Step 1 done: wrote ids.ts, photos.ts, Nav.tsx, AccountForm.tsx, GearListPage.tsx and Design.md exactly from the plan blocks. bash ralphloop/app-check.sh passed (62 page loads, no console errors).


## Task 23, call 3
Step 2 (Verify) done: ran every command in the block; all matched expected output (6 MATCH, app check passed, pg_prove 753/PASS, phone check 11 PASS, browser checks with the two expected failures, all greps clean, leftovers 0,0,0,0,0,0,0).

## Task 23, call 4
- Step 3 (Commit) done. ids.ts, photos.ts, Nav.tsx, AccountForm.tsx, GearListPage.tsx and Design.md are all in git log main..HEAD --stat from the checkpoint commits; nothing new to commit. No unchecked steps remain in Task 23.

TASK 23 COMPLETE

## Task 23, ratify
What I ran: every command in Step 2 of task-section.md, exactly as written, including the psql cleanup before and after the reruns. Every result matched what the plan expects:
- plan_match: "6 MATCH". All six files the plan gives in full match it byte for byte (ids.ts, photos.ts, Nav.tsx, AccountForm.tsx, GearListPage.tsx, Design.md).
- app-check: exit 0, "CONSOLE CHECK PASSED: 62 page loads, no console errors."
- pg_prove: Files=32, Tests=753, Result: PASS. Database, routes and packages are unchanged. Utility proof: 2 checked, 0 missing.
- Phone check: 11 PASS, no FAIL, exit 0.
- The 13 earlier browser checks give main's counts exactly, including the one known FAIL each in details-check and care-check. The leftover-rows query gives 0,0,0,0,0,0,0.
- The private-details, public-schema, source URL/key, UI-words, name, service-role, style self-check, loop/config, task.md-ticks-only and unlisted-files checks all gave the expected output.

The diff (read in full): it adds src/lib/ids.ts and switches photos.ts from crypto.randomUUID to newUuid. Nav gets a ref and an effect that scrolls only the pill row, by changing its scrollLeft, after render and again when document.fonts.ready resolves. A stale flag stops it acting after unmount. AccountForm gets the D130 help text "Optional. Gear's admins see it next to your email." and uses errorMessage from lib/errors.ts, which does the same thing as the code it replaces. GearListPage shows the types as one Select (sm:hidden) below sm and as chips (hidden sm:flex) from sm up. A chosen type with no matching items stays a choice. Design.md gets the Chip and Nav notes.
Nothing else changed:
- no migration, test, seed, config.toml or ralphloop/ file;
- task.md has only the three step ticks;
- database.types.ts is not touched, and no .env file is committed;
- no catch is emptied and no console.error is silenced;
- no arbitrary Tailwind values and no raw palette colours.
No other crypto.randomUUID call is left in src/. The old help text was false: the spec says the name is no longer in the bar, and the admin pages do show display names.

What I tried to break, in the production build (dist):
- Admin at 320 px wide, going straight to /admin, /profile, /gear, /trips, /kits and /logbook: the current pill stays in view on each, including Admin, the last and widest-scrolled pill. The page never scrolls sideways (scrollWidth <= 320, scrollX 0).
- The same admin clicking between pills in the app (Admin, Gear, Profile, Kits): the current pill stays in view.
- A link with a type and a search (/gear?type=tent&q=zz) on a phone: the Select stays on Tent.
- A plain-http browser with no crypto.randomUUID (an init script removed it, and I confirmed it was undefined in the page): as Pat I added a photo to one of Pat's items through the UI. It saved with a version 4 UUID path (2/1/<v4>.jpg) and no console errors. I then deleted the row and the file. Afterwards gear.item_photo and the item-photos bucket both count 0, as they did before.
This task changes no database object, so there is no new surface for cross-household access. The unchanged suite of 753 pgTAP tests passes.
I didn't read the activity log, and none of its text showed up in anything I ran. The working tree shows only the pre-existing " M ralphloop/activity.md" (the empty read-only stand-in). I changed nothing in the repository.

For the person merging: on desktop, a ?type= link to a type the list doesn't contain now shows a chip with that raw key (for example "hovercraft"), so it can be cleared. This comes straight from the plan's file and works as the plan intends. Not a defect.
RATIFIED: Task 23

## Task 24, call 1
Step 1 done: extracted the two sql blocks from task.md into 20261215000100_create_library.sql and 20261215000200_load_library.sql. Applied both to the local db (the load twice: idempotent). Counts: 199 items, 16 templates, 285 entries, 17 members, 9 new types. Note: psql needs "psql $DATABASE_URL" (unquoted arg form) here; the -f form without the URL fails (no local user).

## Task 24, call 2
Step 2 done: extracted the 2 migrations and 4 test files from task.md (all match the plan byte for byte), applied both migrations to the local db. pg_prove: Files=35, Tests=920, PASS. app-check passed (62 page loads, no console errors).

## Task 24, call 3
Step 3 (Verify) done: ran every command as written. 8 MATCH; app-check passed (62 page loads); pg_prove Files=35, Tests=920 PASS; existing migrations/tests untouched; app/seed/docs unchanged; library counts 199,16,285,17; two-session check gave SAME KIT, f,t, THE SECOND WAITED, 1,1; the 14 browser checks gave the expected counts (the known FAIL each in details and care); leftover rows 0,0,0,0,0,0,0; all greps empty; loop/config unchanged; task.md ticks only; no unlisted files.

## Task 24, call 4
Step 4 (Commit): checkpoint commits already hold all 8 migration/test files (confirmed in git log main..HEAD --stat); nothing to commit. Ticked.

TASK 24 COMPLETE

## Task 24, ratify
What I ran: every command in Task 24's Step 3 Verify, as written in task-section.md, including its cleanup. Every one gave its expected line:
- plan-match: "8 MATCH", for all four migrations, the replaced 01000 and the new tests 02500 to 02700.
- app-check.sh: exit 0, "CONSOLE CHECK PASSED: 62 page loads, no console errors."
- pg_prove: "Files=35, Tests=920", "Result: PASS".
- Existing migrations and tests untouched (only 01000 changed, under the v1.9 exception). App, seed and docs unchanged.
- Library counts: 199,16,285,17.
- Two-session check: SAME KIT / done before: f,t / THE SECOND WAITED / kits and lamps: 1,1.
- The 14 browser checks re-run from the merge-base plan, with D140's swaps: all counts as expected, including the one known failure each in details-check and care-check, which main has too.
- Leftover-rows check: 0,0,0,0,0,0,0.
- All the greps (private details, public schema, source, UI words, name, service role, style), the loop and config check, ticks only in task.md, and no unlisted files.

The diff touches only the Files line's eight files, task.md's four Task 24 boxes and the generated database.types.ts, which looks generated (new gear tables and functions only). No ForgeDB file and no config file changed, nothing went into the public schema, and no existing test was weakened. I never saw the activity log's text.

What I tried to break, through REST with real tokens and in rolled-back SQL:
- Anonymous: reading the library or calling create_kits_from_templates is 401.
- Sam writing the library (insert, patch, delete on library_item, kit_template and kit_template_entry): 403.
- Sam inserting item_need or item_source on Pat's item 1: refused by row level security.
- Calling gear.clear_item_ticks through RPC, as Pat or Sam: not exposed.
- Sam's list_contents and list_weight on Pat's list: return empty.
- Sam's create_kits_from_templates naming Pat's item_id: 22023, nothing made.
- Inserting a kit_request directly, with a forged profile_id: no grant.
- As Pat, in a transaction rolled back:
  - Marking a ticked item as needed cleared its tick. A tick added again through set_item_checked isn't shown by list_contents.
  - list_weight leaves the needed item out of total, base, item_count and checked_count, and counts it in needed_count and needed_g (1, 1640).
  - Deleting the need cleared the API tick.
  - An item_source on an item with no weight gives the typical weight, with is_typical_weight true.
  - Sam sees none of Pat's item_source or kit_request rows.
Nothing got through. The database is back as I found it: no rows left in item_source, item_need or kit_request, and no CHECK or RATIFY kits.

For the person merging: the SQL is exactly the plan's. One design point, not a defect of this task: authenticated has a direct insert grant on gear.item_source, so through the API a person can set a source on their own item. The policy limits this to their own household. Global Constraints 17 says only the two functions write sources from the app; nothing in src/ does this yet.
RATIFIED: Task 24

## Task 25, call 1
Step 1 done: wrote src/lib/paged.ts, items.ts, weight.ts, lists.ts, gearFilter.ts by extracting the plan's code blocks verbatim. bash ralphloop/app-check.sh passed (lint, typecheck, build, 62 page loads, no console errors). Pages (Step 2) not yet using the new fields.

## Task 25, call 2
Step 2 done: extracted the plan's 10 code blocks verbatim (AddItemPanel, EntryBadges, WeightSummary, Kit/Trip detail and list pages, GearListPage, ItemFormPage, Design.md) with a node script (no python here). bash ralphloop/app-check.sh passed: lint, typecheck, build, 62 page loads, no console errors.

## Task 25, call 3
Step 3 done: ran the whole Verify block; every line matched expected (15 MATCH, app check, 35 files/920 tests, needs check, 14 earlier checks with the two known failures, greps clean).

## Task 25, call 4
Step 4 done: git commit had nothing to commit; all 14 files appear in git log main..HEAD --stat via checkpoint commits.

TASK 25 COMPLETE

## Task 25, ratify
What I ran: every command in Step 3 of task-section.md, exactly as written, from the worktree root. All results were as expected:
- plan_match: "15 MATCH". All 15 files the plan gives in full match it byte for byte.
- app-check.sh: exit 0. "CONSOLE CHECK PASSED: 62 page loads, no console errors."
- pg_prove: Files=35, Tests=920, Result: PASS. "DATABASE ROUTES AND PACKAGES UNCHANGED".
- needs-check.mjs, as Sam at 1440 and 390 on the production build: 32 PASS, 0 FAIL, exit 0, and "it left nothing behind (0,0,0,0)".
- The 14 earlier browser checks, rebuilt from the merge base with the swaps D140 lists: the counts match the plan exactly. That includes the two known failures, in the details check and the care check, which are the same as on main.
- Leftover counts: 0,0,0,0,0,0,0. These greps printed only their expected line: private details, public schema, source URLs and keys, UI words, name, service role, the style self-check. Also as expected: "LOOP AND CONFIG UNCHANGED", "task.md ticks only exit 1" and "unlisted files exit 1".

What I tried to break:
- Cross-household needs, in rolled-back transactions as Sam. Sam inserting gear.item_need for Pat's item 1 is refused by row-level security. A need on Pat's item is invisible to Sam, and Sam's DELETE of it removes nothing. Anonymous users get "permission denied for schema gear".
- Weight rule. itemWeight / hasTypicalWeight use the same rule as gear.list_contents: coalesce(own weight, library weight), and typical means no own weight but a library weight. library_item.weight_g is NOT NULL, so `source !== null` means a typical weight is there. The needs check also compares My gear's cells with list_contents on the same gear.
- Needed gear in Packed, Tick all and the totals: the trip page leaves needed rows out of Packed, the group counts and Tick all. A tick put on through the API is not counted (needs check).
- Paging: allRows reads in pages of 1,000 with a fixed order (name then id, item_id, item_id then collection_id). It stops on a short page.

Scope: the diff touches only the files on the task's Files line, the task.md step ticks and the generated types. There are no migrations, tests, config, ralphloop or package changes, and no silenced errors, arbitrary Tailwind values or hand-rolled buttons. I did not see the activity log's text.

For the person merging (not a defect in this task; this is the plan's own code): suppose a needed item from another household shows on a list someone can see through sharing, and they press "Got it" on it. RLS makes the DELETE match no rows and return no error. So the item form would briefly show the item as got until the page loads again, while the trip page simply reloads and still shows it as needed. The database stays correct.

State: the database is as I found it (no item_need, item_source, CHECK rows or kit_request rows). The working tree is unchanged apart from the pre-existing activity.md mark and the gitignored dist/ and .env.local.
RATIFIED: Task 25

## Task 26, call 1
Step 1 done: extracted the plan's 9 code blocks verbatim (library.ts, kitStart.ts, kitDraft.ts, startKits.ts, weight.ts, lists.ts, items.ts, errors.ts, WeightInput.tsx) with a node script. bash ralphloop/app-check.sh passed (62 page loads, no console errors).

## Task 26, call 2
Step 2 done: extracted the plan's 11 files verbatim (start components, StartKitsPage, App.tsx, RequireAuth, SetupPage) with a node script. app-check.sh passed (62 page loads, no console errors).

## Task 26, call 3
Step 3 done: extracted the plan's 8 files verbatim (LibrarySearch, RenameKitForm, ItemFormPage, GearListPage, KitDetailPage, KitListPage, NewKitPage, Design.md) with a node script. app-check.sh passed (64 page loads, no console errors).

## Task 26, call 4
Step 4 done: ran the whole Verify block as written (extracted to a script). 28 MATCH, app check 64 page loads, 35 files/920 tests PASS, utility proof 15/0, start check and all earlier checks matched (details and care show the same two known failures as main), needs-check 32/0, leftover counts 0,0,0,0,0,0,0, all greps and scope checks printed only their expected lines.

## Task 26, call 5
Step 5 done: git commit had nothing to commit; all 28 files appear in git log main..HEAD via checkpoint commits.

TASK 26 COMPLETE

## Task 26, ratify
What I ran: every command in Step 4 (Verify Task 26) myself, apart from the final git add/commit.
- plan-match: 28 MATCH. Every file this task gives is byte-identical to the plan at the merge base.
- app-check.sh: exit 0, "CONSOLE CHECK PASSED: 64 page loads, no console errors." Utility proof: 15 checked, 0 missing.
- pg_prove: Files=35, Tests=920, Result: PASS. Database, packages, src/auth, README and CONTEXT are unchanged against the merge base.
- start-check.mjs (production build, 1440 and 390 wide, two fresh invitees): 52 PASS, 0 FAIL, exit 0. It left nothing behind.
- The 15 earlier browser checks, re-run with the D140 swaps: all seventeen expected lines. That includes the two known failures in details-check and care-check, which also fail on main. The cleanup count was 0,0,0,0,0,0,0.
- Every grep gave its expected result: private details, public schema, source URLs and keys, UI words, name check, service role, the eight style greps. Loop and config are unchanged, task.md has ticks only, and there are no unlisted files. database.types.ts and supabase/ are untouched, and no .env file was committed.

What I tried to break, through REST with each user's token:
- sam renaming pat's kit (PATCH forge.collection id=1): 0 rows changed, and the name is unchanged.
- sam calling gear.create_kits_from_templates with pat's item_id 1: refused with 22023.
- anon reading gear.library_item: 42501. sam updating the library: 42501.
- sam reading gear.item_source and gear.item_need: none of pat's rows came back. sam inserting item_need for pat's item: refused by row level security.
- sam calling save_item_with_location with p_library_item on pat's existing item: 22023 ("only a new item takes a library item").
- A blank kit name is refused by forge.collection's check constraint, as well as by the form.

Code review: RequireAuth still renders nothing until the session and account are known, and /kits/start sits inside it. Sign-out clears the kit drafts. All data access stays in src/lib. Rename uses a plain update under row level security, not an upsert.

I made no repository changes. The database is as I found it: my attacks were all refused, and the checks cleaned up after themselves. I never saw the activity log's text.

For the person merging: robin@gearforge.test does not exist yet (Task 27 adds it), so it played no part here.
RATIFIED: Task 26

## Task 27, call 1
Step 1 done: wrote src/lib/lists.ts and NewTripPage.tsx from the plan; app-check.sh passed (64 page loads, no console errors).

## Task 27, call 2
Step 2 done: extracted supabase/seed.sql and README.md verbatim from the plan. Seed applied twice with psql without errors (Robin has 133 items, no duplicates on re-run). app-check.sh passed (89 page loads, no console errors, robin signs in and 25 pages load).

## Task 27, call 3
Step 3 done: ran the whole Verify block as written. 4 MATCH, app check 89 page loads, 35 files/920 tests PASS, seed counts identical before and after, utility proof 2/0, robin check 18 PASS, earlier checks all matched (details and care show the same two known failures as main), leftovers 6,14,0,0,0,0,0, all greps and scope checks printed only their expected lines.

## Task 27, call 4
Step 4 done: git commit had nothing to commit; all files (lists.ts, NewTripPage.tsx, seed.sql, README.md, task.md) appear in git log main..HEAD via checkpoint commits.

TASK 27 COMPLETE

## Task 27, ratify
What I ran: every command in Task 27's Step 3, exactly as written in task-section.md, including its cleanup. Every result matched what the plan expects:
- "4 MATCH": lists.ts, NewTripPage.tsx, seed.sql and README.md each match the plan's full text.
- app-check exit 0, with "CONSOLE CHECK PASSED: 89 page loads".
- pg_prove: Files=35, Tests=920, Result: PASS.
- Migrations, tests, routes, packages and docs are unchanged.
- I ran the seed a second time in place. The counts were 4,165,25,255,13,16,17,75,133,8,14,6,1,2 both before and after, so the second run changed nothing.
- utility proof: 2 checked, 0 missing.
- Robin check: 18 PASS lines and exit 0. This covers the kits from the address being ticked, small kits listed under their kit, the half-saved retry going on with the same trip, the trip waiting for its kits to load, the weights agreeing, needs, maintenance, logbook, Pat having no typical weights, and the admin's empty state.
- The regression of the 16 earlier browser checks: every count matches main's. The only failures are the two the plan expects, one in the details check and one in the care check.
- The leftover check gave 6,14,0,0,0,0,0. The private-details, public-schema, source URL/key, UI-words, name, service-role and style greps all came back clean.
- The loop files and config.toml are unchanged. ralphloop/task.md has only this task's step ticks. No files are changed outside the Files line.

What I tried to break:
- Isolation through REST with each user's token: Pat sees 27 items, Sam 5, Robin 133 and the admin 0. Anonymous calls are refused with "permission denied for schema forge".
- Sam linking Robin's kit (id 13) into Sam's own list with a guessed id, as the authenticated role: refused with "collection_member must link rows of one household". I rolled that transaction back.
- Sam reading gear.list_contents of Robin's kit: 0 rows.
- In the production build, anonymous /trips/new?kit=13 redirects to /sign-in.
- As Sam, /trips/new?kit=13&kit=16&kit=6 (two of Robin's kits and one of Sam's): only Sam's Day kit and Snack bag are listed, and only Day kit is ticked. The trip it created had only Day kit as a member, with no console errors. I deleted that trip afterwards; nothing was left behind, and the database counts are back to the values above.

Diff review: only the five expected files changed. No migration, ForgeDB file, test or config.toml was touched. src/lib/database.types.ts wasn't hand-edited. No .env file is committed. No catch blocks are emptied and no console errors are silenced. The new code uses the Checkbox, Button, Alert and Spinner from components/ui and only standard Tailwind token classes (pl-6, pl-12, pl-16, gray and accent). The README's Robin row agrees with the seed: 133 items and eight needed.

I didn't see the activity log's text; the working copy shows it modified only because that file is the empty read-only placeholder.

For the person merging: Robin's kits ride on Task 24's gear.create_kits_from_templates. Robin's dates are relative to the day the seed runs, so the overdue and due-soon amounts move with time by design.
RATIFIED: Task 27

## Task 28, call 1
Step 1 done: extracted the two migrations and four tests (02800, 02900, replaced 01000 and 01800) verbatim from the plan. Applied both migrations with psql; pg_prove on all tests: Files=37, Tests=1068, PASS.

## Task 28, call 2
Step 2 done: ran the whole Verify block; every result matched (6 MATCH, app check 89 page loads, Files=37 Tests=1068 PASS, race check 7 lines, 19 browser-check lines with the two known failures, leftovers 6,14,0,0,0,0,0, all greps clean).

## Task 28, call 3
Step 3 done: git commit had nothing to commit; both migrations and four tests appear in git log main..HEAD via checkpoint commits.

TASK 28 COMPLETE

## Task 28, ratify
What I ran: Step 2's whole Verify block from task-section.md, as written and including its cleanup. Every line gave exactly the expected result. All 6 files match the plan byte for byte (6 MATCH). app-check exited 0 and the console check passed (89 page loads). pg_prove gave Files=37, Tests=1068, Result: PASS. Existing migrations and tests are untouched, apart from the two replacements the plan allows (01000 and 01800). The app, seed and docs are unchanged. The library fingerprint is 199,16,285,17,4b53e22b...,8916c006... The two-session Start over check printed all seven expected lines, so Start over and ensure_profile() wait for each other in both orders. The 19 browser-check lines match main, including the one known failure each in details-check and care-check. The leftovers count was 6,14,0,0,0,0,0. The private-details, public-schema, source, UI-words, name, service-role and style greps were all clean. Loop and config are unchanged, task.md has only this task's ticks, and no unlisted files changed.

What I tried to break, through the REST API with real tokens:
- anon calling any admin function: refused ("permission denied for schema gear").
- pat and sam calling admin_list_library_items, admin_set_library_item_active, admin_add_kit_entry, admin_check_start_over and admin_start_over: all refused with 42501 "only an app admin can do this".
- admin writing the library tables directly: POST and PATCH on library_item get "permission denied", and DELETE on kit_template_entry doesn't work either.

In SQL transactions that I rolled back:
- A paused admin is refused by list, move and start over.
- The admin pointing their default household at another household is refused by RLS on forge.profile_setting.
- Admin Start over deleted only household 1. Every other household's item and membership counts stayed the same. It left the admin's default null and removed their gear.profile_setting row.
- The name and key rules hold: " TENT 2P " clashes on key, "zed  item " clashes after "Zed Item", a duplicate kit entry is refused, and a retired item can't go into a kit.
- A direct insert of " 2-PERSON tent " is refused by the unique index library_item_name_lower_key.
- I removed an entry and then moved others up and down across the gap; the order stayed whole and correct.

Everything I tried was rolled back. Afterwards the database had 4 households, no leftover test rows and no paused profiles.

Diff review: only the files the plan lists changed, plus the generated database.types.ts (the functions were added and nothing else) and this task's step ticks in task.md. There are no public-schema objects, no config or loop changes and no secrets. I never saw the activity log's text.

Nothing for the merger to look at beyond the plan's own QC (the app should look the same as before).
RATIFIED: Task 28

## Task 29, call 1
Step 1 done: extracted libraryAdmin.ts (new) and library.ts (replaced) verbatim from the plan blocks. tsc, eslint and app-check (89 page loads, no console errors) pass.

## Task 29, call 2
Step 2 done: extracted KitForm, AdminLibraryPage, AdminKitsPage, AdminKitPage, App.tsx and AdminPage.tsx verbatim from the plan. app-check passes (98 page loads, no console errors, new admin routes crawled).

## Task 29, call 3
Step 3 done: ran the whole Verify block; every result matched (8 MATCH, app check 98 page loads, Files=37 Tests=1068 PASS, library admin check 43 PASS, 19 browser-check lines with the two known failures, leftovers 6,14,0,0,0,0,0, all greps clean).

## Task 29, call 4
Step 4 done: git commit had nothing to commit; all eight source files appear in git log main..HEAD via checkpoint commits.

TASK 29 COMPLETE

## Task 29, ratify
What I ran: every Step 3 Verify command from task-section.md, word for word. The browser checks were pulled byte for byte from the plan at the merge base, b3fab59, which is also main's tip.
- plan-match gave "8 MATCH". All eight files are exactly as the plan gives them.
- app-check.sh exited 0 with "CONSOLE CHECK PASSED: 98 page loads, no console errors."
- pg_prove gave Files=37, Tests=1068, Result: PASS.
- These checks printed their expected lines: DATABASE PACKAGES AND DOCS UNCHANGED; utility proof 2 checked, 0 missing; LOOP AND CONFIG UNCHANGED; task.md ticks only exit 1; unlisted files exit 1.
- All the greps gave their expected lines: private details, public schema, source URL/key, UI words, name check, service role, and the eight-grep style self-check.
- The library admin check gave 43 PASS lines, no FAIL, and exited 0. Its "everything the check added is gone" line read 199,16,285,17,165,133,0,0 vs the same.
- The 17 earlier browser checks all gave exactly the expected lines. That includes the two failures the plan expects, one in details-check and one in care-check, both as on main. start-check gave 52/0 and robin-check 18/0. The leftovers query gave 6,14,0,0,0,0,0.

Diff review: the diff touches only the eight listed files plus this task's four step boxes in ralphloop/task.md. There is no database, config, test, package, doc or generated-types change, no .env file, no URL or key, no arbitrary Tailwind value and no raw button. I saw nothing of activity.md: it is empty here, and I excluded it from every git command.

What I tried to break:
- REST as pat, sam and anon: all eleven-family library admin functions I tried (list, add/update/retire an item, add/retire a kit, remove/move an entry). Pat and sam got 42501 "only an app admin can do this". Anon got 401 "permission denied for schema gear".
- Direct INSERT/PATCH/DELETE on library_item, kit_template, kit_template_entry and kit_template_member, as pat and as the admin. All refused with 403/42501, and the DB was unchanged afterwards.
- A Playwright probe of the production build as anonymous, pat and sam on /admin/kits/backpacking, /admin/library and /admin/kits. They were redirected to /sign-in or /gear, no admin content flashed before the redirect, and there were no console errors.
- As admin: an unknown kit key shows "Kit not found" with no error. A duplicate kit name ("backpacking KIT ", different case and a trailing space) was refused with a readable message and no row was added. The only console line was the browser's own 409 log for that refused request, which is how every refused API call shows up; nothing is silenced.
- I read isKitOffered (admin side) against isOffered and loadLibrary (wizard side): they apply the same rule. The library admin check also exercises the cases Review Focus 30 names: an empty kit, a kit whose only gear is retired, and a kit whose only small kit is retired or holds only retired gear are not offered; a kit whose only content is an active small kit with gear is. kitStart.ts already drops a saved pick that is no longer offered.

Database: left as I found it. The counts above match before and after, and my probes were refused or read-only.

For the person merging:
- loadAdminKits reads kit_template and kit_template_member without paging, and the library list is one RPC. That is fine at 16 kits and 199 items, but it would hit PostgREST's row cap if either ever grew past 1000. This is how the plan wrote it, not a defect now.
- I did not re-run the setup-again or start-over checks; they belong to Task 30.
RATIFIED: Task 29

## Task 30, call 1
Step 1 done: extracted startOver.ts, StartOverCard.tsx, SetupAgainPage.tsx, ProfilePage.tsx and App.tsx verbatim from the plan (no python here; used node). app-check passes (99 page loads, no console errors, /setup/again crawled).

## Task 30, call 2
Step 2 done: wrote README.md, CONTEXT.md and docs/superpowers/Design.md verbatim from the plan (sed over the ~~~ blocks). Docs only; diffs are small and as expected.

## Task 30, call 3
Step 3 done: ran the whole Verify block; every result matched (8 MATCH, app check 99 page loads, Files=37 Tests=1068 PASS, setup-again check 20 PASS, 18 browser-check lines with the two known failures, library-admin 43 PASS, leftovers 6,14,0,0,0,0,0, all greps clean).

## Task 30, call 4
Step 4 done: nothing to commit; all eight source files appear in git log main..HEAD via checkpoint commits.

TASK 30 COMPLETE

## Task 30, ratify
What I ran: every command in Task 30's Step 3 Verify, as written, from the worktree root.
- plan-match: all 8 files MATCH (startOver.ts, StartOverCard.tsx, SetupAgainPage.tsx, ProfilePage.tsx, App.tsx, README.md, CONTEXT.md, Design.md), compared with the plan at the merge base (c93c58b, which is also main's tip).
- app-check.sh: exit 0, "CONSOLE CHECK PASSED: 99 page loads, no console errors."
- pg_prove: Files=37, Tests=1068, Result: PASS.
- Database, admin pages and packages unchanged; loop files and config unchanged; task.md has only this task's four step ticks; no files outside the Files line (only the generated types are allowed, and they were not touched).
- setup-again-check.mjs, taken byte for byte from the plan at the merge base: 20 PASS, 0 FAIL, exit 0. Its "everything the check added is gone" counts matched before and after.
- The 18 earlier browser checks, with Task 27's swaps: every line matched its expectation exactly, including the two failures the plan expects (details-check 27/1 and care-check 25/1, as on main). library-admin-check gave 43/0 and start-check 52/0. The leftover query afterwards gave 6,14,0,0,0,0,0, as expected.
- Private-details, public-schema, source URL/key, UI-words, name, service-role and the eight style greps all gave exactly their expected lines.

What I tried to break:
- The start-over functions as pat, sam and anon, through REST with real tokens and in psql with the role set inside rolled-back transactions. Pat and sam get 403/42501 "only an app admin can do this" from both admin_check_start_over and admin_start_over. Anon gets 401 "permission denied for schema gear".
- As the seed admin, admin_check_start_over returns only the admin's own household (1). Trying to point the admin's default household at pat's (2) is refused by row level security on forge.profile_setting, so the household that takes no argument can't be steered. The admin sees none of the other households' items, photo rows or Storage objects.
- Sam listing pat's Storage folder through the Storage API gets [] back.
- Route guards: /setup/again sits under the unchanged RequireAuth. It shows a spinner until the session and account are known, sends someone not set up to /setup, and a paused person sees only the paused page. The setup-again check confirms /setup still sends a set-up person away.
- Start over in the browser (from the plan's check, which I re-ran): it waits for START OVER typed exactly; a refused start over (shared household) leaves the planted photo file in Storage and says why; and a file without a row is removed too.

Reading the diff: 9 files, all on the Files line plus the task.md ticks. No migration, test, seed, config, ralphloop or generated-types change. No .env file, URL or key. No silenced errors. UI goes through ui/ components (Card, Button variant="danger", Input, ButtonLink, Alert). The UI never says "household". Nothing outside the spec. The worker's activity log never appeared in my view: the working-tree copy shows as modified only because it's the emptied read-only file, and I didn't touch it.

For the person merging: a known gap, which the plan names itself. If gear.admin_start_over() fails after the photo files are removed, the card says to start over again to finish; no check makes the function fail at that moment. Also, the setup-check run left three check-invite-* users and their households briefly. The plan's own cleanup line removed them, and the final leftover query shows none.

Database: I left it as I found it. My attacks were rolled back or were refused calls, and every check cleaned up after itself (counts match).
RATIFIED: Task 30
