# GearForge Implementation Plan (v1.14)
Tier: L — it changes how people get into their account (auth): password reset and the sign-up answer. Front end only, no migration.

> For the loop: `doloop.sh` makes one worker call per unchecked step, in order, inside Task N's own worktree, and opens one PR per task after the gate has passed after every ticked step and ratify has written `RATIFIED: Task N`. The gate is `supabase db reset` and `supabase test db`, the dev seed, `supabase gen types` into `src/lib/database.types.ts`, then `ralphloop/app-check.sh` (lint, typecheck, `vite build`, and a headless Chromium crawl of the build that fails on any console error).
> **v1.14, the fifteenth iteration (Task 34):** Tasks 1 to 33 are done and merged. Their plans and logs are archived, byte for byte, in `ralphloop/archive/` (`task-v1.10.md` for Tasks 1 to 30, `task-v1.11.md` for Task 31, `task-v1.12.md` for Task 32, `task-v1.13.md` for Task 33). Global Constraints and Review Focus 1 to 33 below are carried over unchanged, so a "Task N" (N up to 33), a step, or a decision they cite means those files and their decisions files. When this plan merges, the only open boxes are the 4 in Task 34, so the loop starts at Task 34 Step 1. `doloop.sh` runs it on its own; `chain.sh` isn't used. Decisions: `docs/superpowers/reviews/2026-12-26-v1.14-architect-decisions.md` (D183 on).
> Spec: `docs/superpowers/specs/2026-12-26-gearforge-password-reset-and-account-deletion-design.md`, sections 1 to 4 (binding). Section 5, account deletion, gets the next plan (D183).

**Goal (v1.14):** Someone who forgot their password can set a new one from Gear and end up signed in. Someone who signs up with an email that already has a Forge Outdoors account is told to sign in, not left waiting for an email.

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
34. **A reset that reveals who has an account, goes to the wrong site, or changes the wrong person's password (Task 34):** the page gives one answer for every email it could ask about, and asking makes no account. The link always comes back to this site, never to Campsites. A link that no longer works shows no form, even with someone else signed in on that browser, because the page asks the client whether the link worked, and a session alone doesn't count: that covers a used link, one whose session is over, and one that couldn't be checked. A failed request never says a link is on its way. Sign-up tells everyone the same thing, including that no email comes to someone who already has an account. The reset check covers each; every one was break-tested.

## Task 34: Password reset, and what sign-up says

Spec 2026-12-26, section 4. Front end only.

**Files:** Create `src/pages/ForgotPasswordPage.tsx`, `src/pages/ResetPasswordPage.tsx`. Replace `src/lib/supabase.ts`, `src/auth/session.tsx`, `src/App.tsx`, `src/pages/SignInPage.tsx`, `src/pages/SignUpPage.tsx`.

**Interfaces:** Consumes: `inviteCode(params)` and `withInvite(path, code)` (`src/auth/invite.ts`); `errorMessage(err)` (`src/lib/errors.ts`); `useSession()` (`src/auth/session.tsx`). Produces: `openedFromBadLink: Promise<boolean>` (`src/lib/supabase.ts`); `sendResetLink(email, redirectPath): Promise<string | null>` and `setNewPassword(secret): Promise<string | null>` (`src/auth/session.tsx`), each an error message or null; the public pages `/forgot-password` and `/reset-password`. Nothing later uses them yet.

- [x] **Step 1: Ask for a link, and set a new password**

These five files go in together: the pages need the functions, and `App.tsx` needs the pages.

Copy the files out of the plan with this command; don't type them.

```bash
for p in src/lib/supabase.ts src/auth/session.tsx src/pages/ForgotPasswordPage.tsx src/pages/ResetPasswordPage.tsx src/App.tsx; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=34 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 5 lines: "21 src/lib/supabase.ts", "70 src/auth/session.tsx", "64 src/pages/ForgotPasswordPage.tsx", "110 src/pages/ResetPasswordPage.tsx", "74 src/App.tsx"
```

Create `src/lib/supabase.ts` with exactly this content (overwrite the file if it is there).

~~~ts
import { createClient } from '@supabase/supabase-js';
import type { Database } from './database.types.ts';

// The one Supabase client. Vite reads both values from .env.local, which the
// loop writes (app-check.sh, review.sh) and git ignores. Never put a URL or a
// key in the source.
const url = import.meta.env.VITE_SUPABASE_URL;
const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY;
if (!url || !anonKey) {
  throw new Error('VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY must be set in .env.local');
}

// Default session storage (localStorage), which the loop's console check relies on.
export const supabase = createClient<Database>(url, anonKey);

// Whether this page was opened from an emailed link that didn't work: used,
// expired, or never checked because the connection dropped. The client reads
// the link as it starts, and initialize() gives that same result again. It
// keeps whoever was signed in here before, so having a session doesn't mean
// the link worked.
export const openedFromBadLink: Promise<boolean> = supabase.auth.initialize().then(({ error }) => error !== null);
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
~~~

