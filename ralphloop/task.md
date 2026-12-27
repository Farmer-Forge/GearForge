# GearForge Implementation Plan (v1.15)
Tier: L — a migration with a function only the service role may run, and a page that deletes someone's account.

> For the loop: `doloop.sh` makes one worker call per unchecked step, in order, inside Task N's own worktree, and opens one PR per task after the gate has passed after every ticked step and ratify has written `RATIFIED: Task N`. The gate is `supabase db reset` and `supabase test db`, the dev seed, `supabase gen types` into `src/lib/database.types.ts`, then `ralphloop/app-check.sh` (lint, typecheck, `vite build`, and a headless Chromium crawl of the build that fails on any console error).
> **v1.15, the sixteenth iteration (Tasks 35 and 36):** Tasks 1 to 34 are done and merged. Their plans and logs are archived, byte for byte, in `ralphloop/archive/` (`task-v1.10.md` for Tasks 1 to 30, `task-v1.11.md` for Task 31, `task-v1.12.md` for Task 32, `task-v1.13.md` for Task 33, `task-v1.14.md` for Task 34). Global Constraints and Review Focus 1 to 34 below are carried over, with 7 and 18 extended for this plan, so a "Task N" (N up to 34), a step, or a decision they cite means those files and their decisions files. `doloop.sh` runs one task at a time; **`chain.sh` must not run this plan**, because it merges by itself and Task 36's PR has to wait. Decisions: `docs/superpowers/reviews/2026-12-27-v1.15-architect-decisions.md` (D192 on).
> Spec: `docs/superpowers/specs/2026-12-26-gearforge-password-reset-and-account-deletion-design.md`, sections 5, 7 and 8 (binding), with the change section 5 records for this plan (D192).

**Goal (v1.15):** Someone can delete their Forge Outdoors account from Gear, and nothing of theirs is left behind, photo files included. The database can say which files go with an account, for the two Edge Functions that delete one.

## Global Constraints

1. **Read first.** Every SQL step: `forge/db-conventions.md` (with its GearForge additions) and the spec (v1.1 tasks: both specs). Every UI step: `docs/superpowers/style-task.md` and `docs/superpowers/Design.md`. All UI copy uses `CONTEXT.md`'s words: gear, item, type, kit, trip, list entry, quantity, worn, consumable, archived, ticked, tick all, base weight. The UI never says "household" or "collection" (the UI-words grep, rule 11).
2. **Write files exactly as given.** Every file in this plan is given in full, after a line "Create `<path>` with exactly this content". Create it with exactly that content; never add, drop or "improve" anything. If a previous call left a partial file, overwrite it. A later step may give a new full version of a file an earlier step wrote; the newer one wins. Each task's Verify runs the **plan-match check** on every file the task gives: it compares the file on disk with the last block this task gives for it **in the plan as it was on `main` where the task branched** (`git merge-base main HEAD`), so an edit to the worktree's own `task.md` can't make a changed file match. It prints `MATCH <path>` or `DIFFERS <path>`:
   ```bash
   plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; };
   ```
3. **No latitude, on any file.** If the gate or a Verify command fails: re-read the step and rewrite its files with exactly the plan's content (a transcription slip is the usual cause). If every file already prints `MATCH` and it still fails, append a line starting `BLOCKED:` to `ralphloop/activity.md` saying which step, which command and the error, and stop. Never fix a migration, the seed, a test, TypeScript, CSS or a config file differently from the plan, and never edit a file the plan doesn't give. A quiet fix ships unread in chain mode.
4. **Tests are never weakened.** Never edit, rename or delete an existing file in `supabase/tests/`, never lower a `plan(n)`, never change an expected value. A task's own new test files are written exactly as given, once. **The one exception (v1.1, decisions file D1 and D26):** Task 9 replaces four of GearForge's own tests with the full versions it gives: `01000_gear_conventions.test.sql` (test 9 names the only gear functions that may be `security definer`, and new tests 16 to 19 hold those to their checks and grants; 15 tests become 19), `01100_profile_setting.test.sql` (test 4 becomes "a person cannot insert their own setting", because setup now goes through `gear.redeem_invite`; the owner makes the fixture rows; still 19 tests, and tests 12 and 13 unchanged), and `01300_list_contents.test.sql` and `01400_save_item.test.sql` (one fixture statement each, which sets their two users up, because the gear functions now refuse anyone not set up; no assertion changes). Writing them is not a broken rule: don't log `BLOCKED:` for it, and ratify must not reject it, as long as plan-match prints `MATCH` for all four. No other existing test file may change, and these four never change again. **The v1.3 exception (decisions file, D46):** Task 15 replaces two more of GearForge's own tests with the full versions it gives, because each asserted that a type offers exactly the four standard fields: `01200_gear_vocabulary.test.sql` (test 4 now looks only at sort orders 1 to 4) and `01700_admin_types.test.sql` (test 3 expects the 11 fields a new type now gets). Each changes in that one assertion and its header comment, and keeps its `plan()` count (6 and 17). The same rules apply: plan-match must print `MATCH` for both, don't log `BLOCKED:` for writing them, ratify must not reject them, and no other existing test may change. **The v1.9 exception (decisions file, D126):** Task 24 replaces `01000_gear_conventions.test.sql` again, with the full version it gives, because it asserted that only the admin functions and `gear.redeem_invite` are `security definer`. Tests 9, 17 and 19 now leave out the one trigger function `gear.clear_item_ticks`, a new test 20 holds it to its own rule (it returns `trigger`, and no API role can call it), and the `plan()` count goes from 19 to 20. The sentence above that those four never change again stands for the other three. The same rules apply: plan-match must print `MATCH`, don't log `BLOCKED:` for writing it, ratify must not reject it, and no other existing test may change. **The v1.10 exception (decisions file, D145):** Task 28 replaces `01000_gear_conventions.test.sql` and `01800_admin_privacy.test.sql` again, with the full versions it gives, because both name every admin function. `01000` test 9's list gains the eleven library admin functions, `gear.admin_check_start_over` and `gear.admin_start_over`, which tests 16 to 19 then hold to the admin rules; `01800` tests 1 and 22 list all twenty-three admin functions and their result types (the library list returns library rows, which name nobody's gear). Each keeps its `plan()` count (20 and 26) and changes only those lists, their messages and a header note. The same rules apply: plan-match must print `MATCH` for both, don't log `BLOCKED:` for writing them, ratify must not reject them, and no other existing test may change.
5. **Migrations are applied by the gate, not by hand.** Workers have `psql` and `pg_prove` but no Supabase CLI and no Docker. To check a migration a step has just written, apply only that file inside a transaction that rolls back (`{ echo 'begin;'; cat <file>; echo 'rollback;'; } | psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -X -q`). After the gate, `$DATABASE_URL` holds this branch's migrations plus the seed; Verify steps read it and undo what they change.
6. **Order, and the generated types.** Inside a task: migrations first, then the tests that need them, because the gate runs `supabase test db` after every step. `src/lib/database.types.ts` is written by the gate (`supabase gen types typescript --local --schema public,forge,gear`) after every ticked step, and committed with the checkpoint: **never create or edit it.** Its types for a new table or function appear only after the gate has run on the step that creates it, so app code that uses them comes in a later step (this plan is ordered that way).
7. **ForgeDB files are never edited** (ADR 0002). Every migration named before `20261117000000` and the tests `00000` to `00700` come from ForgeDB v0.2.0 (tag `v0.2.0`, commit `331fe24`) and stay byte-identical to it; Task 4 Step 1 and Task 8's Verify check their sha256 values. GearForge's migrations start at `20261117000000` and its tests at `01000`. A task never edits a migration or test that an earlier task created: it only adds files (the `existing migrations and tests untouched` check). The v0.2.0 files are copied onto `main` by the planner after Task 3 merges and before Task 4 starts, never while a task is open. **v1.1:** `main` now has ForgeDB **v0.2.1** (tag `v0.2.1`, commit `e5b9203`: v0.2.0 plus `20261116000400_make_is_current_user_admin_use_is_app_admin.sql` and test `00800`), 32 files; Tasks 9 and 13 check their sha256 values (counts 15 and 17). v1.1 migrations start at `20261121000100`, its tests at `01500`. **v1.3:** its migration is `20261127000100`, its test `01900`. **v1.4:** its migration is `20261128000100`, its test `02000`. **v1.5:** Task 17's migration is `20261130000100` and test `02100`; Task 18's are `20261130000200` and `02200`. **v1.6:** Task 19's migration is `20261212000100` and its test `02300`. **v1.7:** Task 20's migration is `20261212000200` and its test `02400`. **v1.8:** no migration and no test (Tasks 21 and 22 are front end only). **v1.9:** Task 24's migrations are `20261215000100` to `20261215000400` and its tests `02500` to `02700`; Tasks 23 and 25 to 27 have none. **v1.10:** Task 28's migrations are `20261220000100` and `20261220000200` and its tests `02800` and `02900`; Tasks 29 and 30 have none. **v1.15:** Task 35's migration is `20261227000100` and its test `03100`; Task 36 has neither.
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
18. **v1.1: definer functions, and no service role.** A `gear` function may be `security definer` only if `01000` test 9 names it; each admin one starts with `forge_private.is_app_admin()` and then the suspended check, before anything else (`01000` tests 16 and 17), and `execute` goes to `authenticated` only. Nothing uses Supabase's service role: no `service_role` key and no `auth.admin` call anywhere in `src/` (the service-role grep in each v1.1 Verify). The admin sees counts, dates, flags, emails and display names, never an item, kit or trip name (`01800`). **v1.9:** one more function may be `security definer`, the trigger function `gear.clear_item_ticks` (D126): it takes no arguments, no API role may execute it, and `01000` names it apart from the others (test 20). **v1.10:** thirteen more admin functions, the eleven for the library, `gear.admin_check_start_over` and `gear.admin_start_over`, follow the same rules as the others and are listed in `01000` test 9 and `01800` tests 1 and 22. The library functions return library rows: product data an admin curates, which names nobody's gear, so the rule above (never an item, kit or trip name) still holds for people's gear. Start over and its check take no argument: the household comes only from the caller's own default. **v1.15:** `gear.account_photo_files` is the first `gear` function made for the service role: `execute` goes to `service_role` only, and it is `security invoker`, so `01000` doesn't change. Only the two Edge Functions in Campsites' repo call it. Nothing in `src/` does, and the service-role grep still holds.

