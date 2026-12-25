# GearForge Implementation Plan (v1.13)
Tier: L — one migration that replaces three functions, a trigger function and a view (gear with more than one type), with its test, sample data and pages.

> For the loop: `doloop.sh` makes one worker call per unchecked step, in order, inside Task N's own worktree, and opens one PR per task after the gate has passed after every ticked step and ratify has written `RATIFIED: Task N`. The gate is `supabase db reset` and `supabase test db`, the dev seed, `supabase gen types` into `src/lib/database.types.ts`, then `ralphloop/app-check.sh` (lint, typecheck, `vite build`, and a headless Chromium crawl of the build that fails on any console error).
> **v1.13, the fourteenth iteration (Task 33):** Tasks 1 to 32 are done and merged. Their plans and logs are archived, byte for byte, in `ralphloop/archive/` (`task-v1.10.md` for Tasks 1 to 30, `task-v1.11.md` for Task 31, `task-v1.12.md` for Task 32). Global Constraints and Review Focus 1 to 32 below are carried over unchanged, so a "Task N" (N up to 32), a step, or a decision they cite means those files and their decisions files. When this plan merges, the only open boxes are the 6 in Task 33, so the loop starts at Task 33 Step 1. `doloop.sh` runs it on its own; `chain.sh` isn't used. Decisions: `docs/superpowers/reviews/2026-12-25-v1.13-architect-decisions.md` (D175 on).
> Spec: `docs/superpowers/specs/2026-12-25-gearforge-multi-select-types-design.md` (binding); the earlier specs are listed in `ralphloop/archive/task-v1.10.md`. `docs/superpowers/Design.md` and `CONTEXT.md` already describe the result: the plan's PR updated them, and the task doesn't touch them.

**Goal (v1.13):** A piece of gear can be of more than one type. Its form, its care tasks, the My gear filter, ready-made kits and the admin's counts treat it as gear of each of them, and the filter takes several types at once.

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
7. **ForgeDB files are never edited** (ADR 0002). Every migration named before `20261117000000` and the tests `00000` to `00700` come from ForgeDB v0.2.0 (tag `v0.2.0`, commit `331fe24`) and stay byte-identical to it; Task 4 Step 1 and Task 8's Verify check their sha256 values. GearForge's migrations start at `20261117000000` and its tests at `01000`. A task never edits a migration or test that an earlier task created: it only adds files (the `existing migrations and tests untouched` check). The v0.2.0 files are copied onto `main` by the planner after Task 3 merges and before Task 4 starts, never while a task is open. **v1.1:** `main` now has ForgeDB **v0.2.1** (tag `v0.2.1`, commit `e5b9203`: v0.2.0 plus `20261116000400_make_is_current_user_admin_use_is_app_admin.sql` and test `00800`), 32 files; Tasks 9 and 13 check their sha256 values (counts 15 and 17). v1.1 migrations start at `20261121000100`, its tests at `01500`. **v1.3:** its migration is `20261127000100`, its test `01900`. **v1.4:** its migration is `20261128000100`, its test `02000`. **v1.5:** Task 17's migration is `20261130000100` and test `02100`; Task 18's are `20261130000200` and `02200`. **v1.6:** Task 19's migration is `20261212000100` and its test `02300`. **v1.7:** Task 20's migration is `20261212000200` and its test `02400`. **v1.8:** no migration and no test (Tasks 21 and 22 are front end only). **v1.9:** Task 24's migrations are `20261215000100` to `20261215000400` and its tests `02500` to `02700`; Tasks 23 and 25 to 27 have none. **v1.10:** Task 28's migrations are `20261220000100` and `20261220000200` and its tests `02800` and `02900`; Tasks 29 and 30 have none.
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
18. **v1.1: definer functions, and no service role.** A `gear` function may be `security definer` only if `01000` test 9 names it; each admin one starts with `forge_private.is_app_admin()` and then the suspended check, before anything else (`01000` tests 16 and 17), and `execute` goes to `authenticated` only. Nothing uses Supabase's service role: no `service_role` key and no `auth.admin` call anywhere in `src/` (the service-role grep in each v1.1 Verify). The admin sees counts, dates, flags, emails and display names, never an item, kit or trip name (`01800`). **v1.9:** one more function may be `security definer`, the trigger function `gear.clear_item_ticks` (D126): it takes no arguments, no API role may execute it, and `01000` names it apart from the others (test 20). **v1.10:** thirteen more admin functions, the eleven for the library, `gear.admin_check_start_over` and `gear.admin_start_over`, follow the same rules as the others and are listed in `01000` test 9 and `01800` tests 1 and 22. The library functions return library rows: product data an admin curates, which names nobody's gear, so the rule above (never an item, kit or trip name) still holds for people's gear. Start over and its check take no argument: the household comes only from the caller's own default.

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

## Task 33: Gear with more than one type

Spec 2026-12-25. The migration first, then its test and sample data, then the pages. The migration stays off every hosted database until its own rehearsal and push (spec section 7); the loop never pushes one.

**Files:** Create `supabase/migrations/20261225000100_add_other_types.sql`, `supabase/tests/03000_other_types.test.sql`, `src/pages/gear/OtherTypes.tsx`. Replace `supabase/seed.sql`, `src/lib/vocabulary.ts`, `src/lib/items.ts`, `src/lib/care.ts`, `src/lib/kitStart.ts`, `src/pages/gear/ItemFormPage.tsx`, `src/pages/gear/ItemCare.tsx`, `src/lib/gearFilter.ts`, `src/pages/gear/GearListPage.tsx`.

**Interfaces:** Consumes: `forge.item_type` (`item_id`, `type_id`, `is_primary`) under ForgeDB's policies; `forge.type_trait`; `gear.care_task`, `gear.item_event`, `gear.item_need`. Produces: `gear.save_item(p_name, p_type_key, p_values, p_item_id, p_other_type_keys text[] default '{}')` and `gear.save_item_with_location(p_name, p_type_key, p_values, p_location_id, p_item_id, p_library_item, p_other_type_keys text[] default '{}')`, each the only one of its name; `GearItem.otherTypes: ItemType[]`, `ItemDraft.otherTypes: TypeDef[]` and `itemTypes(item): ItemType[]` (`src/lib/items.ts`); `traitsOf(types): TraitDef[]` (`src/lib/vocabulary.ts`); `loadItemCare(itemId, typeIds: number[])` (`src/lib/care.ts`); `GearFilter.typeKeys: readonly string[]` in place of `typeKey`, and `toggleType(typeKeys, key)` (`src/lib/gearFilter.ts`). Nothing later uses them yet.

- [x] **Step 1: Let the save functions, care and the admin's counts take several types**

Copy the files out of the plan with this command; don't type them.

```bash
for p in supabase/migrations/20261225000100_add_other_types.sql; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=33 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 1 line: "229 supabase/migrations/20261225000100_add_other_types.sql"
```

Create `supabase/migrations/20261225000100_add_other_types.sql` with exactly this content (overwrite the file that is there).

~~~sql
-- v1.13 (spec 2026-12-25, section 4): gear with more than one type. An item
-- has one main type (forge.item_type.is_primary) and any number of others,
-- and it is of each of them: its fields, care tasks and the admin's counts
-- follow all its types. ForgeDB's model already allows it, so nothing in
-- forge changes, and existing items need no change.

-- The save functions take the other types, so they are dropped and made
-- again, with the checks and grants they had: with two signatures the API
-- couldn't tell which one a call means.
drop function gear.save_item_with_location(text, text, jsonb, int, int, text);
drop function gear.save_item(text, text, jsonb, int);

-- As before, with p_other_type_keys: the item's whole set of other types, as
-- p_values is all its values. Null or left out means none; a repeated key, or
-- the main type's, counts once; an unknown or null key is refused (22023). A
-- value is accepted when any of the item's types offers its trait.
create function gear.save_item(p_name text, p_type_key text, p_values jsonb default '{}', p_item_id int default null,
                               p_other_type_keys text[] default '{}')
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int := p_item_id;
  v_type_id int;
  v_type_ids int[];  -- the main type and the others, each once
  v_values jsonb := coalesce(p_values, '{}');
  v_key text;
  v_trait record;
  v_text text;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish setting up Gear first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  select t.id into v_type_id from forge.type t where t.key = p_type_key;
  if v_type_id is null then
    raise exception 'there is no type %', p_type_key using errcode = '22023';
  end if;
  for v_key in select k from pg_catalog.unnest(p_other_type_keys) k loop
    if v_key is null or not exists (select 1 from forge.type t where t.key = v_key) then
      raise exception 'there is no type %', coalesce(v_key, '(none)') using errcode = '22023';
    end if;
  end loop;
  select pg_catalog.array_agg(t.id) into v_type_ids
  from forge.type t where t.id = v_type_id or t.key = any (p_other_type_keys);
  if pg_catalog.jsonb_typeof(v_values) <> 'object' then
    raise exception 'p_values must be a JSON object' using errcode = '22023';
  end if;
  for v_key in select pg_catalog.jsonb_object_keys(v_values) loop
    if not exists (select 1 from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
                   where tt.type_id = any (v_type_ids) and tr.key = v_key) then
      raise exception 'none of the item''s types has a trait %', v_key using errcode = '22023';
    end if;
  end loop;

  if v_item_id is null then
    insert into forge.item (name) values (p_name) returning id into v_item_id;
  else
    -- Row level security hides other households' items, so for them this
    -- updates nothing, and the save stops before it changes anything.
    update forge.item i set name = p_name where i.id = v_item_id;
    if not found then
      raise exception 'there is no item % to save', v_item_id using errcode = '42501';
    end if;
    delete from forge.item_type it where it.item_id = v_item_id;
    delete from forge.item_trait v where v.item_id = v_item_id;
  end if;
  insert into forge.item_type (item_id, type_id, is_primary)
  select v_item_id, x.id, x.id = v_type_id from pg_catalog.unnest(v_type_ids) x (id);

  for v_trait in
    select tr.id, tr.data_type, v_values -> tr.key as value
    from forge.trait tr
    where v_values ? tr.key
  loop
    continue when pg_catalog.jsonb_typeof(v_trait.value) = 'null';
    v_text := nullif(pg_catalog.btrim(v_trait.value #>> '{}'), '');
    continue when v_text is null;
    if v_trait.data_type = 'number' then
      insert into forge.item_trait (item_id, trait_id, value_num) values (v_item_id, v_trait.id, v_text::numeric);
    elsif v_trait.data_type = 'boolean' then
      if v_text::boolean then
        insert into forge.item_trait (item_id, trait_id, value_bool) values (v_item_id, v_trait.id, true);
      end if;
    elsif v_trait.data_type = 'date' then
      insert into forge.item_trait (item_id, trait_id, value_date) values (v_item_id, v_trait.id, v_text::date);
    else
      insert into forge.item_trait (item_id, trait_id, value_text) values (v_item_id, v_trait.id, v_text);
    end if;
  end loop;
  return v_item_id;
end;
$$;
revoke execute on function gear.save_item(text, text, jsonb, int, text[]) from public, anon;
grant execute on function gear.save_item(text, text, jsonb, int, text[]) to authenticated;

create function gear.save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id int,
                                             p_item_id int default null, p_library_item text default null,
                                             p_other_type_keys text[] default '{}')
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int;
  v_type_id int;
  v_library_item_id int;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish setting up Gear first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  select t.id into v_type_id from forge.collection_type t where t.key = 'location';
  if p_location_id is not null and not exists (
       select 1 from forge.collection c where c.id = p_location_id and c.collection_type_id = v_type_id) then
    raise exception 'there is no location %', p_location_id using errcode = '22023';
  end if;
  if p_library_item is not null then
    if p_item_id is not null then
      raise exception 'only a new item takes a library item' using errcode = '22023';
    end if;
    select li.id into v_library_item_id from gear.library_item li where li.key = p_library_item and li.is_active;
    if v_library_item_id is null then
      raise exception 'the library has no active item %', p_library_item using errcode = '22023';
    end if;
  end if;
  -- Saving an existing item updates its row first, which locks it until
  -- commit, so two saves of one item can't both leave a location behind.
  v_item_id := gear.save_item(p_name, p_type_key, p_values, p_item_id, p_other_type_keys);
  delete from forge.item_collection ic
  using forge.collection c
  where ic.item_id = v_item_id and c.id = ic.collection_id and c.collection_type_id = v_type_id;
  if p_location_id is not null then
    insert into forge.item_collection (item_id, collection_id) values (v_item_id, p_location_id);
  end if;
  if v_library_item_id is not null then
    insert into gear.item_source (item_id, library_item_id) values (v_item_id, v_library_item_id);
  end if;
  return v_item_id;
end;
$$;
revoke execute on function gear.save_item_with_location(text, text, jsonb, int, int, text, text[]) from public, anon;
grant execute on function gear.save_item_with_location(text, text, jsonb, int, int, text, text[]) to authenticated;

-- A type's care task covers every item of that type, main type or not. Both
-- keep their exists test, so a task and an item still make one row at most.
create or replace function gear.check_item_event_care_task()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.care_task_id is not null and not exists (
       select 1
       from gear.care_task t
       join forge.item i on i.id = new.item_id
       where t.id = new.care_task_id
         and (t.item_id = i.id
              or (t.type_id is not null and i.household_id = t.household_id
                  and exists (select 1 from forge.item_type it
                              where it.item_id = i.id and it.type_id = t.type_id)))) then
    raise exception 'care task % does not cover item %', new.care_task_id, new.item_id using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace view gear.care_due with (security_invoker = true) as
select
  t.id as care_task_id,
  i.id as item_id,
  i.name as item_name,
  i.is_active as item_is_active,
  t.title,
  t.interval_days,
  t.type_id,
  last_done.occurred_on as last_done_on,
  case when t.interval_days is null then null
       else coalesce(last_done.occurred_on, bought.value_date, t.starts_on) + t.interval_days
  end as next_due_on
from gear.care_task t
join forge.item i
  on (i.id = t.item_id
      or (t.type_id is not null and i.household_id = t.household_id
          and exists (select 1 from forge.item_type it where it.item_id = i.id and it.type_id = t.type_id)))
left join lateral (
  select max(e.occurred_on) as occurred_on from gear.item_event e where e.care_task_id = t.id and e.item_id = i.id
) last_done on true
left join lateral (
  select v.value_date from forge.item_trait v join forge.trait tr on tr.id = v.trait_id
  where v.item_id = i.id and tr.key = 'purchase_date'
) bought on true
where not exists (select 1 from gear.item_need n where n.item_id = i.id);

-- How many items are of each type. An item with two types counts in both.
create or replace function gear.admin_list_types()
returns table (
  key text,
  name text,
  item_count int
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
  select t.key,
         t.name,
         (select count(*)::int from forge.item_type it where it.type_id = t.id)
  from forge.type t
  order by t.name collate "C", t.key collate "C";
end;
$$;
~~~

- [x] **Step 2: Test it, and give a sample item two types**

`seed.sql` changes in one place: Robin's Rain jacket is also Clothing.

Copy the files out of the plan with this command; don't type them.

```bash
for p in supabase/tests/03000_other_types.test.sql supabase/seed.sql; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=33 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 2 lines: "143 supabase/tests/03000_other_types.test.sql", "433 supabase/seed.sql"
```

Create `supabase/tests/03000_other_types.test.sql` with exactly this content (overwrite the file that is there).

~~~sql
-- v1.13 (spec 2026-12-25, sections 4 and 8): gear with more than one type.
-- Pat has the gear and Sam is another household; Sue is suspended and Lee
-- never finished setup; Ada is an app admin.
begin;
select plan(39);

select tests.create_user('ot-pat@example.test') as pat \gset
select tests.create_user('ot-sam@example.test') as sam \gset
select tests.create_user('ot-sue@example.test') as sue \gset
select tests.create_user('ot-lee@example.test') as lee \gset
select tests.create_user('ot-ada@example.test') as ada \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'sue'::uuid), (:'ada'::uuid);
update public.profile set is_admin = true where id = :'ada'::uuid;
-- Each item's types, the main one first and in capitals, and its values.
create temporary view saved as
  select i.id, i.name,
         (select string_agg(case when it.is_primary then upper(ty.key) else ty.key end, ',' order by it.is_primary desc, ty.key collate "C")
          from forge.item_type it join forge.type ty on ty.id = it.type_id where it.item_id = i.id) as types,
         (select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_bool::text, v.value_date::text), ','
                            order by tr.key collate "C")
          from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = i.id) as traits
  from forge.item i;
grant select on saved to authenticated;
select id as rain_gear from forge.type where key = 'rain_gear' \gset
select id as tent_type from forge.type where key = 'tent' \gset

select is(
  (select string_agg(p.proname || '(' || pg_catalog.pg_get_function_identity_arguments(p.oid) || ')', '; ' order by p.proname collate "C")
   from pg_catalog.pg_proc p where p.pronamespace = 'gear'::regnamespace and p.proname in ('save_item', 'save_item_with_location')),
  'save_item(p_name text, p_type_key text, p_values jsonb, p_item_id integer, p_other_type_keys text[]); '
  || 'save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id integer, p_item_id integer, p_library_item text, p_other_type_keys text[])',
  'each save function has one signature, so the API can tell which one a call means');

-- Saving the set of types.
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam shell', 'clothing', '{}', null, '{rain_gear}') as sam_shell \gset
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Tarp', 'other', '{"weight": 500, "length": 300}', null, '{tarp,food}') as tarp \gset
select is((select types || '|' || traits from saved where id = :tarp), 'OTHER,food,tarp|length=300,weight=500',
  'an item is saved with its main type and the others, and a value only another type offers');
select is((select count(*) from forge.item_type where item_id = :tarp and is_primary), 1::bigint, 'it has one main type');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500, "length": 300}', :tarp, '{other}');
select is((select types || '|' || traits from saved where id = :tarp), 'TARP,other|length=300,weight=500',
  'saving again replaces the whole set; the main type and another swapped keep a value only one of them offers');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500}', :tarp, '{tent,tarp,tent,other}');
select is((select types from saved where id = :tarp), 'TARP,other,tent', 'a repeated type, and the main type named again, count once');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500}', :tarp, null);
select is((select types from saved where id = :tarp), 'TARP', 'null means no other types');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500}', :tarp, '{tent}');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500}', :tarp);
select is((select types from saved where id = :tarp), 'TARP', 'and so does leaving them out');

-- A trait two of its types offer is one value; one that none offers is refused.
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500, "material": "silnylon"}', :tarp, '{tent,food}');
select is((select types || '|' || traits from saved where id = :tarp), 'TARP,food,tent|material=silnylon,weight=500', 'a value two of its types offer is stored once');
select throws_ok(format($$select gear.save_item('TEST Changed', 'tarp', '{"worn": true}', %s, '{tent}')$$, :tarp), '22023', null,
  'a trait none of its types offers is refused');
select throws_ok(format($$select gear.save_item('TEST Changed', 'other', '{"length": 300}', %s, '{food}')$$, :tarp), '22023', null,
  'and so is one only a type it no longer has offers');
select throws_ok(format($$select gear.save_item('TEST Changed', 'tarp', '{}', %s, '{tent,no_such_type}')$$, :tarp), '22023', null, 'an unknown other type is refused');
select throws_ok(format($$select gear.save_item('TEST Changed', 'tarp', '{}', %s, array['tent', null])$$, :tarp), '22023', null, 'and so is a null one');
select is((select name || '|' || types || '|' || traits from saved where id = :tarp), 'TEST Tarp|TARP,food,tent|material=silnylon,weight=500',
  'and a refused save leaves the item as it was');

-- The function the app calls.
select gear.save_item_with_location('TEST Lamp', 'headlamp', '{}', null, null, 'headlamp', '{electronics}') as lamp \gset
select is((select types from saved where id = :lamp), 'HEADLAMP,electronics', 'the app''s save passes the other types on, with a library item too');
select gear.save_item_with_location('TEST Lamp', 'electronics', '{"expires_on": "2030-01-01"}', null, :lamp, null, '{headlamp}');
select is((select types || '|' || traits from saved where id = :lamp), 'ELECTRONICS,headlamp|expires_on=2030-01-01', 'and on an existing item');

-- Who may save them.
select throws_ok(format($$select gear.save_item('TEST Stolen', 'tent', '{}', %s, '{tarp}')$$, :sam_shell), '42501', null, 'another household''s item is refused');
select throws_ok(format($$insert into forge.item_type (item_id, type_id) values (%s, %s)$$, :sam_shell, :tent_type), '42501', null,
  'and its types can''t be added to directly');
