# GearForge Implementation Plan (v1.17)
Tier: L — migrations with a shared table, a backfill, and two `security definer` functions.

> For the loop: `doloop.sh` makes one worker call per unchecked step, in order, inside Task N's own worktree, and opens one PR per task after the gate has passed after every ticked step and ratify has written `RATIFIED: Task N`. The gate is `supabase db reset` and `supabase test db`, the dev seed, `supabase gen types` into `src/lib/database.types.ts`, then `ralphloop/app-check.sh` (lint, typecheck, `vite build`, and a headless Chromium crawl of the build that fails on any console error).
> **v1.17, the eighteenth iteration (Tasks 39 and 40):** Tasks 1 to 38 are done and merged. Their plans and logs are archived, byte for byte, in `ralphloop/archive/` (`task-v1.10.md` for Tasks 1 to 30, then one file for each plan: `task-v1.11.md` for Task 31, `task-v1.12.md` for Task 32, `task-v1.13.md` for Task 33, `task-v1.14.md` for Task 34, `task-v1.15.md` for Tasks 35 and 36, `task-v1.16.md` for Tasks 37 and 38). Global Constraints and Review Focus 1 to 38 below are carried over, with constraints 4, 7 and 18 and focus 2 extended for this plan, so a "Task N" (N up to 38), a step, or a decision they cite means those files and their decisions files. `doloop.sh` runs one task at a time; **`chain.sh` must not run this plan**, because it merges by itself and both tasks' PRs have to wait. Decisions: `docs/superpowers/reviews/2026-12-30-v1.17-architect-decisions.md` (D210 on).
> Spec: `docs/superpowers/specs/2026-12-30-gearforge-app-record-design.md` (binding).

**Goal (v1.17):** Gear records who uses it, in the record all the apps on the project share, and an admin sees which apps each person uses and where they started.

## Global Constraints

1. **Read first.** Every SQL step: `forge/db-conventions.md` (with its GearForge additions) and the spec (v1.1 tasks: both specs). Every UI step: `docs/superpowers/style-task.md` and `docs/superpowers/Design.md`. All UI copy uses `CONTEXT.md`'s words: gear, item, type, kit, trip, list entry, quantity, worn, consumable, archived, ticked, tick all, base weight. The UI never says "household" or "collection" (the UI-words grep, rule 11).
2. **Write files exactly as given.** Every file in this plan is given in full, after a line "Create `<path>` with exactly this content". Create it with exactly that content; never add, drop or "improve" anything. If a previous call left a partial file, overwrite it. A later step may give a new full version of a file an earlier step wrote; the newer one wins. Each task's Verify runs the **plan-match check** on every file the task gives: it compares the file on disk with the last block this task gives for it **in the plan as it was on `main` where the task branched** (`git merge-base main HEAD`), so an edit to the worktree's own `task.md` can't make a changed file match. It prints `MATCH <path>` or `DIFFERS <path>`:
   ```bash
   plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; };
   ```
3. **No latitude, on any file.** If the gate or a Verify command fails: re-read the step and rewrite its files with exactly the plan's content (a transcription slip is the usual cause). If every file already prints `MATCH` and it still fails, append a line starting `BLOCKED:` to `ralphloop/activity.md` saying which step, which command and the error, and stop. Never fix a migration, the seed, a test, TypeScript, CSS or a config file differently from the plan, and never edit a file the plan doesn't give. A quiet fix ships unread in chain mode.
4. **Tests are never weakened.** Never edit, rename or delete an existing file in `supabase/tests/`, never lower a `plan(n)`, never change an expected value. A task's own new test files are written exactly as given, once. **The one exception (v1.1, decisions file D1 and D26):** Task 9 replaces four of GearForge's own tests with the full versions it gives: `01000_gear_conventions.test.sql` (test 9 names the only gear functions that may be `security definer`, and new tests 16 to 19 hold those to their checks and grants; 15 tests become 19), `01100_profile_setting.test.sql` (test 4 becomes "a person cannot insert their own setting", because setup now goes through `gear.redeem_invite`; the owner makes the fixture rows; still 19 tests, and tests 12 and 13 unchanged), and `01300_list_contents.test.sql` and `01400_save_item.test.sql` (one fixture statement each, which sets their two users up, because the gear functions now refuse anyone not set up; no assertion changes). Writing them is not a broken rule: don't log `BLOCKED:` for it, and ratify must not reject it, as long as plan-match prints `MATCH` for all four. No other existing test file may change, and these four never change again. **The v1.3 exception (decisions file, D46):** Task 15 replaces two more of GearForge's own tests with the full versions it gives, because each asserted that a type offers exactly the four standard fields: `01200_gear_vocabulary.test.sql` (test 4 now looks only at sort orders 1 to 4) and `01700_admin_types.test.sql` (test 3 expects the 11 fields a new type now gets). Each changes in that one assertion and its header comment, and keeps its `plan()` count (6 and 17). The same rules apply: plan-match must print `MATCH` for both, don't log `BLOCKED:` for writing them, ratify must not reject them, and no other existing test may change. **The v1.9 exception (decisions file, D126):** Task 24 replaces `01000_gear_conventions.test.sql` again, with the full version it gives, because it asserted that only the admin functions and `gear.redeem_invite` are `security definer`. Tests 9, 17 and 19 now leave out the one trigger function `gear.clear_item_ticks`, a new test 20 holds it to its own rule (it returns `trigger`, and no API role can call it), and the `plan()` count goes from 19 to 20. The sentence above that those four never change again stands for the other three. The same rules apply: plan-match must print `MATCH`, don't log `BLOCKED:` for writing it, ratify must not reject it, and no other existing test may change. **The v1.10 exception (decisions file, D145):** Task 28 replaces `01000_gear_conventions.test.sql` and `01800_admin_privacy.test.sql` again, with the full versions it gives, because both name every admin function. `01000` test 9's list gains the eleven library admin functions, `gear.admin_check_start_over` and `gear.admin_start_over`, which tests 16 to 19 then hold to the admin rules; `01800` tests 1 and 22 list all twenty-three admin functions and their result types (the library list returns library rows, which name nobody's gear). Each keeps its `plan()` count (20 and 26) and changes only those lists, their messages and a header note. The same rules apply: plan-match must print `MATCH` for both, don't log `BLOCKED:` for writing them, ratify must not reject them, and no other existing test may change. **v1.16 (D202):** Task 37 replaces `01000` and `01800` with the full versions it gives: `01000` names `admin_waiting_people` among the functions that may be `security definer` (20 tests, as before), and `01800` lists it, with its columns, and checks that a non-admin and `anon` are refused (26 tests become 28). The same rules apply: plan-match must print `MATCH` for both, don't log `BLOCKED:` for writing them, ratify must not reject them, and no other existing test may change. **v1.17 (D210):** Task 39 replaces `01000` and `01800` with the full versions it gives: `01000` names `admin_app_use` and `record_use` among the functions that may be `security definer`, and its test 1 allows ForgeDB's `profile_app` beside `profile` (20 tests, as before); `01800` lists `admin_app_use`, with its columns, and checks that a non-admin and `anon` are refused (28 tests become 30). The same rules apply: plan-match must print `MATCH` for both, don't log `BLOCKED:` for writing them, ratify must not reject them, and no other existing test may change.
5. **Migrations are applied by the gate, not by hand.** Workers have `psql` and `pg_prove` but no Supabase CLI and no Docker. To check a migration a step has just written, apply only that file inside a transaction that rolls back (`{ echo 'begin;'; cat <file>; echo 'rollback;'; } | psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -X -q`). After the gate, `$DATABASE_URL` holds this branch's migrations plus the seed; Verify steps read it and undo what they change.
6. **Order, and the generated types.** Inside a task: migrations first, then the tests that need them, because the gate runs `supabase test db` after every step. `src/lib/database.types.ts` is written by the gate (`supabase gen types typescript --local --schema public,forge,gear`) after every ticked step, and committed with the checkpoint: **never create or edit it.** Its types for a new table or function appear only after the gate has run on the step that creates it, so app code that uses them comes in a later step (this plan is ordered that way).
7. **ForgeDB files are never edited** (ADR 0002). Every migration named before `20261117000000` and the tests `00000` to `00700` come from ForgeDB v0.2.0 (tag `v0.2.0`, commit `331fe24`) and stay byte-identical to it; Task 4 Step 1 and Task 8's Verify check their sha256 values. GearForge's migrations start at `20261117000000` and its tests at `01000`. A task never edits a migration or test that an earlier task created: it only adds files (the `existing migrations and tests untouched` check). The v0.2.0 files are copied onto `main` by the planner after Task 3 merges and before Task 4 starts, never while a task is open. **v1.1:** `main` now has ForgeDB **v0.2.1** (tag `v0.2.1`, commit `e5b9203`: v0.2.0 plus `20261116000400_make_is_current_user_admin_use_is_app_admin.sql` and test `00800`), 32 files; Tasks 9 and 13 check their sha256 values (counts 15 and 17). v1.1 migrations start at `20261121000100`, its tests at `01500`. **v1.3:** its migration is `20261127000100`, its test `01900`. **v1.4:** its migration is `20261128000100`, its test `02000`. **v1.5:** Task 17's migration is `20261130000100` and test `02100`; Task 18's are `20261130000200` and `02200`. **v1.6:** Task 19's migration is `20261212000100` and its test `02300`. **v1.7:** Task 20's migration is `20261212000200` and its test `02400`. **v1.8:** no migration and no test (Tasks 21 and 22 are front end only). **v1.9:** Task 24's migrations are `20261215000100` to `20261215000400` and its tests `02500` to `02700`; Tasks 23 and 25 to 27 have none. **v1.10:** Task 28's migrations are `20261220000100` and `20261220000200` and its tests `02800` and `02900`; Tasks 29 and 30 have none. **v1.15:** Task 35's migration is `20261227000100` and its test `03100`; Task 36 has neither. **v1.16:** Task 37's migration is `20261229000100` and its new test `03300`; Task 38 has neither. **v1.17:** Task 39 adds ForgeDB **v0.3.0** (tag `v0.3.0`, commit `0000000`): its migration `20261230000100` and its test `00900`, byte for byte as tagged, 34 files in all. That migration is named later than GearForge's older ones (D214), so "every migration named before `20261117000000`" no longer covers all of ForgeDB's: it is ForgeDB's too, and never edited. GearForge's own are migration `20261230000200` and test `03400`. Task 40 has neither.
8. **Never touch** `supabase/config.toml` (the gate refuses a changed one), anything under `ralphloop/` except ticking boxes in `ralphloop/task.md` and appending to `ralphloop/activity.md`, `src/lib/database.types.ts`, any `.env` file, or any hosted Supabase project. Never call `mcp__claude_ai_Supabase__*` tools, `supabase link`, `db push` or `functions deploy`. **`npm install` runs exactly once, in Task 2 Step 1**, where it writes `package-lock.json`; after that, `package.json` changes only where a step gives it, and nobody adds a package. **v1.8:** the planner added the three Fontsource packages (`@fontsource-variable/archivo`, `@fontsource/alfa-slab-one`, `@fontsource/yellowtail`, 5.3.1, exact) to `package.json` and `package-lock.json` on `main`, with this plan (Task 1 Step 7, D111); the loop installs them with `npm ci` like every other package. Tasks 21 and 22 never touch either file, and Task 21 Step 1 blocks if they are missing.
9. **Errors the model raises:** access refused is `42501`; an integrity rule broken (a kit inside itself, a bad `weight_unit`, a quantity under 1) is `23514`; vocabulary in use is `23503`; a bad argument to a check-off function is `22023`. Tests assert these codes. The app shows a plain sentence for the cycle case (`23514` from "+ Kit") and the database's message otherwise. **v1.1:** an admin function called by anyone but an app admin, a suspended caller of a gear function, a caller who never finished setup, an invite that is missing, used or revoked, and an admin changing their own admin or suspended flag are all `42501`; removing the last admin, suspending an admin and making a suspended person an admin are `23514`; a bad argument to an admin function (an unknown person or type, a blank name) is `22023`; a type key already taken is `23505`. Setup shows the invite-only message for `42501`. **v1.6:** `gear.logbook_entries` only reads, and refuses no one `gear.item_event`'s read rule lets in: a suspended or never-set-up member reads their household's entries there as they can through `gear.item_event` (D91). **v1.7:** a 21st photo, and unsetting the main photo, are `23514`; adding a photo row or uploading a file outside the caller's household, at a path of the wrong shape, or as a suspended or never-set-up member is `42501` (from row level security, or a 4xx from the Storage API); their updates and deletes raise nothing and change no row (row level security hides the rows from them); such a member still reads the household's photos (D91). **v1.9:** anything wrong with what `gear.create_kits_from_templates` is given is `22023` (an unknown or retired library item, an `item_id` that isn't active gear of the caller's own household, an entry or a kit that names nothing, a quantity under 1), and an unknown library item given to `gear.save_item_with_location` is too; a suspended or never-set-up caller is `42501`, from the functions and from row level security on `gear.item_source` and `gear.item_need`. **v1.10:** a bad argument to a library admin function is `22023` (a blank or too long name, description or group, a name that doesn't start with a letter, a weight not above 0 g or above 1,000,000 g, a quantity outside 1 to 99, a true-or-false left empty, an unknown type, item or kit, a retired item put into a kit, an item taken out of a kit it isn't in), and a name or key already taken, or an item put into a kit that already holds it, is `23505`; `gear.admin_start_over` refuses with `22023` and a sentence when the caller has no household, isn't its owner, shares it, belongs to another household, or still has photo files in it that they could remove, and `gear.admin_check_start_over` refuses the same way for every reason but the files.
10. **Verification hygiene.** pgTAP files create their own users with `tests.create_user()` inside a transaction that rolls back, name their rows `TEST …`, look vocabulary up by key, and sort text with `collate "C"`; nothing a test creates survives it, and no test depends on seed rows. The browser checks in Verify are written to `/tmp/gf-checks/` (never into the repository), sign in as the seed's dev users, start and stop their own server (`ralphloop/serve-spa.mjs`), and undo every change they make; each ends with one `PASS`/`FAIL` line per case and exits 0 only if every case passes.
11. **Verify compares with the merge base, and every command line stands alone.** Every Verify compares the worktree with `git merge-base main HEAD` (where the task branched), never with `main`'s current tip, so a change landing on `main` mid-task breaks nothing. Each command line in a Verify block runs on its own (anything it needs, like `plan_match` or a token, is defined on that line); files written to `/tmp` by an earlier line are reused. Every Verify also checks that the task changed only the files its **Files** line lists, plus its own boxes in `ralphloop/task.md` (and nothing else in that file), `ralphloop/activity.md` and the generated types. **The greps:** each Verify repeats the ones that apply, word for word, and each must give exactly its `# expect:` line:
    ```bash
    grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
    for f in $(ls supabase/migrations/*.sql | awk -F/ '$NF >= "20261117"'); do sed 's/--.*$//' "$f" | tr '\n' ' ' | tr ';' '\n' | tr 'A-Z' 'a-z' | grep -E '(create|alter|drop)( or replace)?( materialized)? (table|view|function|procedure|type|domain|sequence|extension)( if (not )?exists)? public\.|\bon (table |function |sequence |all tables in schema |all functions in schema |all sequences in schema |schema )?public\b|\bschema public\b|comment on [a-z ]+ public\.' | sed "s|^|$f: |"; done; echo "public grep done"
# expect: only the line "public grep done"   (no GearForge migration statement, even one spread over several lines, creates, changes or grants anything in public; references to public.profile are fine)
    grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
    grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
    { grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\bshadow(?:-(?:sm|md|lg|xl|2xl|inner))?(?![-\w])' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/
  grep -rnE 'fonts\.(googleapis|gstatic)\.com' src/ index.html
  grep -rnF 'style={{' src/ --include='*.tsx' | grep -v '^src/components/ui/WeightSummary.tsx:'; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the eight greps from docs/superpowers/style-task.md print nothing)
    ```
    **v1.8:** the style self-check is the eight greps above, from Task 21's `style-task.md` (the shadow grep now allows only the two block shadows, ConfirmDialog included, and two greps are new: fonts from Google, and an inline style outside the weight panel). Tasks 1 to 20's Verify blocks keep the six greps they ran with; Tasks 21 and 22 run the eight.
