# GearForge Implementation Plan (v1.12)
Tier: M — one task over nine front-end files (list and table columns, the logbook export, what a shared item offers); no migration, RLS, grant, auth, Edge Function or loop change.

> For the loop: `doloop.sh` makes one worker call per unchecked step, in order, inside Task N's own worktree, and opens one PR per task after the gate has passed after every ticked step and ratify has written `RATIFIED: Task N`. The gate is `supabase db reset` and `supabase test db`, the dev seed, `supabase gen types` into `src/lib/database.types.ts`, then `ralphloop/app-check.sh` (lint, typecheck, `vite build`, and a headless Chromium crawl of the build that fails on any console error).
> **v1.12, the thirteenth iteration (Task 32):** Tasks 1 to 31 are done and merged. Their plans and logs are archived, byte for byte, in `ralphloop/archive/` (`task-v1.10.md` for Tasks 1 to 30, `task-v1.11.md` for Task 31). Global Constraints and Review Focus 1 to 31 below are carried over unchanged, so a "Task N" (N up to 31), a step, or a decision they cite means those files and their decisions files. When this plan merges, the only open boxes are the 5 in Task 32, so the loop starts at Task 32 Step 1. `doloop.sh` runs it on its own; `chain.sh` isn't used. Decisions: `docs/superpowers/reviews/2026-12-25-architect-decisions.md` (D169 on).
> Spec: `docs/superpowers/specs/2026-12-24-gearforge-v1.12-layout-and-fixes-design.md` (binding); the earlier specs are listed in `ralphloop/archive/task-v1.10.md`. `docs/superpowers/Design.md` already describes the result: the plan's PR updated it, and the task doesn't touch it.

**Goal (v1.12):** Quantities and weights line up on kits, trips and My gear, and Log it is within reach on a phone. The logbook CSV can't repeat or lose an entry, and a person isn't offered actions on another household's gear that the database refuses.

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

## Task 32: Columns that line up, a whole CSV, and no buttons that can't work

Three small repairs, front-end only (spec 2026-12-24): no migration, test file, seed or stored data change.

**Files:** Replace `src/components/ui/ListRow.tsx`, `src/components/ui/Table.tsx`, `src/pages/gear/LogCareForm.tsx`, `src/pages/maintenance/MaintenancePage.tsx`, `src/lib/logbook.ts`, `src/lib/items.ts`, `src/pages/gear/ItemFormPage.tsx`, `src/pages/gear/GearListPage.tsx`, `src/pages/trips/TripDetailPage.tsx`.

**Interfaces:** Consumes: `gear.logbook_entries(p_query)` with its exact count (`src/lib/logbook.ts`, Task 19); `forge.household_member` (`household_id`, `profile_id`) under ForgeDB's policy "members read their household's members"; `allRows` (`src/lib/paged.ts`); `groupSameName` (`src/lib/gearFilter.ts`, Task 31); `LogCareForm`, `ItemCare`, `ItemPhotos`, `ItemHistory`. Produces: `GearItem.isMember: boolean` (`src/lib/items.ts`); `loadAllEntries(filter: LogbookFilter): Promise<LogbookEntry[]>` keeps its signature, and `countLogbook` is gone (only the export used it). Nothing later uses them.

- [x] **Step 1: Line up the number columns and bring Log it within reach**

`ListRow` puts the badges before the quantity and keeps a place for the action; `Table` keeps numbers on one line and puts a number heading's arrow before its label; Maintenance shows Log it under the gear's name, and the form's Note field keeps a usable width.

Create `src/components/ui/ListRow.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

type ListRowProps = {
  checkbox?: ReactNode;
  name: string;
  quantity: number;
  weight: string;
  badges?: ReactNode;
  action?: ReactNode;
};

// One item on a kit or trip (Design.md: List row). From sm, a single line:
// the badges come before the quantity and the action has a place of its own
// even when it is empty, so the numbers line up from row to row. Below sm, at least 44px tall for a thumb; the name wraps rather than being
// cut short, and the badges take their own line under it.
export default function ListRow({ checkbox, name, quantity, weight, badges, action }: ListRowProps) {
  return (
    <div className="flex min-h-11 flex-wrap items-center gap-x-3 gap-y-1 px-4 py-1.5 text-sm hover:bg-gray-50 sm:min-h-0 sm:flex-nowrap">
      {checkbox}
      <span className="min-w-0 flex-1 break-words text-gray-900 sm:truncate">{name}</span>
      {badges && (
        <span className={`order-last flex w-full flex-wrap gap-2 empty:hidden sm:order-none sm:w-auto ${checkbox ? 'pl-8 sm:pl-0' : ''}`}>
          {badges}
        </span>
      )}
      <span className="w-10 shrink-0 text-right tabular-nums">{quantity}</span>
      <span className="w-24 shrink-0 whitespace-nowrap text-right tabular-nums">{weight}</span>
      <span className="flex w-8 shrink-0 justify-end empty:hidden sm:empty:flex">{action}</span>
    </div>
  );
}
~~~

Create `src/components/ui/Table.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

// Design.md: Table. A card holds the table, which scrolls sideways inside it
// at phone width; the page never does.
export function Table({ children }: { children: ReactNode }) {
  return (
    <div className="bg-card border-3 border-gray-900 rounded-xl shadow-block overflow-hidden">
      <div className="overflow-x-auto">
        <table className="w-full text-sm">{children}</table>
      </div>
    </div>
  );
}

export function THead({ children }: { children: ReactNode }) {
  return (
    <thead className="bg-gray-900 text-cream text-xs font-extrabold uppercase tracking-wider">
      <tr>{children}</tr>
    </thead>
  );
}

export function TBody({ children }: { children: ReactNode }) {
  return <tbody className="divide-y divide-dashed divide-gray-300">{children}</tbody>;
}

export function Tr({ children }: { children: ReactNode }) {
  return <tr className="hover:bg-gray-50">{children}</tr>;
}