select tests.clear_authentication();
select is((select name || '|' || types from saved where id = :sam_shell), 'TEST Sam shell|CLOTHING,rain_gear', 'and it keeps its name and types');
select tests.authenticate_as(:'sue'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;
select tests.authenticate_as(:'sue'::uuid);
select throws_ok($$select gear.save_item('TEST Sue', 'tent', '{}', null, '{tarp}')$$, '42501', 'your access to Gear is paused', 'a suspended person can''t save gear');
select throws_ok($$select gear.save_item_with_location('TEST Sue', 'tent', '{}', null, null, null, '{tarp}')$$, '42501', 'your access to Gear is paused', 'by either function');
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select throws_ok($$select gear.save_item('TEST Lee', 'tent', '{}', null, '{tarp}')$$, '42501', 'finish setting up Gear first (during the beta it needs an invite)',
  'nor can someone never set up');
select tests.authenticate_as_anon();
select throws_ok($$select gear.save_item('TEST anon', 'tent', '{}', null, '{tarp}')$$, '42501', null, 'nor a visitor');
select throws_ok($$select gear.save_item_with_location('TEST anon', 'tent', '{}', null, null, null, '{tarp}')$$, '42501', null, 'by either function');

-- A type's care task covers an item of the type, main type or not.
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item('TEST Jacket', 'clothing', '{}', null, '{rain_gear,footwear}') as jacket \gset
insert into gear.care_task (type_id, title, interval_days) values (:rain_gear, 'TEST Re-apply DWR', 365) returning id as dwr \gset
select is((select string_agg(item_name, ',' order by item_name collate "C") from gear.care_due where care_task_id = :dwr), 'TEST Jacket',
  'a type task covers an item that has the type as another type, in one row, and no other household''s gear');
select tests.clear_authentication();
select is((select string_agg(item_name, ',' order by item_name collate "C") from gear.care_due where care_task_id = :dwr), 'TEST Jacket',
  'nor does the view itself, read with no row level security, reach another household''s gear of the type');
select tests.authenticate_as(:'pat'::uuid);
select lives_ok(format($$insert into gear.item_event (item_id, care_task_id, kind, occurred_on, title) values (%s, %s, 'maintenance', current_date, 'TEST Sprayed')$$, :jacket, :dwr),
  'and doing it is logged');
select is((select last_done_on from gear.care_due where care_task_id = :dwr), current_date, 'which moves its date');
select throws_ok(format($$insert into gear.item_event (item_id, care_task_id, kind, occurred_on, title) values (%s, %s, 'maintenance', current_date, 'TEST Wrong')$$, :tarp, :dwr),
  '23514', null, 'an item of other types isn''t covered');
select gear.save_item('TEST Jacket', 'rain_gear', '{}', :jacket, '{clothing}');
select is((select count(*) from gear.care_due where care_task_id = :dwr and item_id = :jacket), 1::bigint, 'swapping the types keeps it covered, once');

-- The logbook and a list still give one row, with the main type.
select is((select string_agg(type_name, ',') from gear.logbook where item_id = :jacket), (select name from forge.type where key = 'rain_gear'),
  'the logbook has one row per event, with the main type');
insert into forge.collection (collection_type_id, name) select t.id, 'TEST Kit' from forge.collection_type t where t.key = 'kit' returning id as kit \gset
insert into forge.item_collection (item_id, collection_id) values (:jacket, :kit), (:tarp, :kit);
select is((select string_agg(item_name || ':' || type_key, ',' order by item_name collate "C") from gear.list_contents(:kit)), 'TEST Jacket:rain_gear,TEST Tarp:tarp',
  'a list has one row per entry, with the main type');

-- Taking the type off.
select gear.save_item('TEST Jacket', 'clothing', '{}', :jacket);
select is((select count(*) from gear.care_due where care_task_id = :dwr), 0::bigint, 'without the type, the task no longer covers it');
select throws_ok(format($$insert into gear.item_event (item_id, care_task_id, kind, occurred_on, title) values (%s, %s, 'maintenance', current_date, 'TEST Late')$$, :jacket, :dwr),
  '23514', null, 'and can''t be logged on it');
select is((select count(*) from gear.item_event where item_id = :jacket and care_task_id = :dwr), 1::bigint, 'what was logged stays');
select lives_ok(format($$update gear.item_event set notes = 'TEST noted' where item_id = %s and care_task_id = %s$$, :jacket, :dwr), 'and can still be edited');
select is((select notes from gear.item_event where item_id = :jacket and care_task_id = :dwr), 'TEST noted', 'which is saved');

-- The admin's counts: an item counts once under each of its types.
select tests.authenticate_as(:'ada'::uuid);
select forge.ensure_profile();
select item_count as tents from gear.admin_list_types() where key = 'tent' \gset
select item_count as tarps from gear.admin_list_types() where key = 'tarp' \gset
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item('TEST Shelter', 'tent', '{}', null, '{tarp}');
select tests.authenticate_as(:'ada'::uuid);
select is((select item_count from gear.admin_list_types() where key = 'tent') - :tents, 1, 'the admin''s count goes up by one for the main type');
select is((select item_count from gear.admin_list_types() where key = 'tarp') - :tarps, 1, 'and by one for the other type');
select tests.clear_authentication();
select is((select count(*) from forge.item_type it join forge.item i on i.id = it.item_id where i.name = 'TEST Shelter'), 2::bigint, 'for one item with two types');

select * from finish();
rollback;
~~~

Create `supabase/seed.sql` with exactly this content (overwrite the file that is there).

~~~sql
-- Local development seed: the four dev users, their households and their
-- GearForge settings. Local only, and safe to re-run: fixed ids for users and
-- "only if missing" for everything else. Every block checks that its tables
-- exist first (to_regclass), so the seed works at every stage of the build.
-- The users have reserved .test emails and dev-only passwords (the README
-- lists them), so the loop's console check and the review app can sign in on
-- a local stack. Never use them, or these users, anywhere else.

-- Users. GoTrue's token columns must be '' and never NULL, or sign-in breaks.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change,
  email_change_token_current, phone_change, phone_change_token, reauthentication_token
)
select v.id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', v.email,
  extensions.crypt(v.secret, extensions.gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}'::jsonb, jsonb_build_object('display_name', v.display_name), now(), now(),
  '', '', '', '', '', '', '', ''
from (values
  ('9ea70000-0000-4000-8000-000000000001'::uuid, 'admin@gearforge.test', 'Ada Admin', 'gearforge-admin'),
  ('9ea70000-0000-4000-8000-000000000002'::uuid, 'pat@gearforge.test', 'Pat Paddler', 'gearforge-pat'),
  ('9ea70000-0000-4000-8000-000000000003'::uuid, 'sam@gearforge.test', 'Sam Hiker', 'gearforge-sam'),
  ('9ea70000-0000-4000-8000-000000000004'::uuid, 'robin@gearforge.test', 'Robin River', 'gearforge-robin')
) as v (id, email, display_name, secret)
on conflict (id) do nothing;

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select u.id, u.id, u.id::text, 'email',
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), now(), now(), now()
from auth.users u
where u.id in ('9ea70000-0000-4000-8000-000000000001', '9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003',
  '9ea70000-0000-4000-8000-000000000004')
on conflict do nothing;

-- The dev admin. is_admin can't be set through the API; the seed runs as the owner.
do $$
begin
  if to_regclass('public.profile') is not null then
    update public.profile set is_admin = true
    where id = '9ea70000-0000-4000-8000-000000000001' and not is_admin;
  end if;
end $$;

-- Households: the same path as the app, forge.ensure_profile(), run as each user.
do $$
declare
  v_id uuid;
begin
  if to_regprocedure('forge.ensure_profile()') is null then
    return;
  end if;
  foreach v_id in array array['9ea70000-0000-4000-8000-000000000001', '9ea70000-0000-4000-8000-000000000002',
                              '9ea70000-0000-4000-8000-000000000003', '9ea70000-0000-4000-8000-000000000004']::uuid[] loop
    perform set_config('request.jwt.claims', json_build_object('sub', v_id, 'role', 'authenticated')::text, true);
    perform forge.ensure_profile();
  end loop;
  perform set_config('request.jwt.claims', '', true);
end $$;

-- GearForge settings, so the dev users skip first-time setup. Sam uses metric,
-- so both unit systems can be seen in the review app.
do $$
begin
  if to_regclass('gear.profile_setting') is null then
    return;
  end if;
  insert into gear.profile_setting (profile_id, weight_unit) values
    ('9ea70000-0000-4000-8000-000000000001', 'imperial'),
    ('9ea70000-0000-4000-8000-000000000002', 'imperial'),
    ('9ea70000-0000-4000-8000-000000000003', 'metric'),
    ('9ea70000-0000-4000-8000-000000000004', 'imperial')
  on conflict (profile_id) do nothing;
end $$;

-- Sample gear, kits and trips, so every screen has something to show.
-- Pat: about 25 items across the types (one with no weight), two kits (Base
-- kit, and Cook kit with a nested Fuel bag), and two trips. Boundary Waters is
-- part-ticked and has trip-only entries: a worn rain jacket (which overrides
-- the Base kit's entry), boots and food. Sam: a small set (a kit with a nested
-- kit, and a trip), so the loop's console check, which follows at most 25
-- links per person, reaches every kind of page; Pat's item links alone would
-- use up that budget. Admin has nothing, so the empty states show.
-- Each person's sample data goes in only while their household is empty (no
-- items and no lists), so a re-run adds nothing, and renaming or deleting a
-- sample trip in the review app never brings back a second set.
create or replace function pg_temp.seed_list(p_household_id int, p_type_key text, p_name text) returns int
language sql as $$
  insert into forge.collection (household_id, collection_type_id, name)
  select p_household_id, t.id, p_name from forge.collection_type t where t.key = p_type_key
  returning id;
$$;

create or replace function pg_temp.seed_item(p_household_id int, p_type_key text, p_name text, p_brand text,
                                             p_grams numeric, p_is_consumable boolean) returns int
language plpgsql as $$
declare
  v_id int;
begin
  insert into forge.item (household_id, name) values (p_household_id, p_name) returning id into v_id;
  insert into forge.item_type (item_id, type_id, is_primary) select v_id, t.id, true from forge.type t where t.key = p_type_key;
  if p_brand is not null then
    insert into forge.item_trait (item_id, trait_id, value_text) select v_id, t.id, p_brand from forge.trait t where t.key = 'brand';
  end if;
  if p_grams is not null then
    insert into forge.item_trait (item_id, trait_id, value_num) select v_id, t.id, p_grams from forge.trait t where t.key = 'weight';
  end if;
  if p_is_consumable then
    insert into forge.item_trait (item_id, trait_id, value_bool) select v_id, t.id, true from forge.trait t where t.key = 'consumable';
  end if;
  return v_id;
end;
$$;

do $$
declare
  v_pat uuid := '9ea70000-0000-4000-8000-000000000002';
  v_sam uuid := '9ea70000-0000-4000-8000-000000000003';
  v_hh int;
  v_items jsonb := '{}'::jsonb;
  v_base int;
  v_cook int;
  v_fuel_bag int;
  v_bwca int;
  v_sht int;
  v_day int;
  v_snack_bag int;
  v_lake int;
  r record;
begin
  -- Needs the vocabulary and ForgeDB v0.2.0 (list entry quantity and traits).
  if to_regclass('forge.item_collection_trait') is null
     or not exists (select 1 from forge.collection_type where key = 'trip') then
    return;
  end if;

  v_hh := (select s.default_household_id from forge.profile_setting s where s.profile_id = v_pat);
  if v_hh is not null and not exists (select 1 from forge.item i where i.household_id = v_hh)
     and not exists (select 1 from forge.collection c where c.household_id = v_hh) then
    for r in select * from (values
        ('tent', 'Tent, 2P', 'Big Agnes', 1640, false),
        ('tarp', 'Tarp', 'Sea to Summit', 340, false),
        ('sleeping_bag', 'Sleeping bag 20°F', 'Western Mountaineering', 1050, false),
        ('sleeping_pad', 'Sleeping pad', 'Therm-a-Rest', 480, false),
        ('pillow', 'Pillow', null, 85, false),
        ('backpack', 'Backpack 60 L', 'Granite Gear', 1250, false),
        ('dry_bag', 'Dry bag 20 L', null, 120, false),
        ('stove', 'Stove', 'MSR', 85, false),
        ('cookware', 'Cook pot 1 L', 'Toaks', 150, false),
        ('utensil', 'Spork', null, 15, false),
        ('water_filter', 'Water filter', 'Sawyer', 85, false),
        ('water_container', 'Water bottle 1 L', null, 180, false),
        ('fuel', 'Fuel canister', 'MSR', 180, true),
        ('food', 'Dinner, freeze-dried', null, 160, true),
        ('food', 'Trail mix', null, 450, true),
        ('clothing', 'Fleece jacket', null, 340, false),
        ('rain_gear', 'Rain jacket', 'Outdoor Research', 310, false),
        ('footwear', 'Boots', null, 1100, false),
        ('headlamp', 'Headlamp', 'Petzl', 90, false),
        ('navigation', 'Map and compass', null, 120, false),
        ('first_aid', 'First aid kit', null, 200, false),
        ('repair_kit', 'Duct tape', null, null, false),
        ('paddle', 'Canoe paddle', 'Bending Branches', 680, false),
        ('pfd', 'PFD', 'NRS', 700, false),
        ('toiletries', 'Toothbrush and paste', null, 60, false),
        ('electronics', 'Phone', null, 190, false),
        ('knife_tool', 'Pocket knife', null, 85, false)
      ) as v (type_key, name, brand, grams, is_consumable) loop
      v_items := v_items || jsonb_build_object(r.name, pg_temp.seed_item(v_hh, r.type_key, r.name, r.brand, r.grams, r.is_consumable));
    end loop;

    v_base := pg_temp.seed_list(v_hh, 'kit', 'Base kit');
    v_cook := pg_temp.seed_list(v_hh, 'kit', 'Cook kit');
    v_fuel_bag := pg_temp.seed_list(v_hh, 'kit', 'Fuel bag');
    v_bwca := pg_temp.seed_list(v_hh, 'trip', 'Boundary Waters');
    v_sht := pg_temp.seed_list(v_hh, 'trip', 'Superior Hiking Trail');

    insert into forge.item_collection (item_id, collection_id, quantity, added_by)
    select (v_items ->> v.name)::int, v.collection_id, v.quantity, v_pat
    from (values
      ('Tent, 2P', v_base, 1), ('Sleeping bag 20°F', v_base, 1), ('Sleeping pad', v_base, 1),
      ('Backpack 60 L', v_base, 1), ('Headlamp', v_base, 1), ('First aid kit', v_base, 1),
      ('Water filter', v_base, 1), ('Rain jacket', v_base, 1), ('Duct tape', v_base, 1),
      ('Cook pot 1 L', v_cook, 1), ('Spork', v_cook, 1),
      ('Stove', v_fuel_bag, 1), ('Fuel canister', v_fuel_bag, 2),
      ('Rain jacket', v_bwca, 1), ('Boots', v_bwca, 1), ('Dinner, freeze-dried', v_bwca, 4),
      ('Trail mix', v_bwca, 1), ('Canoe paddle', v_bwca, 1), ('PFD', v_bwca, 1),
      ('Boots', v_sht, 1), ('Trail mix', v_sht, 2), ('Water bottle 1 L', v_sht, 2)
    ) as v (name, collection_id, quantity);

    insert into forge.collection_member (parent_collection_id, child_collection_id, added_by) values
      (v_cook, v_fuel_bag, v_pat), (v_bwca, v_base, v_pat), (v_bwca, v_cook, v_pat),
      (v_sht, v_base, v_pat), (v_sht, v_cook, v_pat);

    -- Worn on Boundary Waters: the trip-only rain jacket and the boots.
    insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool, created_by)
    select (v_items ->> v.name)::int, v_bwca, t.id, true, v_pat
    from (values ('Rain jacket'), ('Boots')) as v (name), forge.trait t where t.key = 'worn';
    insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool, created_by)
    select (v_items ->> 'Boots')::int, v_sht, t.id, true, v_pat from forge.trait t where t.key = 'worn';

    insert into forge.collection_trait (collection_id, trait_id, value_date)
    select v.collection_id, t.id, v.day
    from (values (v_bwca, 'trip_start', date '2026-06-12'), (v_bwca, 'trip_end', date '2026-06-16'),
                 (v_sht, 'trip_start', date '2026-08-20'), (v_sht, 'trip_end', date '2026-08-27')) as v (collection_id, trait_key, day)
    join forge.trait t on t.key = v.trait_key;

    -- Boundary Waters is part-ticked.
    insert into forge.collection_check (collection_id, item_id, checked_by)
    select v_bwca, (v_items ->> v.name)::int, v_pat
    from (values ('Tent, 2P'), ('Sleeping bag 20°F'), ('Stove'), ('Boots')) as v (name);
  end if;

  v_hh := (select s.default_household_id from forge.profile_setting s where s.profile_id = v_sam);
  if v_hh is not null and not exists (select 1 from forge.item i where i.household_id = v_hh)
     and not exists (select 1 from forge.collection c where c.household_id = v_hh) then
    v_items := '{}'::jsonb;
    for r in select * from (values
        ('backpack', 'Day pack', null, 600, false),
        ('pfd', 'Life jacket', null, 650, false),
        ('paddle', 'Kayak paddle', null, 900, false),
        ('food', 'Snacks', null, 300, true),
        ('rain_gear', 'Rain shell', null, 280, false)
      ) as v (type_key, name, brand, grams, is_consumable) loop
      v_items := v_items || jsonb_build_object(r.name, pg_temp.seed_item(v_hh, r.type_key, r.name, r.brand, r.grams, r.is_consumable));
    end loop;
    v_day := pg_temp.seed_list(v_hh, 'kit', 'Day kit');
    v_snack_bag := pg_temp.seed_list(v_hh, 'kit', 'Snack bag');
    v_lake := pg_temp.seed_list(v_hh, 'trip', 'Lake day');
    insert into forge.item_collection (item_id, collection_id, quantity, added_by)
    select (v_items ->> v.name)::int, v.collection_id, v.quantity, v_sam
    from (values ('Day pack', v_day, 1), ('Life jacket', v_day, 1), ('Kayak paddle', v_day, 1),
                 ('Snacks', v_snack_bag, 2), ('Rain shell', v_lake, 1)) as v (name, collection_id, quantity);
    insert into forge.collection_member (parent_collection_id, child_collection_id, added_by) values
      (v_day, v_snack_bag, v_sam), (v_lake, v_day, v_sam);
    insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool, created_by)
    select (v_items ->> 'Rain shell')::int, v_lake, t.id, true, v_sam from forge.trait t where t.key = 'worn';
    insert into forge.collection_trait (collection_id, trait_id, value_date)
    select v_lake, t.id, date '2026-07-04' from forge.trait t where t.key in ('trip_start', 'trip_end');
  end if;
end $$;

-- v1.1: two sample invites, so the admin's invite page has something to
-- show: one pending, and one Sam used. Fixed codes, so a re-run adds nothing
-- (and never brings back one revoked in the review app). The pending code is
-- a real invite on a local stack: /sign-up?invite=devPendingInvite000001.
do $$
begin
  if to_regclass('gear.invite') is null then
    return;
  end if;
  insert into gear.invite (code, note, created_by, created_at) values
    ('devPendingInvite000001', 'Sample: a pending invite', '9ea70000-0000-4000-8000-000000000001', now() - interval '2 days'),
    ('devUsedInvite000000001', 'Sample: Sam''s invite', '9ea70000-0000-4000-8000-000000000001', now() - interval '10 days')
  on conflict (code) do nothing;
  update gear.invite set used_by = '9ea70000-0000-4000-8000-000000000003', used_at = now() - interval '9 days'
  where code = 'devUsedInvite000000001' and used_at is null and revoked_at is null;
end $$;

-- v1.9: Robin River, who started from ready-made kits: Kayak float, Kayak race
-- and Vehicle, with their small kits, copied as Robin through
-- gear.create_kits_from_templates, the way the app does it. The paddling kits
-- share gear, except the race kit's headlamp, which is its own; some gear has
-- its own name, brand and weight, and eight things are still needed. Robin also
-- has a tree of locations, three years of history, care that is overdue, due
-- soon and later, a past trip, and a part-ticked one that takes two kits.
-- Every date counts from today, so what is overdue stays overdue. Like the
-- others' data, it goes in only while Robin's household is empty.
do $$
declare
  v_robin uuid := '9ea70000-0000-4000-8000-000000000004';
  v_hh int;
  v_items jsonb;
  v_kits jsonb;
  v_made jsonb;
  v_garage int;
  v_rack int;
  v_bin int;
  v_basement int;
  v_closet int;
  v_car int;
  v_trip int;
  v_past int;
  r record;