12. **Worker-only steps.** A step whose title starts "Worker only:" checks the repository before the task's files exist (Task 4 Step 1). **Ratify skips those steps**: afterwards `ralphloop/activity.md` is hidden from ratify, so they can't be re-run. The checks that still hold afterwards are repeated in the task's Verify.
13. **The allowed dev-only passwords.** `forge/db-conventions.md` and spec section 2 forbid passwords in `supabase/`, `docs/` and the README. The one exception (Shawn, spec section 10): the local seed's three `.test` users and their dev-only passwords `gearforge-admin`, `gearforge-pat` and `gearforge-sam`, bcrypt-hashed with `extensions.crypt` in `supabase/seed.sql` (Task 3), listed in the README (Task 8) and used by the loop's console check and this plan's browser checks. They are written so the private-details grep stays clean (never `password =` or `password:`). Writing them is not a broken rule: don't log `BLOCKED:` for it, and ratify must not reject it. Any other password, key or secret is still forbidden. **v1.9:** Task 27 adds a fourth `.test` user to the seed and the README, `robin@gearforge.test`, with the dev-only password `gearforge-robin`, under the same exception. **v1.10:** Task 30's browser check makes a throwaway admin, `check-over@gearforge.test`, with the throwaway password `check-over-only`, written in this plan and `/tmp/gf-checks/` only, and deletes it before and after (D153). Nothing in `supabase/`, `docs/` or the README gains a password.
14. **Every command finishes on its own.** Wrap anything that could hang in `timeout`. Run nothing that listens or waits for input: no `vite` dev server, no `npm run dev`, no `tail -f`.
15. **Tick only your own step.** When you check off a step, change only that step's own line in `ralphloop/task.md`, in the current task's section. Every step line in this file is unique, so never use a replace-all edit or a `sed` that could match another line.
16. **The app's contract with the loop.** `package.json` has the scripts `lint`, `typecheck` and `build`. Vite reads `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` from `.env.local`, which `app-check.sh` and `review.sh` write and git ignores. The sign-in page is `/sign-in`, and supabase-js keeps its session in its default storage. The console check crawls `<a href>` links from `/`, signed out and as each dev user, and fails on any console error, so: navigation is always a link (`ButtonLink` or react-router's `Link`, never a button that calls `navigate()` to reach a page); sign-out is a Button labelled "Sign out" (v1.8: a `<button>` in `Nav.tsx` with the Primary recipe written out, for the cream focus ring on the rust bar, D123); reads by id use `.maybeSingle()` (`.single()` on no rows is an HTTP 406, which the browser logs as an error); and nothing selects `*` from `public.profile` (`is_admin` is hidden, so it is refused). **v1.1:** the admin pages are reached by links only (Nav's Admin link, for admins, then three ButtonLinks on `/admin`), so the admin's crawl reaches all four; Pat's and Sam's crawls never see `/admin`. **v1.10:** `/admin` has two more ButtonLinks, Library items and Ready-made kits, and Ready-made kits links to each kit's page, so the admin's crawl reaches them; Profile links to `/setup/again` for everyone.
17. **Where data access lives.** Every Supabase call is in `src/lib/*.ts` or `src/auth/*.ts`; pages and components call those functions. List entries, worn settings and trip dates are written with insert, update or delete, **never an upsert**: ForgeDB grants no update on key columns, and an API upsert updates every column it sends. Ticks go through `forge.set_item_checked`, one row at a time; nothing calls `forge.set_collection_checked` (spec section 7). An item is saved with one call to `gear.save_item` (Task 4), which writes its name, type and trait values in one transaction under the caller's row level security. **v1.1:** first-time setup is one call to `gear.redeem_invite` (never an insert into `gear.profile_setting`), and the admin pages call only the `gear.admin_*` functions, all from `src/lib/admin.ts`. **v1.4:** the gear form saves an item with one call to `gear.save_item_with_location` (Task 16), which calls `gear.save_item` and sets the item's one location in the same transaction; locations are added, renamed and moved with `gear.save_location`, and deleted directly, like kits; all from `src/lib/locations.ts` and `src/lib/items.ts`. **v1.5:** events and care tasks are written with plain inserts, updates and deletes on `gear.item_event` and `gear.care_task` (row level security decides), and what's due is read from `gear.care_due`; all from `src/lib/events.ts` and `src/lib/care.ts`. **v1.6:** the logbook is read only through `gear.logbook_entries`, with the kind filter, the order and the range applied to its result by one helper (`entriesQuery`) in `src/lib/logbook.ts`; nothing writes through it. **v1.7:** photos are added with plain inserts and captioned with plain updates on `gear.item_photo`, and made main or deleted through `gear.make_item_photo_main` and `gear.delete_item_photo`, which take the item's lock before any row (row level security and the triggers decide), and their files through `supabase.storage` (the bucket's policies decide); all from `src/lib/photos.ts`. A file is always uploaded before its row is added and removed before its row or its item is deleted. **v1.9:** kits from templates are made with one call to `gear.create_kits_from_templates`, from `src/lib/startKits.ts`; the library is read in `src/lib/library.ts`; an item's source is written only by that function and `gear.save_item_with_location`, never by the app itself; a need is a plain insert or delete on `gear.item_need`, from `src/lib/items.ts`. **v1.10:** the library admin pages write only through the `gear.admin_*` library functions, from `src/lib/libraryAdmin.ts`, which reads the items through `gear.admin_list_library_items` and the kits from the library's tables; the kit page's search uses `loadLibraryItems` (`library.ts`), as Add item does; Start over counts the household's gear, asks `gear.admin_check_start_over`, lists and removes the household's photo files through `supabase.storage`, then calls `gear.admin_start_over`, from `src/lib/startOver.ts`; Run setup again saves through `saveAccount`, as Profile does.
18. **v1.1: definer functions, and no service role.** A `gear` function may be `security definer` only if `01000` test 9 names it; each admin one starts with `forge_private.is_app_admin()` and then the suspended check, before anything else (`01000` tests 16 and 17), and `execute` goes to `authenticated` only. Nothing uses Supabase's service role: no `service_role` key and no `auth.admin` call anywhere in `src/` (the service-role grep in each v1.1 Verify). The admin sees counts, dates, flags, emails and display names, never an item, kit or trip name (`01800`). **v1.9:** one more function may be `security definer`, the trigger function `gear.clear_item_ticks` (D126): it takes no arguments, no API role may execute it, and `01000` names it apart from the others (test 20). **v1.10:** thirteen more admin functions, the eleven for the library, `gear.admin_check_start_over` and `gear.admin_start_over`, follow the same rules as the others and are listed in `01000` test 9 and `01800` tests 1 and 22. The library functions return library rows: product data an admin curates, which names nobody's gear, so the rule above (never an item, kit or trip name) still holds for people's gear. Start over and its check take no argument: the household comes only from the caller's own default. **v1.15:** `gear.account_photo_files` is the first `gear` function made for the service role: `execute` goes to `service_role` only, and it is `security invoker`, so `01000` doesn't change. Only the two Edge Functions in Campsites' repo call it. Nothing in `src/` does, and the service-role grep still holds. **v1.16:** `gear.admin_waiting_people` joins the admin functions, with the same two checks first and the same grants. In `01800` its two refusals move the later tests by two: what was test 22 (the columns) is now 24, here and in Review Focus 13 and 16, and tests 23 to 25 are now 25 to 27. **v1.17:** `gear.admin_app_use` joins the admin functions, with the same two checks first and the same grants. `gear.record_use` is the second function, after `gear.redeem_invite`, that any signed-in person may run as its owner: it starts by refusing a caller who isn't signed in (`01000` test 17) and takes no arguments. In `01800` the two new refusals move the later tests by two again: the columns are now test 26, and tests 25 to 27 are now 27 to 29.

## Review Focus

1. **One person reading or changing another's unit setting (Task 3):** `gear.profile_setting` read, insert and update, with a guessed `profile_id`, through the API and the REST endpoint. RLS allows your own row only, and there is no delete. `01100_profile_setting.test.sql` tests 12 and 13 fail if the read policy becomes `using (true)` (break-tested: exactly those two), which is what ratify's proof run plants; tests 9 (a row for someone else), 11 (delete), 15 (an update with no `where`, which reaches every row the update policy allows) and 17 (`anon`) each fail when their rule is removed, and a table-wide update grant fails `01000` test 13 (each break-tested). Test 14 (an update aimed at Pat's row) needs test 15 beside it: with only the update policy widened, its `where` still sees only what the read policy shows. Task 3's Verify repeats the attack through REST with Pat's token.
2. **Nothing in `public` (Task 3, Task 4):** `01000_gear_conventions.test.sql` tests 1 to 3 list every table, view, sequence, non-extension function and type in `public` except ForgeDB's `profile` and its sign-up trigger function, and test 15 lists every policy in `public` (only ForgeDB's three on `profile`), so they judge every later migration; the public grep reads each migration statement by statement, so a `grant … on public.profile` split over two lines is caught too. A planted `public.gear_note` table fails test 1, a planted function test 2, a planted policy test 15, and a two-line grant the grep (each break-tested). **v1.17:** test 1 also allows ForgeDB's `public.profile_app`. GearForge's own migration only inserts into it, once, and the public grep leaves out ForgeDB's file by name and nothing else.
3. **The list functions leaking rows (Task 4):** `gear.list_contents` and `gear.list_weight` are `security invoker`, so `forge.collection_contents()`'s own check and ForgeDB's RLS on every joined table apply. `01300` tests 17 to 21: another household gets no rows, not even an empty row of totals for a kit, and `anon` can't call either. Dropping `list_weight`'s `having exists (…)` fails tests 18 and 19; making `list_contents` security definer fails `01000` test 9; granting `anon` execute fails `01000` tests 6 and 8 (all break-tested).
4. **Weights that disagree with the list (Task 4, Task 6, Task 7):** `list_weight` is computed from `list_contents`, a worn consumable counts as worn only, and the screens show `list_weight` through `src/lib/weight.ts` only. `01300` tests 9 to 12 and 24 assert hand-computed totals; counting a worn consumable twice fails test 9, and reading the quantity from the wrong entry fails tests 1, 4, 9 and 24 (both break-tested). The kit and trip browser checks compare the page's totals with `list_weight` formatted by `weight.ts`, in both units.
5. **Which entry wins (Task 4, Task 7):** an item in a kit and straight on the trip appears once, with the trip's quantity and worn setting ("Trip only"); an item in two kits uses the lower kit id; worn comes from the entry the item is reached by, not from any entry. `01300` tests 1 and 3 to 6; joining worn to any entry of the item fails test 5 (break-tested). The trip check adds a trip-only entry and sees the kit's row move under "Trip only", then come back.
6. **Tick all ticking rows the person can't see under that heading (Task 7):** it calls `forge.set_item_checked` for exactly the unticked rows under that heading. The trip check ticks all under Sam's Day kit and expects exactly 3 ticks, with Snack bag's row still unticked; the `set_collection_checked` grep must print nothing.
7. **A page rendering before the session and the account are known (Task 3):** `RequireAuth` shows a spinner until both are loaded, sends a signed-out visitor to `/sign-in`, and sends anyone without a settings row to `/setup` (and away from it once set up). The auth check covers each case in the production build.
8. **Guessed ids in the address bar (Task 5, Task 6, Task 7):** Pat opening Sam's item, kit or trip by id sees "not found", and a trip id on the kit page isn't a kit; the gear, kit and trip checks assert each. ForgeDB's RLS is what actually refuses the writes (its own tests).
9. **A trip inside a list, or a kit inside itself (Task 6, Task 7):** "+ Kit" offers only kits that are active and not already there, never a trip and never the kit itself. ForgeDB's cycle trigger refuses a kit inside a kit it holds (`23514`), and the page says so plainly. The kit check asserts both.
10. **ForgeDB's files (Task 4, Task 8):** the 30 files from v0.2.0 (`331fe24`) must match the sha256 list in Task 4 Step 1 and Task 8 Verify; every task's Verify also checks that only new migration and test files were added.
11. **The console check reaching every kind of page (Task 4):** it follows at most 25 links per person, and Pat's 27 item links use that budget up. The seed therefore gives Sam a small set (5 items, a kit holding a kit, a trip), so Sam's crawl reaches the item, kit and trip pages. The Task 4 Verify counts each person's rows.
12. **Saving an item (Task 4, Task 5):** `gear.save_item` is `security invoker` and does the whole save in one transaction. `01400` tests 9 and 10: a bad value refuses the save and keeps nothing of it (name, type and values); tests 15 and 16: another household's item id is refused before anything changes; test 18: `anon` can't call it. Making it security definer fails `01000` test 9 and `01400` 15 and 16 (it could then save Sam's item), and swallowing a bad value fails `01400` 9, 10 and 17 (both break-tested). Its `not found` check gives the early, clear refusal; without it, ForgeDB's write policy on `item_type` still refuses the save, so test 15 holds either way.
13. **An admin function that skips its check (Task 9):** every `gear.admin_*` function is `security definer` and starts with `forge_private.is_app_admin()` (42501), then the suspended check. `01000` test 9 lists the only definer functions allowed. Test 16 reads each admin function's source and fails if anything comes before those two checks: a statement, a nested block, or a `declare` default that runs a query. Test 18 fails if `PUBLIC` can execute a gear function, and `01800` tests 2 to 21 call all ten as a non-admin and as `anon`. Removing the check from `admin_users` fails `01000` 16, `01600` 5 and `01800` 11; from `admin_create_invite`, `01000` 16, `01500` 7 and `01800` 3. A statement before the checks, a nested block before them, or a `declare … :=` that runs a query each fail `01000` 16. An unlisted definer function fails `01000` 9 and 17; `anon` usage and execute on `admin_report` fails `01000` 6 and 8 (all break-tested).
14. **Getting into GearForge without an invite (Task 9, Task 10):** the client insert on `gear.profile_setting` is gone (`01100` test 4). `gear.redeem_invite` uses a code once, refuses a used, revoked or unknown code, and lets only an admin set up without one (`01500` 14 to 29). `gear.save_item` and the list functions refuse anyone who never finished setup (`01600` 35 to 38; decisions file, D26). Putting the insert grant and policy back fails `01100` 4. Dropping the used check fails `01500` 20, 21, 26 and 27; dropping the revoked check fails 27; letting anyone set up without a code fails 14 to 16 and more. A client grant on `gear.invite` fails 2 and 10; `save_item` or `list_contents` serving someone never set up fails `01600` 36 or 37 (all break-tested). Task 10's setup check repeats the round trip in the browser: no invite, a used invite, a fresh one, and an invite that survives a detour before setup.
15. **Locking everyone out (Task 9):** an admin can't remove their own admin flag or suspend themselves (`01600` 13 and 19), the last admin can't be removed (`01600` 17), and an admin can't be suspended at all (`01600` 22; D25). `admin_set_admin` and `admin_set_suspended` take one advisory lock and ask again after it. So two admins removing each other at once can't both succeed, and a "make admin" racing a "suspend" of the same person can't make them both. Not testable in pgTAP; break-tested with two sessions: with the lock, the suspend is refused and the person ends up an admin, not suspended; without it, they end up both. Removing the self guard fails `01600` 13, the last-admin guard 17, and the suspend self guard 19 (break-tested).
16. **The admin seeing someone's gear (Task 9, Task 11):** `01800` test 22 compares every admin function's declared result columns with a fixed list, and tests 23 to 25 plant item, kit and trip names and look for them in every row. An `admin_users` with an item-name column fails 22 and 23 (break-tested). Task 11's admin check looks for every one of Pat's 32 item, kit and trip names on all four admin pages.
17. **Suspend that doesn't hold (Task 9, Task 10):** `is_suspended` is in no client insert or update grant. `gear.save_item`, `gear.list_contents` and `gear.list_weight` refuse a suspended caller, and so does every admin function. Nobody is both admin and suspended (D25), because ForgeDB's vocabulary policies ignore suspend: `01600` 22 and 25. A grant of update on the flag fails `01600` 31; `save_item` without the check fails 28; `list_contents` without it fails 29; allowing an admin to be suspended fails 22, and allowing a suspended person to be made admin fails 25 (break-tested). The setup check shows the paused page on every page, with no nav, including after a suspension while the tab is open (the next click).
18. **Admin pages for someone who isn't an admin (Task 11):** `RequireAdmin` sends them to My gear, Nav has no Admin link for them, and the functions refuse them anyway (13). The admin check asserts the missing link and the redirect for Pat; without `RequireAdmin` its redirect case fails (break-tested).
19. **The four replaced test files (Task 9):** only `01000`, `01100`, `01300` and `01400` change (Global Constraints 4), each exactly as given; the Verify lists exactly those four as modified, and shows that `01300` and `01400` gain only their one fixture statement. `01100` keeps tests 12 and 13 (the read-policy attack) unchanged, and `01000` keeps every v1 rule and only narrows test 9 to a named list.
20. **Paging that leaves the list the person came from (Task 12):** the filter is in the address, and Previous, Next, Back, Save and Cancel all keep it; items with the same name keep one order (by id). The paging check pages a type filter, a search and two same-named items, checks "1 of 2", the disabled ends, and an unfiltered item's position by name. A wrap-around at the ends fails it (break-tested). v1's gear check still passes (Task 12 and Task 13 rerun it).
21. **The console check reaching the admin pages (Task 11):** the admin has no gear, so its crawl is short; with the Admin link it visits `/admin`, `/admin/users`, `/admin/invites` and `/admin/types`. Task 11's Verify reads that from the crawl's log, and that Pat's and Sam's crawls never touch `/admin`.
22. **A sort that paging, the address or the blanks disagree with (Task 14):** `filterItems` sorts, and `pageOf` pages through `filterItems`, so Previous / Next and "n of N" follow the list as sorted; the sort is in the address (`sort`, `desc`), so every way back keeps it. Rows equal on a column keep the name order in both directions, blanks (no type, brand or weight, or a brand of only spaces) go last in both, and Name descending keeps same-named items in id order. Weight compares grams as numbers; text compares by the type's name (not its key), case-insensitively, in a fixed locale (`'en'`), so the order doesn't depend on the browser. Two checks: the **sort check** (browser, Pat's seed plus a planted blank item) covers each column both ways, the address, the chips, the search and paging; the **sort rules check** (Node, made-up items, under a Swedish default locale) covers what the seed can't show: type name vs key, an all-spaces brand, case, the fixed locale, same-named items when Name is descending, and grams. Break-tested: in the browser check, weight as text, blanks following the direction, ties reversed when descending, a case-sensitive comparison, the sort not written to or not read from the address, a header that never reverses and a header without `aria-sort` give 6, 9, 6, 2, 12, 9, 4 and 11 failures; in the rules check, sorting by type key, no trim, a bare `localeCompare`, the browser's locale, the default sensitivity, a code-point comparison, a plain reverse for Name descending and weight as text give 1, 1, 2, 1, 1, 3, 2 and 1. v1's gear check and v1.1's paging check still pass (the Verify reruns both).

23. **Detail fields on types they don't fit, or a link that runs code (Task 15):** each group is linked to exactly its types (`01900` 3 to 10: whole field lists for a utensil, food and a tent, and exact type lists for Expiry and Size), a type an admin adds gets only the standard and purchase fields (`01700` 3, `01900` 16), and a value that isn't a condition option is refused with nothing lost (`01900` 12 and 13). The form shows "Open link" only for an `http:` or `https:` address, with `rel="noopener noreferrer"`; the details check types a `javascript:` link and an address without a scheme and expects no link. A length is stored in centimetres whatever the person's unit (the check saves 100 in and reads 254 from the database). Break-tested: no expiry links, size on a utensil and condition as text each fail 3 of `01900`; `admin_add_type` linking only four fails all of `01700`; in the browser, any protocol allowed, length unconverted, no `rel` and headings that aren't headings fail 1, 2, 1 and 4 cases.

24. **Gear in two locations, a location in the wrong place, or another household's locations (Task 16):** `gear.save_item_with_location` removes the item's location links before adding one, inside `gear.save_item`'s transaction (`02000` 20 and 21: never two), and leaves its kit and trip links alone (22); it refuses anything that isn't a location the caller can see (23, 29). `gear.save_location` refuses a parent that isn't a location (17, 27, and Pat's own kit: 36), a kit saved as a location (37) and a location the caller can't see (28), and ForgeDB's cycle check refuses a move into itself or its insides (13, 14). Both are `security invoker`, so ForgeDB's RLS decides (`01000` test 9 lists the only definer functions), and both refuse suspended and never-set-up callers (31 to 33, 38). The delete warning counts only kits and trips. In the browser, the locations check moves, renames, deletes and sets locations and reads the database each time, and Sam sees none of Pat's. Break-tested: keeping the old location, a kit taken as a location, the kit link removed, the parent unchecked, the refusals removed, and the parent's or saved row's type unchecked fail 2, 2, 1, 2, 2, 1 and 1 of `02000`; in the browser, the warning counting the location, Move offering a location's insides, the list showing the name instead of the path, the form forgetting the location, a stale Inside choice, a warning counting only active gear and the cycle refusal in the database's words each fail 1 case.

25. **Another household's history or care, a task logged on the wrong gear, or a due date that lies (Tasks 17 and 18):** `gear.item_event` and `gear.care_task` are behind row level security (read: members of the item's or task's household only, so a person one of its collections is shared with sees the item but none of its events, tasks or due dates: Task 18 narrows Task 17's event read rule, D80, `02200` 39 to 42; write: members of the household, set up and not suspended), with column grants that keep an event on its item and a task on its item or type (`02100` 1 to 24; `02200` 1 to 7, 21 to 27, 31 to 34, 38). A trigger refuses an event tied to a task that doesn't cover its item, in the task's household (`02200` 14 to 16, 26, 30), firing only when that link is made, so an event stays editable after its item changes type and a cascade clearing its author goes through (35, 36); another keeps an item's task in the item's household (25). `gear.care_due` is `security_invoker`, covers items of the task's type in the task's household only (29, with Pat in two households), marks archived gear (12), and counts from the last time done, else the purchase date, else the day the task starts in the person's own calendar (8 to 11). Break-tested: a read policy of `true`, a missing household check, ignoring suspend, an updatable `item_id`, no task rule, no household rule, archived gear due, the purchase date ignored, a type task covering any type, the task rule firing on every update, the household conditions dropped, `starts_on` ignored and the read policies widened back to `can_read_item` (`02200` 40 to 42) each fail 1 to 3 tests; in the browser, newest-first broken, the form open while saving, Log it untied, History not refreshing Care, the Care card redrawn instead of reloaded, and a badge on due-soon gear each fail their cases.

26. **Another household's entries in the logbook or its file, a search that acts as a pattern, or a CSV that runs a formula or stops short (Task 19):** `gear.logbook` is `security_invoker` and `gear.logbook_entries` is `security invoker`, so D80's household-only read rule holds: Sam's logbook and search hold none of Pat's, and Vic, shared a kit of Pat's, sees the pack but no entry, through the view or the function (`02300` 18 to 21, 24); `anon` can do neither (22). The search is `strpos` on the lower-case text, never `like`, so `%`, `_`, `\` and `*` match only themselves (12 to 15), and the fields are joined by a line break, so it never runs from one field into the next (16). In the browser, the logbook check compares a whole CSV byte for byte (the BOM; the guard on `=`, `+`, `-`, `@`, tab, CR and LF in text cells, applied before the quoting; a cost never guarded; `\r\n`). It exports 1,205 entries in batches, and the file is still whole when the server sends 500 rows a request. An empty batch stops the export with an error and no file. Like `gear.item_event`'s read rule, the function doesn't refuse a suspended or never-set-up member (D91): it gives them nothing that rule doesn't. Break-tested: the view not `security_invoker`, the function `security definer`, `ilike`, a space between the fields, `anon` allowed, an inner join on the type, no lower-casing, no trimming and the event read rule widened back each fail 1 to 4 tests; in the browser, batches counted instead of rows, a partial file allowed, quoting before the guard, no guard on a line feed, no BOM, bare `\n`, oldest first, pages of 50, exporting only the loaded entries, the kind kept out of the address, no "Preparing…" and the search never sent each fail their cases.

27. **Another household's photos, a file at a path the policies can't parse, a photo that keeps where it was taken, or an item with 21 photos or two main ones (Task 20):** `gear.item_photo`'s rows and the `item-photos` bucket's files are household-only (D80): `gear.is_photo_path_mine` accepts only `<household_id>/<item_id>/<uuid>.jpg` naming an item of a household the caller belongs to, and returns false, never an error, for anything else (`02400`: malformed paths, a leading zero, ids past `int`, another household's item). The insert policy also requires the path's item to be the row's. Writes need a member who is set up and not suspended; reads don't (D91). There is no update policy on files, and the bucket is private, 5 MB, JPEG only. The triggers take a per-item advisory lock before they count or pick the main photo: the race command in Task 20's Verify adds two photos at once and ends with one main photo and 20, not 21 (without the lock: one photo refused, and 21); when the main photo and the newest other photo are deleted at once, the delete trigger tries again until the last photo is main (without the retry: no main photo); and Make main and Delete go through `gear.make_item_photo_main` and `gear.delete_item_photo`, which take the lock before any row, so a delete of the main photo and a make main queue instead of deadlocking (without the lock first, either way round: `deadlocks 1`). In the browser, the photos check uploads a PNG and a 3000x1000 JPEG carrying an EXIF block with GPS and orientation 6, and reads the stored files back: JPEGs, upright (683x2048, red above blue), with no APP1 segment. Sam and anon can't read, sign, list, upload or delete Pat's files, or see the rows, through the Storage and REST APIs; a failed file removal keeps the item, and so does a Storage that reports success but keeps the files (each file is looked up again afterwards, D110). Break-tested: see Task 20's notes.

28. **A restyle that changes what the app does, a recipe Tailwind drops without a word, text that can't be read, or a font from somewhere else (Tasks 21 and 22):** the earlier browser checks (gear, kit, trip, setup, paging, sort, locations, details, events, care, logbook, photos) run again after each task, from the plan on `main`, with only the selector and sentences v1.8 changes on purpose swapped, plus a wait in the events check's empty-history cases (D118), and must give `main`'s results, and can run twice (the setup check's invites and accounts are deleted before and after, and counted): the kit and trip checks tick, add, edit and remove through the restyled Checkbox (an `appearance-none` input, D112), Button and List row, and read the weight panel's figures in the same text as before (D117). Task 21 Step 1 builds the 112 new utilities from an `@source inline(…)` list before any component uses them, and Task 22's Verify proves all 112 again from the app's own files; a utility that isn't in the CSS stops the task. The style self-check gains two greps (Google fonts, inline styles outside the weight panel), its shadow grep allows only the block shadows, and Task 21's Verify plants one violation of each of the eight and expects each caught on its own line. The look check (Task 22) asserts the colours, the three fonts loaded from the app's own files (no request to Google), the header on one row at 1440 and its scrolling pill row at 390, the admin's Admin pill and Sign out, section titles in the display font, the panel beside the list at 1440 and above it at 390, rows at least 44px on a phone with each name whole, Packed equal to the group counts and `list_weight`, and no inline style outside the panel. Contrast: every text pairing the components use is in the spec's table (section 4); ratify reads the diff for others. Break-tested: see the v1.8 notes.

29. **A kit made twice or half made, gear that isn't theirs in it, needed gear counted as packed, a typical weight that means two things, or a trigger function that does too much (Task 24, Task 25, Task 26, Task 27):** `gear.create_kits_from_templates` is `security invoker` and takes an advisory lock on the request id before it looks for a finished one, so two overlapping calls make one set (Task 24's two-session check, `02700`), and any error leaves nothing. An `item_id` must be active and in the caller's own default household: another household's item, or one they only see through a shared list, is `22023` (`02700`). `gear.item_source` and `gear.item_need` follow their item: whoever can read the item reads them, and only a set-up, unsuspended member of its household writes them (`02600`). Needed gear is in no total, not in Packed, not ticked by **Tick all**, and a tick put on it through the API is never shown (`02600`, the needs check). The app's `itemWeight` and `gear.list_contents` use one rule, and the needs check compares the two on the same gear. `gear.clear_item_ticks` is the only definer function that isn't an admin one or `redeem_invite`: it returns `trigger`, no API role can call it, and it deletes only its row's item's ticks (`01000` tests 9 and 20, `02600`; D126). The library is read-only to every API role (`02500`). In the browser, choices survive a reload, are forgotten on skip and sign-out, and follow gear that changed meanwhile; once sent without an answer they can't change until one comes (the start check, D139, D143). Break-tested: see the v1.9 notes.

30. **The library written around the admin check, Start over reaching someone else's gear or leaving half of it, or a wizard that offers an empty kit (Task 28, Task 29, Task 30):** every library write is a `gear.admin_*` function that starts with the admin check and then the paused check (`01000` tests 9 and 16 to 19); each refuses a non-admin, a paused admin and `anon`, and an admin's own direct insert into the library is still refused (`02800` tests 1 to 25). Names that differ only in case or spaces at the ends are refused by the functions and by both unique indexes, for a direct insert too (`02800` tests 107 and 108). A kit moved to another group goes last there whatever its id, and Up and Down work across the gap a removed line leaves (`02800`). Start over takes no argument and reads the household only from the caller's default; it refuses another member, a caller who isn't the owner, a caller with another membership and photo files still in Storage that the caller could remove, and a refused call changes nothing; `gear.admin_check_start_over()`, which the app asks before it removes any file, refuses the same way, so a refused start over never costs a photo (`02900`, and the setup-again check with a shared household's file); files no member can reach don't block it (`02900`). It deletes the household row, never the membership first, and another household's rows and files are untouched, row for row (`02900`). It queues on `forge.ensure_profile()`'s lock in both orders (Task 28's two-session check). The wizard offers a kit only when it, or an active small kit in it, holds an active library item: a new empty kit, one whose only gear is retired, and one whose only small kit is retired or holds only retired gear aren't offered, while one whose only content is an active small kit with gear is (the library admin check). Start over is on Profile for admins only, waits for START OVER typed exactly, and removes a file that has no row too (the setup-again check). Break-tested: see the v1.10 notes.

31. **A folded line that hides gear, mixes needed gear with gear the person has, or changes what the list lets through (Task 31):** `groupSameName` runs after `filterItems`, so search, the type chips, Show archived, Still need and the sort are untouched, and `pageOf` still pages the rows themselves. Its key is the trimmed, lower-cased name, the type key and the needed state. The group rules check plants each rule (case, spaces at the ends, type, needed, archived folding in, rows apart in the sort, no type), and dropping any part of the key, or folding only neighbours, fails it (break-tested). In the browser, the group check opens and closes a line by mouse and keyboard, checks every member's own link and kit line, "Got it" on needed gear, the shared columns ("Varies", the total weight, the badges), and that a line stays open through Show archived; ten page breaks each fail it (Self-Review Notes). The three earlier checks that meet folded rows (paging, start and robin) open the lines first, by three named swaps in the regression line (D165); every other earlier check runs as Task 30 ran it.
32. **An export that repeats, loses or cuts short, or a member who loses their cards (Task 32):** the export reads by id below the last one read, never by offset, and stops with an error on an empty batch, a missing count or a failed request; the lines check changes entries between two batches and plays both short answers. `isMember` comes from `forge.household_member` under its existing policy and only hides controls the database already refuses; the check opens the same gear as its household and as the person it is shared with. No migration, policy, grant or test changes.
33. **An item's types saved by the wrong person, a value none of them offers, a type task that reaches too far or counts twice, or a filter that hides why (Task 33):** the two save functions keep `security invoker`, the suspended and set-up checks and ForgeDB's policies; `03000` tries another household, a suspended person, someone never set up and a visitor, and holds each function to one signature. `gear.care_due` and the event trigger match any of the item's types with `exists`, inside the household rule; `03000` reads the view with no row level security too, and counts rows. The types check holds the form, the filter, the rows, the care form and the kits to the spec. Every rule was undone and seen to fail (Self-Review Notes). `gear.admin_list_types` is replaced with the same checks; no policy, table or `forge` object changes.
34. **A reset that reveals who has an account, goes to the wrong site, or changes the wrong person's password (Task 34):** the page gives one answer for every email it could ask about, and asking makes no account. The link always comes back to this site, never to Campsites. A link that no longer works shows no form, even with someone else signed in on that browser, because the page asks the client whether the link worked, and a session alone doesn't count: that covers a used link, one whose session is over, and one that couldn't be checked. A failed request never says a link is on its way. Sign-up tells everyone the same thing, including that no email comes to someone who already has an account. The reset check covers each; every one was break-tested.
35. **Photo files that belong to someone else, or that anyone can ask for (Task 35):** `gear.account_photo_files` names files that are about to be removed for good, so a wrong name costs someone a photo. It returns only `item-photos` files under the folder of a household where that person is the only member. `03100` tries a shared household from both sides, a folder whose number only starts the same, another bucket, and someone who never opened Gear. Only `service_role` may run it, with its own rights.
36. **A delete that happens by accident, isn't told truthfully, or ends the wrong session (Task 36):** nothing is sent until exactly DELETE is typed. A failure is never shown as done, and an account that went while the answer was lost is never shown as still there: the page asks Supabase whether the person exists. The home page ends only the deleted person's session, so opening that page from the browser's history can't sign out whoever uses the browser next. An admin doesn't see the card. The delete check covers each, and each was break-tested.
37. **People's emails reaching someone who isn't an admin, or a list that names the wrong people (Task 37):** `gear.admin_waiting_people` runs as its owner and reads `auth.users`, so the admin check and then the paused check come before anything else (`01000` test 16), and only `authenticated` may call it (`01000` tests 8, 18 and 19). `03300` tries someone waiting, a paused admin and a visitor, and `01800` holds the columns to who they are and three dates. Someone set up, an admin with no settings row, and someone who never opened Gear are not on it (`03300`). `gear.admin_users()` and `gear.admin_report()` don't change.
38. **A waiting list that hides the user list, or offers what can't work (Task 38):** each list loads by itself, and the waiting check fails one at a time and sees the other. The section has no Make admin or Suspend. It isn't there when nobody waits, and a person leaves it when they use an invite.
39. **Who uses what reaching the wrong person, or a record someone can forge (Task 39):** no client reads or writes `public.profile_app` (`00900`, `03400` tests 5 and 6). `gear.record_use` takes no arguments, so a caller can record only themselves and only Gear (`03400` tests 1, 2 and 7), and a repeat keeps the first date (test 9). `gear.admin_app_use` makes the admin check and then the paused check first (`01000` test 16; `03400` tests 10 to 12), and leaves out anyone who never opened Gear (test 17). `01800` holds its columns to an id, an app key and a date.
40. **A record that slows, breaks or spams the app, or a user list that depends on it (Task 40):** nothing waits for `record_use`; a failure goes to the console and the next page tries again; moving between pages sends it once. If the apps can't be loaded, both lists still show, with a dash. The app-use check covers each, and each was break-tested.

## Task 39: Who uses Gear, in the database

Spec section 2. ForgeDB v0.3.0's two files, GearForge's own migration, its test, and the two tests that list what may exist.

> **For whoever merges this task's PR:** a merge deploys, so it waits for the owner's go, together with the push of its two migrations to the hosted project. As soon as the PR opens, make it a draft and comment "Hold: waits for the owner's go". Both apps share one migration history, and the CLI refuses a version older than the newest one there: read the hosted list just before the push. The names must all be newer than its last one.

**Files:** Create `supabase/migrations/20261230000100_create_profile_app.sql`, `supabase/migrations/20261230000200_record_app_use.sql`, `supabase/tests/00900_profile_app.test.sql`, `supabase/tests/03400_app_use.test.sql`. Replace `supabase/tests/01000_gear_conventions.test.sql`, `supabase/tests/01800_admin_privacy.test.sql`, `README.md`.

**Interfaces:** Consumes: `public.profile (id)`; `forge.profile_setting (profile_id, created_at)`; `forge_private.is_app_admin()`; `gear.is_caller_suspended()`. Produces: ForgeDB's `public.profile_app (profile_id uuid, app text, first_used_at timestamptz)` and `forge_private.record_app_use(uuid, text)`; `gear.record_use()` returning void; `gear.admin_app_use()` returning `(profile_id uuid, app text, first_used_at timestamptz)`; and their generated types. Task 40 uses the two `gear` functions.

- [ ] **Step 1: The table, the functions and their tests**

These six files go in together: with the migrations alone, `01000` and `01800` fail, because they name every table in `public` and every admin function (D215). `supabase/migrations/20261230000100_create_profile_app.sql` and `supabase/tests/00900_profile_app.test.sql` are ForgeDB v0.3.0's, byte for byte: never change them.

Copy the files out of the plan with this command; don't type them.

```bash
for p in supabase/migrations/20261230000100_create_profile_app.sql supabase/migrations/20261230000200_record_app_use.sql supabase/tests/00900_profile_app.test.sql supabase/tests/01000_gear_conventions.test.sql supabase/tests/01800_admin_privacy.test.sql supabase/tests/03400_app_use.test.sql; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=39 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 6 lines: "39 supabase/migrations/20261230000100_create_profile_app.sql", "61 supabase/migrations/20261230000200_record_app_use.sql", "82 supabase/tests/00900_profile_app.test.sql", "207 supabase/tests/01000_gear_conventions.test.sql", "121 supabase/tests/01800_admin_privacy.test.sql", "90 supabase/tests/03400_app_use.test.sql"
```

Create `supabase/migrations/20261230000100_create_profile_app.sql` with exactly this content (overwrite the file if it is there).

~~~sql
-- v0.3.0: which apps a person uses. One row per person and app, with the time
-- they first used it. The app they started in is the earliest row (ties: app,
-- alphabetically); it is worked out when read, never stored.
-- The model knows no app by name: it checks only the key's format, so a new
-- app needs no new release.
create table public.profile_app (
  profile_id uuid not null references public.profile (id) on delete cascade,
  app text not null check (app ~ '^[a-z][a-z0-9_]{1,30}$'),
  first_used_at timestamptz not null default now(),
  primary key (profile_id, app)
);
comment on table public.profile_app is
  'Which apps in the project each person has used, and since when. Apps write it through forge_private.record_app_use(); only a migration''s backfill inserts directly.';
comment on constraint profile_app_profile_id_fkey on public.profile_app is
  'cascade: which apps a person used means nothing without the person, so deleting the account deletes the rows.';

-- No policies and no grants: no API role reads or writes this table. public
-- tables get Supabase's default grants, so start from nothing.
alter table public.profile_app enable row level security;
revoke all on table public.profile_app from public, anon, authenticated;
grant all on table public.profile_app to service_role;

-- How an app writes a row. Each app has a security definer function of its own that
-- checks the caller, then calls this with the caller's id and its own key, so
-- no client can name another person or another app.
create function forge_private.record_app_use(p_profile_id uuid, p_app text)
returns void
language sql
security definer
set search_path = ''
as $$
  -- Authorization: no API role may execute this (revoked below), so the caller
  -- is always an app's own function, which has checked who is signed in.
  -- A repeat keeps the first date.
  insert into public.profile_app (profile_id, app)
  values (p_profile_id, p_app)
  on conflict (profile_id, app) do nothing;
$$;
revoke execute on function forge_private.record_app_use(uuid, text) from public, anon, authenticated, service_role;
~~~

Create `supabase/migrations/20261230000200_record_app_use.sql` with exactly this content (overwrite the file if it is there).

~~~sql
-- v1.17 (spec 2026-12-28, section 4): Gear records who uses it, and an admin
-- sees which apps each person uses. The table and its writer are ForgeDB
-- v0.3.0's (public.profile_app, forge_private.record_app_use).

-- The page calls this when someone opens Gear signed in, with or without an
-- invite. It takes no arguments, so a caller can record only themselves, and
-- only this app.
create function gear.record_use()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'you need to be signed in' using errcode = '42501';
  end if;
  perform forge_private.record_app_use(auth.uid(), 'gear');
end;
$$;
revoke execute on function gear.record_use() from public, anon;
grant execute on function gear.record_use() to authenticated;

-- Everyone who had already opened Gear: their settings row dates from then.
-- Safe to run again.
-- begin backfill
insert into public.profile_app (profile_id, app, first_used_at)
select s.profile_id, 'gear', s.created_at
from forge.profile_setting s
on conflict (profile_id, app) do nothing;
-- end backfill

-- Which apps each Gear user uses, the one they started in first. People who
-- never opened Gear aren't in it, whatever else they use.
create function gear.admin_app_use()
returns table (
  profile_id uuid,
  app text,
  first_used_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  return query
  select a.profile_id, a.app, a.first_used_at
  from public.profile_app a
  where exists (select 1 from public.profile_app g where g.profile_id = a.profile_id and g.app = 'gear')
  order by a.profile_id, a.first_used_at, a.app collate "C";
end;
$$;
revoke execute on function gear.admin_app_use() from public, anon;
grant execute on function gear.admin_app_use() to authenticated;
~~~

Create `supabase/tests/00900_profile_app.test.sql` with exactly this content (overwrite the file if it is there).

~~~sql
-- v0.3.0: public.profile_app and its writer. The first four tests hold the
-- table to the rules 00100 checks on the rest of the model; 00100 already
-- covers the function, like every other in forge_private.
begin;
select plan(24);

select ok((select c.relrowsecurity from pg_catalog.pg_class c where c.oid = 'public.profile_app'::regclass),
  'row level security is on');
select is(
  (select count(*) from pg_catalog.pg_policies where schemaname = 'public' and tablename = 'profile_app'),
  0::bigint, 'with no policy, so no API role gets a row');
select is(
  (select array_agg(r || ' ' || p order by r, p)
   from unnest(array['anon', 'authenticated']) r
   cross join unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) p
   where has_table_privilege(r, 'public.profile_app', p)
      or (p in ('select', 'insert', 'update', 'references') and has_any_column_privilege(r, 'public.profile_app', p))),
  null, 'anon and authenticated have no privilege on it, or on any column');
select ok(
  (select obj_description(c.oid, 'pg_constraint') like 'cascade: %' from pg_catalog.pg_constraint c
   where c.conrelid = 'public.profile_app'::regclass and c.contype = 'f'),
  'its foreign key says why it cascades');
select col_is_pk('public', 'profile_app', array['profile_id', 'app'], 'one row per person and app');
select is(
  (select array_agg(a.attname || ' ' || pg_catalog.format_type(a.atttypid, a.atttypmod) || case when a.attnotnull then ' not null' else '' end order by a.attnum)
   from pg_catalog.pg_attribute a
   where a.attrelid = 'public.profile_app'::regclass and a.attnum > 0 and not a.attisdropped),
  array['profile_id uuid not null', 'app text not null', 'first_used_at timestamp with time zone not null'],
  'and it holds a person, an app and a time, nothing else');

select is(
  (select array_agg(r order by r) from unnest(array['anon', 'authenticated', 'service_role']) r
   where has_function_privilege(r, 'forge_private.record_app_use(uuid, text)', 'execute')),
  null, 'no API role may run the writer');
select is(
  (select count(*) from pg_catalog.pg_proc p, pg_catalog.aclexplode(p.proacl) a
   where p.oid = 'forge_private.record_app_use(uuid, text)'::regprocedure and a.grantee = 0),
  0::bigint, 'nor may PUBLIC');

select tests.create_user('pa-alice@example.test') as alice \gset
select tests.create_user('pa-bob@example.test') as bob \gset
select is((select count(*) from public.profile_app where profile_id in (:'alice'::uuid, :'bob'::uuid)), 0::bigint,
  'signing up records no app');

-- As the app functions' owner.
select forge_private.record_app_use(:'alice'::uuid, 'test_one');
select results_eq(
  format($$select app, first_used_at from public.profile_app where profile_id = %L$$, :'alice'),
  $$values ('test_one'::text, now())$$, 'the writer records the app and the time');
select is((select count(*) from public.profile_app where profile_id = :'bob'::uuid), 0::bigint, 'for that person only');

update public.profile_app set first_used_at = now() - interval '3 days' where profile_id = :'alice'::uuid;
select lives_ok(format($$select forge_private.record_app_use(%L, 'test_one')$$, :'alice'), 'recording it again is fine');
select results_eq(
  format($$select app, first_used_at from public.profile_app where profile_id = %L$$, :'alice'),
  $$values ('test_one'::text, now() - interval '3 days')$$, 'and keeps the first time');
select forge_private.record_app_use(:'alice'::uuid, 'test_two');
select is((select count(*) from public.profile_app where profile_id = :'alice'::uuid), 2::bigint, 'a second app gets its own row');

-- The key's format.
select throws_ok(format($$select forge_private.record_app_use(%L, 'Test')$$, :'bob'), '23514', null, 'a key has no capitals');
select throws_ok(format($$select forge_private.record_app_use(%L, 'test one')$$, :'bob'), '23514', null, 'or spaces');
select throws_ok(format($$select forge_private.record_app_use(%L, 't')$$, :'bob'), '23514', null, 'and is at least two characters');
select throws_ok(format($$select forge_private.record_app_use(%L, 't' || repeat('x', 31))$$, :'bob'), '23514', null, 'and at most 31');

-- A client can do none of it.
select tests.authenticate_as(:'alice'::uuid);
select throws_ok($$select * from public.profile_app$$, '42501', null, 'a signed-in person cannot read the table, not even their own rows');
select throws_ok(format($$insert into public.profile_app (profile_id, app) values (%L, 'test_three')$$, :'alice'), '42501', null, 'or write to it');
select throws_ok(format($$select forge_private.record_app_use(%L, 'test_three')$$, :'bob'), '42501', null, 'or run the writer');
select tests.authenticate_as_anon();
select throws_ok($$select * from public.profile_app$$, '42501', null, 'nor can a visitor read it');
select tests.clear_authentication();

-- Deleting the account.
select forge_private.record_app_use(:'bob'::uuid, 'test_one');
delete from auth.users where id = :'alice'::uuid;
select is((select count(*) from public.profile_app where profile_id = :'alice'::uuid), 0::bigint, 'deleting the account deletes its rows');
select is((select count(*) from public.profile_app where profile_id = :'bob'::uuid), 1::bigint, 'and nobody else''s');

select * from finish();
rollback;
~~~

Create `supabase/tests/01000_gear_conventions.test.sql` with exactly this content (overwrite the file if it is there).

~~~sql
-- GearForge's own rules, checked from the catalog like ForgeDB's 00100, so
-- they hold for every gear table and function later migrations add. Each
-- test lists the offenders, so a failure names exactly what to fix.
-- v1.1 (spec 2026-11-21, section 4): test 9 names the only gear functions
-- that may be security definer (the admin functions and redeem_invite), and
-- tests 16 to 19 hold those to their rules: the check comes first, before
-- anything else runs (no default in a declare section, no block before it),
-- and only authenticated may call them.
-- v1.9 (spec 2026-12-15, section 4): one trigger function may be security
-- definer too, gear.clear_item_ticks. It runs when an item goes, with nobody
-- signed in when an account is deleted, so it can't refuse a signed-out
-- caller and nobody may call it: tests 17 and 19 leave it out, and test 20
-- holds it to its own rule instead.
-- v1.10 (spec 2026-12-20, sections 5 to 7): the eleven library admin
-- functions, gear.admin_check_start_over and gear.admin_start_over join the
-- list in test 9. They are
-- admin functions, so tests 16 to 19 hold them to the same rules.
-- v1.16 (spec 2026-12-28, section 3): gear.admin_waiting_people joins them.
-- v1.17 (spec 2026-12-28, section 4): gear.record_use and gear.admin_app_use
-- join them, and test 1 allows ForgeDB v0.3.0's second public table.
begin;
select plan(20);

create temporary view gear_table as
  select c.oid, c.relname, c.relrowsecurity
  from pg_catalog.pg_class c
  where c.relnamespace = 'gear'::regnamespace and c.relkind in ('r', 'p');

create temporary view gear_function as
  select p.oid, p.proname, p.proconfig, p.prosecdef, p.proacl, p.prosrc, l.lanname
  from pg_catalog.pg_proc p
  join pg_catalog.pg_language l on l.oid = p.prolang
  where p.pronamespace = 'gear'::regnamespace;

-- The only gear functions that may run as their owner (spec section 4).
create temporary table definer_allowed (proname text primary key);
insert into definer_allowed values
  ('admin_add_type'), ('admin_create_invite'), ('admin_list_invites'), ('admin_list_types'),
  ('admin_rename_type'), ('admin_report'), ('admin_revoke_invite'), ('admin_set_admin'),
  ('admin_set_suspended'), ('admin_users'), ('redeem_invite'),
  -- v1.10: the library admin functions and Start over.
  ('admin_add_kit_entry'), ('admin_add_kit_template'), ('admin_add_library_item'), ('admin_check_start_over'), ('admin_list_library_items'),
  ('admin_move_kit_entry'), ('admin_remove_kit_entry'), ('admin_set_kit_template_active'),
  ('admin_set_library_item_active'), ('admin_start_over'), ('admin_update_kit_entry'),
  ('admin_update_kit_template'), ('admin_update_library_item'),
  -- v1.16: the people waiting for an invite.
  ('admin_waiting_people'),
  -- v1.17: which apps a person uses.
  ('admin_app_use'), ('record_use');
-- The only one of them that is a trigger function (v1.9).
create temporary table definer_trigger (proname text primary key);
insert into definer_trigger values ('clear_item_ticks');

-- Nothing in public (ADR 0003): ForgeDB's profile and profile_app tables and
-- its sign-up trigger function are the only objects there that any migration made.
-- These four checks (tests 1 to 3 here, test 15 below) hold in GearForge's own
-- database, where GearForge's migrations are the only ones. In the shared
-- project's copy (the outdoor-db repo: Campsites' migrations too), public is
-- Campsites', so they skip, saying so. GearForge's own gate still runs them
-- on every PR, on the same migration files (2026-12-17, Stage A).
create temporary view shared_project as
  select to_regclass('public.campgrounds') is not null as is_shared;

select case when (select is_shared from shared_project)
  then skip('shared project: public is Campsites''; GearForge''s own gate checks this', 1)
  else is(
  (select array_agg(c.relname::text order by c.relname collate "C") from pg_catalog.pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and c.relname not in ('profile', 'profile_app')),
  null, 'public holds no table, view or sequence except ForgeDB''s profile and profile_app') end;

select case when (select is_shared from shared_project)
  then skip('shared project: public is Campsites''; GearForge''s own gate checks this', 1)
  else is(
  (select array_agg(p.proname::text order by p.proname collate "C") from pg_catalog.pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname <> 'create_profile_for_auth_user'
     and not exists (select 1 from pg_catalog.pg_depend d
                     where d.classid = 'pg_catalog.pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')),
  null, 'public holds no function except ForgeDB''s sign-up trigger function (extensions aside)') end;

select case when (select is_shared from shared_project)
  then skip('shared project: public is Campsites''; GearForge''s own gate checks this', 1)
  else is(
  (select array_agg(t.typname::text order by t.typname collate "C") from pg_catalog.pg_type t
   where t.typnamespace = 'public'::regnamespace and t.typtype in ('e', 'd', 'c')
     and t.typrelid = 0),
  null, 'public holds no enum, domain or composite type') end;

select is(
  (select array_agg(relname::text order by relname collate "C") from gear_table where not relrowsecurity),
  null, 'every gear table has row level security enabled');

select is(
  (select array_agg(relname::text order by relname collate "C") from gear_table
   where has_table_privilege('anon', oid, 'select, insert, update, delete, truncate, references, trigger')),
  null, 'anon has no privilege on any gear table');

select ok(not has_schema_privilege('anon', 'gear', 'usage'), 'anon has no usage on gear');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where proconfig is null or not ('search_path=""' = any (proconfig))),
  null, 'every gear function sets search_path to an empty string');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where has_function_privilege('anon', oid, 'execute')),
  null, 'anon can execute no gear function');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where prosecdef and proname not in (select d.proname from definer_allowed d union all select t.proname from definer_trigger t)),
  null, 'no gear function is security definer except the admin functions, redeem_invite, record_use and the one trigger function');