Create `src/pages/ForgotPasswordPage.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { useState } from 'react';
import { useSearchParams } from 'react-router';
import { inviteCode, withInvite } from '../auth/invite.ts';
import { sendResetLink } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import Button from '../components/ui/Button.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Input from '../components/ui/Input.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

// Asks for a link to set a new password. The answer is the same whether or
// not the email has an account. An invite in the address goes along.
export default function ForgotPasswordPage() {
  const [params] = useSearchParams();
  const invite = inviteCode(params);
  const [email, setEmail] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [isSent, setIsSent] = useState(false);
  const [busy, setBusy] = useState(false);

  async function submit() {
    setBusy(true);
    setError(null);
    const message = await sendResetLink(email, withInvite('/reset-password', invite));
    setBusy(false);
    if (message) setError(message);
    else setIsSent(true);
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader
        title="Forgot your password?"
        back={
          <ButtonLink to={withInvite('/sign-in', invite)} variant="ghost">
            ← Back to sign in
          </ButtonLink>
        }
      />
      <Card>
        {isSent ? (
          <Alert tone="info">
            If that email has a Forge Outdoors account, a link to set a new password is on its way. Check your spam folder too.
          </Alert>
        ) : (
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void submit();
            }}
          >
            {error && <Alert tone="danger">{error}</Alert>}
            <Input label="Email" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
            <Button type="submit" variant="primary" disabled={busy}>
              Send reset link
            </Button>
          </form>
        )}
      </Card>
    </div>
  );
}
~~~

Create `src/pages/ResetPasswordPage.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { useEffect, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { inviteCode, withInvite } from '../auth/invite.ts';
import { setNewPassword, useSession } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import Button from '../components/ui/Button.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Input from '../components/ui/Input.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';
import Spinner from '../components/ui/Spinner.tsx';
import { openedFromBadLink } from '../lib/supabase.ts';

// Where the emailed reset link lands. The link signs the person in, so the
// form is for whoever is signed in. A link that no longer works comes first:
// it must never show the form for another account signed in here.
export default function ResetPasswordPage() {
  const session = useSession();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const invite = inviteCode(params);
  const [secret, setSecret] = useState('');
  const [again, setAgain] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  // null until the client has tried the link.
  const [isBadLink, setIsBadLink] = useState<boolean | null>(null);

  useEffect(() => {
    let active = true;
    void openedFromBadLink.then((isBad) => {
      if (active) setIsBadLink(isBad);
    });
    return () => {
      active = false;
    };
  }, []);

  if (session === undefined || isBadLink === null) return <Spinner />;

  if (isBadLink || session === null) {
    return (
      <div className="max-w-md space-y-4">
        <PageHeader title="Set a new password" />
        <Alert tone="warning">This link has expired or was already used.</Alert>
        <ButtonLink to={withInvite('/forgot-password', invite)} variant="primary">
          Send a new link
        </ButtonLink>
      </div>
    );
  }

  async function submit() {
    if (secret !== again) {
      setError("The two passwords don't match.");
      return;
    }
    setBusy(true);
    setError(null);
    const message = await setNewPassword(secret);
    setBusy(false);
    if (message) {
      setError(message);
      return;
    }
    // Still signed in. With an invite, setup comes next (RequireAuth moves on if it's done).
    navigate(invite ? withInvite('/setup', invite) : '/', { replace: true });
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader title="Set a new password" />
      <p className="text-sm text-gray-500">For {session.user.email}.</p>
      <Card>
        <form
          className="space-y-3"
          onSubmit={(e) => {
            e.preventDefault();
            void submit();
          }}
        >
          {error && <Alert tone="danger">{error}</Alert>}
          <p className="text-sm text-gray-700">This is your Forge Outdoors password. It changes for Campsites too.</p>
          <Input
            label="New password"
            type="password"
            autoComplete="new-password"
            required
            minLength={6}
            help="At least 6 characters."
            value={secret}
            onChange={(e) => setSecret(e.target.value)}
          />
          <Input
            label="New password again"
            type="password"
            autoComplete="new-password"
            required
            minLength={6}
            value={again}
            onChange={(e) => setAgain(e.target.value)}
          />
          <Button type="submit" variant="primary" disabled={busy}>
            Save new password
          </Button>
        </form>
      </Card>
    </div>
  );
}
~~~

Create `src/App.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { Route, Routes } from 'react-router';
import RequireAdmin from './components/auth/RequireAdmin.tsx';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import AdminInvitesPage from './pages/admin/AdminInvitesPage.tsx';
import AdminKitPage from './pages/admin/AdminKitPage.tsx';
import AdminKitsPage from './pages/admin/AdminKitsPage.tsx';
import AdminLibraryPage from './pages/admin/AdminLibraryPage.tsx';
import AdminPage from './pages/admin/AdminPage.tsx';
import AdminTypesPage from './pages/admin/AdminTypesPage.tsx';
import AdminUsersPage from './pages/admin/AdminUsersPage.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import ForgotPasswordPage from './pages/ForgotPasswordPage.tsx';
import HomePage from './pages/HomePage.tsx';
import KitDetailPage from './pages/kits/KitDetailPage.tsx';
import KitListPage from './pages/kits/KitListPage.tsx';
import NewKitPage from './pages/kits/NewKitPage.tsx';
import StartKitsPage from './pages/kits/StartKitsPage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import ResetPasswordPage from './pages/ResetPasswordPage.tsx';
import SetupAgainPage from './pages/SetupAgainPage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';
import NewTripPage from './pages/trips/NewTripPage.tsx';
import TripDetailPage from './pages/trips/TripDetailPage.tsx';
import TripListPage from './pages/trips/TripListPage.tsx';
import LocationsPage from './pages/locations/LocationsPage.tsx';
import MaintenancePage from './pages/maintenance/MaintenancePage.tsx';
import LogbookPage from './pages/logbook/LogbookPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
        <Route path="/forgot-password" element={<ForgotPasswordPage />} />
        <Route path="/reset-password" element={<ResetPasswordPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/setup/again" element={<SetupAgainPage />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route path="/gear" element={<GearListPage />} />
        <Route path="/gear/new" element={<ItemFormPage />} />
        <Route path="/gear/:itemId" element={<ItemFormPage />} />
        <Route path="/kits" element={<KitListPage />} />
        <Route path="/kits/new" element={<NewKitPage />} />
        <Route path="/kits/start" element={<StartKitsPage />} />
        <Route path="/kits/:kitId" element={<KitDetailPage />} />
        <Route path="/trips" element={<TripListPage />} />
        <Route path="/trips/new" element={<NewTripPage />} />
        <Route path="/trips/:tripId" element={<TripDetailPage />} />
        <Route path="/locations" element={<LocationsPage />} />
        <Route path="/maintenance" element={<MaintenancePage />} />
        <Route path="/logbook" element={<LogbookPage />} />
        <Route element={<RequireAdmin />}>
          <Route path="/admin" element={<AdminPage />} />
          <Route path="/admin/users" element={<AdminUsersPage />} />
          <Route path="/admin/invites" element={<AdminInvitesPage />} />
          <Route path="/admin/types" element={<AdminTypesPage />} />
          <Route path="/admin/library" element={<AdminLibraryPage />} />
          <Route path="/admin/kits" element={<AdminKitsPage />} />
          <Route path="/admin/kits/:kitKey" element={<AdminKitPage />} />
        </Route>
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
~~~

- [x] **Step 2: Link to it from sign-in, and say what sign-up really does**

Copy the files out of the plan with this command; don't type them.

```bash
for p in src/pages/SignInPage.tsx src/pages/SignUpPage.tsx; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v t=34 -v p="$p" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' > "$p"; echo "$(wc -l < "$p") $p"; done
# expect: 2 lines: "81 src/pages/SignInPage.tsx", "109 src/pages/SignUpPage.tsx"
```

Create `src/pages/SignInPage.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { useEffect, useState } from 'react';
import { Navigate, useNavigate, useSearchParams } from 'react-router';
import { inviteCode, rememberInvite, withInvite } from '../auth/invite.ts';
import { signIn, useSession } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import Button from '../components/ui/Button.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Input from '../components/ui/Input.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

export default function SignInPage() {
  const session = useSession();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const invite = inviteCode(params);
  useEffect(() => rememberInvite(invite), [invite]);
  const [email, setEmail] = useState('');
  const [secret, setSecret] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (session) return <Navigate to={invite ? withInvite('/setup', invite) : '/'} replace />;

  async function submit() {
    setBusy(true);
    setError(null);
    const message = await signIn(email, secret);
    setBusy(false);
    if (message) {
      setError(message);
      return;
    }
    // With an invite, setup comes next (RequireAuth moves on if it's done).
    navigate(invite ? withInvite('/setup', invite) : '/', { replace: true });
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader
        title="Sign in"
        back={
          <ButtonLink to="/" variant="ghost">
            ← Back to home
          </ButtonLink>
        }
      />
      <Card>
        <form
          className="space-y-3"
          onSubmit={(e) => {
            e.preventDefault();
            void submit();
          }}
        >
          {error && <Alert tone="danger">{error}</Alert>}
          <Input label="Email" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
          <Input
            label="Password"
            type="password"
            autoComplete="current-password"
            required
            value={secret}
            onChange={(e) => setSecret(e.target.value)}
          />
          <div className="flex flex-wrap items-center gap-2">
            <Button type="submit" variant="primary" disabled={busy}>
              Sign in
            </Button>
            <ButtonLink to={withInvite('/sign-up', invite)} variant="ghost">
              Create an account instead
            </ButtonLink>
            <ButtonLink to={withInvite('/forgot-password', invite)} variant="ghost">
              Forgot your password?
            </ButtonLink>
          </div>
        </form>
      </Card>
    </div>
  );
}
~~~

Create `src/pages/SignUpPage.tsx` with exactly this content (overwrite the file if it is there).

~~~tsx
import { useEffect, useState } from 'react';
import { Navigate, useNavigate, useSearchParams } from 'react-router';
import { inviteCode, rememberInvite, withInvite } from '../auth/invite.ts';
import { signUp, useSession } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import Button from '../components/ui/Button.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Input from '../components/ui/Input.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

export default function SignUpPage() {
  const session = useSession();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const invite = inviteCode(params);
  // Kept in this browser too, in case the address loses it (Task 10).
  useEffect(() => rememberInvite(invite), [invite]);
  const [email, setEmail] = useState('');
  const [secret, setSecret] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [confirm, setConfirm] = useState(false);
  const [busy, setBusy] = useState(false);

  if (session) return <Navigate to={invite ? withInvite('/setup', invite) : '/'} replace />;

  async function submit() {
    setBusy(true);
    setError(null);
    const result = await signUp(email, secret, withInvite('/setup', invite));
    setBusy(false);
    if (result.error) {
      setError(result.error);
      return;
    }
    if (result.needsConfirmation) {
      setConfirm(true);
      return;
    }
    navigate(withInvite('/setup', invite), { replace: true });
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader
        title="Create account"
        back={
          <ButtonLink to="/" variant="ghost">
            ← Back to home
          </ButtonLink>
        }
      />
      {invite && (
        <Alert tone="info">
          You have an invite to Gear. Create an account, or sign in if you already have one (from Campsites, for
          example).
        </Alert>
      )}
      <Card>
        {confirm ? (
          <div className="space-y-3">
            {/* The same for everyone: Supabase sends nothing to an email that already has an account, and doesn't say so. */}
            <Alert tone="info">
              If this email is new to Forge Outdoors, we've sent a link to confirm it. If you already have an account, from Campsites for
              example, no email will come: sign in with that password.
            </Alert>
            <div className="flex flex-wrap items-center gap-2">
              <ButtonLink to={withInvite('/sign-in', invite)} variant="secondary">
                Sign in
              </ButtonLink>
              <ButtonLink to={withInvite('/forgot-password', invite)} variant="ghost">
                Forgot your password?
              </ButtonLink>
            </div>
          </div>
        ) : (
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void submit();
            }}
          >
            {error && <Alert tone="danger">{error}</Alert>}
            <Input label="Email" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
            <Input
              label="Password"
              type="password"
              autoComplete="new-password"
              required
              minLength={6}
              help="At least 6 characters."
              value={secret}
              onChange={(e) => setSecret(e.target.value)}
            />
            <div className="flex flex-wrap items-center gap-2">
              <Button type="submit" variant="primary" disabled={busy}>
                Create account
              </Button>
              <ButtonLink to={withInvite('/sign-in', invite)} variant="ghost">
                I already have an account
              </ButtonLink>
            </div>
          </form>
        )}
      </Card>
    </div>
  );
}
~~~