begin
  if to_regprocedure('gear.create_kits_from_templates(uuid,jsonb,jsonb)') is null then
    return;
  end if;
  v_hh := (select s.default_household_id from forge.profile_setting s where s.profile_id = v_robin);
  if v_hh is null or exists (select 1 from forge.item i where i.household_id = v_hh)
     or exists (select 1 from forge.collection c where c.household_id = v_hh) then
    return;
  end if;

  -- What Robin chose: one ref per piece of gear (a library key when kits share
  -- it, kit/key when a kit has its own), as the app sends it.
  create temporary table robin_line on commit drop as
  with kit as (
    select p.key as ref, p.id, p.name, null::text as parent_ref, p.is_always_separate, p.sort_order * 100 as place
    from gear.kit_template p where p.key in ('kayak_float', 'kayak_race', 'vehicle')
    union all
    select p.key || '/' || c.key, c.id, m.copy_name, p.key, c.is_always_separate, p.sort_order * 100 + m.sort_order
    from gear.kit_template_member m
    join gear.kit_template p on p.id = m.parent_kit_template_id
    join gear.kit_template c on c.id = m.child_kit_template_id
    where p.key in ('kayak_float', 'kayak_race', 'vehicle')
  )
  select kit.ref as kit_ref, kit.name as kit_name, kit.parent_ref, kit.place, e.sort_order, li.key as item_key, e.quantity, e.is_worn,
         kit.is_always_separate or (kit.ref = 'kayak_race' and li.key = 'headlamp') as is_separate,
         case when kit.is_always_separate or (kit.ref = 'kayak_race' and li.key = 'headlamp')
              then kit.ref || '/' || li.key else li.key end as item_ref
  from kit
  join gear.kit_template_entry e on e.kit_template_id = kit.id
  join gear.library_item li on li.id = e.library_item_id and li.is_active;

  select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
           'ref', l.item_ref, 'library_item', l.item_key, 'is_separate', l.is_separate,
           'is_needed', l.item_ref in ('gps', 'satellite_messenger', 'boat_lights', 'jump_starter', 'road_triangles', 'fire_extinguisher',
                                       'vehicle/first_aid_vehicle/tourniquet', 'kayak_float/first_aid_paddling/splint'),
           'name', own.name, 'brand', own.brand, 'weight_g', own.weight_g)) order by l.place, l.sort_order)
  into v_items
  from (select distinct on (item_ref) * from robin_line order by item_ref, place) l
  left join (values
    ('rec_kayak', 'Big red', 'Wilderness Systems', 23590),
    ('race_kayak', 'The Epic', 'Epic', 13150),
    ('wing_paddle', 'Wing paddle, carbon', 'Epic', 680),
    ('kayak_paddle', null, 'Werner', 880),
    ('pfd', 'River PFD', 'NRS', 710),
    ('pfd_race', null, 'Mocke', 480),
    ('tent_2p', null, 'REI', null),
    ('headlamp', 'Camp headlamp', 'Petzl', 86),
    ('kayak_race/headlamp', 'Race headlamp', 'Black Diamond', 78),
    ('jumper_cables', null, null, 2300),
    ('rain_jacket', null, 'Patagonia', 370)
  ) as own (ref, name, brand, weight_g) on own.ref = l.item_ref;

  select jsonb_agg(jsonb_build_object('ref', k.kit_ref, 'name', k.kit_name, 'entries', k.entries,
           'children', (select coalesce(jsonb_agg(distinct c.kit_ref), '[]') from robin_line c where c.parent_ref = k.kit_ref)) order by k.place)
  into v_kits
  from (select l.kit_ref, l.kit_name, l.place,
               jsonb_agg(jsonb_build_object('item_ref', l.item_ref, 'quantity', l.quantity, 'is_worn', l.is_worn) order by l.sort_order) as entries
        from robin_line l group by l.kit_ref, l.kit_name, l.place) k;

  -- From here on, as Robin: the app's role and row level security.
  perform set_config('request.jwt.claims', json_build_object('sub', v_robin, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);

  select jsonb_object_agg(x.kit_ref, x.collection_id) into v_made
  from gear.create_kits_from_templates('9ea70000-0000-4000-8000-0000000000a1', v_items, v_kits) x;

  -- Where it is kept.
  v_garage := gear.save_location('Garage');
  v_rack := gear.save_location('Kayak rack', v_garage);
  v_bin := gear.save_location('Paddling bin', v_garage);
  v_basement := gear.save_location('Basement');
  v_closet := gear.save_location('Gear closet', v_basement);
  v_car := gear.save_location('Car trunk');
  insert into forge.item_collection (item_id, collection_id)
  select p.item_id, p.location_id
  from (select distinct on (i.id) i.id as item_id,
               case when ty.key in ('boat', 'paddle') then v_rack
                    when ic.collection_id in ((v_made ->> 'vehicle')::int, (v_made ->> 'vehicle/first_aid_vehicle')::int) then v_car
                    when ty.key in ('tent', 'sleeping_bag', 'sleeping_pad', 'cookware', 'stove') then v_closet
                    when ty.key in ('pfd', 'dry_bag', 'boat_accessory', 'first_aid', 'repair_kit') then v_bin end as location_id
        from forge.item i
        join forge.item_type it on it.item_id = i.id and it.is_primary
        join forge.type ty on ty.id = it.type_id
        join forge.item_collection ic on ic.item_id = i.id
        where i.household_id = v_hh and not exists (select 1 from gear.item_need n where n.item_id = i.id)
        order by i.id, ic.collection_id) p
  where p.location_id is not null;

  -- Gear of more than one type (v1.13).
  insert into forge.item_type (item_id, type_id)
  select i.id, ty.id
  from forge.item i
  join forge.type ty on ty.key = 'clothing'
  where i.household_id = v_hh and i.name = 'Rain jacket';

  -- Care: overdue, due soon, later, a type's default, and one with no interval.
  insert into gear.care_task (item_id, type_id, title, instructions, interval_days, starts_on)
  select i.id, null, v.title, v.instructions, v.interval_days, current_date - v.started_days_ago
  from (values
    ('Big red', 'Rinse and wax the hull', 'Fresh water first, then marine wax.', 90, 1000),
    ('The Epic', 'Check the rudder cables', 'Look for fraying at both ends.', 60, 900),
    ('Jumper cables', 'Check the clamps', null::text, 365, 700),
    ('River PFD', 'Float test', 'In the water, with a full breath out.', 365, 800),
    ('Rain jacket', 'Re-apply DWR', null, null, 400)
  ) as v (name, title, instructions, interval_days, started_days_ago)
  join forge.item i on i.name = v.name and i.household_id = v_hh;
  insert into gear.care_task (type_id, title, instructions, interval_days, starts_on)
  select ty.id, 'Put in fresh batteries', 'Or charge it fully.', 180, current_date - 600 from forge.type ty where ty.key = 'headlamp';

  insert into gear.item_event (item_id, care_task_id, kind, occurred_on, title, notes, cost, performed_by)
  select i.id, (select t.id from gear.care_task t where t.title = v.task_title and (t.item_id = i.id or t.item_id is null) limit 1),
         v.kind, current_date - v.days_ago, v.title, v.notes, v.cost, v.performed_by
  from (values
    ('Big red', null, 'purchase', 1080, 'Bought used', 'From a paddling club swap.', 450.00, null),
    ('Big red', 'Rinse and wax the hull', 'maintenance', 620, 'Waxed the hull', null, null, 'Robin'),
    ('Big red', null, 'repair', 410, 'Patched the keel', 'Plastic weld, two passes.', 35.00, 'River Outfitters'),
    ('Big red', 'Rinse and wax the hull', 'maintenance', 130, 'Waxed the hull', null, null, 'Robin'),
    ('The Epic', null, 'purchase', 760, 'Bought new', null, 3200.00, null),
    ('The Epic', null, 'modification', 700, 'Moved the footboard', 'Two notches forward.', null, 'Robin'),
    ('The Epic', null, 'milestone', 385, 'First 50-mile race', null, null, null),
    ('The Epic', 'Check the rudder cables', 'inspection', 45, 'Rudder cables fine', null, null, 'Robin'),
    ('River PFD', 'Float test', 'inspection', 350, 'Still floats high', null, null, null),
    ('Jumper cables', 'Check the clamps', 'inspection', 100, 'Cleaned the clamps', null, null, null),
    ('Camp headlamp', 'Put in fresh batteries', 'maintenance', 210, 'New batteries', null, 6.50, null),
    ('Race headlamp', 'Put in fresh batteries', 'maintenance', 20, 'New batteries', null, 6.50, null),
    ('Wing paddle, carbon', null, 'loan', 60, 'Lent to a friend', 'Back by the next race.', null, null),
    ('Rain jacket', null, 'note', 15, 'Wets out at the shoulders', null, null, null)
  ) as v (name, task_title, kind, days_ago, title, notes, cost, performed_by)
  join forge.item i on i.name = v.name and i.household_id = v_hh;

  -- A race last season, and a trip in three weeks with two kits, part-ticked.
  insert into forge.collection (collection_type_id, name) select t.id, 'River race' from forge.collection_type t where t.key = 'trip' returning id into v_past;
  insert into forge.collection (collection_type_id, name) select t.id, 'Weekend float' from forge.collection_type t where t.key = 'trip' returning id into v_trip;
  insert into forge.collection_member (parent_collection_id, child_collection_id) values
    (v_past, (v_made ->> 'kayak_race')::int), (v_trip, (v_made ->> 'kayak_float')::int), (v_trip, (v_made ->> 'vehicle')::int);
  insert into forge.collection_trait (collection_id, trait_id, value_date)
  select v.collection_id, t.id, current_date + v.days
  from (values (v_past, 'trip_start', -385), (v_past, 'trip_end', -384), (v_trip, 'trip_start', 21), (v_trip, 'trip_end', 23)) as v (collection_id, trait_key, days)
  join forge.trait t on t.key = v.trait_key;
  for r in
    select c.item_id from gear.list_contents(v_trip) c
    where not c.is_needed and c.type_key in ('boat', 'paddle', 'pfd', 'tent', 'sleeping_bag', 'vehicle_gear')
  loop
    perform forge.set_item_checked(v_trip, r.item_id, true);
  end loop;

  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claims', '', true);
end $$;
~~~

- [x] **Step 3: Main type and other types on the gear form, and care for each type**

The gate wrote the new argument into `database.types.ts` after Step 1. These seven files go in together: each needs another of them to build.

Copy the files out of the plan with this command; don't type them.

```bash
for p in src/lib/vocabulary.ts src/lib/items.ts src/lib/care.ts src/lib/kitStart.ts src/pages/gear/OtherTypes.tsx src/pages/gear/ItemFormPage.tsx src/pages/gear/ItemCare.tsx; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=33 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 7 lines: "119 src/lib/vocabulary.ts", "247 src/lib/items.ts", "178 src/lib/care.ts", "320 src/lib/kitStart.ts", "53 src/pages/gear/OtherTypes.tsx", "518 src/pages/gear/ItemFormPage.tsx", "241 src/pages/gear/ItemCare.tsx"
```

Create `src/lib/vocabulary.ts` with exactly this content (overwrite the file that is there).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// GearForge's vocabulary (a migration, not user data): gear types, the traits
// each one offers (with an option trait's options, in order), the two list
// kinds, and the location collection type (spec 2026-11-28). It doesn't
// change while the app runs, so it is loaded once.
export type TraitDef = { id: number; key: string; label: string; dataType: string; unit: string | null; options: string[] };
// sortOrder: where the type puts the trait among its fields.
export type TypeDef = { id: number; key: string; name: string; traits: (TraitDef & { sortOrder: number })[] };
export type ListKind = 'kit' | 'trip';
export type Vocabulary = {
  types: TypeDef[];
  traitIds: Map<string, number>;
  listTypeIds: Record<ListKind, number>;
  locationTypeId: number;
};

// The add form pre-ticks "consumable" for these types (spec section 3).
export const CONSUMABLE_TYPE_KEYS = new Set(['fuel', 'food', 'water']);

// The gear form's field groups (spec 2026-11-27, section 5), in order, each
// under its own heading. A trait not named here goes with the standard
// fields, under no heading.
export const FIELD_GROUPS: readonly { title: string; keys: readonly string[] }[] = [
  {
    title: 'Purchase and condition',
    keys: ['purchase_date', 'purchase_price', 'vendor', 'serial_number', 'warranty_until', 'condition', 'manual_url'],
  },
  { title: 'Expiry', keys: ['expires_on'] },
  { title: 'Size and material', keys: ['material', 'length', 'packed_volume'] },
];

// The fields of gear of all these types (spec 2026-12-25): each trait once, by
// the lowest place any of the types gives it, then by key.
export function traitsOf(types: TypeDef[]): TraitDef[] {
  const byKey = new Map<string, TypeDef['traits'][number]>();
  for (const trait of types.flatMap((t) => t.traits)) {
    const known = byKey.get(trait.key);
    if (known === undefined || trait.sortOrder < known.sortOrder) byKey.set(trait.key, trait);
  }
  return [...byKey.values()].sort((a, b) => a.sortOrder - b.sortOrder || (a.key < b.key ? -1 : 1));
}

let cached: Promise<Vocabulary> | null = null;

async function fetchVocabulary(): Promise<Vocabulary> {
  const forge = supabase.schema('forge');
  const [types, traits, listTypes] = await Promise.all([
    forge.from('type').select('id, key, name, type_trait(sort_order, trait(id, key, label, data_type, unit, trait_option(value, sort_order)))'),
    forge.from('trait').select('id, key'),
    forge.from('collection_type').select('id, key').in('key', ['kit', 'trip', 'location']),
  ]);
  failOn(types.error);
  failOn(traits.error);
  failOn(listTypes.error);

  const typeDefs: TypeDef[] = (types.data ?? []).map((t) => ({
    id: t.id,
    key: t.key,
    name: t.name,
    traits: [...t.type_trait]
      .sort((a, b) => a.sort_order - b.sort_order)
      .flatMap((tt) =>
        tt.trait
          ? [
              {
                id: tt.trait.id,
                key: tt.trait.key,
                label: tt.trait.label,
                dataType: tt.trait.data_type,
                unit: tt.trait.unit,
                sortOrder: tt.sort_order,
                options: [...tt.trait.trait_option]
                  .sort((a, b) => a.sort_order - b.sort_order || (a.value < b.value ? -1 : a.value > b.value ? 1 : 0))
                  .map((o) => o.value),
              },
            ]
          : [],
      ),
  }));
  // By name, with "Other" last.
  typeDefs.sort((a, b) => (a.key === 'other' ? 1 : 0) - (b.key === 'other' ? 1 : 0) || a.name.localeCompare(b.name));

  const ids = new Map((listTypes.data ?? []).map((c) => [c.key, c.id]));
  const kit = ids.get('kit');
  const trip = ids.get('trip');
  if (kit === undefined || trip === undefined) throw new Error('The kit and trip list kinds are missing from the vocabulary.');
  const location = ids.get('location');
  if (location === undefined) throw new Error('The location type is missing from the vocabulary.');

  return {
    types: typeDefs,
    traitIds: new Map((traits.data ?? []).map((t) => [t.key, t.id])),
    listTypeIds: { kit, trip },
    locationTypeId: location,
  };
}

export function loadVocabulary(): Promise<Vocabulary> {
  if (!cached) {
    cached = fetchVocabulary().catch((err: unknown) => {
      cached = null;
      throw err;
    });
  }
  return cached;
}

export function traitId(vocabulary: Vocabulary, key: string): number {
  const id = vocabulary.traitIds.get(key);
  if (id === undefined) throw new Error(`The trait "${key}" is missing from the vocabulary.`);
  return id;
}

// After an admin adds or renames a type, the next load fetches it again.
export function forgetVocabulary(): void {
  cached = null;
}
~~~

Create `src/lib/items.ts` with exactly this content (overwrite the file that is there).

~~~ts
import { errorCode, failOn } from './errors.ts';
import { allRows } from './paged.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary, traitsOf, type TypeDef } from './vocabulary.ts';

// A piece of gear and its trait values, keyed by trait key (weight is grams).
export type TraitValue = string | number | boolean;
export type ItemType = { id: number; key: string; name: string };
export type GearItem = {
  id: number;
  name: string;
  isActive: boolean;
  // Its main type, and the others it is also of, by name (spec 2026-12-25).
  typeId: number | null;
  typeKey: string | null;
  typeName: string | null;
  otherTypes: ItemType[];
  values: Record<string, TraitValue>;
  householdId: number;
  // True when the person belongs to the item's household. Gear that reaches them
  // through a shared kit is someone else's: they can look at it, not change it.
  isMember: boolean;
  // The library item it came from or stands in for (spec 2026-12-15); null for
  // gear typed in by hand.
  source: ItemSource | null;
  // True while the person still needs it: it is never ticked or in a total.
  isNeeded: boolean;
};

// isSeparate: it belongs to one kit, such as a first aid kit's bandages, so no
// other kit offers to share it.
export type ItemSource = { key: string; name: string; weightG: number; isSeparate: boolean };

// What the add and edit form saves: the name, the main type and the others, a
// value for each of their traits (null or '' means none), and its location
// (null: none).
export type ItemDraft = {
  name: string;
  type: TypeDef;
  otherTypes: TypeDef[];
  values: Record<string, TraitValue | null>;
  locationId: number | null;
  // The library item a new item comes from, if any; an existing one keeps its own.
  libraryKey?: string | null;
};

const ITEM_COLUMNS =
  'id, name, is_active, household_id, item_type(is_primary, type(id, key, name)), item_trait(value_text, value_num, value_bool, value_date, trait(key))';

type ItemRow = {
  id: number;
  name: string;
  is_active: boolean;
  household_id: number;
  item_type: { is_primary: boolean; type: ItemType | null }[];
  item_trait: {
    value_text: string | null;
    value_num: number | null;
    value_bool: boolean | null;
    value_date: string | null;
    trait: { key: string } | null;
  }[];
};

type SourceRow = { item_id: number; is_separate: boolean; library_item: { key: string; name: string; weight_g: number } | null };

const SOURCE_COLUMNS = 'item_id, is_separate, library_item(key, name, weight_g)';

function toGearItem(row: ItemRow, source: SourceRow | undefined, isNeeded: boolean, isMember: boolean): GearItem {
  const primary = row.item_type.find((t) => t.is_primary)?.type ?? null;
  const values: Record<string, TraitValue> = {};
  for (const v of row.item_trait) {
    const value = v.value_text ?? v.value_num ?? v.value_bool ?? v.value_date;
    if (v.trait && value !== null) values[v.trait.key] = value;
  }
  return {
    id: row.id,
    name: row.name,
    isActive: row.is_active,
    typeId: primary?.id ?? null,
    typeKey: primary?.key ?? null,
    typeName: primary?.name ?? null,
    otherTypes: row.item_type
      .flatMap((t) => (t.type && !t.is_primary ? [t.type] : []))
      .sort((a, b) => a.name.localeCompare(b.name) || a.id - b.id),
    values,
    householdId: row.household_id,
    isMember,
    source: source?.library_item
      ? {
          key: source.library_item.key,
          name: source.library_item.name,
          weightG: Number(source.library_item.weight_g),
          isSeparate: source.is_separate,
        }
      : null,
    isNeeded,
  };
}

// Every type the item is of, the main one first.
export function itemTypes(item: GearItem): ItemType[] {
  const main = item.typeId !== null && item.typeKey !== null && item.typeName !== null ? [{ id: item.typeId, key: item.typeKey, name: item.typeName }] : [];
  return [...main, ...item.otherTypes];
}

// The weight rule (spec 2026-12-15, section 6), the same as in
// gear.list_contents: the person's own weight, else the library item's typical
// weight, else none.
export function itemWeight(item: GearItem): number | null {
  return typeof item.values.weight === 'number' ? item.values.weight : (item.source?.weightG ?? null);
}

export function hasTypicalWeight(item: GearItem): boolean {
  return typeof item.values.weight !== 'number' && item.source !== null;
}

export function itemText(item: GearItem, key: string): string {
  const value = item.values[key];
  return typeof value === 'string' ? value : '';
}

export function isConsumable(item: GearItem): boolean {
  return item.values.consumable === true;
}

// The households the person belongs to: row level security returns only those
// households' membership rows.
async function loadMyHouseholds(): Promise<Set<number>> {
  const rows = await allRows((from, to) =>
    supabase.schema('forge').from('household_member').select('household_id, profile_id').order('household_id').order('profile_id').range(from, to),
  );
  return new Set(rows.map((r) => r.household_id));
}

// Every item of the person's household, and any shared with them, by name, then by id, so two items
// with the same name always come in the same order (paging relies on it).
// Its library items and needs are in the gear schema, which one request can't
// read together with forge, so they are fetched beside it.
export async function loadItems(): Promise<GearItem[]> {
  const gear = supabase.schema('gear');
  const [items, sources, needs, mine] = await Promise.all([
    allRows((from, to) => supabase.schema('forge').from('item').select(ITEM_COLUMNS).order('name').order('id').range(from, to)),
    allRows((from, to) => gear.from('item_source').select(SOURCE_COLUMNS).order('item_id').range(from, to)),
    allRows((from, to) => gear.from('item_need').select('item_id').order('item_id').range(from, to)),
    loadMyHouseholds(),
  ]);
  const sourceOf = new Map((sources as SourceRow[]).map((s) => [s.item_id, s]));
  const needed = new Set(needs.map((n) => n.item_id));
  return (items as ItemRow[]).map((row) => toGearItem(row, sourceOf.get(row.id), needed.has(row.id), mine.has(row.household_id)));
}

export async function loadItem(id: number): Promise<GearItem | null> {
  const gear = supabase.schema('gear');
  const [item, source, need, mine] = await Promise.all([
    supabase.schema('forge').from('item').select(ITEM_COLUMNS).eq('id', id).maybeSingle(),
    gear.from('item_source').select(SOURCE_COLUMNS).eq('item_id', id).maybeSingle(),
    gear.from('item_need').select('item_id').eq('item_id', id).maybeSingle(),
    loadMyHouseholds(),
  ]);
  failOn(item.error);
  failOn(source.error);
  failOn(need.error);
  if (!item.data) return null;
  const row = item.data as ItemRow;
  return toGearItem(row, (source.data as SourceRow | null) ?? undefined, need.data !== null, mine.has(row.household_id));
}

// The draft's values for the traits its types offer, without empty ones.
function draftValues(draft: ItemDraft): Record<string, TraitValue> {
  const values: Record<string, TraitValue> = {};
  for (const trait of traitsOf([draft.type, ...draft.otherTypes])) {
    const value = draft.values[trait.key];
    if (value !== null && value !== undefined && value !== '') values[trait.key] = value;
  }
  return values;
}

// p_location_id: null means no location. The generated types say number,
// because a Postgres argument can't be marked not null.
// One call, one transaction: gear.save_item_with_location writes the name,
// all its types and every trait value together (through gear.save_item),
// then the item's one location, under the caller's row level security (a
// false boolean is stored as no row). A new item goes to the person's default
// household.
export async function createItem(draft: ItemDraft): Promise<number> {
  const { data, error } = await supabase.schema('gear').rpc('save_item_with_location', {
    p_name: draft.name.trim(),
    p_type_key: draft.type.key,
    p_values: draftValues(draft),
    p_location_id: draft.locationId as number,
    p_library_item: draft.libraryKey ?? undefined,
    p_other_type_keys: draft.otherTypes.map((t) => t.key),
  });
  failOn(error);
  return data!;
}

export async function updateItem(item: GearItem, draft: ItemDraft): Promise<void> {
  const { error } = await supabase.schema('gear').rpc('save_item_with_location', {
    p_name: draft.name.trim(),
    p_type_key: draft.type.key,
    p_values: draftValues(draft),
    p_location_id: draft.locationId as number,
    p_item_id: item.id,
    p_other_type_keys: draft.otherTypes.map((t) => t.key),
  });
  failOn(error);
}

export async function setItemArchived(id: number, isArchived: boolean): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').update({ is_active: !isArchived }).eq('id', id);
  failOn(error);
}