select is(
  (select array_agg(t.relname || '.' || c.conname order by t.relname collate "C", c.conname collate "C")
   from pg_catalog.pg_constraint c join gear_table t on t.oid = c.conrelid
   where c.contype = 'f' and obj_description(c.oid, 'pg_constraint') is null),
  null, 'every gear foreign key has a comment saying why it cascades, blocks or unlinks');

select is(
  (select array_agg(t.relname || '.' || c.conname order by t.relname collate "C", c.conname collate "C")
   from pg_catalog.pg_constraint c join gear_table t on t.oid = c.conrelid
   where c.contype = 'f'
     and not exists (select 1 from pg_catalog.pg_index i
                     where i.indrelid = c.conrelid and i.indkey[0] = c.conkey[1])),
  null, 'every gear foreign key column leads some index');

select is(
  (select array_agg(t.relname::text order by t.relname collate "C") from gear_table t
   where not exists (
     select 1 from pg_catalog.pg_attribute a
     join pg_catalog.pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
     where a.attrelid = t.oid and not a.attisdropped and a.attnotnull and a.attname = 'created_at'
       and a.atttypid = 'timestamptz'::regtype and pg_get_expr(d.adbin, d.adrelid) = 'now()')
     or (exists (select 1 from pg_catalog.pg_attribute a
                 where a.attrelid = t.oid and a.attname = 'updated_at' and not a.attisdropped)
         and not exists (select 1 from pg_catalog.pg_trigger g
                         where g.tgrelid = t.oid and g.tgname = t.relname || '_touch_updated_at'))),
  null, 'every gear table has created_at, and a touch trigger when it has updated_at');