## Review Focus

1. **One person reading or changing another's unit setting (Task 3):** `gear.profile_setting` read, insert and update, with a guessed `profile_id`, through the API and the REST endpoint. RLS allows your own row only, and there is no delete. `01100_profile_setting.test.sql` tests 12 and 13 fail if the read policy becomes `using (true)` (break-tested: exactly those two), which is what ratify's proof run plants; tests 9 (a row for someone else), 11 (delete), 15 (an update with no `where`, which reaches every row the update policy allows) and 17 (`anon`) each fail when their rule is removed, and a table-wide update grant fails `01000` test 13 (each break-tested). Test 14 (an update aimed at Pat's row) needs test 15 beside it: with only the update policy widened, its `where` still sees only what the read policy shows. Task 3's Verify repeats the attack through REST with Pat's token.
2. **Nothing in `public` (Task 3, Task 4):** `01000_gear_conventions.test.sql` tests 1 to 3 list every table, view, sequence, non-extension function and type in `public` except ForgeDB's `profile` and its sign-up trigger function, and test 15 lists every policy in `public` (only ForgeDB's three on `profile`), so they judge every later migration; the public grep reads each migration statement by statement, so a `grant … on public.profile` split over two lines is caught too. A planted `public.gear_note` table fails test 1, a planted function test 2, a planted policy test 15, and a two-line grant the grep (each break-tested).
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

## Task 35: The photo files that go with an account

Spec 2026-12-26, section 5 (Database). One migration and its test.

**Files:** Create `supabase/migrations/20261227000100_create_account_photo_files.sql`, `supabase/tests/03100_account_photo_files.test.sql`.

**Interfaces:** Consumes: `forge.household_member (household_id, profile_id)`; the `item-photos` bucket, whose files are named `<household_id>/<item_id>/<uuid>.jpg`. Produces: `gear.account_photo_files(p_profile_id uuid) returns setof text`, for `service_role` only. Campsites' `delete-account` and `admin-delete-account` call it; nothing in this repo does.

- [x] **Step 1: The migration**

Copy the file out of the plan with this command; don't type it.

```bash
for p in supabase/migrations/20261227000100_create_account_photo_files.sql; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=35 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 1 line: "39 supabase/migrations/20261227000100_create_account_photo_files.sql"
```

Create `supabase/migrations/20261227000100_create_account_photo_files.sql` with exactly this content (overwrite the file if it is there).

~~~sql
-- v1.15 (spec 2026-12-26, section 5): the photo files that go with an account.
--
-- Deleting a user takes their row, and a household with no members left goes
-- with everything in it. Files in Storage have no foreign key to any of that,
-- so they would stay. The two Edge Functions that delete an account (they
-- live in Campsites' repo: one login serves both apps) ask here which files
-- to remove first, remove them through the Storage API, and ask again until
-- nothing is left. Only then do they delete the user.
--
-- A file counts when it is in the item-photos bucket, under the folder of a
-- household this person is the only member of. That includes a file whose
-- photo row or item is gone. A household with another member keeps its files.
--
-- Security invoker: only service_role may call it, and that role can read
-- both tables already, so the function lends nobody any rights.
create function gear.account_photo_files(p_profile_id uuid)
returns setof text
language sql
stable
security invoker
set search_path = ''
as $$
  select o.name
  from storage.objects o
  where o.bucket_id = 'item-photos'
    and exists (
      select 1 from forge.household_member m
      where m.profile_id = p_profile_id
        and pg_catalog.starts_with(o.name, m.household_id::text || '/')
        and not exists (
          select 1 from forge.household_member other
          where other.household_id = m.household_id and other.profile_id <> p_profile_id))
  order by o.name collate "C"
  limit 1000;
$$;
comment on function gear.account_photo_files(uuid) is
  'Up to 1,000 item-photos files of the households this person is the only member of: removed before the account is deleted. service_role only.';
revoke execute on function gear.account_photo_files(uuid) from public, anon, authenticated;
grant execute on function gear.account_photo_files(uuid) to service_role;
~~~

Check it applies, then rolls back (a run that was interrupted may have applied it already, so it is dropped first):

```bash
{ echo 'begin; set local client_min_messages = warning; drop function if exists gear.account_photo_files(uuid);'; cat supabase/migrations/20261227000100_create_account_photo_files.sql; echo 'rollback;'; } | psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -X -q; echo "migration exit $?"
# expect: only the line "migration exit 0"
```

- [x] **Step 2: Its test**

Copy the file out of the plan with this command; don't type it.

```bash
for p in supabase/tests/03100_account_photo_files.test.sql; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=35 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 1 line: "107 supabase/tests/03100_account_photo_files.test.sql"
```

Create `supabase/tests/03100_account_photo_files.test.sql` with exactly this content (overwrite the file if it is there).

~~~sql
-- v1.15 (spec 2026-12-26, section 5): which photo files go with an account.
-- Ada is alone in her household. Pat shares theirs with Sam, who also has one of
-- their own. Nia never opened Gear. Every call is made as service_role, as the
-- Edge Functions make it, so its real rights are what is tested.
begin;
select plan(17);

select tests.create_user('apf-ada@example.test') as ada \gset
select tests.create_user('apf-pat@example.test') as pat \gset
select tests.create_user('apf-sam@example.test') as sam \gset
select tests.create_user('apf-nia@example.test') as nia \gset
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid), (:'sam'::uuid);