// Got it (false), or Mark as still needed (true). Either way the database
// takes its ticks off every list, so it starts unticked. Doing it twice, from
// two tabs, is no error: it is already so.
export async function setItemNeeded(id: number, isNeeded: boolean): Promise<void> {
  const table = supabase.schema('gear').from('item_need');
  const { error } = isNeeded ? await table.insert({ item_id: id }) : await table.delete().eq('item_id', id);
  try {
    failOn(error);
  } catch (err) {
    if (!(isNeeded && errorCode(err) === '23505')) throw err;
  }
}

// How many kits and trips list the item directly (for the delete dialog).
// Only kits and trips: the item's location is an item_collection row too.
export async function countItemEntries(id: number): Promise<number> {
  const vocabulary = await loadVocabulary();
  const { count, error } = await supabase
    .schema('forge')
    .from('item_collection')
    .select('item_id, collection!inner(collection_type_id)', { count: 'exact', head: true })
    .eq('item_id', id)
    .in('collection.collection_type_id', [vocabulary.listTypeIds.kit, vocabulary.listTypeIds.trip]);
  failOn(error);
  return count ?? 0;
}

// Deleting an item removes it from every kit and trip; the lists survive.
export async function deleteItem(id: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').delete().eq('id', id);
  failOn(error);
}
~~~

Create `src/lib/care.ts` with exactly this content (overwrite the file that is there).

~~~ts
import { todayLocal } from './dates.ts';
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// Care tasks and what's due (spec 2026-11-30): what gear needs, for one item
// or for every item of a type in the household, and gear.care_due's dates.
// Plain inserts, updates and deletes on gear.care_task; doing a task is an
// event tied to it (gear.item_event), which moves its due date.
export type CareTask = {
  id: number;
  title: string;
  instructions: string | null;
  intervalDays: number | null; // null: as needed
  itemId: number | null; // an item's own task
  typeId: number | null; // a default for every item of the type
};

export type CareDue = {
  careTaskId: number;
  itemId: number;
  itemName: string;
  title: string;
  lastDoneOn: string | null;
  nextDueOn: string | null; // null: as needed
};

export type CareDraft = { title: string; instructions: string; intervalDays: number | null };

// "Due soon" is the next 30 days (spec section 5).
export const DUE_SOON_DAYS = 30;

const TASK_COLUMNS = 'id, title, instructions, interval_days, item_id, type_id';

function toTask(r: { id: number; title: string; instructions: string | null; interval_days: number | null; item_id: number | null; type_id: number | null }): CareTask {
  return { id: r.id, title: r.title, instructions: r.instructions, intervalDays: r.interval_days, itemId: r.item_id, typeId: r.type_id };
}

type DueRow = {
  care_task_id: number | null;
  item_id: number | null;
  item_name: string | null;
  title: string | null;
  last_done_on: string | null;
  next_due_on: string | null;
};

function toDue(r: DueRow): CareDue {
  return {
    careTaskId: r.care_task_id ?? 0,
    itemId: r.item_id ?? 0,
    itemName: r.item_name ?? '',
    title: r.title ?? '',
    lastDoneOn: r.last_done_on,
    nextDueOn: r.next_due_on,
  };
}

// 'YYYY-MM-DD' plus n days, in plain dates (no time zones).
export function addDays(date: string, days: number): string {
  const [y, m, d] = date.split('-').map(Number);
  const t = new Date(Date.UTC(y ?? 0, (m ?? 1) - 1, d ?? 1) + days * 86400000);
  return t.toISOString().slice(0, 10);
}

export function isOverdue(due: CareDue, today = todayLocal()): boolean {
  return due.nextDueOn !== null && due.nextDueOn < today;
}

// The tasks that cover an item: its own, and its types' defaults in the
// item's household, by title. Someone in two households can read both
// households' defaults, so a type task is kept only when care_due (which
// applies the household rule) has a row for it on this item.
export async function loadItemCare(itemId: number, typeIds: number[]): Promise<{ tasks: CareTask[]; due: CareDue[] }> {
  const gear = supabase.schema('gear');
  const filter = typeIds.length === 0 ? `item_id.eq.${itemId}` : `item_id.eq.${itemId},type_id.in.(${typeIds.join(',')})`;
  const [tasks, due] = await Promise.all([
    gear.from('care_task').select(TASK_COLUMNS).or(filter).order('title').order('id'),
    gear.from('care_due').select('care_task_id, item_id, item_name, title, last_done_on, next_due_on').eq('item_id', itemId),
  ]);
  failOn(tasks.error);
  failOn(due.error);
  const dueRows = (due.data ?? []).map(toDue);
  const covering = new Set(dueRows.map((d) => d.careTaskId));
  const covers = (t: CareTask) => t.itemId === itemId || covering.has(t.id);
  return { tasks: (tasks.data ?? []).map(toTask).filter(covers), due: dueRows };
}

// Everything due by the end of the next 30 days, overdue included, soonest
// first, on active gear (archived gear is never due on this list).
export async function loadDue(): Promise<CareDue[]> {
  const until = addDays(todayLocal(), DUE_SOON_DAYS);
  const { data, error } = await supabase
    .schema('gear')
    .from('care_due')
    .select('care_task_id, item_id, item_name, title, last_done_on, next_due_on')
    .eq('item_is_active', true)
    .lte('next_due_on', until)
    .order('next_due_on')
    .order('item_name')
    .order('care_task_id');
  failOn(error);
  return (data ?? []).map(toDue);
}

// The active items with an overdue task (My gear's "due" badge).
export async function loadOverdueItemIds(): Promise<Set<number>> {
  const { data, error } = await supabase
    .schema('gear')
    .from('care_due')
    .select('item_id')
    .eq('item_is_active', true)
    .lt('next_due_on', todayLocal());
  failOn(error);
  return new Set((data ?? []).map((r) => r.item_id ?? 0));
}

function blankToNull(text: string): string | null {
  const trimmed = text.trim();
  return trimmed === '' ? null : trimmed;
}

// A task for this item, or a default for every item of one of its types.
// It starts today in the person's own calendar (the first interval counts from it).
export async function addCareTask(draft: CareDraft, target: { itemId: number } | { typeId: number }): Promise<void> {
  const { error } = await supabase
    .schema('gear')
    .from('care_task')
    .insert({
      ...('itemId' in target ? { item_id: target.itemId } : { type_id: target.typeId }),
      title: draft.title.trim(),
      instructions: blankToNull(draft.instructions),
      interval_days: draft.intervalDays,
      starts_on: todayLocal(),
    });
  failOn(error);
}

export async function updateCareTask(id: number, draft: CareDraft): Promise<void> {
  const { error } = await supabase
    .schema('gear')
    .from('care_task')
    .update({ title: draft.title.trim(), instructions: blankToNull(draft.instructions), interval_days: draft.intervalDays })
    .eq('id', id);
  failOn(error);
}

export async function deleteCareTask(id: number): Promise<void> {
  const { error } = await supabase.schema('gear').from('care_task').delete().eq('id', id);
  failOn(error);
}

// "Log it": a maintenance event, titled with the task, tied to it.
export async function logCareDone(task: { careTaskId: number; title: string }, itemId: number, occurredOn: string, notes: string): Promise<void> {
  const { error } = await supabase.schema('gear').from('item_event').insert({
    item_id: itemId,
    care_task_id: task.careTaskId,
    kind: 'maintenance',
    occurred_on: occurredOn,
    title: task.title,
    notes: blankToNull(notes),
  });
  failOn(error);
}

// "every 365 days", "every day", or "as needed".
export function intervalLabel(days: number | null): string {
  if (days === null) return 'as needed';
  return days === 1 ? 'every day' : `every ${days} days`;
}

// Typed days to a whole number from 1 to 3,650: null for empty, 'invalid' otherwise.
export function inputToDays(text: string): number | null | 'invalid' {
  const trimmed = text.trim();
  if (trimmed === '') return null;
  const value = Number(trimmed);
  if (!Number.isInteger(value) || value < 1 || value > 3650) return 'invalid';
  return value;
}
~~~

Create `src/lib/kitStart.ts` with exactly this content (overwrite the file that is there).

~~~ts
import { newUuid } from './ids.ts';
import type { GearItem } from './items.ts';
import type { KitTemplate, Library, LibraryItem } from './library.ts';

// The choices a person makes on the Ready-made kits pages (spec 2026-12-15,
// section 7), as plain data: nothing here reads or saves anything, and every
// function returns a new draft.
//
// A line is one entry of a kit. What it stands for is a piece: one thing the
// person has or still needs. Lines of different kits that call for the same
// library item share a piece, so one headlamp is ticked once and is in both
// kits; "This kit has its own" gives a line a piece of its own, and a first
// aid or repair kit's lines always have theirs.

// chosen: how the piece came to be gear the person already has: the app found
// it ('found'), they picked it ('picked'), or not at all (null: a new item).
export type Piece = {
  itemId: number | null;
  chosen: 'found' | 'picked' | null;
  isHad: boolean;
  // Whether that gear was still needed when the draft last looked at it.
  wasNeeded: boolean;
  name: string;
  brand: string;
  weightG: number | null;
};

export type DraftLine = { itemKey: string; quantity: number; isWorn: boolean; isOut: boolean; isOwn: boolean };

// parentRef: the kit this small kit goes into; null for a kit picked in step 1.
export type DraftKit = {
  ref: string;
  templateKey: string;
  parentRef: string | null;
  name: string;
  isOut: boolean;
  isAlwaysSeparate: boolean;
  lines: DraftLine[];
};

export type KitDraft = {
  version: 1;
  requestId: string;
  // Sent to be saved, and no answer came: it may be saved already, so nothing
  // in it changes until an answer does.
  isSent: boolean;
  step: 1 | 2 | 3;
  picks: string[];
  kits: DraftKit[];
  pieces: Record<string, Piece>;
};

// What the draft is worked out against: the library, the person's active gear
// in their own list, and the names their kits already have.
export type StartContext = { library: Library; items: GearItem[]; kitNames: string[] };

export function newDraft(): KitDraft {
  return { version: 1, requestId: newUuid(), isSent: false, step: 1, picks: [], kits: [], pieces: {} };
}

// The kits that will be made: a small kit left out is not one of them.
export function keptKits(draft: KitDraft): DraftKit[] {
  return draft.kits.filter((k) => !k.isOut);
}

export function pieceRef(kit: DraftKit, line: DraftLine): string {
  return line.isOwn ? `${kit.ref}/${line.itemKey}` : line.itemKey;
}

export function pieceOf(draft: KitDraft, kit: DraftKit, line: DraftLine): Piece {
  return draft.pieces[pieceRef(kit, line)] ?? newPiece();
}

function newPiece(): Piece {
  return { itemId: null, chosen: null, isHad: false, wasNeeded: false, name: '', brand: '', weightG: null };
}

// The person's own gear to offer for a library item: the one added first that
// came from it and doesn't belong to one kit only.
function findItem(items: GearItem[], itemKey: string): GearItem | null {
  const found = items.filter((i) => i.source?.key === itemKey && !i.source.isSeparate);
  return found.length === 0 ? null : found.reduce((a, b) => (b.id < a.id ? b : a));
}

function sharedPiece(items: GearItem[], itemKey: string): Piece {
  const found = findItem(items, itemKey);
  return found ? { ...newPiece(), itemId: found.id, chosen: 'found', isHad: !found.isNeeded, wasNeeded: found.isNeeded } : newPiece();
}

// "Car camping first aid kit", or with " 2" (then 3 …) when the name is taken.
function freeName(name: string, taken: Set<string>): string {
  let free = name;
  for (let n = 2; taken.has(free.toLowerCase()); n += 1) free = `${name} ${n}`;
  taken.add(free.toLowerCase());
  return free;
}

// Every line has its piece, and no kit holds one of the person's items twice:
// a later line that would gets a new piece of its own instead.
function settle(draft: KitDraft, items: GearItem[]): KitDraft {
  const pieces: Record<string, Piece> = {};
  const kits = draft.kits.map((kit) => {
    const used = new Set<number>();
    const lines = kit.lines.map((line) => {
      const ref = pieceRef(kit, line);
      const piece = draft.pieces[ref] ?? pieces[ref] ?? (line.isOwn ? newPiece() : sharedPiece(items, line.itemKey));
      const isTwice = !line.isOut && piece.itemId !== null && used.has(piece.itemId);
      if (!isTwice) {
        if (!line.isOut && piece.itemId !== null) used.add(piece.itemId);
        pieces[ref] = piece;
        return line;
      }
      const own = { ...line, isOwn: true };
      pieces[pieceRef(kit, own)] = { ...newPiece(), isHad: false };
      return own;
    });
    return { ...kit, lines };
  });
  return { ...draft, kits, pieces };
}

function draftLines(template: KitTemplate): DraftLine[] {
  return template.entries.map((e) => ({
    itemKey: e.item.key,
    quantity: e.quantity,
    isWorn: e.isWorn,
    isOut: false,
    isOwn: template.isAlwaysSeparate,
  }));
}

// Step 1 to step 2: the picked kits, each followed by its small kits, in the
// library's order. A kit picked before keeps everything chosen in it.
export function buildKits(draft: KitDraft, context: StartContext): KitDraft {
  const kept = new Map(draft.kits.map((k) => [k.ref, k]));
  const picked = context.library.templates.filter((t) => draft.picks.includes(t.key));
  const wanted = picked.flatMap((t) => [
    { ref: t.key, template: t, parentRef: null as string | null, name: t.name },
    ...t.small.map((s) => ({ ref: `${t.key}/${s.template.key}`, template: s.template, parentRef: t.key as string | null, name: s.copyName })),
  ]);
  const taken = new Set([...context.kitNames, ...wanted.flatMap((w) => kept.get(w.ref)?.name ?? [])].map((n) => n.trim().toLowerCase()));
  const kits = wanted.map(
    (w): DraftKit =>
      kept.get(w.ref) ?? {
        ref: w.ref,
        templateKey: w.template.key,
        parentRef: w.parentRef,
        name: freeName(w.name, taken),
        isOut: false,
        isAlwaysSeparate: w.template.isAlwaysSeparate,
        lines: draftLines(w.template),
      },
  );
  return settle({ ...draft, kits, step: 2 }, context.items);
}

// The first kept kit that uses a shared piece shows its tick; the others say
// "Same one as in …".
export function leaderOf(draft: KitDraft, itemKey: string): DraftKit | null {
  return keptKits(draft).find((k) => k.lines.some((l) => l.itemKey === itemKey && !l.isOwn && !l.isOut)) ?? null;
}

export function changeKit(draft: KitDraft, ref: string, change: Partial<Pick<DraftKit, 'name' | 'isOut'>>): KitDraft {
  return { ...draft, kits: draft.kits.map((k) => (k.ref === ref ? { ...k, ...change } : k)) };
}

export function changeLine(
  draft: KitDraft,
  items: GearItem[],
  kitRef: string,
  itemKey: string,
  change: Partial<Pick<DraftLine, 'isOut' | 'isOwn'>>,
): KitDraft {
  const withLine = (d: KitDraft, lineChange: Partial<DraftLine>): KitDraft => ({
    ...d,
    kits: d.kits.map((k) => (k.ref === kitRef ? { ...k, lines: k.lines.map((l) => (l.itemKey === itemKey ? { ...l, ...lineChange } : l)) } : k)),
  });
  const next = withLine(draft, change);
  const kit = next.kits.find((k) => k.ref === kitRef);
  const line = kit?.lines.find((l) => l.itemKey === itemKey);
  if (!kit || !line || line.isOut) return settle(next, items);
  // The line that changed gives way: gear another line of this kit uses by now
  // stays there, and this one starts with a new piece of its own.
  const { itemId } = next.pieces[pieceRef(kit, line)] ?? (line.isOwn ? newPiece() : sharedPiece(items, itemKey));
  const isUsed = itemId !== null && kit.lines.some((l) => l !== line && !l.isOut && pieceOf(next, kit, l).itemId === itemId);
  if (!isUsed) return settle(next, items);
  const pieces = { ...next.pieces, [pieceRef(kit, { ...line, isOwn: true })]: newPiece() };
  return settle({ ...withLine(next, { isOwn: true }), pieces }, items);
}

export function changePiece(draft: KitDraft, items: GearItem[], ref: string, change: Partial<Piece>): KitDraft {
  const piece = draft.pieces[ref];
  if (!piece) return draft;
  const next = { ...piece, ...change };
  if (next.itemId !== piece.itemId) next.wasNeeded = items.find((i) => i.id === next.itemId)?.isNeeded ?? false;
  return settle({ ...draft, pieces: { ...draft.pieces, [ref]: next } }, items);
}

// "I have all of these": every line still in this kit.
export function haveAll(draft: KitDraft, kitRef: string): KitDraft {
  const kit = draft.kits.find((k) => k.ref === kitRef);
  if (!kit) return draft;
  const pieces = { ...draft.pieces };
  for (const line of kit.lines) {
    const ref = pieceRef(kit, line);
    if (!line.isOut && pieces[ref]) pieces[ref] = { ...pieces[ref], isHad: true };
  }
  return { ...draft, pieces };
}

const isOf = (item: GearItem, typeId: number) => item.typeId === typeId || item.otherTypes.some((t) => t.id === typeId);

// Gear the person could use for a line: theirs, active, of the library item's
// type (as its main type or another), not one kit's only, not still needed, and not already in a kit that
// uses this piece.
export function usableItems(draft: KitDraft, items: GearItem[], ref: string, libraryItem: LibraryItem): GearItem[] {
  const taken = new Set<number>();
  for (const kit of keptKits(draft)) {
    const lines = kit.lines.filter((l) => !l.isOut);
    if (!lines.some((l) => pieceRef(kit, l) === ref)) continue;
    for (const line of lines) {
      const itemId = pieceOf(draft, kit, line).itemId;
      if (itemId !== null) taken.add(itemId);
    }
  }
  return items.filter((i) => isOf(i, libraryItem.typeId) && !i.source?.isSeparate && !i.isNeeded && !taken.has(i.id));
}