select is(
  (select array_agg(t.relname || '.' || a.attname order by t.relname collate "C", a.attname collate "C")
   from gear_table t join pg_catalog.pg_attribute a on a.attrelid = t.oid
   where not a.attisdropped and a.attnum > 0 and a.attname in ('created_at', 'updated_at')
     and (has_column_privilege('authenticated', t.oid, a.attnum, 'insert')
          or has_column_privilege('authenticated', t.oid, a.attnum, 'update'))),
  null, 'authenticated can neither insert nor update a gear creation or update time');

select is(
  (select array_agg(t.relname || '.' || a.attname order by t.relname collate "C", a.attname collate "C")
   from gear_table t join pg_catalog.pg_attribute a on a.attrelid = t.oid
   where t.relname ~ 's$'
      or (a.atttypid = 'boolean'::regtype and not a.attisdropped and a.attnum > 0 and a.attname !~ '^(is|has)_')),
  null, 'no gear table name is plural, and every boolean column starts with is_ or has_');

-- Nothing in public, policies too: the only ones are ForgeDB's three on profile.
select case when (select is_shared from shared_project)
  then skip('shared project: public is Campsites''; GearForge''s own gate checks this', 1)
  else is(
  (select array_agg(tablename || ': ' || policyname order by tablename collate "C", policyname collate "C")
   from pg_catalog.pg_policies where schemaname = 'public'),
  array['profile: people read the profiles they are connected to', 'profile: users read their own profile',
        'profile: users update their own profile'],
  'public has no policy except ForgeDB''s three on profile') end;