-- Ada has a lamp with a photo.
select tests.authenticate_as(:'ada'::uuid);
select forge.ensure_profile();
select forge_private.get_default_household_id() as ada_hh \gset
select gear.save_item('TEST Ada lamp', 'lantern') as ada_item \gset
select format('%s/%s/%s.jpg', :ada_hh, :ada_item, gen_random_uuid()) as ada_file \gset
insert into gear.item_photo (item_id, storage_path) values (:ada_item, :'ada_file');
select tests.clear_authentication();
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select forge_private.get_default_household_id() as pat_hh \gset
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select forge_private.get_default_household_id() as sam_hh \gset
select tests.clear_authentication();
insert into forge.household_member (household_id, profile_id, role) values (:pat_hh, :'sam'::uuid, 'member');

-- The files: Ada's photo, one of hers with no photo row, and one of no known
-- shape; one that isn't in the photo bucket; one each of Pat's and Sam's; and
-- one in a folder whose name only starts like Ada's.
insert into storage.buckets (id, name) values ('apf-other', 'apf-other');
insert into storage.objects (bucket_id, name) values
  ('item-photos', :'ada_file'),
  ('item-photos', :'ada_hh' || '/999999/left-behind.jpg'),
  ('item-photos', :'ada_hh' || '/loose.jpg'),
  ('apf-other', :'ada_hh' || '/not-a-photo.jpg'),
  ('item-photos', :'pat_hh' || '/1/pat.jpg'),
  ('item-photos', :'sam_hh' || '/1/sam.jpg'),
  ('item-photos', :'ada_hh' || '0/1/longer.jpg');

create function pg_temp.files(p_who uuid) returns text language sql as $$
  select coalesce(string_agg(f, '|' order by n), 'none') from gear.account_photo_files(p_who) with ordinality u(f, n)
$$;
create function pg_temp.sorted(variadic p_names text[]) returns text language sql as $$
  select string_agg(n, '|' order by n collate "C") from unnest(p_names) n
$$;

-- 1 to 5: whose files come back.
select tests.authenticate_as_service_role();
select is(pg_temp.files(:'ada'::uuid),
  pg_temp.sorted(:'ada_file', :'ada_hh' || '/999999/left-behind.jpg', :'ada_hh' || '/loose.jpg'),
  'someone alone in their household: every photo file under it, with or without a photo row, and no other');
select is(pg_temp.files(:'pat'::uuid), 'none', 'a household with another member keeps its files, even when its owner is the one leaving');
select is(pg_temp.files(:'sam'::uuid), :'sam_hh' || '/1/sam.jpg', 'a member of someone else''s household gives up only their own household''s files');
select is(pg_temp.files(:'nia'::uuid), 'none', 'someone who never opened Gear has none');
select is(pg_temp.files(null), 'none', 'and nobody has none');
select tests.clear_authentication();

-- 6 and 7: the other member leaves, and then the household is Pat's alone.
delete from forge.household_member where household_id = :pat_hh and profile_id = :'sam'::uuid;
select tests.authenticate_as_service_role();
select is(pg_temp.files(:'pat'::uuid), :'pat_hh' || '/1/pat.jpg', 'once Pat is the only member, its files are theirs');
select is(pg_temp.files(:'sam'::uuid), :'sam_hh' || '/1/sam.jpg', 'and Sam''s stay Sam''s');
select tests.clear_authentication();

-- 8 to 10: at most 1,000 at a time, in name order, and the next ones after
-- those are gone. The last name goes in first, so the order isn't luck.
insert into storage.objects (bucket_id, name)
select 'item-photos', :'sam_hh' || '/2/' || lpad(n::text, 4, '0') || '.jpg' from generate_series(1004, 1, -1) n;
select tests.authenticate_as_service_role();
select is((select count(*)::int from gear.account_photo_files(:'sam'::uuid)), 1000, 'at most 1,000 names come back');
select is((select max(f collate "C") from gear.account_photo_files(:'sam'::uuid) f), :'sam_hh' || '/2/0999.jpg', 'the first 1,000 in name order');
select tests.clear_authentication();
-- Storage refuses a plain delete, so these ones move out of the way instead.
update storage.objects set bucket_id = 'apf-other' where bucket_id = 'item-photos'
  and name in (select f from gear.account_photo_files(:'sam'::uuid) f);
select tests.authenticate_as_service_role();
select is((select count(*)::int from gear.account_photo_files(:'sam'::uuid)), 5, 'and once those are gone, the rest');
select tests.clear_authentication();

-- 11 to 15: who may ask.
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format('select * from gear.account_photo_files(%L)', :'ada'), '42501', null, 'a signed-in person can''t ask, not even about themselves');
select throws_ok(format('select * from gear.account_photo_files(%L)', :'pat'), '42501', null, 'nor about anyone else');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select throws_ok(format('select * from gear.account_photo_files(%L)', :'ada'), '42501', null, 'nor can anon');
select tests.clear_authentication();
select is(
  (select string_agg(r || ':' || has_function_privilege(r, 'gear.account_photo_files(uuid)', 'execute'), ' ' order by n)
   from unnest(array['anon', 'authenticated', 'service_role']) with ordinality u(r, n)),
  'anon:false authenticated:false service_role:true', 'only service_role may run it');
select ok(not (select prosecdef from pg_catalog.pg_proc where oid = 'gear.account_photo_files(uuid)'::regprocedure),
  'and it runs with the caller''s rights, not its owner''s');

-- 16 and 17: why it is needed: deleting the account takes the household, and leaves the files.
delete from auth.users where id = :'ada'::uuid;
select is((select count(*)::int from forge.household where id = :ada_hh), 0, 'deleting the account deletes a household with no one left in it');
select is((select count(*)::int from storage.objects where bucket_id = 'item-photos' and starts_with(name, :'ada_hh' || '/')), 3,
  'but not its files, so they have to go first');

select * from finish();
rollback;
~~~