// The pieces the kept kits use, each once, in the order the pages show them.
export type UsedPiece = { ref: string; itemKey: string; piece: Piece; isSeparate: boolean; kitName: string };

export function usedPieces(draft: KitDraft): UsedPiece[] {
  const used = new Map<string, UsedPiece>();
  for (const kit of keptKits(draft)) {
    for (const line of kit.lines) {
      const ref = pieceRef(kit, line);
      if (line.isOut || used.has(ref)) continue;
      used.set(ref, { ref, itemKey: line.itemKey, piece: pieceOf(draft, kit, line), isSeparate: line.isOwn, kitName: kit.name });
    }
  }
  return [...used.values()];
}

export function neededCount(draft: KitDraft): number {
  return usedPieces(draft).filter((p) => !p.piece.isHad).length;
}

// The two lists gear.create_kits_from_templates takes.
export type KitRequestItem = {
  ref: string;
  library_item: string;
  item_id?: number;
  is_needed: boolean;
  is_separate?: boolean;
  name?: string;
  brand?: string;
  weight_g?: number;
};
export type KitRequestKit = {
  ref: string;
  name: string;
  entries: { item_ref: string; quantity: number; is_worn: boolean }[];
  children: string[];
};

export function kitRequest(draft: KitDraft): { items: KitRequestItem[]; kits: KitRequestKit[] } {
  const items = usedPieces(draft).map(({ ref, itemKey, piece, isSeparate }): KitRequestItem => {
    if (piece.itemId !== null) return { ref, library_item: itemKey, item_id: piece.itemId, is_needed: !piece.isHad };
    const name = piece.name.trim();
    const brand = piece.brand.trim();
    return {
      ref,
      library_item: itemKey,
      is_needed: !piece.isHad,
      is_separate: isSeparate,
      // What the last step collects is only about gear they have.
      ...(piece.isHad && name !== '' ? { name } : {}),
      ...(piece.isHad && brand !== '' ? { brand } : {}),
      ...(piece.isHad && piece.weightG !== null ? { weight_g: piece.weightG } : {}),
    };
  });
  const kept = keptKits(draft);
  const kits = kept.map((kit) => ({
    ref: kit.ref,
    name: kit.name.trim(),
    entries: kit.lines
      .filter((l) => !l.isOut)
      .map((l) => ({ item_ref: pieceRef(kit, l), quantity: l.quantity, is_worn: l.isWorn })),
    children: kept.filter((k) => k.parentRef === kit.ref).map((k) => k.ref),
  }));
  return { items, kits };
}

// A draft kept in the browser, against the library and the gear as they are
// now: a line whose library item was retired, or whose gear is gone, is
// dropped. dropped says how many, so the page can tell the person. Gear they
// got, or marked as needed, since the draft last looked changes its tick too.
export function refreshDraft(draft: KitDraft, context: StartContext): { draft: KitDraft; dropped: number } {
  if (draft.isSent) return { draft, dropped: 0 };
  const byId = new Map(context.items.map((i) => [i.id, i]));
  const pieces = Object.fromEntries(
    Object.entries(draft.pieces).map(([ref, piece]) => {
      const item = piece.itemId === null ? undefined : byId.get(piece.itemId);
      const isChanged = item !== undefined && item.isNeeded !== piece.wasNeeded;
      return [ref, isChanged ? { ...piece, isHad: !item.isNeeded, wasNeeded: item.isNeeded } : piece];
    }),
  );
  const templates = new Set(context.library.templates.map((t) => t.key));
  let dropped = 0;
  const kits = draft.kits.map((kit) => ({
    ...kit,
    lines: kit.lines.filter((line) => {
      const { itemId } = pieceOf(draft, kit, line);
      const isKept = context.library.byKey.has(line.itemKey) && (itemId === null || byId.has(itemId));
      if (!isKept && !line.isOut && !kit.isOut) dropped += 1;
      return isKept;
    }),
  }));
  return { draft: settle({ ...draft, kits, pieces, picks: draft.picks.filter((p) => templates.has(p)) }, context.items), dropped };
}
~~~

Create `src/pages/gear/OtherTypes.tsx` with exactly this content (overwrite the file that is there).

~~~tsx
import { useId } from 'react';
import Button from '../../components/ui/Button.tsx';
import Select from '../../components/ui/Select.tsx';
import { LABEL_CLASSES } from '../../components/ui/fieldStyles.ts';
import type { TypeDef } from '../../lib/vocabulary.ts';

type OtherTypesProps = {
  types: TypeDef[]; // every type there is, in the order the selects list them
  mainId: number;
  others: TypeDef[];
  onChange: (others: TypeDef[]) => void;
};

// The types an item has beside its main one (spec 2026-12-25, section 5;
// Design.md: Other types): each on a line with Remove, then a select that
// adds the one picked straight away.
export default function OtherTypes({ types, mainId, others, onChange }: OtherTypesProps) {
  const id = useId();
  const chosen = types.filter((t) => others.some((o) => o.id === t.id));
  const free = types.filter((t) => t.id !== mainId && !chosen.includes(t));
  return (
    <div className="space-y-2">
      {chosen.length > 0 && (
        <div>
          <p id={id} className={LABEL_CLASSES}>
            Other types
          </p>
          <ul aria-labelledby={id} className="divide-y divide-dashed divide-gray-300">
            {chosen.map((t) => (
              <li key={t.id} className="flex items-center justify-between gap-2 text-sm text-gray-900">
                {t.name}
                <Button variant="ghost" aria-label={`Remove type: ${t.name}`} onClick={() => onChange(others.filter((o) => o.id !== t.id))}>
                  Remove
                </Button>
              </li>
            ))}
          </ul>
        </div>
      )}
      <Select
        label="Add another type"
        placeholder="—"
        options={free.map((t) => ({ value: String(t.id), label: t.name }))}
        value=""
        help="For gear that is more than one kind of thing. It gets the fields and care tasks of all its types."
        onChange={(e) => {
          const next = free.find((t) => String(t.id) === e.target.value);
          if (next) onChange([...others, next]);
        }}
      />
    </div>
  );
}
~~~

Create `src/pages/gear/ItemFormPage.tsx` with exactly this content (overwrite the file that is there).

~~~tsx
import { useCallback, useId, useState, type ReactNode } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { useAccount, type WeightUnit } from '../../auth/account.ts';
import LibrarySearch from '../../components/gear/LibrarySearch.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import MeasureInput from '../../components/ui/MeasureInput.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Pager from '../../components/ui/Pager.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightInput from '../../components/ui/WeightInput.tsx';
import { buttonClasses } from '../../components/ui/buttonStyles.ts';
import { errorMessage } from '../../lib/errors.ts';
import { filterQuery, pageOf, readFilter } from '../../lib/gearFilter.ts';
import {
  countItemEntries,
  createItem,
  deleteItem,
  itemTypes,
  loadItem,
  loadItems,
  setItemArchived,
  setItemNeeded,
  updateItem,
  type GearItem,
  type TraitValue,
} from '../../lib/items.ts';
import { loadLibraryItems, type LibraryItem } from '../../lib/library.ts';
import { loadLocations, locationOptions, type Locations } from '../../lib/locations.ts';
import { amountToInput, cmToInput, inputToAmount, inputToCm, lengthInputUnit } from '../../lib/measure.ts';
import { removeItemPhotoFiles } from '../../lib/photos.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';
import {
  CONSUMABLE_TYPE_KEYS,
  FIELD_GROUPS,
  forgetVocabulary,
  loadVocabulary,
  traitsOf,
  type TraitDef,
  type TypeDef,
  type Vocabulary,
} from '../../lib/vocabulary.ts';
import ItemCare from './ItemCare.tsx';
import ItemHistory from './ItemHistory.tsx';
import ItemPhotos from './ItemPhotos.tsx';
import OtherTypes from './OtherTypes.tsx';

// One-line hints at the point of use, by trait key.
const HINTS: Record<string, string> = {
  weight: 'Leave it empty if you haven’t weighed it yet.',
  consumable: 'Used up on a trip, like food or fuel. It counts toward consumable weight, not base weight.',
  condition: 'How it is now. Archive it when it’s out of use for good.',
  expires_on: 'For food, fuel, first aid and batteries.',
  manual_url: 'A link to the manual or the maker’s product page.',
};

// The manual field's value as a link, only for a web address (http or https),
// never anything else a browser would follow, such as a javascript: link.
function webAddress(value: TraitValue | null): string | null {
  if (typeof value !== 'string' || value.trim() === '') return null;
  try {
    const url = new URL(value.trim());
    return url.protocol === 'http:' || url.protocol === 'https:' ? url.href : null;
  } catch {
    return null;
  }
}

function Back({ listPath }: { listPath: string }) {
  return (
    <ButtonLink to={listPath} variant="ghost">
      ← Back to gear
    </ButtonLink>
  );
}

export default function ItemFormPage() {
  const { itemId } = useParams();
  const id = itemId === undefined ? null : Number(itemId);
  // The gear list's filter comes along in the address: Previous and Next
  // page through exactly that list, and every way back returns to it.
  const [params] = useSearchParams();
  const filter = readFilter(params);
  const query = filterQuery(filter);
  const listPath = `/gear${query}`;
  const load = useCallback(async () => {
    const [vocabulary, locations, library] = await Promise.all([
      loadVocabulary(),
      loadLocations(),
      // Only Add item searches the library.
      id === null ? loadLibraryItems() : [],
    ]);
    const isExisting = id !== null && Number.isInteger(id);
    const [item, items] = isExisting ? await Promise.all([loadItem(id), loadItems()]) : [null, []];
    // A type an admin added since this tab loaded the types: load them again, or saving would drop it from the item.
    if (item && itemTypes(item).some((t) => !vocabulary.types.some((v) => v.id === t.id))) {
      forgetVocabulary();
      return { vocabulary: await loadVocabulary(), locations, library, item, items };
    }
    return { vocabulary, locations, library, item, items };
  }, [id]);
  const { state } = useLoad(load);

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">This item couldn't be loaded: {state.error}</Alert>;
  if (id !== null && !state.data.item) {
    return (
      <div className="space-y-4">
        <PageHeader title="Item not found" back={<Back listPath={listPath} />} />
        <EmptyState title="There's no such item in your gear." description="Go back to your gear list and pick one from there." />
      </div>
    );
  }
  const page = state.data.item ? pageOf(state.data.items, filter, state.data.item.id) : null;
  const pager = page && (
    <Pager
      position={page.position}
      total={page.total}
      previousTo={page.previousId === null ? null : `/gear/${page.previousId}${query}`}
      nextTo={page.nextId === null ? null : `/gear/${page.nextId}${query}`}
    />
  );
  return (
    <ItemForm
      key={id ?? 'new'}
      vocabulary={state.data.vocabulary}
      locations={state.data.locations}
      library={state.data.library}
      item={state.data.item}
      listPath={listPath}
      pager={pager}
    />
  );
}

type FieldProps = {
  trait: TraitDef;
  value: TraitValue | null;
  unit: WeightUnit;
  // The library item's weight in grams, for an item that has one.
  typicalWeight: number | null;
  onChange: (value: TraitValue | null, isValid?: boolean) => void;
};

// One trait's field, chosen by its data type (spec: the type's fields appear
// once it is chosen).
function TraitField({ trait, value, unit, typicalWeight, onChange }: FieldProps) {
  const hint = HINTS[trait.key];
  if (trait.dataType === 'number' && trait.key === 'weight') {
    return (
      <WeightInput
        label={trait.label}
        unit={unit}
        initialGrams={typeof value === 'number' ? value : null}
        help={typicalWeight === null ? hint : `Typical: ${formatMaybeTypical(typicalWeight, unit, false)}. Leave it empty to use that.`}
        onChange={({ grams, isValid }) => onChange(grams, isValid)}
      />
    );
  }
  if (trait.dataType === 'number' && (trait.key === 'length' || trait.unit !== null)) {
    const isLength = trait.key === 'length';
    const stored = typeof value === 'number' ? value : null;
    return (
      <MeasureInput
        label={trait.label}
        suffix={isLength ? lengthInputUnit(unit) : (trait.unit ?? '')}
        initialText={isLength ? cmToInput(stored, unit) : amountToInput(stored)}
        parse={(text) => (isLength ? inputToCm(text, unit) : inputToAmount(text))}
        help={hint}
        onChange={(next) => onChange(next.value, next.isValid)}
      />
    );
  }
  if (trait.dataType === 'option') {
    return (
      <Select
        label={trait.label}
        placeholder="—"
        options={trait.options.map((o) => ({ value: o, label: o }))}
        value={typeof value === 'string' ? value : ''}
        help={hint}
        onChange={(e) => onChange(e.target.value)}
      />
    );
  }
  if (trait.dataType === 'boolean') {
    return (
      <div>
        <Checkbox label={trait.label} checked={value === true} onChange={(e) => onChange(e.target.checked)} />
        {hint && <p className="mt-1 text-sm text-gray-500">{hint}</p>}
      </div>
    );
  }
  const input = (
    <Input
      label={trait.label}
      type={trait.dataType === 'number' ? 'number' : trait.dataType === 'date' ? 'date' : 'text'}
      value={value === null || typeof value === 'boolean' ? '' : String(value)}
      help={hint}
      onChange={(e) => {
        const text = e.target.value;
        if (trait.dataType !== 'number') onChange(text);
        else onChange(text.trim() === '' ? null : Number(text), text.trim() === '' || Number.isFinite(Number(text)));
      }}
    />
  );
  const href = trait.key === 'manual_url' ? webAddress(value) : null;
  if (href === null) return input;
  return (
    <div className="space-y-1">
      {input}
      <a href={href} target="_blank" rel="noopener noreferrer" className={buttonClasses('ghost')}>
        Open link
      </a>
    </div>
  );
}

type GroupProps = { title: string; children: ReactNode };

// One group of fields under its heading (Design.md: Layout, field groups).
function FieldGroup({ title, children }: GroupProps) {
  const id = useId();
  return (
    <section aria-labelledby={id} className="space-y-3 pt-1">
      <h3 id={id} className="text-sm font-semibold text-gray-900">
        {title}
      </h3>
      {children}
    </section>
  );
}

type ItemFormProps = {
  vocabulary: Vocabulary;
  locations: Locations;
  library: LibraryItem[];
  item: GearItem | null;
  listPath: string;
  pager: ReactNode;
};

function ItemForm({ vocabulary, locations, library, item, listPath, pager }: ItemFormProps) {
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const [typeId, setTypeId] = useState<number | null>(item?.typeId ?? null);
  const [others, setOthers] = useState<TypeDef[]>(() => vocabulary.types.filter((t) => item?.otherTypes.some((o) => o.id === t.id)));
  const [name, setName] = useState(item?.name ?? '');
  const [isNeeded, setIsNeeded] = useState(item?.isNeeded ?? false);
  // A new item's library item (spec 2026-12-15).
  const [chosen, setChosen] = useState<LibraryItem | null>(null);
  // The name the library filled in, to tell it from one the person typed.
  const [filledName, setFilledName] = useState<string | null>(null);
  const [values, setValues] = useState<Record<string, TraitValue | null>>(item?.values ?? {});
  // The item's one location (spec 2026-11-28); a new item starts with none.
  const [locationId, setLocationId] = useState<number | null>(item ? (locations.ofItem.get(item.id) ?? null) : null);
  const [invalid, setInvalid] = useState<Set<string>>(new Set());
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [confirming, setConfirming] = useState<number | null>(null);
  // The Care card and the History card read each other's changes: logging a
  // task adds an event, and changing an event can move a due date. Each
  // reloads its data when the other bumps its count; neither is redrawn.
  const [careRefresh, setCareRefresh] = useState(0);
  const [historyRefresh, setHistoryRefresh] = useState(0);

  const type = vocabulary.types.find((t) => t.id === typeId) ?? null;
  // The fields are those of all its types.
  const traits = type === null ? [] : traitsOf([type, ...others]);
  const grouped = new Set(FIELD_GROUPS.flatMap((g) => g.keys));
  const field = (trait: TraitDef) => (
    <TraitField
      key={trait.key}
      trait={trait}
      unit={weightUnit}
      typicalWeight={item?.source?.weightG ?? chosen?.weightG ?? null}
      value={values[trait.key] ?? null}
      onChange={(value, isValid) => setValue(trait.key, value, isValid)}
    />
  );
  // Only the chosen types' fields count: a field none of them offers isn't shown, so its mark can't hold Save back.
  const canSave = type !== null && name.trim() !== '' && traits.every((t) => !invalid.has(t.key)) && !busy;

  // The main type and the others change together, so a field is judged by the types the item ends up with.
  function setTypes(main: TypeDef | null, nextOthers: TypeDef[]) {
    setTypeId(main?.id ?? null);
    setOthers(nextOthers);
    // A field no type offers any more disappears, and so does its invalid mark: shown again later, it starts empty and valid.
    const offered = new Set(main === null ? [] : traitsOf([main, ...nextOthers]).map((t) => t.key));
    setInvalid((s) => new Set([...s].filter((key) => offered.has(key))));
  }

  // Choosing a type the item already has as another type swaps the two: the
  // old main type stays, as another type, and no field is lost.
  function chooseType(next: string) {
    const nextType = vocabulary.types.find((t) => String(t.id) === next) ?? null;
    const isSwap = others.some((t) => t.id === nextType?.id);
    const rest = others.filter((t) => t.id !== nextType?.id);
    setTypes(nextType, isSwap && type !== null ? [...rest, type] : rest);
    // Another type of gear isn't that library item any more.
    if (chosen && chosen.typeId !== nextType?.id) setChosen(null);
    // The add form pre-ticks consumable for food, fuel and water.
    if (!item && nextType) setValues((v) => ({ ...v, consumable: CONSUMABLE_TYPE_KEYS.has(nextType.key) }));
  }

  // A library item fills in the main type (replacing it, never a swap), the name (unless one was typed) and
  // consumable. Clearing it takes back the name it filled in, so the next
  // choice brings its own.
  function chooseLibraryItem(next: LibraryItem | null) {
    const isNameFilledIn = name.trim() === '' || name === filledName;
    setChosen(next);
    if (isNameFilledIn) {
      setName(next?.name ?? '');
      setFilledName(next?.name ?? null);
    }
    if (!next) return;
    setTypes(vocabulary.types.find((t) => t.id === next.typeId) ?? null, others.filter((t) => t.id !== next.typeId));
    setValue('consumable', next.isConsumable);
  }

  function setValue(key: string, value: TraitValue | null, isValid = true) {
    setValues((v) => ({ ...v, [key]: value }));
    setInvalid((s) => {
      const next = new Set(s);
      if (isValid) next.delete(key);
      else next.add(key);
      return next;
    });
  }

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  // Got it, or Mark as still needed: the page stays, and what hangs on having
  // it (care, photos and history) comes or goes. Nothing is loaded again, so
  // what was typed and not saved stays.
  function setNeeded(target: GearItem, next: boolean) {
    void run(async () => {
      await setItemNeeded(target.id, next);
      setIsNeeded(next);
      setBusy(false);
    });
  }

  function save() {
    if (!type) return;
    void run(async () => {
      const draft = { name, type, otherTypes: others, values, locationId, libraryKey: chosen?.key ?? null };
      if (item) await updateItem(item, draft);
      else await createItem(draft);
      navigate(listPath);
    });
  }

  return (
    <div className="space-y-4">
      <PageHeader title={item ? item.name : 'Add item'} back={<Back listPath={listPath} />} />
      {pager}
      <div className="max-w-md space-y-4">
        {item && isNeeded && (
          <Alert tone="warning">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="font-semibold">{item.isMember ? 'You still need this.' : 'Still needed.'}</span>
              {item.isMember && (
                <Button variant="secondary" disabled={busy} onClick={() => setNeeded(item, false)}>
                  Got it
                </Button>
              )}
            </div>
          </Alert>
        )}
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              save();
            }}
          >
            {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
            {!item && <LibrarySearch items={library} chosen={chosen} unit={weightUnit} onChoose={chooseLibraryItem} />}
            <Select
              label="Main type"
              placeholder="Choose a type first"
              options={vocabulary.types.map((t) => ({ value: String(t.id), label: t.name }))}
              value={typeId === null ? '' : String(typeId)}
              onChange={(e) => chooseType(e.target.value)}
              help={type ? undefined : 'The type decides which fields the item has.'}
            />
            {type && (
              <>
                <OtherTypes types={vocabulary.types} mainId={type.id} others={others} onChange={(next) => setTypes(type, next)} />
                <Input label="Name" required value={name} onChange={(e) => setName(e.target.value)} />
                <Select
                  label="Location"
                  placeholder="—"
                  options={locationOptions(locations)}
                  value={locationId === null ? '' : String(locationId)}
                  help="Where it’s kept. Add locations on the Locations page."
                  onChange={(e) => setLocationId(e.target.value === '' ? null : Number(e.target.value))}
                />
                {traits.filter((t) => !grouped.has(t.key)).map(field)}
                {FIELD_GROUPS.map((group) => {
                  const inGroup = traits.filter((t) => group.keys.includes(t.key));
                  return inGroup.length === 0 ? null : (
                    <FieldGroup key={group.title} title={group.title}>
                      {inGroup.map(field)}
                    </FieldGroup>
                  );
                })}
              </>
            )}
            <div className="flex flex-wrap items-center gap-2">
              <Button type="submit" variant="primary" disabled={!canSave}>
                {item ? 'Save' : 'Add item'}
              </Button>
              <ButtonLink to={listPath} variant="ghost">
                Cancel
              </ButtonLink>
            </div>
          </form>
        </Card>
        {item && (
          <Card>
            <div className="space-y-3">
              <p className="text-sm text-gray-500">
                {item.isActive
                  ? 'Archived gear is kept but hidden, and drops out of every kit and trip, past trips included.'
                  : 'This item is archived: it is hidden and is on no kit or trip.'}
              </p>
              {item.isActive && !isNeeded && item.isMember && (
                <p className="text-sm text-gray-500">Marking it as still needed takes its ticks off every trip, past trips included.</p>
              )}
              <div className="flex flex-wrap gap-2">
                <Button
                  variant="secondary"
                  disabled={busy}
                  onClick={() =>
                    void run(async () => {
                      await setItemArchived(item.id, item.isActive);
                      navigate(listPath);
                    })
                  }
                >
                  {item.isActive ? 'Archive' : 'Unarchive'}
                </Button>
                {item.isActive && !isNeeded && item.isMember && (
                  <Button variant="secondary" disabled={busy} onClick={() => setNeeded(item, true)}>
                    Mark as still needed
                  </Button>
                )}
                <Button
                  variant="danger"
                  disabled={busy}
                  onClick={() =>
                    void countItemEntries(item.id).then(setConfirming, (err: unknown) => setError(errorMessage(err)))
                  }
                >
                  Delete
                </Button>
              </div>
            </div>
          </Card>
        )}
        {/* Care, photos and history are for the gear's own people (D107). */}
        {item?.isMember && !isNeeded && (
          <ItemCare
            itemId={item.id}
            types={itemTypes(item)}
            refresh={careRefresh}
            onLogged={() => setHistoryRefresh((k) => k + 1)}
          />
        )}
        {item?.isMember && !isNeeded && <ItemPhotos itemId={item.id} />}
        {item?.isMember && !isNeeded && <ItemHistory itemId={item.id} refresh={historyRefresh} onChange={() => setCareRefresh((k) => k + 1)} />}
      </div>
      {item && (
        <ConfirmDialog
          open={confirming !== null}
          title={`Delete ${item.name}?`}
          confirmLabel="Delete"
          busy={busy}
          onCancel={() => setConfirming(null)}
          onConfirm={() =>
            void run(async () => {
              // Its photos' files first: Storage won't remove them once the item is gone.
              await removeItemPhotoFiles(item.id);
              await deleteItem(item.id);
              navigate(listPath);
            })
          }
        >
          {confirming === 0
            ? 'It isn’t on any kit or trip. This can’t be undone.'
            : `It is on ${confirming} ${confirming === 1 ? 'kit or trip' : 'kits and trips'}, and will be removed from ${
                confirming === 1 ? 'it' : 'them'
              }. This can’t be undone.`}
        </ConfirmDialog>
      )}
    </div>
  );
}
~~~

