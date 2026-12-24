# GearForge Implementation Plan (v1.11)
Tier: M — one task, a new UI feature on one page (same-name rows on My gear fold into one line); no migration, RLS, grant, auth, Edge Function or loop change.

> For the loop: `doloop.sh` makes one worker call per unchecked step, in order, inside Task N's own worktree, and opens one PR per task after the gate has passed after every ticked step and ratify has written `RATIFIED: Task N`. The gate is `supabase db reset` and `supabase test db`, the dev seed, `supabase gen types` into `src/lib/database.types.ts`, then `ralphloop/app-check.sh` (lint, typecheck, `vite build`, and a headless Chromium crawl of the build that fails on any console error).
> **v1.11, the twelfth iteration (Task 31):** Tasks 1 to 30 are done and merged. Their plan and log are archived, byte for byte, in `ralphloop/archive/task-v1.10.md` and `ralphloop/archive/activity-v1.10.md`. Global Constraints and Review Focus 1 to 30 below are carried over from that file unchanged, so a "Task N" (N up to 30), a step, or a decision they cite means that file and its decisions files. When this plan merges, the only open boxes are the 4 in Task 31, so the loop starts at Task 31 Step 1. `doloop.sh` runs it on its own, and the planner merges it after its check and a Codex gate `APPROVE`, so `chain.sh` isn't used. Task 31 folds rows on My gear that are the same thing into one line, "Antihistamine ×3", that opens to the rows. Display only: no migration, test, seed or stored data changes. Decisions: `docs/superpowers/reviews/2026-12-24-architect-decisions.md` (D161 on).
> Spec: `docs/superpowers/specs/2026-12-23-gearforge-gear-list-fold-design.md` (binding); the earlier specs are listed in `ralphloop/archive/task-v1.10.md`.

**Goal (v1.11):** On My gear, rows that are the same thing (the same name, with case and spaces at the ends ignored, the same type and the same needed state) show as one line with a count that opens to the rows. Nothing stored changes.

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

## Task 31: Fold same-name rows on My gear

Rows on My gear that are the same thing fold into one line with a count, "Antihistamine ×3", that opens to the rows (spec 2026-12-23). A first aid kit copied from the library holds its own bottle, so the same item shows once for each kit; those rows stay as they are, and only the list changes. Front-end only: no migration, test file or seed change.

**Files:** Replace `src/lib/gearFilter.ts` (`GearGroup` and `groupSameName` added at the end) and `src/pages/gear/GearListPage.tsx`.

**Interfaces:** Consumes: `GearItem` with `id`, `name`, `isActive`, `typeKey`, `typeName` and `isNeeded`, and `itemText`, `itemWeight`, `hasTypicalWeight`, `isConsumable`, `setItemNeeded` (`src/lib/items.ts`); `filterItems`, `filterQuery`, `filterParams`, `readFilter`, `shownItems`, `pageOf` (`src/lib/gearFilter.ts`, Tasks 12 and 14); `loadKitNames` (`src/lib/lists.ts`); `itemLocationPath` (`src/lib/locations.ts`, Task 16); `formatMaybeTypical` (`src/lib/weight.ts`); `Button` (its `ghost` variant), `Badge`, `Tr` and `Td`. Produces: `type GearGroup = { key: string; items: GearItem[] }` and `groupSameName(rows: GearItem[]): GearGroup[]` in `src/lib/gearFilter.ts`; nothing later uses them.

- [x] **Step 1: Write the folding into the gear filter**

`gearFilter.ts` gains `GearGroup` and `groupSameName` at its end; everything above them is unchanged. The page doesn't call it until Step 2, and the gate after this step builds it unused.