```bash
timeout 60 pg_prove -d "$DATABASE_URL" supabase/tests/00000_test_helpers.test.sql supabase/tests/03100_account_photo_files.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=2, Tests=23", then "Result: PASS"   (the helpers it needs, and its own 17)
```

- [ ] **Step 3: Verify Task 35**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. This task changes no page, so the earlier browser checks aren't run.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in supabase/migrations/20261227000100_create_account_photo_files.sql supabase/tests/03100_account_photo_files.test.sql; do plan_match 35 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "2 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=39, Tests=1124", then "Result: PASS"   (Task 34's 1107 and the 17 in 03100)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select p.proname || ' ' || p.prosecdef || ' ' || p.provolatile::text || ' ' || pg_get_function_identity_arguments(p.oid) || ' ' || (select string_agg(r || ':' || has_function_privilege(r, p.oid, 'execute'), ' ' order by n) from unnest(array['anon', 'authenticated', 'service_role']) with ordinality u(r, n)) from pg_proc p where p.pronamespace = 'gear'::regnamespace and p.proname = 'account_photo_files'"
# expect: exactly one line: "account_photo_files false s p_profile_id uuid anon:false authenticated:false service_role:true"
curl -s -m 10 -o /dev/null -w '%{http_code}\n' -X POST "$SUPABASE_URL/rest/v1/rpc/account_photo_files" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $SUPABASE_ANON_KEY" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{"p_profile_id":"00000000-0000-4000-8000-000000000001"}'
# expect: 401   (a visitor can't ask through the API)
TOKEN="$(curl -s -m 10 -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d '{"email":"pat@gearforge.test","password":"gearforge-pat"}' | sed -E 's/.*"access_token":"([^"]+)".*/\1/')"; curl -s -m 10 -o /dev/null -w '%{http_code}\n' -X POST "$SUPABASE_URL/rest/v1/rpc/account_photo_files" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $TOKEN" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{"p_profile_id":"00000000-0000-4000-8000-000000000001"}'
# expect: 403   (nor can someone signed in)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/ forge/ docs/ src/ package.json package-lock.json CONTEXT.md vercel.json index.html; echo "end of list"
# expect: four lines: "A" and supabase/migrations/20261227000100_create_account_photo_files.sql, "A" and supabase/tests/03100_account_photo_files.test.sql, "M" and src/lib/database.types.ts, then "end of list"   (existing migrations and tests untouched, and nothing in src/ but the generated types)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
for f in $(ls supabase/migrations/*.sql | awk -F/ '$NF >= "20261117"'); do sed 's/--.*$//' "$f" | tr '\n' ' ' | tr ';' '\n' | tr 'A-Z' 'a-z' | grep -E '(create|alter|drop)( or replace)?( materialized)? (table|view|function|procedure|type|domain|sequence|extension)( if (not )?exists)? public\.|\bon (table |function |sequence |all tables in schema |all functions in schema |all sequences in schema |schema )?public\b|\bschema public\b|comment on [a-z ]+ public\.' | sed "s|^|$f: |"; done; echo "public grep done"
# expect: only the line "public grep done"   (no GearForge migration statement, even one spread over several lines, creates, changes or grants anything in public; references to public.profile are fine)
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
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e supabase/migrations/20261227000100_create_account_photo_files.sql -e supabase/tests/03100_account_photo_files.test.sql; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [ ] **Step 4: Commit Task 35**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add supabase src/lib/database.types.ts ralphloop/task.md
git commit -m "Task 35: The photo files that go with an account"
```

**QC (for Shawn, in the browser):**
- Nothing to see: no page changes.

> **For whoever pushes this task's migration to the hosted project:** Campsites' `20261226231100` is older and wasn't live when this was written. It goes in an earlier push or in the same one; after this migration, the CLI would refuse it.

---

## Task 36: Delete account

Spec 2026-12-26, section 5 (Screen). Front end only.

> **For whoever merges this task's PR:** a merge puts the card on the live site. It waits until Task 35's migration **and** Campsites' two new Edge Functions are live on the hosted project (spec section 7). Before that, deleting from Gear would leave the photos behind. The loop itself doesn't wait: it builds the task and opens the PR.

**Files:** Create `src/lib/deleteAccount.ts`, `src/components/account/DeleteAccountCard.tsx`. Replace `src/auth/session.tsx`, `src/pages/HomePage.tsx`, `src/pages/ProfilePage.tsx`.

**Interfaces:** Consumes: `useAccount()` (`src/auth/account.ts`); `forgetInvite()` (`src/auth/invite.ts`); `forgetKitDrafts()` (`src/lib/kitDraft.ts`); the Edge Function `delete-account` (POST, no body, the person's own token; 204 when done, 401 or 500 when not). Produces: `deleteAccount(): Promise<boolean>`, false when the account is still there (`src/lib/deleteAccount.ts`); `endSessionHere(): Promise<void>` (`src/auth/session.tsx`); the home page reads `deletedUserId` from the router's state. Nothing later uses them yet.

- [ ] **Step 1: The card, and what the home page says afterwards**

These five files go in together: the card needs the two functions, and Profile needs the card.

Copy the files out of the plan with this command; don't type them.

```bash
for p in src/lib/deleteAccount.ts src/components/account/DeleteAccountCard.tsx src/auth/session.tsx src/pages/HomePage.tsx src/pages/ProfilePage.tsx; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=36 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 5 lines: "20 src/lib/deleteAccount.ts", "56 src/components/account/DeleteAccountCard.tsx", "75 src/auth/session.tsx", "81 src/pages/HomePage.tsx", "44 src/pages/ProfilePage.tsx"
```

Create `src/lib/deleteAccount.ts` with exactly this content (overwrite the file if it is there).

~~~ts
import { supabase } from './supabase.ts';

// Deletes the signed-in person's Forge Outdoors account, for every app
// (spec 2026-12-26, section 5). The delete-account Edge Function, which
// Campsites uses too, removes their photo files and then the user; the
// database takes everything else with it.

// True once Supabase no longer knows the person this session belongs to.
async function isGone(): Promise<boolean> {
  const { error } = await supabase.auth.getUser();
  return error?.code === 'user_not_found';
}

// False when the account is still there. A failed answer isn't proof of that:
// the connection can drop after the account went, or another tab may have
// deleted it. So a failure is checked before it is believed.
export async function deleteAccount(): Promise<boolean> {
  const { error } = await supabase.functions.invoke('delete-account');
  return !error || (await isGone());
}
~~~

Create `src/components/account/DeleteAccountCard.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { useState } from 'react';
import { useNavigate } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import { forgetInvite } from '../../auth/invite.ts';
import { deleteAccount } from '../../lib/deleteAccount.ts';
import { forgetKitDrafts } from '../../lib/kitDraft.ts';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Input from '../ui/Input.tsx';

const CONFIRM = 'DELETE';

// Delete account (spec 2026-12-26, section 5): does nothing until DELETE is
// typed. Afterwards the home page says it is done and ends the session.
export default function DeleteAccountCard() {
  const account = useAccount();
  const navigate = useNavigate();
  const [typed, setTyped] = useState('');
  const [hasFailed, setHasFailed] = useState(false);
  const [busy, setBusy] = useState(false);

  async function go() {
    setBusy(true);
    setHasFailed(false);
    if (await deleteAccount()) {
      forgetKitDrafts();
      forgetInvite();
      // The session is still here, so the home page is told whose it was:
      // ending it first would send this page to sign-in instead.
      navigate('/', { replace: true, state: { deletedUserId: account.userId } });
      return;
    }
    setHasFailed(true);
    setBusy(false);
  }

  return (
    <Card>
      <section aria-label="Delete account" className="space-y-3">
        <h2 className="font-display text-xl text-danger-700">Delete account</h2>
        <p className="text-sm text-gray-700">
          This deletes your Forge Outdoors account, for Gear, Campsites and every other Forge Outdoors app. Your gear, kits, trips,
          locations, history, care tasks and photos are deleted, and so is everything you saved in Campsites. There is no undo.
        </p>
        <Input label={`Type ${CONFIRM} to confirm`} autoComplete="off" value={typed} onChange={(e) => setTyped(e.target.value)} />
        {hasFailed && (
          <Alert tone="danger">Your account wasn't deleted. Some photos may already be gone. Try again to finish.</Alert>
        )}
        <Button variant="danger" disabled={busy || typed !== CONFIRM} onClick={() => void go()}>
          {busy ? 'Deleting your account…' : 'Delete account'}
        </Button>
      </section>
    </Card>
  );
}
~~~

Create `src/auth/session.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import type { Session } from '@supabase/supabase-js';
import { errorMessage } from '../lib/errors.ts';
import { supabase } from '../lib/supabase.ts';

// undefined while supabase-js reads the stored session, null when signed out.
type SessionState = Session | null | undefined;

const SessionContext = createContext<SessionState>(undefined);

export function SessionProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<SessionState>(undefined);

  useEffect(() => {
    // The first event (INITIAL_SESSION) carries the stored session, if any.
    const { data } = supabase.auth.onAuthStateChange((_event, next) => setSession(next));
    return () => data.subscription.unsubscribe();
  }, []);

  return <SessionContext.Provider value={session}>{children}</SessionContext.Provider>;
}

export function useSession(): SessionState {
  return useContext(SessionContext);
}

export async function signIn(email: string, secret: string): Promise<string | null> {
  const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password: secret });
  return error ? 'Wrong email or password.' : null;
}

// Returns an error message, or null. needsConfirmation is true when the
// project asks new users to confirm their email first (hosted only); the
// confirmation link then opens redirectPath (setup, with the invite).
export async function signUp(
  email: string,
  secret: string,
  redirectPath = '/',
): Promise<{ error: string | null; needsConfirmation: boolean }> {
  const { data, error } = await supabase.auth.signUp({
    email: email.trim(),
    password: secret,
    options: { emailRedirectTo: `${window.location.origin}${redirectPath}` },
  });
  if (error) return { error: error.message, needsConfirmation: false };
  return { error: null, needsConfirmation: data.session === null };
}

// Asks Supabase to email a link for setting a new password. The link opens
// redirectPath on this site: it is always sent, because the project's own
// address is Campsites'. Nothing here says whether the email has an account.
export async function sendResetLink(email: string, redirectPath: string): Promise<string | null> {
  const { error } = await supabase.auth.resetPasswordForEmail(email.trim(), {
    redirectTo: `${window.location.origin}${redirectPath}`,
  });
  if (!error) return null;
  if (error.status === 429) return 'Too many tries. Wait a minute, then try again.';
  return `The link couldn't be sent: ${errorMessage(error)}`;
}

// For the person signed in, which someone who opened a reset link is. Returns
// an error message, or null.
export async function setNewPassword(secret: string): Promise<string | null> {
  const { error } = await supabase.auth.updateUser({ password: secret });
  return error ? errorMessage(error) : null;
}

export async function signOut(): Promise<void> {
  await supabase.auth.signOut();
}

// Only in this browser: for an account that no longer exists on the server.
export async function endSessionHere(): Promise<void> {
  await supabase.auth.signOut({ scope: 'local' });
}
~~~

Create `src/pages/HomePage.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { useEffect } from 'react';
import { Navigate, useLocation } from 'react-router';
import { endSessionHere, useSession } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Spinner from '../components/ui/Spinner.tsx';

// What Gear does, for someone who has never seen it.
const FEATURES = [
  {
    title: 'Start with ready-made kits',
    text: 'Backpacking, paddling, camping, vehicle and more. Tick off what you already have, and Gear lists what you still need.',
  },
  {
    title: 'Know what it weighs',
    text: 'Every kit and trip adds itself up: base weight, what you wear, and the food and fuel you use up.',
  },
  {
    title: 'Pack without guessing',
    text: 'Build a trip from your kits, add the extras, and check things off as they go in the bag.',
  },
  {
    title: 'Take care of it',
    text: "Know which shelf it's on, when it's due for care, and what it's been through.",
  },
];

// The front page, signed out. The invite line goes when the beta ends.
// After an account is deleted, Profile comes here with whose it was: this page
// says so and ends that person's session. Anyone else's is left alone, so
// coming back to this entry in the browser's history does no harm.
export default function HomePage() {
  const session = useSession();
  const { state } = useLocation() as { state: { deletedUserId?: string } | null };
  const deletedUserId = state?.deletedUserId;
  const isDeletedSession = session != null && session.user.id === deletedUserId;

  useEffect(() => {
    if (isDeletedSession) void endSessionHere();
  }, [isDeletedSession]);

  if (session === undefined) return <Spinner />;
  // Signed in: My gear is the starting page.
  if (session && !isDeletedSession) return <Navigate to="/gear" replace />;
  return (
    <div className="space-y-8 sm:space-y-10">
      {deletedUserId && <Alert tone="info">Your account has been deleted.</Alert>}
      <div className="max-w-2xl space-y-4">
        <h1 className="font-display text-4xl sm:text-5xl leading-tight text-accent-600">Know your gear. Pack it right. Get out there.</h1>
        <p className="text-gray-700">
          Gear keeps everything you own for the outdoors in one list, sorts it into kits you can grab, and turns those kits into a packing
          list for your next trip. Less digging through bins, more time outside.
        </p>
        <div className="flex flex-wrap gap-2">
          <ButtonLink to="/sign-up" variant="primary">
            Create account
          </ButtonLink>
          <ButtonLink to="/sign-in" variant="secondary">
            Sign in
          </ButtonLink>
        </div>
        <p className="text-sm text-gray-600">Gear is in an invite-only beta. To finish setting up, you need an invite link.</p>
      </div>
      <div className="grid gap-4 sm:grid-cols-2">
        {FEATURES.map((f) => (
          <Card key={f.title}>
            <h2 className="font-display text-lg text-gray-900">{f.title}</h2>
            <p className="mt-1 text-sm text-gray-700">{f.text}</p>
          </Card>
        ))}
      </div>
      <div className="space-y-3">
        <h2 className="font-display text-2xl text-gray-900">Your next trip starts with what's in the garage.</h2>
        <ButtonLink to="/sign-up" variant="primary">
          Create your account
        </ButtonLink>
      </div>
    </div>
  );
}
~~~

Create `src/pages/ProfilePage.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { saveAccount, useAccount } from '../auth/account.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import DeleteAccountCard from '../components/account/DeleteAccountCard.tsx';
import StartOverCard from '../components/account/StartOverCard.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import MenuTitle from '../components/ui/MenuTitle.tsx';

export default function ProfilePage() {
  const account = useAccount();

  return (
    <div className="max-w-md space-y-4">
      <MenuTitle>Profile</MenuTitle>
      <p className="text-sm text-gray-500">Signed in as {account.email}.</p>
      <Card>
        <AccountForm
          initialName={account.displayName ?? ''}
          initialUnit={account.weightUnit}
          submitLabel="Save"
          savedMessage="Saved."
          onSave={async (name, unit) => {
            await saveAccount(account, name, unit);
            await account.refresh();
          }}
        />
      </Card>
      {/* Setup again, on top of what they have (spec 2026-12-20, section 7). */}
      <Card>
        <section aria-label="Run setup again" className="space-y-3">
          <h2 className="font-display text-xl text-gray-900">Run setup again</h2>
          <p className="text-sm text-gray-700">
            Go through first-time setup again: your name and unit, then the ready-made kits. Everything you have stays, and the kits you pick
            are added to it.
          </p>
          <ButtonLink to="/setup/again">Run setup again</ButtonLink>
        </section>
      </Card>
      {/* An admin can't delete their account here: a guard against the wrong
          account while testing, not a rule on the server. */}
      {account.isAdmin ? <StartOverCard /> : <DeleteAccountCard />}
    </div>
  );
}
~~~