export function Th({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <th className={numeric ? 'px-4 py-2.5 text-right whitespace-nowrap' : 'px-4 py-2.5 text-left'}>{children}</th>;
}

// How a column sorts the table now; null when another column does.
export type SortDirection = 'ascending' | 'descending';

// A header that sorts the table by its column (Design.md: Table, sortable
// headers): the label is a button, and the sorted column shows ▲ or ▼ and
// carries aria-sort. On a number column the arrow shows before the label, so
// the label ends where the numbers do. The page decides what a click does. The header is ink,
// so its focus ring is cream.
export function SortTh({
  children,
  numeric = false,
  sorted,
  onSort,
}: {
  children: ReactNode;
  numeric?: boolean;
  sorted: SortDirection | null;
  onSort: () => void;
}) {
  return (
    <th aria-sort={sorted ?? undefined} className={numeric ? 'px-4 py-2.5 text-right whitespace-nowrap' : 'px-4 py-2.5 text-left'}>
      <button
        type="button"
        onClick={onSort}
        className={`inline-flex items-center gap-1 uppercase tracking-wider hover:text-gray-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-cream focus-visible:ring-offset-2 focus-visible:ring-offset-gray-900 ${numeric ? 'flex-row-reverse' : ''}`}
      >
        {children}
        <span aria-hidden="true" className={sorted === null ? 'invisible' : 'text-cream'}>
          {sorted === 'descending' ? '▼' : '▲'}
        </span>
      </button>
    </th>
  );
}

export function Td({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <td className={numeric ? 'px-4 py-2 text-right whitespace-nowrap tabular-nums' : 'px-4 py-2 text-left'}>{children}</td>;
}
~~~

Create `src/pages/gear/LogCareForm.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import Button from '../../components/ui/Button.tsx';
import Input from '../../components/ui/Input.tsx';
import { todayLocal } from '../../lib/dates.ts';

type LogCareFormProps = {
  title: string; // the care task's title, which names the form
  busy: boolean;
  onLog: (occurredOn: string, notes: string) => void;
  onCancel: () => void;
};

// "Log it" on a care task (spec 2026-11-30, section 5): when it was done
// (today unless changed) and an optional note. The item page and the
// Maintenance page both use it (Design.md: Care tasks).
export default function LogCareForm({ title, busy, onLog, onCancel }: LogCareFormProps) {
  const [occurredOn, setOccurredOn] = useState(todayLocal);
  const [notes, setNotes] = useState('');
  return (
    <form
      className="mt-1 flex max-w-md flex-wrap items-end gap-2"
      aria-label={`Log ${title}`}
      onSubmit={(e) => {
        e.preventDefault();
        onLog(occurredOn, notes);
      }}
    >
      <div className="w-40">
        <Input label="Done on" type="date" required value={occurredOn} onChange={(e) => setOccurredOn(e.target.value)} />
      </div>
      <div className="min-w-36 flex-1">
        <Input label="Note" maxLength={4000} value={notes} onChange={(e) => setNotes(e.target.value)} />
      </div>
      <Button type="submit" variant="primary" disabled={busy || occurredOn === ''}>
        Log
      </Button>
      <Button variant="ghost" onClick={onCancel}>
        Cancel
      </Button>
    </form>
  );
}
~~~

Create `src/pages/maintenance/MaintenancePage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { Link } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { isOverdue, loadDue, logCareDone, type CareDue } from '../../lib/care.ts';
import { formatDate, todayLocal } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';
import LogCareForm from '../gear/LogCareForm.tsx';

// The Maintenance page (spec 2026-11-30, section 5): what is overdue, then
// what comes due in the next 30 days, across all of the person's gear, each
// with Log it under its name, where a phone shows it without scrolling.
const key = (d: CareDue) => `${d.careTaskId}-${d.itemId}`;

export default function MaintenancePage() {
  const { state, reload } = useLoad(loadDue);
  const [logging, setLogging] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function log(due: CareDue, occurredOn: string, notes: string) {
    setBusy(true);
    setError(null);
    try {
      await logCareDone(due, due.itemId, occurredOn, notes);
      setLogging(null);
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">What's due couldn't be loaded: {state.error}</Alert>;
  const today = todayLocal();
  const overdue = state.data.filter((d) => isOverdue(d, today));
  const soon = state.data.filter((d) => !isOverdue(d, today));

  function section(title: string, rows: CareDue[]) {
    if (rows.length === 0) return null;
    const id = `maintenance-${title.toLowerCase().replace(/[^a-z]+/g, '-')}`;
    return (
      <section aria-labelledby={id} className="space-y-2">
        <h2 id={id} className="font-display text-xl text-gray-900">
          {title}
        </h2>
        <Table>
          <THead>
            <Th>Gear</Th>
            <Th>Care task</Th>
            <Th>Due</Th>
            <Th>Last done</Th>
          </THead>
          <TBody>
            {rows.map((d) => (
              <Tr key={key(d)}>
                <Td>
                  <Link to={`/gear/${d.itemId}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                    {d.itemName}
                  </Link>
                  {logging === key(d) ? (
                    <div className="w-72 sm:w-md">
                      <LogCareForm title={d.title} busy={busy} onCancel={() => setLogging(null)} onLog={(on, notes) => void log(d, on, notes)} />
                    </div>
                  ) : (
                    <div>
                      <Button variant="ghost" aria-label={`Log it: ${d.title}, ${d.itemName}`} disabled={busy} onClick={() => setLogging(key(d))}>
                        Log it
                      </Button>
                    </div>
                  )}
                </Td>
                <Td>{d.title}</Td>
                <Td>
                  <span className={isOverdue(d, today) ? 'text-warning-700 font-medium tabular-nums' : 'tabular-nums'}>
                    {d.nextDueOn ? formatDate(d.nextDueOn) : '—'}
                  </span>
                </Td>
                <Td>{d.lastDoneOn ? formatDate(d.lastDoneOn) : 'Not done yet'}</Td>
              </Tr>
            ))}
          </TBody>
        </Table>
      </section>
    );
  }

  return (
    <div className="space-y-4">
      <PageHeader title="Maintenance" />
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {state.data.length === 0 ? (
        <EmptyState title="Nothing is due." description="Care tasks with an interval show here when they come due." />
      ) : (
        <>
          {section('Overdue', overdue)}
          {section('Due in the next 30 days', soon)}
        </>
      )}
    </div>
  );
}
~~~

- [ ] **Step 2: Read the logbook export by id**

Only `loadAllEntries` and `entriesQuery` change, and `countLogbook` goes; the page's own list and the CSV format stay as they are.

Create `src/lib/logbook.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { EVENT_KINDS, KIND_LABELS, type EventKind } from './events.ts';
import { supabase } from './supabase.ts';

// The logbook (spec 2026-12-12): every event on the household's gear, newest
// first. Every read goes through gear.logbook_entries (a literal search); the
// kind filter is applied to its result by entriesQuery, so the count, the
// pages and the export can't disagree.
export type LogbookFilter = { kind: EventKind | null; query: string };

export type LogbookEntry = {
  id: number;
  itemId: number;
  itemName: string;
  itemIsActive: boolean;
  typeName: string | null;
  kind: EventKind;
  occurredOn: string; // 'YYYY-MM-DD'
  title: string;
  notes: string | null;
  cost: number | null;
  performedBy: string | null;
};

// The page shows the newest 100, then 100 more at a time; the export reads
// 1,000 at a time (spec section 5).
export const LOGBOOK_PAGE_SIZE = 100;
export const EXPORT_BATCH_SIZE = 1000;

export const EXPORT_STOPPED = 'The export stopped early. Try again.';

const COLUMNS = 'id, item_id, item_name, item_is_active, type_name, kind, occurred_on, title, notes, cost, performed_by';

// The filter lives in the address: ?kind=repair&q=zip.
export function readLogbookFilter(params: URLSearchParams): LogbookFilter {
  const kind = params.get('kind');
  return { kind: EVENT_KINDS.find((k) => k === kind) ?? null, query: params.get('q') ?? '' };
}

export function logbookParams(filter: LogbookFilter): URLSearchParams {
  const params = new URLSearchParams();
  if (filter.kind !== null) params.set('kind', filter.kind);
  if (filter.query !== '') params.set('q', filter.query);
  return params;
}

function entriesQuery(filter: LogbookFilter) {
  const query = supabase
    .schema('gear')
    .rpc('logbook_entries', { p_query: filter.query }, { count: 'exact' })
    .select(COLUMNS);
  return filter.kind === null ? query : query.eq('kind', filter.kind);
}

type Row = {
  id: number | null;
  item_id: number | null;
  item_name: string | null;
  item_is_active: boolean | null;
  type_name: string | null;
  kind: string | null;
  occurred_on: string | null;
  title: string | null;
  notes: string | null;
  cost: number | null;
  performed_by: string | null;
};

function toEntry(r: Row): LogbookEntry {
  return {
    id: r.id ?? 0,
    itemId: r.item_id ?? 0,
    itemName: r.item_name ?? '',
    itemIsActive: r.item_is_active ?? true,
    typeName: r.type_name,
    kind: (r.kind ?? 'note') as EventKind,
    occurredOn: r.occurred_on ?? '',
    title: r.title ?? '',
    notes: r.notes,
    cost: r.cost,
    performedBy: r.performed_by,
  };
}

// One range of entries in the logbook's order (the date, newest first, then
// the newest entry), with the exact count of every entry matching the filter.
async function loadRange(filter: LogbookFilter, from: number, size: number): Promise<{ entries: LogbookEntry[]; total: number }> {
  const { data, error, count } = await entriesQuery(filter)
    .order('occurred_on', { ascending: false })
    .order('id', { ascending: false })
    .range(from, from + size - 1);
  failOn(error);
  return { entries: ((data ?? []) as Row[]).map(toEntry), total: count ?? 0 };
}

// The page: the newest 100 from offset, and how many match in all.
export function loadLogbookPage(filter: LogbookFilter, offset: number): Promise<{ entries: LogbookEntry[]; total: number }> {
  return loadRange(filter, offset, LOGBOOK_PAGE_SIZE);
}

// Every entry matching the filter, for the export (spec 2026-12-24). It reads
// batches by id, newest id first, each below the last one read: an id never
// changes, so an entry added, deleted or re-dated meanwhile can't make the
// next batch repeat or skip another. Each response counts what is left below
// its cursor, so a server that returns fewer rows per request only makes it
// slower. An empty batch when some are left, a missing count or a failed
// request stops it: it never returns part of the logbook. The entries come
// back in the page's order: the date, newest first, then the newest entry.
export async function loadAllEntries(filter: LogbookFilter): Promise<LogbookEntry[]> {
  const entries: LogbookEntry[] = [];
  let below: number | null = null;
  for (;;) {
    const query = entriesQuery(filter);
    const { data, error, count } = await (below === null ? query : query.lt('id', below))
      .order('id', { ascending: false })
      .limit(EXPORT_BATCH_SIZE);
    if (error || count === null) throw new Error(EXPORT_STOPPED);
    const batch: LogbookEntry[] = ((data ?? []) as Row[]).map(toEntry);
    entries.push(...batch);
    if (batch.length === count) break;
    if (batch.length === 0) throw new Error(EXPORT_STOPPED);
    below = batch[batch.length - 1].id;
  }
  return entries.sort((a, b) => (a.occurredOn === b.occurredOn ? b.id - a.id : a.occurredOn < b.occurredOn ? 1 : -1));
}

// CSV (spec section 5). A text cell that a spreadsheet could read as a
// formula gets a leading ' first; then RFC 4180 quoting. Numbers, dates and
// yes/no are written as they are.
const FORMULA_START = /^[=+\-@\t\r\n]/;

export function guardText(text: string): string {
  return FORMULA_START.test(text) ? `'${text}` : text;
}

export function csvField(text: string): string {
  return /[",\r\n]/.test(text) ? `"${text.replace(/"/g, '""')}"` : text;
}

export const CSV_HEADER = ['Date', 'Gear', 'Type', 'Kind', 'What happened', 'Notes', 'Cost', 'Done by', 'Archived'];

// UTF-8 with a byte-order mark (the Blob writes U+FEFF as EF BB BF), and
// \r\n after every line.
export function logbookCsv(entries: LogbookEntry[]): string {
  const text = (value: string | null) => csvField(guardText(value ?? ''));
  const lines = entries.map((e) =>
    [
      e.occurredOn,
      text(e.itemName),
      text(e.typeName),
      text(KIND_LABELS[e.kind]),
      text(e.title),
      text(e.notes),
      e.cost === null ? '' : e.cost.toFixed(2),
      text(e.performedBy),
      e.itemIsActive ? 'no' : 'yes',
    ].join(','),
  );
  return `\uFEFF${[CSV_HEADER.join(','), ...lines].map((line) => `${line}\r\n`).join('')}`;
}

export function logbookFileName(today: string): string {
  return `gearforge-logbook-${today}.csv`;
}
~~~

- [ ] **Step 3: Offer household-only actions to the household only**

`items.ts` comes first: the three pages read its new `isMember`.

Create `src/lib/items.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { errorCode, failOn } from './errors.ts';
import { allRows } from './paged.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary, type TypeDef } from './vocabulary.ts';

// A piece of gear and its trait values, keyed by trait key (weight is grams).
export type TraitValue = string | number | boolean;
export type GearItem = {
  id: number;
  name: string;
  isActive: boolean;
  typeId: number | null;
  typeKey: string | null;
  typeName: string | null;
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

// What the add and edit form saves: the name, the type, a value for each of
// the type's traits (null or '' means none), and its location (null: none).
export type ItemDraft = {
  name: string;
  type: TypeDef;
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
  item_type: { is_primary: boolean; type: { id: number; key: string; name: string } | null }[];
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

// The draft's values for the traits its type offers, without empty ones.
function draftValues(draft: ItemDraft): Record<string, TraitValue> {
  const values: Record<string, TraitValue> = {};
  for (const trait of draft.type.traits) {
    const value = draft.values[trait.key];
    if (value !== null && value !== undefined && value !== '') values[trait.key] = value;
  }
  return values;
}

// p_location_id: null means no location. The generated types say number,
// because a Postgres argument can't be marked not null.
// One call, one transaction: gear.save_item_with_location writes the name,
// the primary type and every trait value together (through gear.save_item),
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

Create `src/pages/gear/ItemFormPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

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
  loadVocabulary,
  type TraitDef,
  type Vocabulary,
} from '../../lib/vocabulary.ts';
import ItemCare from './ItemCare.tsx';
import ItemHistory from './ItemHistory.tsx';
import ItemPhotos from './ItemPhotos.tsx';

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
  // Only the chosen type's fields count: a field the type doesn't offer isn't shown, so its mark can't hold Save back.
  const canSave = type !== null && name.trim() !== '' && type.traits.every((t) => !invalid.has(t.key)) && !busy;

  function chooseType(next: string) {
    const nextType = vocabulary.types.find((t) => String(t.id) === next) ?? null;
    setTypeId(nextType?.id ?? null);
    // Another type of gear isn't that library item any more.
    if (chosen && chosen.typeId !== nextType?.id) setChosen(null);
    // A field the new type doesn't offer disappears, and so does its invalid mark: shown again later, it starts empty and valid.
    setInvalid((s) => new Set([...s].filter((key) => nextType?.traits.some((t) => t.key === key))));
    // The add form pre-ticks consumable for food, fuel and water.
    if (!item && nextType) setValues((v) => ({ ...v, consumable: CONSUMABLE_TYPE_KEYS.has(nextType.key) }));
  }

  // A library item fills in the type, the name (unless one was typed) and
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
    chooseType(String(next.typeId));
    setChosen(next);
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
      const draft = { name, type, values, locationId, libraryKey: chosen?.key ?? null };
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
              label="Type"
              placeholder="Choose a type first"
              options={vocabulary.types.map((t) => ({ value: String(t.id), label: t.name }))}
              value={typeId === null ? '' : String(typeId)}
              onChange={(e) => chooseType(e.target.value)}
              help={type ? undefined : 'The type decides which fields the item has.'}
            />
            {type && (
              <>
                <Input label="Name" required value={name} onChange={(e) => setName(e.target.value)} />
                <Select
                  label="Location"
                  placeholder="—"
                  options={locationOptions(locations)}
                  value={locationId === null ? '' : String(locationId)}
                  help="Where it’s kept. Add locations on the Locations page."
                  onChange={(e) => setLocationId(e.target.value === '' ? null : Number(e.target.value))}
                />
                {type.traits.filter((t) => !grouped.has(t.key)).map(field)}
                {FIELD_GROUPS.map((group) => {
                  const traits = type.traits.filter((t) => group.keys.includes(t.key));
                  return traits.length === 0 ? null : (
                    <FieldGroup key={group.title} title={group.title}>
                      {traits.map(field)}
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
            typeId={item.typeId}
            typeName={item.typeName}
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

Create `src/pages/gear/GearListPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Fragment, useCallback, useState, type ReactNode } from 'react';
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
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { SortTh, TBody, THead, Table, Td, Th, Tr, type SortDirection } from '../../components/ui/Table.tsx';
import {
  filterItems,
  filterParams,
  filterQuery,
  groupSameName,
  readFilter,
  shownItems,
  type GearFilter,
  type GearGroup,
  type GearSort,
} from '../../lib/gearFilter.ts';
import { loadOverdueItemIds } from '../../lib/care.ts';
import { errorMessage } from '../../lib/errors.ts';
import { hasTypicalWeight, isConsumable, itemText, itemWeight, loadItems, setItemNeeded, type GearItem } from '../../lib/items.ts';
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
  const query = params.toString();
  const [seenQuery, setSeenQuery] = useState(query);
  const [filter, setFilterState] = useState<GearFilter>(() => readFilter(params));
  if (seenQuery !== query) {
    setSeenQuery(query);
    setFilterState(readFilter(params));
  }
  const { typeKey, search, showArchived, showNeeded, sort, desc } = filter;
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
  // One choice per type the shown gear uses, by name: chips, or on a phone,
  // where the chips would fill the first screen, one select.
  const byKey = new Map<string, string>();
  for (const i of shownItems(items, filter)) if (i.typeKey && i.typeName) byKey.set(i.typeKey, i.typeName);
  // The type chosen stays a choice when its last item leaves the list, so the
  // select never says All types while a type still filters.
  if (typeKey && !byKey.has(typeKey)) byKey.set(typeKey, items.find((i) => i.typeKey === typeKey)?.typeName ?? typeKey);
  const types = [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  const rows = filterItems(items, filter);
  const itemQuery = filterQuery(filter);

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
        <Td>{item.typeName ?? ''}</Td>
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
        <Td>{members[0].typeName ?? ''}</Td>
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
                onChange={(e) => setFilter({ showNeeded: e.target.checked, typeKey: null })}
              />
            )}
          </div>
          {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
          <div className="sm:hidden">
            <Select
              label="Type"
              placeholder="All types"
              options={types.map(([key, label]) => ({ value: key, label }))}
              value={typeKey ?? ''}
              onChange={(e) => setFilter({ typeKey: e.target.value === '' ? null : e.target.value })}
            />
          </div>
          <div className="hidden flex-wrap gap-2 sm:flex">
            <Chip selected={typeKey === null} onClick={() => setFilter({ typeKey: null })}>
              All
            </Chip>
            {types.map(([key, name]) => (
              <Chip key={key} selected={typeKey === key} onClick={() => setFilter({ typeKey: typeKey === key ? null : key })}>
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
  const isUnfiltered = filter.typeKey === null && filter.search.trim() === '';
  if (isUnfiltered && filter.showNeeded) {
    return <EmptyState title="Nothing left to get." description="You have everything your kits call for." />;
  }
  if (isUnfiltered && neededCount > 0) {
    return <EmptyState title="You don't have any of it yet." description="Switch on Still need to see what your kits call for." />;
  }
  return <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />;
}
~~~

Create `src/pages/trips/TripDetailPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Fragment, useCallback, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import AddItemPanel from '../../components/lists/AddItemPanel.tsx';
import AddKitPanel from '../../components/lists/AddKitPanel.tsx';
import EntryBadges from '../../components/lists/EntryBadges.tsx';
import EntryEditor from '../../components/lists/EntryEditor.tsx';
import TripDatesForm from '../../components/lists/TripDatesForm.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import GroupHeader from '../../components/ui/GroupHeader.tsx';
import ListRow from '../../components/ui/ListRow.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightSummary from '../../components/ui/WeightSummary.tsx';
import { formatDateRange } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { loadItems, setItemNeeded } from '../../lib/items.ts';
import {
  addEntry,
  addKit,
  deleteList,
  groupRows,
  loadKitNames,
  loadList,
  loadListRefs,
  removeEntry,
  removeKit,
  setListArchived,
  updateEntry,
} from '../../lib/lists.ts';
import { loadTripDates, saveTripDates, setTicked, tickRows } from '../../lib/trips.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

const BACK = (
  <ButtonLink to="/trips" variant="ghost">
    ← Back to trips
  </ButtonLink>
);

// A trip: its kits (linked) and trip-only items, ticked off one at a time or a
// kit's heading at once (gear still needed has Got it instead of a tick), with
// the weight panel beside the list (above it on a phone).
export default function TripDetailPage() {
  const { tripId } = useParams();
  const id = Number(tripId);
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const load = useCallback(async () => {
    if (!Number.isInteger(id)) return null;
    const [detail, items, kits, dates, kitNames] = await Promise.all([
      loadList(id, 'trip'),
      loadItems(),
      loadListRefs('kit'),
      loadTripDates([id]),
      loadKitNames(),
    ]);
    return detail ? { detail, items, kits, dates: dates.get(id) ?? { start: null, end: null }, kitNames } : null;
  }, [id]);
  const { state, reload } = useLoad(load);
  const [panel, setPanel] = useState<'item' | 'kit' | 'dates' | null>(null);
  const [editing, setEditing] = useState<number | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [confirming, setConfirming] = useState(false);

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">This trip couldn't be loaded: {state.error}</Alert>;
  if (!state.data) {
    return (
      <div className="space-y-4">
        <PageHeader title="Trip not found" back={BACK} />
        <EmptyState title="There's no such trip in your lists." description="Go back to your trips and pick one from there." />
      </div>
    );
  }

  const { detail, items, kits, dates, kitNames } = state.data;
  const ownIds = new Set(detail.rows.filter((r) => r.viaId === detail.id).map((r) => r.itemId));
  // Gear shared with the person, not their own: only its own people can say Got it.
  const theirs = new Set(items.filter((i) => !i.isMember).map((i) => i.id));
  const childIds = new Set(detail.childKits.map((k) => k.id));
  const addableItems = items.filter((i) => i.isActive && !ownIds.has(i.id));
  // "+ Kit" offers only kits: a trip never sits inside another list.
  const addableKits = kits.filter((k) => k.isActive && !childIds.has(k.id));
  const groups = groupRows(detail, 'Trip only', false);
  // Only gear the person has can be packed.
  const ownedRows = groups.flatMap((g) => g.rows).filter((r) => !r.isNeeded);
  const packed = { ticked: ownedRows.filter((r) => r.checkedAt !== null).length, total: ownedRows.length };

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

  return (
    <div className="space-y-4">
      <PageHeader
        title={detail.name}
        back={BACK}
        actions={
          <>
            <Button variant="secondary" onClick={() => setPanel(panel === 'kit' ? null : 'kit')}>
              + Kit
            </Button>
            <Button variant="primary" onClick={() => setPanel(panel === 'item' ? null : 'item')}>
              + Item
            </Button>
          </>
        }
      />
      <div className="flex flex-wrap items-center gap-2">
        <span className="text-sm text-gray-500">{formatDateRange(dates.start, dates.end)}</span>
        <Button variant="ghost" onClick={() => setPanel(panel === 'dates' ? null : 'dates')}>
          {dates.start || dates.end ? 'Edit dates' : 'Set dates'}
        </Button>
      </div>
      {!detail.isActive && <Alert tone="info">This trip is archived: it is hidden from your trips list.</Alert>}
      {error && <Alert tone="danger">{error}</Alert>}
      {panel === 'dates' && (
        <Card>
          <TripDatesForm
            initial={dates}
            submitLabel="Save dates"
            busy={busy}
            onCancel={() => setPanel(null)}
            onSave={(next) =>
              void run(async () => {
                await saveTripDates(detail.id, next, dates);
                setPanel(null);
              })
            }
          />
        </Card>
      )}
      <div className="space-y-4 lg:flex lg:items-start lg:gap-6 lg:space-y-0">
        <div className="lg:order-last lg:w-80 lg:shrink-0">
          <WeightSummary weight={detail.weight} unit={weightUnit} packed={packed} />
        </div>
        <div className="min-w-0 flex-1 space-y-4">
          {panel === 'item' && (
            <AddItemPanel
              items={addableItems}
              kitNames={kitNames}
              busy={busy}
              help="If the item is also in one of this trip's kits, this entry replaces the kit's on this trip only."
              onCancel={() => setPanel(null)}
              onAdd={(itemId, quantity, isWorn) =>
                void run(async () => {
                  await addEntry(detail.id, itemId, quantity, isWorn);
                  setPanel(null);
                })
              }
            />
          )}
          {panel === 'kit' && (
            <AddKitPanel
              kits={addableKits}
              busy={busy}
              onCancel={() => setPanel(null)}
              onAdd={(kitId) =>
                void run(async () => {
                  await addKit(detail.id, kitId);
                  setPanel(null);
                })
              }
            />
          )}
          {groups.length === 0 ? (
            <EmptyState title="Nothing on this trip yet." description="Add a kit, or a trip-only item, with the buttons above." />
          ) : (
            <Card flush>
              {groups.map((group) => {
                const owned = group.rows.filter((r) => !r.isNeeded);
                const unticked = owned.filter((r) => r.checkedAt === null).map((r) => r.itemId);
                const ticked = owned.length - unticked.length;
                return (
                  <Fragment key={group.viaId}>
                    <GroupHeader
                      title={
                        group.isOwn ? (
                          group.title
                        ) : (
                          <span className="inline-flex flex-wrap items-center gap-2">
                            <Link to={`/kits/${group.viaId}`} className="text-accent-700 hover:text-gray-900 hover:underline">
                              {group.title}
                            </Link>
                            {detail.childKits.some((k) => k.id === group.viaId && !k.isActive) && <Badge tone="neutral">archived</Badge>}
                          </span>
                        )
                      }
                      count={`${ticked}/${owned.length}`}
                      actions={
                        <>
                          {owned.length > 0 && (
                            <Button variant="ghost" disabled={busy || unticked.length === 0} onClick={() => void run(() => tickRows(detail.id, unticked))}>
                              Tick all
                            </Button>
                          )}
                          {group.isDirectKit && (
                            <Button variant="ghost" disabled={busy} onClick={() => void run(() => removeKit(detail.id, group.viaId))}>
                              Remove
                            </Button>
                          )}
                        </>
                      }
                    />
                    {group.rows.length === 0 && <p className="px-4 py-2 text-sm text-gray-500">No gear in this kit yet.</p>}
                    <div className="divide-y divide-dashed divide-gray-300">
                      {group.rows.map((row) => (
                        <Fragment key={row.itemId}>
                          <ListRow
                            checkbox={
                              row.isNeeded ? (
                                !theirs.has(row.itemId) && (
                                  <Button
                                    variant="ghost"
                                    aria-label={`Got it: ${row.itemName}`}
                                    disabled={busy}
                                    onClick={() => void run(() => setItemNeeded(row.itemId, false))}
                                  >
                                    Got it
                                  </Button>
                                )
                              ) : (
                                <Checkbox
                                  label=""
                                  aria-label={`Ticked: ${row.itemName}`}
                                  checked={row.checkedAt !== null}
                                  disabled={busy}
                                  onChange={(e) => void run(() => setTicked(detail.id, row.itemId, e.target.checked))}
                                />
                              )
                            }
                            name={row.itemName}
                            quantity={row.quantity}
                            weight={formatMaybeTypical(row.lineWeightG, weightUnit, row.isTypicalWeight)}
                            badges={<EntryBadges row={row} />}
                            action={
                              group.isOwn && (
                                <Button variant="ghost" onClick={() => setEditing(editing === row.itemId ? null : row.itemId)}>
                                  Edit
                                </Button>
                              )
                            }
                          />
                          {group.isOwn && editing === row.itemId && (
                            <EntryEditor
                              initialQuantity={row.quantity}
                              initialWorn={row.isWorn}
                              busy={busy}
                              onCancel={() => setEditing(null)}
                              onSave={(quantity, isWorn) =>
                                void run(async () => {
                                  await updateEntry(detail.id, row, quantity, isWorn);
                                  setEditing(null);
                                })
                              }
                              onRemove={() =>
                                void run(async () => {
                                  await removeEntry(detail.id, row.itemId);
                                  setEditing(null);
                                })
                              }
                            />
                          )}
                        </Fragment>
                      ))}
                    </div>
                  </Fragment>
                );
              })}
            </Card>
          )}
        </div>
      </div>
      <Card>
        <div className="space-y-3">
          <p className="text-sm text-gray-500">
            {detail.isActive
              ? 'Archiving hides the trip from your trips list. Its kits, gear and ticks are kept.'
              : 'Unarchive the trip to show it in your trips list again.'}
          </p>
          <div className="flex flex-wrap gap-2">
            <Button variant="secondary" disabled={busy} onClick={() => void run(() => setListArchived(detail.id, detail.isActive))}>
              {detail.isActive ? 'Archive trip' : 'Unarchive trip'}
            </Button>
            <Button variant="danger" disabled={busy} onClick={() => setConfirming(true)}>
              Delete trip
            </Button>
          </div>
        </div>
      </Card>
      <ConfirmDialog
        open={confirming}
        title={`Delete ${detail.name}?`}
        confirmLabel="Delete trip"
        busy={busy}
        onCancel={() => setConfirming(false)}
        onConfirm={() => {
          setBusy(true);
          deleteList(detail.id).then(
            () => navigate('/trips', { replace: true }),
            (err: unknown) => {
              setConfirming(false);
              setBusy(false);
              setError(errorMessage(err));
            },
          );
        }}
      >
        Its ticks and trip-only entries go with it. Its kits and gear are kept. This can’t be undone.
      </ConfirmDialog>
    </div>
  );
}
~~~

- [ ] **Step 4: Verify Task 32**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The lines check adds gear, two kits, a trip and logbook entries named `CHECK lines …` to Pat's gear, shares one kit and the trip with Sam, and deletes them all. The earlier browser checks are taken from the archived plans on `main`, with the swaps Task 31 used and the ones D170 lists, and delete what they add.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/components/ui/ListRow.tsx src/components/ui/Table.tsx src/pages/gear/LogCareForm.tsx src/pages/maintenance/MaintenancePage.tsx src/lib/logbook.ts src/lib/items.ts src/pages/gear/ItemFormPage.tsx src/pages/gear/GearListPage.tsx src/pages/trips/TripDetailPage.tsx; do plan_match 32 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "9 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=37, Tests=1068", then "Result: PASS"   (the same suite as after Task 31)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ forge/ docs/ src/auth/ src/lib/lists.ts src/lib/gearFilter.ts package.json package-lock.json && echo DATABASE DOCS AND PACKAGES UNCHANGED
# expect: DATABASE DOCS AND PACKAGES UNCHANGED   (no migration, test, seed, doc or package changes)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/lines-check.mjs <<'EOF'
// Task 32 check: number columns that line up, Log it within reach on a phone, an export nothing can shift, and no buttons on another household's gear (spec 2026-12-24), in the production build, as Pat, with Sam as the outsider.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const PAT = '9ea70000-0000-4000-8000-000000000002';
const SAM = '9ea70000-0000-4000-8000-000000000003';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-v', 'ON_ERROR_STOP=1', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const household = Number(sql(`select default_household_id from forge.profile_setting where profile_id = '${PAT}'`));
// What this run makes, by id, kept in a file as it goes (as in D168): the end deletes exactly those rows, and a run
// that stopped half way is cleaned up by the next. A row goes only if it still carries this check's name in Pat's
// household. An item's events and care tasks, and a list's entries and shares, go with it.
const IDS = '/tmp/gf-checks/lines-check-ids.json';
const made = { items: [], lists: [] };
const remember = () => writeFileSync(IDS, JSON.stringify(made));
const drop = (ids) => {
  if (ids.items.length > 0) sql(`delete from forge.item where household_id = ${household} and name like 'CHECK lines %' and id in (${ids.items.map(Number).join(',')})`);
  if (ids.lists.length > 0) sql(`delete from forge.collection where household_id = ${household} and name like 'CHECK lines %' and id in (${ids.lists.map(Number).join(',')})`);
};
if (existsSync(IDS)) {
  drop(JSON.parse(readFileSync(IDS, 'utf8')));
  rmSync(IDS);
}
const addItem = (name, grams = null) => {
  const id = Number(sql(`insert into forge.item (household_id, name) values (${household}, '${name}') returning id`));
  made.items.push(id);
  remember();
  sql(`insert into forge.item_type (item_id, type_id, is_primary) select ${id}, t.id, true from forge.type t where t.key = 'other'`);
  if (grams !== null) sql(`insert into forge.item_trait (item_id, trait_id, value_num) select ${id}, t.id, ${grams} from forge.trait t where t.key = 'weight'`);
  return id;
};
const addList = (kind, name, items) => {
  const id = Number(sql(`insert into forge.collection (household_id, collection_type_id, name) select ${household}, id, '${name}' from forge.collection_type where key = '${kind}' returning id`));
  made.lists.push(id);
  remember();
  for (const item of items) sql(`insert into forge.item_collection (item_id, collection_id, quantity) values (${item}, ${id}, 1)`);
  return id;
};
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
const WIDE = { width: 1440, height: 900 };
const PHONE = { width: 390, height: 844 };
async function signIn(email, secret, viewport) {
  const page = await (await browser.newContext({ viewport })).newPage();
  await page.goto(`${url}/sign-in`);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(secret);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.getByRole('button', { name: 'Sign out' }).waitFor({ timeout: 10000 });
  return page;
}
async function open(page, path, heading) {
  await page.goto(`${url}${path}`);
  await page.getByRole('heading', { level: 1, name: heading, exact: true }).waitFor({ timeout: 10000 });
  await page.waitForLoadState('networkidle');
}
// Where the text of each list row's quantity and weight ends, and whether the weight is on one line, for each group of rows.
const numbers = (page) => page.evaluate(() => {
  const end = (e) => { const r = document.createRange(); r.selectNodeContents(e); return Math.round(r.getBoundingClientRect().right); };
  const lines = (e) => { const r = document.createRange(); r.selectNodeContents(e); return new Set([...r.getClientRects()].map((x) => Math.round(x.top))).size; };
  const rows = [...document.querySelectorAll('div.min-h-11.flex-wrap')].map((row) => ({ group: row.parentElement, spans: [...row.querySelectorAll('span.tabular-nums')] })).filter((r) => r.spans.length === 2);
  const groups = [...new Set(rows.map((r) => r.group))].map((g) => [...new Set(rows.filter((r) => r.group === g).map((r) => `${end(r.spans[0])}/${end(r.spans[1])}`))].join(' '));
  return { rows: rows.length, groups, oneLine: rows.every((r) => lines(r.spans[1]) === 1), page: document.documentElement.scrollWidth <= document.documentElement.clientWidth };
});
// On a wide screen every row ends its numbers in the same places; on a phone every row of a group does.
const straight = (n, atLeast, wide) => n.rows >= atLeast && n.groups.every((g) => !g.includes(' ')) && (!wide || new Set(n.groups).size === 1) && n.oneLine && n.page;
// On My gear: where the Weight label and the weights end.
const weights = (page) => page.evaluate(() => {
  const box = (n) => { const r = document.createRange(); r.selectNodeContents(n); return r; };
  const th = [...document.querySelectorAll('thead th')].find((e) => /weight/i.test(e.textContent));
  const at = [...th.parentElement.children].indexOf(th);
  const cells = [...document.querySelectorAll('tbody tr')].map((tr) => tr.children[at]);
  return { label: Math.round(box(th.querySelector('button').firstChild).getBoundingClientRect().right), ends: [...new Set(cells.map((c) => Math.round(box(c).getBoundingClientRect().right)))],
    oneLine: cells.every((c) => new Set([...box(c).getClientRects()].map((r) => Math.round(r.top))).size === 1), count: cells.length };
});
const labelled = (w) => w.count >= 27 && w.ends.length === 1 && Math.abs(w.label - w.ends[0]) <= 1;
// Whether an element is wholly inside the card its table scrolls in, unscrolled.
const inCard = (locator) => locator.evaluate((e) => {
  const b = e.getBoundingClientRect();
  const c = e.closest('.overflow-x-auto').getBoundingClientRect();
  return e.closest('.overflow-x-auto').scrollLeft === 0 && b.left >= c.left && b.right <= c.right;
});
const HOUSEHOLD_CARDS = ['Care', 'Photos', 'History'];
const cards = async (page) => (await page.getByRole('heading', { level: 2 }).allTextContents()).filter((t) => HOUSEHOLD_CARDS.includes(t)).join(',');
try {
  const pat = await signIn('pat@gearforge.test', 'gearforge-pat', WIDE);
  const phone = await signIn('pat@gearforge.test', 'gearforge-pat', PHONE);
  const sam = await signIn('sam@gearforge.test', 'gearforge-sam', WIDE);

  // 1. Kit and trip rows. The seeded trip has plain rows, badges, and rows with Edit under Trip only; the kit made here has a badge and a long weight.
  const trip = Number(sql(`select id from forge.collection where household_id = ${household} and name = 'Superior Hiking Trail'`));
  const heavy = addItem('CHECK lines heavyweight', 5789);
  const bare = addItem('CHECK lines bare');
  const kit = addList('kit', 'CHECK lines kit', [heavy, bare]);
  for (const [page, width] of [[pat, '1440'], [phone, '390']]) {
    await open(page, `/trips/${trip}`, 'Superior Hiking Trail');
    const t = await numbers(page);
    const kinds = (await page.getByRole('button', { name: 'Edit', exact: true }).count()) > 0 && (await page.getByText('no weight', { exact: true }).count()) > 0;
    ok(`on a trip at ${width}, the quantities end in one place and the weights in another`, kinds && straight(t, 10, page === pat), JSON.stringify(t));
    await open(page, `/kits/${kit}`, 'CHECK lines kit');
    const k = await numbers(page);
    ok(`and on a kit at ${width}`, straight(k, 2, page === pat), JSON.stringify(k));
  }

  // 2. My gear's Weight column.
  await open(pat, '/gear', 'My gear');
  const plain = await weights(pat);
  ok('the Weight heading ends where the weights end', labelled(plain), JSON.stringify(plain));
  await open(pat, '/gear?sort=weight&desc=1', 'My gear');
  const sorted = await weights(pat);
  ok('and when the list is sorted by weight', labelled(sorted), JSON.stringify(sorted));
  await open(phone, '/gear', 'My gear');
  const small = await weights(phone);
  ok('on a phone every weight is on one line', small.oneLine && labelled(small), JSON.stringify(small));

  // 3. Log it on a phone.
  const care = Number(sql(`insert into gear.care_task (household_id, item_id, title, interval_days) values (${household}, ${heavy}, 'CHECK lines waterproofing', 1) returning id`));
  sql(`insert into gear.item_event (item_id, kind, occurred_on, title, care_task_id) values (${heavy}, 'maintenance', '2026-01-01', 'CHECK lines waterproofing', ${care})`);
  await open(phone, '/maintenance', 'Maintenance');
  const logIt = phone.getByRole('button', { name: 'Log it: CHECK lines waterproofing, CHECK lines heavyweight', exact: true });
  ok('on a phone Log it shows without scrolling the table', (await logIt.count()) === 1 && (await inCard(logIt)));
  await logIt.click();
  const form = phone.getByRole('form', { name: 'Log CHECK lines waterproofing' });
  await form.waitFor({ timeout: 10000 });
  const parts = [form.getByLabel('Done on'), form.getByLabel('Note'), form.getByRole('button', { name: 'Log', exact: true }), form.getByRole('button', { name: 'Cancel' })];
  const inside = [];
  for (const part of parts) inside.push(await inCard(part));
  const note = (await form.getByLabel('Note').boundingBox())?.width ?? 0;
  ok('and so does all of its form, with room to type a note', inside.every(Boolean) && note >= 140, `${inside.join(',')} ${note}`);
  await form.getByRole('button', { name: 'Log', exact: true }).click();
  await form.waitFor({ state: 'detached', timeout: 10000 });
  ok('and logging it saves', sql(`select count(*) from gear.item_event where care_task_id = ${care}`) === '2');

  // 4. The export, with an entry added, one deleted and one re-dated between its first and second batch. The total stays
  // the same, and the deleted and re-dated ones are still unread, so an export by offset repeats entries and never notices.
  const book = addItem('CHECK lines book');
  sql(`insert into gear.item_event (item_id, kind, occurred_on, title) select ${book}, 'note', date '2024-01-01' + (n % 10), 'CHECK lines entry ' || n from generate_series(1, 1205) n order by n`);
  const entry = (n) => `item_id = ${book} and title = 'CHECK lines entry ${n}'`;
  const API = /\/rest\/v1\/rpc\/logbook_entries\?.*limit=1000/;
  const exportCsv = async () => {
    const button = pat.getByRole('button', { name: 'Download CSV' });
    const file = pat.waitForEvent('download', { timeout: 20000 }).catch(() => null);
    await button.click();
    const stopped = pat.getByText('The export stopped early. Try again.', { exact: true }).waitFor({ timeout: 20000 }).then(() => null, () => null);
    const got = await Promise.race([file, stopped]);
    return got ? readFileSync(await got.path(), 'utf8').slice(1).split('\r\n').slice(1, -1).map((l) => l.split(',')).map((c) => ({ date: c[0], n: Number(c[4].split(' ').at(-1)) })) : null;
  };
  await open(pat, '/logbook?q=CHECK%20lines%20entry', 'Logbook');
  await pat.getByText('1,205 entries', { exact: true }).waitFor({ timeout: 10000 });
  let batches = 0;
  await pat.route(API, async (route) => {
    const response = await route.fetch();
    if (++batches === 1) {
      sql(`insert into gear.item_event (item_id, kind, occurred_on, title) values (${book}, 'note', '2024-01-10', 'CHECK lines entry 1206')`);
      sql(`delete from gear.item_event where ${entry(1)}`);
      sql(`update gear.item_event set occurred_on = '2024-02-01' where ${entry(10)}`);
    }
    await route.fulfill({ response });
  });
  const rows = (await exportCsv()) ?? [];
  await pat.unroute(API);
  const seen = new Set(rows.map((r) => r.n));
  const untouched = Array.from({ length: 1205 }, (_, i) => i + 1).filter((n) => n !== 1 && n !== 10);
  ok('entries changed between two batches repeat nothing in the export', batches > 1 && rows.length > 1000 && seen.size === rows.length, `${batches} ${rows.length} ${seen.size}`);
  ok('and lose nothing that wasn\'t touched', untouched.every((n) => seen.has(n)), untouched.filter((n) => !seen.has(n)).slice(0, 5).join(','));
  ok('the export is in the page\'s order: the date, then the newest entry', rows.length > 1000 && rows.every((r, i) => i === 0 || rows[i - 1].date > r.date || (rows[i - 1].date === r.date && rows[i - 1].n > r.n)));
  for (const [what, change] of [
    ['an empty batch when some are left', (response) => ({ response, body: '[]' })],
    ['an answer without a count', (response) => ({ response, headers: Object.fromEntries(Object.entries(response.headers()).filter(([k]) => k !== 'content-range')) })],
  ]) {
    await open(pat, '/logbook?q=CHECK%20lines%20entry', 'Logbook');
    await pat.route(API, async (route) => route.fulfill(change(await route.fetch())));
    ok(`${what} stops the export, with no file`, (await exportCsv()) === null && (await pat.getByText('The export stopped early. Try again.', { exact: true }).count()) === 1);
    await pat.unroute(API);
  }

  // 5. Pat's gear, shared with Sam through a kit and a trip.
  const owned = addItem('CHECK lines owned', 100);
  const needed = addItem('CHECK lines needed', 100);
  sql(`insert into gear.item_need (item_id) values (${needed})`);
  const shared = [addList('kit', 'CHECK lines shared kit', [owned, needed]), addList('trip', 'CHECK lines shared trip', [owned, needed])];
  for (const id of shared) sql(`insert into forge.collection_share (collection_id, profile_id, role, shared_by) values (${id}, '${SAM}', 'viewer', '${PAT}')`);
  const gotIt = (page) => page.getByRole('button', { name: /^Got it/ });
  const markNeeded = (page) => page.getByRole('button', { name: 'Mark as still needed' });
  await open(pat, `/gear/${owned}`, 'CHECK lines owned');
  ok('its own household keeps Care, Photos and History, and Mark as still needed', (await cards(pat)) === 'Care,Photos,History' && (await markNeeded(pat).count()) === 1, await cards(pat));
  await open(sam, `/gear/${owned}`, 'CHECK lines owned');
  ok('someone it is shared with gets none of them', (await cards(sam)) === '' && (await markNeeded(sam).count()) === 0, await cards(sam));
  await open(pat, `/gear/${needed}`, 'CHECK lines needed');
  ok('its own household can say Got it on its page', (await gotIt(pat).count()) === 1 && (await pat.getByText('You still need this.', { exact: true }).count()) === 1);
  await open(sam, `/gear/${needed}`, 'CHECK lines needed');
  ok('someone it is shared with sees that it is needed, with no Got it', (await gotIt(sam).count()) === 0 && (await sam.getByText('Still needed.', { exact: true }).count()) === 1);
  for (const [page, who, count] of [[pat, 'its own household', 1], [sam, 'someone it is shared with', 0]]) {
    await open(page, '/gear?need=1&q=CHECK%20lines', 'My gear');
    ok(`on My gear, ${who} sees ${count ? '' : 'no '}Got it`, (await page.getByRole('link', { name: 'CHECK lines needed' }).count()) === 1 && (await gotIt(page).count()) === count, String(await gotIt(page).count()));
    await open(page, `/trips/${shared[1]}`, 'CHECK lines shared trip');
    ok(`on a trip, ${who} sees ${count ? '' : 'no '}Got it`, (await page.getByText('need it', { exact: true }).count()) === 1 && (await gotIt(page).count()) === count, String(await gotIt(page).count()));
  }
} catch (err) {
  ok('the check ran to the end', false, String(err?.message ?? err).split('\n')[0]);
} finally {
  await browser.close();
  server.close();
  drop(made);
  rmSync(IDS, { force: true });
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 300 node /tmp/gf-checks/lines-check.mjs; echo "lines check exit $?"
# expect: 23 PASS lines and no FAIL line, then "lines check exit 0"   (as Pat and Sam; it deletes what it adds)
MB="$(git merge-base main HEAD)"; mkdir -p /tmp/gf-checks && for n in group-rules-check group-check; do git show "$MB:ralphloop/archive/task-v1.11.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > "/tmp/gf-checks/$n.mjs"; timeout 300 node --experimental-strip-types --no-warnings "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done
# expect: two lines: "group-rules-check exit 0 8 0", "group-check exit 0 20 0"   (Task 31's two checks, from the archived plan)
timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'" && mkdir -p /tmp/gf-checks && for n in gear-check kit-check trip-check setup-check paging-check sort-check locations-check details-check events-check care-check logbook-check photos-check look-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.10.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/div\.bg-gray-50\.border-y/div.bg-gray-100.border-y-2/g' -e 's/\(getByText(.Nothing logged yet\..)\)\.count()) === 1/\1.waitFor({ timeout: 10000 }).then(() => 1, () => 0)) === 1/g' -e 's/GearForge is invite-only during the beta\./Gear is invite-only during the beta./' -e 's/Welcome to GearForge/Welcome to Gear/g' -e 's/Your access to GearForge is paused/Your access to Gear is paused/' -e "s/tbody tr td:first-child')\.allTextContents/tbody tr td:first-child a').allTextContents/g" -e "s/dueRows\.first()\.locator('td')\.first()/dueRows.first().locator('td a').first()/" -e "s/\(one\|again\|three\)\.waitForURL('\*\*\/gear'/\1.waitForURL('**\/kits\/start'/" -e "s/path(\(one\|again\|three\)) === '\/gear'/path(\1) === '\/kits\/start'/" -e "s#const hrefs = await pat\.locator('tbody tr td:first-child a')#await pat.getByRole('button', { name: 'CHECK twin ×2' }).click(); &#" -e "s#Object\.assign(shown, await page\.getByRole('row')\.evaluateAll((all) => Object\.fromEntries(all\.slice(1)\.map(#while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); Object.assign(shown, await page.getByRole('row').evaluateAll((all) => Object.fromEntries(all.slice(1).filter((r) => r.querySelector('a')).map(#" -e "s#(await page\.getByRole('row')\.count()) === promised + 1#(await (async () => { while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); return page.locator('tbody tr td:first-child a').count(); })()) === promised#" -e 's/offset=1000/id=lt\\./g' > "/tmp/gf-checks/$n.mjs"; done; for n in gear-check kit-check trip-check setup-check paging-check sort-check locations-check details-check events-check care-check logbook-check photos-check look-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do timeout 400 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done; timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'"
# expect: twenty-one lines: "gear-check exit 0 12 0", "kit-check exit 0 12 0", "trip-check exit 0 18 0", "setup-check exit 0 20 0", "paging-check exit 0 16 0", "sort-check exit 0 20 0", "locations-check exit 0 28 0", "details-check exit 1 27 1", "FAIL the standard fields come first, under no heading, then the groups in order", "events-check exit 0 17 0", "care-check exit 1 25 1", "FAIL an item with no care tasks says so, and Care comes before History", "logbook-check exit 0 24 0", "photos-check exit 0 30 0", "look-check exit 0 29 0", "phone-check exit 0 11 0", "needs-check exit 0 32 0", "start-check exit 0 52 0", "robin-check exit 0 18 0", "library-admin-check exit 0 43 0", "setup-again-check exit 0 20 0"   (exit code, PASS count, FAIL count, and the one expected failure each of the details and care checks, as on main; the paging, start and robin checks pass only with D165's swaps, and the logbook check only with D170's)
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
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/components/ui/ListRow.tsx -e src/components/ui/Table.tsx -e src/pages/gear/LogCareForm.tsx -e src/pages/maintenance/MaintenancePage.tsx -e src/lib/logbook.ts -e src/lib/items.ts -e src/pages/gear/ItemFormPage.tsx -e src/pages/gear/GearListPage.tsx -e src/pages/trips/TripDetailPage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [ ] **Step 5: Commit Task 32**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src ralphloop/task.md
git commit -m "Task 32: Line up number columns, read the CSV by id, and hide actions on others' gear"
```

**QC (for Shawn, in the browser):**
- Open a trip on a wide screen: quantities and weights are two straight columns, badges sit just before them, and Edit doesn't push them. My gear's Weight heading ends right above its numbers.
- On a phone (or a 390 px window), Maintenance shows Log it under each piece of gear; its form fits, with a full-width Note.
- Logbook, Download CSV: same columns and order as before.
- Your own gear's page still has Care, Photos and History. (Nobody can share gear in the app yet, so the shared case can't be seen by hand; the check covers it.)

---

## Self-Review Notes (v1.12)

**How the code was checked.** The nine files were written and run in a scratch copy of `main` (`5966d45`) on a throwaway database, and Task 32 was generated from those files. Then the committed plan was replayed there as the loop runs it: the files extracted from this document, and Step 4 run twice on one database. Everything matched both times except two word greps (two comments said "household", and the adversary report named a machine); the words were changed and those greps, the lint and the build run again.

**Break-tests: the lines check.** 20 changes, each built, the check seen to fail, and the change undone. List row: badges after the action; no kept place for the action; a narrow weight that wraps. Table: the arrow after the label; number cells that wrap. Maintenance page, `LogCareForm` and the export: each as on `main`. Export: an empty batch not refused; a missing count not refused; no final sort. Membership: everyone a member; nobody a member; and Care, Photos, History, Mark as still needed, and Got it on the item page, My gear and the trip, each shown to everyone.

**Two cases were sharpened by the break-tests.** Log it "without scrolling" first passed on `main`'s page because the names were short; the check now uses names as long as real ones. The first edits between batches made `main`'s export stop with an error; the ones used now keep the total the same, and `main`'s export then writes 1,205 rows with only 1,203 different entries and no error, which is the bug.

**The earlier checks.** All 19 give the same results as after Task 31, except the logbook check's "comes back short" case, which looked for the offset the export no longer sends (D170).

**Reviews.** Codex plan adversary round 1: no findings. The two sharpened cases came after it; the gate reads them. Tier M, so no Opus round.

**Task boundaries.** One task: small changes in files that share pages, and nothing later depends on them. No migration, so no ratify proof run.

**Order check.** `isMember` is written in Step 3 before the pages that read it, in the same step, so the gate never builds one without the other.

## Out of Scope (v1.12)

As the spec lists: anything needing a migration (multi-select types, two database messages), Save, Archive and Delete on another household's item, the Logbook page's own paging, and Admin tables scrolling on a phone.