Create `src/lib/gearFilter.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { itemText, itemWeight, type GearItem } from './items.ts';

// The gear list's filter (spec 2026-11-21, section 3): a type chip, the name
// search and "Show archived", and its sort (spec 2026-11-26): a column and a
// direction. It lives in the address (?type=tent&q=pad&archived=1&sort=weight
// &desc=1&need=1), so an item's page can page through exactly the list the person
// came from, in the same order. No filter means all the active gear the person
// has, by name; showNeeded ("Still need") shows what they still need instead.
export type GearSort = 'name' | 'type' | 'brand' | 'weight';
export type GearFilter = { typeKey: string | null; search: string; showArchived: boolean; showNeeded: boolean; sort: GearSort; desc: boolean };

const SORTS: readonly GearSort[] = ['name', 'type', 'brand', 'weight'];

function readSort(value: string | null): GearSort {
  return SORTS.find((s) => s === value) ?? 'name';
}

export function readFilter(params: URLSearchParams): GearFilter {
  const typeKey = params.get('type');
  return {
    typeKey: typeKey === null || typeKey === '' ? null : typeKey,
    search: params.get('q') ?? '',
    showArchived: params.get('archived') === '1',
    showNeeded: params.get('need') === '1',
    sort: readSort(params.get('sort')),
    desc: params.get('desc') === '1',
  };
}

export function filterParams(filter: GearFilter): URLSearchParams {
  const params = new URLSearchParams();
  if (filter.typeKey !== null) params.set('type', filter.typeKey);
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

// What a column sorts by: the type's name, the brand, or the weight in grams.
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
    (i) => (filter.typeKey === null || i.typeKey === filter.typeKey) && i.name.toLowerCase().includes(needle),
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
// type, and the same needed state, so gear still needed never hides among gear
// the person has. Archived rows fold with active ones.
export type GearGroup = { key: string; items: GearItem[] };

function groupKey(item: GearItem): string {
  return [item.name.trim().toLowerCase(), item.typeKey ?? '', item.isNeeded ? 'needed' : 'have'].join('\u0000');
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

- [x] **Step 2: Write My gear's folded lines**

The rows come from `groupSameName(filterItems(...))`. A group of one is today's row, unchanged. A group of two or more is one line: its name is a ghost `Button` whose name is its visible text ("Antihistamine ×3", with the ▸ or ▾ hidden from screen readers) and whose `aria-expanded` says whether it is open; under it, the kits of all its rows, each once; then the shared type, a brand or location only when every row has the same one (else "Varies"), the total of the weights it has, and the badges. Opening it shows today's row for each piece of gear, indented, with its own link, kit line, "Got it" and badges. The open lines are kept by group key in the page's state, so a filter change keeps them open; they are not in the address.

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
        {item.isNeeded && (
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

- [x] **Step 3: Verify Task 31**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The group rules check runs `gearFilter.ts` on made-up items in Node (no database). The group check adds six pieces of gear named `CHECK bottle` (one of them `check bottle`) and two kits, `CHECK kit A` and `CHECK kit B`, to Pat's gear, and deletes them. The earlier browser checks are taken again from the archived plan on `main`, with the swaps Task 30 used and three more for folded lines (D165), and delete what they add.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/gearFilter.ts src/pages/gear/GearListPage.tsx; do plan_match 31 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "2 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+|^Result: [A-Z]+'
# expect: two lines: "Files=37, Tests=1068", then "Result: PASS"   (the same suite as after Task 30)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ forge/ src/auth/ src/lib/items.ts src/lib/lists.ts src/components/ package.json package-lock.json && echo DATABASE COMPONENTS AND PACKAGES UNCHANGED
# expect: DATABASE COMPONENTS AND PACKAGES UNCHANGED   (no migration, test, seed, data access, component or package changes)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/group-rules-check.mjs <<'EOF'
// Task 31 check: the folding rules the browser can't show, on made-up items, through the real gearFilter.ts.
import { register } from 'node:module';
// gearFilter.ts imports items.ts, which imports the Supabase client; this check needs neither, so the client is a stub.
register('data:text/javascript,' + encodeURIComponent(
  "export async function resolve(s, c, next) { if (s.endsWith('/supabase.ts')) return { url: 'data:text/javascript,export const supabase = {};', shortCircuit: true }; return next(s, c); }"));
const { groupSameName } = await import(`${process.cwd()}/src/lib/gearFilter.ts`);
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
let next = 1;
const item = (name, typeKey = 'first_aid', isNeeded = false, isActive = true) => ({ id: next++, name, isActive, typeId: 1, typeKey, typeName: typeKey, values: {}, householdId: 1, source: null, isNeeded });
// Each group as its rows' ids, groups joined by |.
const shape = (rows) => groupSameName(rows).map((g) => g.items.map((i) => i.id).join(',')).join('|');
try {
  const [a, b, c] = [item('Bottle'), item('bottle'), item('  BOTTLE  ')];
  ok('case and spaces at the ends are ignored', shape([a, b, c]) === `${a.id},${b.id},${c.id}`, shape([a, b, c]));
  const [d, e] = [item('Bottle', 'first_aid'), item('Bottle', 'other')];
  ok('another type is another group', shape([d, e]) === `${d.id}|${e.id}`, shape([d, e]));
  const [f, g] = [item('Bottle', 'first_aid', false), item('Bottle', 'first_aid', true)];
  ok('a needed row never folds into one the person has', shape([f, g]) === `${f.id}|${g.id}`, shape([f, g]));
  const [h, i] = [item('Bottle', 'first_aid', false, true), item('Bottle', 'first_aid', false, false)];
  ok('an archived row folds with an active one', shape([h, i]) === `${h.id},${i.id}`, shape([h, i]));
  const [j, k, l, m] = [item('Cup'), item('Bottle'), item('Cup'), item('Bottle')];
  ok('rows apart in the sort still fold, the group where its first row is, rows in order', shape([j, k, l, m]) === `${j.id},${l.id}|${k.id},${m.id}`, shape([j, k, l, m]));
  const [n, o] = [item('Bottle', null), item('Bottle', null)];
  ok('two rows with no type fold together', shape([n, o]) === `${n.id},${o.id}`, shape([n, o]));
  ok('a row alone is a group of one, and no rows are no groups', shape([n]) === `${n.id}` && groupSameName([]).length === 0, shape([n]));
  ok('a group keeps the very objects it was given', groupSameName([a])[0].items[0] === a);
} catch (err) {
  ok('the check ran', false, String(err?.message ?? err).split('\n')[0]);
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 60 node --experimental-strip-types --no-warnings /tmp/gf-checks/group-rules-check.mjs; echo "group rules check exit $?"
# expect: 8 PASS lines and no FAIL line, then "group rules check exit 0"   (the folding rules, through the real gearFilter.ts)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/group-check.mjs <<'EOF'
// Task 31 check: on My gear, rows that are the same thing (name, case ignored, type and needed state) fold into one line, "×N", that opens to the rows, in the production build, as Pat.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const PAT = '9ea70000-0000-4000-8000-000000000002';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const where = (page) => { const u = new URL(page.url()); return u.pathname + u.search; };
const squash = (text) => (text ?? '').replace(/\s+/g, ' ').trim();
const household = sql(`select default_household_id from forge.profile_setting where profile_id = '${PAT}'`);
// What this run makes, by id, kept in a file as it goes (D168): the end deletes exactly those rows, and a run that
// stopped half way leaves the file, so the next run deletes that run's rows first. A row is deleted only if it has
// one of those ids and still carries this check's name in Pat's household, so an id a database reset gave to
// other gear is never touched.
const IDS = '/tmp/gf-checks/group-check-ids.json';
const made = { items: [], kits: [] };
const remember = () => writeFileSync(IDS, JSON.stringify(made));
const drop = (ids) => {
  if (ids.items.length > 0) sql(`delete from forge.item where household_id = ${household} and lower(name) = 'check bottle' and id in (${ids.items.map(Number).join(',')})`);
  if (ids.kits.length > 0) sql(`delete from forge.collection where household_id = ${household} and name in ('CHECK kit A', 'CHECK kit B') and id in (${ids.kits.map(Number).join(',')})`);
};
if (existsSync(IDS)) {
  drop(JSON.parse(readFileSync(IDS, 'utf8')));
  rmSync(IDS);
}
// Six pieces of gear named CHECK bottle (one in lower case): three first aid that Pat has (a, b, c), one archived (d),
// one of another type (e) and one Pat still needs (f). a and c are in CHECK kit A, b in CHECK kit B.
const add = (name, type, brand, grams) => {
  const id = sql(`insert into forge.item (household_id, name) values (${household}, '${name}') returning id`);
  made.items.push(id);
  remember();
  sql(`insert into forge.item_type (item_id, type_id, is_primary) select ${id}, t.id, true from forge.type t where t.key = '${type}'`);
  if (brand !== null) sql(`insert into forge.item_trait (item_id, trait_id, value_text) select ${id}, t.id, '${brand}' from forge.trait t where t.key = 'brand'`);
  if (grams !== null) sql(`insert into forge.item_trait (item_id, trait_id, value_num) select ${id}, t.id, ${grams} from forge.trait t where t.key = 'weight'`);
  return id;
};
let a, b, c, d, e, f;

const rows = (page) => page.locator('tbody tr');
const btn = (page) => page.getByRole('button', { name: /^check bottle ×\d+$/i });
const group = (page) => page.locator('tbody').getByRole('button', { name: /^check bottle ×\d+$/i });
const links = (page) => page.locator('tbody tr td:first-child a').evaluateAll((as) => as.map((x) => new URL(x.href).pathname));
const cells = (row) => row.locator('td').allTextContents().then((all) => all.map(squash));
// The number of rows once it is n (a click shows at once; this allows a moment), or what it is after 5 s.
async function rowsBecome(page, n) {
  let count = 0;
  for (let i = 0; i < 25; i++) {
    count = await rows(page).count();
    if (count === n) break;
    await page.waitForTimeout(200);
  }
  return count;
}
async function open(page, path) {
  await page.goto(`${url}${path}`);
  await page.getByRole('table').waitFor({ timeout: 10000 });
}
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  a = add('CHECK bottle', 'first_aid', 'Acme', 20);
  b = add('CHECK bottle', 'first_aid', 'Acme', 30);
  c = add('check bottle', 'first_aid', null, null);
  d = add('CHECK bottle', 'first_aid', 'Acme', 40);
  e = add('CHECK bottle', 'other', null, 10);
  f = add('CHECK bottle', 'first_aid', null, 5);
  sql(`update forge.item set is_active = false where id = ${d}`);
  sql(`insert into gear.item_need (item_id) values (${f})`);
  const kit = (name) => {
    const id = sql(`insert into forge.collection (household_id, collection_type_id, name) select ${household}, id, '${name}' from forge.collection_type where key = 'kit' returning id`);
    made.kits.push(id);
    remember();
    return id;
  };
  const kitA = kit('CHECK kit A');
  const kitB = kit('CHECK kit B');
  sql(`insert into forge.item_collection (item_id, collection_id, quantity) values (${a}, ${kitA}, 1), (${c}, ${kitA}, 1), (${b}, ${kitB}, 1)`);
  const pat = await (await browser.newContext()).newPage();
  await pat.goto(`${url}/sign-in`);
  await pat.getByLabel('Email').fill('pat@gearforge.test');
  await pat.getByLabel('Password').fill('gearforge-pat');
  await pat.getByRole('button', { name: 'Sign in' }).click();
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  ok('Pat\'s 27 seeded items stay a row each; only the bottles fold', (await rowsBecome(pat, 29)) === 29 && (await links(pat)).length === 28 &&
    (await group(pat).count()) === 1 && (await pat.locator('tbody button[aria-expanded]').count()) === 1, `${await rows(pat).count()} ${(await links(pat)).length}`);

  await open(pat, '/gear?q=check%20bottle');
  let count = await rowsBecome(pat, 2);
  const line = rows(pat).filter({ has: btn(pat) });
  ok('the three first aid bottles Pat has are one line, the other type its own row', count === 2 && (await group(pat).count()) === 1 &&
    /^▸ check bottle ×3$/i.test(squash(await group(pat).textContent())), `${count} ${squash(await group(pat).textContent().catch(() => ''))}`);
  ok('the line starts closed', (await group(pat).getAttribute('aria-expanded')) === 'false');
  const shown = await cells(line);
  ok('it names each kit once, in order', shown[0].endsWith('in CHECK kit A, CHECK kit B'), shown[0]);
  ok('type is the shared one, brand says Varies, location the shared blank', shown[1] === 'First aid' && shown[2] === 'Varies' && shown[3] === '—', shown.slice(1, 4).join(' | '));
  ok('weight is the total of those that have one (50 g)', shown[4] === '1.8 oz', shown[4]);
  ok('it carries no weight, but not archived or consumable', shown[5] === 'no weight', shown[5]);
  const other = rows(pat).filter({ hasNot: btn(pat) });
  ok('a group of one is today\'s row: its own link, no button', (await links(pat)).join(',') === `/gear/${e}` &&
    (await other.locator('button').count()) === 0 && (await cells(other))[1] === 'Other', (await links(pat)).join(','));

  await group(pat).click();
  count = await rowsBecome(pat, 5);
  const hrefs = await links(pat);
  ok('opening it shows its three rows, each with its own link', count === 5 && (await group(pat).getAttribute('aria-expanded')) === 'true' &&
    [...hrefs].sort().join(',') === [`/gear/${a}`, `/gear/${b}`, `/gear/${c}`, `/gear/${e}`].sort().join(','), `${count} ${hrefs.join(',')}`);
  const kitOf = async (id) => squash(await pat.locator(`tbody tr:has(a[href^="/gear/${id}?"]) td:first-child`).textContent());
  ok('each row keeps its own kit line', (await kitOf(a)).endsWith('in CHECK kit A') && (await kitOf(b)).endsWith('in CHECK kit B') && (await kitOf(c)).endsWith('in CHECK kit A'),
    `${await kitOf(a)} | ${await kitOf(b)} | ${await kitOf(c)}`);
  ok('the rows come right under their line', (await rows(pat).nth(0).locator('button[aria-expanded]').count()) === 1 &&
    (await rows(pat).nth(1).locator('a').count()) === 1 && (await rows(pat).nth(3).locator('a').count()) === 1, '');

  await pat.getByRole('checkbox', { name: 'Show archived' }).check();
  count = await rowsBecome(pat, 6);
  ok('Show archived folds the archived bottle in, keeps the line open, and says 1 archived', count === 6 && /^▾ check bottle ×4$/i.test(squash(await group(pat).textContent())) &&
    (await group(pat).getAttribute('aria-expanded')) === 'true' && (await cells(rows(pat).filter({ has: btn(pat) })))[5] === 'no weight1 archived', `${count} ${(await cells(rows(pat).filter({ has: btn(pat) })))[5]}`);
  ok('and its weight joins the total (90 g)', (await cells(rows(pat).filter({ has: btn(pat) })))[4] === '3.2 oz', (await cells(rows(pat).filter({ has: btn(pat) })))[4]);
  await pat.getByRole('checkbox', { name: 'Show archived' }).uncheck();
  await rowsBecome(pat, 5);

  await group(pat).press('Enter');
  count = await rowsBecome(pat, 2);
  ok('the keyboard closes it again', count === 2 && (await group(pat).getAttribute('aria-expanded')) === 'false', `${count}`);
  await group(pat).press(' ');
  count = await rowsBecome(pat, 5);
  ok('and opens it', count === 5 && (await group(pat).getAttribute('aria-expanded')) === 'true', `${count}`);

  await open(pat, '/gear?q=check%20bottle&type=first_aid&sort=weight&desc=1');
  count = await rowsBecome(pat, 1);
  ok('a type chip and a sort by weight keep the line whole', count === 1 && /^▸ check bottle ×3$/i.test(squash(await group(pat).textContent())), `${count}`);
  for (const sort of ['type', 'brand']) {
    await open(pat, `/gear?q=check%20bottle&sort=${sort}`);
    count = await rowsBecome(pat, 2);
    ok(`sorting by ${sort} keeps it one line`, count === 2 && (await group(pat).count()) === 1, `${count}`);
  }

  await open(pat, '/gear?q=check%20bottle&need=1');
  count = await rowsBecome(pat, 1);
  ok('Still need shows the needed bottle as its own row, never folded with the ones Pat has', count === 1 && (await group(pat).count()) === 0 &&
    (await links(pat)).join(',') === `/gear/${f}` && (await pat.getByRole('button', { name: 'Got it: CHECK bottle' }).count()) === 1, `${count} ${(await links(pat)).join(',')}`);

  await open(pat, '/gear?q=check%20bottle');
  await group(pat).click();
  await rowsBecome(pat, 5);
  await pat.locator(`tbody a[href^="/gear/${b}?"]`).click();
  await pat.getByRole('heading', { level: 1, name: 'CHECK bottle' }).waitFor({ timeout: 10000 });
  const pager = squash(await pat.getByRole('group', { name: 'Previous and next' }).textContent({ timeout: 10000 }));
  ok('a row\'s link opens its own item, and paging still counts every row', where(pat) === `/gear/${b}?q=check+bottle` && /\bof 4\b/.test(pager), `${where(pat)} ${pager}`);
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
  drop(made);
  rmSync(IDS, { force: true });
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 300 node /tmp/gf-checks/group-check.mjs; echo "group check exit $?"
# expect: 20 PASS lines and no FAIL line, then "group check exit 0"   (as Pat; it deletes what it adds)
timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'" && mkdir -p /tmp/gf-checks && for n in gear-check kit-check trip-check setup-check paging-check sort-check locations-check details-check events-check care-check logbook-check photos-check look-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do git show "$(git merge-base main HEAD):ralphloop/archive/task-v1.10.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' | sed -e 's/div\.bg-gray-50\.border-y/div.bg-gray-100.border-y-2/g' -e 's/\(getByText(.Nothing logged yet\..)\)\.count()) === 1/\1.waitFor({ timeout: 10000 }).then(() => 1, () => 0)) === 1/g' -e 's/GearForge is invite-only during the beta\./Gear is invite-only during the beta./' -e 's/Welcome to GearForge/Welcome to Gear/g' -e 's/Your access to GearForge is paused/Your access to Gear is paused/' -e "s/tbody tr td:first-child')\.allTextContents/tbody tr td:first-child a').allTextContents/g" -e "s/dueRows\.first()\.locator('td')\.first()/dueRows.first().locator('td a').first()/" -e "s/\(one\|again\|three\)\.waitForURL('\*\*\/gear'/\1.waitForURL('**\/kits\/start'/" -e "s/path(\(one\|again\|three\)) === '\/gear'/path(\1) === '\/kits\/start'/" -e "s#const hrefs = await pat\.locator('tbody tr td:first-child a')#await pat.getByRole('button', { name: 'CHECK twin ×2' }).click(); &#" -e "s#Object\.assign(shown, await page\.getByRole('row')\.evaluateAll((all) => Object\.fromEntries(all\.slice(1)\.map(#while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); Object.assign(shown, await page.getByRole('row').evaluateAll((all) => Object.fromEntries(all.slice(1).filter((r) => r.querySelector('a')).map(#" -e "s#(await page\.getByRole('row')\.count()) === promised + 1#(await (async () => { while (await page.locator('tbody button[aria-expanded=\"false\"]').count() > 0) await page.locator('tbody button[aria-expanded=\"false\"]').first().click(); return page.locator('tbody tr td:first-child a').count(); })()) === promised#" > "/tmp/gf-checks/$n.mjs"; done; for n in gear-check kit-check trip-check setup-check paging-check sort-check locations-check details-check events-check care-check logbook-check photos-check look-check phone-check needs-check start-check robin-check library-admin-check setup-again-check; do timeout 400 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; grep '^FAIL' "/tmp/gf-checks/$n.log" | sed 's/ (.*//'; done; timeout 60 psql "$DATABASE_URL" -X -q -c "delete from gear.invite where note in ('CHECK one', 'CHECK two', 'CHECK three'); delete from auth.users where email like 'check-invite-%@gearforge.test'"
# expect: twenty-one lines: "gear-check exit 0 12 0", "kit-check exit 0 12 0", "trip-check exit 0 18 0", "setup-check exit 0 20 0", "paging-check exit 0 16 0", "sort-check exit 0 20 0", "locations-check exit 0 28 0", "details-check exit 1 27 1", "FAIL the standard fields come first, under no heading, then the groups in order", "events-check exit 0 17 0", "care-check exit 1 25 1", "FAIL an item with no care tasks says so, and Care comes before History", "logbook-check exit 0 24 0", "photos-check exit 0 30 0", "look-check exit 0 29 0", "phone-check exit 0 11 0", "needs-check exit 0 32 0", "start-check exit 0 52 0", "robin-check exit 0 18 0", "library-admin-check exit 0 43 0", "setup-again-check exit 0 20 0"   (exit code, PASS count, FAIL count, and the one expected failure each of the details and care checks, as on main; the paging, start and robin checks pass only with D165's swaps)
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
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/gearFilter.ts -e src/pages/gear/GearListPage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 4: Commit Task 31**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src ralphloop/task.md
git commit -m "Task 31: Fold same-name rows on My gear into one line"
```