- [ ] **Step 2: Verify Task 36**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The delete check makes its own accounts and deletes them. The earlier browser checks are taken from the archived plans on `main`, with the swaps Task 33 used, and delete what they add. The line that runs sixteen of them takes several minutes: give it a time limit of 10 minutes or more, or run it in the background and read its output when it ends.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/deleteAccount.ts src/components/account/DeleteAccountCard.tsx src/auth/session.tsx src/pages/HomePage.tsx src/pages/ProfilePage.tsx; do plan_match 36 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "5 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=39, Tests=1124", then "Result: PASS"   (the same suite as after Task 35)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/ forge/ docs/ src/lib/database.types.ts package.json package-lock.json CONTEXT.md vercel.json index.html; echo "end of list"
# expect: only the line "end of list"   (front end only: no migration, test, seed, config, doc, generated type or package changes)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/delete-check.mjs <<'EOF'
// Delete account (Task 36), against the build in dist/ and the local stack. The delete-account function belongs to
// Campsites' repo, so this stack doesn't have it: the check answers in its place, and deletes the user as it does. It uses
// its own accounts, check-delete-<run>-…@gearforge.test, and deletes them at the start and at the end. Runs with a
// different CHECK_RUN (two digits) can go side by side.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';
const { serveSpa } = await import(pathToFileURL(`${process.cwd()}/ralphloop/serve-spa.mjs`).href);
const { chromium } = createRequire(import.meta.url)('playwright');
const API = process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_ANON_KEY;
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-v', 'ON_ERROR_STOP=1', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail && !pass ? ` (${detail})` : ''}`);
const same = (name, got, want) => ok(name, got === want, `got ${got}, want ${want}`);
const RUN = (process.env.CHECK_RUN ?? '01').replace(/\D/g, '').padStart(2, '0').slice(-2);
const mail = (who) => `check-delete-${RUN}-${who}@gearforge.test`;
const SECRET = 'check-first';
const clean = () => sql(`delete from auth.users where email like 'check-delete-${RUN}-%@gearforge.test'`);
const auth = (path, body) => fetch(`${API}/auth/v1/${path}`, { method: 'POST', headers: { apikey: KEY, 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
const exists = (who) => sql(`select count(*) from auth.users where email = '${mail(who)}'`) === '1';
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const CORS = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type' };
const FAILED = "Your account wasn't deleted. Some photos may already be gone. Try again to finish.";
const DONE = 'Your account has been deleted.';
clean();
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
const field = (page, name) => page.getByLabel(name, { exact: true });
const button = (page, name) => page.getByRole('button', { name, exact: true });
const card = (page) => page.getByRole('region', { name: 'Delete account' });
const landed = (page, path) => page.waitForURL((u) => u.pathname === path, { timeout: 5000 }).then(() => true, () => false);
const seen = (locator) => locator.first().waitFor({ timeout: 5000 }).then(() => true, () => false);
const fits = (page) => page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth);
const sessions = (page) => page.evaluate(() => Object.keys(window.localStorage).filter((k) => k.endsWith('-auth-token')).length);
// A set-up person with a session of their own, on Profile. answer(user id) says what the function does.
async function person(who, answer, viewport = { width: 1440, height: 900 }) {
  await auth('signup', { email: mail(who), password: SECRET });
  sql(`insert into gear.profile_setting (profile_id) select id from auth.users where email = '${mail(who)}' on conflict do nothing`);
  const page = await (await browser.newContext({ viewport })).newPage();
  page.setDefaultTimeout(5000);
  const calls = [];
  await page.route('**/functions/v1/delete-account', async (r) => {
    if (r.request().method() === 'OPTIONS') return r.fulfill({ status: 204, headers: CORS });
    const token = (r.request().headers().authorization ?? '').replace(/^Bearer /, '');
    const id = JSON.parse(Buffer.from(token.split('.')[1] ?? '', 'base64url').toString() || '{}').sub ?? 'nobody';
    calls.push(`${r.request().method()} ${id}`);
    return answer(r, id);
  });
  await signIn(page, mail(who), SECRET);
  await page.goto(`${url}/profile`);
  await button(page, 'Save').waitFor();
  return { page, calls, id: sql(`select id from auth.users where email = '${mail(who)}'`) };
}
async function signIn(page, email, secret) {
  await page.goto(`${url}/sign-in`);
  await field(page, 'Email').fill(email);
  await field(page, 'Password').fill(secret);
  await button(page, 'Sign in').click();
  await button(page, 'Sign out').waitFor();
}
const remove = (id) => sql(`delete from auth.users where id = '${id}'`);
const gone = (r) => r.fulfill({ status: 204, headers: CORS });
const refused = (r) => r.fulfill({ status: 500, headers: CORS, contentType: 'application/json', body: '{"error":"x"}' });
try {
  // 1. The card, and a delete that works.
  const one = await person('one', async (r, id) => { await wait(400); remove(id); return gone(r); });
  const { page } = one;
  const text = (await card(page).textContent()).replace(/\s+/g, ' ');
  ok('Profile says what goes, in Campsites too, and that there is no undo', ['for Gear, Campsites and every other Forge Outdoors app', 'everything you saved in Campsites', 'There is no undo.'].every((t) => text.includes(t)), text);
  ok('it is the last card on the page', await card(page).evaluate((el) => [...document.querySelectorAll('main section')].at(-1) === el));
  const go = card(page).getByRole('button');
  const typed = field(page, 'Type DELETE to confirm');
  const states = [await go.isDisabled()];
  for (const t of ['delete', 'DELET', 'DELETE ']) { await typed.fill(t); states.push(await go.isDisabled()); }
  same('the button is off until exactly DELETE is typed', states.join(), 'true,true,true,true');
  await typed.fill('DELETE');
  ok('and on once it is', await go.isEnabled());
  await page.evaluate(() => { window.sessionStorage.setItem('gearforge.kit-start.x', '{}'); window.localStorage.setItem('gearforge.invite', 'CHECKx'); });
  const household = sql(`select default_household_id from forge.profile_setting where profile_id = '${one.id}'`);
  const visited = [];
  page.on('framenavigated', (f) => { if (f === page.mainFrame()) visited.push(new URL(f.url()).pathname); });
  const logout = page.waitForRequest((r) => r.url().includes('/auth/v1/logout'), { timeout: 5000 }).then((r) => new URL(r.url()).searchParams.get('scope'), () => 'none');
  await go.click();
  ok('it is off, and says so, while the request runs', (await seen(button(page, 'Deleting your account…'))) && (await go.isDisabled()));
  ok('afterwards the home page says it is done', (await landed(page, '/')) && (await seen(page.getByRole('status').getByText(DONE, { exact: true }))), page.url());
  same('one request, made as that person', one.calls.join(), `POST ${one.id}`);
  same('the session ends in this browser only', await logout, 'local');
  await wait(500);
  same('no session is left', String(await sessions(page)), '0');
  ok('the message stays, and the way there showed no other page', new URL(page.url()).pathname === '/' && (await page.getByText(DONE, { exact: true }).count()) === 1 && visited.every((p) => p === '/'), visited.join());
  ok('the front page is the signed-out one', (await page.getByRole('link', { name: 'Sign in', exact: true }).count()) === 1 && (await button(page, 'Sign out').count()) === 0);
  same('no kit draft or invite is left behind', await page.evaluate(() => `${window.sessionStorage.getItem('gearforge.kit-start.x')} ${window.localStorage.getItem('gearforge.invite')}`), 'null null');
  same('the user and the household are gone', sql(`select (select count(*) from auth.users where id = '${one.id}') || ',' || (select count(*) from forge.household where id = ${household})`), '0,0');
  ok('and signing in fails', !(await auth('token?grant_type=password', { email: mail('one'), password: SECRET })).ok);
  await signIn(page, 'pat@gearforge.test', 'gearforge-pat');
  // The entry the delete left in this browser's history, opened again: the router keeps its state under usr.
  await page.evaluate((id) => window.history.replaceState({ usr: { deletedUserId: id }, key: 'check', idx: 0 }, '', '/'), one.id);
  await page.reload();
  ok('someone else can then sign in here, and opening that page again doesn\'t sign them out', (await landed(page, '/gear')) && (await seen(button(page, 'Sign out'))) && (await sessions(page)) === 1, page.url());

  // 2. Deletes that fail.
  let mode = 'refuse';
  const two = await person('two', async (r, id) => {
    if (mode === 'refuse') return refused(r);
    if (mode === 'drop') return r.abort();
    remove(id);
    return r.abort();
  });
  const confirm = async (p) => { await field(p, 'Type DELETE to confirm').fill('DELETE'); await card(p).getByRole('button').click(); };
  const failure = card(two.page).getByRole('alert');
  await confirm(two.page);
  ok('a refused delete says so', (await seen(failure)) && (await failure.textContent()) === FAILED);
  ok('and the person stays signed in, on Profile, and can try again', new URL(two.page.url()).pathname === '/profile' && (await sessions(two.page)) === 1 && (await card(two.page).getByRole('button').isEnabled()) && exists('two'));
  mode = 'drop';
  await card(two.page).getByRole('button').click();
  await wait(300);
  ok('so does a dropped connection', (await seen(failure)) && (await failure.textContent()) === FAILED && (await sessions(two.page)) === 1 && exists('two'));
  mode = 'lost';
  await card(two.page).getByRole('button').click();
  ok('when the account went but the answer was lost, it still says it is done', (await landed(two.page, '/')) && (await seen(two.page.getByText(DONE, { exact: true }))) && !exists('two'), two.page.url());

  // 3. On a phone, and for an admin.
  const phone = await person('three', refused, { width: 390, height: 844 });
  await confirm(phone.page);
  await seen(card(phone.page).getByRole('alert'));
  ok('the card fits a phone', await fits(phone.page));
  const admin = await (await browser.newContext()).newPage();
  admin.setDefaultTimeout(5000);
  await signIn(admin, 'admin@gearforge.test', 'gearforge-admin');
  await admin.goto(`${url}/profile`);
  ok('an admin sees Start over, and no Delete account', (await seen(admin.getByRole('region', { name: 'Start over' }))) && (await card(admin).count()) === 0);
  const plain = await (await browser.newContext()).newPage();
  await plain.goto(`${url}/`);
  ok('the home page says nothing about it otherwise', (await seen(plain.getByRole('heading', { level: 1 }))) && (await plain.getByText(DONE).count()) === 0);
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
timeout 120 node /tmp/gf-checks/delete-check.mjs; echo "delete check exit $?"
# expect: 22 PASS lines and no FAIL line, then "delete check exit 0"   (it makes its own accounts, and deletes them)
git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.14.md" | awk 'index($0, "cat > /tmp/gf-checks/reset-check.mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > /tmp/gf-checks/reset-check.mjs; timeout 120 node /tmp/gf-checks/reset-check.mjs > /tmp/gf-checks/reset-check.log 2>/dev/null; echo "reset-check exit $? $(grep -c '^PASS' /tmp/gf-checks/reset-check.log) $(grep -c '^FAIL' /tmp/gf-checks/reset-check.log)"
# expect: reset-check exit 0 28 0   (Task 34's check, from the archived plan)
git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.13.md" | awk 'index($0, "cat > /tmp/gf-checks/v113.sed <<") { f = 1; next } f && /^EOF$/ { exit } f' > /tmp/gf-checks/v113.sed; wc -l < /tmp/gf-checks/v113.sed
# expect: 15   (the swaps Task 33 needed for the earlier checks below)
MB="$(git merge-base main HEAD)"; for x in task-v1.11.md:group-rules-check task-v1.11.md:group-check task-v1.12.md:lines-check; do n="${x#*:}"; git show "$MB:ralphloop/archive/${x%%:*}" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/householdId: 1, source: null/householdId: 1, otherTypes: [], source: null/' > "/tmp/gf-checks/$n.mjs"; timeout 300 node --experimental-strip-types --no-warnings "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done
# expect: three lines: "group-rules-check exit 0 8 0", "group-check exit 0 20 0", "lines-check exit 0 23 0"   (Task 31's and Task 32's checks, from the archived plans)
timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'" && mkdir -p /tmp/gf-checks && for n in gear-check kit-check trip-check setup-check paging-check locations-check details-check events-check logbook-check photos-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.10.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/div\.bg-gray-50\.border-y/div.bg-gray-100.border-y-2/g' -e 's/\(getByText(.Nothing logged yet\..)\)\.count()) === 1/\1.waitFor({ timeout: 10000 }).then(() => 1, () => 0)) === 1/g' -e 's/GearForge is invite-only during the beta\./Gear is invite-only during the beta./' -e 's/Welcome to GearForge/Welcome to Gear/g' -e 's/Your access to GearForge is paused/Your access to Gear is paused/' -e "s/tbody tr td:first-child')\.allTextContents/tbody tr td:first-child a').allTextContents/g" -e "s/dueRows\.first()\.locator('td')\.first()/dueRows.first().locator('td a').first()/" -e "s/\(one\|again\|three\)\.waitForURL('\*\*\/gear'/\1.waitForURL('**\/kits\/start'/" -e "s/path(\(one\|again\|three\)) === '\/gear'/path(\1) === '\/kits\/start'/" -e "s#const hrefs = await pat\.locator('tbody tr td:first-child a')#await pat.getByRole('button', { name: 'CHECK twin ×2' }).click(); &#" -e "s#Object\.assign(shown, await page\.getByRole('row')\.evaluateAll((all) => Object\.fromEntries(all\.slice(1)\.map(#while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); Object.assign(shown, await page.getByRole('row').evaluateAll((all) => Object.fromEntries(all.slice(1).filter((r) => r.querySelector('a')).map(#" -e "s#(await page\.getByRole('row')\.count()) === promised + 1#(await (async () => { while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); return page.locator('tbody tr td:first-child a').count(); })()) === promised#" -e 's/offset=1000/id=lt\\./g' -f /tmp/gf-checks/v113.sed > "/tmp/gf-checks/$n.mjs"; done; for n in gear-check kit-check trip-check setup-check paging-check locations-check details-check events-check logbook-check photos-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do timeout 400 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done; timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'"
# expect: seventeen lines: "gear-check exit 0 12 0", "kit-check exit 0 12 0", "trip-check exit 0 18 0", "setup-check exit 0 20 0", "paging-check exit 0 16 0", "locations-check exit 0 28 0", "details-check exit 1 27 1", "FAIL the standard fields come first, under no heading, then the groups in order", "events-check exit 0 17 0", "logbook-check exit 0 24 0", "photos-check exit 0 30 0", "phone-check exit 0 11 0", "needs-check exit 0 32 0", "start-check exit 0 52 0", "robin-check exit 0 18 0", "library-admin-check exit 0 43 0", "setup-again-check exit 0 20 0"   (exit code, PASS count, FAIL count, and the one expected failure of the details check, as on main; they pass only with the swaps D165, D170 and D177 list. The sort, care and look checks aren't run: they went stale on main before this task, D190)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from gear.care_task) || ',' || (select count(*) from gear.item_event) || ',' || (select count(*) from forge.item where name like '%CHECK %') || ',' || (select count(*) from gear.item_photo) || ',' || (select count(*) from storage.objects where bucket_id = 'item-photos') || ',' || (select count(*) from gear.invite where note like 'CHECK %') || ',' || (select count(*) from auth.users where email like 'check-invite-%' or email like 'check-reset-%' or email like 'check-delete-%') || ',' || (select count(*) from forge.item where lower(name) like 'check %') || ',' || (select count(*) from forge.collection where name like 'CHECK %')"
# expect: 6,14,0,0,0,0,0,0,0   (Robin's care tasks and events from the seed; nothing left by any check, lower-case names and kits included, so this block can run twice on one database)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
for f in $(ls supabase/migrations/*.sql | awk -F/ '$NF >= "20261117"'); do sed 's/--.*$//' "$f" | tr '\n' ' ' | tr ';' '\n' | tr 'A-Z' 'a-z' | grep -E '(create|alter|drop)( or replace)?( materialized)? (table|view|function|procedure|type|domain|sequence|extension)( if (not )?exists)? public\.|\bon (table |function |sequence |all tables in schema |all functions in schema |all sequences in schema |schema )?public\b|\bschema public\b|comment on [a-z ]+ public\.' | sed "s|^|$f: |"; done; echo "public grep done"
# expect: only the line "public grep done"   (no GearForge migration statement, even one spread over several lines, creates, changes or grants anything in public; references to public.profile are fine)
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
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/deleteAccount.ts -e src/components/account/DeleteAccountCard.tsx -e src/auth/session.tsx -e src/pages/HomePage.tsx -e src/pages/ProfilePage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [ ] **Step 3: Commit Task 36**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src ralphloop/task.md
git commit -m "Task 36: Delete account"
```

**QC (for Shawn, in the browser):**
- On the review app, as pat: Profile ends with a Delete account card, and its button is off until DELETE is typed. Don't press it there: the local stack has no delete function, so it only says the account wasn't deleted.
- As admin: Profile shows Start over and no Delete account.
- On the live site after the deploy, with a plus address of your own that has a photo in Gear: delete the account from Profile. The home page says it is done, and neither Gear nor Campsites lets you sign in with it.

---

## Self-Review Notes (v1.15)

**How the code was checked.** The seven files were written and run in a scratch copy of `main` (`eadb5ab`) on a throwaway stack, and both tasks were generated from those files. Then the committed plan was replayed there as the loop runs it, each step committed, and each task's Verify run twice on one database, with every line compared with its expected result.

**The real functions.** The two Edge Functions live in Campsites' repo, so the loop's stack doesn't have them and Task 36's check answers in their place. The planner ran the real ones, with the photo helper this feature needs, on the scratch stack, against Task 35's migration: no token and the public key get 401; a non-admin gets 403 from the admin function; no files; 1,130 files; a member of a shared household gives up only their own files; Storage refusing a removal gives 500 and leaves the account and its files, and a second run finishes; without the migration, 500 and nothing gone; an admin deletes someone, files included; a bystander keeps everything. Supabase then answers `user_not_found`, which is what the page looks for.

**Break-tests.** The migration, 11 changes, each caught by `03100`: other members ignored; the folder matched without its slash; any bucket; no limit; the wrong order; no order at all; `authenticated` allowed; `anon` allowed; `service_role` refused; `security definer`; only files with a photo row. The page, 18 changes, each built and caught by the delete check: the button on without DELETE, on for any case, or on while running; a refusal believed done; a lost answer not looked into; any session error taken for a deleted account; the session ended before the move to the home page (it shows sign-in on the way); the session not ended; ended everywhere; someone else's session ended; no message; the message always there; an invite or a kit draft left behind; shown to admins; Campsites not mentioned; a failure not shown; stuck after a failure.

**The earlier checks.** The same nineteen as Task 34, with the same results, plus Task 34's own reset check. The sort, care and look checks are still left out (D190). Task 35 runs none of them: it changes no page.

**Reviews.** Codex adversary round 1: one Med, the test didn't hold the function to its name order, and one Low; both fixed. Round 2: one High, rebutted (it missed the file that sorts first; the test passes on a real database), one Med, two members of a shared household leaving at the same moment, put to the gate as D201, and one Low. The planner's own replay found two step checks that depended on what had run before; both fixed.

**Task boundaries.** Two tasks, because they go live apart: Task 35's migration first, then Campsites' two functions, then Task 36's card. The loop may build Task 36 as soon as Task 35 is merged. Its PR must wait (see Task 36). The migration's kind of change, one new function and its grants, is one this loop has built before (Tasks 28 to 30), so there is no new ratify proof run.

**Order check.** Task 35's test needs its migration, one step earlier. Task 36's five files need each other to build, so they go in together; none of them uses the generated types.

## Out of Scope (v1.15)

The two Edge Functions and their deploy (Campsites' repo; the tested code is handed over with this plan); pushing the migration to the hosted project (the deploy repo); a nightly sweep for files left behind (D106); asking for the password again; deleting an account from the Access paused page or before setup, which Campsites' own page still offers; the stale sort, care and look checks (D190).