Create `src/pages/gear/ItemCare.tsx` with exactly this content (overwrite the file that is there).

~~~tsx
import { useCallback, useEffect, useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import Input from '../../components/ui/Input.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import Textarea from '../../components/ui/Textarea.tsx';
import {
  addCareTask,
  deleteCareTask,
  inputToDays,
  intervalLabel,
  isOverdue,
  loadItemCare,
  logCareDone,
  updateCareTask,
  type CareTask,
} from '../../lib/care.ts';
import { formatDate } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import type { ItemType } from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import LogCareForm from './LogCareForm.tsx';

type ItemCareProps = {
  itemId: number;
  types: ItemType[]; // the item's saved types, the main one first
  refresh: number; // bumped when the history changes: the dates are read again
  onLogged: () => void; // a task was logged: the history shows a new event
};

type Draft = { title: string; instructions: string; days: string; forTypeId: number | null }; // forTypeId null: only this item
const EMPTY: Draft = { title: '', instructions: '', days: '', forTypeId: null };

// An item's care tasks (spec 2026-11-30, section 5): its own and its types'
// defaults, each with its interval, when it was last done and when it is next
// due; Log it, Edit, Delete; and the form that adds or changes one
// (Design.md: Care tasks). When the history changes, the item page bumps
// refresh and the dates are read again, keeping whatever is being typed.
export default function ItemCare({ itemId, types, refresh, onLogged }: ItemCareProps) {
  // As text, so a new array of the same types doesn't load the tasks again.
  const typeIds = types.map((t) => t.id).join(',');
  const load = useCallback(() => loadItemCare(itemId, typeIds === '' ? [] : typeIds.split(',').map(Number)), [itemId, typeIds]);
  // A type's task is named by its own type, which needn't be the main one.
  const typeNameOf = (task: CareTask | null) => types.find((t) => t.id === task?.typeId)?.name ?? null;
  const { state, reload } = useLoad(load);
  useEffect(() => {
    if (refresh > 0) void reload();
  }, [refresh, reload]);
  const [draft, setDraft] = useState<Draft>(EMPTY);
  const [editing, setEditing] = useState<CareTask | null>(null);
  const [logging, setLogging] = useState<number | null>(null);
  const [deleting, setDeleting] = useState<CareTask | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  const days = inputToDays(draft.days);
  const canSave = draft.title.trim() !== '' && days !== 'invalid' && !busy;
  const set = (change: Partial<Draft>) => setDraft((d) => ({ ...d, ...change }));
  const startOver = () => {
    setDraft(EMPTY);
    setEditing(null);
  };

  return (
    <Card>
      <section aria-labelledby="item-care-title" className="space-y-3">
        <h2 id="item-care-title" className="font-display text-xl text-gray-900">
          Care
        </h2>
        {state.status === 'loading' && <Spinner />}
        {state.status === 'error' && <Alert tone="danger">The care tasks couldn't be loaded: {state.error}</Alert>}
        {state.status === 'ready' && state.data.tasks.length === 0 && <p className="text-sm text-gray-500">No care tasks yet.</p>}
        {state.status === 'ready' && state.data.tasks.length > 0 && (
          <ul className="divide-y divide-gray-200" aria-label="Care tasks">
            {state.data.tasks.map((task) => {
              const due = state.data.due.find((d) => d.careTaskId === task.id) ?? null;
              const overdue = due !== null && isOverdue(due);
              return (
                <li key={task.id} className="space-y-0.5 py-2" aria-label={task.title}>
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="text-sm font-medium text-gray-900">{task.title}</span>
                    {task.typeId !== null && <Badge tone="neutral">all {typeNameOf(task) ?? 'gear of this type'}</Badge>}
                    <span className="text-sm text-gray-500">{intervalLabel(task.intervalDays)}</span>
                  </div>
                  <p className="text-sm text-gray-700">
                    {due?.lastDoneOn ? `Last done ${formatDate(due.lastDoneOn)}` : 'Not done yet'}
                    {due?.nextDueOn && (
                      <span className={overdue ? 'text-warning-700 font-medium' : undefined}>
                        {` · ${overdue ? 'Overdue since' : 'Next due'} ${formatDate(due.nextDueOn)}`}
                      </span>
                    )}
                  </p>
                  {task.instructions && <p className="whitespace-pre-line text-sm text-gray-500">{task.instructions}</p>}
                  {logging === task.id ? (
                    <LogCareForm
                      title={task.title}
                      busy={busy}
                      onCancel={() => setLogging(null)}
                      onLog={(occurredOn, notes) =>
                        void run(async () => {
                          await logCareDone({ careTaskId: task.id, title: task.title }, itemId, occurredOn, notes);
                          setLogging(null);
                          onLogged();
                        })
                      }
                    />
                  ) : (
                    <div className="flex flex-wrap gap-2">
                      <Button variant="ghost" aria-label={`Log it: ${task.title}`} disabled={busy} onClick={() => setLogging(task.id)}>
                        Log it
                      </Button>
                      <Button
                        variant="ghost"
                        aria-label={`Edit care task: ${task.title}`}
                        disabled={busy}
                        onClick={() => {
                          setEditing(task);
                          setDraft({
                            title: task.title,
                            instructions: task.instructions ?? '',
                            days: task.intervalDays === null ? '' : String(task.intervalDays),
                            forTypeId: task.typeId,
                          });
                        }}
                      >
                        Edit
                      </Button>
                      <Button variant="ghost" aria-label={`Delete care task: ${task.title}`} disabled={busy} onClick={() => setDeleting(task)}>
                        Delete
                      </Button>
                    </div>
                  )}
                </li>
              );
            })}
          </ul>
        )}
        {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
        <h3 className="border-t border-gray-200 pt-3 text-sm font-semibold text-gray-900">
          {editing === null ? 'Add a care task' : 'Edit the care task'}
        </h3>
        <form
          className="space-y-3"
          aria-label={editing === null ? 'Add a care task' : 'Edit the care task'}
          onSubmit={(e) => {
            e.preventDefault();
            if (days === 'invalid') return;
            const values = { title: draft.title, instructions: draft.instructions, intervalDays: days };
            void run(async () => {
              if (editing !== null) await updateCareTask(editing.id, values);
              else if (draft.forTypeId !== null) await addCareTask(values, { typeId: draft.forTypeId });
              else await addCareTask(values, { itemId });
              startOver();
            });
          }}
        >
          <fieldset disabled={busy} className="min-w-0 space-y-3">
            <Input label="Task" required maxLength={120} value={draft.title} onChange={(e) => set({ title: e.target.value })} />
            <Textarea
              label="Instructions"
              maxLength={4000}
              value={draft.instructions}
              onChange={(e) => set({ instructions: e.target.value })}
            />
            <Input
              label="Every (days)"
              inputMode="numeric"
              value={draft.days}
              error={days === 'invalid' ? 'Enter a whole number of days from 1 to 3,650, or leave it empty.' : null}
              help="Leave it empty for a task done as needed, which is never due."
              onChange={(e) => set({ days: e.target.value })}
            />
            {editing === null && types.length === 1 && (
              <Checkbox
                label={`For every ${types[0].name} item`}
                checked={draft.forTypeId !== null}
                onChange={(e) => set({ forTypeId: e.target.checked ? types[0].id : null })}
              />
            )}
            {editing === null && types.length > 1 && (
              <Select
                label="For"
                placeholder="Only this item"
                options={types.map((t) => ({ value: String(t.id), label: `Every ${t.name} item` }))}
                value={draft.forTypeId === null ? '' : String(draft.forTypeId)}
                onChange={(e) => set({ forTypeId: e.target.value === '' ? null : Number(e.target.value) })}
              />
            )}
          </fieldset>
          <div className="flex flex-wrap items-center gap-2">
            <Button type="submit" variant="primary" disabled={!canSave}>
              {editing === null ? 'Add care task' : 'Save task'}
            </Button>
            {editing !== null && (
              <Button variant="ghost" onClick={startOver}>
                Cancel
              </Button>
            )}
          </div>
        </form>
      </section>
      <ConfirmDialog
        open={deleting !== null}
        title={`Delete ${deleting?.title ?? ''}?`}
        confirmLabel="Delete"
        isDestructive
        busy={busy}
        onCancel={() => setDeleting(null)}
        onConfirm={() =>
          void run(async () => {
            if (deleting) await deleteCareTask(deleting.id);
            if (deleting && editing?.id === deleting.id) startOver();
            setDeleting(null);
          })
        }
      >
        {deleting?.typeId !== null && deleting?.typeId !== undefined
          ? `It is removed from ${typeNameOf(deleting) ? `every ${typeNameOf(deleting)} item` : 'every item of this type'}. What was logged stays in the history.`
          : 'What was logged stays in the history.'}
      </ConfirmDialog>
    </Card>
  );
}
~~~

- [ ] **Step 4: Filter My gear by several types, and show them on its rows**

Copy the files out of the plan with this command; don't type them.

```bash
for p in src/lib/gearFilter.ts src/pages/gear/GearListPage.tsx; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=33 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 2 lines: "159 src/lib/gearFilter.ts", "309 src/pages/gear/GearListPage.tsx"
```

Create `src/lib/gearFilter.ts` with exactly this content (overwrite the file that is there).

~~~ts
import { itemText, itemTypes, itemWeight, type GearItem } from './items.ts';

// The gear list's filter (spec 2026-11-21, section 3): the type chips switched
// on (spec 2026-12-25: gear of any of them shows), the name search and "Show
// archived", and its sort (spec 2026-11-26): a column and a direction. It
// lives in the address (?type=tarp&type=tent&q=pad&archived=1&sort=weight
// &desc=1&need=1), so an item's page can page through exactly the list the person
// came from, in the same order. No filter means all the active gear the person
// has, by name; showNeeded ("Still need") shows what they still need instead.
export type GearSort = 'name' | 'type' | 'brand' | 'weight';
export type GearFilter = { typeKeys: readonly string[]; search: string; showArchived: boolean; showNeeded: boolean; sort: GearSort; desc: boolean };

const SORTS: readonly GearSort[] = ['name', 'type', 'brand', 'weight'];

function readSort(value: string | null): GearSort {
  return SORTS.find((s) => s === value) ?? 'name';
}

// Each type once, by key, so the same choice is always the same address.
function sortKeys(keys: readonly string[]): string[] {
  return [...new Set(keys)].filter((k) => k !== '').sort();
}

// The filter's types with one switched on, or off if it was on.
export function toggleType(typeKeys: readonly string[], key: string): string[] {
  return sortKeys(typeKeys.includes(key) ? typeKeys.filter((k) => k !== key) : [...typeKeys, key]);
}

export function readFilter(params: URLSearchParams): GearFilter {
  return {
    typeKeys: sortKeys(params.getAll('type')),
    search: params.get('q') ?? '',
    showArchived: params.get('archived') === '1',
    showNeeded: params.get('need') === '1',
    sort: readSort(params.get('sort')),
    desc: params.get('desc') === '1',
  };
}

export function filterParams(filter: GearFilter): URLSearchParams {
  const params = new URLSearchParams();
  for (const key of sortKeys(filter.typeKeys)) params.append('type', key);
  if (filter.search !== '') params.set('q', filter.search);
  if (filter.showArchived) params.set('archived', '1');
  if (filter.showNeeded) params.set('need', '1');
  if (filter.sort !== 'name') params.set('sort', filter.sort);
  if (filter.desc) params.set('desc', '1');
  return params;
}

// '' for no filter, otherwise '?…', to add to /gear or /gear/<id>.
export function filterQuery(filter: GearFilter): string {
  const query = filterParams(filter).toString();
  return query === '' ? '' : `?${query}`;
}

// The gear "Show archived" and "Still need" let through; the type choices are
// made from these.
export function shownItems(items: GearItem[], filter: GearFilter): GearItem[] {
  return items.filter((i) => (filter.showArchived || i.isActive) && i.isNeeded === filter.showNeeded);
}

// What a column sorts by: the main type's name, the brand, or the weight in grams.
// null is a blank (no type, no brand, no weight), which always goes last.
function sortValue(item: GearItem, sort: GearSort): string | number | null {
  if (sort === 'type') return item.typeName;
  if (sort === 'brand') {
    const brand = itemText(item, 'brand').trim();
    return brand === '' ? null : brand;
  }
  return itemWeight(item);
}

function compareValues(a: string | number, b: string | number): number {
  if (typeof a === 'number' && typeof b === 'number') return a - b;
  return String(a).localeCompare(String(b), 'en', { sensitivity: 'base' });
}

// Name descending: the names in reverse, but items with the same name keep
// their id order, like ties on any other column.
function reverseByName(rows: GearItem[]): GearItem[] {
  const groups: GearItem[][] = [];
  for (const item of rows) {
    const last = groups[groups.length - 1];
    if (last !== undefined && last[0].name === item.name) last.push(item);
    else groups.push([item]);
  }
  return groups.reverse().flat();
}

// The rows in the filter's sort. Rows come in the order loadItems() gives
// (by name, then id). Any other column sorts by its value, blanks last in both
// directions, and rows equal on it keep that order, in both directions, so the
// order is always fully decided.
function sortRows(rows: GearItem[], sort: GearSort, desc: boolean): GearItem[] {
  if (sort === 'name') return desc ? reverseByName(rows) : rows;
  const keyed = rows.map((item, index) => ({ item, index, value: sortValue(item, sort) }));
  keyed.sort((a, b) => {
    if (a.value === null || b.value === null) {
      if (a.value === null && b.value === null) return a.index - b.index;
      return a.value === null ? 1 : -1;
    }
    const c = compareValues(a.value, b.value);
    if (c !== 0) return desc ? -c : c;
    return a.index - b.index;
  });
  return keyed.map((k) => k.item);
}

// The rows the list shows: what the filter lets through, in its sort.
export function filterItems(items: GearItem[], filter: GearFilter): GearItem[] {
  const needle = filter.search.trim().toLowerCase();
  const rows = shownItems(items, filter).filter(
    (i) => (filter.typeKeys.length === 0 || itemTypes(i).some((t) => filter.typeKeys.includes(t.key))) && i.name.toLowerCase().includes(needle),
  );
  return sortRows(rows, filter.sort, filter.desc);
}

// Where one item sits in the filtered list: its position (from 1), the total,
// and its neighbours. null when the filter doesn't show it. No wrap-around.
export type GearPage = { position: number; total: number; previousId: number | null; nextId: number | null };

export function pageOf(items: GearItem[], filter: GearFilter, id: number): GearPage | null {
  const rows = filterItems(items, filter);
  const index = rows.findIndex((i) => i.id === id);
  if (index < 0) return null;
  return {
    position: index + 1,
    total: rows.length,
    previousId: index > 0 ? rows[index - 1].id : null,
    nextId: index < rows.length - 1 ? rows[index + 1].id : null,
  };
}

// Rows that are the same thing, folded into one line on My gear (spec
// 2026-12-23): the same name (case and spaces at the ends ignored), the same
// main type and other types (so the line's types are true of all of it), and
// the same needed state, so gear still needed never hides among gear
// the person has. Archived rows fold with active ones.
export type GearGroup = { key: string; items: GearItem[] };

function groupKey(item: GearItem): string {
  return [item.name.trim().toLowerCase(), item.typeKey ?? '', item.otherTypes.map((t) => t.key).sort().join(' '), item.isNeeded ? 'needed' : 'have'].join('\u0000');
}

// The rows filterItems() gives, in groups. Every row with the same key joins
// one group, wherever it sits in the sorted list; the group sits where its
// first row sits, and its rows keep their order. Paging (pageOf) still steps
// through the rows themselves.
export function groupSameName(rows: GearItem[]): GearGroup[] {
  const groups = new Map<string, GearGroup>();
  for (const item of rows) {
    const key = groupKey(item);
    const group = groups.get(key);
    if (group) group.items.push(item);
    else groups.set(key, { key, items: [item] });
  }
  return [...groups.values()];
}
~~~

Create `src/pages/gear/GearListPage.tsx` with exactly this content (overwrite the file that is there).

~~~tsx
import { Fragment, useCallback, useId, useState, type ReactNode } from 'react';
import { Link, useSearchParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import Chip from '../../components/ui/Chip.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { SortTh, TBody, THead, Table, Td, Th, Tr, type SortDirection } from '../../components/ui/Table.tsx';
import {
  filterItems,
  filterParams,
  filterQuery,
  groupSameName,
  readFilter,
  shownItems,
  toggleType,
  type GearFilter,
  type GearGroup,
  type GearSort,
} from '../../lib/gearFilter.ts';
import { loadOverdueItemIds } from '../../lib/care.ts';
import { errorMessage } from '../../lib/errors.ts';
import { hasTypicalWeight, isConsumable, itemText, itemTypes, itemWeight, loadItems, setItemNeeded, type GearItem } from '../../lib/items.ts';
import { loadKitNames } from '../../lib/lists.ts';
import { itemLocationPath, loadLocations } from '../../lib/locations.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

export default function GearListPage() {
  const { weightUnit } = useAccount();
  // The gear, the locations for its Location column (spec 2026-11-28), the
  // gear with an overdue care task, for the due badge (spec 2026-11-30), and
  // the kits each item is in, under its name (spec 2026-12-15).
  const load = useCallback(async () => {
    const [items, locations, overdue, kitNames] = await Promise.all([
      loadItems(),
      loadLocations(),
      loadOverdueItemIds(),
      loadKitNames(),
    ]);
    return { items, locations, overdue, kitNames };
  }, []);
  const { state, reload } = useLoad(load);
  const [getting, setGetting] = useState<number | null>(null);
  const [error, setError] = useState<string | null>(null);
  // The folded lines the person has opened, by group key. They stay open while
  // the person stays on the page, through any change to the filter.
  const [open, setOpen] = useState<ReadonlySet<string>>(new Set());
  function toggle(key: string) {
    const next = new Set(open);
    if (next.has(key)) next.delete(key);
    else next.add(key);
    setOpen(next);
  }
  // The filter and the sort are kept in the address too, so an item's page can page
  // through the same list (Previous and Next) and the back link returns to
  // it. The page reads it from state, so a chip or a keystroke shows at once
  // (the address catches up a moment later); whenever the address changes,
  // including some other way (the Gear link in the nav), the state follows it.
  const [params, setParams] = useSearchParams();
  // On a phone the type chips stay behind a button until they are asked for.
  const [typesOpen, setTypesOpen] = useState(false);
  const chipsId = useId();
  const query = params.toString();
  const [seenQuery, setSeenQuery] = useState(query);
  const [filter, setFilterState] = useState<GearFilter>(() => readFilter(params));
  if (seenQuery !== query) {
    setSeenQuery(query);
    setFilterState(readFilter(params));
  }
  const { typeKeys, search, showArchived, showNeeded, sort, desc } = filter;
  function setFilter(change: Partial<GearFilter>) {
    const next = { ...filter, ...change };
    setFilterState(next);
    setParams(filterParams(next), { replace: true });
  }
  // A header sorts by its column, ascending; the sorted column's header
  // reverses it. The filter stays as it is.
  function sortedBy(column: GearSort): SortDirection | null {
    if (sort !== column) return null;
    return desc ? 'descending' : 'ascending';
  }
  function sortBy(column: GearSort) {
    setFilter(sort === column ? { desc: !desc } : { sort: column, desc: false });
  }

  // Got it: the item moves from Still need to the gear the person has.
  async function gotIt(id: number) {
    setGetting(id);
    setError(null);
    try {
      await setItemNeeded(id, false);
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setGetting(null);
    }
  }

  const items = state.status === 'ready' ? state.data.items : [];
  const locations = state.status === 'ready' ? state.data.locations : null;
  const kitNames = state.status === 'ready' ? state.data.kitNames : new Map<number, string[]>();
  const neededCount = items.filter((i) => i.isNeeded && (i.isActive || showArchived)).length;
  const overdue = state.status === 'ready' ? state.data.overdue : new Set<number>();
  // One chip per type the shown gear is of, by name. Any number can be on.
  const byKey = new Map<string, string>();
  for (const i of shownItems(items, filter)) for (const t of itemTypes(i)) byKey.set(t.key, t.name);
  // A type that is on keeps its chip when its last item leaves the list, so a
  // filter that is on always shows.
  const allTypes = items.flatMap(itemTypes);
  for (const key of typeKeys) if (!byKey.has(key)) byKey.set(key, allTypes.find((t) => t.key === key)?.name ?? key);
  const types = [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  const typesLabel = typeKeys.length === 0 ? 'all' : typeKeys.length === 1 ? byKey.get(typeKeys[0]) : `${typeKeys.length} chosen`;
  const rows = filterItems(items, filter);
  const itemQuery = filterQuery(filter);

  // The main type, and under it the others, so a row a chip let through says why.
  function typeCell(item: GearItem): ReactNode {
    return (
      <>
        {item.typeName ?? ''}
        {item.otherTypes.length > 0 && <div className="text-xs text-gray-500">also {item.otherTypes.map((t) => t.name).join(', ')}</div>}
      </>
    );
  }

  // One piece of gear's row: today's row, indented under its folded line when
  // it is one of several.
  function itemRow(item: GearItem, indented: boolean): ReactNode {
    const name = (
      <>
        <Link to={`/gear/${item.id}${itemQuery}`} className="text-accent-600 hover:text-accent-700 hover:underline">
          {item.name}
        </Link>
        {kitNames.has(item.id) && <div className="text-xs text-gray-500">in {kitNames.get(item.id)?.join(', ')}</div>}
        {item.isNeeded && item.isMember && (
          <Button variant="ghost" aria-label={`Got it: ${item.name}`} disabled={getting !== null} onClick={() => void gotIt(item.id)}>
            Got it
          </Button>
        )}
      </>
    );
    return (
      <Tr key={item.id}>
        <Td>{indented ? <div className="pl-6">{name}</div> : name}</Td>
        <Td>{typeCell(item)}</Td>
        <Td>{itemText(item, 'brand')}</Td>
        <Td>{(locations && itemLocationPath(locations, item.id)) ?? '—'}</Td>
        <Td numeric>{formatMaybeTypical(itemWeight(item), weightUnit, hasTypicalWeight(item))}</Td>
        <Td>
          <div className="flex flex-wrap items-center gap-2">
            {isConsumable(item) && <Badge tone="accent">consumable</Badge>}
            {itemWeight(item) === null && <Badge tone="warning">no weight</Badge>}
            {!item.isActive && <Badge tone="neutral">archived</Badge>}
            {overdue.has(item.id) && <Badge tone="warning">due</Badge>}
          </div>
        </Td>
      </Tr>
    );
  }

  // The folded line for two or more rows that are the same thing: the name and
  // how many, the kits they are in, a brand or location only when all agree,
  // and the weight of them all.
  function groupRow(group: GearGroup): ReactNode {
    const { items: members } = group;
    const isOpen = open.has(group.key);
    const kits: string[] = [];
    for (const item of members) for (const kit of kitNames.get(item.id) ?? []) if (!kits.includes(kit)) kits.push(kit);
    const shared = (values: string[]) => (values.every((v) => v === values[0]) ? values[0] : 'Varies');
    const weights = members.filter((i) => itemWeight(i) !== null);
    const total = weights.length === 0 ? null : weights.reduce((sum, i) => sum + (itemWeight(i) ?? 0), 0);
    const archived = members.filter((i) => !i.isActive).length;
    return (
      <Tr key={group.key}>
        <Td>
          <Button variant="ghost" aria-expanded={isOpen} onClick={() => toggle(group.key)}>
            <span aria-hidden="true">{isOpen ? '▾ ' : '▸ '}</span>
            {members[0].name} ×{members.length}
          </Button>
          {kits.length > 0 && <div className="text-xs text-gray-500">in {kits.join(', ')}</div>}
        </Td>
        <Td>{typeCell(members[0])}</Td>
        <Td>{shared(members.map((i) => itemText(i, 'brand')))}</Td>
        <Td>{shared(members.map((i) => (locations && itemLocationPath(locations, i.id)) ?? '—'))}</Td>
        <Td numeric>{formatMaybeTypical(total, weightUnit, weights.some((i) => hasTypicalWeight(i)))}</Td>
        <Td>
          <div className="flex flex-wrap items-center gap-2">
            {members.every((i) => isConsumable(i)) && <Badge tone="accent">consumable</Badge>}
            {weights.length < members.length && <Badge tone="warning">no weight</Badge>}
            {archived > 0 && <Badge tone="neutral">{archived === members.length ? 'archived' : `${archived} archived`}</Badge>}
            {members.some((i) => overdue.has(i.id)) && <Badge tone="warning">due</Badge>}
          </div>
        </Td>
      </Tr>
    );
  }

  const addItem = (
    <ButtonLink to="/gear/new" variant="primary">
      Add item
    </ButtonLink>
  );

  return (
    <div className="space-y-4">
      <PageHeader title="My gear" actions={addItem} />
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">Your gear couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && items.length === 0 && (
        <EmptyState
          title="No gear yet."
          description="Start from ready-made kits and tick off what you have, or add one item at a time."
          action={
            <ButtonLink to="/kits/start" variant="secondary">
              Ready-made kits
            </ButtonLink>
          }
        />
      )}
      {state.status === 'ready' && items.length > 0 && (
        <>
          <div className="flex flex-wrap items-end gap-2">
            <div className="w-full sm:w-64">
              <Input label="Search by name" type="search" value={search} onChange={(e) => setFilter({ search: e.target.value })} />
            </div>
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setFilter({ showArchived: e.target.checked })} />
            {(neededCount > 0 || showNeeded) && (
              <Checkbox
                label={`Still need (${neededCount})`}
                checked={showNeeded}
                onChange={(e) => setFilter({ showNeeded: e.target.checked, typeKeys: [] })}
              />
            )}
          </div>
          {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
          <div className="sm:hidden">
            <Button aria-expanded={typesOpen} aria-controls={chipsId} onClick={() => setTypesOpen(!typesOpen)}>
              Type: {typesLabel}
            </Button>
          </div>
          <div id={chipsId} className={`${typesOpen ? 'flex' : 'hidden'} flex-wrap gap-2 sm:flex`}>
            <Chip selected={typeKeys.length === 0} onClick={() => setFilter({ typeKeys: [] })}>
              All
            </Chip>
            {types.map(([key, name]) => (
              <Chip key={key} selected={typeKeys.includes(key)} onClick={() => setFilter({ typeKeys: toggleType(typeKeys, key) })}>
                {name}
              </Chip>
            ))}
          </div>
          {rows.length === 0 ? (
            <NothingShown filter={filter} neededCount={neededCount} />
          ) : (
            <Table>
              <THead>
                <SortTh sorted={sortedBy('name')} onSort={() => sortBy('name')}>
                  Name
                </SortTh>
                <SortTh sorted={sortedBy('type')} onSort={() => sortBy('type')}>
                  Type
                </SortTh>
                <SortTh sorted={sortedBy('brand')} onSort={() => sortBy('brand')}>
                  Brand
                </SortTh>
                <Th>Location</Th>
                <SortTh numeric sorted={sortedBy('weight')} onSort={() => sortBy('weight')}>
                  Weight
                </SortTh>
                <Th />
              </THead>
              <TBody>
                {groupSameName(rows).map((group) =>
                  group.items.length === 1 ? (
                    itemRow(group.items[0], false)
                  ) : (
                    <Fragment key={group.key}>
                      {groupRow(group)}
                      {open.has(group.key) && group.items.map((item) => itemRow(item, true))}
                    </Fragment>
                  ),
                )}
              </TBody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}

// Why the list is empty, and what to do about it.
function NothingShown({ filter, neededCount }: { filter: GearFilter; neededCount: number }) {
  const isUnfiltered = filter.typeKeys.length === 0 && filter.search.trim() === '';
  if (isUnfiltered && filter.showNeeded) {
    return <EmptyState title="Nothing left to get." description="You have everything your kits call for." />;
  }
  if (isUnfiltered && neededCount > 0) {
    return <EmptyState title="You don't have any of it yet." description="Switch on Still need to see what your kits call for." />;
  }
  return <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />;
}
~~~

- [ ] **Step 5: Verify Task 33**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The types check adds gear and a care task named `CHECK types …` to Pat's gear and deletes them. The earlier browser checks are taken from the archived plans on `main`, with the swaps used so far and the ones D177 lists, and delete what they add. The line that runs nineteen of them takes several minutes: give it a time limit of 10 minutes or more, or run it in the background and read its output when it ends.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in supabase/migrations/20261225000100_add_other_types.sql supabase/tests/03000_other_types.test.sql supabase/seed.sql src/lib/vocabulary.ts src/lib/items.ts src/lib/care.ts src/lib/kitStart.ts src/pages/gear/OtherTypes.tsx src/pages/gear/ItemFormPage.tsx src/pages/gear/ItemCare.tsx src/lib/gearFilter.ts src/pages/gear/GearListPage.tsx; do plan_match 33 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "12 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=38, Tests=1107", then "Result: PASS"   (Task 32's 1068 and the 39 in 03000)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/ forge/ docs/ src/auth/ package.json package-lock.json CONTEXT.md; echo "end of list"
# expect: four lines: "M supabase/seed.sql", "A supabase/migrations/20261225000100_add_other_types.sql" and "A supabase/tests/03000_other_types.test.sql" (in any order, a tab after the letter), then "end of list"   (no earlier migration or test, doc or package changes)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(p.proname || ':' || p.prosecdef || ':' || has_function_privilege('authenticated', p.oid, 'execute') || ':' || has_function_privilege('anon', p.oid, 'execute'), ' ' order by p.proname collate \"C\") from pg_proc p where p.pronamespace = 'gear'::regnamespace and p.proname in ('save_item', 'save_item_with_location', 'admin_list_types', 'check_item_event_care_task')" -c "select reloptions::text from pg_class where oid = 'gear.care_due'::regclass"
# expect: two lines: "admin_list_types:true:true:false check_item_event_care_task:false:false:false save_item:false:true:false save_item_with_location:false:true:false", then "{security_invoker=true}"   (who may call them (nobody calls the trigger function), and that the view still reads as the caller)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/types-check.mjs <<'EOF'
// Task 33 check: gear with more than one type (spec 2026-12-25): the form, the filter, the rows, the care form and ready-made kits, in the production build, as Pat, at 1440 and 390 px.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const PAT = '9ea70000-0000-4000-8000-000000000002';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-v', 'ON_ERROR_STOP=1', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const same = (name, got, want) => ok(name, got === want, got === want ? '' : `got ${got}, want ${want}`);
const household = Number(sql(`select default_household_id from forge.profile_setting where profile_id = '${PAT}'`));
// What this run makes: gear put in by SQL is kept by id in a file as it goes (as in D168), and what the pages make has
// a name only this check uses. The end deletes exactly those rows in Pat's household, and so does the next run's start,
// for a run that stopped half way.
const IDS = '/tmp/gf-checks/types-check-ids.json';
const made = { items: [] };
const remember = () => writeFileSync(IDS, JSON.stringify(made));
const drop = (ids) => {
  sql(`delete from gear.care_task where household_id = ${household} and title = 'CHECK types waterproofing'`);
  sql(`delete from forge.item where household_id = ${household} and name in ('CHECK types shelter', 'CHECK types newer')`);
  sql(`delete from forge.type where key = 'check_types_new'`);
  if (ids.items.length > 0) sql(`delete from forge.item where household_id = ${household} and name like 'CHECK types %' and id in (${ids.items.map(Number).join(',')})`);
};
drop(existsSync(IDS) ? JSON.parse(readFileSync(IDS, 'utf8')) : made);
rmSync(IDS, { force: true });
// types: the main one first.
const addItem = (name, types) => {
  const id = Number(sql(`insert into forge.item (household_id, name) values (${household}, '${name}') returning id`));
  made.items.push(id);
  remember();
  types.forEach((key, i) => sql(`insert into forge.item_type (item_id, type_id, is_primary) select ${id}, t.id, ${i === 0} from forge.type t where t.key = '${key}'`));
  return id;
};
const typesOf = (id) => sql(`select string_agg(case when it.is_primary then upper(t.key) else t.key end, ',' order by it.is_primary desc, t.key) from forge.item_type it join forge.type t on t.id = it.type_id where it.item_id = ${id}`);
const lengthOf = (id) => sql(`select coalesce((select v.value_num::text from forge.item_trait v join forge.trait t on t.id = v.trait_id where v.item_id = ${id} and t.key = 'length'), 'none')`);
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
async function signIn(viewport) {
  const page = await (await browser.newContext({ viewport })).newPage();
  await page.goto(`${url}/sign-in`);
  await page.getByLabel('Email').fill('pat@gearforge.test');
  await page.getByLabel('Password').fill('gearforge-pat');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.getByRole('button', { name: 'Sign out' }).waitFor({ timeout: 10000 });
  return page;
}
async function open(page, path, heading) {
  await page.goto(`${url}${path}`);
  await page.getByRole('heading', { level: 1, name: heading, exact: true }).waitFor({ timeout: 10000 });
  await page.waitForLoadState('networkidle');
}
const where = (page) => { const u = new URL(page.url()); return u.pathname + u.search; };
const squash = (text) => (text ?? '').replace(/\s+/g, ' ').trim();
const main = (page) => page.getByLabel('Main type', { exact: true });
const more = (page) => page.getByLabel('Add another type', { exact: true });
const field = (page, name) => page.getByLabel(name, { exact: true });
const mainName = async (page) => squash(await main(page).locator('option:checked').textContent());
const others = async (page) => (await page.getByRole('list', { name: 'Other types' }).getByRole('listitem').allTextContents()).map((t) => t.replace('Remove', '').trim()).join(',');
const chip = (page, name) => page.getByRole('button', { name, exact: true });
const chipsOn = async (page) => (await page.locator('button[aria-pressed="true"]').allTextContents()).join(',');
const names = async (page) => (await page.locator('tbody tr td:first-child a').allTextContents()).join(',');
const row = (page, name) => page.locator('tbody tr').filter({ has: page.getByRole('link', { name, exact: true }) });
const typeCell = (page, name) => row(page, name).locator('td').nth(1).locator('div').allTextContents().then((all) => all.map(squash).join('|'));
const save = async (page, button) => { await page.getByRole('button', { name: button, exact: true }).click(); await page.waitForURL((u) => u.pathname === '/gear', { timeout: 10000 }); };
const fits = (page) => page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth);
try {
  const pat = await signIn({ width: 1440, height: 900 });
  const phone = await signIn({ width: 390, height: 844 });

  // 1. The form.
  await open(pat, '/gear/new', 'Add item');
  ok('other types wait for a main type', (await main(pat).count()) === 1 && (await more(pat).count()) === 0);
  await main(pat).selectOption({ label: 'Other' });
  ok('gear of one type has no list of other types', (await others(pat)) === '' && (await pat.getByText('Other types', { exact: true }).count()) === 0);
  ok('and only its own type\'s fields', (await field(pat, 'Length').count()) === 0);
  ok('its main type isn\'t offered again', !(await more(pat).locator('option').allTextContents()).includes('Other') && (await more(pat).locator('option').allTextContents()).includes('Tarp'));
  await field(pat, 'Name').fill('CHECK types shelter');
  await more(pat).selectOption({ label: 'Tarp' });
  await more(pat).selectOption({ label: 'Food' });
  same('picking a type adds it, by name', await others(pat), 'Food,Tarp');
  ok('adding a type leaves consumable alone', !(await field(pat, 'Consumable').isChecked()));
  const labels = (await pat.locator('form label').allTextContents()).map(squash);
  const at = ['Weight', 'Brand', 'Expires on', 'Length'].map((l) => labels.indexOf(l));
  ok('the fields of all its types show once each, in their usual order', at.every((p, i) => p > 0 && (i === 0 || p > at[i - 1])) && new Set(labels).size === labels.length, labels.join('|'));
  await field(pat, 'Length').fill('abc');
  ok('a length that isn\'t a number holds Save back', await chip(pat, 'Add item').isDisabled());
  await chip(pat, 'Remove type: Tarp').click();
  ok('removing the type that offered it lets go of it', (await field(pat, 'Length').count()) === 0 && !(await chip(pat, 'Add item').isDisabled()) && (await others(pat)) === 'Food');
  await chip(pat, 'Remove type: Food').click();
  await more(pat).selectOption({ label: 'Tarp' });
  await field(pat, 'Length').fill('10');
  await save(pat, 'Add item');
  const shelter = Number(sql(`select id from forge.item where household_id = ${household} and name = 'CHECK types shelter'`));
  const length = lengthOf(shelter);
  ok('both types and the other type\'s field are saved', typesOf(shelter) === 'OTHER,tarp' && Number(length) > 0, `${typesOf(shelter)} ${length}`);
  await open(pat, `/gear/${shelter}`, 'CHECK types shelter');
  ok('and are there on opening it again', (await mainName(pat)) === 'Other' && (await others(pat)) === 'Tarp' && (await field(pat, 'Length').inputValue()) === '10');
  await main(pat).selectOption({ label: 'Tarp' });
  ok('choosing the other type as the main one swaps them', (await mainName(pat)) === 'Tarp' && (await others(pat)) === 'Other' && (await field(pat, 'Length').inputValue()) === '10');
  await save(pat, 'Save');
  ok('and no value is lost', typesOf(shelter) === 'TARP,other' && lengthOf(shelter) === length, `${typesOf(shelter)} ${lengthOf(shelter)}`);
  await open(pat, `/gear/${shelter}`, 'CHECK types shelter');
  await main(pat).selectOption({ label: 'Food' });
  same('any other choice replaces the main type', `${await mainName(pat)}|${await others(pat)}`, 'Food|Other');
  await main(pat).selectOption({ label: 'Other' });
  await save(pat, 'Save');
  ok('the types left off are gone, with the field only they offered', typesOf(shelter) === 'OTHER,food' && lengthOf(shelter) === 'none', `${typesOf(shelter)} ${lengthOf(shelter)}`);

  // A type an admin adds while this tab is open: the tab has the old list of types.
  await open(pat, '/gear/new', 'Add item');
  sql(`insert into forge.type (key, name) values ('check_types_new', 'CHECK types new')`);
  const newer = addItem('CHECK types newer', ['tent', 'check_types_new']);
  await pat.getByRole('link', { name: 'Back to gear' }).click();
  await pat.getByRole('link', { name: 'CHECK types newer', exact: true }).click();
  await main(pat).waitFor({ timeout: 10000 });
  same('a type added since the tab was opened is on the form', await others(pat), 'CHECK types new');
  await save(pat, 'Save');
  same('and saving keeps it', typesOf(newer), 'TENT,check_types_new');

  // The library fills in the main type.
  await open(pat, '/gear/new', 'Add item');
  await main(pat).selectOption({ label: 'Other' });
  await more(pat).selectOption({ label: 'Tarp' });
  await more(pat).selectOption({ label: 'Tent' });
  await pat.getByRole('searchbox').fill('tarp');
  await pat.getByRole('button', { name: /^Tarp, 10 x 10 ft/ }).click();
  same('a library item sets the main type, with no swap', `${await mainName(pat)}|${await others(pat)}`, 'Tarp|Tent');
  await chip(pat, 'Remove type: Tent').click();
  await more(pat).selectOption({ label: 'Tent' });
  const fromLibrary = pat.getByText('From the library:');
  ok('changing the other types keeps the library item', (await fromLibrary.count()) === 1);
  await main(pat).selectOption({ label: 'Tent' });
  ok('and a swap lets go of it', (await fromLibrary.count()) === 0 && (await others(pat)) === 'Tarp');

  // 2. The filter and the rows. Pat's own tent and tarp are in the sample data.
  addItem('CHECK types both', ['tent', 'tarp', 'headlamp']);
  addItem('CHECK types plain', ['tent']);
  addItem('CHECK types twin', ['tent']);
  addItem('CHECK types twin', ['tent', 'tarp']);
  addItem('CHECK types pair', ['tent', 'tarp', 'food']);
  addItem('CHECK types pair', ['tent', 'food', 'tarp']);
  await open(pat, '/gear?type=tent&q=CHECK%20types%20p', 'My gear');
  ok('a link with one type still works', (await chipsOn(pat)) === 'Tent' && (await names(pat)) === 'CHECK types plain', `${await chipsOn(pat)}: ${await names(pat)}`);
  await open(pat, '/gear', 'My gear');
  ok('All is on when no type is', (await chipsOn(pat)) === 'All');
  await chip(pat, 'Tarp').click();
  await chip(pat, 'Headlamp').click();
  await pat.waitForURL('**/gear?type=headlamp&type=tarp', { timeout: 10000 }).catch(() => {});
  ok('two chips can be on, and both are in the address', (await chipsOn(pat)) === 'Headlamp,Tarp' && where(pat) === '/gear?type=headlamp&type=tarp', `${await chipsOn(pat)} ${where(pat)}`);
  while ((await pat.locator('tbody button[aria-expanded="false"]').count()) > 0) await pat.locator('tbody button[aria-expanded="false"]').first().click();
  same('the list is the gear of either type, each once', await names(pat), 'CHECK types both,CHECK types pair,CHECK types pair,CHECK types twin,Headlamp,Tarp');
  same('a row says what else it is, by name', await typeCell(pat, 'CHECK types both'), 'also Headlamp, Tarp');
  same('a row of one type says nothing more', await typeCell(pat, 'Tarp'), '');
  await pat.reload();
  await pat.getByRole('link', { name: 'CHECK types both', exact: true }).waitFor({ timeout: 10000 });
  ok('a reload keeps the filter', (await chipsOn(pat)) === 'Headlamp,Tarp');
  await pat.getByRole('link', { name: 'CHECK types both', exact: true }).click();
  await pat.getByRole('heading', { level: 1, name: 'CHECK types both', exact: true }).waitFor({ timeout: 10000 });
  const paged = squash(await pat.getByRole('main').textContent()).match(/1 of (\d+)/)?.[1];
  await pat.getByRole('link', { name: /Next/ }).click();
  await pat.getByRole('heading', { level: 1, name: 'CHECK types pair', exact: true }).waitFor({ timeout: 10000 });
  await pat.getByRole('link', { name: /Previous/ }).click();
  await pat.getByRole('heading', { level: 1, name: 'CHECK types both', exact: true }).waitFor({ timeout: 10000 });
  await pat.getByRole('link', { name: 'Back to gear' }).click();
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  ok('Previous, Next and the way back keep to it', paged === '6' && where(pat) === '/gear?type=headlamp&type=tarp', `${paged} ${where(pat)}`);
  await chip(pat, 'Tarp').click();
  await chip(pat, 'Headlamp').click();
  ok('switching both off shows everything', (await chipsOn(pat)) === 'All' && (await pat.locator('tbody tr').count()) > 27);
  const lines = (await pat.locator('tbody button[aria-expanded]').allTextContents()).map(squash).filter((t) => t.includes('CHECK types'));
  ok('the same name folds only when every type matches', lines.length === 1 && lines[0].endsWith('CHECK types pair ×2') && (await pat.getByRole('link', { name: 'CHECK types twin', exact: true }).count()) === 2, lines.join('|'));
  same('and the folded line says the types too', (await pat.locator('tbody tr').filter({ hasText: 'CHECK types pair ×2' }).locator('td').nth(1).locator('div').allTextContents()).map(squash).join('|'), 'also Food, Tarp');

  const needed = addItem('CHECK types needed', ['stove', 'food']);
  sql(`insert into gear.item_need (item_id) values (${needed})`);
  await open(pat, '/gear?type=tarp&type=tent', 'My gear');
  await pat.getByRole('checkbox', { name: /^Still need/ }).check();
  await pat.waitForURL('**/gear?need=1', { timeout: 10000 }).catch(() => {});
  ok('Still need clears the types', where(pat) === '/gear?need=1' && (await chipsOn(pat)) === 'All' && (await names(pat)).includes('CHECK types needed'), `${where(pat)} ${await chipsOn(pat)}`);

  // 3. On a phone.
  await open(phone, '/gear', 'My gear');
  const button = phone.getByRole('button', { name: /^Type: / });
  ok('on a phone the chips wait behind a button', squash(await button.textContent()) === 'Type: all' && (await button.getAttribute('aria-expanded')) === 'false' && !(await chip(phone, 'Tarp').isVisible()));
  await button.click();
  await chip(phone, 'Tarp').click();
  same('one type on is named', squash(await button.textContent()), 'Type: Tarp');
  await chip(phone, 'Headlamp').click();
  ok('two are counted, and the chips stay open', squash(await button.textContent()) === 'Type: 2 chosen' && (await chip(phone, 'Tarp').isVisible()) && (await button.getAttribute('aria-expanded')) === 'true');
  ok('nothing scrolls the page sideways', await fits(phone));
  await button.click();
  ok('the button closes them, and the filter stays', !(await chip(phone, 'Tarp').isVisible()) && where(phone) === '/gear?type=headlamp&type=tarp', where(phone));
  ok('from a tablet up there is no button', !(await pat.getByRole('button', { name: /^Type: / }).isVisible()));

  // 4. Care.
  const jacket = addItem('CHECK types jacket', ['clothing', 'rain_gear']);
  const shell = addItem('CHECK types shell', ['rain_gear']);
  await open(pat, `/gear/${jacket}`, 'CHECK types jacket');
  const forWhom = pat.getByLabel('For', { exact: true });
  const choices = async () => (await forWhom.locator('option').allTextContents()).map(squash).join('|');
  const three = 'Only this item|Every Clothing item|Every Rain gear item';
  same('a care task can be for this item or for either type, the main one first', await choices(), three);
  await more(pat).selectOption({ label: 'Tent' });
  same('a type not saved yet isn\'t among them', await choices(), three);
  await save(pat, 'Save');
  await open(pat, `/gear/${jacket}`, 'CHECK types jacket');
  same('once it is saved, it is', await choices(), `${three}|Every Tent item`);
  await field(pat, 'Task').fill('CHECK types waterproofing');
  await forWhom.selectOption({ label: 'Every Rain gear item' });
  await pat.getByRole('button', { name: 'Add care task' }).click();
  const task = pat.getByRole('listitem', { name: 'CHECK types waterproofing' });
  await task.waitFor({ timeout: 10000 });
  ok('its badge names the task\'s type, not the main one', (await task.getByText('all Rain gear', { exact: true }).count()) === 1);
  await pat.getByRole('button', { name: 'Delete care task: CHECK types waterproofing' }).click();
  ok('and so does the warning when deleting it', squash(await pat.getByRole('alertdialog').textContent()).includes('It is removed from every Rain gear item.'));
  await pat.getByRole('alertdialog').getByRole('button', { name: 'Cancel' }).click();
  await open(pat, `/gear/${shell}`, 'CHECK types shell');
  ok('it is on other gear of that type', (await task.count()) === 1 && (await task.getByText('all Rain gear', { exact: true }).count()) === 1);
  ok('gear of one type keeps its checkbox', (await pat.getByLabel('For every Rain gear item').count()) === 1 && (await forWhom.count()) === 0);
  await open(pat, `/gear/${jacket}`, 'CHECK types jacket');
  await chip(pat, 'Remove type: Rain gear').click();
  same('a type taken off and not saved is still among the choices', await choices(), `${three}|Every Tent item`);
  await open(phone, `/gear/${jacket}`, 'CHECK types jacket');
  await more(phone).selectOption({ label: 'Tarp' });
  await main(phone).selectOption({ label: 'Tarp' });
  await chip(phone, 'Remove type: Rain gear').click();
  same('on a phone a type is added, swapped and removed the same way', `${await mainName(phone)}|${await others(phone)}`, 'Tarp|Clothing,Tent');
  ok('and the item\'s page fits', await fits(phone));
  await save(phone, 'Save');
  same('and it saves', typesOf(jacket), 'TARP,clothing,tent');

  // 5. Ready-made kits: a canoe trip calls for a tarp.
  await open(pat, '/kits/start', 'Ready-made kits');
  await pat.getByLabel('Canoe trip kit', { exact: true }).check();
  await pat.getByRole('button', { name: 'Next: check off your gear' }).click();
  await pat.getByRole('button', { name: 'Use something I have: Tarp, 10 x 10 ft' }).first().click();
  const offered = (await pat.getByLabel('Use for Tarp, 10 x 10 ft').first().locator('option').allTextContents()).map(squash);
  ok('a ready-made kit offers gear through its other type, and no gear of other types', offered.includes('Tarp') && offered.includes('CHECK types both') && !offered.includes('CHECK types plain'), offered.join('|'));
} catch (err) {
  ok('the check ran to the end', false, String(err?.message ?? err).split('\n').slice(0, 3).join(' '));
} finally {
  await browser.close();
  server.close();
  drop(made);
  rmSync(IDS, { force: true });
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 300 node /tmp/gf-checks/types-check.mjs; echo "types check exit $?"
# expect: 50 PASS lines and no FAIL line, then "types check exit 0"   (as Pat; it deletes what it adds)
cat > /tmp/gf-checks/v113.sed <<'EOF'
s/getByLabel('Type')/getByLabel('Main type')/g
s/field(pat, 'Type')/field(pat, 'Main type')/g
s/phone\.getByLabel('Type', { exact: true })\./phone.getByLabel('Main type', { exact: true })./g
s/'Type|Name|Location|Weight'/'Main type|Add another type|Name|Location|Weight'/
s/\(form label')\.allTextContents())\.slice(0, \)4)/\15)/
s/const type = phone\.getByLabel('Type', { exact: true });/const type = phone.getByRole('button', { name: \/^Type: \/ });/
s/await type\.selectOption({ index: 1 });/await type.click(); await phone.locator('button[aria-pressed]').nth(1).click();/
s/type\.locator('option:checked')\.textContent()/type.textContent()/g
s/gpsType !== 'All types'/gpsType !== 'Type: all'/
s/const options = await type\.locator('option')\.allTextContents();/await type.click(); const options = await phone.locator('button[aria-pressed]').allTextContents();/
s/options\[0\] === 'All types'/options[0] === 'All'/
s/await type\.selectOption({ label: 'Tent' });/await phone.getByRole('button', { name: 'Tent', exact: true }).click();/
s/wide\.getByLabel('Type', { exact: true })/wide.getByRole('button', { name: \/^Type: \/ })/
s/await type\.selectOption({ label: 'All types' });/await phone.getByRole('button', { name: 'All', exact: true }).click();/
s/const stays = await type\.inputValue();/const stays = (await type.textContent()).replace('Type: ', ''); await type.click();/
EOF
wc -l < /tmp/gf-checks/v113.sed
# expect: 15   (D177's swaps for the earlier checks below)
MB="$(git merge-base main HEAD)"; for x in task-v1.11.md:group-rules-check task-v1.11.md:group-check task-v1.12.md:lines-check; do n="${x#*:}"; git show "$MB:ralphloop/archive/${x%%:*}" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/householdId: 1, source: null/householdId: 1, otherTypes: [], source: null/' > "/tmp/gf-checks/$n.mjs"; timeout 300 node --experimental-strip-types --no-warnings "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done
# expect: three lines: "group-rules-check exit 0 8 0", "group-check exit 0 20 0", "lines-check exit 0 23 0"   (Task 31's and Task 32's checks, from the archived plans)
timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'" && mkdir -p /tmp/gf-checks && for n in gear-check kit-check trip-check setup-check paging-check sort-check locations-check details-check events-check care-check logbook-check photos-check look-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.10.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/div\.bg-gray-50\.border-y/div.bg-gray-100.border-y-2/g' -e 's/\(getByText(.Nothing logged yet\..)\)\.count()) === 1/\1.waitFor({ timeout: 10000 }).then(() => 1, () => 0)) === 1/g' -e 's/GearForge is invite-only during the beta\./Gear is invite-only during the beta./' -e 's/Welcome to GearForge/Welcome to Gear/g' -e 's/Your access to GearForge is paused/Your access to Gear is paused/' -e "s/tbody tr td:first-child')\.allTextContents/tbody tr td:first-child a').allTextContents/g" -e "s/dueRows\.first()\.locator('td')\.first()/dueRows.first().locator('td a').first()/" -e "s/\(one\|again\|three\)\.waitForURL('\*\*\/gear'/\1.waitForURL('**\/kits\/start'/" -e "s/path(\(one\|again\|three\)) === '\/gear'/path(\1) === '\/kits\/start'/" -e "s#const hrefs = await pat\.locator('tbody tr td:first-child a')#await pat.getByRole('button', { name: 'CHECK twin ×2' }).click(); &#" -e "s#Object\.assign(shown, await page\.getByRole('row')\.evaluateAll((all) => Object\.fromEntries(all\.slice(1)\.map(#while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); Object.assign(shown, await page.getByRole('row').evaluateAll((all) => Object.fromEntries(all.slice(1).filter((r) => r.querySelector('a')).map(#" -e "s#(await page\.getByRole('row')\.count()) === promised + 1#(await (async () => { while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); return page.locator('tbody tr td:first-child a').count(); })()) === promised#" -e 's/offset=1000/id=lt\\./g' -f /tmp/gf-checks/v113.sed > "/tmp/gf-checks/$n.mjs"; done; for n in gear-check kit-check trip-check setup-check paging-check sort-check locations-check details-check events-check care-check logbook-check photos-check look-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do timeout 400 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done; timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'"
# expect: twenty-one lines: "gear-check exit 0 12 0", "kit-check exit 0 12 0", "trip-check exit 0 18 0", "setup-check exit 0 20 0", "paging-check exit 0 16 0", "sort-check exit 0 20 0", "locations-check exit 0 28 0", "details-check exit 1 27 1", "FAIL the standard fields come first, under no heading, then the groups in order", "events-check exit 0 17 0", "care-check exit 1 25 1", "FAIL an item with no care tasks says so, and Care comes before History", "logbook-check exit 0 24 0", "photos-check exit 0 30 0", "look-check exit 0 29 0", "phone-check exit 0 11 0", "needs-check exit 0 32 0", "start-check exit 0 52 0", "robin-check exit 0 18 0", "library-admin-check exit 0 43 0", "setup-again-check exit 0 20 0"   (exit code, PASS count, FAIL count, and the one expected failure each of the details and care checks, as on main; the paging, start and robin checks pass only with D165's swaps, the logbook check only with D170's, and those that use the gear form or the phone's type choices only with D177's)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from gear.care_task) || ',' || (select count(*) from gear.item_event) || ',' || (select count(*) from forge.item where name like '%CHECK %') || ',' || (select count(*) from gear.item_photo) || ',' || (select count(*) from storage.objects where bucket_id = 'item-photos') || ',' || (select count(*) from gear.invite where note like 'CHECK %') || ',' || (select count(*) from auth.users where email like 'check-invite-%') || ',' || (select count(*) from forge.item where lower(name) like 'check %') || ',' || (select count(*) from forge.collection where name like 'CHECK %')"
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
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e supabase/migrations/20261225000100_add_other_types.sql -e supabase/tests/03000_other_types.test.sql -e supabase/seed.sql -e src/lib/vocabulary.ts -e src/lib/items.ts -e src/lib/care.ts -e src/lib/kitStart.ts -e src/pages/gear/OtherTypes.tsx -e src/pages/gear/ItemFormPage.tsx -e src/pages/gear/ItemCare.tsx -e src/lib/gearFilter.ts -e src/pages/gear/GearListPage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [ ] **Step 6: Commit Task 33**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src supabase ralphloop/task.md
git commit -m "Task 33: Gear with more than one type"
```

**QC (for Shawn, in the browser):**
- As Robin, My gear: switch on the Clothing and Rain gear chips together. The Rain jacket shows once, with "also Clothing" under its type.
- Open the Rain jacket: a main type, its other types with Remove, and "Add another type". Add Tent, and Length appears; remove it, and Length goes.
- Choose Clothing as the main type: the two swap. Cancel, or save it.
- On its Care card, "For" lists only this item, then each of its types.
- On a phone (or a 390 px window), My gear has a "Type: all" button that opens the chips.

---

## Self-Review Notes (v1.13)

**How the code was checked.** The twelve files were written and run in a scratch copy of `main` (`1402534`) on a throwaway database, and Task 33 was generated from those files. Then the committed plan was replayed there as the loop runs it: Steps 1 to 4 by their own copy commands, each step committed, and Step 5 run twice on one database.

**Break-tests: the database.** 14 changes to the migration, each applied, `03000` seen to fail, and the change undone: the main key left out of the set; an unknown and a null type let through; only the main type offering traits; any trait accepted; every type marked main; the app's function dropping the other types; logging, and due dates, needing the main type; due dates in any household; the admin counting main types only; a suspended person, and someone never set up, let through; and `anon` allowed to call it, which `01000` tests 6 and 8 catch.

**Break-tests: the pages.** 28 changes, each built, the types check seen to fail, and the change undone. Form: no swap; the old main type always kept; a library choice that swaps; the library item kept after a swap; a hidden field holding Save back; the main type's fields only; fields out of order; other types not saved, on a new item and on a change; the main type offered again; a type added since the tab was opened not loaded. My gear: Still need keeping the types; other types out of order; a filter by main type only, or needing every type; one chip at a time; one type in the address; folding whatever the other types are; the row hiding them; chips always open on a phone; the button always saying all. Care: the badge naming the main type; a task always for the main type; **For** on gear of one type; **For** listing types added, or dropping types removed, without saving; only the main type's tasks loaded. Kits: only the main type offered.

**Two rules are guarded twice.** A hidden field can't hold Save back because its mark is cleared and because only shown fields count; the break removed both. `anon` has no grant on the save functions, and the set-up check would refuse it anyway.

**The earlier checks.** All 22 give the results they gave after Task 32, with the swaps D177 lists.

**Reviews.** Codex adversary round 1: no findings. Opus round 2 (Tier L): one High, a wrong expected result in Step 5 that would have stopped the loop on correct code, and two Low; all fixed, and the plan replayed again.

**Task boundaries.** One task: the pages need the migration's new argument, and nothing else uses either (D175). A migration that replaces functions and a view is a kind of change this loop has built before, so there is no new ratify proof run.

**Order check.** The migration comes before the test, seed and pages that need it. The generated types gain the new argument in the gate after Step 1, before Step 3 uses it. Step 3's seven files need each other to build; Step 4's two use `itemTypes` from Step 3.

## Out of Scope (v1.13)

As the spec lists: several types on a library item, an "all of these types" filter, saved filters, several types in the Admin library's filter, people making their own types, changes to a type's fields, the two other database messages that say "GearForge", and any push to a hosted database.