-- v1.1: the rules for the security definer functions. The declare section
-- may hold only plain declarations (a name and a type: no default and no
-- block), so nothing can run before the checks.
select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where prosecdef and proname like 'admin\_%'
     and (lanname <> 'plpgsql'
          or pg_catalog.regexp_replace(prosrc, '\s+', ' ', 'g') !~
             '^ ?(declare( [a-z_][a-z0-9_]* [a-z0-9_.\[\]]+;)+ )?begin if not forge_private\.is_app_admin\(\) then raise exception ''[^'']*'' using errcode = ''42501''; end if; if gear\.is_caller_suspended\(\) then raise exception ''[^'']*'' using errcode = ''42501''; end if;')),
  null, 'every security definer admin function starts with the admin check, then the suspended check, before anything else runs');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where prosecdef and proname not like 'admin\_%' and proname not in (select t.proname from definer_trigger t)
     and (lanname <> 'plpgsql'
          or pg_catalog.regexp_replace(prosrc, '\s+', ' ', 'g') !~
             '^ ?(declare( [a-z_][a-z0-9_]* [a-z0-9_.\[\]]+;)+ )?begin if auth\.uid\(\) is null then raise exception ''[^'']*'' using errcode = ''42501''; end if;')),
  null, 'every other security definer gear function starts by refusing a caller who isn''t signed in');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where proacl is null
      or exists (select 1 from pg_catalog.aclexplode(proacl) a where a.grantee = 0 and a.privilege_type = 'EXECUTE')),
  null, 'no gear function can be executed by PUBLIC (execute is revoked, then granted by name)');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where prosecdef and proname not in (select t.proname from definer_trigger t)
     and not has_function_privilege('authenticated', oid, 'execute')),
  null, 'authenticated can execute every security definer gear function (anon can''t: test 8)');

select is(
  (select string_agg(p.proname || ' returns ' || pg_catalog.format_type(p.prorettype, null)
                     || case when has_function_privilege('authenticated', p.oid, 'execute') then ', callable' else ', not callable' end, '; ')
   from pg_catalog.pg_proc p
   where p.pronamespace = 'gear'::regnamespace and p.prosecdef and p.proname in (select t.proname from definer_trigger t)),
  'clear_item_ticks returns trigger, not callable',
  'the one security definer trigger function is only a trigger, and no API role can call it');

select * from finish();
rollback;
~~~

Create `supabase/tests/01800_admin_privacy.test.sql` with exactly this content (overwrite the file if it is there).

~~~sql
-- v1.1 (spec 2026-11-21, sections 2, 3 and 7): every admin function refuses
-- non-admins and anon, and no admin function returns any item, kit or trip
-- name. The privacy check is made twice: on the result columns each function
-- declares (an added column fails it), and on the rows themselves, with
-- names planted in Pat's gear, kit and trip.
-- v1.10 (spec 2026-12-20): thirteen more admin functions, for the library and
-- Start over. Tests 1 and 24 list them too; 02800 and 02900 test their
-- refusals. They return library rows (product data that names nobody's
-- gear), counts, keys, the caller's own household id and nothing.
-- v1.16 (spec 2026-12-28): admin_waiting_people, the people who stopped at
-- the invite. It returns who they are and three dates.
-- v1.17 (spec 2026-12-28, section 4): admin_app_use, which apps each Gear
-- user uses. It returns ids, app keys and dates.
begin;
select plan(30);

select tests.create_user('ap-ada@example.test') as ada \gset
select tests.create_user('ap-pat@example.test') as pat \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid);

-- The admin functions this file covers are exactly the ones that exist.
select is(
  (select array_agg(p.proname::text order by p.proname collate "C") from pg_catalog.pg_proc p
   where p.pronamespace = 'gear'::regnamespace and p.proname like 'admin\_%'),
  array['admin_add_kit_entry', 'admin_add_kit_template', 'admin_add_library_item', 'admin_add_type', 'admin_app_use',
        'admin_check_start_over', 'admin_create_invite', 'admin_list_invites', 'admin_list_library_items', 'admin_list_types',
        'admin_move_kit_entry', 'admin_remove_kit_entry', 'admin_rename_type', 'admin_report', 'admin_revoke_invite',
        'admin_set_admin', 'admin_set_kit_template_active', 'admin_set_library_item_active', 'admin_set_suspended',
        'admin_start_over', 'admin_update_kit_entry', 'admin_update_kit_template', 'admin_update_library_item',
        'admin_users', 'admin_waiting_people'],
  'the admin functions are the twelve this file tests and the thirteen 02800 and 02900 test');

-- Each refuses a signed-in non-admin.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_add_type('Test refused')$$, '42501', null, 'non-admin: admin_add_type');
select throws_ok($$select * from gear.admin_app_use()$$, '42501', null, 'non-admin: admin_app_use');
select throws_ok($$select gear.admin_create_invite('TEST refused')$$, '42501', null, 'non-admin: admin_create_invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', null, 'non-admin: admin_list_invites');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'non-admin: admin_list_types');
select throws_ok($$select gear.admin_rename_type('tent', 'Test refused')$$, '42501', null, 'non-admin: admin_rename_type');
select throws_ok($$select * from gear.admin_report()$$, '42501', null, 'non-admin: admin_report');
select throws_ok($$select gear.admin_revoke_invite(1)$$, '42501', null, 'non-admin: admin_revoke_invite');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', null, 'non-admin: admin_set_admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'ada'), '42501', null, 'non-admin: admin_set_suspended');
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'non-admin: admin_users');
select throws_ok($$select * from gear.admin_waiting_people()$$, '42501', null, 'non-admin: admin_waiting_people');
select tests.clear_authentication();

-- And anon.
select tests.authenticate_as_anon();
select throws_ok($$select gear.admin_add_type('Test refused')$$, '42501', null, 'anon: admin_add_type');
select throws_ok($$select * from gear.admin_app_use()$$, '42501', null, 'anon: admin_app_use');
select throws_ok($$select gear.admin_create_invite('TEST refused')$$, '42501', null, 'anon: admin_create_invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', null, 'anon: admin_list_invites');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'anon: admin_list_types');
select throws_ok($$select gear.admin_rename_type('tent', 'Test refused')$$, '42501', null, 'anon: admin_rename_type');
select throws_ok($$select * from gear.admin_report()$$, '42501', null, 'anon: admin_report');
select throws_ok($$select gear.admin_revoke_invite(1)$$, '42501', null, 'anon: admin_revoke_invite');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', null, 'anon: admin_set_admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'pat'), '42501', null, 'anon: admin_set_suspended');
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'anon: admin_users');
select throws_ok($$select * from gear.admin_waiting_people()$$, '42501', null, 'anon: admin_waiting_people');
select tests.clear_authentication();

-- Privacy, on the declared result columns: only these, for every admin function.
select is(
  (select array_agg(p.proname || ': ' || pg_catalog.pg_get_function_result(p.oid) order by p.proname collate "C")
   from pg_catalog.pg_proc p where p.pronamespace = 'gear'::regnamespace and p.proname like 'admin\_%'),
  array[
    'admin_add_kit_entry: void',
    'admin_add_kit_template: text',
    'admin_add_library_item: text',
    'admin_add_type: text',
    'admin_app_use: TABLE(profile_id uuid, app text, first_used_at timestamp with time zone)',
    'admin_check_start_over: integer',
    'admin_create_invite: text',
    'admin_list_invites: TABLE(invite_id integer, code text, note text, status text, created_at timestamp with time zone, created_by_name text, used_at timestamp with time zone, used_by_email text, revoked_at timestamp with time zone)',
    'admin_list_library_items: TABLE(key text, name text, type_key text, weight_g numeric, is_consumable boolean, is_active boolean, kit_count integer, gear_count integer)',
    'admin_list_types: TABLE(key text, name text, item_count integer)',
    'admin_move_kit_entry: void',
    'admin_remove_kit_entry: void',
    'admin_rename_type: void',
    'admin_report: TABLE(gear_user_count integer, active_7_day_count integer, active_30_day_count integer, suspended_count integer, admin_count integer, invite_pending_count integer, invite_used_count integer, item_count integer, kit_count integer, trip_count integer)',
    'admin_revoke_invite: void',
    'admin_set_admin: void',
    'admin_set_kit_template_active: void',
    'admin_set_library_item_active: void',
    'admin_set_suspended: void',
    'admin_start_over: void',
    'admin_update_kit_entry: void',
    'admin_update_kit_template: void',
    'admin_update_library_item: void',
    'admin_users: TABLE(profile_id uuid, email text, display_name text, is_admin boolean, is_suspended boolean, created_at timestamp with time zone, last_sign_in_at timestamp with time zone, item_count integer, kit_count integer, trip_count integer, last_change_at timestamp with time zone)',
    'admin_waiting_people: TABLE(profile_id uuid, email text, display_name text, signed_up_at timestamp with time zone, first_opened_at timestamp with time zone, last_sign_in_at timestamp with time zone)'
  ],
  'admin functions return only counts, dates, flags, emails, display names, invites, type names, app keys and library rows: no item, kit or trip name');

-- Privacy, on the rows: Pat's names never come back.
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
insert into forge.item (name) values ('TEST secret-item-name');
insert into forge.collection (collection_type_id, name)
select t.id, 'TEST secret-' || t.key || '-name' from forge.collection_type t where t.key in ('kit', 'trip');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_create_invite('TEST note');
select is((select count(*) from gear.admin_users() a where pg_catalog.row_to_json(a)::text like '%secret-%'), 0::bigint,
  'the user list holds no item, kit or trip name');
select is((select count(*) from gear.admin_report() a where pg_catalog.row_to_json(a)::text like '%secret-%'), 0::bigint,
  'nor does the report');
select is(
  (select count(*) from gear.admin_list_invites() a where pg_catalog.row_to_json(a)::text like '%secret-%')
  + (select count(*) from gear.admin_list_types() a where pg_catalog.row_to_json(a)::text like '%secret-%'),
  0::bigint, 'nor do the invite and type lists');
select is((select item_count || ',' || kit_count || ',' || trip_count from gear.admin_users() where profile_id = :'pat'::uuid),
  '1,1,1', 'while the counts do see Pat''s rows');
select tests.clear_authentication();

select * from finish();
rollback;
~~~

Create `supabase/tests/03400_app_use.test.sql` with exactly this content (overwrite the file if it is there).

~~~sql
-- v1.17 (spec 2026-12-28, section 4): Gear records its own use, and an admin
-- sees which apps each Gear user uses.
-- Fixture: Ada is an app admin who has finished setup. Sue is a suspended
-- admin (only a direct update can make one). Wes opens Gear with no invite.
-- Bea started in Campsites, then came to Gear. Tia's two apps share one
-- moment. Cam uses only Campsites.
begin;
select plan(20);

select tests.create_user('au-ada@example.test') as ada \gset
select tests.create_user('au-sue@example.test') as sue \gset
select tests.create_user('au-wes@example.test') as wes \gset
select tests.create_user('au-bea@example.test') as bea \gset
select tests.create_user('au-tia@example.test') as tia \gset
select tests.create_user('au-cam@example.test') as cam \gset
update public.profile set is_admin = true where id in (:'ada'::uuid, :'sue'::uuid);
insert into gear.profile_setting (profile_id) values (:'ada'::uuid);
insert into gear.profile_setting (profile_id, is_suspended) values (:'sue'::uuid, true);

-- Recording.
select tests.authenticate_as_anon();
select throws_ok($$select gear.record_use()$$, '42501', null, 'a visitor records nothing');
select tests.clear_authentication();
select set_config('request.jwt.claims', '{"role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', '', true);
set local role authenticated;
select throws_ok($$select gear.record_use()$$, '42501', 'you need to be signed in', 'nor does a caller with no user id');
select tests.clear_authentication();
select is((select count(*) from public.profile_app a where a.profile_id in (:'ada'::uuid, :'sue'::uuid, :'wes'::uuid, :'bea'::uuid, :'tia'::uuid, :'cam'::uuid)),
  0::bigint, 'signing up and finishing setup record nothing by themselves');
select tests.authenticate_as(:'wes'::uuid);
select lives_ok($$select gear.record_use()$$, 'someone with no invite opens Gear');
select throws_ok($$select * from public.profile_app$$, '42501', null, 'they can''t read the record');
select throws_ok(format($$select forge_private.record_app_use(%L, 'gear')$$, :'cam'), '42501', null, 'or record anyone else');
select tests.clear_authentication();
select results_eq(
  format($$select a.profile_id, a.app, a.first_used_at from public.profile_app a where a.profile_id in (%L, %L, %L, %L, %L, %L)$$, :'ada', :'sue', :'wes', :'bea', :'tia', :'cam'),
  format($$values (%L::uuid, 'gear'::text, now())$$, :'wes'),
  'it records them, in Gear, now, and nobody else');
update public.profile_app set first_used_at = now() - interval '2 days' where profile_id = :'wes'::uuid;
select tests.authenticate_as(:'wes'::uuid);
select lives_ok($$select gear.record_use()$$, 'they open it again');
select tests.clear_authentication();
select results_eq(
  format($$select a.app, a.first_used_at from public.profile_app a where a.profile_id = %L$$, :'wes'),
  $$values ('gear'::text, now() - interval '2 days')$$, 'and the first time is kept');

-- Reading.
insert into public.profile_app (profile_id, app, first_used_at) values
  (:'bea'::uuid, 'gear', now() - interval '1 day'), (:'bea'::uuid, 'campsites', now() - interval '9 days'),
  (:'bea'::uuid, 'test_third', now() - interval '4 days'),
  (:'tia'::uuid, 'gear', now() - interval '5 days'), (:'tia'::uuid, 'campsites', now() - interval '5 days'),
  (:'cam'::uuid, 'campsites', now() - interval '7 days');
select tests.authenticate_as(:'wes'::uuid);
select throws_ok($$select * from gear.admin_app_use()$$, '42501', 'only an app admin can do this', 'someone who isn''t an admin can''t see who uses what');
select tests.clear_authentication();
select tests.authenticate_as(:'sue'::uuid);
select throws_ok($$select * from gear.admin_app_use()$$, '42501', 'your access to Gear is paused', 'nor can a suspended admin');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select throws_ok($$select * from gear.admin_app_use()$$, '42501', null, 'nor can a visitor');
select tests.clear_authentication();

select tests.authenticate_as(:'ada'::uuid);
select is(
  (select array_agg(u.app order by u.ord) from gear.admin_app_use() with ordinality as u (profile_id, app, first_used_at, ord) where u.profile_id = :'bea'::uuid),
  array['campsites', 'test_third', 'gear'], 'an admin sees every app a Gear user uses, the one they started in first');
select is(
  (select u.first_used_at from gear.admin_app_use() u where u.profile_id = :'bea'::uuid and u.app = 'gear'),
  now() - interval '1 day', 'with the date of each');
select is(
  (select array_agg(u.app order by u.ord) from gear.admin_app_use() with ordinality as u (profile_id, app, first_used_at, ord) where u.profile_id = :'tia'::uuid),
  array['campsites', 'gear'], 'two apps from the same moment are in alphabetical order');
select is((select count(*) from gear.admin_app_use() where profile_id = :'wes'::uuid), 1::bigint, 'someone waiting for an invite is in it');
select is((select count(*) from gear.admin_app_use() where profile_id = :'cam'::uuid), 0::bigint, 'someone who never opened Gear is not');
select is(
  (select count(*) from (select u.profile_id, lag(u.profile_id) over (order by u.ord) as before, u.ord
                         from gear.admin_app_use() with ordinality as u (profile_id, app, first_used_at, ord)) x
   where x.before > x.profile_id), 0::bigint, 'each person''s rows are together');
select tests.clear_authentication();

-- Start over and leaving.
delete from gear.profile_setting where profile_id = :'ada'::uuid;
insert into public.profile_app (profile_id, app) values (:'ada'::uuid, 'gear');
select is((select count(*) from public.profile_app where profile_id = :'ada'::uuid), 1::bigint, 'the record doesn''t need a finished setup');
delete from auth.users where id = :'bea'::uuid;
select is((select count(*) from public.profile_app where profile_id = :'bea'::uuid), 0::bigint, 'deleting the account deletes the record');

select * from finish();
rollback;
~~~

Check the migrations apply, then roll back (a run that was interrupted may have applied them already, so what they make is dropped first):

```bash
{ echo 'begin; set local client_min_messages = warning; drop function if exists gear.record_use(), gear.admin_app_use(), forge_private.record_app_use(uuid, text); drop table if exists public.profile_app;'; cat supabase/migrations/20261230000100_create_profile_app.sql supabase/migrations/20261230000200_record_app_use.sql; echo 'rollback;'; } | psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -X -q; echo "migrations exit $?"
# expect: only the line "migrations exit 0"
```