- [ ] **Step 3: Verify Task 34**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The reset check makes its own accounts and deletes them. The earlier browser checks are taken from the archived plans on `main`, with the swaps Task 33 used, and delete what they add. The line that runs sixteen of them takes several minutes: give it a time limit of 10 minutes or more, or run it in the background and read its output when it ends.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/supabase.ts src/auth/session.tsx src/pages/ForgotPasswordPage.tsx src/pages/ResetPasswordPage.tsx src/App.tsx src/pages/SignInPage.tsx src/pages/SignUpPage.tsx; do plan_match 34 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "7 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=38, Tests=1107", then "Result: PASS"   (the same suite as after Task 33)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/ forge/ docs/ package.json package-lock.json CONTEXT.md vercel.json index.html; echo "end of list"
# expect: only the line "end of list"   (front end only: no migration, test, seed, config, doc or package changes)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/reset-check.mjs <<'EOF'
// Password reset and the sign-up answer (Task 34), against the build in dist/ and the local stack. The emailed link is
// put together from the token Supabase stored, so no mail server is needed. It uses its own accounts,
// check-reset-<run>-…@gearforge.test, and deletes them and its invite at the start and at the end. Runs with a different
// CHECK_RUN (two digits) can go side by side.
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
const USER = `check-reset-${RUN}-one@gearforge.test`;
const NOBODY = `check-reset-${RUN}-nobody@gearforge.test`;
const INVITE = `CHECKresetInvite0000${RUN}`;
const clean = () => sql(`delete from gear.invite where code = '${INVITE}'; delete from auth.users where email in ('${USER}', '${NOBODY}')`);
const auth = (path, body) => fetch(`${API}/auth/v1/${path}`, { method: 'POST', headers: { apikey: KEY, 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
const works = async (email, secret) => (await auth('token?grant_type=password', { email, password: secret })).ok;
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
clean();
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
const newPage = async (viewport = { width: 1440, height: 900 }) => {
  const page = await (await browser.newContext({ viewport })).newPage();
  page.setDefaultTimeout(5000);
  return page;
};
// The page's address without any session in it.
const at = (page) => page.url().split('#')[0];
const heading = (page, name) => page.getByRole('heading', { level: 1, name, exact: true }).waitFor({ timeout: 5000 }).then(() => true, () => false);
const field = (page, name) => page.getByLabel(name, { exact: true });
const button = (page, name) => page.getByRole('button', { name, exact: true });
const link = (page, name) => page.getByRole('link', { name, exact: true });
const fits = (page) => page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth);
const status = async (page) => { await page.getByRole('status').first().waitFor({ timeout: 5000 }); return (await page.getByRole('status').first().textContent()).trim(); };
const alertText = async (page) => { await page.getByRole('alert').first().waitFor({ timeout: 5000 }); return (await page.getByRole('alert').first().textContent()).trim(); };
const landed = (page, path) => page.waitForURL((u) => u.pathname === path, { timeout: 5000 }).then(() => true, () => false);
const BAD = 'This link has expired or was already used.';
// Asks for a link on the page, and returns what the page answered and what it sent.
async function ask(page, email, invite) {
  await page.goto(`${url}/forgot-password${invite ? `?invite=${invite}` : ''}`);
  await field(page, 'Email').fill(email);
  const sent = page.waitForRequest((r) => r.url().includes('/auth/v1/recover'));
  await button(page, 'Send reset link').click();
  const redirect = new URL((await sent).url()).searchParams.get('redirect_to');
  return { answer: await status(page), redirect };
}
const emailed = (redirect) => `${API}/auth/v1/verify?token=${sql(`select recovery_token from auth.users where email = '${USER}'`)}&type=recovery&redirect_to=${encodeURIComponent(redirect)}`;
try {
  ok('the check has its own account', (await auth('signup', { email: USER, password: 'check-first' })).ok);
  sql(`insert into gear.invite (code, note) values ('${INVITE}', 'CHECK reset')`);
  const page = await newPage();

  // 1. Asking for a link.
  await page.goto(`${url}/sign-in?invite=${INVITE}`);
  await link(page, 'Forgot your password?').click();
  ok('sign-in links to it, and the invite goes along', (await heading(page, 'Forgot your password?')) && page.url() === `${url}/forgot-password?invite=${INVITE}`, at(page));
  const nobody = await ask(page, NOBODY, INVITE);
  const known = await ask(page, USER, INVITE);
  ok('an email with an account and one without get the same answer', nobody.answer === known.answer && known.answer.startsWith('If that email has a Forge Outdoors account'), `${nobody.answer} | ${known.answer}`);
  same('the link comes back to this site, with the invite', known.redirect, `${url}/reset-password?invite=${INVITE}`);
  same('asking makes no account', sql(`select count(*) from auth.users where email = '${NOBODY}'`), '0');
  const broken = await newPage();
  await broken.route('**/auth/v1/recover**', (r) => r.fulfill({ status: 429, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': '*' }, body: '{"code":429,"error_code":"over_email_send_rate_limit","msg":"email rate limit exceeded"}' }));
  await broken.goto(`${url}/forgot-password`);
  await field(broken, 'Email').fill(USER);
  await button(broken, 'Send reset link').click();
  same('too many tries says to wait', await alertText(broken), 'Too many tries. Wait a minute, then try again.');
  await broken.unroute('**/auth/v1/recover**');
  await broken.route('**/auth/v1/recover**', (r) => r.abort());
  await button(broken, 'Send reset link').click();
  await broken.getByText("The link couldn't be sent:").waitFor({ timeout: 5000 }).catch(() => {});
  ok('a request that fails says so, and never that a link is on its way', (await alertText(broken)).startsWith("The link couldn't be sent:") && (await broken.getByText('on its way').count()) === 0, await alertText(broken));

  // 2. The emailed link.
  const first = emailed(known.redirect);
  await page.goto(first);
  ok('the link opens the form, for that account', (await heading(page, 'Set a new password')) && (await page.getByText(`For ${USER}.`, { exact: true }).count()) === 1, at(page));
  ok('the page says it changes for Campsites too', (await page.getByText('It changes for Campsites too.').count()) === 1);
  let saves = 0;
  page.on('request', (r) => { if (r.method() === 'PUT' && r.url().includes('/auth/v1/user')) saves += 1; });
  await field(page, 'New password').fill('check-second');
  await field(page, 'New password again').fill('check-secnod');
  await button(page, 'Save new password').click();
  ok('two different passwords are caught before anything is sent', (await alertText(page)) === "The two passwords don't match." && saves === 0, `${saves} sent`);
  await field(page, 'New password').fill('check-first');
  await field(page, 'New password again').fill('check-first');
  await button(page, 'Save new password').click();
  await page.waitForResponse((r) => r.request().method() === 'PUT' && r.url().includes('/auth/v1/user'), { timeout: 5000 }).catch(() => {});
  await wait(300);
  ok('a password Supabase refuses keeps the form, with its reason', (await page.getByRole('alert').count()) === 1 && !(await alertText(page)).includes("don't match") && (await field(page, 'New password').count()) === 1);
  await field(page, 'New password').fill('check-second');
  await field(page, 'New password again').fill('check-second');
  await button(page, 'Save new password').click();
  ok('saving goes on to setup, signed in, with the invite', (await landed(page, '/setup')) && (await heading(page, 'Welcome to Gear')) && page.url().endsWith(`?invite=${INVITE}`), at(page));
  ok('the new password works and the old one doesn\'t', (await works(USER, 'check-second')) && !(await works(USER, 'check-first')));
  await button(page, 'Continue').click();
  ok('and the invite still works', await landed(page, '/kits/start'), at(page));

  // 3. Links that don't work.
  const stranger = await newPage();
  await stranger.goto(first);
  ok('a link used twice says so, with no form', (await heading(stranger, 'Set a new password')) && (await status(stranger)) === BAD && (await field(stranger, 'New password').count()) === 0, at(stranger));
  await stranger.goto(`${url}/reset-password?invite=${INVITE}`);
  ok('so does the page with nobody signed in', (await heading(stranger, 'Set a new password')) && (await status(stranger)) === BAD && (await field(stranger, 'New password').count()) === 0);
  same('a new link can be asked for, and the invite goes along', await link(stranger, 'Send a new link').getAttribute('href'), `/forgot-password?invite=${INVITE}`);
  const pat = await newPage();
  await pat.goto(`${url}/sign-in`);
  await field(pat, 'Email').fill('pat@gearforge.test');
  await field(pat, 'Password').fill('gearforge-pat');
  await button(pat, 'Sign in').click();
  await button(pat, 'Sign out').waitFor({ timeout: 5000 });
  await pat.goto(first);
  ok('a dead link never shows the form for someone else signed in here', (await heading(pat, 'Set a new password')) && (await status(pat)) === BAD && (await field(pat, 'New password').count()) === 0, at(pat));
  // The address a good link lands on, opened again once its session is over, and then with the connection gone.
  const part = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
  const old = `${part({ alg: 'HS256', typ: 'JWT' })}.${part({ sub: '00000000-0000-4000-8000-000000000001', exp: Math.floor(Date.now() / 1000) + 3600 })}.c2ln`;
  const stale = `${url}/reset-password#access_token=${old}&expires_in=3600&refresh_token=x&token_type=bearer&type=recovery`;
  for (const [name, drop] of [['nor does an old link whose session is over', false], ['nor does a link that couldn\'t be checked', true]]) {
    if (drop) await pat.route('**/auth/v1/user', (r) => r.abort());
    await pat.goto('about:blank');
    await pat.goto(stale);
    ok(name, (await heading(pat, 'Set a new password')) && (await status(pat)) === BAD && (await field(pat, 'New password').count()) === 0, at(pat));
  }
  await pat.unroute('**/auth/v1/user');
  await pat.goto('about:blank');
  await pat.goto(`${url}/reset-password`);
  ok('someone signed in can open the page and gets their own form', (await field(pat, 'New password').waitFor({ timeout: 5000 }).then(() => true, () => false)) && (await pat.getByText('For pat@gearforge.test.', { exact: true }).count()) === 1);

  // 4. Without an invite, on a phone, for someone already set up.
  await wait(1200);
  const phone = await newPage({ width: 390, height: 844 });
  const plain = await ask(phone, USER, null);
  same('without an invite the link has none', plain.redirect, `${url}/reset-password`);
  ok('the page fits a phone', await fits(phone));
  await phone.goto(emailed(plain.redirect));
  await field(phone, 'New password').fill('check-third');
  await field(phone, 'New password again').fill('check-third');
  ok('so does the form', await fits(phone));
  await button(phone, 'Save new password').click();
  ok('and saving goes on to My gear', (await landed(phone, '/gear')) && (await works(USER, 'check-third')), at(phone));

  // 5. Signing up while Supabase asks people to confirm their email, as the hosted project does and the local one
  // doesn't: its two answers, for a new email and for one that has an account, are given here in its place.
  const answers = [];
  for (const identities of [[{ id: 'x', provider: 'email' }], []]) {
    const up = await newPage();
    await up.route('**/auth/v1/signup**', (r) => r.fulfill({ status: 200, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': '*' }, body: JSON.stringify({ id: '00000000-0000-4000-8000-000000000001', aud: 'authenticated', role: '', email: NOBODY, app_metadata: { provider: 'email', providers: ['email'] }, user_metadata: {}, identities, created_at: '2026-12-26T00:00:00Z', updated_at: '2026-12-26T00:00:00Z' }) }));
    await up.goto(`${url}/sign-up?invite=${INVITE}`);
    await field(up, 'Email').fill(NOBODY);
    await field(up, 'Password').fill('check-first');
    await button(up, 'Create account').click();
    await up.getByText('If this email is new to Forge Outdoors').waitFor({ timeout: 5000 }).catch(() => {});
    answers.push((await up.locator('main').textContent()).trim());
    if (identities.length === 0) {
      ok('signing up says no email comes to someone who has an account', (await up.getByText('no email will come: sign in with that password.').count()) === 1);
      same('and offers sign-in and a reset, with the invite', `${await link(up, 'Sign in').getAttribute('href')} ${await link(up, 'Forgot your password?').getAttribute('href')}`, `/sign-in?invite=${INVITE} /forgot-password?invite=${INVITE}`);
    }
  }
  ok('and says the same to everyone', answers[0] === answers[1] && answers[0].includes('new to Forge Outdoors'), answers.join(' | '));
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
timeout 120 node /tmp/gf-checks/reset-check.mjs; echo "reset check exit $?"
# expect: 28 PASS lines and no FAIL line, then "reset check exit 0"   (it makes its own accounts and invite, and deletes them)
git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.13.md" | awk 'index($0, "cat > /tmp/gf-checks/v113.sed <<") { f = 1; next } f && /^EOF$/ { exit } f' > /tmp/gf-checks/v113.sed; wc -l < /tmp/gf-checks/v113.sed
# expect: 15   (the swaps Task 33 needed for the earlier checks below)
MB="$(git merge-base main HEAD)"; for x in task-v1.11.md:group-rules-check task-v1.11.md:group-check task-v1.12.md:lines-check; do n="${x#*:}"; git show "$MB:ralphloop/archive/${x%%:*}" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/householdId: 1, source: null/householdId: 1, otherTypes: [], source: null/' > "/tmp/gf-checks/$n.mjs"; timeout 300 node --experimental-strip-types --no-warnings "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done
# expect: three lines: "group-rules-check exit 0 8 0", "group-check exit 0 20 0", "lines-check exit 0 23 0"   (Task 31's and Task 32's checks, from the archived plans)
timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'" && mkdir -p /tmp/gf-checks && for n in gear-check kit-check trip-check setup-check paging-check locations-check details-check events-check logbook-check photos-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.10.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/div\.bg-gray-50\.border-y/div.bg-gray-100.border-y-2/g' -e 's/\(getByText(.Nothing logged yet\..)\)\.count()) === 1/\1.waitFor({ timeout: 10000 }).then(() => 1, () => 0)) === 1/g' -e 's/GearForge is invite-only during the beta\./Gear is invite-only during the beta./' -e 's/Welcome to GearForge/Welcome to Gear/g' -e 's/Your access to GearForge is paused/Your access to Gear is paused/' -e "s/tbody tr td:first-child')\.allTextContents/tbody tr td:first-child a').allTextContents/g" -e "s/dueRows\.first()\.locator('td')\.first()/dueRows.first().locator('td a').first()/" -e "s/\(one\|again\|three\)\.waitForURL('\*\*\/gear'/\1.waitForURL('**\/kits\/start'/" -e "s/path(\(one\|again\|three\)) === '\/gear'/path(\1) === '\/kits\/start'/" -e "s#const hrefs = await pat\.locator('tbody tr td:first-child a')#await pat.getByRole('button', { name: 'CHECK twin ×2' }).click(); &#" -e "s#Object\.assign(shown, await page\.getByRole('row')\.evaluateAll((all) => Object\.fromEntries(all\.slice(1)\.map(#while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); Object.assign(shown, await page.getByRole('row').evaluateAll((all) => Object.fromEntries(all.slice(1).filter((r) => r.querySelector('a')).map(#" -e "s#(await page\.getByRole('row')\.count()) === promised + 1#(await (async () => { while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); return page.locator('tbody tr td:first-child a').count(); })()) === promised#" -e 's/offset=1000/id=lt\\./g' -f /tmp/gf-checks/v113.sed > "/tmp/gf-checks/$n.mjs"; done; for n in gear-check kit-check trip-check setup-check paging-check locations-check details-check events-check logbook-check photos-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do timeout 400 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done; timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'"
# expect: seventeen lines: "gear-check exit 0 12 0", "kit-check exit 0 12 0", "trip-check exit 0 18 0", "setup-check exit 0 20 0", "paging-check exit 0 16 0", "locations-check exit 0 28 0", "details-check exit 1 27 1", "FAIL the standard fields come first, under no heading, then the groups in order", "events-check exit 0 17 0", "logbook-check exit 0 24 0", "photos-check exit 0 30 0", "phone-check exit 0 11 0", "needs-check exit 0 32 0", "start-check exit 0 52 0", "robin-check exit 0 18 0", "library-admin-check exit 0 43 0", "setup-again-check exit 0 20 0"   (exit code, PASS count, FAIL count, and the one expected failure of the details check, as on main; they pass only with the swaps D165, D170 and D177 list. The sort, care and look checks aren't run: they went stale on main before this task, D190)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from gear.care_task) || ',' || (select count(*) from gear.item_event) || ',' || (select count(*) from forge.item where name like '%CHECK %') || ',' || (select count(*) from gear.item_photo) || ',' || (select count(*) from storage.objects where bucket_id = 'item-photos') || ',' || (select count(*) from gear.invite where note like 'CHECK %') || ',' || (select count(*) from auth.users where email like 'check-invite-%' or email like 'check-reset-%') || ',' || (select count(*) from forge.item where lower(name) like 'check %') || ',' || (select count(*) from forge.collection where name like 'CHECK %')"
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
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/supabase.ts -e src/auth/session.tsx -e src/pages/ForgotPasswordPage.tsx -e src/pages/ResetPasswordPage.tsx -e src/App.tsx -e src/pages/SignInPage.tsx -e src/pages/SignUpPage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [ ] **Step 4: Commit Task 34**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src ralphloop/task.md
git commit -m "Task 34: Password reset, and what sign-up says"
```

**QC (for Shawn, in the browser):**
- On the live site after the deploy, with a plus address of your own: Sign in, "Forgot your password?", and send yourself a link. It comes from Forge Outdoors and opens Gear, not Campsites.
- Set a new password. You land in Gear, signed in, and the same password now works on Campsites.
- Open the same link again: "This link has expired or was already used."
- Create account with an email you already use on Campsites: the page tells you to sign in, and no email comes.

---

## Self-Review Notes (v1.14)

**How the code was checked.** The seven files were written and run in a scratch copy of `main` (`efb74db`) on a throwaway stack, and Task 34 was generated from those files. Then the committed plan was replayed there as the loop runs it: Steps 1 and 2 by their own copy commands, each step committed, and Step 3 run twice on one database, with every line compared with its expected result.

**Break-tests.** 14 changes, each built, the reset check seen to fail, and the change left out again: the bad link ignored; the address looked at in place of the client's answer; no address to come back to; the invite missing from the link; a 429 not told apart; a failed request shown as sent; two different passwords let through; Supabase's refusal ignored; the invite lost after saving; sign-in, and "Send a new link", dropping the invite; the old sign-up wording; the account not named on the form; Campsites not mentioned.

**The hosted project's answers.** The local stack doesn't ask people to confirm their email, and the hosted one does. So the planner ran the same build once on a stack with confirmation on and a local mail catcher: a new email got one mail, whose link opened setup with the invite; an email with an account got the stand-in answer (HTTP 200, no identities), no mail, and the same page; and the emailed reset link worked from the inbox to setup. This needs the phone setting to ask for confirmation too, as the hosted project's public settings show it does. With only the email one on, Supabase answers "User already registered", and the page shows that. The reset check gives the page those two answers itself (D186).

**The earlier checks.** Nineteen of the 22 give the results they gave after Task 33. The sort, care and look checks don't, and give the very same lines on `main` without this change: the owner's walk-through changes (#65, #66) made them stale. They are left out here (D190).

**Reviews.** Codex adversary round 1: no findings. Opus round 2 (Tier L): one High, two specs already on `main` that the private-details grep refuses (D191; the planner's replay had found it too); one Med, an old link that could show the form for another account signed in there, now closed and checked in two cases; and two Low. All fixed, and the plan replayed again.

**Task boundaries.** One task, front end only. Nothing in the database, the seed, the config or the packages changes. Auth pages are a kind of change this loop has built before (Tasks 3 and 10), so there is no new ratify proof run.

**Order check.** Step 1's five files need each other to build. Step 2's two only link to pages that Step 1 made, so the crawl in the gate never meets a missing page.

## Out of Scope (v1.14)

Account deletion (the next plan, D183); changing the password or email while signed in; the Auth email templates, sender and limits, which the owner sets in the dashboard (spec section 6); a message for an expired confirm-your-email link; the two database messages that say "GearForge"; any change to Campsites.