**QC (for Shawn, in the browser):**
- On My gear, with gear set up from kits that hold first aid kits: Antihistamine shows once, "▸ Antihistamine ×3", with the first aid kits listed under it. River map, in two kits but one piece of gear, is a plain row as before.
- Click the line, or Tab to it and press Enter: it shows ▾ and three indented rows, each with its own kit and link. Click again: it closes.
- With a line open, tick Show archived: it stays open. Brand or Location say "Varies" when the rows differ; Weight is the total.
- Tick Still need: what you still have to get is never folded into what you have.

---

## Self-Review Notes (v1.11)

*(Architect's draft, 2026-12-24. Plan v1.10 is archived byte for byte in `ralphloop/archive/task-v1.10.md`; Global Constraints and Review Focus 1 to 30 are carried over from it unchanged. New: the title, the header, the tier, Review Focus 31, Task 31 and these notes.)*

**How the code was checked.** Both files in Task 31 were written and run in a scratch copy of the repository at `main` (`06f92d2`, v1.10 complete), and the Task 31 section was generated from those files, so each block is the tested file byte for byte.
- **On a throwaway Supabase stack** on the loop server (its own `project_id`, ports 55531 to 55538; the scratch copy refuses a Supabase command unless its configuration names that stack).
- **The plan as the loop runs it:** this plan committed on a scratch `main` (the archive checked byte-identical to `main`'s `task.md`), a task branch, both files extracted from the plan, then Step 3 run in the worker image, twice, on one database without a reset between. Both runs gave exactly the expected results: 18 of 18 commands, including the group rules check (8 of 8), the group check (20 of 20), 1068 pgTAP tests, and the regression line (every earlier check as after Task 30, plus the setup-again check), with nothing left behind.
- **Step 1 on its own** builds: `groupSameName` is exported and not yet called.

**Break-tests: the group rules check.** Each change was made in `gearFilter.ts`, the rules check rerun and seen to fail, and the change undone (failures out of 8): the name not lower-cased, 1; not trimmed, 1; the type left out of the key, 1; the needed state left out, 1; only neighbours folding, 1; archived rows kept apart, 1.

**Break-tests: the group check.** Each change was built, the group check rerun and seen to fail, and the change undone (failures out of 20): the weight of the first row instead of the total, 2; a kit named once per row, 1; open rows without their links, 2; no `aria-expanded`, 7; "archived" instead of "1 archived", 1; the first row's brand instead of "Varies", 1; no "Got it", 1; a group of one folded too, 3; the open lines forgotten on a filter change, 3; no "no weight" badge on the line, 2.

**Why the needed state is in the key.** "Still need" and the gear a person has never share the list today (`shownItems`), so the browser can't show a needed row folding into one the person has. The rules check covers it on made-up rows, so a later filter change can't fold them without a failure.

**The regression line.** Task 30's line, reading the archived plan, with the setup-again check added and three swaps (D165). Without them, on Task 31's app: the paging check's "two items with the same name are listed by id" fails (the two twins are one closed line), the start check's "and the number links to the list of them" counts 24 rows for 25 needed things (two first aid items fold), and the robin check stops when a closed line has no link. With them, each passes, and every other check gives Task 30's results, with the same one known failure each in the details and care checks.

**What the checks cover (spec "Checking it").**
- Antihistamine-like rows once, "×3", with each kit once; a plain row unchanged: group check cases 2, 4 and 8.
- Opening shows each row with its own kit and link, which opens its own item: cases 9 to 11 and 20.
- Search, the type chip and every sort keep the group: cases 2 and 16 to 18 (name, weight, type, brand); Still need keeps needed gear apart: case 19, and the rules check.
- Show archived folds an archived row in and says "1 archived": cases 12 and 13.
- Different brands say "Varies", and the weight is the total: cases 5, 6 and 13.
- The database suite and the earlier browser checks: Step 3's `pg_prove` line and the regression line.
- Keyboard and `aria-expanded`: cases 3, 9, 14 and 15.

**Cleanup (plan adversary F1, rounds 1 and 2; Codex gate round 1 on D168).** The group check first deleted its fixture names anywhere, then only in Pat's household; the gate ruled (D168) that it delete only what the run made. It now writes each id it makes to `/tmp/gf-checks/group-check-ids.json` as it goes, deletes exactly those rows (in Pat's household) at the end, and, if a run stopped half way and left the file, deletes that run's rows first. Its gear and kits are made inside the `try`, so a failure part way through setup still cleans up. Tested on the scratch stack: 20 of 20 twice with no file left; a `CHECK bottle` already in Pat's household survives a run; rows listed in a left-over file are deleted by the next run, which then passes 20 of 20. **Gate round 2:** a database reset between runs can give a left-over id to other gear, so a row is deleted only if it has a tracked id **and** still carries the check's name (`CHECK bottle` in any case, or `CHECK kit A` / `CHECK kit B`) in Pat's household. Tested: a left-over file naming Pat's seeded Headlamp and his first kit leaves both in place, and the run passes 20 of 20.

**Task boundaries.** One task: the two files change together and nothing else depends on them. No migration, test file or seed change, so no ratify proof run (Tier M).

**Order check.** `groupSameName` comes in Step 1, before Step 2 uses it; the gate after Step 1 builds the app with it unused.