- [ ] **Step 2: The README**

Copy the files out of the plan with this command; don't type them.

```bash
for p in README.md; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=39 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: one line: "64 README.md"
```

Create `README.md` with exactly this content (overwrite the file if it is there).

~~~md
# GearForge

A private, text-first gear list and trip packing planner for long-distance paddlers and backpackers. You keep your gear, group it into kits, and plan trips from those kits, with check-off and weights (total, base, worn and consumable).

GearForge is the first app built on [ForgeDB](https://github.com/Farmer-Forge/ForgeDB), the Farmer-Forge item model. It is built by a Ralph loop: one reviewed pull request per task, with a database gate, an app gate and a ratify step.

- Design spec: `docs/superpowers/specs/2026-11-15-gearforge-design.md` (v1), and `docs/superpowers/specs/2026-11-21-gearforge-v1.1-admin-design.md` (v1.1: the admin area, invites, and paging through gear)
- Glossary: `CONTEXT.md`
- Decisions: `docs/adr/`
- Look: `docs/superpowers/Design.md` (a dense prototyping look, for v1)

## ForgeDB version

**ForgeDB v0.3.0** (tag `v0.3.0`, commit `0000000`): v0.1.0 plus a quantity and trait values on every list entry (v0.2.0), the record of which apps a person uses (v0.3.0), and one admin rule (v0.2.1: `forge.is_current_user_admin()` asks `forge_private.is_app_admin()`). Its migrations and tests are copied byte for byte into `supabase/migrations/` and `supabase/tests/`, and are never edited here. To upgrade, copy the new files from a later tag. A GearForge migration sorts after every ForgeDB one it uses. ForgeDB's files up to v0.2.1 are named before `20261117000000`; its v0.3.0 file is `20261230000100_create_profile_app.sql`, because the shared hosted project refuses a version older than its newest.

## Schemas

| Schema | Owner | Holds |
|---|---|---|
| `public` | ForgeDB | `profile`, the shared identity, and `profile_app`, which apps each person uses. GearForge creates nothing here. |
| `forge`, `forge_private` | ForgeDB | The item model: households, vocabulary, items, lists (collections), list entries, check-off. |
| `gear` | GearForge | `profile_setting` (the weight unit, and the suspend flag), `invite`, `list_contents()`, `list_weight()`, `save_item()`, `redeem_invite()`, `record_use()`, and the `admin_*` functions. |

**The admin area (v1.1).** An app admin (ForgeDB's `public.profile.is_admin`) gets an Admin link: a report, the user list (make or remove admin, suspend or unsuspend), invites, and gear types. Every `gear.admin_*` function is `security definer`, checks `forge_private.is_app_admin()` before anything else, and returns counts and dates only, never anyone's items, kits or trips. During the beta, first-time setup needs a one-time invite link (`/sign-up?invite=<code>`), which the admin copies and sends; GearForge sends no email. Nothing uses Supabase's service role. The admin flag and the gear types are ForgeDB's, so they are shared by every app on the project built on ForgeDB.

**The library and starting again (v1.10).** Admins add, change, retire and restore library items (`/admin/library`) and ready-made kits and what they hold (`/admin/kits`), through the `gear.admin_*` functions; small kits inside kits are still set up by migration. The wizard offers a kit only when it, or one of its active small kits, holds an active library item. Anyone can **Run setup again** from Profile: the welcome form, then the ready-made kits on top of the gear they already have. An admin also gets **Start over** on Profile, which deletes their own gear (items, kits, trips, locations, photos and their history) and keeps their account, admin rights and name; it is refused while anyone else shares that gear. Design spec: `docs/superpowers/specs/2026-12-20-gearforge-library-admin-and-start-over-design.md`.

GearForge's vocabulary (gear types, traits, the `kit` and `trip` list kinds) is loaded by a migration, `20261117000200_create_gear_vocabulary.sql`, not by the seed. Weights are always stored in grams; the app shows them in the person's weight unit.

**A hosted project needs `forge` and `gear` in its exposed schemas** (Project Settings, Data API), as `supabase/config.toml` has them in `[api] schemas` locally. Never expose `forge_private`.

## Running it locally

You need Docker, the Supabase CLI and Node 22 or later.

```bash
supabase start                 # first time: starts the local stack
supabase db reset              # applies the migrations, then supabase/seed.sql
supabase test db               # the pgTAP suite: ForgeDB's tests, then GearForge's
npm ci
cp .env.example .env.local     # then fill in the API URL and anon key from `supabase status`
npm run dev                    # the app, on http://localhost:5173
```

`npm run lint`, `npm run typecheck` and `npm run build` are what the loop's app check runs, plus a headless browser check of the production build. `src/lib/database.types.ts` is generated from the local database (`supabase gen types typescript --local --schema public,forge,gear`); never edit it by hand.

## Dev logins

The seed (`supabase/seed.sql`, local only) makes four users, each with a dev-only password, and gives them sample data:

| Email | Dev password | What they have |
|---|---|---|
| `admin@gearforge.test` | `gearforge-admin` | An app admin with no gear, so the empty states show. The Admin pages show everyone. |
| `pat@gearforge.test` | `gearforge-pat` | 27 items, three kits (Base kit, and Cook kit holding Fuel bag), and two trips. Boundary Waters is part-ticked and has a worn rain jacket on the trip only. Imperial units. |
| `sam@gearforge.test` | `gearforge-sam` | A few items, Day kit holding Snack bag, and one trip. Metric units. Another household, so Pat and Sam never see each other's data. |
| `robin@gearforge.test` | `gearforge-robin` | The one to review with: 133 items from the library, in the Kayak float, Kayak race and Vehicle kits and their small kits. Some have their own name, brand and weight, and eight are still needed. Two trips (one part-packed), a locations tree, care tasks overdue and due soon, and three years of logbook entries. Dates are relative to the day the seed runs. Imperial units. |

The seed also makes two sample invites: one Sam used, and one pending, whose link works on a local stack: `/sign-up?invite=devPendingInvite000001`.

These passwords are for a local stack only. They are not secrets, and must never be used anywhere else.

## What v1.1 doesn't do

Sharing lists with other people, account deletion, trip snapshots (editing a kit changes past trips too), importing data, storage locations, and the hosted deploy (v1 spec, section 12). From v1.1 (its spec, section 8): anything that needs the service role (deleting accounts, banning at the login level, emailed invites), choosing fields for a new gear type, and page-view analytics.
~~~

- [ ] **Step 3: Verify Task 39**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. This task changes no page, so no browser check runs. Run the lines in order: the backfill line uses the test helpers, which the suite creates.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in supabase/migrations/20261230000100_create_profile_app.sql supabase/migrations/20261230000200_record_app_use.sql supabase/tests/00900_profile_app.test.sql supabase/tests/01000_gear_conventions.test.sql supabase/tests/01800_admin_privacy.test.sql supabase/tests/03400_app_use.test.sql README.md; do plan_match 39 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "7 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=43, Tests=1201", then "Result: PASS"   (the 1155 on main, ForgeDB's 24 in 00900, 2 more in 01800, and the 20 in 03400)
timeout 60 { echo "begin; set local client_min_messages = warning; select tests.create_user('bf-gear@example.test') as id \\gset"; echo "insert into forge.profile_setting (profile_id, created_at) values (:'id', now() - interval '4 days');"; for n in 1 2; do sed -n '/^-- begin backfill$/,/^-- end backfill$/p' supabase/migrations/20261230000200_record_app_use.sql; done; echo "select app || ' ' || (first_used_at = now() - interval '4 days') from public.profile_app where profile_id = :'id'; rollback;"; } | psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -X -q -t -A
# expect: exactly one line: "gear true"   (the backfill dates a person from when they first opened Gear, and a second run adds nothing)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select p.proname || ' ' || p.prosecdef || ' ' || p.provolatile::text || ' ' || (select string_agg(r || ':' || has_function_privilege(r, p.oid, 'execute'), ' ' order by n) from unnest(array['anon', 'authenticated']) with ordinality u(r, n)) from pg_proc p where p.pronamespace = 'gear'::regnamespace and p.proname in ('admin_app_use', 'record_use') order by p.proname"
# expect: two lines: "admin_app_use true s anon:false authenticated:true", "record_use true v anon:false authenticated:true"
for r in admin_app_use record_use; do curl -s -m 10 -w ' %{http_code}\n' -X POST "$SUPABASE_URL/rest/v1/rpc/$r" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $SUPABASE_ANON_KEY" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{}' | grep -oE '"code":"[0-9]+"| [0-9]+$'; done
# expect: four lines: "code":"42501" and 401, twice   (a visitor can call neither through the API)
TOKEN="$(curl -s -m 10 -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d '{"email":"pat@gearforge.test","password":"gearforge-pat"}' | sed -E 's/.*"access_token":"([^"]+)".*/\1/')"; for r in admin_app_use record_use; do curl -s -m 10 -w ' %{http_code}\n' -X POST "$SUPABASE_URL/rest/v1/rpc/$r" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $TOKEN" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{}' | grep -oE '"code":"[0-9]+"| [0-9]+$'; done
# expect: three lines: "code":"42501" and 403 for the list, then 204   (someone who isn't an admin can record themselves, and see nothing)
TOKEN="$(curl -s -m 10 -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d '{"email":"admin@gearforge.test","password":"gearforge-admin"}' | sed -E 's/.*"access_token":"([^"]+)".*/\1/')"; curl -s -m 10 -w ' %{http_code}\n' -X POST "$SUPABASE_URL/rest/v1/rpc/admin_app_use" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $TOKEN" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{}' | grep -oE ' [0-9]+$'
# expect: 200   (an admin can)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "delete from public.profile_app where profile_id = (select id from auth.users where email = 'pat@gearforge.test') returning app"
# expect: gear   (what Pat's call recorded, now removed)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/ forge/ docs/ src/ README.md package.json package-lock.json CONTEXT.md vercel.json index.html; echo "end of list"
# expect: nine lines: "M" and README.md, "M" and src/lib/database.types.ts, "A" and supabase/migrations/20261230000100_create_profile_app.sql, "A" and supabase/migrations/20261230000200_record_app_use.sql, "A" and supabase/tests/00900_profile_app.test.sql, "M" and supabase/tests/01000_gear_conventions.test.sql, "M" and supabase/tests/01800_admin_privacy.test.sql, "A" and supabase/tests/03400_app_use.test.sql, then "end of list"   (no other migration or test changes, and nothing in src/ but the generated types)
git diff "$(git merge-base main HEAD)" -- supabase/tests/01000_gear_conventions.test.sql supabase/tests/01800_admin_privacy.test.sql | grep -E '^-[^-]' | grep -vE "^-(  \('admin_waiting_people'\);|     and c\.relname <> 'profile'\),|  null, 'public holds no table, view or sequen|  null, 'no gear function is security definer |select plan\(28\);|  array\['admin_add_kit_entry', 'admin_add_kit_|  'the admin functions are the eleven this fil|  'admin functions return only counts, dates, )"; echo "removed lines exit $?"
# expect: only the line "removed lines exit 1"   (the two tests lose no line except the 8 that are written again with the new names or count)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
for f in $(ls supabase/migrations/*.sql | awk -F/ '$NF >= "20261117" && $NF != "20261230000100_create_profile_app.sql"'); do sed 's/--.*$//' "$f" | tr '\n' ' ' | tr ';' '\n' | tr 'A-Z' 'a-z' | grep -E '(create|alter|drop)( or replace)?( materialized)? (table|view|function|procedure|type|domain|sequence|extension)( if (not )?exists)? public\.|\bon (table |function |sequence |all tables in schema |all functions in schema |all sequences in schema |schema )?public\b|\bschema public\b|comment on [a-z ]+ public\.' | sed "s|^|$f: |"; done; echo "public grep done"
# expect: only the line "public grep done"   (ForgeDB's own file is left out by name; no GearForge migration statement, even one spread over several lines, creates, changes or grants anything in public; references to public.profile are fine)
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
grep -rn 'GearForge' src/ index.html | grep -vE '^[^:]+:[0-9]+:\s*(//|/?\*|\{/\*)'; echo "name check exit $?"
# expect: only the line "name check exit 1"   (no "GearForge" a person can read; comments keep it)
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e supabase/migrations/20261230000100_create_profile_app.sql -e supabase/migrations/20261230000200_record_app_use.sql -e supabase/tests/00900_profile_app.test.sql -e supabase/tests/01000_gear_conventions.test.sql -e supabase/tests/01800_admin_privacy.test.sql -e supabase/tests/03400_app_use.test.sql -e README.md; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [ ] **Step 4: Commit Task 39**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add supabase README.md src/lib/database.types.ts ralphloop/task.md
git commit -m "Task 39: Who uses Gear, in the database"
```

**QC (for Shawn, in the browser):**
- Nothing to see: no page changes.

---

## Task 40: Which apps people use, on the Users page

Spec section 3. Front end only.

> **For whoever merges this task's PR:** a merge puts it on the live site. It waits until Task 39's migrations are live on the hosted project, and then for the owner's preview and go. As soon as the PR opens, make it a draft and comment "Hold: waits for `20261230000200` on the hosted project, then the owner's go".

**Files:** Create `src/components/admin/AppNames.tsx`. Replace `src/auth/account.ts`, `src/lib/admin.ts`, `src/components/admin/WaitingPeople.tsx`, `src/pages/admin/AdminUsersPage.tsx`.

**Interfaces:** Consumes: `gear.record_use()`, `gear.admin_app_use()` and their generated types (Task 39); `loadWaitingPeople`, `WaitingPeople` (Task 38); `useLoad` (`src/lib/useLoad.ts`). Produces: `AppsByPerson` and `loadAppUse(): Promise<AppsByPerson>` (`src/lib/admin.ts`); `AppNames` (`src/components/admin/AppNames.tsx`); `WaitingPeople` now takes `apps: AppsByPerson | null`. Nothing later uses them yet.

- [ ] **Step 1: Record it, and show it**

These five files go in together: the page needs the load function and the component, and the section's new prop.

Copy the files out of the plan with this command; don't type them.

```bash
for p in src/auth/account.ts src/lib/admin.ts src/components/admin/AppNames.tsx src/components/admin/WaitingPeople.tsx src/pages/admin/AdminUsersPage.tsx; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=40 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 5 lines: "107 src/auth/account.ts", "216 src/lib/admin.ts", "13 src/components/admin/AppNames.tsx", "57 src/components/admin/WaitingPeople.tsx", "174 src/pages/admin/AdminUsersPage.tsx"
```

Create `src/auth/account.ts` with exactly this content (overwrite the file if it is there).

~~~ts
import { createContext, useContext } from 'react';
import { failOn } from '../lib/errors.ts';
import { supabase } from '../lib/supabase.ts';

export type WeightUnit = 'metric' | 'imperial';

// What every signed-in page knows about the person. isSetUp is false until
// first-time setup has created their gear.profile_setting row. isAdmin is
// ForgeDB's admin flag, asked through forge.is_current_user_admin() (nobody
// can read the flag itself). isSuspended is true while an admin has paused
// their GearForge access.
export type Account = {
  userId: string;
  email: string;
  displayName: string | null;
  weightUnit: WeightUnit;
  isSetUp: boolean;
  isAdmin: boolean;
  isSuspended: boolean;
};

export type AccountContextValue = Account & { refresh: () => Promise<void> };

export const AccountContext = createContext<AccountContextValue | null>(null);

export function useAccount(): AccountContextValue {
  const value = useContext(AccountContext);
  if (!value) throw new Error('useAccount() is only available inside RequireAuth');
  return value;
}

function asWeightUnit(value: string | null | undefined): WeightUnit {
  return value === 'metric' ? 'metric' : 'imperial';
}

// Who Gear's use was last recorded for, so moving between pages doesn't send
// it again. The database keeps the first time, so a repeat does no harm.
let recordedFor: string | null = null;

// Tells the database that this person uses Gear (spec 2026-12-28, section 4).
// Nothing waits for it and a failure never blocks a page: it goes to the
// console, and the next page tries again.
function recordUse(userId: string): void {
  if (recordedFor === userId) return;
  recordedFor = userId;
  const failed = (reason: unknown) => {
    if (recordedFor === userId) recordedFor = null;
    console.error("Couldn't record that you use Gear:", reason);
  };
  supabase.schema('gear').rpc('record_use').then(({ error }) => {
    if (error) failed(error.message);
  }, failed);
}

// Runs forge.ensure_profile() first, on every load: it creates the person's
// household the first time and repairs a missing default (ForgeDB README).
export async function loadAccount(userId: string, email: string): Promise<Account> {
  const ensured = await supabase.schema('forge').rpc('ensure_profile');
  if (ensured.error) throw new Error(ensured.error.message);
  recordUse(userId);
  const [profile, setting, admin] = await Promise.all([
    supabase.from('profile').select('display_name').eq('id', userId).maybeSingle(),
    supabase.schema('gear').from('profile_setting').select('weight_unit, is_suspended').eq('profile_id', userId).maybeSingle(),
    supabase.schema('forge').rpc('is_current_user_admin'),
  ]);
  if (profile.error) throw new Error(profile.error.message);
  if (setting.error) throw new Error(setting.error.message);
  if (admin.error) throw new Error(admin.error.message);
  return {
    userId,
    email,
    displayName: profile.data?.display_name ?? null,
    weightUnit: asWeightUnit(setting.data?.weight_unit),
    isSetUp: setting.data !== null,
    isAdmin: admin.data === true,
    isSuspended: setting.data?.is_suspended === true,
  };
}

// The display name and the weight unit, once set up (the profile page).
export async function saveAccount(account: Account, displayName: string, weightUnit: WeightUnit): Promise<void> {
  const name = displayName.trim() === '' ? null : displayName.trim();
  const profile = await supabase.from('profile').update({ display_name: name }).eq('id', account.userId);
  if (profile.error) throw new Error(profile.error.message);
  const updated = await supabase
    .schema('gear')
    .from('profile_setting')
    .update({ weight_unit: weightUnit })
    .eq('profile_id', account.userId);
  if (updated.error) throw new Error(updated.error.message);
}

// First-time setup. gear.redeem_invite() checks the invite code (an admin
// may have none), uses it up and creates the settings row, all in one
// transaction; a refused invite is a DbError with code 42501, and then
// nothing has changed. After that it saves the name and unit as the profile
// page does.
export async function setUpAccount(
  account: Account,
  inviteCode: string | null,
  displayName: string,
  weightUnit: WeightUnit,
): Promise<void> {
  const redeemed = await supabase.schema('gear').rpc('redeem_invite', { p_code: inviteCode ?? '' });
  failOn(redeemed.error);
  await saveAccount(account, displayName, weightUnit);
}
~~~

Create `src/lib/admin.ts` with exactly this content (overwrite the file if it is there).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// The admin area's data (spec 2026-11-21). Every call is a gear.admin_*
// function, which refuses anyone but an app admin on the server. None of them
// returns the name or contents of anyone's items, kits or trips.

export type AdminUser = {
  profileId: string;
  email: string;
  displayName: string | null;
  isAdmin: boolean;
  isSuspended: boolean;
  createdAt: string;
  lastSignInAt: string | null;
  itemCount: number;
  kitCount: number;
  tripCount: number;
  lastChangeAt: string | null;
};

// Someone who has opened Gear signed in but hasn't finished setup (spec
// 2026-12-28, section 3).
export type WaitingPerson = {
  profileId: string;
  email: string;
  displayName: string | null;
  signedUpAt: string;
  firstOpenedAt: string;
  lastSignInAt: string | null;
};

// Which apps each Gear user uses, by person, the one they started in first.
export type AppsByPerson = Map<string, string[]>;

export type AdminReport = {
  gearUserCount: number;
  active7DayCount: number;
  active30DayCount: number;
  suspendedCount: number;
  adminCount: number;
  invitePendingCount: number;
  inviteUsedCount: number;
  itemCount: number;
  kitCount: number;
  tripCount: number;
};

export type InviteStatus = 'pending' | 'used' | 'revoked';

export type Invite = {
  id: number;
  code: string | null;
  note: string | null;
  status: InviteStatus;
  createdAt: string;
  createdByName: string | null;
  usedAt: string | null;
  usedByEmail: string | null;
  revokedAt: string | null;
};

export type AdminType = { key: string; name: string; itemCount: number };

const gear = () => supabase.schema('gear');

// Everyone who uses GearForge (has finished setup), by email.
export async function loadAdminUsers(): Promise<AdminUser[]> {
  const { data, error } = await gear().rpc('admin_users');
  failOn(error);
  return (data ?? []).map((u) => ({
    profileId: u.profile_id,
    email: u.email,
    displayName: (u.display_name as string | null) ?? null,
    isAdmin: u.is_admin,
    isSuspended: u.is_suspended,
    createdAt: u.created_at,
    lastSignInAt: (u.last_sign_in_at as string | null) ?? null,
    itemCount: u.item_count,
    kitCount: u.kit_count,
    tripCount: u.trip_count,
    lastChangeAt: (u.last_change_at as string | null) ?? null,
  }));
}

// Everyone stopped at the invite, the newest first. Admins aren't in it.
// Anyone can sign up and give themselves a blank name, so a blank one counts
// as none: the page then shows the email.
export async function loadWaitingPeople(): Promise<WaitingPerson[]> {
  const { data, error } = await gear().rpc('admin_waiting_people');
  failOn(error);
  return (data ?? []).map((p) => ({
    profileId: p.profile_id,
    email: p.email,
    displayName: (p.display_name as string | null)?.trim() || null,
    signedUpAt: p.signed_up_at,
    firstOpenedAt: p.first_opened_at,
    lastSignInAt: (p.last_sign_in_at as string | null) ?? null,
  }));
}

const APP_NAMES = new Map([
  ['campsites', 'Campsites'],
  ['gear', 'Gear'],
]);

// The rows come with each person's apps together, in order of first use. An
// app this page doesn't know shows as its key (spec 2026-12-28, section 4).
export async function loadAppUse(): Promise<AppsByPerson> {
  const { data, error } = await gear().rpc('admin_app_use');
  failOn(error);
  const apps: AppsByPerson = new Map();
  for (const row of data ?? []) {
    const name = APP_NAMES.get(row.app) ?? row.app;
    apps.set(row.profile_id, [...(apps.get(row.profile_id) ?? []), name]);
  }
  return apps;
}

// A person's last activity: their last sign-in or their last change to an
// item or list, whichever is newer (spec section 6). null if neither.
export function lastActivity(user: AdminUser): string | null {
  const times = [user.lastSignInAt, user.lastChangeAt].filter((t): t is string => t !== null);
  if (times.length === 0) return null;
  return times.reduce((a, b) => (new Date(a) >= new Date(b) ? a : b));
}

// Most recently active first; never-active people last.
export function byLastActivity(users: AdminUser[]): AdminUser[] {
  const time = (u: AdminUser) => {
    const t = lastActivity(u);
    return t === null ? -Infinity : new Date(t).getTime();
  };
  return [...users].sort((a, b) => time(b) - time(a) || a.email.localeCompare(b.email));
}

export async function loadAdminReport(): Promise<AdminReport> {
  const { data, error } = await gear().rpc('admin_report');
  failOn(error);
  const r = data?.[0];
  if (!r) throw new Error('The report returned no row.');
  return {
    gearUserCount: r.gear_user_count,
    active7DayCount: r.active_7_day_count,
    active30DayCount: r.active_30_day_count,
    suspendedCount: r.suspended_count,
    adminCount: r.admin_count,
    invitePendingCount: r.invite_pending_count,
    inviteUsedCount: r.invite_used_count,
    itemCount: r.item_count,
    kitCount: r.kit_count,
    tripCount: r.trip_count,
  };
}

export async function setUserAdmin(profileId: string, isAdmin: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_set_admin', { p_profile_id: profileId, p_is_admin: isAdmin });
  failOn(error);
}

export async function setUserSuspended(profileId: string, isSuspended: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_set_suspended', { p_profile_id: profileId, p_is_suspended: isSuspended });
  failOn(error);
}

// Every invite, newest first. The code is there only while it is pending.
export async function loadInvites(): Promise<Invite[]> {
  const { data, error } = await gear().rpc('admin_list_invites');
  failOn(error);
  return (data ?? []).map((i) => ({
    id: i.invite_id,
    code: (i.code as string | null) ?? null,
    note: (i.note as string | null) ?? null,
    status: i.status === 'used' || i.status === 'revoked' ? i.status : 'pending',
    createdAt: i.created_at,
    createdByName: (i.created_by_name as string | null) ?? null,
    usedAt: (i.used_at as string | null) ?? null,
    usedByEmail: (i.used_by_email as string | null) ?? null,
    revokedAt: (i.revoked_at as string | null) ?? null,
  }));
}

// Returns the new invite's code.
export async function createInvite(note: string): Promise<string> {
  const { data, error } = await gear().rpc('admin_create_invite', { p_note: note.trim() });
  failOn(error);
  return data!;
}

export async function revokeInvite(id: number): Promise<void> {
  const { error } = await gear().rpc('admin_revoke_invite', { p_invite_id: id });
  failOn(error);
}

// The link an admin sends: sign-up keeps the code through to setup.
export function inviteLink(code: string): string {
  return `${window.location.origin}/sign-up?invite=${encodeURIComponent(code)}`;
}

export async function loadAdminTypes(): Promise<AdminType[]> {
  const { data, error } = await gear().rpc('admin_list_types');
  failOn(error);
  return (data ?? []).map((t) => ({ key: t.key, name: t.name, itemCount: t.item_count }));
}

// Returns the new type's key.
export async function addType(name: string): Promise<string> {
  const { data, error } = await gear().rpc('admin_add_type', { p_name: name.trim() });
  failOn(error);
  return data!;
}

export async function renameType(key: string, name: string): Promise<void> {
  const { error } = await gear().rpc('admin_rename_type', { p_key: key, p_name: name.trim() });
  failOn(error);
}
~~~

Create `src/components/admin/AppNames.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
// The apps a person uses, in order of first use, and below them the one they
// started in when there is more than one (spec 2026-12-28, section 4). A dash
// when that isn't known. The user list has no room for another column, so it
// shows them under the person, labelled.
export default function AppNames({ names, isLabelled = false }: { names: string[] | undefined; isLabelled?: boolean }) {
  const list = names && names.length > 0 ? names.join(', ') : '—';
  return (
    <>
      <div className={isLabelled ? 'text-gray-500' : undefined}>{isLabelled ? `Apps: ${list}` : list}</div>
      {names && names.length > 1 && <div className="text-gray-500">started in {names[0]}</div>}
    </>
  );
}
~~~

Create `src/components/admin/WaitingPeople.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { loadWaitingPeople, type AppsByPerson } from '../../lib/admin.ts';
import { formatDay } from '../../lib/dates.ts';
import { useLoad } from '../../lib/useLoad.ts';
import Alert from '../ui/Alert.tsx';
import ButtonLink from '../ui/ButtonLink.tsx';
import AppNames from './AppNames.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../ui/Table.tsx';

// People who signed in to Gear without finishing setup, so an admin can send
// them an invite (spec 2026-12-28, section 3). It loads by itself: if it
// fails, the user list below still works, and the other way round. It shows
// nothing while it loads and when nobody is waiting. apps is the page's, null
// until it loads or if it can't.
export default function WaitingPeople({ apps }: { apps: AppsByPerson | null }) {
  const { state } = useLoad(loadWaitingPeople);
  if (state.status === 'loading') return null;
  if (state.status === 'error') {
    return <Alert tone="danger">The people waiting for an invite couldn't be loaded: {state.error}</Alert>;
  }
  if (state.data.length === 0) return null;
  return (
    <section aria-labelledby="waiting-heading" className="space-y-4">
      <h2 id="waiting-heading" className="font-display text-2xl text-gray-900">
        Waiting for an invite
      </h2>
      <p className="text-sm text-gray-500">
        They signed up but haven't used an invite. Create one on the Invites page and send them the link.
      </p>
      <Table>
        <THead>
          <Th>Person</Th>
          <Th>Apps</Th>
          <Th>Signed up</Th>
          <Th>First opened Gear</Th>
          <Th>Last sign-in</Th>
        </THead>
        <TBody>
          {state.data.map((p) => (
            <Tr key={p.profileId}>
              <Td>
                <div className="text-gray-900">{p.displayName ?? p.email}</div>
                {p.displayName && <div className="text-gray-500">{p.email}</div>}
              </Td>
              <Td>
                <AppNames names={apps?.get(p.profileId)} />
              </Td>
              <Td>{formatDay(p.signedUpAt)}</Td>
              <Td>{formatDay(p.firstOpenedAt)}</Td>
              <Td>{formatDay(p.lastSignInAt)}</Td>
            </Tr>
          ))}
        </TBody>
      </Table>
      <ButtonLink to="/admin/invites">Go to Invites</ButtonLink>
    </section>
  );
}
~~~

Create `src/pages/admin/AdminUsersPage.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { useState } from 'react';
import { useAccount } from '../../auth/account.ts';
import AppNames from '../../components/admin/AppNames.tsx';
import WaitingPeople from '../../components/admin/WaitingPeople.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { loadAdminUsers, loadAppUse, setUserAdmin, setUserSuspended, type AdminUser } from '../../lib/admin.ts';
import { formatDay } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';

type Change = { user: AdminUser; kind: 'admin' | 'suspend'; value: boolean };

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

function nameOf(user: AdminUser): string {
  return user.displayName ?? user.email;
}

// What the confirm dialog says for each change.
function describe(change: Change): { title: string; body: string; label: string; isDestructive: boolean } {
  const name = nameOf(change.user);
  if (change.kind === 'admin' && change.value) {
    return {
      title: `Make ${name} an admin?`,
      body: 'An admin sees every user, creates invites, suspends people and changes gear types. Admins never see anyone’s gear, kits or trips. The admin flag is shared with every app on this project built on ForgeDB.',
      label: 'Make admin',
      isDestructive: false,
    };
  }
  if (change.kind === 'admin') {
    return { title: `Remove admin from ${name}?`, body: 'They keep their own gear and lose the admin pages.', label: 'Remove admin', isDestructive: true };
  }
  if (change.value) {
    return {
      title: `Suspend ${name}?`,
      body: 'They will see only “Your access to Gear is paused” until you unsuspend them. Their gear, kits and trips are kept.',
      label: 'Suspend',
      isDestructive: true,
    };
  }
  return { title: `Unsuspend ${name}?`, body: 'They get their Gear access back.', label: 'Unsuspend', isDestructive: false };
}

// Everyone who uses GearForge (spec 2026-11-21, section 5): their flags,
// dates and counts, with Make admin / Remove admin and Suspend / Unsuspend.
// Nobody can change their own flags here, an admin can't be suspended, and a
// suspended person can't be made an admin (decisions file, D25). People who
// opened Gear without an invite are listed above them (spec 2026-12-28). Which
// apps people use loads by itself: without it, both lists show a dash.
export default function AdminUsersPage() {
  const { userId } = useAccount();
  const { state, reload } = useLoad(loadAdminUsers);
  const { state: appUse } = useLoad(loadAppUse);
  const apps = appUse.status === 'ready' ? appUse.data : null;
  const [change, setChange] = useState<Change | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function apply(next: Change) {
    setBusy(true);
    setError(null);
    try {
      if (next.kind === 'admin') await setUserAdmin(next.user.profileId, next.value);
      else await setUserSuspended(next.user.profileId, next.value);
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
      setChange(null);
    }
  }

  const dialog = change ? describe(change) : null;

  return (
    <div className="space-y-4">
      <PageHeader title="Users" back={BACK} />
      <WaitingPeople apps={apps} />
      <p className="text-sm text-gray-500">
        Everyone who uses Gear. You see counts and dates, never anyone’s gear. An admin can’t be suspended: remove
        their admin flag first.
      </p>
      {error && <Alert tone="danger">Couldn't change that: {error}</Alert>}
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The users couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <Table>
          <THead>
            <Th>Person</Th>
            <Th>Joined</Th>
            <Th>Last sign-in</Th>
            <Th numeric>Items</Th>
            <Th numeric>Kits</Th>
            <Th numeric>Trips</Th>
            <Th>Last change</Th>
            <Th />
          </THead>
          <TBody>
            {state.data.map((u) => {
              const isSelf = u.profileId === userId;
              return (
                <Tr key={u.profileId}>
                  <Td>
                    <div className="text-gray-900">
                      {nameOf(u)}
                      {isSelf && <span className="text-gray-500"> (you)</span>}
                    </div>
                    {u.displayName && <div className="text-gray-500">{u.email}</div>}
                    <AppNames names={apps?.get(u.profileId)} isLabelled />
                    <div className="mt-1 flex flex-wrap gap-2">
                      {u.isAdmin && <Badge tone="accent">admin</Badge>}
                      {u.isSuspended && <Badge tone="warning">suspended</Badge>}
                    </div>
                  </Td>
                  <Td>{formatDay(u.createdAt)}</Td>
                  <Td>{formatDay(u.lastSignInAt)}</Td>
                  <Td numeric>{u.itemCount}</Td>
                  <Td numeric>{u.kitCount}</Td>
                  <Td numeric>{u.tripCount}</Td>
                  <Td>{formatDay(u.lastChangeAt)}</Td>
                  <Td>
                    {!isSelf && (
                      <div className="flex flex-wrap gap-2">
                        {!u.isSuspended && (
                          <Button disabled={busy} onClick={() => setChange({ user: u, kind: 'admin', value: !u.isAdmin })}>
                            {u.isAdmin ? 'Remove admin' : 'Make admin'}
                          </Button>
                        )}
                        {!u.isAdmin && (
                          <Button
                            variant={u.isSuspended ? 'secondary' : 'danger'}
                            disabled={busy}
                            onClick={() => setChange({ user: u, kind: 'suspend', value: !u.isSuspended })}
                          >
                            {u.isSuspended ? 'Unsuspend' : 'Suspend'}
                          </Button>
                        )}
                      </div>
                    )}
                  </Td>
                </Tr>
              );
            })}
          </TBody>
        </Table>
      )}
      <ConfirmDialog
        open={change !== null}
        title={dialog?.title ?? ''}
        confirmLabel={dialog?.label ?? ''}
        isDestructive={dialog?.isDestructive ?? false}
        busy={busy}
        onCancel={() => setChange(null)}
        onConfirm={() => {
          if (change) void apply(change);
        }}
      >
        {dialog?.body}
      </ConfirmDialog>
    </div>
  );
}
~~~

- [ ] **Step 2: Verify Task 40**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The app-use check makes its own accounts and deletes them. The earlier browser checks come from the archived plans on `main` and delete what they add. Run these lines one after another, never side by side: some of the checks count rows.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/auth/account.ts src/lib/admin.ts src/components/admin/AppNames.tsx src/components/admin/WaitingPeople.tsx src/pages/admin/AdminUsersPage.tsx; do plan_match 40 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "5 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=43, Tests=1201", then "Result: PASS"   (the same suite as after Task 39)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/ forge/ docs/ README.md src/lib/database.types.ts package.json package-lock.json CONTEXT.md vercel.json index.html; echo "end of list"
# expect: only the line "end of list"   (front end only: no migration, test, seed, config, doc, generated type or package changes)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/app-use-check.mjs <<'EOF'
// Which apps people use (Task 40), against the build in dist/ and the local stack. It uses its own accounts,
// check-apps-<run>-…@gearforge.test, and deletes them at the start and at the end. Runs with a different CHECK_RUN
// (two digits) can go side by side.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';
const { serveSpa } = await import(pathToFileURL(`${process.cwd()}/ralphloop/serve-spa.mjs`).href);
const { chromium } = createRequire(import.meta.url)('playwright');
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-v', 'ON_ERROR_STOP=1', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail && !pass ? ` (${detail})` : ''}`);
const RUN = (process.env.CHECK_RUN ?? '01').replace(/\D/g, '').padStart(2, '0').slice(-2);
const mail = (who) => `check-apps-${RUN}-${who}@gearforge.test`;
const SECRET = 'check-first';
const clean = () => sql(`delete from auth.users where email like 'check-apps-${RUN}-%@gearforge.test'`);
const field = (page, name) => page.getByLabel(name, { exact: true });
const button = (page, name) => page.getByRole('button', { name, exact: true });
const seen = (locator) => locator.first().waitFor({ timeout: 5000 }).then(() => true, () => false);
const fits = (page) => page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth);
const section = (page) => page.getByRole('region', { name: 'Waiting for an invite', exact: true });
const users = (page) => page.getByRole('table').last();
const idOf = (who) => `(select id from auth.users where email = '${mail(who)}')`;
const used = (who) => sql(`select coalesce(string_agg(app, ',' order by app), 'none') from public.profile_app where profile_id = ${idOf(who)}`);
async function until(read, want) {
  for (let i = 0; i < 25 && read() !== want; i += 1) await new Promise((r) => setTimeout(r, 200));
  return read();
}
// Someone who has finished setup.
function person(who) {
  sql(`insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change, email_change_token_current, phone_change, phone_change_token, reauthentication_token) values (gen_random_uuid(), '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', '${mail(who)}', extensions.crypt('${SECRET}', extensions.gen_salt('bf')), now(), '{"provider":"email","providers":["email"]}', '{}', now(), now(), '', '', '', '', '', '', '', '')`);
  sql(`insert into gear.profile_setting (profile_id) values (${idOf(who)})`);
}
const uses = (who, app, days) => sql(`insert into public.profile_app (profile_id, app, first_used_at) values (${idOf(who)}, '${app}', now() - interval '${days} days')`);
clean();
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
async function newPage(viewport = { width: 1440, height: 900 }) {
  const page = await (await browser.newContext({ viewport })).newPage();
  page.setDefaultTimeout(5000);
  return page;
}
async function admin(viewport) {
  return signIn(await newPage(viewport), 'admin@gearforge.test', 'gearforge-admin');
}
async function signIn(page, email, secret) {
  await page.goto(`${url}/sign-in`);
  await field(page, 'Email').fill(email);
  await field(page, 'Password').fill(secret);
  await button(page, 'Sign in').click();
  await button(page, 'Sign out').waitFor();
  return page;
}
// Admin users, once the user list is there and nothing is loading.
async function openUsers(page) {
  await page.goto(`${url}/admin/users`);
  await page.getByRole('row', { name: /\(you\)/ }).waitFor();
  await page.waitForLoadState('networkidle');
}
// A person's apps: the lines of the Apps cell in the waiting list, or the lines under them in the user list.
async function apps(table, who, inUserList = false) {
  const row = table.getByRole('row', { name: new RegExp(mail(who)) });
  if (!(await seen(row))) return 'no row';
  if (inUserList) return (await row.getByRole('cell').first().locator('div').filter({ hasText: /^(Apps: |started in )/ }).allTextContents()).join(' / ');
  const cell = row.getByRole('cell').nth(1);
  const lines = await cell.locator('div').allTextContents();
  return (lines.length ? lines : [await cell.textContent()]).join(' / ');
}
const refuse = (r) => (r.request().method() === 'OPTIONS'
  ? r.fallback()
  : r.fulfill({ status: 500, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': '*' }, body: '{"message":"CHECK broke","code":"XX000"}' }));
try {
  // Recording.
  const wes = await newPage();
  await wes.goto(`${url}/sign-up`);
  await field(wes, 'Email').fill(mail('wes'));
  await field(wes, 'Password').fill(SECRET);
  await button(wes, 'Create account').click();
  ok('someone with no invite stops at "Invite only"', await seen(wes.getByRole('heading', { level: 1, name: 'Invite only' })), wes.url());
  const recorded = await until(() => used('wes'), 'gear');
  ok('and opening Gear is recorded', recorded === 'gear', recorded);

  person('nia');
  const nia = await newPage();
  let calls = 0;
  nia.on('request', (r) => { if (r.method() === 'POST' && r.url().endsWith('/rpc/record_use')) calls += 1; });
  await signIn(nia, mail('nia'), SECRET);
  for (const name of ['Trips', 'Kits', 'Logbook']) {
    await nia.getByRole('link', { name, exact: true }).first().click();
    await nia.getByRole('heading', { level: 1, name }).waitFor();
    await nia.waitForLoadState('networkidle');
  }
  ok('moving between pages records it once', calls === 1, String(calls));

  // A failure never blocks the page, and the next page tries again.
  person('fay');
  const fay = await newPage();
  const said = [];
  fay.on('console', (m) => { if (m.type() === 'error') said.push(m.text()); });
  await fay.route('**/rpc/record_use', refuse);
  await signIn(fay, mail('fay'), SECRET);
  await fay.getByRole('link', { name: 'Trips', exact: true }).first().click();
  ok('when it can\'t be recorded, the pages still open', await seen(fay.getByRole('heading', { level: 1, name: 'Trips' })));
  ok('the console says so', said.some((t) => t.startsWith("Couldn't record that you use Gear:")), said.join(' | '));
  ok('and nothing is recorded', used('fay') === 'none', used('fay'));
  await fay.unroute('**/rpc/record_use');
  await fay.getByRole('link', { name: 'Kits', exact: true }).first().click();
  const again = await until(() => used('fay'), 'gear');
  ok('the next page tries again', again === 'gear', again);

  // What an admin sees.
  person('bea');
  uses('bea', 'gear', 2);
  uses('bea', 'campsites', 9);
  person('gus');
  uses('gus', 'gear', 9);
  uses('gus', 'test_third', 5);
  uses('gus', 'campsites', 2);
  person('dot');
  const ada = await admin();
  await openUsers(ada);
  ok('someone waiting shows the app they use', (await apps(section(ada), 'wes')) === 'Gear', await apps(section(ada), 'wes'));
  uses('wes', 'campsites', 3);
  await openUsers(ada);
  ok('and where they started, once they use two', (await apps(section(ada), 'wes')) === 'Campsites, Gear / started in Campsites', await apps(section(ada), 'wes'));
  ok('one app is just its name', (await apps(users(ada), 'nia', true)) === 'Apps: Gear', await apps(users(ada), 'nia', true));
  ok('someone who started in Campsites shows both, and where they started', (await apps(users(ada), 'bea', true)) === 'Apps: Campsites, Gear / started in Campsites', await apps(users(ada), 'bea', true));
  ok('the order is the order they started in, and an app the page doesn\'t know shows as its key', (await apps(users(ada), 'gus', true)) === 'Apps: Gear, test_third, Campsites / started in Gear', await apps(users(ada), 'gus', true));
  ok('nothing recorded is a dash', (await apps(users(ada), 'dot', true)) === 'Apps: —', await apps(users(ada), 'dot', true));
  await ada.route('**/rpc/admin_app_use', refuse);
  await openUsers(ada);
  ok('when the apps can\'t be loaded, both lists still work, with dashes', (await apps(section(ada), 'wes')) === '—' && (await apps(users(ada), 'bea', true)) === 'Apps: —' && (await users(ada).getByRole('button', { name: 'Make admin' }).count()) > 0);
  await ada.unroute('**/rpc/admin_app_use');
  const phone = await admin({ width: 390, height: 844 });
  await openUsers(phone);
  ok('the page fits a phone', (await apps(section(phone), 'wes')).startsWith('Campsites, Gear') && (await fits(phone)));
  if (process.env.SHOTS) {
    await openUsers(ada);
    await ada.screenshot({ path: `${process.env.SHOTS}/apps-desk.png`, fullPage: true });
    await phone.screenshot({ path: `${process.env.SHOTS}/apps-phone.png` });
  }
} catch (err) {
  ok('the check ran to the end', false, String(err?.message ?? err).split('\n').slice(0, 3).join(' '));
} finally {
  await browser.close();
  server.close();
  clean();
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 120 node /tmp/gf-checks/app-use-check.mjs; echo "app-use check exit $?"
# expect: 16 PASS lines and no FAIL line, then "app-use check exit 0"
git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.16.md" | awk 'index($0, "cat > /tmp/gf-checks/waiting-check.mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed "s/')} | Mar 4, 2026/')} | Gear | Mar 4, 2026/" > /tmp/gf-checks/waiting-check.mjs; grep -c "| Gear | Mar 4" /tmp/gf-checks/waiting-check.mjs; timeout 120 node /tmp/gf-checks/waiting-check.mjs | cut -c1-4 | sort | uniq -c | awk '{ print $1, $2 }'
# expect: two lines: "1", then "15 PASS"   (Task 38's check, with one swap for the new column)
git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.13.md" | awk 'index($0, "cat > /tmp/gf-checks/v113.sed <<") { f = 1; next } f && /^EOF$/ { exit } f' > /tmp/gf-checks/v113.sed; wc -l < /tmp/gf-checks/v113.sed
# expect: 15   (the swaps Task 33 needed for the earlier checks below)
MB="$(git merge-base main HEAD)"; for x in task-v1.14.md:reset-check task-v1.15.md:delete-check; do n="${x#*:}"; git show "$MB:ralphloop/archive/${x%%:*}" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > "/tmp/gf-checks/$n.mjs"; timeout 120 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; done
# expect: two lines: "reset-check exit 0 28 0", "delete-check exit 0 22 0"   (exit code, PASS count, FAIL count: Task 34's and Task 36's checks)
MB="$(git merge-base main HEAD)"; timeout 60 psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -c "delete from gear.invite where note like 'CHECK %'; delete from auth.users where email like 'check-invite-%@gearforge.test' or email = 'check-admin-invite@gearforge.test'; delete from forge.type_trait where type_id in (select id from forge.type where key like 'check\_%'); delete from forge.type where key like 'check\_%'"; for n in admin-check setup-check setup-again-check; do git show "$MB:ralphloop/archive/task-v1.10.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/div\.bg-gray-50\.border-y/div.bg-gray-100.border-y-2/g' -e 's/\(getByText(.Nothing logged yet\..)\)\.count()) === 1/\1.waitFor({ timeout: 10000 }).then(() => 1, () => 0)) === 1/g' -e 's/GearForge is invite-only during the beta\./Gear is invite-only during the beta./' -e 's/Welcome to GearForge/Welcome to Gear/g' -e 's/Your access to GearForge is paused/Your access to Gear is paused/' -e "s/tbody tr td:first-child')\.allTextContents/tbody tr td:first-child a').allTextContents/g" -e "s/dueRows\.first()\.locator('td')\.first()/dueRows.first().locator('td a').first()/" -e "s/\(one\|again\|three\)\.waitForURL('\*\*\/gear'/\1.waitForURL('**\/kits\/start'/" -e "s/path(\(one\|again\|three\)) === '\/gear'/path(\1) === '\/kits\/start'/" -e "s#const hrefs = await pat\.locator('tbody tr td:first-child a')#await pat.getByRole('button', { name: 'CHECK twin ×2' }).click(); &#" -e "s#Object\.assign(shown, await page\.getByRole('row')\.evaluateAll((all) => Object\.fromEntries(all\.slice(1)\.map(#while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); Object.assign(shown, await page.getByRole('row').evaluateAll((all) => Object.fromEntries(all.slice(1).filter((r) => r.querySelector('a')).map(#" -e "s#(await page\.getByRole('row')\.count()) === promised + 1#(await (async () => { while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); return page.locator('tbody tr td:first-child a').count(); })()) === promised#" -e 's/offset=1000/id=lt\\./g' -e "s/fresh\.waitForURL('\*\*\/gear'/fresh.waitForURL('**\/kits\/start'/" -e "s/path(fresh) === '\/gear'/path(fresh) === '\/kits\/start'/" -e "/check_bear_canister/s/=== '4'/=== '11'/" -f /tmp/gf-checks/v113.sed > "/tmp/gf-checks/$n.mjs"; timeout 300 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done; timeout 60 psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -c "delete from gear.invite where note like 'CHECK %'; delete from auth.users where email like 'check-invite-%@gearforge.test' or email = 'check-admin-invite@gearforge.test'; delete from forge.type_trait where type_id in (select id from forge.type where key like 'check\_%'); delete from forge.type where key like 'check\_%'"
# expect: three lines: "admin-check exit 0 20 0", "setup-check exit 0 20 0", "setup-again-check exit 0 20 0"   (Task 11's, Task 10's and Task 30's checks, with the swaps D208 lists)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from auth.users where email like 'check-%@gearforge.test') || ',' || (select count(*) from gear.invite where note like 'CHECK %') || ',' || (select count(*) from forge.type where key like 'check\\_%') || ',' || (select count(*) from public.profile where is_admin) || ',' || (select count(*) from gear.profile_setting where is_suspended) || ',' || (select count(*) from public.profile_app where app <> 'gear')"
# expect: 0,0,0,1,0,0   (nothing left by any check, and Pat and Sam are as the seed has them)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
for f in $(ls supabase/migrations/*.sql | awk -F/ '$NF >= "20261117" && $NF != "20261230000100_create_profile_app.sql"'); do sed 's/--.*$//' "$f" | tr '\n' ' ' | tr ';' '\n' | tr 'A-Z' 'a-z' | grep -E '(create|alter|drop)( or replace)?( materialized)? (table|view|function|procedure|type|domain|sequence|extension)( if (not )?exists)? public\.|\bon (table |function |sequence |all tables in schema |all functions in schema |all sequences in schema |schema )?public\b|\bschema public\b|comment on [a-z ]+ public\.' | sed "s|^|$f: |"; done; echo "public grep done"
# expect: only the line "public grep done"   (ForgeDB's own file is left out by name; no GearForge migration statement, even one spread over several lines, creates, changes or grants anything in public; references to public.profile are fine)
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
grep -rn 'GearForge' src/ index.html | grep -vE '^[^:]+:[0-9]+:\s*(//|/?\*|\{/\*)'; echo "name check exit $?"
# expect: only the line "name check exit 1"   (no "GearForge" a person can read; comments keep it)
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
{ grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\bshadow(?:-(?:sm|md|lg|xl|2xl|inner))?(?![-\w])' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/
  grep -rnE 'fonts\.(googleapis|gstatic)\.com' src/ index.html
  grep -rnF 'style={{' src/ --include='*.tsx' | grep -v '^src/components/ui/WeightSummary.tsx:'; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the eight greps from docs/superpowers/style-task.md print nothing)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/auth/account.ts -e src/lib/admin.ts -e src/components/admin/AppNames.tsx -e src/components/admin/WaitingPeople.tsx -e src/pages/admin/AdminUsersPage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [ ] **Step 3: Commit Task 40**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src ralphloop/task.md
git commit -m "Task 40: Which apps people use, on the Users page"
```

**QC (for Shawn, in the browser):**
- On the review app, sign in as Pat, then as the admin in a private window: Admin then Users shows "Apps: Gear" under both, and "Apps: —" under anyone who hasn't signed in since the last reset.
- Sign up with a new address and no invite: under "Waiting for an invite", the Apps column says "Gear".
- The rows are still one line of dates with the two buttons side by side.

---

## Self-Review Notes (v1.17)

**How the code was checked.** Every file was written and run on a throwaway copy of `main` (`452ac92`) first, and the plan was generated from those files. The suite passes with GearForge's migrations alone (43 files, 1,201 tests) and with both apps' migrations together. Then the committed plan was replayed there as the loop runs it, and each task's Verify was run twice on one database, with every line compared with its expected result. The one line that differs there is the private-details grep, which finds the scratch stack's own `supabase/.temp/`; a worker's worktree has no such folder.

**Break-tests.** The two migrations, 24 changes, each caught by `00100`, `00540`, `00900`, `01000`, `01800` or `03400`. Among them: no row level security; the table, one of its columns or the writer open to a signed-in person; a repeat moving the first date; `record_use` without its check, recording the wrong app, or open to `anon` or `PUBLIC`; `admin_app_use` without either check, with the checks swapped, listing people who never opened Gear, hiding the other apps, or in the wrong order. The page, 13 changes, each built and caught by the app-use check, with an unchanged copy that passes: never recorded; recorded on every page; no second try; a silent failure; a failure that blocks the page; either list without apps; the wrong app as the start; "started in" with one app; sorted by name; an unknown app dropped; keys shown for names; the user list waiting for the apps.

**The backfill** can't be tested by pgTAP, which runs after the migrations. The deploy repo's gate cuts it out of the migration and runs it twice on made-up people, beside Campsites' own.

**Task boundaries.** Two tasks, because they go live apart: the database first, then the page. One new admin function and one self-service function is a kind of change this loop has built before (Tasks 9, 28 to 30 and 37), so there is no new ratify proof run.

**Order check.** Task 39's six SQL files need each other for the suite to pass (D215). Task 40's files need each other to build, and the generated types Task 39's gate writes.

## Out of Scope (v1.17)

Campsites' own part and the push to the hosted project (their own repos); when someone last used an app; filtering or sorting by app; `public.users`; the stale library admin, sort, care and look checks.
