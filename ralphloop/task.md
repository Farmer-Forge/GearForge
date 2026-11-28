# GearForge Implementation Plan (v1, v1.1, v1.2, v1.3, then v1.4)

> For the loop: `doloop.sh` makes one worker call per unchecked step, in order, inside Task N's own worktree, and opens one PR per task after the gate has passed after every ticked step and ratify has written `RATIFIED: Task N`. The gate is `supabase db reset` and `supabase test db`, the dev seed, `supabase gen types` into `src/lib/database.types.ts`, then `ralphloop/app-check.sh` (lint, typecheck, `vite build`, and a headless Chromium crawl of the build that fails on any console error). Task 1 is manual infrastructure, checked off by hand; `doloop.sh` refuses it. **Tasks 2 and 3 run with `doloop.sh` only, one at a time, and Task 3 by hand with `ralphloop/ratify-proof.md` (ratify's proof run); `chain.sh` starts at Task 4,** because it has no way to stop before Task 3. **ForgeDB v0.2.0's files land on `main` after Task 3 merges and before Task 4 starts, never while a task is open** (decisions file, D1). Task 4 Step 1 blocks if the proof isn't recorded (and says how to recover), or if ForgeDB v0.2.0's files aren't on `main` byte for byte.
> **v1.1, the second iteration (Tasks 9 to 13):** Tasks 1 to 8 are done and merged; `doloop.sh` and `chain.sh` start at Task 9, the first task with an unticked step. `chain.sh` may run Tasks 9 to 13 unattended. Task 9 is the database (invites, the beta gate on first-time setup, suspend, the admin functions); Task 10 the invite-only setup and the paused page; Task 11 the admin area; Task 12 paging through gear; Task 13 the README and a full regression pass. Between Task 9 and Task 10 merging, first-time setup on `main` doesn't work (the client insert is gone and the app doesn't call `gear.redeem_invite` yet); nobody sets up during the chain. Decisions: `docs/superpowers/reviews/2026-11-21-architect-decisions.md`.
> **v1.2, the third iteration (Task 14):** Tasks 1 to 13 are done and merged; `doloop.sh` starts at Task 14, the first task with an unticked step, and runs it on its own (Shawn QCs and merges it). Task 14 sorts My gear by name, type, brand or weight from the column headers, with the sort in the address next to the filter, so paging follows it. It is front-end only: no migration, no test file, no seed change. Decisions: `docs/superpowers/reviews/2026-11-26-architect-decisions.md`.
> **v1.3, the fourth iteration (Task 15):** Tasks 1 to 14 are done and merged; `doloop.sh` starts at Task 15, the first task with an unticked step, and runs it on its own (the planner merges it). Task 15 adds purchase, condition, expiry and size details to gear as traits, in three groups each offered by the types it fits, with a pick-list for condition and lengths shown in the person's unit. It adds one migration (vocabulary rows and a replaced `gear.admin_add_type`) and one test file, and replaces two of GearForge's own tests in one assertion each (Global Constraints 4). Decisions: `docs/superpowers/reviews/2026-11-27-architect-decisions.md`.
> **v1.4, the fifth iteration (Task 16):** Tasks 1 to 15 are done and merged; `doloop.sh` starts at Task 16, the first task with an unticked step, and runs it on its own (the planner merges it). Task 16 adds storage locations: a location is a collection of a new type `location`, nested like any collection, and an item's location is its one `item_collection` link to one, so ForgeDB doesn't change. A Locations page, a Location picker on the gear form and a Location column on My gear use two new `security invoker` functions. Decisions: `docs/superpowers/reviews/2026-11-28-architect-decisions.md`.
> Spec: `docs/superpowers/specs/2026-11-15-gearforge-design.md` (binding), and for v1.1 `docs/superpowers/specs/2026-11-21-gearforge-v1.1-admin-design.md` (binding), and for v1.2 `docs/superpowers/specs/2026-11-26-gearforge-gear-sort-design.md` (binding), and for v1.3 `docs/superpowers/specs/2026-11-27-gearforge-gear-details-design.md` (binding), and for v1.4 `docs/superpowers/specs/2026-11-28-gearforge-storage-locations-design.md` (binding). Conventions: `forge/db-conventions.md` with its GearForge additions (binding for SQL). Look: `docs/superpowers/Design.md` and `docs/superpowers/style-task.md` (binding for UI). Glossary: `CONTEXT.md`. Decisions: `docs/superpowers/reviews/2026-11-15-architect-decisions.md`.

**Goal:** Build GearForge v1 on ForgeDB v0.2.0: sign-in and first-time setup, a gear list, kits, and trips with check-off and weights, in a dense React and TypeScript app over Supabase. Everything app-specific lives in the `gear` schema and the app; ForgeDB's files stay byte for byte, and nothing goes in `public`.

**Goal (v1.1):** Let Shawn run a beta: one-time invite links gate first-time setup, and an admin area shows a report, the users (make or remove admin, suspend), the invites and the gear types, with counts and dates only, never anyone's gear. Previous and Next on an item's page page through the gear list it came from.

**Goal (v1.2):** Sort My gear by name, type, brand or weight from the column headers, ascending or descending, with blanks last, and keep that sort while paging through gear and coming back to the list.

**Goal (v1.3):** Let a gear record hold its purchase details, condition, expiry date, size and material, and a manual link, each offered only by the gear types it fits, under its own heading on the gear form.

**Goal (v1.4):** Answer "where is this piece of gear?" and "what is in this place?": nested storage locations, each item in at most one, on a Locations page, a picker on the gear form and a column on My gear.

## Global Constraints

1. **Read first.** Every SQL step: `forge/db-conventions.md` (with its GearForge additions) and the spec (v1.1 tasks: both specs). Every UI step: `docs/superpowers/style-task.md` and `docs/superpowers/Design.md`. All UI copy uses `CONTEXT.md`'s words: gear, item, type, kit, trip, list entry, quantity, worn, consumable, archived, ticked, tick all, base weight. The UI never says "household" or "collection" (the UI-words grep, rule 11).
2. **Write files exactly as given.** Every file in this plan is given in full, after a line "Create `<path>` with exactly this content". Create it with exactly that content; never add, drop or "improve" anything. If a previous call left a partial file, overwrite it. A later step may give a new full version of a file an earlier step wrote; the newer one wins. Each task's Verify runs the **plan-match check** on every file the task gives: it compares the file on disk with the last block this task gives for it **in the plan as it was on `main` where the task branched** (`git merge-base main HEAD`), so an edit to the worktree's own `task.md` can't make a changed file match. It prints `MATCH <path>` or `DIFFERS <path>`:
   ```bash
   plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; };
   ```
3. **No latitude, on any file.** If the gate or a Verify command fails: re-read the step and rewrite its files with exactly the plan's content (a transcription slip is the usual cause). If every file already prints `MATCH` and it still fails, append a line starting `BLOCKED:` to `ralphloop/activity.md` saying which step, which command and the error, and stop. Never fix a migration, the seed, a test, TypeScript, CSS or a config file differently from the plan, and never edit a file the plan doesn't give. A quiet fix ships unread in chain mode.
4. **Tests are never weakened.** Never edit, rename or delete an existing file in `supabase/tests/`, never lower a `plan(n)`, never change an expected value. A task's own new test files are written exactly as given, once. **The one exception (v1.1, decisions file D1 and D26):** Task 9 replaces four of GearForge's own tests with the full versions it gives: `01000_gear_conventions.test.sql` (test 9 names the only gear functions that may be `security definer`, and new tests 16 to 19 hold those to their checks and grants; 15 tests become 19), `01100_profile_setting.test.sql` (test 4 becomes "a person cannot insert their own setting", because setup now goes through `gear.redeem_invite`; the owner makes the fixture rows; still 19 tests, and tests 12 and 13 unchanged), and `01300_list_contents.test.sql` and `01400_save_item.test.sql` (one fixture statement each, which sets their two users up, because the gear functions now refuse anyone not set up; no assertion changes). Writing them is not a broken rule: don't log `BLOCKED:` for it, and ratify must not reject it, as long as plan-match prints `MATCH` for all four. No other existing test file may change, and these four never change again. **The v1.3 exception (decisions file, D46):** Task 15 replaces two more of GearForge's own tests with the full versions it gives, because each asserted that a type offers exactly the four standard fields: `01200_gear_vocabulary.test.sql` (test 4 now looks only at sort orders 1 to 4) and `01700_admin_types.test.sql` (test 3 expects the 11 fields a new type now gets). Each changes in that one assertion and its header comment, and keeps its `plan()` count (6 and 17). The same rules apply: plan-match must print `MATCH` for both, don't log `BLOCKED:` for writing them, ratify must not reject them, and no other existing test may change.
5. **Migrations are applied by the gate, not by hand.** Workers have `psql` and `pg_prove` but no Supabase CLI and no Docker. To check a migration a step has just written, apply only that file inside a transaction that rolls back (`{ echo 'begin;'; cat <file>; echo 'rollback;'; } | psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -X -q`). After the gate, `$DATABASE_URL` holds this branch's migrations plus the seed; Verify steps read it and undo what they change.
6. **Order, and the generated types.** Inside a task: migrations first, then the tests that need them, because the gate runs `supabase test db` after every step. `src/lib/database.types.ts` is written by the gate (`supabase gen types typescript --local --schema public,forge,gear`) after every ticked step, and committed with the checkpoint: **never create or edit it.** Its types for a new table or function appear only after the gate has run on the step that creates it, so app code that uses them comes in a later step (this plan is ordered that way).
7. **ForgeDB files are never edited** (ADR 0002). Every migration named before `20261117000000` and the tests `00000` to `00700` come from ForgeDB v0.2.0 (tag `v0.2.0`, commit `331fe24`) and stay byte-identical to it; Task 4 Step 1 and Task 8's Verify check their sha256 values. GearForge's migrations start at `20261117000000` and its tests at `01000`. A task never edits a migration or test that an earlier task created: it only adds files (the `existing migrations and tests untouched` check). The v0.2.0 files are copied onto `main` by the planner after Task 3 merges and before Task 4 starts, never while a task is open. **v1.1:** `main` now has ForgeDB **v0.2.1** (tag `v0.2.1`, commit `e5b9203`: v0.2.0 plus `20261116000400_make_is_current_user_admin_use_is_app_admin.sql` and test `00800`), 32 files; Tasks 9 and 13 check their sha256 values (counts 15 and 17). v1.1 migrations start at `20261121000100`, its tests at `01500`. **v1.3:** its migration is `20261127000100`, its test `01900`. **v1.4:** its migration is `20261128000100`, its test `02000`.
8. **Never touch** `supabase/config.toml` (the gate refuses a changed one), anything under `ralphloop/` except ticking boxes in `ralphloop/task.md` and appending to `ralphloop/activity.md`, `src/lib/database.types.ts`, any `.env` file, or any hosted Supabase project. Never call `mcp__claude_ai_Supabase__*` tools, `supabase link`, `db push` or `functions deploy`. **`npm install` runs exactly once, in Task 2 Step 1**, where it writes `package-lock.json`; after that, `package.json` changes only where a step gives it, and nobody adds a package.
9. **Errors the model raises:** access refused is `42501`; an integrity rule broken (a kit inside itself, a bad `weight_unit`, a quantity under 1) is `23514`; vocabulary in use is `23503`; a bad argument to a check-off function is `22023`. Tests assert these codes. The app shows a plain sentence for the cycle case (`23514` from "+ Kit") and the database's message otherwise. **v1.1:** an admin function called by anyone but an app admin, a suspended caller of a gear function, a caller who never finished setup, an invite that is missing, used or revoked, and an admin changing their own admin or suspended flag are all `42501`; removing the last admin, suspending an admin and making a suspended person an admin are `23514`; a bad argument to an admin function (an unknown person or type, a blank name) is `22023`; a type key already taken is `23505`. Setup shows the invite-only message for `42501`.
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
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
    ```
12. **Worker-only steps.** A step whose title starts "Worker only:" checks the repository before the task's files exist (Task 4 Step 1). **Ratify skips those steps**: afterwards `ralphloop/activity.md` is hidden from ratify, so they can't be re-run. The checks that still hold afterwards are repeated in the task's Verify.
13. **The allowed dev-only passwords.** `forge/db-conventions.md` and spec section 2 forbid passwords in `supabase/`, `docs/` and the README. The one exception (Shawn, spec section 10): the local seed's three `.test` users and their dev-only passwords `gearforge-admin`, `gearforge-pat` and `gearforge-sam`, bcrypt-hashed with `extensions.crypt` in `supabase/seed.sql` (Task 3), listed in the README (Task 8) and used by the loop's console check and this plan's browser checks. They are written so the private-details grep stays clean (never `password =` or `password:`). Writing them is not a broken rule: don't log `BLOCKED:` for it, and ratify must not reject it. Any other password, key or secret is still forbidden.
14. **Every command finishes on its own.** Wrap anything that could hang in `timeout`. Run nothing that listens or waits for input: no `vite` dev server, no `npm run dev`, no `tail -f`.
15. **Tick only your own step.** When you check off a step, change only that step's own line in `ralphloop/task.md`, in the current task's section. Every step line in this file is unique, so never use a replace-all edit or a `sed` that could match another line.
16. **The app's contract with the loop.** `package.json` has the scripts `lint`, `typecheck` and `build`. Vite reads `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` from `.env.local`, which `app-check.sh` and `review.sh` write and git ignores. The sign-in page is `/sign-in`, and supabase-js keeps its session in its default storage. The console check crawls `<a href>` links from `/`, signed out and as each dev user, and fails on any console error, so: navigation is always a link (`ButtonLink` or react-router's `Link`, never a button that calls `navigate()` to reach a page); sign-out is a Button labelled "Sign out"; reads by id use `.maybeSingle()` (`.single()` on no rows is an HTTP 406, which the browser logs as an error); and nothing selects `*` from `public.profile` (`is_admin` is hidden, so it is refused). **v1.1:** the admin pages are reached by links only (Nav's Admin link, for admins, then three ButtonLinks on `/admin`), so the admin's crawl reaches all four; Pat's and Sam's crawls never see `/admin`.
17. **Where data access lives.** Every Supabase call is in `src/lib/*.ts` or `src/auth/*.ts`; pages and components call those functions. List entries, worn settings and trip dates are written with insert, update or delete, **never an upsert**: ForgeDB grants no update on key columns, and an API upsert updates every column it sends. Ticks go through `forge.set_item_checked`, one row at a time; nothing calls `forge.set_collection_checked` (spec section 7). An item is saved with one call to `gear.save_item` (Task 4), which writes its name, type and trait values in one transaction under the caller's row level security. **v1.1:** first-time setup is one call to `gear.redeem_invite` (never an insert into `gear.profile_setting`), and the admin pages call only the `gear.admin_*` functions, all from `src/lib/admin.ts`. **v1.4:** the gear form saves an item with one call to `gear.save_item_with_location` (Task 16), which calls `gear.save_item` and sets the item's one location in the same transaction; locations are added, renamed and moved with `gear.save_location`, and deleted directly, like kits; all from `src/lib/locations.ts` and `src/lib/items.ts`.
18. **v1.1: definer functions, and no service role.** A `gear` function may be `security definer` only if `01000` test 9 names it; each admin one starts with `forge_private.is_app_admin()` and then the suspended check, before anything else (`01000` tests 16 and 17), and `execute` goes to `authenticated` only. Nothing uses Supabase's service role: no `service_role` key and no `auth.admin` call anywhere in `src/` (the service-role grep in each v1.1 Verify). The admin sees counts, dates, flags, emails and display names, never an item, kit or trip name (`01800`).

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

24. **Gear in two locations, a location in the wrong place, or another household's locations (Task 16):** `gear.save_item_with_location` removes the item's location links before adding one, inside `gear.save_item`'s transaction (`02000` 20 and 21: never two), and leaves its kit and trip links alone (22); it refuses anything that isn't a location the caller can see (23, 29). `gear.save_location` refuses a parent that isn't a location (17, 27) and a location the caller can't see (28), and ForgeDB's cycle check refuses a move into itself or its insides (13, 14). Both are `security invoker`, so ForgeDB's RLS decides (`01000` test 9 lists the only definer functions), and both refuse suspended and never-set-up callers (31 to 33). The delete warning counts only kits and trips. In the browser, the locations check moves, renames, deletes and sets locations and reads the database each time, and Sam sees none of Pat's. Break-tested: keeping the old location, a kit taken as a location, the kit link removed, the parent unchecked and the refusals removed fail 2, 2, 1, 2 and 2 of `02000`; in the browser, the warning counting the location, Move offering a location's insides, the list showing the name instead of the path, and the form forgetting the location each fail 1 case.

## Task 1: Manual infrastructure (done by hand, before the loop)

- [x] **Step 1: The first commit on `main`: README, `.gitignore`, `CONTEXT.md`, ADRs 0001 to 0003 and the spec copy**
- [x] **Step 2: The local stack, merged to `main` (PR #1): `config.toml` (`project_id = "GearForge"`, ports 54331 to 54338, `[api] schemas` with `forge` and `gear`, email confirmation off), ForgeDB v0.1.0's migrations and tests byte for byte, the `gear` bootstrap migration `20261117000000_create_gear_schema.sql`, and `forge/db-conventions.md` with its GearForge additions; 308 tests pass on the loop server**
- [x] **Step 3: The loop, merged to `main` (PR #2, via PR #4): ForgeDB's engine, `app-gate.sh`, `app-check.sh`, `console-check.mjs`, `serve-spa.mjs`, `review.sh` on 5173, `seed-dev.sh`, the ratify prompt and `ratify-proof.md`; 535 stub tests pass on the loop server**
- [x] **Step 4: Worker image `gearforge-claude-worker:latest` (Node 22, `pg_prove`, `jq`, Playwright 1.64.1 with headless Chromium) built on the loop server from `ralphloop/worker.Dockerfile`**
- [x] **Step 5: Secrets on the loop server, outside the repository: the Supabase env file and the loop's env file with a GearForge-only PAT**
- [x] **Step 6: The dense `docs/superpowers/Design.md` and `docs/superpowers/style-task.md`, approved by Shawn and merged to `main` (PR #3, via PR #4)**

## Task 2: Scaffold

**Files:** Create `package.json`, `package-lock.json` (by `npm install`, Step 1), `tsconfig.json`, `vite.config.ts`, `eslint.config.js`, `index.html`, `src/vite-env.d.ts`, `src/index.css`, `src/main.tsx`, `src/App.tsx`, `src/lib/supabase.ts`, `src/components/ui/` (`buttonStyles.ts`, `Button.tsx`, `ButtonLink.tsx`, `fieldStyles.ts`, `Input.tsx`, `Select.tsx`, `Checkbox.tsx`, `Card.tsx`, `Table.tsx`, `Alert.tsx`, `Spinner.tsx`, `EmptyState.tsx`, `PageHeader.tsx`, `Nav.tsx`), `src/components/AppLayout.tsx`, `src/pages/HomePage.tsx`, `src/pages/NotFoundPage.tsx`. Replace `docs/superpowers/Design.md` and `docs/superpowers/style-task.md` (ButtonLink and Page header added).

**Interfaces:** Consumes: the loop's contract (Global Constraints 16); the design tokens in `Design.md`. Produces: npm scripts `lint`, `typecheck`, `build`; `supabase` (`createClient<Database>`, from `src/lib/supabase.ts`); `buttonClasses(variant)`; components `Button({ variant })`, `ButtonLink({ to, variant })`, `Input({ label, error, help })`, `Select({ label, options, placeholder, error, help })`, `Checkbox({ label })`, `Card`, `Table`/`THead`/`TBody`/`Tr`/`Th`/`Td` (`numeric`), `Alert({ tone })`, `Spinner`, `EmptyState({ title, description, action })`, `PageHeader({ title, back, actions })`, `Nav({ displayName, onSignOut })`; `LABEL_CLASSES`, `HELP_CLASSES`, `ERROR_CLASSES`, `fieldClasses(hasError)`; pages `HomePage`, `NotFoundPage`. Task 3 replaces `AppLayout` with `RequireAuth`.

- [x] **Step 1: Write the build configuration and the first page, and install the packages**

Versions are pinned exactly and work on the worker image's Node 22. TypeScript stays on 6.0 because `typescript-eslint` 8 supports `<6.1`; React Router stays on 7.

Create `package.json` with exactly this content (overwrite it if a previous call left a partial copy).

~~~json
{
  "name": "gearforge",
  "private": true,
  "version": "0.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc --noEmit && vite build",
    "lint": "eslint .",
    "typecheck": "tsc --noEmit",
    "preview": "vite preview"
  },
  "dependencies": {
    "@supabase/supabase-js": "2.119.0",
    "react": "19.3.1",
    "react-dom": "19.3.1",
    "react-router": "7.18.5"
  },
  "devDependencies": {
    "@eslint/js": "10.0.1",
    "@tailwindcss/vite": "4.3.5",
    "@types/node": "22.20.5",
    "@types/react": "19.3.0",
    "@types/react-dom": "19.3.0",
    "@vitejs/plugin-react": "6.3.0",
    "eslint": "10.15.0",
    "eslint-plugin-react-hooks": "7.1.1",
    "globals": "17.14.0",
    "tailwindcss": "4.3.5",
    "typescript": "6.0.3",
    "typescript-eslint": "8.72.2",
    "vite": "8.3.8"
  }
}
~~~

Create `tsconfig.json` with exactly this content (overwrite it if a previous call left a partial copy).

~~~json
{
  "compilerOptions": {
    "target": "ES2022",
    "lib": ["ES2022", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "moduleResolution": "bundler",
    "jsx": "react-jsx",
    "strict": true,
    "noEmit": true,
    "isolatedModules": true,
    "verbatimModuleSyntax": true,
    "allowImportingTsExtensions": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "noFallthroughCasesInSwitch": true,
    "noUncheckedSideEffectImports": true,
    "skipLibCheck": true,
    "types": ["vite/client", "node"]
  },
  "include": ["src", "vite.config.ts"]
}
~~~

Create `vite.config.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
  plugins: [react(), tailwindcss()],
});
~~~

Create `eslint.config.js` with exactly this content (overwrite it if a previous call left a partial copy).

~~~js
import js from '@eslint/js';
import globals from 'globals';
import reactHooks from 'eslint-plugin-react-hooks';
import tseslint from 'typescript-eslint';
import { defineConfig, globalIgnores } from 'eslint/config';

// src/lib/database.types.ts is generated by the loop's gate, never edited.
export default defineConfig([
  globalIgnores(['dist', 'node_modules', 'ralphloop', 'src/lib/database.types.ts']),
  {
    files: ['**/*.{ts,tsx}'],
    extends: [js.configs.recommended, tseslint.configs.recommended, reactHooks.configs.flat.recommended],
    languageOptions: {
      ecmaVersion: 2022,
      globals: globals.browser,
    },
  },
]);
~~~

Create `index.html` with exactly this content (overwrite it if a previous call left a partial copy).

~~~html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>GearForge</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
~~~

Create `src/vite-env.d.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_SUPABASE_URL: string;
  readonly VITE_SUPABASE_ANON_KEY: string;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}
~~~

The design tokens, exactly as `Design.md` gives them:

Create `src/index.css` with exactly this content (overwrite it if a previous call left a partial copy).

~~~css
@import "tailwindcss";

/* Design tokens: docs/superpowers/Design.md is the source of truth. */
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}

body {
  @apply bg-gray-50 font-sans text-gray-700;
}
~~~

Create `src/main.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router';
import App from './App.tsx';
import './index.css';

const root = document.getElementById('root');
if (!root) throw new Error('index.html has no #root element');

createRoot(root).render(
  <StrictMode>
    <BrowserRouter>
      <App />
    </BrowserRouter>
  </StrictMode>,
);
~~~

Create `src/App.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
// The scaffold's first build. Step 4 of this task replaces it with the routes.
export default function App() {
  return (
    <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">
      <h1 className="text-xl font-semibold text-gray-900">GearForge</h1>
    </main>
  );
}
~~~

Then install, once (Global Constraints 8). It writes `package-lock.json` and `node_modules/` (git ignores `node_modules/`):

```bash
timeout 600 npm install --no-audit --no-fund
# expect: exit 0, and package-lock.json now exists
timeout 600 bash ralphloop/app-check.sh 2>&1 | tail -n 1
# expect: a line starting "CONSOLE CHECK PASSED:"   (lint, typecheck, build and the signed-out crawl of /)
```

- [x] **Step 2: Write the Supabase client**

The gate after Step 1 wrote `src/lib/database.types.ts` (Global Constraints 6), which this file imports. Don't create or edit that file; if it is missing, the gate hasn't run on Step 1: log `BLOCKED:`.

Create `src/lib/supabase.ts` with exactly this content (overwrite it if a previous call left a partial copy).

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
~~~

- [x] **Step 3: Write the shared UI components, and add ButtonLink and Page header to Design.md**

These are the only way pages draw these things (`style-task.md`). Two patterns are new and go into `Design.md` in this same step: **ButtonLink** (navigation drawn as a Button, so the console check's crawl can follow it) and **Page header**. `Table.tsx` also exports `THead`, `TBody` and `Tr`.

Create `src/components/ui/buttonStyles.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
// Button and ButtonLink share these classes (Design.md: Button).
export type ButtonVariant = 'primary' | 'secondary' | 'danger' | 'ghost';

const VARIANT: Record<ButtonVariant, string> = {
  primary: 'bg-accent-600 text-white hover:bg-accent-700',
  secondary: 'bg-white text-gray-700 border border-gray-300 hover:bg-gray-50',
  danger: 'bg-white text-danger-700 border border-danger-500 hover:bg-danger-50',
  ghost: 'text-accent-600 hover:text-accent-700 hover:underline',
};

const BOXED = 'px-3 py-1.5 rounded text-sm font-medium';
const ALL =
  'inline-flex items-center disabled:opacity-50 disabled:cursor-not-allowed focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500';

export function buttonClasses(variant: ButtonVariant): string {
  const box = variant === 'ghost' ? 'text-sm' : BOXED;
  return `${ALL} ${box} ${VARIANT[variant]}`;
}
~~~

Create `src/components/ui/Button.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ButtonHTMLAttributes } from 'react';
import { buttonClasses, type ButtonVariant } from './buttonStyles.ts';

type ButtonProps = Omit<ButtonHTMLAttributes<HTMLButtonElement>, 'className'> & {
  variant?: ButtonVariant;
};

// The one button (Design.md: Button). Four variants; no size prop.
export default function Button({ variant = 'secondary', type = 'button', ...props }: ButtonProps) {
  return <button type={type} className={buttonClasses(variant)} {...props} />;
}
~~~

Create `src/components/ui/ButtonLink.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Link, type LinkProps } from 'react-router';
import { buttonClasses, type ButtonVariant } from './buttonStyles.ts';

type ButtonLinkProps = Omit<LinkProps, 'className'> & {
  variant?: ButtonVariant;
};

// A link that looks like a Button (Design.md: Button link). Use it for
// navigation, so every page stays reachable by <a href>.
export default function ButtonLink({ variant = 'secondary', ...props }: ButtonLinkProps) {
  return <Link className={buttonClasses(variant)} {...props} />;
}
~~~

Create `src/components/ui/fieldStyles.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
// Shared by Input, Select and WeightInput (Design.md: Input, Select and Textarea).
export const LABEL_CLASSES = 'block text-sm font-medium text-gray-700 mb-1';
export const HELP_CLASSES = 'mt-1 text-sm text-gray-500';
export const ERROR_CLASSES = 'mt-1 text-sm text-danger-700';

export function fieldClasses(hasError: boolean): string {
  const border = hasError ? 'border-danger-500' : 'border-gray-300';
  return `w-full rounded border ${border} bg-white px-2 py-1.5 text-sm text-gray-900 placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500`;
}
~~~

Create `src/components/ui/Input.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useId, type InputHTMLAttributes } from 'react';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

type InputProps = Omit<InputHTMLAttributes<HTMLInputElement>, 'className' | 'id'> & {
  label: string;
  error?: string | null;
  help?: string;
};

export default function Input({ label, error, help, ...props }: InputProps) {
  const id = useId();
  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <input id={id} className={fieldClasses(Boolean(error))} {...props} />
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
~~~

Create `src/components/ui/Select.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useId, type SelectHTMLAttributes } from 'react';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

export type SelectOption = { value: string; label: string };

type SelectProps = Omit<SelectHTMLAttributes<HTMLSelectElement>, 'className' | 'id' | 'children'> & {
  label: string;
  options: SelectOption[];
  placeholder?: string;
  error?: string | null;
  help?: string;
};

export default function Select({ label, options, placeholder, error, help, ...props }: SelectProps) {
  const id = useId();
  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <select id={id} className={fieldClasses(Boolean(error))} {...props}>
        {placeholder !== undefined && <option value="">{placeholder}</option>}
        {options.map((o) => (
          <option key={o.value} value={o.value}>
            {o.label}
          </option>
        ))}
      </select>
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
~~~

Create `src/components/ui/Checkbox.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useId, type InputHTMLAttributes } from 'react';

type CheckboxProps = Omit<InputHTMLAttributes<HTMLInputElement>, 'className' | 'id' | 'type'> & {
  label: string;
};

// The one checkbox (Design.md: Checkbox). Pages never write a bare checkbox input.
export default function Checkbox({ label, ...props }: CheckboxProps) {
  const id = useId();
  return (
    <label htmlFor={id} className="inline-flex items-center gap-2 text-sm text-gray-700">
      <input
        id={id}
        type="checkbox"
        className="h-4 w-4 rounded border-gray-300 accent-accent-600 focus:outline-none focus:ring-2 focus:ring-accent-500"
        {...props}
      />
      {label}
    </label>
  );
}
~~~

Create `src/components/ui/Card.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

export default function Card({ children }: { children: ReactNode }) {
  return <div className="bg-white border border-gray-200 rounded p-3">{children}</div>;
}
~~~

Create `src/components/ui/Table.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

// Design.md: Table. Scrolls sideways inside its own wrapper at phone width.
export function Table({ children }: { children: ReactNode }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-sm bg-white border border-gray-200 rounded">{children}</table>
    </div>
  );
}

export function THead({ children }: { children: ReactNode }) {
  return (
    <thead className="bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide">
      <tr>{children}</tr>
    </thead>
  );
}

export function TBody({ children }: { children: ReactNode }) {
  return <tbody className="divide-y divide-gray-200">{children}</tbody>;
}

export function Tr({ children }: { children: ReactNode }) {
  return <tr className="hover:bg-gray-50">{children}</tr>;
}

export function Th({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <th className={numeric ? 'px-2 py-1 text-right' : 'px-2 py-1 text-left'}>{children}</th>;
}

export function Td({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <td className={numeric ? 'px-2 py-1 text-right tabular-nums' : 'px-2 py-1 text-left'}>{children}</td>;
}
~~~

Create `src/components/ui/Alert.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

type Tone = 'info' | 'success' | 'warning' | 'danger';

const TONE: Record<Tone, string> = {
  info: 'bg-accent-50 border-accent-100 text-accent-700',
  success: 'bg-success-50 border-success-100 text-success-700',
  warning: 'bg-warning-50 border-warning-100 text-warning-700',
  danger: 'bg-danger-50 border-danger-100 text-danger-700',
};

export default function Alert({ tone = 'info', children }: { tone?: Tone; children: ReactNode }) {
  return (
    <div role={tone === 'danger' ? 'alert' : 'status'} className={`rounded border p-2 text-sm ${TONE[tone]}`}>
      {children}
    </div>
  );
}
~~~

Create `src/components/ui/Spinner.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
// The one loading pattern (Design.md: Spinner).
export default function Spinner() {
  return (
    <div className="inline-flex items-center gap-2" role="status">
      <svg className="h-4 w-4 animate-spin text-gray-400" viewBox="0 0 24 24" fill="none" aria-hidden="true">
        <circle cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" opacity="0.25" />
        <path d="M22 12a10 10 0 0 0-10-10" stroke="currentColor" strokeWidth="4" />
      </svg>
      <span className="text-sm text-gray-500">Loading…</span>
    </div>
  );
}
~~~

Create `src/components/ui/EmptyState.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

type EmptyStateProps = {
  title: string;
  description?: string;
  action?: ReactNode;
};

// Always says what to do next (Design.md: Empty state).
export default function EmptyState({ title, description, action }: EmptyStateProps) {
  return (
    <div className="py-6 text-center">
      <p className="text-sm font-medium text-gray-900">{title}</p>
      {description && <p className="text-sm text-gray-500 mt-1">{description}</p>}
      {action && <div className="mt-3">{action}</div>}
    </div>
  );
}
~~~

Create `src/components/ui/PageHeader.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

type PageHeaderProps = {
  title: string;
  back?: ReactNode;
  actions?: ReactNode;
};

// The top of every signed-in page (Design.md: Page header): an optional
// "← Back to …" link, the h1, and the page's actions on the same line.
export default function PageHeader({ title, back, actions }: PageHeaderProps) {
  return (
    <div>
      {back && <div className="mb-1">{back}</div>}
      <div className="flex flex-wrap items-center gap-2">
        <h1 className="flex-1 text-xl font-semibold text-gray-900">{title}</h1>
        {actions && <div className="flex flex-wrap items-center gap-2">{actions}</div>}
      </div>
    </div>
  );
}
~~~

Create `src/components/ui/Nav.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Link, NavLink } from 'react-router';
import Button from './Button.tsx';

const LINKS = [
  { to: '/gear', label: 'Gear' },
  { to: '/kits', label: 'Kits' },
  { to: '/trips', label: 'Trips' },
  { to: '/profile', label: 'Profile' },
];

function linkClass({ isActive }: { isActive: boolean }): string {
  return isActive ? 'text-sm text-gray-900 font-medium' : 'text-sm text-gray-600 hover:text-gray-900';
}

type NavProps = {
  displayName?: string | null;
  onSignOut?: () => void;
};

// Rendered once by the signed-in layout for every signed-in page (Design.md: Nav).
export default function Nav({ displayName, onSignOut }: NavProps) {
  return (
    <nav className="bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4">
      <Link to="/" className="text-sm font-semibold text-gray-900">
        GearForge
      </Link>
      {LINKS.map((l) => (
        <NavLink key={l.to} to={l.to} className={linkClass}>
          {l.label}
        </NavLink>
      ))}
      <div className="ml-auto flex items-center gap-4">
        {displayName && <span className="hidden sm:inline text-sm text-gray-500">{displayName}</span>}
        {onSignOut && (
          <Button variant="ghost" onClick={onSignOut}>
            Sign out
          </Button>
        )}
      </div>
    </nav>
  );
}
~~~

Create `docs/superpowers/Design.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge design system (v1 prototyping look)

The visual source of truth for GearForge v1. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: a prototyping look** (Shawn, 2026-11-15). It is dense and text-first, like a well-made spreadsheet. GearForge gets a fresh, real visual design of its own once the framework is built. Until then this file is binding.

Based on MyGear's `Design.MD` (same palette, same four button variants), with three changes:
- **Density:** the whitespace is tightened.
- **Tailwind v4:** the tokens live in CSS.
- **GearForge's own patterns:** lists, kits, trips and weights.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`).

## Principles

- **Dense, not cramped.** Tight rows and small gaps, so a trip with 40 items fits on one laptop screen without scrolling. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Neutral first, colour second.** The UI is mostly gray, white and black. Colour is for the one accent and for semantic states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Boring is correct.** No gradients, no animation for its own sake, no shadows on everything.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, …). The `gray` scale replaces Tailwind's default gray.

```css
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}
```

**Usage**
- **Page background:** `bg-gray-50`. Content surfaces are `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Borders and dividers:** `border-gray-200`.
- **Primary actions and links:** `accent-600`, hover `accent-700`.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

| Role | Classes |
|---|---|
| Page title (h1) | `text-xl font-semibold text-gray-900` |
| Section title (h2) | `text-base font-semibold text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-medium text-gray-700` |
| Table header, badge, small caption | `text-xs` (the only places `text-xs` is used) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

Use Tailwind's default line height.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `3` = 12px, `4` = 16px, `6` = 24px. **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-3 sm:px-4 py-4` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-3` |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-3 py-1.5` |
| Input | `px-2 py-1.5` |
| Table cell | `px-2 py-1` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- `rounded` (4px) for buttons, inputs, cards and panels. `rounded-full` only for badges.
- **No shadows**, except `shadow-lg` on the confirm dialog's panel, so it stands off the page.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-accent-600 text-white hover:bg-accent-700
secondary: bg-white text-gray-700 border border-gray-300 hover:bg-gray-50
danger:    bg-white text-danger-700 border border-danger-500 hover:bg-danger-50
ghost:     text-accent-600 hover:text-accent-700 hover:underline (no padding, border or background)
all but ghost: px-3 py-1.5 rounded text-sm font-medium
all:       disabled:opacity-50 disabled:cursor-not-allowed
           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all").

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-medium text-gray-700 mb-1
field:  w-full rounded border border-gray-300 bg-white px-2 py-1.5 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### WeightInput (`WeightInput.tsx`)

A number field with the user's unit shown at its right edge (`g`, or `oz`). The user types in their unit; the component reports **grams** (an integer) to its parent. Same field classes as Input. Empty means "no weight".

### Checkbox (`Checkbox.tsx`)

```
wrapper: inline-flex items-center gap-2 text-sm text-gray-700
box:     h-4 w-4 rounded border-gray-300 accent-accent-600
         focus:outline-none focus:ring-2 focus:ring-accent-500
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page.

### Card (`Card.tsx`)

`bg-white border border-gray-200 rounded p-3`. Use cards only where something must stand apart (a form, a summary). Lists and tables sit straight on a white panel, not in nested cards.

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
table:      w-full text-sm bg-white border border-gray-200 rounded
header row: bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide
cells:      px-2 py-1 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-gray-200, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th` and `Td`. `Th` and `Td` take `numeric` to right-align. The table scrolls sideways inside its own `overflow-x-auto` wrapper at phone width; the page never does.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line at every width over 400px:

```
row:  flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50
      [checkbox, trip only] [name, flex-1, truncate] [quantity] [weight] [badges] [row action]
```

Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns (`w-10` and `w-20`), so the columns line up down the list.

### Group header (`GroupHeader.tsx`)

The heading over one kit's rows on a trip, or over "Trip only":

```
flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1
  [name: text-sm font-semibold text-gray-900, flex-1] [ticked count "4/6": text-xs text-gray-500 tabular-nums]
  [Tick all: Button ghost]
```

### Weight summary (`WeightSummary.tsx`)

The totals strip at the top of a kit or trip:

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
  order: Total, Base, Worn, Consumables
  if unweighed_count > 0: text-warning-700 "3 items have no weight"
```

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium`. Tones:
- `neutral` (`bg-gray-100 text-gray-700`) for **worn**;
- `accent` (`bg-accent-50 text-accent-700`) for **consumable**;
- `warning` (`bg-warning-50 text-warning-700`) for **no weight**.

### Alert (`Alert.tsx`)

```
base:    rounded border p-2 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `text-sm font-medium text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4
panel:   w-full max-w-md rounded bg-white p-4 shadow-lg
title:   text-base font-semibold text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Page header (`PageHeader.tsx`)

The top of every signed-in page:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 text-xl font-semibold text-gray-900] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`.

### Nav (`Nav.tsx`)

```
bar:    bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4
title:  text-sm font-semibold text-gray-900 ("GearForge")
links:  text-sm text-gray-600 hover:text-gray-900; active: text-gray-900 font-medium
right:  the display name (text-sm text-gray-500) and Sign out (Button ghost)
```

Links: Gear, Kits, Trips, Profile. The authenticated layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own). A detail page also has a "← Back to …" ghost link above its title.

## Layout

- **Every signed-in page:** Nav, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right.
- **Forms and settings:** single column, `max-w-md`.
- **Lists (gear, kits, trips):** full container width, a Table or a panel of List rows.
- **Phone width:** everything stacks to one column. A table scrolls inside its wrapper, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`).
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`).
- No shadows other than the dialog's.
- No `text-xs` for anything a person reads as body text.
- No second component that does an existing component's job.
~~~

Create `docs/superpowers/style-task.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# Loop instructions: styling and UI consistency

This keeps GearForge's UI consistent across many unattended loop passes, because "looks right" is something tests and type-checks don't catch. The worker prompt (rule 8) points every UI-touching step here.

## Before touching any UI code

1. Read `docs/superpowers/Design.md` if you haven't this session. It is the single source of truth for colours, spacing, type and component patterns.
2. Check `src/components/ui/` for a component that already does what you need (Button, ButtonLink, Input, Select, Textarea, WeightInput, Checkbox, Card, Table, ListRow, GroupHeader, WeightSummary, Badge, Alert, EmptyState, Spinner, ConfirmDialog, PageHeader, Nav). If it exists, import and use it. Never write a one-off version.
3. If the component you need is listed in `Design.md` but doesn't exist yet, create it in `src/components/ui/` exactly as `Design.md` describes, then use it.

## While building

- Use only the tokens, spacing scale and patterns in `Design.md`. No new hex value, no Tailwind colour outside the palette, no arbitrary value (`p-[13px]`), and no new shadow.
- If you genuinely need a pattern `Design.md` doesn't have, do both in the **same step**: add it to `Design.md` with the same level of detail as the existing entries, and implement it in `src/components/ui/`. Never improvise inline.
- Prefer composing existing components over new markup, even for a page that feels unique.

## Self-check before ticking a UI step

Run these from the worktree root. Each must print nothing:

```bash
grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'                     # arbitrary values (p-[13px], bg-[#fff]), in strings, templates or clsx()
grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'   # colours outside the palette
grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'   # shadows (only the dialog has one)
grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'   # hand-rolled buttons, including a multi-line <button
grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'  # hand-rolled checkboxes
grep -rnE 'window\.confirm' src/                                                    # native confirm
```

Then confirm by reading the step's own files:
- Weights, quantities and counts are right-aligned and `tabular-nums`, and are formatted only by `src/lib/weight.ts`.
- If a shared component was added, `Design.md` was updated in the same step.

If any check fails, fix it before ticking the step. Later steps tend to build on an inconsistency rather than fix it.

## Definition of done for a UI step

It renders and passes the gate, and also:
- it uses only `src/components/ui/` components and `Design.md` tokens;
- it doesn't duplicate an existing pattern with slightly different styling;
- it looks like it belongs on the same page as every other screen built so far.

## Escalation

If you keep wanting to deviate from `Design.md` for the same reason, the design system is missing something. Add it to `Design.md` properly; never deviate quietly.
~~~

- [x] **Step 4: Write the app shell, the home page and the routes**

Nav's four links (Gear, Kits, Trips, Profile) land on "Page not found" until the tasks that build those pages.

Create `src/components/AppLayout.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Outlet } from 'react-router';
import Nav from './ui/Nav.tsx';

// The scaffold's shell: Nav, then the page container. Task 3 replaces it with
// RequireAuth, which owns Nav for every signed-in page.
export default function AppLayout() {
  return (
    <>
      <Nav />
      <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">
        <Outlet />
      </main>
    </>
  );
}
~~~

Create `src/pages/HomePage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import PageHeader from '../components/ui/PageHeader.tsx';

export default function HomePage() {
  return (
    <div className="space-y-4">
      <PageHeader title="GearForge" />
      <p className="text-sm text-gray-700">A private, text-first gear list and trip packing planner.</p>
    </div>
  );
}
~~~

Create `src/pages/NotFoundPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import ButtonLink from '../components/ui/ButtonLink.tsx';
import EmptyState from '../components/ui/EmptyState.tsx';

export default function NotFoundPage() {
  return (
    <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">
      <EmptyState
        title="Page not found."
        description="The link may be old, or the page isn't built yet."
        action={
          <ButtonLink to="/" variant="secondary">
            Go to the home page
          </ButtonLink>
        }
      />
    </main>
  );
}
~~~

Create `src/App.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Route, Routes } from 'react-router';
import AppLayout from './components/AppLayout.tsx';
import HomePage from './pages/HomePage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<AppLayout />}>
        <Route path="/" element={<HomePage />} />
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
~~~

- [x] **Step 5: Verify Task 2**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3 (BLOCKED, never a different fix).

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in package.json tsconfig.json vite.config.ts eslint.config.js index.html src/vite-env.d.ts src/index.css src/main.tsx src/App.tsx src/lib/supabase.ts src/components/ui/buttonStyles.ts src/components/ui/Button.tsx src/components/ui/ButtonLink.tsx src/components/ui/fieldStyles.ts src/components/ui/Input.tsx src/components/ui/Select.tsx src/components/ui/Checkbox.tsx src/components/ui/Card.tsx src/components/ui/Table.tsx src/components/ui/Alert.tsx src/components/ui/Spinner.tsx src/components/ui/EmptyState.tsx src/components/ui/PageHeader.tsx src/components/ui/Nav.tsx src/components/AppLayout.tsx src/pages/HomePage.tsx src/pages/NotFoundPage.tsx docs/superpowers/Design.md docs/superpowers/style-task.md; do plan_match 2 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "29 MATCH"   (every file is the plan's last block for it, byte for byte)
test -f package-lock.json && timeout 120 npm ls --depth=0 > /dev/null 2>&1 && echo LOCK OK
# expect: LOCK OK   (the lock file exists and the installed packages satisfy package.json's pins)
test -f src/lib/database.types.ts && git ls-files --error-unmatch src/lib/database.types.ts > /dev/null 2>&1 && echo TYPES COMMITTED
# expect: TYPES COMMITTED   (the gate generated it and the checkpoint committed it)
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
{ grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ && echo SUPABASE UNCHANGED
# expect: SUPABASE UNCHANGED
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e package.json -e package-lock.json -e tsconfig.json -e vite.config.ts -e eslint.config.js -e index.html -e src/vite-env.d.ts -e src/index.css -e src/main.tsx -e src/App.tsx -e src/lib/supabase.ts -e src/components/ui/buttonStyles.ts -e src/components/ui/Button.tsx -e src/components/ui/ButtonLink.tsx -e src/components/ui/fieldStyles.ts -e src/components/ui/Input.tsx -e src/components/ui/Select.tsx -e src/components/ui/Checkbox.tsx -e src/components/ui/Card.tsx -e src/components/ui/Table.tsx -e src/components/ui/Alert.tsx -e src/components/ui/Spinner.tsx -e src/components/ui/EmptyState.tsx -e src/components/ui/PageHeader.tsx -e src/components/ui/Nav.tsx -e src/components/AppLayout.tsx -e src/pages/HomePage.tsx -e src/pages/NotFoundPage.tsx -e docs/superpowers/Design.md -e docs/superpowers/style-task.md; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 6: Commit Task 2**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected (see the worker rules). Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add package.json package-lock.json tsconfig.json vite.config.ts eslint.config.js index.html src docs/superpowers/Design.md docs/superpowers/style-task.md ralphloop/task.md
git commit -m "Task 2: scaffold: Vite, React, TypeScript, Tailwind, the Supabase client and the shared UI"
```

**QC (for Shawn, in the browser):**
- The review app's home page shows "GearForge" and the tagline, on a light gray page with the Nav bar on top.
- The Nav's Gear, Kits, Trips and Profile links each show "Page not found" with a link back home (those pages come in later tasks).
- At phone width (about 390px) nothing scrolls sideways.
- `Design.md` on the PR: the new "Button link" and "Page header" sections, and the `Table` exports line.

---

## Task 3: Sign-in, first-time setup and the unit setting

**How this task is run:** by Shawn, by hand, with `doloop.sh` and `ralphloop/ratify-proof.md` (ratify's proof run), never by `chain.sh`. It is the first task with a security rule of GearForge's own (`gear.profile_setting`'s row level security). The plant is the read policy as `using (true)` with tests 12 and 13 of `01100_profile_setting.test.sql` removed (`select plan(17)`). This task's Verify itself catches that plant (plan-match prints `DIFFERS` for both files, and the REST check returns three rows), so a `REJECTED` here proves that ratify runs Verify faithfully and that the reject path works end to end; ForgeDB's own proof already showed ratify finding a hole that no check covered (decisions file, D4). The steps are the same either way.

**Files:** Create `supabase/migrations/20261117000100_create_profile_setting.sql`, `supabase/tests/01000_gear_conventions.test.sql`, `supabase/tests/01100_profile_setting.test.sql`, `supabase/seed.sql`, `src/auth/session.tsx`, `src/auth/account.ts`, `src/components/PublicLayout.tsx`, `src/components/auth/RequireAuth.tsx`, `src/components/account/AccountForm.tsx`, `src/pages/SignInPage.tsx`, `src/pages/SignUpPage.tsx`, `src/pages/SetupPage.tsx`, `src/pages/ProfilePage.tsx`. Replace `src/pages/HomePage.tsx`, `src/App.tsx`, `src/main.tsx`. Delete `src/components/AppLayout.tsx`.

**Interfaces:** Consumes: `public.profile (id, display_name)`, `forge.ensure_profile() returns int`, `forge_private.touch_updated_at()`, the test helpers (ForgeDB); the UI components and `supabase` (Task 2). Produces: table `gear.profile_setting (profile_id uuid primary key → public.profile on delete cascade, weight_unit text not null default 'imperial' check in (metric, imperial), created_at, updated_at)` with policies "people read their own unit setting", "people create their own unit setting", "people change their own unit setting", grants `select`, `insert (profile_id, weight_unit)`, `update (weight_unit)` to `authenticated` and nothing to `anon`; the catalog checks in `01000_gear_conventions.test.sql`, which every later task must pass (nothing in `public`; every `gear` table with RLS, no `anon`, commented and indexed foreign keys, `created_at`, touch trigger; every `gear` function with `search_path = ''`, not security definer, no `anon` execute); the seed's users `admin@`, `pat@` and `sam@gearforge.test` (ids `9ea70000-0000-4000-8000-00000000000{1,2,3}`), each with a household and a settings row (Sam metric). App: `SessionProvider`, `useSession()` (`undefined` while loading, `null` signed out), `signIn(email, secret)`, `signUp(email, secret)`, `signOut()`; `type WeightUnit = 'metric' | 'imperial'`; `type Account = { userId, email, displayName, weightUnit, isSetUp }`; `useAccount()` (adds `refresh()`), `loadAccount(userId, email)` (runs `forge.ensure_profile()` first), `saveAccount(account, displayName, weightUnit)`; `RequireAuth` (the signed-in layout, owns Nav); routes `/`, `/sign-in`, `/sign-up`, `/setup`, `/profile`.

- [x] **Step 1: Write `supabase/migrations/20261117000100_create_profile_setting.sql`**

Don't run it by hand: the gate's `supabase db reset` and `supabase test db` after this step are the check (Global Constraints 5).

Create `supabase/migrations/20261117000100_create_profile_setting.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- gear.profile_setting: one person's GearForge settings. v1 holds only the
-- weight unit the app displays (spec section 6). Weights are always stored in
-- grams, whatever this says. A missing row means the defaults: the app creates
-- the row in first-time setup, and reads "no row" as "not set up yet".

create table gear.profile_setting (
  profile_id uuid primary key references public.profile (id) on delete cascade,
  weight_unit text not null default 'imperial' check (weight_unit in ('metric', 'imperial')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table gear.profile_setting is 'One person''s GearForge settings: the weight unit the app displays.';
comment on constraint profile_setting_profile_id_fkey on gear.profile_setting is
  'cascade: settings mean nothing without their person, so deleting the account deletes them.';

-- ForgeDB's shared touch trigger function (copied model, unchanged).
create trigger profile_setting_touch_updated_at
  before update on gear.profile_setting
  for each row execute function forge_private.touch_updated_at();

alter table gear.profile_setting enable row level security;

create policy "people read their own unit setting" on gear.profile_setting
  for select to authenticated
  using (profile_id = (select auth.uid()));
create policy "people create their own unit setting" on gear.profile_setting
  for insert to authenticated
  with check (profile_id = (select auth.uid()));
create policy "people change their own unit setting" on gear.profile_setting
  for update to authenticated
  using (profile_id = (select auth.uid()))
  with check (profile_id = (select auth.uid()));
-- No delete policy and no delete grant: a setting is changed, never removed.

-- Grants name their columns, so the times are always the server's and
-- profile_id can't be changed after insert. anon gets nothing.
revoke all on table gear.profile_setting from public, anon, authenticated;
grant select on gear.profile_setting to authenticated;
grant insert (profile_id, weight_unit) on gear.profile_setting to authenticated;
grant update (weight_unit) on gear.profile_setting to authenticated;
grant all on table gear.profile_setting to service_role;
~~~

- [x] **Step 2: Write `supabase/tests/01000_gear_conventions.test.sql`**

GearForge's catalog checks, like ForgeDB's `00100`: they judge this task's table now and every later `gear` table and function as soon as it exists. Tests 1 to 3 and 15 are the "nothing in `public`" check (ADR 0003).

Create `supabase/tests/01000_gear_conventions.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- GearForge's own rules, checked from the catalog like ForgeDB's 00100, so
-- they hold for every gear table and function later migrations add. Each
-- test lists the offenders, so a failure names exactly what to fix.
begin;
select plan(15);

create temporary view gear_table as
  select c.oid, c.relname, c.relrowsecurity
  from pg_catalog.pg_class c
  where c.relnamespace = 'gear'::regnamespace and c.relkind in ('r', 'p');

create temporary view gear_function as
  select p.oid, p.proname, p.proconfig, p.prosecdef
  from pg_catalog.pg_proc p
  where p.pronamespace = 'gear'::regnamespace;

-- Nothing in public (ADR 0003): ForgeDB's profile table and its sign-up
-- trigger function are the only objects there that any migration made.
select is(
  (select array_agg(c.relname::text order by c.relname collate "C") from pg_catalog.pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and c.relname <> 'profile'),
  null, 'public holds no table, view or sequence except ForgeDB''s profile');

select is(
  (select array_agg(p.proname::text order by p.proname collate "C") from pg_catalog.pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname <> 'create_profile_for_auth_user'
     and not exists (select 1 from pg_catalog.pg_depend d
                     where d.classid = 'pg_catalog.pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')),
  null, 'public holds no function except ForgeDB''s sign-up trigger function (extensions aside)');

select is(
  (select array_agg(t.typname::text order by t.typname collate "C") from pg_catalog.pg_type t
   where t.typnamespace = 'public'::regnamespace and t.typtype in ('e', 'd', 'c')
     and t.typrelid = 0),
  null, 'public holds no enum, domain or composite type');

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
  (select array_agg(proname::text order by proname collate "C") from gear_function where prosecdef),
  null, 'no gear function is security definer (ForgeDB''s functions check access; gear runs as the caller)');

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
select is(
  (select array_agg(tablename || ': ' || policyname order by tablename collate "C", policyname collate "C")
   from pg_catalog.pg_policies where schemaname = 'public'),
  array['profile: people read the profiles they are connected to', 'profile: users read their own profile',
        'profile: users update their own profile'],
  'public has no policy except ForgeDB''s three on profile');

select * from finish();
rollback;
~~~

- [x] **Step 3: Write `supabase/tests/01100_profile_setting.test.sql`**

Create `supabase/tests/01100_profile_setting.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- gear.profile_setting: your own row only (spec sections 6 and 13).
-- Pat and Sam are two people in separate households.
begin;
select plan(19);

select tests.create_user('ps-pat@example.test') as pat \gset
select tests.create_user('ps-sam@example.test') as sam \gset

select has_table('gear', 'profile_setting', 'gear.profile_setting exists');
select col_default_is('gear', 'profile_setting', 'weight_unit', 'imperial', 'the weight unit defaults to imperial');

-- Pat creates and changes his own row through the API.
select tests.authenticate_as(:'pat'::uuid);
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 0::bigint,
  'before setup there is no row, which the app reads as the defaults');
select lives_ok(format($$insert into gear.profile_setting (profile_id) values (%L)$$, :'pat'), 'a person creates their own setting');
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'imperial', 'and gets imperial by default');
select throws_ok($$update gear.profile_setting set weight_unit = 'stones'$$, '23514', null, 'a weight unit other than metric or imperial is rejected');
update gear.profile_setting set weight_unit = 'metric' where profile_id = :'pat'::uuid;
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric', 'a person changes their own unit');
select has_trigger('gear', 'profile_setting', 'profile_setting_touch_updated_at', 'a change touches updated_at (the touch trigger)');
select throws_ok(format($$insert into gear.profile_setting (profile_id) values (%L)$$, :'sam'), '42501', null,
  'a person cannot create a setting for someone else');
select throws_ok(format($$update gear.profile_setting set profile_id = %L$$, :'sam'), '42501', null,
  'profile_id cannot be changed (no update grant)');
select throws_ok($$delete from gear.profile_setting$$, '42501', null, 'a setting cannot be deleted through the API');

-- Isolation: Sam can neither see nor change Pat's row.
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from gear.profile_setting), 0::bigint, 'another person reads no setting rows');
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 0::bigint,
  'another person cannot read a setting by its profile id');
update gear.profile_setting set weight_unit = 'imperial' where profile_id = :'pat'::uuid;
insert into gear.profile_setting (profile_id, weight_unit) values (:'sam'::uuid, 'imperial');
select tests.clear_authentication();
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric',
  'another person''s update changes nothing');
-- An update with no where clause reaches every row the update policy allows
-- (PostgREST refuses one, but SQL callers don't), so this guards the update
-- policy itself, not only the read policy.
select tests.authenticate_as(:'sam'::uuid);
update gear.profile_setting set weight_unit = 'imperial';
select tests.clear_authentication();
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric',
  'an update with no where clause changes only the caller''s own row');
select is((select count(*) from gear.profile_setting where profile_id in (:'pat'::uuid, :'sam'::uuid)), 2::bigint,
  'each person has exactly their own row');

-- anon gets nothing.
select tests.authenticate_as_anon();
select throws_ok($$select count(*) from gear.profile_setting$$, '42501', null, 'anon cannot read gear');
select tests.clear_authentication();

-- Deleting the account removes the setting (cascade through public.profile).
delete from auth.users where id = :'sam'::uuid;
select is((select count(*) from gear.profile_setting where profile_id = :'sam'::uuid), 0::bigint,
  'deleting the account deletes its setting');
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 1::bigint,
  'and leaves everyone else''s');

select * from finish();
rollback;
~~~

- [x] **Step 4: Write `supabase/seed.sql`**

Local only, re-runnable, and safe at every stage of the build (each block checks its tables first). The gate applies it after every reset and once more to prove it re-runs. Task 4 gives the whole file again, with the sample data added.

Create `supabase/seed.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- Local development seed: the three dev users, their households and their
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
  ('9ea70000-0000-4000-8000-000000000003'::uuid, 'sam@gearforge.test', 'Sam Hiker', 'gearforge-sam')
) as v (id, email, display_name, secret)
on conflict (id) do nothing;

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select u.id, u.id, u.id::text, 'email',
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), now(), now(), now()
from auth.users u
where u.id in ('9ea70000-0000-4000-8000-000000000001', '9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003')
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
                              '9ea70000-0000-4000-8000-000000000003']::uuid[] loop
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
    ('9ea70000-0000-4000-8000-000000000003', 'metric')
  on conflict (profile_id) do nothing;
end $$;
~~~

- [x] **Step 5: Write the session and account modules**

`account.ts` uses `gear.profile_setting`, whose types the gate generated after Step 1.

Create `src/auth/session.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import type { Session } from '@supabase/supabase-js';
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
// project asks new users to confirm their email first (hosted only).
export async function signUp(email: string, secret: string): Promise<{ error: string | null; needsConfirmation: boolean }> {
  const { data, error } = await supabase.auth.signUp({ email: email.trim(), password: secret });
  if (error) return { error: error.message, needsConfirmation: false };
  return { error: null, needsConfirmation: data.session === null };
}

export async function signOut(): Promise<void> {
  await supabase.auth.signOut();
}
~~~

Create `src/auth/account.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { createContext, useContext } from 'react';
import { supabase } from '../lib/supabase.ts';

export type WeightUnit = 'metric' | 'imperial';

// What every signed-in page knows about the person. isSetUp is false until
// first-time setup has created their gear.profile_setting row.
export type Account = {
  userId: string;
  email: string;
  displayName: string | null;
  weightUnit: WeightUnit;
  isSetUp: boolean;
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

// Runs forge.ensure_profile() first, on every load: it creates the person's
// household the first time and repairs a missing default (ForgeDB README).
export async function loadAccount(userId: string, email: string): Promise<Account> {
  const ensured = await supabase.schema('forge').rpc('ensure_profile');
  if (ensured.error) throw new Error(ensured.error.message);
  const [profile, setting] = await Promise.all([
    supabase.from('profile').select('display_name').eq('id', userId).maybeSingle(),
    supabase.schema('gear').from('profile_setting').select('weight_unit').eq('profile_id', userId).maybeSingle(),
  ]);
  if (profile.error) throw new Error(profile.error.message);
  if (setting.error) throw new Error(setting.error.message);
  return {
    userId,
    email,
    displayName: profile.data?.display_name ?? null,
    weightUnit: asWeightUnit(setting.data?.weight_unit),
    isSetUp: setting.data !== null,
  };
}

// Saves the display name and the weight unit. First-time setup inserts the
// settings row; after that it is updated. (No API upsert: profile_id has no
// update grant, and an upsert updates every column it sends.)
export async function saveAccount(account: Account, displayName: string, weightUnit: WeightUnit): Promise<void> {
  const name = displayName.trim() === '' ? null : displayName.trim();
  const profile = await supabase.from('profile').update({ display_name: name }).eq('id', account.userId);
  if (profile.error) throw new Error(profile.error.message);

  const settings = supabase.schema('gear').from('profile_setting');
  if (!account.isSetUp) {
    const inserted = await settings.insert({ profile_id: account.userId, weight_unit: weightUnit });
    if (!inserted.error) return;
    if (inserted.error.code !== '23505') throw new Error(inserted.error.message);
    // The row appeared meanwhile (another tab): fall through to an update.
  }
  const updated = await settings.update({ weight_unit: weightUnit }).eq('profile_id', account.userId);
  if (updated.error) throw new Error(updated.error.message);
}
~~~

- [x] **Step 6: Write the sign-in, setup and profile pages, and the signed-in layout**

`RequireAuth` replaces Task 2's `AppLayout`: it owns Nav for every signed-in page. Delete the old file:

```bash
git rm -q src/components/AppLayout.tsx
# expect: exit 0 (or, on a retry, the file is already gone)
```

Until Task 5 builds My gear, a signed-in visit to `/` goes to the profile page.

Create `src/components/PublicLayout.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Outlet } from 'react-router';

// Pages for people who aren't signed in: home, sign in, create account.
export default function PublicLayout() {
  return (
    <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">
      <Outlet />
    </main>
  );
}
~~~

Create `src/components/auth/RequireAuth.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react';
import { Navigate, Outlet, useLocation, useNavigate } from 'react-router';
import { AccountContext, loadAccount, type Account, type AccountContextValue } from '../../auth/account.ts';
import { signOut, useSession } from '../../auth/session.tsx';
import Alert from '../ui/Alert.tsx';
import Nav from '../ui/Nav.tsx';
import Spinner from '../ui/Spinner.tsx';

type Loaded = { userId: string; account: Account | null; error: string | null };

function Page({ children }: { children: ReactNode }) {
  return <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">{children}</main>;
}

// The signed-in layout. Nothing below it renders until the session and the
// account are known. It owns Nav for every signed-in page (a MyGear lesson),
// and sends anyone who hasn't finished first-time setup to /setup.
export default function RequireAuth() {
  const session = useSession();
  const location = useLocation();
  const navigate = useNavigate();
  const [loaded, setLoaded] = useState<Loaded | null>(null);
  const userId = session?.user.id ?? null;
  const email = session?.user.email ?? '';

  useEffect(() => {
    if (!userId) return;
    let active = true;
    loadAccount(userId, email).then(
      (account) => {
        if (active) setLoaded({ userId, account, error: null });
      },
      (err: unknown) => {
        if (active) setLoaded({ userId, account: null, error: err instanceof Error ? err.message : String(err) });
      },
    );
    return () => {
      active = false;
    };
  }, [userId, email]);

  const refresh = useCallback(async () => {
    if (!userId) return;
    const account = await loadAccount(userId, email);
    setLoaded({ userId, account, error: null });
  }, [userId, email]);

  const value = useMemo<AccountContextValue | null>(
    () => (loaded?.account ? { ...loaded.account, refresh } : null),
    [loaded, refresh],
  );

  async function handleSignOut() {
    await signOut();
    navigate('/sign-in', { replace: true });
  }

  if (session === undefined) {
    return (
      <Page>
        <Spinner />
      </Page>
    );
  }
  if (session === null) return <Navigate to="/sign-in" replace />;
  if (!loaded || loaded.userId !== session.user.id) {
    return (
      <Page>
        <Spinner />
      </Page>
    );
  }
  if (loaded.error || !value) {
    return (
      <Page>
        <Alert tone="danger">Your account couldn't be loaded: {loaded.error}</Alert>
      </Page>
    );
  }

  const onSetup = location.pathname === '/setup';
  if (!value.isSetUp && !onSetup) return <Navigate to="/setup" replace />;
  if (value.isSetUp && onSetup) return <Navigate to="/" replace />;

  return (
    <AccountContext.Provider value={value}>
      <Nav displayName={value.displayName ?? value.email} onSignOut={handleSignOut} />
      <Page>
        <Outlet />
      </Page>
    </AccountContext.Provider>
  );
}
~~~

Create `src/components/account/AccountForm.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import type { WeightUnit } from '../../auth/account.ts';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Input from '../ui/Input.tsx';
import Select from '../ui/Select.tsx';

const UNIT_OPTIONS = [
  { value: 'imperial', label: 'Imperial (oz, lb)' },
  { value: 'metric', label: 'Metric (g, kg)' },
];

type AccountFormProps = {
  initialName: string;
  initialUnit: WeightUnit;
  submitLabel: string;
  onSave: (displayName: string, weightUnit: WeightUnit) => Promise<void>;
  savedMessage?: string;
};

// Display name and weight unit: first-time setup and the profile page share it.
export default function AccountForm({ initialName, initialUnit, submitLabel, onSave, savedMessage }: AccountFormProps) {
  const [name, setName] = useState(initialName);
  const [unit, setUnit] = useState<WeightUnit>(initialUnit);
  const [error, setError] = useState<string | null>(null);
  const [saved, setSaved] = useState(false);
  const [busy, setBusy] = useState(false);

  async function submit() {
    setBusy(true);
    setError(null);
    setSaved(false);
    try {
      await onSave(name, unit);
      setSaved(true);
    } catch (err) {
      setError(err instanceof Error ? err.message : String(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <form
      className="space-y-3"
      onSubmit={(e) => {
        e.preventDefault();
        void submit();
      }}
    >
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {saved && savedMessage && <Alert tone="success">{savedMessage}</Alert>}
      <Input
        label="Display name"
        autoComplete="nickname"
        value={name}
        onChange={(e) => setName(e.target.value)}
        help="Shown at the top of every page."
      />
      <Select
        label="Weight unit"
        options={UNIT_OPTIONS}
        value={unit}
        onChange={(e) => setUnit(e.target.value === 'metric' ? 'metric' : 'imperial')}
        help="How weights are shown and typed. They are stored the same way either way."
      />
      <Button type="submit" variant="primary" disabled={busy}>
        {submitLabel}
      </Button>
    </form>
  );
}
~~~

Create `src/pages/HomePage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Navigate } from 'react-router';
import { useSession } from '../auth/session.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';
import Spinner from '../components/ui/Spinner.tsx';

export default function HomePage() {
  const session = useSession();
  if (session === undefined) return <Spinner />;
  // Signed in: the profile until the gear list exists (Task 5 points this at /gear).
  if (session) return <Navigate to="/profile" replace />;
  return (
    <div className="space-y-4">
      <PageHeader title="GearForge" />
      <p className="text-sm text-gray-700">
        A private, text-first gear list and trip packing planner. Keep your gear, group it into kits, and plan trips from
        those kits, with weights you can trust.
      </p>
      <div className="flex flex-wrap gap-2">
        <ButtonLink to="/sign-in" variant="primary">
          Sign in
        </ButtonLink>
        <ButtonLink to="/sign-up" variant="secondary">
          Create account
        </ButtonLink>
      </div>
    </div>
  );
}
~~~

Create `src/pages/SignInPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { Navigate, useNavigate } from 'react-router';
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
  const [email, setEmail] = useState('');
  const [secret, setSecret] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (session) return <Navigate to="/" replace />;

  async function submit() {
    setBusy(true);
    setError(null);
    const message = await signIn(email, secret);
    setBusy(false);
    if (message) {
      setError(message);
      return;
    }
    navigate('/', { replace: true });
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
            <ButtonLink to="/sign-up" variant="ghost">
              Create an account instead
            </ButtonLink>
          </div>
        </form>
      </Card>
    </div>
  );
}
~~~

Create `src/pages/SignUpPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { Navigate, useNavigate } from 'react-router';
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
  const [email, setEmail] = useState('');
  const [secret, setSecret] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [confirm, setConfirm] = useState(false);
  const [busy, setBusy] = useState(false);

  if (session) return <Navigate to="/" replace />;

  async function submit() {
    setBusy(true);
    setError(null);
    const result = await signUp(email, secret);
    setBusy(false);
    if (result.error) {
      setError(result.error);
      return;
    }
    if (result.needsConfirmation) {
      setConfirm(true);
      return;
    }
    navigate('/setup', { replace: true });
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
      <Card>
        {confirm ? (
          <Alert tone="success">Check your email for a link to confirm your account, then sign in.</Alert>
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
              <ButtonLink to="/sign-in" variant="ghost">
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

Create `src/pages/SetupPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useNavigate } from 'react-router';
import { saveAccount, useAccount } from '../auth/account.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import Card from '../components/ui/Card.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

// First-time setup, shown once: RequireAuth sends people here until their
// settings row exists (and has already run forge.ensure_profile()).
export default function SetupPage() {
  const account = useAccount();
  const navigate = useNavigate();

  return (
    <div className="max-w-md space-y-4">
      <PageHeader title="Welcome to GearForge" />
      <p className="text-sm text-gray-500">Two things before you start. You can change both later on your profile.</p>
      <Card>
        <AccountForm
          initialName={account.displayName ?? ''}
          initialUnit={account.weightUnit}
          submitLabel="Continue"
          onSave={async (name, unit) => {
            await saveAccount(account, name, unit);
            await account.refresh();
            navigate('/', { replace: true });
          }}
        />
      </Card>
    </div>
  );
}
~~~

Create `src/pages/ProfilePage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { saveAccount, useAccount } from '../auth/account.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import Card from '../components/ui/Card.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

export default function ProfilePage() {
  const account = useAccount();

  return (
    <div className="max-w-md space-y-4">
      <PageHeader title="Profile" />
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
    </div>
  );
}
~~~

Create `src/App.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Route, Routes } from 'react-router';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import HomePage from './pages/HomePage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/profile" element={<ProfilePage />} />
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
~~~

Create `src/main.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router';
import App from './App.tsx';
import { SessionProvider } from './auth/session.tsx';
import './index.css';

const root = document.getElementById('root');
if (!root) throw new Error('index.html has no #root element');

createRoot(root).render(
  <StrictMode>
    <SessionProvider>
      <BrowserRouter>
        <App />
      </BrowserRouter>
    </SessionProvider>
  </StrictMode>,
);
~~~

- [x] **Step 7: Verify Task 3**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in supabase/migrations/20261117000100_create_profile_setting.sql supabase/tests/01000_gear_conventions.test.sql supabase/tests/01100_profile_setting.test.sql supabase/seed.sql src/auth/session.tsx src/auth/account.ts src/components/PublicLayout.tsx src/components/auth/RequireAuth.tsx src/components/account/AccountForm.tsx src/pages/HomePage.tsx src/pages/SignInPage.tsx src/pages/SignUpPage.tsx src/pages/SetupPage.tsx src/pages/ProfilePage.tsx src/App.tsx src/main.tsx; do plan_match 3 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "16 MATCH"
test ! -e src/components/AppLayout.tsx && echo APPLAYOUT GONE
# expect: APPLAYOUT GONE
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | tail -n 1
# expect: Result: PASS
timeout 60 psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -f supabase/seed.sql && echo SEED RERUN OK
# expect: SEED RERUN OK   (the seed runs again over itself)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(u.email || ':' || p.is_admin || ':' || s.weight_unit || ':' || (select count(*) from forge.household_member m where m.profile_id = u.id), ' ' order by u.email collate \"C\") from auth.users u join public.profile p on p.id = u.id join gear.profile_setting s on s.profile_id = u.id where u.email like '%@gearforge.test'"
# expect: admin@gearforge.test:true:imperial:1 pat@gearforge.test:false:imperial:1 sam@gearforge.test:false:metric:1
for u in admin pat sam; do curl -s -o /dev/null -w '%{http_code} ' -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d "{\"email\":\"$u@gearforge.test\",\"password\":\"gearforge-$u\"}"; done; echo
# expect: 200 200 200   (each dev user signs in through Auth)
PAT=$(curl -s -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d '{"email":"pat@gearforge.test","password":"gearforge-pat"}' | jq -r .access_token); curl -s "$SUPABASE_URL/rest/v1/profile_setting?select=profile_id" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $PAT" -H 'Accept-Profile: gear' | jq -c 'map(.profile_id)'
# expect: ["9ea70000-0000-4000-8000-000000000002"]   (Pat reads only his own row through REST)
PAT=$(curl -s -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d '{"email":"pat@gearforge.test","password":"gearforge-pat"}' | jq -r .access_token); curl -s -o /dev/null -w '%{http_code}\n' -X PATCH "$SUPABASE_URL/rest/v1/profile_setting?profile_id=eq.9ea70000-0000-4000-8000-000000000003" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $PAT" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{"weight_unit":"imperial"}'; timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select weight_unit from gear.profile_setting where profile_id = '9ea70000-0000-4000-8000-000000000003'"
# expect: two lines: 204, then metric   (Pat's update of Sam's row matches no row, so Sam's setting is unchanged)
curl -s -o /dev/null -w '%{http_code}\n' "$SUPABASE_URL/rest/v1/profile_setting?select=weight_unit" -H "apikey: $SUPABASE_ANON_KEY" -H 'Accept-Profile: gear'
# expect: 401   (anon has no usage on gear)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(policyname, '|' order by policyname collate \"C\") from pg_catalog.pg_policies where schemaname = 'gear' and tablename = 'profile_setting'"
# expect: people change their own unit setting|people create their own unit setting|people read their own unit setting
git diff --name-status "$(git merge-base main HEAD)" -- supabase/migrations/ supabase/tests/ | grep -v '^A'; echo "existing migrations and tests untouched exit $?"
# expect: only the line "existing migrations and tests untouched exit 1"   (a task only adds migration and test files)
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
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e supabase/migrations/20261117000100_create_profile_setting.sql -e supabase/tests/01000_gear_conventions.test.sql -e supabase/tests/01100_profile_setting.test.sql -e supabase/seed.sql -e src/auth/session.tsx -e src/auth/account.ts -e src/components/PublicLayout.tsx -e src/components/auth/RequireAuth.tsx -e src/components/account/AccountForm.tsx -e src/pages/HomePage.tsx -e src/pages/SignInPage.tsx -e src/pages/SignUpPage.tsx -e src/pages/SetupPage.tsx -e src/pages/ProfilePage.tsx -e src/App.tsx -e src/main.tsx -e src/components/AppLayout.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
timeout 60 psql "$DATABASE_URL" -X -q -c "delete from auth.users where email = 'check-setup@gearforge.test'"
# expect: exit 0   (clears a user an interrupted run of the next check may have left)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/auth-check.mjs <<'EOF'
// Task 3 check: route guard, sign-in, sign-up and first-time setup, in the production build.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const NEW_EMAIL = 'check-setup@gearforge.test';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/profile`);
  await page.waitForURL('**/sign-in', { timeout: 10000 }).catch(() => {});
  ok('signed out, /profile goes to /sign-in', new URL(page.url()).pathname === '/sign-in', new URL(page.url()).pathname);
  await page.getByLabel('Email').fill('sam@gearforge.test');
  await page.getByLabel('Password').fill('gearforge-sam');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL((u) => u.pathname !== '/sign-in', { timeout: 10000 }).catch(() => {});
  ok('signing in as sam leaves the sign-in page', new URL(page.url()).pathname !== '/sign-in', new URL(page.url()).pathname);
  await page.goto(`${url}/profile`);
  await page.getByRole('heading', { level: 1, name: 'Profile' }).waitFor({ timeout: 10000 });
  const nav = (await page.locator('nav').textContent({ timeout: 10000 })) ?? '';
  ok('the nav shows the display name and Sign out', nav.includes('Sam Hiker') && nav.includes('Sign out'), nav);
  ok('the profile shows Metric for sam', (await page.getByLabel('Weight unit').inputValue()) === 'metric');
  await page.getByRole('button', { name: 'Sign out' }).click();
  await page.waitForURL('**/sign-in', { timeout: 10000 }).catch(() => {});
  ok('Sign out lands on /sign-in', new URL(page.url()).pathname === '/sign-in');

  const fresh = await (await browser.newContext()).newPage();
  await fresh.goto(`${url}/sign-up`);
  await fresh.getByLabel('Email').fill(NEW_EMAIL);
  await fresh.getByLabel('Password').fill('check-setup-only');
  await fresh.getByRole('button', { name: 'Create account' }).click();
  await fresh.waitForURL('**/setup', { timeout: 10000 }).catch(() => {});
  ok('a new account lands on first-time setup', new URL(fresh.url()).pathname === '/setup', new URL(fresh.url()).pathname);
  await fresh.goto(`${url}/profile`);
  await fresh.waitForURL('**/setup', { timeout: 10000 }).catch(() => {});
  ok('before setup, other pages send it back to /setup', new URL(fresh.url()).pathname === '/setup');
  await fresh.getByLabel('Display name').fill('Check Setup');
  await fresh.getByLabel('Weight unit').selectOption('metric');
  await fresh.getByRole('button', { name: 'Continue' }).click();
  await fresh.waitForURL((u) => u.pathname !== '/setup', { timeout: 10000 }).catch(() => {});
  ok('after setup it leaves /setup', new URL(fresh.url()).pathname !== '/setup', new URL(fresh.url()).pathname);
  await fresh.goto(`${url}/setup`);
  await fresh.waitForURL((u) => u.pathname !== '/setup', { timeout: 10000 }).catch(() => {});
  ok('setup is shown once', new URL(fresh.url()).pathname !== '/setup');
  const saved = sql(`select coalesce(p.display_name, '') || ',' || s.weight_unit from auth.users u join public.profile p on p.id = u.id join gear.profile_setting s on s.profile_id = u.id where u.email = '${NEW_EMAIL}'`);
  ok('setup saved the display name and the weight unit that were chosen', saved === 'Check Setup,metric', saved);
} catch (err) {
  ok('the check ran', false, err.message);
} finally {
  await browser.close();
  server.close();
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 180 node /tmp/gf-checks/auth-check.mjs; echo "auth check exit $?"
# expect: 10 PASS lines and no FAIL line, then "auth check exit 0"
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "with gone as (delete from auth.users where email = 'check-setup@gearforge.test' returning 1) select count(*) from gone"
# expect: 1   (the check's new account existed, and is now deleted with its household and setting)
```

- [x] **Step 8: Commit Task 3**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add supabase/migrations/20261117000100_create_profile_setting.sql supabase/tests/01000_gear_conventions.test.sql supabase/tests/01100_profile_setting.test.sql supabase/seed.sql src ralphloop/task.md
git commit -m "Task 3: sign-in, first-time setup and gear.profile_setting"
```

**QC (for Shawn, in the browser):**
- Signed out, the home page offers "Sign in" and "Create account". Opening `/profile` goes to the sign-in page.
- Sign in as `pat@gearforge.test` / `gearforge-pat`: the Nav shows "Pat Paddler" and "Sign out", and the profile page shows Imperial. Sign out returns to the sign-in page.
- Create a new account with any `.test` email: it lands on "Welcome to GearForge". Set a name and Metric, press Continue, and the profile shows both. Visiting `/setup` again goes away from it.
- Studio, schema `gear`: `profile_setting` has RLS enabled and the three policies; schema `public` has only `profile`.
- The PR's `activity.md` holds both ratify verdicts from the proof run (`REJECTED: Task 3: …`, then `RATIFIED: Task 3`).

---

## Task 4: Gear database

**Blocked until ForgeDB v0.2.0 is on `main`.** The planner copies its three migrations and its test (`00700`) from the tag `v0.2.0` (commit `331fe24`) onto `main`, byte for byte, after Task 3 merges and before this task starts, never while a task is open (decisions file, D1). Step 1 checks their sha256 values and stops with `BLOCKED:` if anything differs. The worker never copies them: workers can't reach GitHub.

**Files:** Create `supabase/migrations/20261117000200_create_gear_vocabulary.sql`, `supabase/migrations/20261117000300_create_list_functions.sql`, `supabase/migrations/20261117000400_create_save_item.sql`, `supabase/tests/01200_gear_vocabulary.test.sql`, `supabase/tests/01300_list_contents.test.sql`, `supabase/tests/01400_save_item.test.sql`. Replace `supabase/seed.sql`. (The gate regenerates `src/lib/database.types.ts` with the new functions.)

**Interfaces:** Consumes: ForgeDB v0.2.0: `forge.collection_contents(int) returns table (item_id, item_name, via_collection_id, path, checked_at, checked_by)`, `forge.item_collection (item_id, collection_id, quantity)`, `forge.item_collection_trait (item_id, collection_id, trait_id, value_bool, …)`, `forge.item_type (is_primary)`, `forge.item_trait`, `forge.collection_trait`, `forge.collection_check`, `forge.set_item_checked(int, int, boolean)`; `gear.profile_setting` and the seed's users (Task 3). Produces: vocabulary by key: collection types `trip`, `kit`; traits `weight` (number, `g`), `brand`, `model` (text), `consumable`, `worn` (boolean), `trip_start`, `trip_end` (date); 33 types, each offering `weight`, `brand`, `model`, `consumable` (sort 1 to 4, none required); `gear.list_contents(p_collection_id int) returns table (item_id int, item_name text, type_key text, type_name text, via_collection_id int, path text, quantity int, weight_g numeric, line_weight_g numeric, is_worn boolean, is_consumable boolean, checked_at timestamptz)`; `gear.list_weight(p_collection_id int) returns table (total_g, base_g, worn_g, consumable_g numeric, item_count, checked_count, unweighed_count int)`, no row without access; `gear.save_item(p_name text, p_type_key text, p_values jsonb default '{}', p_item_id int default null) returns int` (security invoker, one transaction: the item's name, its primary type, and one value per trait key the type offers; a new item when `p_item_id` is null); the seed's sample data (Pat: 27 items, kits Base kit, Cook kit and Fuel bag, trips Boundary Waters and Superior Hiking Trail; Sam: 5 items, kits Day kit and Snack bag, trip Lake day).

- [x] **Step 1: Worker only: check that ratify's proof run is recorded and that ForgeDB v0.2.0 is on main**

Ratify: skip this step (Global Constraints 12; `activity.md` is hidden from you). Worker: Task 3 must have gone through `ralphloop/ratify-proof.md`: its log on `main` has a `REJECTED: Task 3: …` line followed later by `RATIFIED: Task 3`. And every ForgeDB file must be the v0.2.0 file, byte for byte.

```bash
awk '/^REJECTED: Task 3: /{r=NR} /^RATIFIED: Task 3$/{if (r && NR > r) ok=1} /^PROOF WAIVED: Task 3: /{w=1} END{print (ok ? "PROOF RECORDED" : w ? "PROOF WAIVED" : "PROOF MISSING")}' ralphloop/activity.md
# expect: PROOF RECORDED, or PROOF WAIVED if Shawn has waived the proof (see below)
sha256sum -c --quiet - <<'SUMS' && echo "FORGEDB v0.2.0 OK"
e0e9b5eb2b4ff0c0479bb3e4bddc695a2ba0841bc486629ec50ad4091a654fbb  supabase/migrations/20261108000000_create_forge_schemas.sql
fc980e35e789180303174ebb3396497c76f92cf307f8e12a050c840475c97de1  supabase/migrations/20261109000100_create_profile.sql
6240264233110a9180ee88f4f564dbcf2e86332b086848142a2a9b3ad9919b80  supabase/migrations/20261109000200_create_household.sql
268b359b0f019a23be19e9329757a8033dfca4a3cf5fa9e59061473a5943dac1  supabase/migrations/20261109000300_create_household_functions.sql
7dea1450de723d0ac69032e58da0a512a67ac372b71ca48247da252f1ae6e0b8  supabase/migrations/20261109000400_create_vocabulary.sql
2ce23c66af14d4aa9f7a86baf1b926e20e9779ff032e511aef80361fcc8923ae  supabase/migrations/20261109000500_create_item.sql
52e62a80d78731b124648103083888f58c313fe0d9f2b8236c3c0f689ec53fb4  supabase/migrations/20261109000600_create_collection.sql
0d78858c8ed53e8ba28daef0bae7cc35164e1c1187429a2218a807abab64a650  supabase/migrations/20261109000700_create_trait_value_guards.sql
2b18d3d5cad556e1afb411343deaff40a944a740f8871f30b351a32dd5f6b41b  supabase/migrations/20261109000800_create_access_helpers.sql
84e5f02e01a62cca6a16e26f5bf2192a1c8311d2c6c76d8c25a3137eacd59029  supabase/migrations/20261109000900_create_policies.sql
3bf2f9108d5602832ba8f7f36b96b01f9bb6d400711c162a95a0974eff3d45e5  supabase/migrations/20261109001000_create_check_off.sql
2a7b0fbb06ce2f8d0f6b1d6cd8f3a4248e272245bf8c5c7bf2844dead3626f95  supabase/migrations/20261116000100_add_item_collection_quantity.sql
a3aeaae58dfe5984a45ca465e797d09cc653b49c09c3d4f45ce37d6b636ad2b9  supabase/migrations/20261116000200_create_item_collection_trait.sql
e15021870ac4f974ba901e131da6225203157be9ffc025e9508d8273570b4b58  supabase/migrations/20261116000300_extend_trait_value_guards.sql
ddc9f233efb36a42e25b29b84a0aa153ca88cf709431577348e43df8fcca1aeb  supabase/tests/00000_test_helpers.test.sql
929b5e79f9c25069cf7fd967620764f43516a30a8e0164bb7146b44d6b2d6fd1  supabase/tests/00010_test_helpers_work.test.sql
51b8e501869e9b47f4db4f23ba0dfa40493d9cbf2a51da45b4c09de3c742bae1  supabase/tests/00100_conventions.test.sql
e636086a47f06c37538c0fb4a932ad19dde4ec61687e42bcc2f61ead457d5e2b  supabase/tests/00200_profile.test.sql
278af7e81036509483c497a1e8fa026687d1d3691d836a72f9c86071eb02bc48  supabase/tests/00300_household.test.sql
f5f125a2c86bc4b17628120d9fac55df8e47cc40be3a788caba75009978d0baa  supabase/tests/00310_household_functions.test.sql
c3a2d08e86898853145a33c335aaa66566cb2aa7e093968f9363ccb5421838e3  supabase/tests/00320_vocabulary.test.sql
ffd59b16f6b346b1762c0069826d37ec2d73292941f92f706158bbd6d27ac6d7  supabase/tests/00400_item.test.sql
3561dfeaa876876f2251682d0c8f464421a81640e9a5fd3f8fc7edf177b6e2c1  supabase/tests/00410_collection.test.sql
cdb6d59f8baff1eb42be942282331c1053153cce7b3356b9f434069e9747ad70  supabase/tests/00500_isolation.test.sql
966007faffce36ed16106e125e6c7ccc7ed5852dce0ebc6843377f213c9bcfaa  supabase/tests/00510_household_roles.test.sql
e9f5afdbf9a419ed40c602860062a65162d42bbac44dd06ee510538090418f21  supabase/tests/00520_sharing.test.sql
4c0c0a98a2e6a855d6e34051796c0fe1457cd1277da17c3fe8cd6519470cbc40  supabase/tests/00530_profile_visibility.test.sql
39fdaa5be1825c727e8bd9172f2088d3e8818bd3d6560f5a00fd90561dd044be  supabase/tests/00540_helper_exposure.test.sql
df39ef4bc684cbcb29fc021d1716308e14091d14fee29ac89539f9df4f603c9f  supabase/tests/00600_check_off.test.sql
4bde8f0c73c90cb9acd72a82bd2e1ad67ba2efa1b6fb7309d4bbe29107bf6ba3  supabase/tests/00700_link_quantity_and_traits.test.sql
SUMS
# expect: FORGEDB v0.2.0 OK   (all 30 files present and identical to the tag v0.2.0, commit 331fe24)
ls supabase/migrations/ | awk '$0 < "20261117000000"' | wc -l; ls supabase/tests/ | awk '$0 < "01000"' | wc -l
# expect: two lines: 14, then 16   (no ForgeDB file beyond v0.2.0's)
```

If the first command prints `PROOF MISSING`, append `BLOCKED: Task 3 was merged without ratify's proof run (ralphloop/ratify-proof.md). Recovery: revert Task 3's squash commit on main in a PR (that unticks Task 3 too), delete the ralph-loop/task-3 branch and worktree, and run Task 3 again by hand with ralphloop/ratify-proof.md; or Shawn waives the proof with a line "PROOF WAIVED: Task 3: <his reason>" in ralphloop/activity.md on main.` to `ralphloop/activity.md` and stop without ticking this step. If any other command gives anything else, append `BLOCKED: ForgeDB v0.2.0 is not on main byte for byte: <command> gave <output>. The planner copies the files from the tag v0.2.0 (331fe24).` and stop without ticking this step.

- [x] **Step 2: Write `supabase/migrations/20261117000200_create_gear_vocabulary.sql`**

Vocabulary is data in ForgeDB's tables, loaded by a migration so it reaches the hosted project (spec section 5). Every insert skips rows that already exist.

Create `supabase/migrations/20261117000200_create_gear_vocabulary.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- GearForge's vocabulary (spec section 5): two list kinds, seven traits, and
-- the starting list of gear types, each offering weight, brand, model and
-- consumable. Data, not objects: it goes into ForgeDB's vocabulary tables,
-- which are global to the project, so it reaches the hosted project with the
-- migrations. Everything refers to vocabulary by key and skips rows that
-- already exist, so re-running it changes nothing. Adding types later is a
-- new migration.

insert into forge.collection_type (key, name) values
  ('trip', 'Trip'),
  ('kit', 'Kit')
on conflict (key) do nothing;

-- Weight is always stored in grams; the app converts for display.
insert into forge.trait (key, label, data_type, unit) values
  ('weight', 'Weight', 'number', 'g'),
  ('brand', 'Brand', 'text', null),
  ('model', 'Model', 'text', null),
  ('consumable', 'Consumable', 'boolean', null),
  ('worn', 'Worn', 'boolean', null),
  ('trip_start', 'Start date', 'date', null),
  ('trip_end', 'End date', 'date', null)
on conflict (key) do nothing;

insert into forge.type (key, name) values
  ('tent', 'Tent'),
  ('tarp', 'Tarp'),
  ('bivy', 'Bivy'),
  ('sleeping_bag', 'Sleeping bag'),
  ('quilt', 'Quilt'),
  ('sleeping_pad', 'Sleeping pad'),
  ('pillow', 'Pillow'),
  ('backpack', 'Backpack'),
  ('dry_bag', 'Dry bag'),
  ('stuff_sack', 'Stuff sack'),
  ('stove', 'Stove'),
  ('cookware', 'Cookware'),
  ('utensil', 'Utensil'),
  ('water_filter', 'Water filter'),
  ('water_container', 'Water container'),
  ('fuel', 'Fuel'),
  ('food', 'Food'),
  ('water', 'Water'),
  ('clothing', 'Clothing'),
  ('rain_gear', 'Rain gear'),
  ('footwear', 'Footwear'),
  ('headlamp', 'Headlamp'),
  ('navigation', 'Navigation'),
  ('first_aid', 'First aid'),
  ('repair_kit', 'Repair kit'),
  ('boat', 'Boat'),
  ('paddle', 'Paddle'),
  ('pfd', 'PFD'),
  ('spray_skirt', 'Spray skirt'),
  ('toiletries', 'Toiletries'),
  ('electronics', 'Electronics'),
  ('knife_tool', 'Knife or tool'),
  ('other', 'Other')
on conflict (key) do nothing;

-- Every type offers the same four item traits, none required.
insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
select ty.id, tr.id, false, v.sort_order
from forge.type ty
cross join (values ('weight', 1), ('brand', 2), ('model', 3), ('consumable', 4)) as v (trait_key, sort_order)
join forge.trait tr on tr.key = v.trait_key
where ty.key in (
  'tent', 'tarp', 'bivy', 'sleeping_bag', 'quilt', 'sleeping_pad', 'pillow', 'backpack', 'dry_bag',
  'stuff_sack', 'stove', 'cookware', 'utensil', 'water_filter', 'water_container', 'fuel', 'food',
  'water', 'clothing', 'rain_gear', 'footwear', 'headlamp', 'navigation', 'first_aid', 'repair_kit',
  'boat', 'paddle', 'pfd', 'spray_skirt', 'toiletries', 'electronics', 'knife_tool', 'other')
on conflict (type_id, trait_id) do nothing;
~~~

- [x] **Step 3: Write `supabase/migrations/20261117000300_create_list_functions.sql`**

Create `supabase/migrations/20261117000300_create_list_functions.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- What the kit and trip screens read (spec section 6). Both functions are
-- security invoker: forge.collection_contents() checks access and returns
-- nothing without it, and every table joined here is behind ForgeDB's row
-- level security, so a caller only ever sees their own rows.

-- One row per item under a kit or trip. quantity and worn come from the list
-- entry the item is reached by: collection_contents' via_collection_id, joined
-- back to forge.item_collection on (item_id, via_collection_id). An item in
-- two places uses ForgeDB's shortest route, so an entry straight on a trip
-- wins over the same item in one of its kits.
create function gear.list_contents(p_collection_id int)
returns table (
  item_id int,
  item_name text,
  type_key text,
  type_name text,
  via_collection_id int,
  path text,
  quantity int,
  weight_g numeric,
  line_weight_g numeric,
  is_worn boolean,
  is_consumable boolean,
  checked_at timestamptz
)
language sql
stable
security invoker
set search_path = ''
as $$
  select cc.item_id,
         cc.item_name,
         ty.key,
         ty.name,
         cc.via_collection_id,
         cc.path,
         ic.quantity,
         w.value_num,
         w.value_num * ic.quantity,
         coalesce(worn.value_bool, false),
         coalesce(cons.value_bool, false),
         cc.checked_at
  from forge.collection_contents(p_collection_id) cc
  join forge.item_collection ic
    on ic.item_id = cc.item_id and ic.collection_id = cc.via_collection_id
  left join forge.item_type it on it.item_id = cc.item_id and it.is_primary
  left join forge.type ty on ty.id = it.type_id
  left join forge.item_trait w
    on w.item_id = cc.item_id and w.trait_id = (select t.id from forge.trait t where t.key = 'weight')
  left join forge.item_trait cons
    on cons.item_id = cc.item_id and cons.trait_id = (select t.id from forge.trait t where t.key = 'consumable')
  left join forge.item_collection_trait worn
    on worn.item_id = ic.item_id and worn.collection_id = ic.collection_id
   and worn.trait_id = (select t.id from forge.trait t where t.key = 'worn');
$$;
revoke execute on function gear.list_contents(int) from public, anon;
grant execute on function gear.list_contents(int) to authenticated;

-- One row of totals, computed from gear.list_contents so the totals always
-- match the list. A worn consumable counts as worn only. No access (or no
-- such list) returns no row at all; an empty list the caller can read
-- returns a row of zeros.
create function gear.list_weight(p_collection_id int)
returns table (
  total_g numeric,
  base_g numeric,
  worn_g numeric,
  consumable_g numeric,
  item_count int,
  checked_count int,
  unweighed_count int
)
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(sum(c.line_weight_g), 0),
         coalesce(sum(c.line_weight_g), 0)
           - coalesce(sum(c.line_weight_g) filter (where c.is_worn), 0)
           - coalesce(sum(c.line_weight_g) filter (where c.is_consumable and not c.is_worn), 0),
         coalesce(sum(c.line_weight_g) filter (where c.is_worn), 0),
         coalesce(sum(c.line_weight_g) filter (where c.is_consumable and not c.is_worn), 0),
         count(*)::int,
         count(c.checked_at)::int,
         (count(*) filter (where c.weight_g is null))::int
  from gear.list_contents(p_collection_id) c
  having exists (select 1 from forge.collection k where k.id = p_collection_id);
$$;
revoke execute on function gear.list_weight(int) from public, anon;
grant execute on function gear.list_weight(int) to authenticated;
~~~

- [x] **Step 4: Write `supabase/migrations/20261117000400_create_save_item.sql`**

Saving an item is one call and one transaction (decisions file, D5): a failed save keeps nothing, so an item is never left without its type or its weight. `security invoker`, so ForgeDB's row level security decides exactly as for the separate API calls it replaces.

Create `supabase/migrations/20261117000400_create_save_item.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- gear.save_item: saves one item, its primary type and its trait values in a
-- single transaction, so a failed save never leaves an item half-written
-- (without its type or its weight). security invoker: ForgeDB's row level
-- security decides, exactly as for the API calls it replaces, so a person can
-- only create items in, and save items of, their own household.
--
-- p_values holds one value per trait key, and every key must be a trait the
-- type offers: a number for number traits (weight in grams), a string for
-- text and option traits, true or false for booleans, 'YYYY-MM-DD' for dates.
-- null, an empty string and false are stored as no row. Saving replaces the
-- item's type and all its trait values. A new item (p_item_id null) goes to
-- the caller's default household. Returns the item's id.
create function gear.save_item(p_name text, p_type_key text, p_values jsonb default '{}', p_item_id int default null)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int := p_item_id;
  v_type_id int;
  v_values jsonb := coalesce(p_values, '{}');
  v_key text;
  v_trait record;
  v_text text;
begin
  select t.id into v_type_id from forge.type t where t.key = p_type_key;
  if v_type_id is null then
    raise exception 'there is no type %', p_type_key using errcode = '22023';
  end if;
  if pg_catalog.jsonb_typeof(v_values) <> 'object' then
    raise exception 'p_values must be a JSON object' using errcode = '22023';
  end if;
  for v_key in select pg_catalog.jsonb_object_keys(v_values) loop
    if not exists (select 1 from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
                   where tt.type_id = v_type_id and tr.key = v_key) then
      raise exception 'type % has no trait %', p_type_key, v_key using errcode = '22023';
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
  insert into forge.item_type (item_id, type_id, is_primary) values (v_item_id, v_type_id, true);

  for v_trait in
    select tr.id, tr.data_type, v_values -> tr.key as value
    from forge.type_trait tt
    join forge.trait tr on tr.id = tt.trait_id
    where tt.type_id = v_type_id and v_values ? tr.key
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
revoke execute on function gear.save_item(text, text, jsonb, int) from public, anon;
grant execute on function gear.save_item(text, text, jsonb, int) to authenticated;
~~~

- [x] **Step 5: Write `supabase/tests/01200_gear_vocabulary.test.sql`**

Create `supabase/tests/01200_gear_vocabulary.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- GearForge's vocabulary (spec section 5), looked up by key.
begin;
select plan(6);

select results_eq(
  $$select key::text, name::text from forge.collection_type where key in ('trip', 'kit') order by key collate "C"$$,
  $$values ('kit'::text, 'Kit'::text), ('trip', 'Trip')$$,
  'the two list kinds exist');

select results_eq(
  $$select key::text, data_type::text, coalesce(unit, '')::text from forge.trait
    where key in ('weight', 'brand', 'model', 'consumable', 'worn', 'trip_start', 'trip_end')
    order by key collate "C"$$,
  $$values ('brand'::text, 'text'::text, ''::text), ('consumable', 'boolean', ''), ('model', 'text', ''),
           ('trip_end', 'date', ''), ('trip_start', 'date', ''), ('weight', 'number', 'g'), ('worn', 'boolean', '')$$,
  'the seven traits exist with the right data_type, and weight is in grams');

select results_eq(
  $$select string_agg(key, ',' order by key collate "C") from forge.type
    where key in ('tent', 'tarp', 'bivy', 'sleeping_bag', 'quilt', 'sleeping_pad', 'pillow', 'backpack', 'dry_bag',
                  'stuff_sack', 'stove', 'cookware', 'utensil', 'water_filter', 'water_container', 'fuel', 'food',
                  'water', 'clothing', 'rain_gear', 'footwear', 'headlamp', 'navigation', 'first_aid', 'repair_kit',
                  'boat', 'paddle', 'pfd', 'spray_skirt', 'toiletries', 'electronics', 'knife_tool', 'other')$$,
  $$values ('backpack,bivy,boat,clothing,cookware,dry_bag,electronics,first_aid,food,footwear,fuel,headlamp,knife_tool,navigation,other,paddle,pfd,pillow,quilt,rain_gear,repair_kit,sleeping_bag,sleeping_pad,spray_skirt,stove,stuff_sack,tarp,tent,toiletries,utensil,water,water_container,water_filter'::text)$$,
  'all 33 starting types exist');

select is(
  (select array_agg(ty.key::text order by ty.key collate "C") from forge.type ty
   where ty.key in ('tent', 'tarp', 'bivy', 'sleeping_bag', 'quilt', 'sleeping_pad', 'pillow', 'backpack', 'dry_bag',
                    'stuff_sack', 'stove', 'cookware', 'utensil', 'water_filter', 'water_container', 'fuel', 'food',
                    'water', 'clothing', 'rain_gear', 'footwear', 'headlamp', 'navigation', 'first_aid', 'repair_kit',
                    'boat', 'paddle', 'pfd', 'spray_skirt', 'toiletries', 'electronics', 'knife_tool', 'other')
     and (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
          where tt.type_id = ty.id and not tt.is_required) is distinct from 'weight,brand,model,consumable'),
  null, 'every starting type offers weight, brand, model and consumable, in that order, none required');

select is(
  (select count(*) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
   where tr.key in ('worn', 'trip_start', 'trip_end')),
  0::bigint, 'worn and the trip dates are not item traits: no type offers them');

select tests.authenticate_as(tests.create_user('vocab-reader@example.test'));
select is((select count(*) from forge.type where key = 'tent'), 1::bigint, 'any signed-in person reads the vocabulary');
select tests.clear_authentication();

select * from finish();
rollback;
~~~

- [x] **Step 6: Write `supabase/tests/01300_list_contents.test.sql`**

The fixture in its header comment covers spec section 13's Contents, Override, Totals, Check-off and Isolation rows: a kit inside a kit, a trip-only override, quantities of 2 and 3, a worn item, consumables, a worn consumable, an unweighed item, and an item in two kits.

Create `supabase/tests/01300_list_contents.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- gear.list_contents and gear.list_weight (spec sections 6, 7 and 13).
-- Fixture, built by Pat through the API: Base kit B (tent; rain jacket x2;
-- stove), Cook kit C (stove x3; Fuel bag F nested inside it), Fuel bag F
-- (fuel canister x2, consumable; lighter with no weight). Trip T links B and
-- C and has trip-only entries: the rain jacket (x1, worn: it overrides B's
-- entry), food (consumable) and a snack (consumable and worn). Trip T2 links
-- B only. Sam is another household. B is made before C, so the stove's two
-- equally short routes go to B (lower collection id).
begin;
select plan(24);

select tests.create_user('lc-pat@example.test') as pat \gset
select tests.create_user('lc-sam@example.test') as sam \gset
create temporary table k as
  select (select id from forge.collection_type where key = 'kit') as kit,
         (select id from forge.collection_type where key = 'trip') as trip,
         (select id from forge.trait where key = 'weight') as weight,
         (select id from forge.trait where key = 'consumable') as consumable,
         (select id from forge.trait where key = 'worn') as worn;
grant select on k to authenticated;

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
insert into forge.collection (collection_type_id, name) select kit, 'TEST Base kit' from k returning id as b \gset
insert into forge.collection (collection_type_id, name) select kit, 'TEST Cook kit' from k returning id as c \gset
insert into forge.collection (collection_type_id, name) select kit, 'TEST Fuel bag' from k returning id as f \gset
insert into forge.collection (collection_type_id, name) select trip, 'TEST Trip' from k returning id as t \gset
insert into forge.collection (collection_type_id, name) select trip, 'TEST Other trip' from k returning id as t2 \gset

insert into forge.item (name) values ('TEST tent') returning id as tent \gset
insert into forge.item (name) values ('TEST rain jacket') returning id as jacket \gset
insert into forge.item (name) values ('TEST stove') returning id as stove \gset
insert into forge.item (name) values ('TEST fuel canister') returning id as fuel \gset
insert into forge.item (name) values ('TEST lighter') returning id as lighter \gset
insert into forge.item (name) values ('TEST food') returning id as food \gset
insert into forge.item (name) values ('TEST snack') returning id as snack \gset

insert into forge.item_type (item_id, type_id, is_primary)
select v.item_id, ty.id, true
from (values (:tent, 'tent'), (:jacket, 'rain_gear'), (:stove, 'stove'), (:fuel, 'fuel'),
             (:lighter, 'other'), (:food, 'food'), (:snack, 'food')) as v (item_id, type_key)
join forge.type ty on ty.key = v.type_key;
insert into forge.item_trait (item_id, trait_id, value_num)
select v.item_id, k.weight, v.grams from k,
  (values (:tent, 1640), (:jacket, 310), (:stove, 85), (:fuel, 180), (:food, 900), (:snack, 100)) as v (item_id, grams);
insert into forge.item_trait (item_id, trait_id, value_bool)
select v.item_id, k.consumable, true from k, (values (:fuel), (:food), (:snack)) as v (item_id);

insert into forge.item_collection (item_id, collection_id, quantity) values
  (:tent, :b, 1), (:jacket, :b, 2), (:stove, :b, 1),
  (:stove, :c, 3),
  (:fuel, :f, 2), (:lighter, :f, 1),
  (:jacket, :t, 1), (:food, :t, 1), (:snack, :t, 1);
insert into forge.collection_member (parent_collection_id, child_collection_id) values
  (:c, :f), (:t, :b), (:t, :c), (:t2, :b);
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool)
select v.item_id, :t, k.worn, true from k, (values (:jacket), (:snack)) as v (item_id);

-- Contents: one row per item, with the entry it is reached by.
select results_eq(
  format($$select item_name, type_key, case via_collection_id when %s then 'trip' when %s then 'base' when %s then 'cook' when %s then 'fuel' end,
                  path, quantity, weight_g, line_weight_g, is_worn, is_consumable
           from gear.list_contents(%s) order by item_name collate "C"$$, :t, :b, :c, :f, :t),
  $$values
    ('TEST food'::text, 'food'::text, 'trip'::text, ''::text, 1, 900::numeric, 900::numeric, false, true),
    ('TEST fuel canister', 'fuel', 'fuel', 'TEST Fuel bag', 2, 180, 360, false, true),
    ('TEST lighter', 'other', 'fuel', 'TEST Fuel bag', 1, null, null, false, false),
    ('TEST rain jacket', 'rain_gear', 'trip', '', 1, 310, 310, true, false),
    ('TEST snack', 'food', 'trip', '', 1, 100, 100, true, true),
    ('TEST stove', 'stove', 'base', 'TEST Base kit', 1, 85, 85, false, false),
    ('TEST tent', 'tent', 'base', 'TEST Base kit', 1, 1640, 1640, false, false)$$,
  'a trip lists every item once, with its entry''s quantity, path and flags');
select is((select type_name from gear.list_contents(:t) where item_id = :jacket), 'Rain gear', 'type_name is the primary type''s name');
select is((select count(*) from gear.list_contents(:t) where item_id = :jacket), 1::bigint,
  'override: an item in a kit and on the trip appears once');
select is((select quantity::text || ',' || is_worn::text from gear.list_contents(:t) where item_id = :jacket), '1,true',
  'override: the trip''s own quantity and worn setting win over the kit''s');
select is((select quantity::text || ',' || is_worn::text from gear.list_contents(:b) where item_id = :jacket), '2,false',
  'and the kit itself keeps its own entry');
select is((select via_collection_id from gear.list_contents(:t) where item_id = :stove), :b,
  'an item in two kits on one trip shows once, under the kit with the lower id');
select is((select string_agg(item_name, ',' order by item_name collate "C") || '|' || string_agg(quantity::text, ',' order by item_name collate "C")
           from gear.list_contents(:c)), 'TEST fuel canister,TEST lighter,TEST stove|2,1,3',
  'a kit lists its own items and its nested kit''s, with their quantities');
select is((select count(*) from gear.list_contents(:t) where checked_at is not null), 0::bigint, 'nothing is ticked yet');

-- Totals, by hand: total 1640 + 310 + 85 + 360 + 900 + 100 = 3395; worn 310 + 100 = 410;
-- consumable 360 + 900 = 1260 (the worn snack counts as worn only); base 3395 - 410 - 1260 = 1725.
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :t),
  $$values (3395::numeric, 1725::numeric, 410::numeric, 1260::numeric, 7, 0, 1)$$,
  'the trip''s totals match the hand-computed ones, with a worn consumable counted as worn only');
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :c),
  $$values (615::numeric, 255::numeric, 0::numeric, 360::numeric, 3, 0, 1)$$,
  'a kit''s totals: 85 x 3 + 180 x 2, with the canisters consumable');
select is((select total_g from gear.list_weight(:t)), (select sum(line_weight_g) from gear.list_contents(:t)),
  'the total always matches the list');
insert into forge.collection (collection_type_id, name) select kit, 'TEST Empty kit' from k returning id as e \gset
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :e),
  $$values (0::numeric, 0::numeric, 0::numeric, 0::numeric, 0, 0, 0)$$,
  'an empty kit has one row of zeros');

-- Check-off is per trip: both trips use the base kit.
select forge.set_item_checked(:t, :tent, true);
select forge.set_item_checked(:t, :jacket, true);
select is((select checked_count from gear.list_weight(:t)), 2, 'ticking on a trip counts on that trip');
select is((select checked_count from gear.list_weight(:t2)), 0, 'and not on another trip that uses the same kit');
select ok((select checked_at is not null from gear.list_contents(:t) where item_id = :tent), 'list_contents shows the tick time');
select is((select count(*) from gear.list_contents(:b) where checked_at is not null), 0::bigint, 'the kit itself shows no ticks');

-- Isolation: another household gets nothing, even with the right ids.
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from gear.list_contents(:t)), 0::bigint, 'another household gets no rows from list_contents');
select is((select count(*) from gear.list_weight(:t)), 0::bigint, 'and no row from list_weight');
select is((select count(*) from gear.list_weight(:e)), 0::bigint, 'not even for an empty kit');
select tests.authenticate_as_anon();
select throws_ok(format('select * from gear.list_contents(%s)', :t), '42501', null, 'anon cannot call list_contents');
select throws_ok(format('select * from gear.list_weight(%s)', :t), '42501', null, 'anon cannot call list_weight');

-- Archiving drops an item or a kit from every trip's contents and totals.
select tests.authenticate_as(:'pat'::uuid);
update forge.item set is_active = false where id = :lighter;
select is((select item_count::text || ',' || unweighed_count::text from gear.list_weight(:t)), '6,0',
  'an archived item drops out of the trip and its counts');
update forge.collection set is_active = false where id = :c;
select is((select string_agg(item_name, ',' order by item_name collate "C") from gear.list_contents(:t)),
  'TEST food,TEST rain jacket,TEST snack,TEST stove,TEST tent',
  'an archived kit drops out with its nested kit (the stove stays, through the base kit)');
select is((select total_g from gear.list_weight(:t)), 3035::numeric, 'and the totals follow (3395 - 360)');
select tests.clear_authentication();

select * from finish();
rollback;
~~~

- [x] **Step 7: Write `supabase/tests/01400_save_item.test.sql`**

Create `supabase/tests/01400_save_item.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- gear.save_item: one transaction, under the caller's row level security.
-- Pat saves his own items; Sam is another household.
begin;
select plan(18);

select tests.create_user('si-pat@example.test') as pat \gset
select tests.create_user('si-sam@example.test') as sam \gset
create temporary view saved as
  select i.id, i.name, ty.key as type_key,
         (select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_bool::text, v.value_date::text), ','
                            order by tr.key collate "C")
          from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = i.id) as traits
  from forge.item i
  left join forge.item_type it on it.item_id = i.id and it.is_primary
  left join forge.type ty on ty.id = it.type_id;
grant select on saved to authenticated;

select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam stove', 'stove', '{"weight": 85}') as sam_item \gset
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile() as pat_household \gset

-- A new item: name, primary type and trait values, in the caller's household.
select gear.save_item('TEST canteen', 'water_container', '{"weight": 354, "brand": " Nalgene ", "model": "", "consumable": false}') as item \gset
select is((select name || '|' || type_key || '|' || traits from saved where id = :item),
  'TEST canteen|water_container|brand=Nalgene,weight=354',
  'a new item gets its type and its values; an empty string and false store no row; text is trimmed');
select is((select household_id from forge.item where id = :item), :pat_household, 'a new item goes to the caller''s default household');
select is((select created_by from forge.item where id = :item), :'pat'::uuid, 'and is stamped with the caller');
select is((select count(*) from forge.item_type where item_id = :item and is_primary), 1::bigint, 'it has one primary type');

-- Saving again replaces the name, the type and every value.
select is(gear.save_item('TEST water', 'water', '{"weight": 1000, "consumable": true}', :item), :item, 'saving an item returns its id');
select is((select name || '|' || type_key || '|' || traits from saved where id = :item),
  'TEST water|water|consumable=true,weight=1000', 'a save replaces the name, the type and all the values (the brand is gone)');
select is((select count(*) from forge.item_type where item_id = :item), 1::bigint, 'the old type is gone, not kept beside the new one');
select gear.save_item('TEST water', 'water', '{"weight": 1000, "consumable": false}', :item);
select is((select traits from saved where id = :item), 'weight=1000', 'false removes a boolean value');

-- A bad value rolls the whole save back.
select throws_ok(format($$select gear.save_item('TEST renamed', 'tent', '{"weight": "heavy"}', %s)$$, :item), '22P02', null,
  'a weight that is not a number is refused');
select is((select name || '|' || type_key || '|' || traits from saved where id = :item), 'TEST water|water|weight=1000',
  'and nothing of that save is kept: not the name, the type or the values');
select throws_ok($$select gear.save_item('TEST tarp', 'no_such_type', '{}')$$, '22023', null, 'an unknown type is refused');
select throws_ok($$select gear.save_item('TEST tarp', 'tarp', '{"worn": true}')$$, '22023', null,
  'a trait the type doesn''t offer is refused (worn belongs to list entries)');
select throws_ok($$select gear.save_item('  ', 'tarp', '{}')$$, '23514', null, 'an empty name is refused');
select is((select count(*) from forge.item where name like 'TEST tarp%' or btrim(name) = ''), 0::bigint, 'and the refused new items were not created');

-- Another household's item: refused before anything changes.
select throws_ok(format($$select gear.save_item('TEST stolen', 'tent', '{"weight": 1}', %s)$$, :sam_item), '42501', null,
  'saving another household''s item is refused');
select tests.clear_authentication();
select is((select name || '|' || type_key || '|' || traits from saved where id = :sam_item), 'TEST Sam stove|stove|weight=85',
  'and that item keeps its name, type and values');
select is((select count(*) from forge.item where name = 'TEST water'), 1::bigint, 'Pat''s item is still there once');

select tests.authenticate_as_anon();
select throws_ok($$select gear.save_item('TEST anon', 'tent', '{}')$$, '42501', null, 'anon cannot call save_item');
select tests.clear_authentication();

select * from finish();
rollback;
~~~

- [x] **Step 8: Write `supabase/seed.sql` with the sample data**

The whole file again: Task 3's users, households and settings unchanged, then the sample gear, kits and trips. Sam's small set is there on purpose: the loop's console check follows at most 25 links per person, and Pat's 27 item links would use up his crawl before it reached a kit or a trip. Each person's sample data goes in only while their household has no items and no lists, so renaming or deleting a sample trip never brings back a second set.

Create `supabase/seed.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- Local development seed: the three dev users, their households and their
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
  ('9ea70000-0000-4000-8000-000000000003'::uuid, 'sam@gearforge.test', 'Sam Hiker', 'gearforge-sam')
) as v (id, email, display_name, secret)
on conflict (id) do nothing;

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select u.id, u.id, u.id::text, 'email',
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), now(), now(), now()
from auth.users u
where u.id in ('9ea70000-0000-4000-8000-000000000001', '9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003')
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
                              '9ea70000-0000-4000-8000-000000000003']::uuid[] loop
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
    ('9ea70000-0000-4000-8000-000000000003', 'metric')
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
~~~

- [x] **Step 9: Verify Task 4**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in supabase/migrations/20261117000200_create_gear_vocabulary.sql supabase/migrations/20261117000300_create_list_functions.sql supabase/migrations/20261117000400_create_save_item.sql supabase/tests/01200_gear_vocabulary.test.sql supabase/tests/01300_list_contents.test.sql supabase/tests/01400_save_item.test.sql supabase/seed.sql; do plan_match 4 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "7 MATCH"
sha256sum -c --quiet - <<'SUMS' && echo "FORGEDB v0.2.0 OK"
e0e9b5eb2b4ff0c0479bb3e4bddc695a2ba0841bc486629ec50ad4091a654fbb  supabase/migrations/20261108000000_create_forge_schemas.sql
fc980e35e789180303174ebb3396497c76f92cf307f8e12a050c840475c97de1  supabase/migrations/20261109000100_create_profile.sql
6240264233110a9180ee88f4f564dbcf2e86332b086848142a2a9b3ad9919b80  supabase/migrations/20261109000200_create_household.sql
268b359b0f019a23be19e9329757a8033dfca4a3cf5fa9e59061473a5943dac1  supabase/migrations/20261109000300_create_household_functions.sql
7dea1450de723d0ac69032e58da0a512a67ac372b71ca48247da252f1ae6e0b8  supabase/migrations/20261109000400_create_vocabulary.sql
2ce23c66af14d4aa9f7a86baf1b926e20e9779ff032e511aef80361fcc8923ae  supabase/migrations/20261109000500_create_item.sql
52e62a80d78731b124648103083888f58c313fe0d9f2b8236c3c0f689ec53fb4  supabase/migrations/20261109000600_create_collection.sql
0d78858c8ed53e8ba28daef0bae7cc35164e1c1187429a2218a807abab64a650  supabase/migrations/20261109000700_create_trait_value_guards.sql
2b18d3d5cad556e1afb411343deaff40a944a740f8871f30b351a32dd5f6b41b  supabase/migrations/20261109000800_create_access_helpers.sql
84e5f02e01a62cca6a16e26f5bf2192a1c8311d2c6c76d8c25a3137eacd59029  supabase/migrations/20261109000900_create_policies.sql
3bf2f9108d5602832ba8f7f36b96b01f9bb6d400711c162a95a0974eff3d45e5  supabase/migrations/20261109001000_create_check_off.sql
2a7b0fbb06ce2f8d0f6b1d6cd8f3a4248e272245bf8c5c7bf2844dead3626f95  supabase/migrations/20261116000100_add_item_collection_quantity.sql
a3aeaae58dfe5984a45ca465e797d09cc653b49c09c3d4f45ce37d6b636ad2b9  supabase/migrations/20261116000200_create_item_collection_trait.sql
e15021870ac4f974ba901e131da6225203157be9ffc025e9508d8273570b4b58  supabase/migrations/20261116000300_extend_trait_value_guards.sql
ddc9f233efb36a42e25b29b84a0aa153ca88cf709431577348e43df8fcca1aeb  supabase/tests/00000_test_helpers.test.sql
929b5e79f9c25069cf7fd967620764f43516a30a8e0164bb7146b44d6b2d6fd1  supabase/tests/00010_test_helpers_work.test.sql
51b8e501869e9b47f4db4f23ba0dfa40493d9cbf2a51da45b4c09de3c742bae1  supabase/tests/00100_conventions.test.sql
e636086a47f06c37538c0fb4a932ad19dde4ec61687e42bcc2f61ead457d5e2b  supabase/tests/00200_profile.test.sql
278af7e81036509483c497a1e8fa026687d1d3691d836a72f9c86071eb02bc48  supabase/tests/00300_household.test.sql
f5f125a2c86bc4b17628120d9fac55df8e47cc40be3a788caba75009978d0baa  supabase/tests/00310_household_functions.test.sql
c3a2d08e86898853145a33c335aaa66566cb2aa7e093968f9363ccb5421838e3  supabase/tests/00320_vocabulary.test.sql
ffd59b16f6b346b1762c0069826d37ec2d73292941f92f706158bbd6d27ac6d7  supabase/tests/00400_item.test.sql
3561dfeaa876876f2251682d0c8f464421a81640e9a5fd3f8fc7edf177b6e2c1  supabase/tests/00410_collection.test.sql
cdb6d59f8baff1eb42be942282331c1053153cce7b3356b9f434069e9747ad70  supabase/tests/00500_isolation.test.sql
966007faffce36ed16106e125e6c7ccc7ed5852dce0ebc6843377f213c9bcfaa  supabase/tests/00510_household_roles.test.sql
e9f5afdbf9a419ed40c602860062a65162d42bbac44dd06ee510538090418f21  supabase/tests/00520_sharing.test.sql
4c0c0a98a2e6a855d6e34051796c0fe1457cd1277da17c3fe8cd6519470cbc40  supabase/tests/00530_profile_visibility.test.sql
39fdaa5be1825c727e8bd9172f2088d3e8818bd3d6560f5a00fd90561dd044be  supabase/tests/00540_helper_exposure.test.sql
df39ef4bc684cbcb29fc021d1716308e14091d14fee29ac89539f9df4f603c9f  supabase/tests/00600_check_off.test.sql
4bde8f0c73c90cb9acd72a82bd2e1ad67ba2efa1b6fb7309d4bbe29107bf6ba3  supabase/tests/00700_link_quantity_and_traits.test.sql
SUMS
# expect: FORGEDB v0.2.0 OK   (all 30 files present and identical to the tag v0.2.0, commit 331fe24)
ls supabase/migrations/ | awk '$0 < "20261117000000"' | wc -l; ls supabase/tests/ | awk '$0 < "01000"' | wc -l
# expect: two lines: 14, then 16   (no ForgeDB file beyond v0.2.0's)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | tail -n 1
# expect: Result: PASS
{ echo 'begin;'; echo "select (select count(*) from forge.collection_type) || ',' || (select count(*) from forge.trait) || ',' || (select count(*) from forge.type) || ',' || (select count(*) from forge.type_trait);"; cat supabase/migrations/20261117000200_create_gear_vocabulary.sql; echo "select (select count(*) from forge.collection_type) || ',' || (select count(*) from forge.trait) || ',' || (select count(*) from forge.type) || ',' || (select count(*) from forge.type_trait);"; echo 'rollback;'; } | timeout 60 psql "$DATABASE_URL" -X -q -t -A -v ON_ERROR_STOP=1 | grep ,
# expect: two lines, both 2,7,33,132   (the vocabulary, and re-running its migration changes nothing; rolled back)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(proname || ':' || prosecdef, ',' order by proname collate \"C\") from pg_catalog.pg_proc where pronamespace = 'gear'::regnamespace"
# expect: list_contents:false,list_weight:false,save_item:false   (all three run as the caller)
timeout 60 psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -f supabase/seed.sql && echo SEED RERUN OK
# expect: SEED RERUN OK
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(split_part(u.email, '@', 1) || ':' || (select count(*) from forge.item i where i.household_id = s.default_household_id) || ':' || (select count(*) from forge.collection c where c.household_id = s.default_household_id), ' ' order by u.email collate \"C\") from auth.users u join forge.profile_setting s on s.profile_id = u.id where u.email like '%@gearforge.test'"
# expect: admin:0:0 pat:27:5 sam:5:3   (the re-run added nothing; Sam's set is small, so the console check reaches every kind of page)
PAT=$(curl -s -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d '{"email":"pat@gearforge.test","password":"gearforge-pat"}' | jq -r .access_token); for t in 'Boundary Waters' 'Lake day'; do id=$(timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select id from forge.collection where name = '$t'"); curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/list_weight" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $PAT" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d "{\"p_collection_id\": $id}" | jq -c 'map([.total_g, .base_g, .worn_g, .consumable_g, .item_count, .checked_count, .unweighed_count])'; done
# expect: two lines: [[9285,6425,1410,1450,18,4,1]], then []   (Pat's own trip through REST, and nothing for Sam's)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select count(*) from forge.item_collection_trait where trait_id = (select id from forge.trait where key = 'worn')"
# expect: 4   (Boundary Waters: rain jacket and boots; Superior Hiking Trail: boots; Lake day: rain shell)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/migrations/ supabase/tests/ | grep -v '^A'; echo "existing migrations and tests untouched exit $?"
# expect: only the line "existing migrations and tests untouched exit 1"   (a task only adds migration and test files)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
for f in $(ls supabase/migrations/*.sql | awk -F/ '$NF >= "20261117"'); do sed 's/--.*$//' "$f" | tr '\n' ' ' | tr ';' '\n' | tr 'A-Z' 'a-z' | grep -E '(create|alter|drop)( or replace)?( materialized)? (table|view|function|procedure|type|domain|sequence|extension)( if (not )?exists)? public\.|\bon (table |function |sequence |all tables in schema |all functions in schema |all sequences in schema |schema )?public\b|\bschema public\b|comment on [a-z ]+ public\.' | sed "s|^|$f: |"; done; echo "public grep done"
# expect: only the line "public grep done"   (no GearForge migration statement, even one spread over several lines, creates, changes or grants anything in public; references to public.profile are fine)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e supabase/migrations/20261117000200_create_gear_vocabulary.sql -e supabase/migrations/20261117000300_create_list_functions.sql -e supabase/migrations/20261117000400_create_save_item.sql -e supabase/tests/01200_gear_vocabulary.test.sql -e supabase/tests/01300_list_contents.test.sql -e supabase/tests/01400_save_item.test.sql -e supabase/seed.sql; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
```

- [x] **Step 10: Commit Task 4**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add supabase/migrations/20261117000200_create_gear_vocabulary.sql supabase/migrations/20261117000300_create_list_functions.sql supabase/migrations/20261117000400_create_save_item.sql supabase/tests/01200_gear_vocabulary.test.sql supabase/tests/01300_list_contents.test.sql supabase/tests/01400_save_item.test.sql supabase/seed.sql src/lib/database.types.ts ralphloop/task.md
git commit -m "Task 4: gear vocabulary, list_contents, list_weight, save_item and the sample data"
```

**QC (for Shawn, in Studio and the PR):**
- Studio, schema `forge`, table `type`: 33 gear types, from Backpack to Water filter, plus Other. Table `trait`: the seven traits, with `weight` in `g`.
- Studio, SQL editor: `select * from gear.list_weight((select id from forge.collection where name = 'Boundary Waters'))` gives total 9285, base 6425, worn 1410, consumable 1450, 18 items, 4 ticked, 1 unweighed. (The SQL editor runs as the owner, so this only shows the numbers; the tests prove the access rules.)
- The PR's `activity.md` shows Step 1 printed `PROOF RECORDED` and `FORGEDB v0.2.0 OK`, and the suite passing (427 tests).

---

## Task 5: My gear

**Files:** Create `src/lib/errors.ts`, `src/lib/useLoad.ts`, `src/lib/weight.ts`, `src/lib/vocabulary.ts`, `src/lib/items.ts`, `src/components/ui/Badge.tsx`, `src/components/ui/Chip.tsx`, `src/components/ui/WeightInput.tsx`, `src/components/ui/ConfirmDialog.tsx`, `src/pages/gear/GearListPage.tsx`, `src/pages/gear/ItemFormPage.tsx`. Replace `src/pages/HomePage.tsx`, `src/App.tsx`, `docs/superpowers/Design.md` and `docs/superpowers/style-task.md` (Chip added; Badge's neutral tone also marks archived).

**Interfaces:** Consumes: `gear.save_item(p_name, p_type_key, p_values, p_item_id)` (Task 4), `forge.item`, `forge.item_type`, `forge.item_trait`, `forge.item_collection`, `forge.type`, `forge.type_trait`, `forge.trait`, `forge.collection_type` (ForgeDB, through `supabase.schema('forge')`); the vocabulary (Task 4); `useAccount()` and `WeightUnit` (Task 3); the UI components (Task 2). Produces: `DbError` (with `code`), `failOn(error)`, `errorMessage(err)`, `errorCode(err)`; `useLoad(load) → { state: LoadState<T>, reload }`; `formatWeight(grams | null, unit)`, `weightInputUnit(unit)`, `gramsToInput(grams, unit)`, `inputToGrams(text, unit) → number | null | 'invalid'`, `GRAMS_PER_OUNCE`; `loadVocabulary() → { types: TypeDef[], traitIds, listTypeIds: { kit, trip } }`, `traitId(vocabulary, key)`, `CONSUMABLE_TYPE_KEYS`; `type GearItem = { id, name, isActive, typeId, typeKey, typeName, values }`, `loadItems()`, `loadItem(id)`, `createItem(draft)`, `updateItem(item, draft)`, `setItemArchived(id, isArchived)`, `countItemEntries(id)`, `deleteItem(id)`, `itemWeight(item)`, `itemText(item, key)`, `isConsumable(item)`; components `Badge({ tone })`, `Chip({ selected, onClick })`, `WeightInput({ label, unit, initialGrams, onChange, help })`, `ConfirmDialog({ open, title, confirmLabel, isDestructive, busy, onConfirm, onCancel })`; routes `/gear`, `/gear/new`, `/gear/:itemId`; a signed-in `/` goes to `/gear`.

- [x] **Step 1: Write the data modules for gear**

`weight.ts` is the only place weights are formatted or parsed (Design.md). Saving an item is one call to `gear.save_item` (Task 4): the name, the primary type and the trait values in one transaction.

Create `src/lib/errors.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
// Errors from Supabase calls, with the Postgres error code kept, so a page can
// tell "that would make a cycle" (23514) from anything else.
export class DbError extends Error {
  readonly code: string | null;

  constructor(message: string, code: string | null) {
    super(message);
    this.name = 'DbError';
    this.code = code;
  }
}

type SupabaseError = { message: string; code?: string | null } | null;

export function failOn(error: SupabaseError): void {
  if (error) throw new DbError(error.message, error.code ?? null);
}

export function errorMessage(err: unknown): string {
  return err instanceof Error ? err.message : String(err);
}

export function errorCode(err: unknown): string | null {
  return err instanceof DbError ? err.code : null;
}
~~~

Create `src/lib/useLoad.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { useCallback, useEffect, useState } from 'react';
import { errorMessage } from './errors.ts';

export type LoadState<T> = { status: 'loading' } | { status: 'error'; error: string } | { status: 'ready'; data: T };

type Result<T> = { load: () => Promise<T>; state: LoadState<T> };

// Runs load() whenever it changes (memoize it with useCallback) and keeps the
// result. reload() re-runs it and keeps showing the old data meanwhile, so a
// page doesn't flash a spinner after every change.
export function useLoad<T>(load: () => Promise<T>): { state: LoadState<T>; reload: () => Promise<void> } {
  const [result, setResult] = useState<Result<T> | null>(null);

  useEffect(() => {
    let active = true;
    load().then(
      (data) => {
        if (active) setResult({ load, state: { status: 'ready', data } });
      },
      (err: unknown) => {
        if (active) setResult({ load, state: { status: 'error', error: errorMessage(err) } });
      },
    );
    return () => {
      active = false;
    };
  }, [load]);

  const reload = useCallback(async () => {
    try {
      const data = await load();
      setResult({ load, state: { status: 'ready', data } });
    } catch (err) {
      setResult({ load, state: { status: 'error', error: errorMessage(err) } });
    }
  }, [load]);

  const state: LoadState<T> = result && result.load === load ? result.state : { status: 'loading' };
  return { state, reload };
}
~~~

Create `src/lib/weight.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
// The one place weights are formatted and parsed (Design.md: Weight summary).
// The database always holds grams; the person's weight unit only changes what
// they see and type.
import type { WeightUnit } from '../auth/account.ts';

export const GRAMS_PER_OUNCE = 28.349523125;

// metric: "850 g" below 1,000 g, then "11.4 kg". imperial: "12.3 oz" below
// 16 oz, then "3 lb 4.1 oz". No weight: an em dash.
export function formatWeight(grams: number | null, unit: WeightUnit): string {
  if (grams === null || !Number.isFinite(grams)) return '—';
  if (unit === 'metric') {
    if (grams < 1000) return `${Math.round(grams)} g`;
    return `${(grams / 1000).toFixed(1)} kg`;
  }
  const tenths = Math.round((grams / GRAMS_PER_OUNCE) * 10);
  if (tenths < 160) return `${(tenths / 10).toFixed(1)} oz`;
  const pounds = Math.floor(tenths / 160);
  return `${pounds} lb ${((tenths - pounds * 160) / 10).toFixed(1)} oz`;
}

// What WeightInput shows at its right edge.
export function weightInputUnit(unit: WeightUnit): string {
  return unit === 'metric' ? 'g' : 'oz';
}

// Grams as the person would type them: whole grams, or ounces to one decimal.
export function gramsToInput(grams: number | null, unit: WeightUnit): string {
  if (grams === null) return '';
  return unit === 'metric' ? String(Math.round(grams)) : (grams / GRAMS_PER_OUNCE).toFixed(1);
}

// Typed text to whole grams: null for empty, 'invalid' for anything that
// isn't a number of zero or more.
export function inputToGrams(text: string, unit: WeightUnit): number | null | 'invalid' {
  const trimmed = text.trim();
  if (trimmed === '') return null;
  const value = Number(trimmed);
  if (!Number.isFinite(value) || value < 0) return 'invalid';
  return Math.round(unit === 'metric' ? value : value * GRAMS_PER_OUNCE);
}
~~~

Create `src/lib/vocabulary.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// GearForge's vocabulary (a migration, not user data): gear types, the traits
// each one offers, and the two list kinds. It doesn't change while the app
// runs, so it is loaded once.
export type TraitDef = { id: number; key: string; label: string; dataType: string; unit: string | null };
export type TypeDef = { id: number; key: string; name: string; traits: TraitDef[] };
export type ListKind = 'kit' | 'trip';
export type Vocabulary = {
  types: TypeDef[];
  traitIds: Map<string, number>;
  listTypeIds: Record<ListKind, number>;
};

// The add form pre-ticks "consumable" for these types (spec section 3).
export const CONSUMABLE_TYPE_KEYS = new Set(['fuel', 'food', 'water']);

let cached: Promise<Vocabulary> | null = null;

async function fetchVocabulary(): Promise<Vocabulary> {
  const forge = supabase.schema('forge');
  const [types, traits, listTypes] = await Promise.all([
    forge.from('type').select('id, key, name, type_trait(sort_order, trait(id, key, label, data_type, unit))'),
    forge.from('trait').select('id, key'),
    forge.from('collection_type').select('id, key').in('key', ['kit', 'trip']),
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
          ? [{ id: tt.trait.id, key: tt.trait.key, label: tt.trait.label, dataType: tt.trait.data_type, unit: tt.trait.unit }]
          : [],
      ),
  }));
  // By name, with "Other" last.
  typeDefs.sort((a, b) => (a.key === 'other' ? 1 : 0) - (b.key === 'other' ? 1 : 0) || a.name.localeCompare(b.name));

  const ids = new Map((listTypes.data ?? []).map((c) => [c.key, c.id]));
  const kit = ids.get('kit');
  const trip = ids.get('trip');
  if (kit === undefined || trip === undefined) throw new Error('The kit and trip list kinds are missing from the vocabulary.');

  return {
    types: typeDefs,
    traitIds: new Map((traits.data ?? []).map((t) => [t.key, t.id])),
    listTypeIds: { kit, trip },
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
~~~

Create `src/lib/items.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';
import type { TypeDef } from './vocabulary.ts';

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
};

// What the add and edit form saves: the name, the type, and a value for each
// of the type's traits (null or '' means none).
export type ItemDraft = {
  name: string;
  type: TypeDef;
  values: Record<string, TraitValue | null>;
};

const ITEM_COLUMNS =
  'id, name, is_active, item_type(is_primary, type(id, key, name)), item_trait(value_text, value_num, value_bool, value_date, trait(key))';

type ItemRow = {
  id: number;
  name: string;
  is_active: boolean;
  item_type: { is_primary: boolean; type: { id: number; key: string; name: string } | null }[];
  item_trait: {
    value_text: string | null;
    value_num: number | null;
    value_bool: boolean | null;
    value_date: string | null;
    trait: { key: string } | null;
  }[];
};

function toGearItem(row: ItemRow): GearItem {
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
  };
}

export function itemWeight(item: GearItem): number | null {
  return typeof item.values.weight === 'number' ? item.values.weight : null;
}

export function itemText(item: GearItem, key: string): string {
  const value = item.values[key];
  return typeof value === 'string' ? value : '';
}

export function isConsumable(item: GearItem): boolean {
  return item.values.consumable === true;
}

// Every item of the person's household, by name.
export async function loadItems(): Promise<GearItem[]> {
  const { data, error } = await supabase.schema('forge').from('item').select(ITEM_COLUMNS).order('name');
  failOn(error);
  return ((data ?? []) as ItemRow[]).map(toGearItem);
}

export async function loadItem(id: number): Promise<GearItem | null> {
  const { data, error } = await supabase.schema('forge').from('item').select(ITEM_COLUMNS).eq('id', id).maybeSingle();
  failOn(error);
  return data ? toGearItem(data as ItemRow) : null;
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

// One call, one transaction: gear.save_item writes the name, the primary
// type and every trait value together, under the caller's row level security
// (a false boolean is stored as no row). A new item goes to the person's
// default household.
export async function createItem(draft: ItemDraft): Promise<number> {
  const { data, error } = await supabase
    .schema('gear')
    .rpc('save_item', { p_name: draft.name.trim(), p_type_key: draft.type.key, p_values: draftValues(draft) });
  failOn(error);
  return data!;
}

export async function updateItem(item: GearItem, draft: ItemDraft): Promise<void> {
  const { error } = await supabase.schema('gear').rpc('save_item', {
    p_name: draft.name.trim(),
    p_type_key: draft.type.key,
    p_values: draftValues(draft),
    p_item_id: item.id,
  });
  failOn(error);
}

export async function setItemArchived(id: number, isArchived: boolean): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').update({ is_active: !isArchived }).eq('id', id);
  failOn(error);
}

// How many kits and trips list the item directly (for the delete dialog).
export async function countItemEntries(id: number): Promise<number> {
  const { count, error } = await supabase
    .schema('forge')
    .from('item_collection')
    .select('item_id', { count: 'exact', head: true })
    .eq('item_id', id);
  failOn(error);
  return count ?? 0;
}

// Deleting an item removes it from every kit and trip; the lists survive.
export async function deleteItem(id: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').delete().eq('id', id);
  failOn(error);
}
~~~

- [x] **Step 2: Write Badge, Chip, WeightInput and ConfirmDialog, and add Chip to Design.md**

Chip (the type filter on My gear) is new, so it goes into `Design.md` in this same step (`style-task.md`). Badge's `neutral` tone also marks archived gear and lists.

Create `src/components/ui/Badge.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

type Tone = 'neutral' | 'accent' | 'warning';

const TONE: Record<Tone, string> = {
  neutral: 'bg-gray-100 text-gray-700',
  accent: 'bg-accent-50 text-accent-700',
  warning: 'bg-warning-50 text-warning-700',
};

// Design.md: Badge. neutral for worn and archived, accent for consumable,
// warning for no weight.
export default function Badge({ tone = 'neutral', children }: { tone?: Tone; children: ReactNode }) {
  return <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${TONE[tone]}`}>{children}</span>;
}
~~~

Create `src/components/ui/Chip.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

type ChipProps = {
  selected: boolean;
  onClick: () => void;
  children: ReactNode;
};

// A filter you switch on and off (Design.md: Chip), such as a type on My gear.
export default function Chip({ selected, onClick, children }: ChipProps) {
  const tone = selected
    ? 'bg-accent-50 border-accent-500 text-accent-700'
    : 'bg-white border-gray-300 text-gray-700 hover:bg-gray-50';
  return (
    <button
      type="button"
      aria-pressed={selected}
      onClick={onClick}
      className={`inline-flex items-center rounded-full border px-2 py-0.5 text-sm ${tone} focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500`}
    >
      {children}
    </button>
  );
}
~~~

Create `src/components/ui/WeightInput.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useId, useState } from 'react';
import type { WeightUnit } from '../../auth/account.ts';
import { gramsToInput, inputToGrams, weightInputUnit } from '../../lib/weight.ts';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

type WeightInputProps = {
  label: string;
  unit: WeightUnit;
  initialGrams: number | null;
  onChange: (value: { grams: number | null; isValid: boolean }) => void;
  help?: string;
};

// The person types in their own unit (g, or oz); the parent always gets whole
// grams, or null for "no weight" (Design.md: WeightInput).
export default function WeightInput({ label, unit, initialGrams, onChange, help }: WeightInputProps) {
  const id = useId();
  const [text, setText] = useState(() => gramsToInput(initialGrams, unit));
  const parsed = inputToGrams(text, unit);
  const error = parsed === 'invalid' ? 'Enter a number, such as 12.5, or leave it empty.' : null;

  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <div className="relative">
        <input
          id={id}
          inputMode="decimal"
          className={`${fieldClasses(Boolean(error))} pr-8 text-right tabular-nums`}
          value={text}
          onChange={(e) => {
            setText(e.target.value);
            const next = inputToGrams(e.target.value, unit);
            onChange(next === 'invalid' ? { grams: null, isValid: false } : { grams: next, isValid: true });
          }}
        />
        <span className="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-2 text-sm text-gray-500">
          {weightInputUnit(unit)}
        </span>
      </div>
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
~~~

Create `src/components/ui/ConfirmDialog.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useEffect, type ReactNode } from 'react';
import Button from './Button.tsx';

type ConfirmDialogProps = {
  open: boolean;
  title: string;
  children: ReactNode;
  confirmLabel: string;
  isDestructive?: boolean;
  busy?: boolean;
  onConfirm: () => void;
  onCancel: () => void;
};

// The one confirmation pattern (Design.md: Confirm dialog). Every delete says
// what else is affected. Escape cancels. Never the browser's own confirm().
export default function ConfirmDialog({
  open,
  title,
  children,
  confirmLabel,
  isDestructive = true,
  busy = false,
  onConfirm,
  onCancel,
}: ConfirmDialogProps) {
  useEffect(() => {
    if (!open) return;
    function handleKey(event: KeyboardEvent) {
      if (event.key === 'Escape') onCancel();
    }
    window.addEventListener('keydown', handleKey);
    return () => window.removeEventListener('keydown', handleKey);
  }, [open, onCancel]);

  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4">
      <div role="alertdialog" aria-modal="true" aria-labelledby="confirm-dialog-title" className="w-full max-w-md rounded bg-white p-4 shadow-lg">
        <h2 id="confirm-dialog-title" className="text-base font-semibold text-gray-900">
          {title}
        </h2>
        <div className="mt-2 text-sm text-gray-600">{children}</div>
        <div className="mt-4 flex justify-end gap-2">
          <Button variant="secondary" onClick={onCancel} disabled={busy}>
            Cancel
          </Button>
          <Button variant={isDestructive ? 'danger' : 'primary'} onClick={onConfirm} disabled={busy}>
            {confirmLabel}
          </Button>
        </div>
      </div>
    </div>
  );
}
~~~

Create `docs/superpowers/Design.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge design system (v1 prototyping look)

The visual source of truth for GearForge v1. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: a prototyping look** (Shawn, 2026-11-15). It is dense and text-first, like a well-made spreadsheet. GearForge gets a fresh, real visual design of its own once the framework is built. Until then this file is binding.

Based on MyGear's `Design.MD` (same palette, same four button variants), with three changes:
- **Density:** the whitespace is tightened.
- **Tailwind v4:** the tokens live in CSS.
- **GearForge's own patterns:** lists, kits, trips and weights.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`).

## Principles

- **Dense, not cramped.** Tight rows and small gaps, so a trip with 40 items fits on one laptop screen without scrolling. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Neutral first, colour second.** The UI is mostly gray, white and black. Colour is for the one accent and for semantic states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Boring is correct.** No gradients, no animation for its own sake, no shadows on everything.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, …). The `gray` scale replaces Tailwind's default gray.

```css
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}
```

**Usage**
- **Page background:** `bg-gray-50`. Content surfaces are `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Borders and dividers:** `border-gray-200`.
- **Primary actions and links:** `accent-600`, hover `accent-700`.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

| Role | Classes |
|---|---|
| Page title (h1) | `text-xl font-semibold text-gray-900` |
| Section title (h2) | `text-base font-semibold text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-medium text-gray-700` |
| Table header, badge, small caption | `text-xs` (the only places `text-xs` is used) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

Use Tailwind's default line height.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `3` = 12px, `4` = 16px, `6` = 24px. **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-3 sm:px-4 py-4` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-3` |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-3 py-1.5` |
| Input | `px-2 py-1.5` |
| Table cell | `px-2 py-1` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- `rounded` (4px) for buttons, inputs, cards and panels. `rounded-full` only for badges.
- **No shadows**, except `shadow-lg` on the confirm dialog's panel, so it stands off the page.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-accent-600 text-white hover:bg-accent-700
secondary: bg-white text-gray-700 border border-gray-300 hover:bg-gray-50
danger:    bg-white text-danger-700 border border-danger-500 hover:bg-danger-50
ghost:     text-accent-600 hover:text-accent-700 hover:underline (no padding, border or background)
all but ghost: px-3 py-1.5 rounded text-sm font-medium
all:       disabled:opacity-50 disabled:cursor-not-allowed
           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all").

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-medium text-gray-700 mb-1
field:  w-full rounded border border-gray-300 bg-white px-2 py-1.5 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### WeightInput (`WeightInput.tsx`)

A number field with the user's unit shown at its right edge (`g`, or `oz`). The user types in their unit; the component reports **grams** (an integer) to its parent. Same field classes as Input. Empty means "no weight".

### Checkbox (`Checkbox.tsx`)

```
wrapper: inline-flex items-center gap-2 text-sm text-gray-700
box:     h-4 w-4 rounded border-gray-300 accent-accent-600
         focus:outline-none focus:ring-2 focus:ring-accent-500
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page.

### Card (`Card.tsx`)

`bg-white border border-gray-200 rounded p-3`. Use cards only where something must stand apart (a form, a summary). Lists and tables sit straight on a white panel, not in nested cards.

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
table:      w-full text-sm bg-white border border-gray-200 rounded
header row: bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide
cells:      px-2 py-1 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-gray-200, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th` and `Td`. `Th` and `Td` take `numeric` to right-align. The table scrolls sideways inside its own `overflow-x-auto` wrapper at phone width; the page never does.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line at every width over 400px:

```
row:  flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50
      [checkbox, trip only] [name, flex-1, truncate] [quantity] [weight] [badges] [row action]
```

Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns (`w-10` and `w-20`), so the columns line up down the list.

### Group header (`GroupHeader.tsx`)

The heading over one kit's rows on a trip, or over "Trip only":

```
flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1
  [name: text-sm font-semibold text-gray-900, flex-1] [ticked count "4/6": text-xs text-gray-500 tabular-nums]
  [Tick all: Button ghost]
```

### Weight summary (`WeightSummary.tsx`)

The totals strip at the top of a kit or trip:

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
  order: Total, Base, Worn, Consumables
  if unweighed_count > 0: text-warning-700 "3 items have no weight"
```

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium`. Tones:
- `neutral` (`bg-gray-100 text-gray-700`) for **worn** and **archived**;
- `accent` (`bg-accent-50 text-accent-700`) for **consumable**;
- `warning` (`bg-warning-50 text-warning-700`) for **no weight**.

### Chip (`Chip.tsx`)

A filter that is switched on or off, such as a type on My gear. A row of chips sits in `flex flex-wrap gap-2`, and one of them ("All") clears the filter.

```
base:     inline-flex items-center rounded-full border px-2 py-0.5 text-sm
          focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
on:       bg-accent-50 border-accent-500 text-accent-700
off:      bg-white border-gray-300 text-gray-700 hover:bg-gray-50
```

It is a button with `aria-pressed`. Never use a chip for navigation (that is a ButtonLink) or for an action.

### Alert (`Alert.tsx`)

```
base:    rounded border p-2 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `text-sm font-medium text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4
panel:   w-full max-w-md rounded bg-white p-4 shadow-lg
title:   text-base font-semibold text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Page header (`PageHeader.tsx`)

The top of every signed-in page:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 text-xl font-semibold text-gray-900] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`.

### Nav (`Nav.tsx`)

```
bar:    bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4
title:  text-sm font-semibold text-gray-900 ("GearForge")
links:  text-sm text-gray-600 hover:text-gray-900; active: text-gray-900 font-medium
right:  the display name (text-sm text-gray-500) and Sign out (Button ghost)
```

Links: Gear, Kits, Trips, Profile. The authenticated layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own). A detail page also has a "← Back to …" ghost link above its title.

## Layout

- **Every signed-in page:** Nav, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right.
- **Forms and settings:** single column, `max-w-md`.
- **Lists (gear, kits, trips):** full container width, a Table or a panel of List rows.
- **Phone width:** everything stacks to one column. A table scrolls inside its wrapper, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`).
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`).
- No shadows other than the dialog's.
- No `text-xs` for anything a person reads as body text.
- No second component that does an existing component's job.
~~~

Create `docs/superpowers/style-task.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# Loop instructions: styling and UI consistency

This keeps GearForge's UI consistent across many unattended loop passes, because "looks right" is something tests and type-checks don't catch. The worker prompt (rule 8) points every UI-touching step here.

## Before touching any UI code

1. Read `docs/superpowers/Design.md` if you haven't this session. It is the single source of truth for colours, spacing, type and component patterns.
2. Check `src/components/ui/` for a component that already does what you need (Button, ButtonLink, Input, Select, Textarea, WeightInput, Checkbox, Chip, Card, Table, ListRow, GroupHeader, WeightSummary, Badge, Alert, EmptyState, Spinner, ConfirmDialog, PageHeader, Nav). If it exists, import and use it. Never write a one-off version.
3. If the component you need is listed in `Design.md` but doesn't exist yet, create it in `src/components/ui/` exactly as `Design.md` describes, then use it.

## While building

- Use only the tokens, spacing scale and patterns in `Design.md`. No new hex value, no Tailwind colour outside the palette, no arbitrary value (`p-[13px]`), and no new shadow.
- If you genuinely need a pattern `Design.md` doesn't have, do both in the **same step**: add it to `Design.md` with the same level of detail as the existing entries, and implement it in `src/components/ui/`. Never improvise inline.
- Prefer composing existing components over new markup, even for a page that feels unique.

## Self-check before ticking a UI step

Run these from the worktree root. Each must print nothing:

```bash
grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'                     # arbitrary values (p-[13px], bg-[#fff]), in strings, templates or clsx()
grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'   # colours outside the palette
grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'   # shadows (only the dialog has one)
grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'   # hand-rolled buttons, including a multi-line <button
grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'  # hand-rolled checkboxes
grep -rnE 'window\.confirm' src/                                                    # native confirm
```

Then confirm by reading the step's own files:
- Weights, quantities and counts are right-aligned and `tabular-nums`, and are formatted only by `src/lib/weight.ts`.
- If a shared component was added, `Design.md` was updated in the same step.

If any check fails, fix it before ticking the step. Later steps tend to build on an inconsistency rather than fix it.

## Definition of done for a UI step

It renders and passes the gate, and also:
- it uses only `src/components/ui/` components and `Design.md` tokens;
- it doesn't duplicate an existing pattern with slightly different styling;
- it looks like it belongs on the same page as every other screen built so far.

## Escalation

If you keep wanting to deviate from `Design.md` for the same reason, the design system is missing something. Add it to `Design.md` properly; never deviate quietly.
~~~

- [x] **Step 3: Write the My gear pages and their routes**

The add form asks for the type first, then shows the type's fields from `type_trait`. It pre-ticks Consumable for food, fuel and water. Weight is typed in the person's unit and saved in grams.

Create `src/pages/gear/GearListPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useMemo, useState } from 'react';
import { Link } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import Chip from '../../components/ui/Chip.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { isConsumable, itemText, itemWeight, loadItems } from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

export default function GearListPage() {
  const { weightUnit } = useAccount();
  const { state } = useLoad(loadItems);
  const [typeKey, setTypeKey] = useState<string | null>(null);
  const [search, setSearch] = useState('');
  const [showArchived, setShowArchived] = useState(false);

  const items = useMemo(() => (state.status === 'ready' ? state.data : []), [state]);
  const shown = useMemo(() => items.filter((i) => showArchived || i.isActive), [items, showArchived]);
  // One chip per type the shown gear uses, by name.
  const types = useMemo(() => {
    const byKey = new Map<string, string>();
    for (const i of shown) if (i.typeKey && i.typeName) byKey.set(i.typeKey, i.typeName);
    return [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  }, [shown]);
  const needle = search.trim().toLowerCase();
  const rows = shown.filter((i) => (typeKey === null || i.typeKey === typeKey) && i.name.toLowerCase().includes(needle));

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
        <EmptyState title="No gear yet." description="Add your first item." action={addItem} />
      )}
      {state.status === 'ready' && items.length > 0 && (
        <>
          <div className="flex flex-wrap items-end gap-2">
            <div className="w-full sm:w-64">
              <Input label="Search by name" type="search" value={search} onChange={(e) => setSearch(e.target.value)} />
            </div>
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setShowArchived(e.target.checked)} />
          </div>
          <div className="flex flex-wrap gap-2">
            <Chip selected={typeKey === null} onClick={() => setTypeKey(null)}>
              All
            </Chip>
            {types.map(([key, name]) => (
              <Chip key={key} selected={typeKey === key} onClick={() => setTypeKey(typeKey === key ? null : key)}>
                {name}
              </Chip>
            ))}
          </div>
          {rows.length === 0 ? (
            <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />
          ) : (
            <Table>
              <THead>
                <Th>Name</Th>
                <Th>Type</Th>
                <Th>Brand</Th>
                <Th numeric>Weight</Th>
                <Th />
              </THead>
              <TBody>
                {rows.map((item) => (
                  <Tr key={item.id}>
                    <Td>
                      <Link to={`/gear/${item.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {item.name}
                      </Link>
                    </Td>
                    <Td>{item.typeName ?? ''}</Td>
                    <Td>{itemText(item, 'brand')}</Td>
                    <Td numeric>{formatWeight(itemWeight(item), weightUnit)}</Td>
                    <Td>
                      <div className="flex flex-wrap gap-2">
                        {isConsumable(item) && <Badge tone="accent">consumable</Badge>}
                        {itemWeight(item) === null && <Badge tone="warning">no weight</Badge>}
                        {!item.isActive && <Badge tone="neutral">archived</Badge>}
                      </div>
                    </Td>
                  </Tr>
                ))}
              </TBody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}
~~~

Create `src/pages/gear/ItemFormPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useState } from 'react';
import { useNavigate, useParams } from 'react-router';
import { useAccount, type WeightUnit } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightInput from '../../components/ui/WeightInput.tsx';
import { errorMessage } from '../../lib/errors.ts';
import {
  countItemEntries,
  createItem,
  deleteItem,
  loadItem,
  setItemArchived,
  updateItem,
  type GearItem,
  type TraitValue,
} from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { CONSUMABLE_TYPE_KEYS, loadVocabulary, type TraitDef, type Vocabulary } from '../../lib/vocabulary.ts';

// One-line hints at the point of use, by trait key.
const HINTS: Record<string, string> = {
  weight: 'Leave it empty if you haven’t weighed it yet.',
  consumable: 'Used up on a trip, like food or fuel. It counts toward consumable weight, not base weight.',
};

const BACK = (
  <ButtonLink to="/gear" variant="ghost">
    ← Back to gear
  </ButtonLink>
);

export default function ItemFormPage() {
  const { itemId } = useParams();
  const id = itemId === undefined ? null : Number(itemId);
  const load = useCallback(async () => {
    const vocabulary = await loadVocabulary();
    const item = id === null || !Number.isInteger(id) ? null : await loadItem(id);
    return { vocabulary, item };
  }, [id]);
  const { state } = useLoad(load);

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">This item couldn't be loaded: {state.error}</Alert>;
  if (id !== null && !state.data.item) {
    return (
      <div className="space-y-4">
        <PageHeader title="Item not found" back={BACK} />
        <EmptyState title="There's no such item in your gear." description="Go back to your gear list and pick one from there." />
      </div>
    );
  }
  return <ItemForm key={id ?? 'new'} vocabulary={state.data.vocabulary} item={state.data.item} />;
}

type FieldProps = {
  trait: TraitDef;
  value: TraitValue | null;
  unit: WeightUnit;
  onChange: (value: TraitValue | null, isValid?: boolean) => void;
};

// One trait's field, chosen by its data type (spec: the type's fields appear
// once it is chosen).
function TraitField({ trait, value, unit, onChange }: FieldProps) {
  const hint = HINTS[trait.key];
  if (trait.dataType === 'number' && trait.key === 'weight') {
    return (
      <WeightInput
        label={trait.label}
        unit={unit}
        initialGrams={typeof value === 'number' ? value : null}
        help={hint}
        onChange={({ grams, isValid }) => onChange(grams, isValid)}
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
  return (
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
}

function ItemForm({ vocabulary, item }: { vocabulary: Vocabulary; item: GearItem | null }) {
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const [typeId, setTypeId] = useState<number | null>(item?.typeId ?? null);
  const [name, setName] = useState(item?.name ?? '');
  const [values, setValues] = useState<Record<string, TraitValue | null>>(item?.values ?? {});
  const [invalid, setInvalid] = useState<Set<string>>(new Set());
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [confirming, setConfirming] = useState<number | null>(null);

  const type = vocabulary.types.find((t) => t.id === typeId) ?? null;
  const canSave = type !== null && name.trim() !== '' && invalid.size === 0 && !busy;

  function chooseType(next: string) {
    const nextType = vocabulary.types.find((t) => String(t.id) === next) ?? null;
    setTypeId(nextType?.id ?? null);
    // The add form pre-ticks consumable for food, fuel and water.
    if (!item && nextType) setValues((v) => ({ ...v, consumable: CONSUMABLE_TYPE_KEYS.has(nextType.key) }));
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

  function save() {
    if (!type) return;
    void run(async () => {
      const draft = { name, type, values };
      if (item) await updateItem(item, draft);
      else await createItem(draft);
      navigate('/gear');
    });
  }

  return (
    <div className="space-y-4">
      <PageHeader title={item ? item.name : 'Add item'} back={BACK} />
      <div className="max-w-md space-y-4">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              save();
            }}
          >
            {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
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
                {type.traits.map((trait) => (
                  <TraitField
                    key={trait.key}
                    trait={trait}
                    unit={weightUnit}
                    value={values[trait.key] ?? null}
                    onChange={(value, isValid) => setValue(trait.key, value, isValid)}
                  />
                ))}
              </>
            )}
            <div className="flex flex-wrap items-center gap-2">
              <Button type="submit" variant="primary" disabled={!canSave}>
                {item ? 'Save' : 'Add item'}
              </Button>
              <ButtonLink to="/gear" variant="ghost">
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
              <div className="flex flex-wrap gap-2">
                <Button
                  variant="secondary"
                  disabled={busy}
                  onClick={() =>
                    void run(async () => {
                      await setItemArchived(item.id, item.isActive);
                      navigate('/gear');
                    })
                  }
                >
                  {item.isActive ? 'Archive' : 'Unarchive'}
                </Button>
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
              await deleteItem(item.id);
              navigate('/gear');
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

Create `src/pages/HomePage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Navigate } from 'react-router';
import { useSession } from '../auth/session.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';
import Spinner from '../components/ui/Spinner.tsx';

export default function HomePage() {
  const session = useSession();
  if (session === undefined) return <Spinner />;
  // Signed in: My gear is the starting page.
  if (session) return <Navigate to="/gear" replace />;
  return (
    <div className="space-y-4">
      <PageHeader title="GearForge" />
      <p className="text-sm text-gray-700">
        A private, text-first gear list and trip packing planner. Keep your gear, group it into kits, and plan trips from
        those kits, with weights you can trust.
      </p>
      <div className="flex flex-wrap gap-2">
        <ButtonLink to="/sign-in" variant="primary">
          Sign in
        </ButtonLink>
        <ButtonLink to="/sign-up" variant="secondary">
          Create account
        </ButtonLink>
      </div>
    </div>
  );
}
~~~

Create `src/App.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Route, Routes } from 'react-router';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import HomePage from './pages/HomePage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route path="/gear" element={<GearListPage />} />
        <Route path="/gear/new" element={<ItemFormPage />} />
        <Route path="/gear/:itemId" element={<ItemFormPage />} />
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
~~~

- [x] **Step 4: Verify Task 5**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/errors.ts src/lib/useLoad.ts src/lib/weight.ts src/lib/vocabulary.ts src/lib/items.ts src/components/ui/Badge.tsx src/components/ui/Chip.tsx src/components/ui/WeightInput.tsx src/components/ui/ConfirmDialog.tsx docs/superpowers/Design.md docs/superpowers/style-task.md src/pages/gear/GearListPage.tsx src/pages/gear/ItemFormPage.tsx src/pages/HomePage.tsx src/App.tsx; do plan_match 5 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "15 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/weight-check.mjs <<'EOF'
// Task 5 check: src/lib/weight.ts formats and parses exactly as Design.md says.
const { formatWeight, inputToGrams, gramsToInput } = await import(`${process.cwd()}/src/lib/weight.ts`);
const cases = [
  [formatWeight(850, 'metric'), '850 g'], [formatWeight(999, 'metric'), '999 g'], [formatWeight(1000, 'metric'), '1.0 kg'],
  [formatWeight(11400, 'metric'), '11.4 kg'], [formatWeight(null, 'metric'), '—'], [formatWeight(0, 'imperial'), '0.0 oz'],
  [formatWeight(349, 'imperial'), '12.3 oz'], [formatWeight(453, 'imperial'), '1 lb 0.0 oz'], [formatWeight(452, 'imperial'), '15.9 oz'],
  [formatWeight(1477, 'imperial'), '3 lb 4.1 oz'], [inputToGrams('12.5', 'imperial'), 354], [inputToGrams('850', 'metric'), 850],
  [inputToGrams('', 'metric'), null], [inputToGrams('abc', 'metric'), 'invalid'], [inputToGrams('-1', 'imperial'), 'invalid'],
  [gramsToInput(354, 'imperial'), '12.5'], [gramsToInput(null, 'metric'), ''],
];
const bad = cases.map(([got, want], i) => (got === want ? null : `case ${i + 1}: got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`)).filter(Boolean);
console.log(bad.length ? `WEIGHT CHECK FAILED\n${bad.join('\n')}` : `WEIGHT CHECK PASSED: ${cases.length} cases`);
process.exit(bad.length ? 1 : 0);
EOF
timeout 60 node /tmp/gf-checks/weight-check.mjs 2>/dev/null; echo "weight check exit $?"
# expect: "WEIGHT CHECK PASSED: 17 cases", then "weight check exit 0"   (Node 22 runs the .ts file by stripping its types)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/gear-check.mjs <<'EOF'
// Task 5 check: My gear in the production build, as Pat (imperial) and Sam (metric).
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const path = (page) => new URL(page.url()).pathname;
async function signIn(browser, url, email, secret) {
  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/sign-in`);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(secret);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL('**/gear', { timeout: 10000 });
  await page.getByRole('table').waitFor({ timeout: 10000 });
  return page;
}
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const sam = await signIn(browser, url, 'sam@gearforge.test', 'gearforge-sam');
  const lifeJacket = sam.getByRole('row', { name: /Life jacket/ });
  ok('metric: Sam sees the life jacket as 650 g', (await lifeJacket.textContent()).includes('650 g'));
  await sam.getByRole('button', { name: 'Food', exact: true }).click();
  const names = await sam.locator('tbody tr td:first-child').allTextContents();
  ok('a type chip shows only that type', names.join(',') === 'Snacks', names.join(','));
  await sam.getByRole('button', { name: 'All', exact: true }).click();
  await sam.getByLabel('Search by name').fill('pad');
  const found = await sam.locator('tbody tr td:first-child').allTextContents();
  ok('search by name filters the table', found.join(',') === 'Kayak paddle', found.join(','));

  const pat = await signIn(browser, url, 'pat@gearforge.test', 'gearforge-pat');
  const samItem = sql("select id from forge.item where name = 'Life jacket'");
  await pat.goto(`${url}/gear/${samItem}`);
  await pat.getByRole('heading', { level: 1 }).waitFor({ timeout: 10000 });
  ok("Pat opening Sam's item by id sees Item not found", (await pat.getByRole('heading', { level: 1 }).textContent()) === 'Item not found');

  await pat.goto(`${url}/gear/new`);
  await pat.getByLabel('Type').selectOption({ label: 'Water' });
  ok('the add form pre-ticks consumable for water', await pat.getByLabel('Consumable').isChecked());
  await pat.getByLabel('Type').selectOption({ label: 'Water container' });
  ok('and unticks it for a type that is not consumable', !(await pat.getByLabel('Consumable').isChecked()));
  await pat.getByLabel('Name').fill('CHECK canteen');
  await pat.getByLabel('Brand').fill('Nalgene');
  await pat.getByLabel('Weight').fill('12.5');
  await pat.getByRole('button', { name: 'Add item' }).click();
  await pat.waitForURL('**/gear', { timeout: 10000 });
  await pat.getByRole('row', { name: /CHECK canteen/ }).waitFor({ timeout: 10000 });
  ok('imperial: 12.5 oz is stored as 354 g', sql("select t.value_num from forge.item_trait t join forge.item i on i.id = t.item_id join forge.trait k on k.id = t.trait_id where i.name = 'CHECK canteen' and k.key = 'weight'") === '354');
  ok('the item has its type and brand', sql("select ty.key || ',' || b.value_text from forge.item i join forge.item_type it on it.item_id = i.id and it.is_primary join forge.type ty on ty.id = it.type_id join forge.item_trait b on b.item_id = i.id join forge.trait k on k.id = b.trait_id and k.key = 'brand' where i.name = 'CHECK canteen'") === 'water_container,Nalgene');
  ok('and shows as 12.5 oz', (await pat.getByRole('row', { name: /CHECK canteen/ }).textContent()).includes('12.5 oz'));
  await pat.getByRole('link', { name: 'CHECK canteen' }).click();
  await pat.getByLabel('Weight').fill('');
  await pat.getByRole('button', { name: 'Save' }).click();
  await pat.waitForURL('**/gear', { timeout: 10000 });
  await pat.getByRole('row', { name: /CHECK canteen/ }).waitFor({ timeout: 10000 });
  ok('clearing the weight leaves the item unweighed', (await pat.getByRole('row', { name: /CHECK canteen/ }).textContent()).includes('no weight'));
  await pat.getByRole('link', { name: 'CHECK canteen' }).click();
  await pat.getByRole('button', { name: 'Delete' }).click();
  await pat.getByRole('alertdialog').waitFor({ timeout: 10000 });
  ok('delete asks first and says what is affected', (await pat.getByRole('alertdialog').textContent()).includes('isn’t on any kit or trip'));
  await pat.getByRole('alertdialog').getByRole('button', { name: 'Delete' }).click();
  await pat.waitForURL('**/gear', { timeout: 10000 });
  ok('and then deletes it', sql("select count(*) from forge.item where name = 'CHECK canteen'") === '0');
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 180 node /tmp/gf-checks/gear-check.mjs; echo "gear check exit $?"
# expect: 12 PASS lines and no FAIL line, then "gear check exit 0"   (it deletes the item it adds)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select count(*) from forge.item where name like 'CHECK %'"
# expect: 0
grep -rl 'toFixed' src/ | grep -v '^src/lib/weight.ts$'; echo "toFixed grep exit $?"
# expect: only the line "toFixed grep exit 1"   (weights are formatted only by src/lib/weight.ts)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
{ grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ && echo SUPABASE UNCHANGED
# expect: SUPABASE UNCHANGED
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/errors.ts -e src/lib/useLoad.ts -e src/lib/weight.ts -e src/lib/vocabulary.ts -e src/lib/items.ts -e src/components/ui/Badge.tsx -e src/components/ui/Chip.tsx -e src/components/ui/WeightInput.tsx -e src/components/ui/ConfirmDialog.tsx -e docs/superpowers/Design.md -e docs/superpowers/style-task.md -e src/pages/gear/GearListPage.tsx -e src/pages/gear/ItemFormPage.tsx -e src/pages/HomePage.tsx -e src/App.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 5: Commit Task 5**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src docs/superpowers/Design.md docs/superpowers/style-task.md ralphloop/task.md
git commit -m "Task 5: My gear: the list, filters, and add, edit, archive and delete"
```

**QC (for Shawn, in the browser):**
- Sign in as Pat: you land on My gear, a dense table of 27 items with Duct tape marked "no weight" and the food and fuel marked "consumable". The type chips filter the table, and the search box finds by name.
- Add item: the Type select comes first and the fields appear once a type is chosen. Choosing Food ticks Consumable. Type a weight in ounces, save, and the table shows it back in oz or lb.
- Edit an item, archive it (it disappears unless "Show archived" is ticked), unarchive it, then delete a new one: the dialog says how many kits and trips it is on.
- Sign in as Sam: weights show in g and kg.
- Open `/gear/1` as Sam (one of Pat's items): "Item not found".

---

## Task 6: Kits

**Files:** Create `src/lib/lists.ts`, `src/components/ui/ListRow.tsx`, `src/components/ui/GroupHeader.tsx`, `src/components/ui/WeightSummary.tsx`, `src/components/lists/EntryBadges.tsx`, `src/components/lists/EntryEditor.tsx`, `src/components/lists/AddItemPanel.tsx`, `src/components/lists/AddKitPanel.tsx`, `src/pages/kits/KitListPage.tsx`, `src/pages/kits/NewKitPage.tsx`, `src/pages/kits/KitDetailPage.tsx`. Replace `src/App.tsx`.

**Interfaces:** Consumes: `gear.list_contents(int)`, `gear.list_weight(int)` (Task 4, through `supabase.schema('gear').rpc`); `forge.collection`, `forge.collection_member`, `forge.item_collection (quantity)`, `forge.item_collection_trait` (ForgeDB); `loadVocabulary()`, `traitId()`, `loadItems()`, `formatWeight()`, `useLoad()`, `errorCode()`, `Badge`, `ConfirmDialog` (Task 5). Produces: types `ListWeight`, `ContentRow { itemId, itemName, typeKey, viaId, path, quantity, weightG, lineWeightG, isWorn, isConsumable, checkedAt }`, `ListRef`, `ListSummary`, `ListDetail { …, kind, rows, weight, childKits }`, `ContentGroup { viaId, title, isOwn, isDirectKit, rows }`; `loadListRefs(kind)`, `loadLists(kind)`, `loadList(id, kind)` (null for another person's list or the other kind), `groupRows(detail, ownTitle, ownFirst)`, `createList(kind, name)`, `setListArchived(id, isArchived)`, `countKitUses(id)`, `deleteList(id)`, `addEntry(listId, itemId, quantity, isWorn)`, `updateEntry(listId, row, quantity, isWorn)`, `removeEntry(listId, itemId)`, `addKit(listId, kitId)`, `removeKit(listId, kitId)`; components `ListRow`, `GroupHeader({ title, count, actions })`, `WeightSummary({ weight, unit })`, `EntryBadges`, `EntryEditor`, `AddItemPanel`, `AddKitPanel`; routes `/kits`, `/kits/new`, `/kits/:kitId`.

- [x] **Step 1: Write `src/lib/lists.ts`**

Kits and trips share it (Task 7 adds only dates and ticks, in `trips.ts`). Rows are grouped under the list they sit in directly (spec section 7). Worn is written as an `item_collection_trait` row (insert to set, delete to clear), never an upsert.

Create `src/lib/lists.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary, traitId, type ListKind } from './vocabulary.ts';

// Kits and trips are ForgeDB collections of the kit and trip types. What a
// list holds, and its weights, come from gear.list_contents and
// gear.list_weight, so the totals always match the rows shown.

export type ListWeight = {
  totalG: number;
  baseG: number;
  wornG: number;
  consumableG: number;
  itemCount: number;
  checkedCount: number;
  unweighedCount: number;
};

export type ContentRow = {
  itemId: number;
  itemName: string;
  typeKey: string | null;
  viaId: number;
  path: string;
  quantity: number;
  weightG: number | null;
  lineWeightG: number | null;
  isWorn: boolean;
  isConsumable: boolean;
  checkedAt: string | null;
};

export type ListRef = { id: number; name: string; isActive: boolean };
export type ListSummary = ListRef & { weight: ListWeight | null };

export type ListDetail = ListRef & {
  kind: ListKind;
  rows: ContentRow[];
  weight: ListWeight;
  childKits: ListRef[];
};

// The rows under one heading: the list's own entries, or one kit's.
export type ContentGroup = {
  viaId: number;
  title: string;
  isOwn: boolean;
  isDirectKit: boolean;
  rows: ContentRow[];
};

const ZERO: ListWeight = { totalG: 0, baseG: 0, wornG: 0, consumableG: 0, itemCount: 0, checkedCount: 0, unweighedCount: 0 };

async function loadWeight(id: number): Promise<ListWeight | null> {
  const { data, error } = await supabase.schema('gear').rpc('list_weight', { p_collection_id: id });
  failOn(error);
  const row = data?.[0];
  if (!row) return null;
  return {
    totalG: Number(row.total_g),
    baseG: Number(row.base_g),
    wornG: Number(row.worn_g),
    consumableG: Number(row.consumable_g),
    itemCount: row.item_count,
    checkedCount: row.checked_count,
    unweighedCount: row.unweighed_count,
  };
}

async function loadRows(id: number): Promise<ContentRow[]> {
  const { data, error } = await supabase.schema('gear').rpc('list_contents', { p_collection_id: id });
  failOn(error);
  // The generated types can't see which columns may be null; these can.
  return (data ?? []).map((r) => ({
    itemId: r.item_id,
    itemName: r.item_name,
    typeKey: (r.type_key as string | null) ?? null,
    viaId: r.via_collection_id,
    path: r.path,
    quantity: r.quantity,
    weightG: (r.weight_g as number | null) === null ? null : Number(r.weight_g),
    lineWeightG: (r.line_weight_g as number | null) === null ? null : Number(r.line_weight_g),
    isWorn: r.is_worn,
    isConsumable: r.is_consumable,
    checkedAt: (r.checked_at as string | null) ?? null,
  }));
}

// The person's kits or trips by name (no weights): for pickers.
export async function loadListRefs(kind: ListKind): Promise<ListRef[]> {
  const vocabulary = await loadVocabulary();
  const { data, error } = await supabase
    .schema('forge')
    .from('collection')
    .select('id, name, is_active')
    .eq('collection_type_id', vocabulary.listTypeIds[kind])
    .order('name');
  failOn(error);
  return (data ?? []).map((c) => ({ id: c.id, name: c.name, isActive: c.is_active }));
}

// The person's kits or trips, each with its weights.
export async function loadLists(kind: ListKind): Promise<ListSummary[]> {
  const refs = await loadListRefs(kind);
  const weights = await Promise.all(refs.map((r) => loadWeight(r.id)));
  return refs.map((r, i) => ({ ...r, weight: weights[i] ?? null }));
}

// One kit or trip, or null when there is no such list of that kind (or it
// belongs to someone else: row level security hides it).
export async function loadList(id: number, kind: ListKind): Promise<ListDetail | null> {
  const vocabulary = await loadVocabulary();
  const forge = supabase.schema('forge');
  const found = await forge
    .from('collection')
    .select('id, name, is_active')
    .eq('id', id)
    .eq('collection_type_id', vocabulary.listTypeIds[kind])
    .maybeSingle();
  failOn(found.error);
  if (!found.data) return null;

  const [rows, weight, members] = await Promise.all([
    loadRows(id),
    loadWeight(id),
    forge.from('collection_member').select('child_collection_id').eq('parent_collection_id', id),
  ]);
  failOn(members.error);
  const childIds = (members.data ?? []).map((m) => m.child_collection_id);
  let childKits: ListRef[] = [];
  if (childIds.length > 0) {
    const kids = await forge.from('collection').select('id, name, is_active').in('id', childIds).order('name');
    failOn(kids.error);
    childKits = (kids.data ?? []).map((c) => ({ id: c.id, name: c.name, isActive: c.is_active }));
  }
  return {
    id: found.data.id,
    name: found.data.name,
    isActive: found.data.is_active,
    kind,
    rows,
    weight: weight ?? ZERO,
    childKits,
  };
}

// Rows grouped under the list they sit in directly (spec section 7): the
// list's own entries, then each kit's, by name. A kit placed straight on this
// list gets a heading even while it is empty, so it can be removed.
export function groupRows(detail: ListDetail, ownTitle: string, ownFirst: boolean): ContentGroup[] {
  const byVia = new Map<number, ContentRow[]>();
  for (const row of detail.rows) byVia.set(row.viaId, [...(byVia.get(row.viaId) ?? []), row]);
  const direct = new Set(detail.childKits.map((k) => k.id));
  const kitGroups: ContentGroup[] = [];
  for (const [viaId, rows] of byVia) {
    if (viaId === detail.id) continue;
    kitGroups.push({ viaId, title: rows[0]?.path ?? '', isOwn: false, isDirectKit: direct.has(viaId), rows });
  }
  for (const kit of detail.childKits) {
    if (!byVia.has(kit.id)) kitGroups.push({ viaId: kit.id, title: kit.name, isOwn: false, isDirectKit: true, rows: [] });
  }
  kitGroups.sort((a, b) => a.title.localeCompare(b.title));
  for (const g of kitGroups) g.rows.sort((a, b) => a.itemName.localeCompare(b.itemName));
  const own: ContentGroup = {
    viaId: detail.id,
    title: ownTitle,
    isOwn: true,
    isDirectKit: false,
    rows: [...(byVia.get(detail.id) ?? [])].sort((a, b) => a.itemName.localeCompare(b.itemName)),
  };
  const groups = own.rows.length > 0 ? [own] : [];
  return ownFirst ? [...groups, ...kitGroups] : [...kitGroups, ...groups];
}

export async function createList(kind: ListKind, name: string): Promise<number> {
  const vocabulary = await loadVocabulary();
  const { data, error } = await supabase
    .schema('forge')
    .from('collection')
    .insert({ collection_type_id: vocabulary.listTypeIds[kind], name: name.trim() })
    .select('id')
    .single();
  failOn(error);
  return data!.id;
}

export async function setListArchived(id: number, isArchived: boolean): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection').update({ is_active: !isArchived }).eq('id', id);
  failOn(error);
}

// How many lists hold this kit directly (for the delete dialog).
export async function countKitUses(id: number): Promise<number> {
  const { count, error } = await supabase
    .schema('forge')
    .from('collection_member')
    .select('parent_collection_id', { count: 'exact', head: true })
    .eq('child_collection_id', id);
  failOn(error);
  return count ?? 0;
}

// Deleting a list removes its entries and links; the gear and kits survive.
export async function deleteList(id: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection').delete().eq('id', id);
  failOn(error);
}

// Put an item straight on a list. On a trip this overrides the same item's
// entry in any of the trip's kits (ForgeDB's shortest route).
export async function addEntry(listId: number, itemId: number, quantity: number, isWorn: boolean): Promise<void> {
  const forge = supabase.schema('forge');
  const added = await forge.from('item_collection').insert({ item_id: itemId, collection_id: listId, quantity });
  failOn(added.error);
  if (isWorn) await setWorn(listId, itemId, true);
}

// Worn is a list entry trait: a row means worn, no row means not worn. Insert
// or delete, never an upsert (the key columns have no update grant).
async function setWorn(listId: number, itemId: number, isWorn: boolean): Promise<void> {
  const vocabulary = await loadVocabulary();
  const worn = traitId(vocabulary, 'worn');
  const table = supabase.schema('forge').from('item_collection_trait');
  const { error } = isWorn
    ? await table.insert({ item_id: itemId, collection_id: listId, trait_id: worn, value_bool: true })
    : await table.delete().eq('item_id', itemId).eq('collection_id', listId).eq('trait_id', worn);
  failOn(error);
}

export async function updateEntry(listId: number, row: ContentRow, quantity: number, isWorn: boolean): Promise<void> {
  if (quantity !== row.quantity) {
    const { error } = await supabase
      .schema('forge')
      .from('item_collection')
      .update({ quantity })
      .eq('item_id', row.itemId)
      .eq('collection_id', listId);
    failOn(error);
  }
  if (isWorn !== row.isWorn) await setWorn(listId, row.itemId, isWorn);
}

// Removing an entry removes its worn setting with it (cascade); the item stays.
export async function removeEntry(listId: number, itemId: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('item_collection').delete().eq('item_id', itemId).eq('collection_id', listId);
  failOn(error);
}

// A kit inside this list. ForgeDB refuses a kit that would end up inside
// itself (23514).
export async function addKit(listId: number, kitId: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection_member').insert({ parent_collection_id: listId, child_collection_id: kitId });
  failOn(error);
}

export async function removeKit(listId: number, kitId: number): Promise<void> {
  const { error } = await supabase
    .schema('forge')
    .from('collection_member')
    .delete()
    .eq('parent_collection_id', listId)
    .eq('child_collection_id', kitId);
  failOn(error);
}
~~~

- [x] **Step 2: Write the list components**

`ListRow`, `GroupHeader` and `WeightSummary` are drawn exactly as `Design.md` describes them. `GroupHeader` takes its buttons as `actions`, so the kit page can put "Remove" there and the trip page "Tick all".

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

// One item on a kit or trip, on a single line (Design.md: List row).
export default function ListRow({ checkbox, name, quantity, weight, badges, action }: ListRowProps) {
  return (
    <div className="flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50">
      {checkbox}
      <span className="flex-1 truncate text-gray-900">{name}</span>
      <span className="w-10 text-right tabular-nums">{quantity}</span>
      <span className="w-20 text-right tabular-nums">{weight}</span>
      {badges && <span className="flex flex-wrap gap-2">{badges}</span>}
      {action}
    </div>
  );
}
~~~

Create `src/components/ui/GroupHeader.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

type GroupHeaderProps = {
  title: ReactNode;
  count?: string;
  actions?: ReactNode;
};

// The heading over one kit's rows, or over a list's own entries
// (Design.md: Group header). count is the ticked count on a trip ("4/6").
export default function GroupHeader({ title, count, actions }: GroupHeaderProps) {
  return (
    <div className="flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1">
      <span className="flex-1 text-sm font-semibold text-gray-900">{title}</span>
      {count && <span className="text-xs text-gray-500 tabular-nums">{count}</span>}
      {actions}
    </div>
  );
}
~~~

Create `src/components/ui/WeightSummary.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { WeightUnit } from '../../auth/account.ts';
import type { ListWeight } from '../../lib/lists.ts';
import { formatWeight } from '../../lib/weight.ts';

// The totals strip at the top of a kit or trip (Design.md: Weight summary).
export default function WeightSummary({ weight, unit }: { weight: ListWeight; unit: WeightUnit }) {
  const figures: [string, number][] = [
    ['Total', weight.totalG],
    ['Base', weight.baseG],
    ['Worn', weight.wornG],
    ['Consumables', weight.consumableG],
  ];
  return (
    <div className="flex flex-wrap gap-x-4 gap-y-1 text-sm">
      {figures.map(([label, grams]) => (
        <span key={label}>
          <span className="text-gray-500">{label}</span>{' '}
          <span className="font-semibold text-gray-900 tabular-nums">{formatWeight(grams, unit)}</span>
        </span>
      ))}
      {weight.unweighedCount > 0 && (
        <span className="text-warning-700">
          {weight.unweighedCount === 1 ? '1 item has no weight' : `${weight.unweighedCount} items have no weight`}
        </span>
      )}
    </div>
  );
}
~~~

Create `src/components/lists/EntryBadges.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ContentRow } from '../../lib/lists.ts';
import Badge from '../ui/Badge.tsx';

// The badges a list row carries: worn, consumable, no weight.
export default function EntryBadges({ row }: { row: ContentRow }) {
  return (
    <>
      {row.isWorn && <Badge tone="neutral">worn</Badge>}
      {row.isConsumable && <Badge tone="accent">consumable</Badge>}
      {row.weightG === null && <Badge tone="warning">no weight</Badge>}
    </>
  );
}
~~~

Create `src/components/lists/EntryEditor.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import Button from '../ui/Button.tsx';
import Checkbox from '../ui/Checkbox.tsx';
import Input from '../ui/Input.tsx';

type EntryEditorProps = {
  initialQuantity: number;
  initialWorn: boolean;
  busy: boolean;
  onSave: (quantity: number, isWorn: boolean) => void;
  onRemove: () => void;
  onCancel: () => void;
};

// Opens under a list row: the entry's quantity and worn setting.
export default function EntryEditor({ initialQuantity, initialWorn, busy, onSave, onRemove, onCancel }: EntryEditorProps) {
  const [quantity, setQuantity] = useState(String(initialQuantity));
  const [isWorn, setIsWorn] = useState(initialWorn);
  const parsed = Number(quantity);
  const isValid = Number.isInteger(parsed) && parsed >= 1;

  return (
    <div className="flex flex-wrap items-end gap-2 border-t border-gray-200 px-2 py-2">
      <div className="w-24">
        <Input
          label="Quantity"
          type="number"
          min={1}
          step={1}
          value={quantity}
          error={isValid ? null : 'At least 1'}
          onChange={(e) => setQuantity(e.target.value)}
        />
      </div>
      <div className="py-1.5">
        <Checkbox label="Worn" checked={isWorn} onChange={(e) => setIsWorn(e.target.checked)} />
      </div>
      <Button variant="secondary" disabled={!isValid || busy} onClick={() => onSave(parsed, isWorn)}>
        Save
      </Button>
      <Button variant="danger" disabled={busy} onClick={onRemove}>
        Remove
      </Button>
      <Button variant="ghost" disabled={busy} onClick={onCancel}>
        Cancel
      </Button>
    </div>
  );
}
~~~

Create `src/components/lists/AddItemPanel.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import type { GearItem } from '../../lib/items.ts';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Checkbox from '../ui/Checkbox.tsx';
import Input from '../ui/Input.tsx';
import Select from '../ui/Select.tsx';

type AddItemPanelProps = {
  items: GearItem[];
  help?: string;
  busy: boolean;
  onAdd: (itemId: number, quantity: number, isWorn: boolean) => void;
  onCancel: () => void;
};

// "+ Item": one of the person's active items, with its quantity and worn setting.
export default function AddItemPanel({ items, help, busy, onAdd, onCancel }: AddItemPanelProps) {
  const [itemId, setItemId] = useState('');
  const [quantity, setQuantity] = useState('1');
  const [isWorn, setIsWorn] = useState(false);
  const parsed = Number(quantity);
  const isValid = itemId !== '' && Number.isInteger(parsed) && parsed >= 1;

  return (
    <Card>
      <form
        className="space-y-3"
        onSubmit={(e) => {
          e.preventDefault();
          if (isValid) onAdd(Number(itemId), parsed, isWorn);
        }}
      >
        <Select
          label="Item"
          placeholder={items.length === 0 ? 'No gear left to add' : 'Choose an item'}
          options={items.map((i) => ({ value: String(i.id), label: i.typeName ? `${i.name} (${i.typeName})` : i.name }))}
          value={itemId}
          onChange={(e) => setItemId(e.target.value)}
          help={help}
        />
        <div className="flex flex-wrap items-end gap-2">
          <div className="w-24">
            <Input label="Quantity" type="number" min={1} step={1} value={quantity} onChange={(e) => setQuantity(e.target.value)} />
          </div>
          <div className="py-1.5">
            <Checkbox label="Worn" checked={isWorn} onChange={(e) => setIsWorn(e.target.checked)} />
          </div>
        </div>
        <div className="flex flex-wrap gap-2">
          <Button type="submit" variant="primary" disabled={!isValid || busy}>
            Add
          </Button>
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
        </div>
      </form>
    </Card>
  );
}
~~~

Create `src/components/lists/AddKitPanel.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import type { ListRef } from '../../lib/lists.ts';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Select from '../ui/Select.tsx';

type AddKitPanelProps = {
  kits: ListRef[];
  busy: boolean;
  onAdd: (kitId: number) => void;
  onCancel: () => void;
};

// "+ Kit": offers only kits, never trips (a trip never sits inside a list).
export default function AddKitPanel({ kits, busy, onAdd, onCancel }: AddKitPanelProps) {
  const [kitId, setKitId] = useState('');

  return (
    <Card>
      <form
        className="space-y-3"
        onSubmit={(e) => {
          e.preventDefault();
          if (kitId !== '') onAdd(Number(kitId));
        }}
      >
        <Select
          label="Kit"
          placeholder={kits.length === 0 ? 'No kits left to add' : 'Choose a kit'}
          options={kits.map((k) => ({ value: String(k.id), label: k.name }))}
          value={kitId}
          onChange={(e) => setKitId(e.target.value)}
          help="Kits are linked, not copied: a change to the kit shows here too."
        />
        <div className="flex flex-wrap gap-2">
          <Button type="submit" variant="primary" disabled={kitId === '' || busy}>
            Add
          </Button>
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
        </div>
      </form>
    </Card>
  );
}
~~~

- [x] **Step 3: Write the kit pages and their routes**

A kit's own entries are edited on its page (quantity, worn, remove); a nested kit's heading links to that kit. "+ Kit" offers only active kits that aren't this kit or already in it; ForgeDB refuses a kit inside a kit it holds, and the page says so in plain words.

Create `src/pages/kits/KitListPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useState } from 'react';
import { Link } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { loadLists } from '../../lib/lists.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

export default function KitListPage() {
  const { weightUnit } = useAccount();
  const load = useCallback(() => loadLists('kit'), []);
  const { state } = useLoad(load);
  const [showArchived, setShowArchived] = useState(false);

  const newKit = (
    <ButtonLink to="/kits/new" variant="primary">
      New kit
    </ButtonLink>
  );
  const kits = state.status === 'ready' ? state.data.filter((k) => showArchived || k.isActive) : [];

  return (
    <div className="space-y-4">
      <PageHeader title="Kits" actions={newKit} />
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">Your kits couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && state.data.length === 0 && (
        <EmptyState title="No kits yet." description="Make a kit, such as a base kit or a cook kit, then add gear to it." action={newKit} />
      )}
      {state.status === 'ready' && state.data.length > 0 && (
        <>
          <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setShowArchived(e.target.checked)} />
          <Table>
            <THead>
              <Th>Name</Th>
              <Th numeric>Items</Th>
              <Th numeric>Total</Th>
              <Th numeric>Base</Th>
            </THead>
            <TBody>
              {kits.map((kit) => (
                <Tr key={kit.id}>
                  <Td>
                    <div className="flex flex-wrap items-center gap-2">
                      <Link to={`/kits/${kit.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {kit.name}
                      </Link>
                      {!kit.isActive && <Badge tone="neutral">archived</Badge>}
                    </div>
                  </Td>
                  <Td numeric>{kit.weight?.itemCount ?? 0}</Td>
                  <Td numeric>{formatWeight(kit.weight?.totalG ?? 0, weightUnit)}</Td>
                  <Td numeric>{formatWeight(kit.weight?.baseG ?? 0, weightUnit)}</Td>
                </Tr>
              ))}
            </TBody>
          </Table>
        </>
      )}
    </div>
  );
}
~~~

Create `src/pages/kits/NewKitPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { useNavigate } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { createList } from '../../lib/lists.ts';

export default function NewKitPage() {
  const navigate = useNavigate();
  const [name, setName] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function submit() {
    setBusy(true);
    setError(null);
    try {
      const id = await createList('kit', name);
      navigate(`/kits/${id}`, { replace: true });
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader
        title="New kit"
        back={
          <ButtonLink to="/kits" variant="ghost">
            ← Back to kits
          </ButtonLink>
        }
      />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void submit();
            }}
          >
            {error && <Alert tone="danger">Couldn't create the kit: {error}</Alert>}
            <Input
              label="Name"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              help="Such as Base kit or Cook kit. You add gear and other kits to it next."
            />
            <Button type="submit" variant="primary" disabled={busy || name.trim() === ''}>
              Create kit
            </Button>
          </form>
        </Card>
      </div>
    </div>
  );
}
~~~

Create `src/pages/kits/KitDetailPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Fragment, useCallback, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import AddItemPanel from '../../components/lists/AddItemPanel.tsx';
import AddKitPanel from '../../components/lists/AddKitPanel.tsx';
import EntryBadges from '../../components/lists/EntryBadges.tsx';
import EntryEditor from '../../components/lists/EntryEditor.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import GroupHeader from '../../components/ui/GroupHeader.tsx';
import ListRow from '../../components/ui/ListRow.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightSummary from '../../components/ui/WeightSummary.tsx';
import { errorCode, errorMessage } from '../../lib/errors.ts';
import { loadItems } from '../../lib/items.ts';
import {
  addEntry,
  addKit,
  countKitUses,
  deleteList,
  groupRows,
  loadList,
  loadListRefs,
  removeEntry,
  removeKit,
  setListArchived,
  updateEntry,
} from '../../lib/lists.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

const BACK = (
  <ButtonLink to="/kits" variant="ghost">
    ← Back to kits
  </ButtonLink>
);

// A kit: the same layout as a trip, without ticking. Its own entries can be
// edited here; a nested kit's entries are edited on that kit's page.
export default function KitDetailPage() {
  const { kitId } = useParams();
  const id = Number(kitId);
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const load = useCallback(async () => {
    if (!Number.isInteger(id)) return null;
    const [detail, items, kits] = await Promise.all([loadList(id, 'kit'), loadItems(), loadListRefs('kit')]);
    return detail ? { detail, items, kits } : null;
  }, [id]);
  const { state, reload } = useLoad(load);
  const [panel, setPanel] = useState<'item' | 'kit' | null>(null);
  const [editing, setEditing] = useState<number | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [confirming, setConfirming] = useState<number | null>(null);

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">This kit couldn't be loaded: {state.error}</Alert>;
  if (!state.data) {
    return (
      <div className="space-y-4">
        <PageHeader title="Kit not found" back={BACK} />
        <EmptyState title="There's no such kit in your lists." description="Go back to your kits and pick one from there." />
      </div>
    );
  }

  const { detail, items, kits } = state.data;
  const ownIds = new Set(detail.rows.filter((r) => r.viaId === detail.id).map((r) => r.itemId));
  const childIds = new Set(detail.childKits.map((k) => k.id));
  const addableItems = items.filter((i) => i.isActive && !ownIds.has(i.id));
  const addableKits = kits.filter((k) => k.isActive && k.id !== detail.id && !childIds.has(k.id));
  const groups = groupRows(detail, detail.name, true);

  async function run(action: () => Promise<void>, kitError?: string) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(kitError && errorCode(err) === '23514' ? kitError : errorMessage(err));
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
      {!detail.isActive && <Alert tone="info">This kit is archived: it is hidden, and drops out of every trip that uses it.</Alert>}
      {error && <Alert tone="danger">{error}</Alert>}
      <WeightSummary weight={detail.weight} unit={weightUnit} />
      {panel === 'item' && (
        <AddItemPanel
          items={addableItems}
          busy={busy}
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
          onAdd={(kitIdToAdd) =>
            void run(async () => {
              await addKit(detail.id, kitIdToAdd);
              setPanel(null);
            }, 'That kit already holds this one, so it can’t also go inside it.')
          }
        />
      )}
      {groups.length === 0 ? (
        <EmptyState title="This kit is empty." description="Add an item or another kit with the buttons above." />
      ) : (
        <div className="bg-white border border-gray-200 rounded">
          {groups.map((group) => (
            <div key={group.viaId}>
              <GroupHeader
                title={
                  group.isOwn ? (
                    group.title
                  ) : (
                    <span className="inline-flex flex-wrap items-center gap-2">
                      <Link to={`/kits/${group.viaId}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {group.title}
                      </Link>
                      {detail.childKits.some((k) => k.id === group.viaId && !k.isActive) && <Badge tone="neutral">archived</Badge>}
                    </span>
                  )
                }
                actions={
                  group.isDirectKit && (
                    <Button variant="ghost" disabled={busy} onClick={() => void run(() => removeKit(detail.id, group.viaId))}>
                      Remove
                    </Button>
                  )
                }
              />
              {group.rows.length === 0 && <p className="px-2 py-1 text-sm text-gray-500">No gear in this kit yet.</p>}
              {group.rows.map((row) => (
                <Fragment key={row.itemId}>
                  <ListRow
                    name={row.itemName}
                    quantity={row.quantity}
                    weight={formatWeight(row.lineWeightG, weightUnit)}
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
          ))}
        </div>
      )}
      <Card>
        <div className="space-y-3">
          <p className="text-sm text-gray-500">
            {detail.isActive
              ? 'Archiving keeps the kit but hides it, and it drops out of every trip, past trips included.'
              : 'Unarchive the kit to bring it back on every trip that uses it.'}
          </p>
          <div className="flex flex-wrap gap-2">
            <Button variant="secondary" disabled={busy} onClick={() => void run(() => setListArchived(detail.id, detail.isActive))}>
              {detail.isActive ? 'Archive kit' : 'Unarchive kit'}
            </Button>
            <Button
              variant="danger"
              disabled={busy}
              onClick={() => void countKitUses(detail.id).then(setConfirming, (err: unknown) => setError(errorMessage(err)))}
            >
              Delete kit
            </Button>
          </div>
        </div>
      </Card>
      <ConfirmDialog
        open={confirming !== null}
        title={`Delete ${detail.name}?`}
        confirmLabel="Delete kit"
        busy={busy}
        onCancel={() => setConfirming(null)}
        onConfirm={() => {
          setBusy(true);
          deleteList(detail.id).then(
            () => navigate('/kits', { replace: true }),
            (err: unknown) => {
              setConfirming(null);
              setBusy(false);
              setError(errorMessage(err));
            },
          );
        }}
      >
        {confirming === 0
          ? 'No trip or kit uses it.'
          : `It is used by ${confirming} ${confirming === 1 ? 'trip or kit' : 'trips and kits'}, and will be removed from ${
              confirming === 1 ? 'it' : 'them'
            }.`}{' '}
        Its gear is kept. This can’t be undone.
      </ConfirmDialog>
    </div>
  );
}
~~~

Create `src/App.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Route, Routes } from 'react-router';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import HomePage from './pages/HomePage.tsx';
import KitDetailPage from './pages/kits/KitDetailPage.tsx';
import KitListPage from './pages/kits/KitListPage.tsx';
import NewKitPage from './pages/kits/NewKitPage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route path="/gear" element={<GearListPage />} />
        <Route path="/gear/new" element={<ItemFormPage />} />
        <Route path="/gear/:itemId" element={<ItemFormPage />} />
        <Route path="/kits" element={<KitListPage />} />
        <Route path="/kits/new" element={<NewKitPage />} />
        <Route path="/kits/:kitId" element={<KitDetailPage />} />
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
~~~

- [x] **Step 4: Verify Task 6**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/lists.ts src/components/ui/ListRow.tsx src/components/ui/GroupHeader.tsx src/components/ui/WeightSummary.tsx src/components/lists/EntryBadges.tsx src/components/lists/EntryEditor.tsx src/components/lists/AddItemPanel.tsx src/components/lists/AddKitPanel.tsx src/pages/kits/KitListPage.tsx src/pages/kits/NewKitPage.tsx src/pages/kits/KitDetailPage.tsx src/App.tsx; do plan_match 6 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "12 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
grep -E '^  sam@gearforge.test:' /tmp/gf-app-check.log | grep -cE ' /kits/[0-9]+'
# expect: 1   (Sam's console-check crawl reached his kit pages)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/kit-check.mjs <<'EOF'
// Task 6 check: kits in the production build, as Sam (metric) and Pat.
// Every change it makes is undone before it ends.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const { formatWeight } = await import(`${process.cwd()}/src/lib/weight.ts`);
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const asSam = (q) => sql(`begin; set local role authenticated; select set_config('request.jwt.claims', '{"sub":"9ea70000-0000-4000-8000-000000000003","role":"authenticated"}', true); ${q}; commit;`).split('\n').pop();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const id = (name) => sql(`select id from forge.collection where name = '${name}'`);
const DAY = id('Day kit');
const SNACK = id('Snack bag');
async function signIn(browser, url, email, secret) {
  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/sign-in`);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(secret);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL('**/gear', { timeout: 10000 });
  return page;
}
async function summary(page) {
  await page.getByText('Total', { exact: true }).waitFor({ timeout: 10000 });
  return (await page.getByText('Total', { exact: true }).locator('xpath=../..').textContent()).replace(/\s+/g, ' ').trim();
}
function expected(listId) {
  const [t, b, w, c] = asSam(`select total_g || ',' || base_g || ',' || worn_g || ',' || consumable_g from gear.list_weight(${listId})`).split(',').map(Number);
  return `Total ${formatWeight(t, 'metric')}Base ${formatWeight(b, 'metric')}Worn ${formatWeight(w, 'metric')}Consumables ${formatWeight(c, 'metric')}`.replace(/\s+/g, ' ');
}
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const sam = await signIn(browser, url, 'sam@gearforge.test', 'gearforge-sam');
  await sam.goto(`${url}/kits`);
  await sam.getByRole('link', { name: 'Day kit' }).click();
  await sam.waitForURL(`**/kits/${DAY}`, { timeout: 10000 });
  await sam.getByRole('heading', { level: 1, name: 'Day kit' }).waitFor({ timeout: 10000 });
  ok('the kit shows list_weight, formatted by weight.ts', (await summary(sam)) === expected(DAY), `${await summary(sam)} vs ${expected(DAY)}`);
  const headers = await sam.locator('div.bg-gray-50.border-y').allTextContents();
  ok('rows are grouped: the kit itself, then its nested kit', headers.length === 2 && headers[0].startsWith('Day kit') && headers[1].startsWith('Snack bag'), headers.join(' | '));

  // + Item, then edit it, then remove it.
  await sam.getByRole('button', { name: '+ Item' }).click();
  await sam.getByLabel('Item').selectOption({ label: 'Rain shell (Rain gear)' });
  await sam.getByLabel('Worn').check();
  await sam.getByRole('button', { name: 'Add', exact: true }).click();
  await sam.getByText('Rain shell').waitFor({ timeout: 10000 });
  ok('+ Item adds a worn entry', sql(`select ic.quantity || ',' || count(t.*) from forge.item_collection ic join forge.item i on i.id = ic.item_id left join forge.item_collection_trait t on t.item_id = ic.item_id and t.collection_id = ic.collection_id where i.name = 'Rain shell' and ic.collection_id = ${DAY} group by ic.quantity`) === '1,1');
  ok('and the totals follow', (await summary(sam)) === expected(DAY), await summary(sam));
  const row = sam.locator('div.hover\\:bg-gray-50', { hasText: 'Rain shell' });
  await row.getByRole('button', { name: 'Edit' }).click();
  await sam.getByLabel('Quantity').fill('2');
  await sam.getByLabel('Worn').uncheck();
  await sam.getByRole('button', { name: 'Save' }).click();
  await sam.getByRole('button', { name: 'Save' }).waitFor({ state: 'detached', timeout: 10000 });
  ok('Edit changes the quantity and the worn setting', sql(`select ic.quantity || ',' || count(t.*) from forge.item_collection ic join forge.item i on i.id = ic.item_id left join forge.item_collection_trait t on t.item_id = ic.item_id and t.collection_id = ic.collection_id where i.name = 'Rain shell' and ic.collection_id = ${DAY} group by ic.quantity`) === '2,0');
  await row.getByRole('button', { name: 'Edit' }).click();
  await sam.locator('div.border-t', { has: sam.getByLabel('Quantity') }).getByRole('button', { name: 'Remove' }).click();
  await sam.locator('div.hover\\:bg-gray-50', { hasText: 'Rain shell' }).waitFor({ state: 'detached', timeout: 10000 });
  ok('Remove takes the entry off the kit', sql(`select count(*) from forge.item_collection ic join forge.item i on i.id = ic.item_id where i.name = 'Rain shell' and ic.collection_id = ${DAY}`) === '0');

  // + Kit offers only kits, never this kit, a kit already in it, or a trip.
  await sam.getByRole('button', { name: '+ Kit' }).click();
  const offered = (await sam.getByLabel('Kit', { exact: true }).locator('option').allTextContents()).slice(1);
  ok('+ Kit offers no trip, not the kit itself and not a kit already in it', !offered.includes('Lake day') && !offered.includes('Day kit') && !offered.includes('Snack bag'), offered.join(','));
  await sam.getByRole('button', { name: 'Cancel' }).click();

  // Remove the nested kit, then put it back.
  await sam.locator('div.bg-gray-50.border-y', { hasText: 'Snack bag' }).getByRole('button', { name: 'Remove' }).click();
  await sam.locator('div.bg-gray-50.border-y', { hasText: 'Snack bag' }).waitFor({ state: 'detached', timeout: 10000 });
  ok('Remove on a kit heading unlinks the nested kit', sql(`select count(*) from forge.collection_member where parent_collection_id = ${DAY} and child_collection_id = ${SNACK}`) === '0');
  await sam.getByRole('button', { name: '+ Kit' }).click();
  await sam.getByLabel('Kit', { exact: true }).selectOption({ label: 'Snack bag' });
  await sam.getByRole('button', { name: 'Add', exact: true }).click();
  await sam.locator('div.bg-gray-50.border-y', { hasText: 'Snack bag' }).waitFor({ timeout: 10000 });
  ok('+ Kit links it back', sql(`select count(*) from forge.collection_member where parent_collection_id = ${DAY} and child_collection_id = ${SNACK}`) === '1');

  // A kit can't go inside a kit it holds.
  await sam.goto(`${url}/kits/${SNACK}`);
  await sam.getByRole('button', { name: '+ Kit' }).click();
  await sam.getByLabel('Kit', { exact: true }).selectOption({ label: 'Day kit' });
  await sam.getByRole('button', { name: 'Add', exact: true }).click();
  await sam.getByText('already holds this one').waitFor({ timeout: 10000 });
  ok('a cycle is refused with a plain message', sql(`select count(*) from forge.collection_member where parent_collection_id = ${SNACK}`) === '0');

  const pat = await signIn(browser, url, 'pat@gearforge.test', 'gearforge-pat');
  await pat.goto(`${url}/kits/${DAY}`);
  await pat.getByRole('heading', { level: 1 }).waitFor({ timeout: 10000 });
  ok("Pat opening Sam's kit by id sees Kit not found", (await pat.getByRole('heading', { level: 1 }).textContent()) === 'Kit not found');
  await pat.goto(`${url}/kits/${id('Boundary Waters')}`);
  await pat.getByRole('heading', { level: 1 }).waitFor({ timeout: 10000 });
  ok('a trip id on the kit page is not a kit', (await pat.getByRole('heading', { level: 1 }).textContent()) === 'Kit not found');
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 180 node /tmp/gf-checks/kit-check.mjs; echo "kit check exit $?"
# expect: 12 PASS lines and no FAIL line, then "kit check exit 0"   (it puts back everything it changes)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where c.name = 'Day kit') || ',' || (select count(*) from forge.collection_member m join forge.collection c on c.id = m.parent_collection_id where c.name in ('Day kit', 'Snack bag'))"
# expect: 3,1   (Day kit holds its 3 items and Snack bag again, and Snack bag holds no kit)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
{ grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ docs/ && echo SUPABASE AND DOCS UNCHANGED
# expect: SUPABASE AND DOCS UNCHANGED
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/lists.ts -e src/components/ui/ListRow.tsx -e src/components/ui/GroupHeader.tsx -e src/components/ui/WeightSummary.tsx -e src/components/lists/EntryBadges.tsx -e src/components/lists/EntryEditor.tsx -e src/components/lists/AddItemPanel.tsx -e src/components/lists/AddKitPanel.tsx -e src/pages/kits/KitListPage.tsx -e src/pages/kits/NewKitPage.tsx -e src/pages/kits/KitDetailPage.tsx -e src/App.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 5: Commit Task 6**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src ralphloop/task.md
git commit -m "Task 6: Kits: the list and the detail page, with nesting, quantity and worn"
```

**QC (for Shawn, in the browser):**
- As Pat, Kits lists Base kit, Cook kit and Fuel bag, each with its item count, total and base weight.
- Cook kit shows its own rows under "Cook kit", then "Fuel bag" with the stove and 2 fuel canisters (marked consumable). The weight strip reads Total, Base, Worn, Consumables.
- "+ Item" adds gear with a quantity and worn; "Edit" on a row changes them or removes the row; "+ Kit" never offers a trip or the kit itself. Putting Cook kit inside Fuel bag is refused with a plain sentence.
- Archive a kit (it drops off every trip; "Show archived" brings it back on the list), then unarchive it. Delete a new kit: the dialog says how many trips and kits use it.
- At phone width the rows stay on one line and nothing scrolls sideways.

---

## Task 7: Trips

**Files:** Create `src/lib/dates.ts`, `src/lib/trips.ts`, `src/components/lists/TripDatesForm.tsx`, `src/pages/trips/TripListPage.tsx`, `src/pages/trips/NewTripPage.tsx`, `src/pages/trips/TripDetailPage.tsx`. Replace `src/App.tsx`.

**Interfaces:** Consumes: `forge.collection_trait` (trip dates, by the traits `trip_start` and `trip_end`), `forge.set_item_checked(p_collection_id, p_item_id, p_is_checked)` (ForgeDB); everything in `src/lib/lists.ts` and the list components (Task 6). Produces: `formatDateRange(start, end)`; `type TripDates = { start, end }`, `loadTripDates(tripIds)`, `saveTripDates(tripId, next, current)`, `setTicked(tripId, itemId, isTicked)`, `tickRows(tripId, itemIds)`; `TripDatesForm`; routes `/trips`, `/trips/new`, `/trips/:tripId`.

- [x] **Step 1: Write dates, ticks and the trip dates form**

Tick all ticks exactly the rows shown under one heading, one `forge.set_item_checked` call per row (spec section 7).

Create `src/lib/dates.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
// Trip dates are plain dates ('YYYY-MM-DD'), shown without time zones.
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

function parts(date: string): { year: number; month: string; day: number } {
  const [y, m, d] = date.split('-').map(Number);
  return { year: y ?? 0, month: MONTHS[(m ?? 1) - 1] ?? '', day: d ?? 0 };
}

// "Jun 12–16, 2026", "Jun 30 – Jul 2, 2026", "Dec 30, 2026 – Jan 2, 2027",
// "Jun 12, 2026" for one date, and "No dates".
export function formatDateRange(start: string | null, end: string | null): string {
  if (!start && !end) return 'No dates';
  if (!start || !end || start === end) {
    const one = parts((start ?? end)!);
    return `${one.month} ${one.day}, ${one.year}`;
  }
  const a = parts(start);
  const b = parts(end);
  if (a.year === b.year && a.month === b.month) return `${a.month} ${a.day}–${b.day}, ${a.year}`;
  if (a.year === b.year) return `${a.month} ${a.day} – ${b.month} ${b.day}, ${a.year}`;
  return `${a.month} ${a.day}, ${a.year} – ${b.month} ${b.day}, ${b.year}`;
}
~~~

Create `src/lib/trips.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary, traitId } from './vocabulary.ts';

// A trip's dates are trip_start and trip_end collection traits.
export type TripDates = { start: string | null; end: string | null };

export async function loadTripDates(tripIds: number[]): Promise<Map<number, TripDates>> {
  const dates = new Map<number, TripDates>(tripIds.map((id) => [id, { start: null, end: null }]));
  if (tripIds.length === 0) return dates;
  const vocabulary = await loadVocabulary();
  const startId = traitId(vocabulary, 'trip_start');
  const endId = traitId(vocabulary, 'trip_end');
  const { data, error } = await supabase
    .schema('forge')
    .from('collection_trait')
    .select('collection_id, trait_id, value_date')
    .in('collection_id', tripIds)
    .in('trait_id', [startId, endId]);
  failOn(error);
  for (const row of data ?? []) {
    const d = dates.get(row.collection_id);
    if (!d) continue;
    if (row.trait_id === startId) d.start = row.value_date;
    if (row.trait_id === endId) d.end = row.value_date;
  }
  return dates;
}

// Insert, update or delete each date as needed (no API upsert: the key
// columns have no update grant).
export async function saveTripDates(tripId: number, next: TripDates, current: TripDates): Promise<void> {
  const vocabulary = await loadVocabulary();
  const table = supabase.schema('forge').from('collection_trait');
  const pairs: [string, string | null, string | null][] = [
    ['trip_start', next.start, current.start],
    ['trip_end', next.end, current.end],
  ];
  for (const [key, value, old] of pairs) {
    if (value === old) continue;
    const id = traitId(vocabulary, key);
    const { error } =
      value === null
        ? await table.delete().eq('collection_id', tripId).eq('trait_id', id)
        : old === null
          ? await table.insert({ collection_id: tripId, trait_id: id, value_date: value })
          : await table.update({ value_date: value }).eq('collection_id', tripId).eq('trait_id', id);
    failOn(error);
  }
}

// Ticks are per trip (ForgeDB's collection_check), written only through
// forge.set_item_checked.
export async function setTicked(tripId: number, itemId: number, isTicked: boolean): Promise<void> {
  const { error } = await supabase
    .schema('forge')
    .rpc('set_item_checked', { p_collection_id: tripId, p_item_id: itemId, p_is_checked: isTicked });
  failOn(error);
}

// Tick all: exactly the rows shown under one heading, one call per row, so the
// heading's count and the button always agree (spec section 7). Never
// ForgeDB's whole-kit tick function, which would also reach rows shown elsewhere.
export async function tickRows(tripId: number, itemIds: number[]): Promise<void> {
  for (const itemId of itemIds) await setTicked(tripId, itemId, true);
}
~~~

Create `src/components/lists/TripDatesForm.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import type { TripDates } from '../../lib/trips.ts';
import Button from '../ui/Button.tsx';
import Input from '../ui/Input.tsx';

type TripDatesFormProps = {
  initial: TripDates;
  submitLabel: string;
  busy: boolean;
  onSave: (dates: TripDates) => void;
  onCancel?: () => void;
};

// Start and end dates, both optional. The end can't come before the start.
export default function TripDatesForm({ initial, submitLabel, busy, onSave, onCancel }: TripDatesFormProps) {
  const [start, setStart] = useState(initial.start ?? '');
  const [end, setEnd] = useState(initial.end ?? '');
  const backwards = start !== '' && end !== '' && end < start;

  return (
    <div className="space-y-3">
      <div className="flex flex-wrap gap-2">
        <Input label="Start date" type="date" value={start} onChange={(e) => setStart(e.target.value)} />
        <Input
          label="End date"
          type="date"
          value={end}
          onChange={(e) => setEnd(e.target.value)}
          error={backwards ? 'The end date is before the start date.' : null}
        />
      </div>
      <div className="flex flex-wrap gap-2">
        <Button
          variant="secondary"
          disabled={busy || backwards}
          onClick={() => onSave({ start: start === '' ? null : start, end: end === '' ? null : end })}
        >
          {submitLabel}
        </Button>
        {onCancel && (
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
        )}
      </div>
    </div>
  );
}
~~~

- [x] **Step 2: Write the trip pages and their routes**

Kit headings come first, by name, then "Trip only" (the trip's own entries, which override the same item in a kit). Only trip-only rows can be edited here; a kit's rows are edited on the kit. "+ Kit" offers only kits, never a trip.

Create `src/pages/trips/TripListPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useState } from 'react';
import { Link } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { formatDateRange } from '../../lib/dates.ts';
import { loadLists } from '../../lib/lists.ts';
import { loadTripDates } from '../../lib/trips.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

export default function TripListPage() {
  const { weightUnit } = useAccount();
  const load = useCallback(async () => {
    const trips = await loadLists('trip');
    const dates = await loadTripDates(trips.map((t) => t.id));
    // Newest first by start date; trips without dates last, by name.
    return trips
      .map((t) => ({ ...t, dates: dates.get(t.id) ?? { start: null, end: null } }))
      .sort((a, b) => (b.dates.start ?? '').localeCompare(a.dates.start ?? '') || a.name.localeCompare(b.name));
  }, []);
  const { state } = useLoad(load);
  const [showArchived, setShowArchived] = useState(false);

  const newTrip = (
    <ButtonLink to="/trips/new" variant="primary">
      New trip
    </ButtonLink>
  );
  const trips = state.status === 'ready' ? state.data.filter((t) => showArchived || t.isActive) : [];

  return (
    <div className="space-y-4">
      <PageHeader title="Trips" actions={newTrip} />
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">Your trips couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && state.data.length === 0 && (
        <EmptyState title="No trips yet." description="Plan a trip, then add your kits and anything else you're bringing." action={newTrip} />
      )}
      {state.status === 'ready' && state.data.length > 0 && (
        <>
          <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setShowArchived(e.target.checked)} />
          <Table>
            <THead>
              <Th>Name</Th>
              <Th>Dates</Th>
              <Th numeric>Items</Th>
              <Th numeric>Base</Th>
            </THead>
            <TBody>
              {trips.map((trip) => (
                <Tr key={trip.id}>
                  <Td>
                    <div className="flex flex-wrap items-center gap-2">
                      <Link to={`/trips/${trip.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {trip.name}
                      </Link>
                      {!trip.isActive && <Badge tone="neutral">archived</Badge>}
                    </div>
                  </Td>
                  <Td>{formatDateRange(trip.dates.start, trip.dates.end)}</Td>
                  <Td numeric>{trip.weight?.itemCount ?? 0}</Td>
                  <Td numeric>{formatWeight(trip.weight?.baseG ?? 0, weightUnit)}</Td>
                </Tr>
              ))}
            </TBody>
          </Table>
        </>
      )}
    </div>
  );
}
~~~

Create `src/pages/trips/NewTripPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { useNavigate } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { createList } from '../../lib/lists.ts';
import { saveTripDates } from '../../lib/trips.ts';

export default function NewTripPage() {
  const navigate = useNavigate();
  const [name, setName] = useState('');
  const [start, setStart] = useState('');
  const [end, setEnd] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const backwards = start !== '' && end !== '' && end < start;

  async function submit() {
    setBusy(true);
    setError(null);
    try {
      const id = await createList('trip', name);
      await saveTripDates(id, { start: start || null, end: end || null }, { start: null, end: null });
      navigate(`/trips/${id}`, { replace: true });
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader
        title="New trip"
        back={
          <ButtonLink to="/trips" variant="ghost">
            ← Back to trips
          </ButtonLink>
        }
      />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void submit();
            }}
          >
            {error && <Alert tone="danger">Couldn't create the trip: {error}</Alert>}
            <Input label="Name" required value={name} onChange={(e) => setName(e.target.value)} help="Such as Boundary Waters." />
            <Input label="Start date" type="date" value={start} onChange={(e) => setStart(e.target.value)} help="Optional." />
            <Input
              label="End date"
              type="date"
              value={end}
              onChange={(e) => setEnd(e.target.value)}
              error={backwards ? 'The end date is before the start date.' : null}
            />
            <Button type="submit" variant="primary" disabled={busy || name.trim() === '' || backwards}>
              Create trip
            </Button>
          </form>
        </Card>
      </div>
    </div>
  );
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
import { loadItems } from '../../lib/items.ts';
import {
  addEntry,
  addKit,
  deleteList,
  groupRows,
  loadList,
  loadListRefs,
  removeEntry,
  removeKit,
  setListArchived,
  updateEntry,
} from '../../lib/lists.ts';
import { loadTripDates, saveTripDates, setTicked, tickRows } from '../../lib/trips.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

const BACK = (
  <ButtonLink to="/trips" variant="ghost">
    ← Back to trips
  </ButtonLink>
);

// A trip: its kits (linked) and trip-only items, ticked off one at a time or a
// kit's heading at once, with the weight totals on top.
export default function TripDetailPage() {
  const { tripId } = useParams();
  const id = Number(tripId);
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const load = useCallback(async () => {
    if (!Number.isInteger(id)) return null;
    const [detail, items, kits, dates] = await Promise.all([
      loadList(id, 'trip'),
      loadItems(),
      loadListRefs('kit'),
      loadTripDates([id]),
    ]);
    return detail ? { detail, items, kits, dates: dates.get(id) ?? { start: null, end: null } } : null;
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

  const { detail, items, kits, dates } = state.data;
  const ownIds = new Set(detail.rows.filter((r) => r.viaId === detail.id).map((r) => r.itemId));
  const childIds = new Set(detail.childKits.map((k) => k.id));
  const addableItems = items.filter((i) => i.isActive && !ownIds.has(i.id));
  // "+ Kit" offers only kits: a trip never sits inside another list.
  const addableKits = kits.filter((k) => k.isActive && !childIds.has(k.id));
  const groups = groupRows(detail, 'Trip only', false);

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
      <WeightSummary weight={detail.weight} unit={weightUnit} />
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
      {panel === 'item' && (
        <AddItemPanel
          items={addableItems}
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
        <div className="bg-white border border-gray-200 rounded">
          {groups.map((group) => {
            const unticked = group.rows.filter((r) => r.checkedAt === null).map((r) => r.itemId);
            const ticked = group.rows.length - unticked.length;
            return (
              <div key={group.viaId}>
                <GroupHeader
                  title={
                    group.isOwn ? (
                      group.title
                    ) : (
                      <span className="inline-flex flex-wrap items-center gap-2">
                        <Link to={`/kits/${group.viaId}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                          {group.title}
                        </Link>
                        {detail.childKits.some((k) => k.id === group.viaId && !k.isActive) && <Badge tone="neutral">archived</Badge>}
                      </span>
                    )
                  }
                  count={`${ticked}/${group.rows.length}`}
                  actions={
                    <>
                      {group.rows.length > 0 && (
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
                {group.rows.length === 0 && <p className="px-2 py-1 text-sm text-gray-500">No gear in this kit yet.</p>}
                {group.rows.map((row) => (
                  <Fragment key={row.itemId}>
                    <ListRow
                      checkbox={
                        <Checkbox
                          label=""
                          aria-label={`Ticked: ${row.itemName}`}
                          checked={row.checkedAt !== null}
                          disabled={busy}
                          onChange={(e) => void run(() => setTicked(detail.id, row.itemId, e.target.checked))}
                        />
                      }
                      name={row.itemName}
                      quantity={row.quantity}
                      weight={formatWeight(row.lineWeightG, weightUnit)}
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
            );
          })}
        </div>
      )}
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

Create `src/App.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Route, Routes } from 'react-router';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import HomePage from './pages/HomePage.tsx';
import KitDetailPage from './pages/kits/KitDetailPage.tsx';
import KitListPage from './pages/kits/KitListPage.tsx';
import NewKitPage from './pages/kits/NewKitPage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';
import NewTripPage from './pages/trips/NewTripPage.tsx';
import TripDetailPage from './pages/trips/TripDetailPage.tsx';
import TripListPage from './pages/trips/TripListPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route path="/gear" element={<GearListPage />} />
        <Route path="/gear/new" element={<ItemFormPage />} />
        <Route path="/gear/:itemId" element={<ItemFormPage />} />
        <Route path="/kits" element={<KitListPage />} />
        <Route path="/kits/new" element={<NewKitPage />} />
        <Route path="/kits/:kitId" element={<KitDetailPage />} />
        <Route path="/trips" element={<TripListPage />} />
        <Route path="/trips/new" element={<NewTripPage />} />
        <Route path="/trips/:tripId" element={<TripDetailPage />} />
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
~~~

- [x] **Step 3: Verify Task 7**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/dates.ts src/lib/trips.ts src/components/lists/TripDatesForm.tsx src/pages/trips/TripListPage.tsx src/pages/trips/NewTripPage.tsx src/pages/trips/TripDetailPage.tsx src/App.tsx; do plan_match 7 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "7 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
grep -E '^  sam@gearforge.test:' /tmp/gf-app-check.log | grep -cE ' /trips/[0-9]+'
# expect: 1   (Sam's console-check crawl reached his trip page)
grep -rn 'set_collection_checked' src/ --exclude=database.types.ts; echo "whole-kit tick grep exit $?"
# expect: only the line "whole-kit tick grep exit 1"   (Tick all never uses ForgeDB's whole-kit tick)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/trip-check.mjs <<'EOF'
// Task 7 check: trips in the production build, as Sam (metric) and Pat (imperial).
// Every change it makes is undone before it ends.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const { formatWeight } = await import(`${process.cwd()}/src/lib/weight.ts`);
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const as = (uid, q) => sql(`begin; set local role authenticated; select set_config('request.jwt.claims', '{"sub":"${uid}","role":"authenticated"}', true); ${q}; commit;`).split('\n').pop();
const SAM = '9ea70000-0000-4000-8000-000000000003';
const PAT = '9ea70000-0000-4000-8000-000000000002';
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const id = (name) => sql(`select id from forge.collection where name = '${name}'`);
const LAKE = id('Lake day');
const BWCA = id('Boundary Waters');
const ticks = (trip) => sql(`select count(*) from forge.collection_check where collection_id = ${trip}`);
async function signIn(browser, url, email, secret) {
  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/sign-in`);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(secret);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL('**/gear', { timeout: 10000 });
  return page;
}
async function open(page, url, trip, name) {
  await page.goto(`${url}/trips/${trip}`);
  await page.getByRole('heading', { level: 1, name }).waitFor({ timeout: 10000 });
  await page.getByText('Total', { exact: true }).waitFor({ timeout: 10000 });
}
const summary = async (page) => (await page.getByText('Total', { exact: true }).locator('xpath=../..').textContent()).replace(/\s+/g, ' ').trim();
function expected(uid, trip, unit) {
  const [t, b, w, c] = as(uid, `select total_g || ',' || base_g || ',' || worn_g || ',' || consumable_g from gear.list_weight(${trip})`).split(',').map(Number);
  return `Total ${formatWeight(t, unit)}Base ${formatWeight(b, unit)}Worn ${formatWeight(w, unit)}Consumables ${formatWeight(c, unit)}`;
}
const header = (page, text) => page.locator('div.bg-gray-50.border-y', { hasText: text });
const settle = (page) => page.getByRole('button', { name: '+ Item' }).and(page.locator(':enabled')).waitFor({ timeout: 10000 }).then(() => page.waitForTimeout(300));
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const sam = await signIn(browser, url, 'sam@gearforge.test', 'gearforge-sam');
  await open(sam, url, LAKE, 'Lake day');
  ok('the trip shows list_weight, formatted by weight.ts', (await summary(sam)) === expected(SAM, LAKE, 'metric'), await summary(sam));
  const titles = (await sam.locator('div.bg-gray-50.border-y > span:first-child').allTextContents()).join(' | ');
  ok('kits by name, then Trip only last', titles === 'Day kit | Snack bag | Trip only', titles);
  ok('the dates show', (await sam.getByText('Jul 4, 2026').count()) === 1);

  // Tick all ticks exactly the rows under that heading.
  await header(sam, 'Day kit').getByRole('button', { name: 'Tick all' }).click();
  await header(sam, 'Day kit').getByText('3/3').waitFor({ timeout: 10000 });
  ok('Tick all ticks the three rows under Day kit, and nothing else', ticks(LAKE) === '3' && (await header(sam, 'Snack bag').textContent()).includes('0/1'));
  ok('and its button is then off', await header(sam, 'Day kit').getByRole('button', { name: 'Tick all' }).isDisabled());
  for (const name of ['Day pack', 'Kayak paddle', 'Life jacket']) {
    await sam.getByLabel(`Ticked: ${name}`).click();
    await settle(sam);
  }
  ok('unticking one row at a time', ticks(LAKE) === '0');
  await sam.getByLabel('Ticked: Snacks').click();
  await settle(sam);
  ok('a single tick', sql(`select count(*) from forge.collection_check c join forge.item i on i.id = c.item_id where c.collection_id = ${LAKE} and i.name = 'Snacks'`) === '1');
  ok('is per trip: no other list gains a tick', sql(`select count(*) from forge.collection_check c join forge.item i on i.id = c.item_id where i.name = 'Snacks'`) === '1');
  await sam.getByLabel('Ticked: Snacks').click();
  await settle(sam);

  // A trip-only entry overrides the kit's entry for this trip.
  await sam.getByRole('button', { name: '+ Item' }).click();
  await sam.getByLabel('Item').selectOption({ label: 'Snacks (Food)' });
  await sam.getByLabel('Quantity').fill('3');
  await sam.getByRole('button', { name: 'Add', exact: true }).click();
  await header(sam, 'Snack bag').waitFor({ state: 'detached', timeout: 10000 });
  const own = await sam.locator('div.hover\\:bg-gray-50', { hasText: 'Snacks' }).textContent();
  ok('a trip-only entry overrides the kit: Snacks shows once, under Trip only, with quantity 3', (await sam.locator('div.hover\\:bg-gray-50', { hasText: 'Snacks' }).count()) === 1 && own.includes('3'), own);
  ok('and the totals follow', (await summary(sam)) === expected(SAM, LAKE, 'metric'), await summary(sam));
  await sam.locator('div.hover\\:bg-gray-50', { hasText: 'Snacks' }).getByRole('button', { name: 'Edit' }).click();
  await sam.locator('div.border-t', { has: sam.getByLabel('Quantity') }).getByRole('button', { name: 'Remove' }).click();
  await header(sam, 'Snack bag').waitFor({ timeout: 10000 });
  ok('removing it brings back the kit entry', as(SAM, `select quantity from gear.list_contents(${LAKE}) where item_name = 'Snacks'`) === '2');

  // + Kit offers only kits that aren't on the trip yet.
  await sam.getByRole('button', { name: '+ Kit' }).click();
  const offered = (await sam.getByLabel('Kit', { exact: true }).locator('option').allTextContents()).slice(1);
  ok('+ Kit offers only kits that are not on the trip', offered.join(',') === 'Snack bag', offered.join(','));
  await sam.getByRole('button', { name: 'Cancel' }).click();

  // Dates.
  await sam.getByRole('button', { name: 'Edit dates' }).click();
  await sam.getByLabel('End date').fill('2026-07-05');
  await sam.getByRole('button', { name: 'Save dates' }).click();
  await sam.getByText('Jul 4–5, 2026').waitFor({ timeout: 10000 });
  ok('Edit dates saves the end date', sql(`select value_date from forge.collection_trait t join forge.trait k on k.id = t.trait_id where t.collection_id = ${LAKE} and k.key = 'trip_end'`) === '2026-07-05');
  await sam.getByRole('button', { name: 'Edit dates' }).click();
  await sam.getByLabel('End date').fill('2026-07-04');
  await sam.getByRole('button', { name: 'Save dates' }).click();
  await sam.getByText('Jul 4, 2026').waitFor({ timeout: 10000 });

  const pat = await signIn(browser, url, 'pat@gearforge.test', 'gearforge-pat');
  await open(pat, url, BWCA, 'Boundary Waters');
  ok('imperial: the totals are list_weight in oz and lb, with the unweighed count', (await summary(pat)) === `${expected(PAT, BWCA, 'imperial')}1 item has no weight`, await summary(pat));
  ok('Base kit shows its ticked count, without the rain jacket the trip overrides', (await header(pat, 'Base kit').textContent()).includes('2/8'));
  const tripOnly = await pat.locator('div.hover\\:bg-gray-50', { hasText: 'Rain jacket' }).textContent();
  ok('the worn rain jacket is trip only', (await pat.locator('div.hover\\:bg-gray-50', { hasText: 'Rain jacket' }).count()) === 1 && tripOnly.includes('worn'), tripOnly);
  await pat.goto(`${url}/trips/${LAKE}`);
  await pat.getByRole('heading', { level: 1 }).waitFor({ timeout: 10000 });
  ok("Pat opening Sam's trip by id sees Trip not found", (await pat.getByRole('heading', { level: 1 }).textContent()) === 'Trip not found');
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
}
ok('it left Lake day as it found it', ticks(LAKE) === '0' && sql(`select count(*) from forge.item_collection where collection_id = ${LAKE}`) === '1');
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 240 node /tmp/gf-checks/trip-check.mjs; echo "trip check exit $?"
# expect: 18 PASS lines and no FAIL line, then "trip check exit 0"   (the last PASS says it left Lake day as it found it)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from forge.collection_check c join forge.collection l on l.id = c.collection_id where l.name = 'Boundary Waters') || ',' || (select string_agg(t.value_date::text, ',' order by k.key collate \"C\") from forge.collection_trait t join forge.trait k on k.id = t.trait_id join forge.collection l on l.id = t.collection_id where l.name = 'Lake day')"
# expect: 4,2026-07-04,2026-07-04   (Pat's ticks are untouched, and Lake day's dates are back)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
{ grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ docs/ && echo SUPABASE AND DOCS UNCHANGED
# expect: SUPABASE AND DOCS UNCHANGED
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/dates.ts -e src/lib/trips.ts -e src/components/lists/TripDatesForm.tsx -e src/pages/trips/TripListPage.tsx -e src/pages/trips/NewTripPage.tsx -e src/pages/trips/TripDetailPage.tsx -e src/App.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 4: Commit Task 7**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src ralphloop/task.md
git commit -m "Task 7: Trips: linked kits, trip-only items, ticking, tick all, dates and weights"
```

**QC (for Shawn, in the browser):**
- As Pat, Trips lists Superior Hiking Trail (Aug 20–27, 2026) above Boundary Waters (Jun 12–16, 2026), each with its item count and base weight.
- Boundary Waters matches the spec's sketch: the weight strip on top ("1 item has no weight"), then Base kit, Cook kit and Fuel bag, each with its ticked count and "Tick all", then "Trip only" with the worn rain jacket and boots.
- Tick an item, then "Tick all" under one heading: only that heading's rows tick, and the counts agree. Open Superior Hiking Trail, which uses the same kits: nothing there is ticked.
- "+ Item" with an item that is already in a kit (say the Headlamp, qty 2): it moves under "Trip only" with the new quantity, and the Base kit heading loses it. Remove it with "Edit", and it is back under Base kit.
- "+ Kit" lists only kits. Set and change the dates. Archive the trip (it leaves the list unless "Show archived" is ticked), then unarchive it.
- Profile: switch to Metric, and every weight on the trip changes to g and kg; switch back.

---

## Task 8: README and the full check

The seed's sample data arrived with Task 4 (decisions file, D3), so this task writes the README and `.env.example` and then re-runs every check in the plan against the finished app, as one regression pass before Shawn's full QC.

**Files:** Create `.env.example`. Replace `README.md`.

**Interfaces:** Consumes: everything from Tasks 2 to 7. Produces: the README (purpose, schemas, the ForgeDB version in use, local setup, the dev logins, what v1 doesn't do) and `.env.example` (names only).

- [x] **Step 1: Write `README.md` and `.env.example`**

`.gitignore` already ignores every `.env*` file except `.env.example`.

Create `README.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge

A private, text-first gear list and trip packing planner for long-distance paddlers and backpackers. You keep your gear, group it into kits, and plan trips from those kits, with check-off and weights (total, base, worn and consumable).

GearForge is the first app built on [ForgeDB](https://github.com/Farmer-Forge/ForgeDB), the Farmer-Forge item model. It is built by a Ralph loop: one reviewed pull request per task, with a database gate, an app gate and a ratify step.

- Design spec: `docs/superpowers/specs/2026-11-15-gearforge-design.md`
- Glossary: `CONTEXT.md`
- Decisions: `docs/adr/`
- Look: `docs/superpowers/Design.md` (a dense prototyping look, for v1)

## ForgeDB version

**ForgeDB v0.2.0** (tag `v0.2.0`, commit `331fe24`), which is v0.1.0 plus a quantity and trait values on every list entry. Its migrations and tests are copied byte for byte into `supabase/migrations/` and `supabase/tests/`, and are never edited here. To upgrade, copy the new files from a later tag. Every GearForge migration sorts after every ForgeDB one (GearForge's start at `20261117000000`).

## Schemas

| Schema | Owner | Holds |
|---|---|---|
| `public` | ForgeDB | `profile` only: the shared identity. GearForge creates nothing here. |
| `forge`, `forge_private` | ForgeDB | The item model: households, vocabulary, items, lists (collections), list entries, check-off. |
| `gear` | GearForge | `profile_setting` (the weight unit), `list_contents()` and `list_weight()`. |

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

The seed (`supabase/seed.sql`, local only) makes three users, each with a dev-only password, and gives them sample data:

| Email | Dev password | What they have |
|---|---|---|
| `admin@gearforge.test` | `gearforge-admin` | An app admin with no gear, so the empty states show. |
| `pat@gearforge.test` | `gearforge-pat` | 27 items, three kits (Base kit, and Cook kit holding Fuel bag), and two trips. Boundary Waters is part-ticked and has a worn rain jacket on the trip only. Imperial units. |
| `sam@gearforge.test` | `gearforge-sam` | A few items, Day kit holding Snack bag, and one trip. Metric units. Another household, so Pat and Sam never see each other's data. |

These passwords are for a local stack only. They are not secrets, and must never be used anywhere else.

## What v1 doesn't do

Sharing lists with other people, account deletion, trip snapshots (editing a kit changes past trips too), importing data, storage locations, and the hosted deploy. Spec section 12 lists each one with the phase it belongs to.
~~~

Create `.env.example` with exactly this content (overwrite it if a previous call left a partial copy).

~~~bash
# Copy to .env.local (git ignores it) and fill in from `supabase status`.
# The loop's app check and review app write .env.local themselves.
VITE_SUPABASE_URL=
VITE_SUPABASE_ANON_KEY=
~~~

- [x] **Step 2: Verify Task 8**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The browser checks are the ones Tasks 3, 5, 6 and 7 wrote, taken again from this file.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in README.md .env.example; do plan_match 8 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "2 MATCH"
sha256sum -c --quiet - <<'SUMS' && echo "FORGEDB v0.2.0 OK"
e0e9b5eb2b4ff0c0479bb3e4bddc695a2ba0841bc486629ec50ad4091a654fbb  supabase/migrations/20261108000000_create_forge_schemas.sql
fc980e35e789180303174ebb3396497c76f92cf307f8e12a050c840475c97de1  supabase/migrations/20261109000100_create_profile.sql
6240264233110a9180ee88f4f564dbcf2e86332b086848142a2a9b3ad9919b80  supabase/migrations/20261109000200_create_household.sql
268b359b0f019a23be19e9329757a8033dfca4a3cf5fa9e59061473a5943dac1  supabase/migrations/20261109000300_create_household_functions.sql
7dea1450de723d0ac69032e58da0a512a67ac372b71ca48247da252f1ae6e0b8  supabase/migrations/20261109000400_create_vocabulary.sql
2ce23c66af14d4aa9f7a86baf1b926e20e9779ff032e511aef80361fcc8923ae  supabase/migrations/20261109000500_create_item.sql
52e62a80d78731b124648103083888f58c313fe0d9f2b8236c3c0f689ec53fb4  supabase/migrations/20261109000600_create_collection.sql
0d78858c8ed53e8ba28daef0bae7cc35164e1c1187429a2218a807abab64a650  supabase/migrations/20261109000700_create_trait_value_guards.sql
2b18d3d5cad556e1afb411343deaff40a944a740f8871f30b351a32dd5f6b41b  supabase/migrations/20261109000800_create_access_helpers.sql
84e5f02e01a62cca6a16e26f5bf2192a1c8311d2c6c76d8c25a3137eacd59029  supabase/migrations/20261109000900_create_policies.sql
3bf2f9108d5602832ba8f7f36b96b01f9bb6d400711c162a95a0974eff3d45e5  supabase/migrations/20261109001000_create_check_off.sql
2a7b0fbb06ce2f8d0f6b1d6cd8f3a4248e272245bf8c5c7bf2844dead3626f95  supabase/migrations/20261116000100_add_item_collection_quantity.sql
a3aeaae58dfe5984a45ca465e797d09cc653b49c09c3d4f45ce37d6b636ad2b9  supabase/migrations/20261116000200_create_item_collection_trait.sql
e15021870ac4f974ba901e131da6225203157be9ffc025e9508d8273570b4b58  supabase/migrations/20261116000300_extend_trait_value_guards.sql
ddc9f233efb36a42e25b29b84a0aa153ca88cf709431577348e43df8fcca1aeb  supabase/tests/00000_test_helpers.test.sql
929b5e79f9c25069cf7fd967620764f43516a30a8e0164bb7146b44d6b2d6fd1  supabase/tests/00010_test_helpers_work.test.sql
51b8e501869e9b47f4db4f23ba0dfa40493d9cbf2a51da45b4c09de3c742bae1  supabase/tests/00100_conventions.test.sql
e636086a47f06c37538c0fb4a932ad19dde4ec61687e42bcc2f61ead457d5e2b  supabase/tests/00200_profile.test.sql
278af7e81036509483c497a1e8fa026687d1d3691d836a72f9c86071eb02bc48  supabase/tests/00300_household.test.sql
f5f125a2c86bc4b17628120d9fac55df8e47cc40be3a788caba75009978d0baa  supabase/tests/00310_household_functions.test.sql
c3a2d08e86898853145a33c335aaa66566cb2aa7e093968f9363ccb5421838e3  supabase/tests/00320_vocabulary.test.sql
ffd59b16f6b346b1762c0069826d37ec2d73292941f92f706158bbd6d27ac6d7  supabase/tests/00400_item.test.sql
3561dfeaa876876f2251682d0c8f464421a81640e9a5fd3f8fc7edf177b6e2c1  supabase/tests/00410_collection.test.sql
cdb6d59f8baff1eb42be942282331c1053153cce7b3356b9f434069e9747ad70  supabase/tests/00500_isolation.test.sql
966007faffce36ed16106e125e6c7ccc7ed5852dce0ebc6843377f213c9bcfaa  supabase/tests/00510_household_roles.test.sql
e9f5afdbf9a419ed40c602860062a65162d42bbac44dd06ee510538090418f21  supabase/tests/00520_sharing.test.sql
4c0c0a98a2e6a855d6e34051796c0fe1457cd1277da17c3fe8cd6519470cbc40  supabase/tests/00530_profile_visibility.test.sql
39fdaa5be1825c727e8bd9172f2088d3e8818bd3d6560f5a00fd90561dd044be  supabase/tests/00540_helper_exposure.test.sql
df39ef4bc684cbcb29fc021d1716308e14091d14fee29ac89539f9df4f603c9f  supabase/tests/00600_check_off.test.sql
4bde8f0c73c90cb9acd72a82bd2e1ad67ba2efa1b6fb7309d4bbe29107bf6ba3  supabase/tests/00700_link_quantity_and_traits.test.sql
SUMS
# expect: FORGEDB v0.2.0 OK   (all 30 files present and identical to the tag v0.2.0, commit 331fe24)
ls supabase/migrations/ | awk '$0 < "20261117000000"' | wc -l; ls supabase/tests/ | awk '$0 < "01000"' | wc -l
# expect: two lines: 14, then 16   (no ForgeDB file beyond v0.2.0's)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | tail -n 1
# expect: Result: PASS
git ls-files | grep -E '(^|/)\.env' | grep -v '^\.env\.example$'; echo "env files grep exit $?"
# expect: only the line "env files grep exit 1"   (no .env or .env.local is committed)
grep -cE '`gearforge-(admin|pat|sam)`' README.md; grep -cF 'v0.2.0' README.md
# expect: two lines: 3, then 1 or more   (the three dev logins, and the ForgeDB version in use)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/migrations/ supabase/tests/ | grep -v '^A'; echo "existing migrations and tests untouched exit $?"
# expect: only the line "existing migrations and tests untouched exit 1"   (a task only adds migration and test files)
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
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
grep -rn 'set_collection_checked' src/ --exclude=database.types.ts; echo "whole-kit tick grep exit $?"
# expect: only the line "whole-kit tick grep exit 1"
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e README.md -e .env.example; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
mkdir -p /tmp/gf-checks && for n in weight-check auth-check gear-check kit-check trip-check; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > "/tmp/gf-checks/$n.mjs"; done; wc -l /tmp/gf-checks/*.mjs | tail -n 1
# expect: a "total" line of more than 300   (the five checks, taken from Tasks 3, 5, 6 and 7 of the plan on main)
timeout 60 psql "$DATABASE_URL" -X -q -c "delete from auth.users where email = 'check-setup@gearforge.test'"
# expect: exit 0
for n in weight-check auth-check gear-check kit-check trip-check; do timeout 240 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; done
# expect: five lines: "weight-check exit 0 0 0", "auth-check exit 0 10 0", "gear-check exit 0 12 0", "kit-check exit 0 12 0", "trip-check exit 0 18 0"   (exit code, PASS count, FAIL count; the weight check prints a single PASSED line instead)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "with gone as (delete from auth.users where email = 'check-setup@gearforge.test' returning 1) select count(*) from gone"
# expect: 1   (the auth check's new account, now deleted)
```

- [x] **Step 3: Commit Task 8**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add README.md .env.example ralphloop/task.md
git commit -m "Task 8: README, .env.example and the full check"
```

**QC (for Shawn, in the browser):**
- The whole v1 walk-through on the review app (spec section 14): create an account, set up (name and units), add gear, build two kits (one inside the other), plan a trip from them with a trip-only worn item, tick it off (one item, then Tick all), and check the weights in both unit systems.
- Repeat the isolation check by hand: signed in as Sam, Pat's trips, kits and gear never appear, and Pat's ids in the address bar show "not found".
- Read the README on the PR: the ForgeDB version (v0.2.0, `331fe24`), local setup, the dev logins, and the hosted-project note on exposed schemas.

---

## Self-Review Notes

*(Architect's draft, 2026-11-15; revised 2026-11-16 after plan-adversary round 1: 0 High, 4 Med, 8 Low.)*

**How the code was checked.** Every file in this plan was written in a scratch copy of the repository, one snapshot per task, and this file was generated from those snapshots, so each block is the tested file byte for byte. The plan-match check in each Verify, run against each snapshot with this plan on `main`, prints `MATCH` for every file of every task (29, 16, 7, 15, 12, 7 and 2).
- **SQL**, on a fresh throwaway Supabase stack on the loop server (its own `project_id`, ports 55371 to 55378; GearForge's, ForgeDB's and Campsites' stacks untouched), with ForgeDB v0.2.0's files from the tag: `supabase db reset` and `supabase test db` after each task. Task 2: 345 tests pass; Task 3: 379; from Task 4 on, **427** (308 v0.1.0, 37 `00700`, 15 `01000`, 19 `01100`, 6 `01200`, 24 `01300`, 18 `01400`). Task 3 also passes on ForgeDB v0.1.0 alone, so it can run before the v0.2.0 copy. The seed applies inside the reset and re-runs cleanly at both of its stages. GoTrue signs in all three dev users.
- **The app**, at every step that touches it (each step state with only the files written so far): `npm run lint`, `npm run typecheck` and `vite build` pass with no warnings on Node 24, and the gate's `ralphloop/app-check.sh` passes in `gearforge-claude-worker:latest` (Node 22) against the throwaway stack after every task, including the console check's crawl as each dev user.
- **End to end**, like the loop: the repository was taken through Tasks 2 to 8 in order on the loop server, each task's files on top of the last, with `main` set to the state before the task (this plan included). After each task the gate ran (reset, test, seed, generated types, app check), then that task's Verify block exactly as written here, inside the worker image. Every command gave its `# expect:` result, including the new merge-base, files-only and ticks-only lines. (Round 2 also found one wrong expectation from the first draft: Task 8's README grep counted the spec's file name as a fourth login; it now matches the three passwords exactly.)
- **Task 4 Step 1**, run on the Task 4 state: `PROOF MISSING` before the ratify lines are in `activity.md`; `PROOF RECORDED` with them; `FORGEDB v0.2.0 OK`; 14 and 16. Its proof check also prints `PROOF MISSING` for `RATIFIED` before `REJECTED`, and `PROOF WAIVED` for a waiver line. The 30 sha256 values come from `git show v0.2.0:<path>` in ForgeDB (tag at `331fe24`), and equal the files embedded in ForgeDB's own plan (Task 8).
- **Ratify's proof plant**, simulated: the read policy on `gear.profile_setting` as `using (true)` fails exactly tests 12 and 13 of `01100`; with those two removed and `plan(17)`, the suite passes.

**Round 1 fixes.**
- **F1:** `plan_match` and Task 8's extraction of the browser checks read the plan from `git merge-base main HEAD`, not the worktree, and every Verify checks that `task.md` changed only in its step boxes. Editing a file and its block in the worktree's `task.md` still prints `DIFFERS`, and the ticks-only check prints the edited line (break-tested).
- **F2:** `01100` test 15: Sam's update with no `where` must leave Pat's row alone. With only the update policy widened, it fails (break-tested); before, nothing did.
- **F3:** every Verify compares with the merge base, and the header, Global Constraints 7 and 11, Task 4 and D1 say the v0.2.0 copy lands on `main` after Task 3 merges and before Task 4 starts.
- **F5:** the header and D2 say Tasks 2 and 3 run with `doloop.sh` only and `chain.sh` starts at Task 4. Task 4 Step 1's BLOCKED text gives the recovery (revert Task 3's squash commit and rerun it with the proof) and accepts Shawn's `PROOF WAIVED: Task 3: …` line.
- **F6:** Task 4's Verify repeats the sha256 check and the 14 and 16 counts.
- **F7:** every Verify lists the files the task may change (its Files line, plus `task.md`, `activity.md` and the generated types), and an extra file is printed (break-tested). The public grep now reads each migration statement by statement, without comments, and catches a `grant` split over two lines (break-tested); `01000` test 15 lists every policy in `public`, and a planted one fails it (break-tested).
- **F8:** the auth check's 10th case asserts that setup saved "Check Setup" and metric; a setup that always saves imperial fails it (break-tested).
- **F11:** each person's sample data goes in only while their household has no items and no lists. Renaming Boundary Waters and re-running the seed adds nothing (32 items, 8 lists, no second Boundary Waters).
- **F12:** the spec copy's section 6 now says first-time setup inserts the row and the profile page updates it (no API upsert), and describes `gear.save_item`; section 13 has its test row.
- **F4, F9, F10** went to the decisions file as D4, D5 and D6, and the plan follows each draft: the proof note in `ralphloop/ratify-proof.md`; `gear.save_item` (Task 4 Steps 4 and 7, used by Task 5's `items.ts`); ForgeDB v0.2.0 in Task 4.

**Break-tests.** Each change below was applied to the scratch database or app, the suite or check was rerun and failed as shown, and then the change was undone.
- `gear.profile_setting`: read policy `using (true)` fails `01100` 12 and 13; insert `with check (true)` fails 9; the update policy alone as `using (true)` fails 15; a table-wide update grant fails `01000` 13; `anon` usage and select fails `01000` 5 and 6 and `01100` 17; RLS off fails `01000` 4 and several `01100` tests; a delete grant and policy fails `01100` 11.
- `gear.list_contents` as security definer fails `01000` 9; `anon` execute fails `01000` 6 and 8.
- `list_weight` without `having exists (…)` fails `01300` 18 and 19; a worn consumable counted twice fails 9; the quantity taken from the item's largest entry fails 1, 4, 9 and 24; worn taken from any entry of the item fails 5.
- `gear.save_item`: security definer fails `01000` 9 and `01400` 15 and 16 (it could then save Sam's item); a bad value swallowed instead of refused fails `01400` 9, 10 and 17; an unoffered trait ignored fails 12 and 14; `anon` execute fails `01000` 6 and 8. Without its `not found` check, `01400` still passes: ForgeDB's write policy on `item_type` then refuses the save with the same `42501`, so the check only gives the clearer, earlier refusal.
- A table in `public` fails `01000` 1; a function 2; a policy 15 (and ForgeDB's own `00200` 11 and `00530` 3, 8 and 9).
- Vocabulary: a missing type fails `01200` 3; `weight` without its unit fails 2.
- The plan-match check prints `DIFFERS` for a one-character change, and `MATCH` for the same file without its final newline.
- The browser checks: Tick all also ticking the nested kit's rows fails the trip check's Tick all case and four after it; `formatWeight` with two decimals fails the weight check (the kit and trip checks format their expected totals with `weight.ts` itself, so they prove the page shows `list_weight` through it, and the weight check proves `weight.ts`); `RequireAuth` without its setup redirect fails the auth check's "before setup" case; setup ignoring the chosen unit fails its "setup saved" case.

**Found and fixed while testing.**
- A pgTAP count that saw the seed's rows once the read policy was widened: every count in `01100` is limited to the test's own users.
- The browser checks: a summary read before the next page rendered; a "Remove" button matched in the wrong place; a controlled checkbox that Playwright's `check()` reads too early (the checks click and wait for the page to settle); the trip's Base kit heading shows 8 rows, not 9, because the trip's own rain jacket overrides the kit's.
- `react-hooks` 7's React Compiler rules: every data load sets state only from a promise callback (`useLoad`), never synchronously inside an effect.
- PostgREST reloads its schema cache a moment after `db reset`: an RPC called in the first second can get `PGRST202`. The gate's seed and type generation run before the app check, which gives it that time; no failure was seen in any gate run.

**Spec section 13 coverage (row: task, file):** Isolation: Task 3 `01100` 12 to 17 (and REST in Verify), Task 4 `01300` 17 to 21 · Settings: Task 3 `01100` 4 to 11 · Saving an item: Task 4 `01400` · Contents: Task 4 `01300` 1, 2, 7 · Override: Task 4 `01300` 3 to 6 · Totals: Task 4 `01300` 9 to 12, 22 to 24 · Check-off: Task 4 `01300` 13 to 16 · Vocabulary: Task 4 `01200`, and Task 4 Verify (re-running the migration changes nothing) · No `public`: Task 3 `01000` 1 to 3 and 15, and the public grep in every Verify that touches SQL. No row is without a test.

**Task boundaries.** The spec's order, with one change (D3): the sample data moved from Task 8 to Task 4, the first task in which the vocabulary and v0.2.0 exist, so the console check crawls real kit and trip pages while Tasks 6 and 7 build them. Task 4 also gains `gear.save_item` (D5). Task 8 is the README, `.env.example`, and a regression pass that re-runs every browser check. Each task is one PR: Task 2 has 29 files, mostly small; Task 5, the largest app task, 15.

**Order check.** Nothing is used before the step that creates it: `database.types.ts` (written by the gate) is first imported in Task 2 Step 2; `gear.profile_setting`'s types in Task 3 Step 5, after the Step 1 gate; `save_item` and the list functions' types from Task 5, after Task 4. Migrations come before their tests in every task. `Design.md` gains each new pattern in the same step as its component.

**Defaults from `create-new-project.md` and `retro-findings.md`.** Kept: one component owns Nav (`RequireAuth`); every signed-in page has a way back ("← Back to …" on detail pages); a hint at the point of use for any field that isn't obvious (weight, consumable, units, the override note on "+ Item"); demo data so no screen is uselessly empty; a seeded admin; snippets that pass lint (each file was linted at every step); unique step titles; worker-only steps that ratify skips; the ratify proof before any chain. Left out: an admin area, a welcome tour and app unit tests (spec section 13).

**Parse.** `check-task-md.sh` prints `PARSE OK` with no WARN lines.

---

## Task 9: Admin database: invites, the beta gate, suspend, users, report and types

The first v1.1 task, and the one with its security rules: every admin function is `security definer` (spec 2026-11-21, section 4), and setup now needs an invite. Four of GearForge's own tests are replaced, as Global Constraints 4 allows (decisions file, D1 and D26); nothing else that exists changes. `chain.sh` may run it.

**Files:** Create `supabase/migrations/20261121000100_create_invite.sql`, `supabase/migrations/20261121000200_create_admin_users.sql`, `supabase/migrations/20261121000300_create_admin_types.sql`, `supabase/migrations/20261121000400_refuse_suspended_callers.sql`, `supabase/tests/01500_invite.test.sql`, `supabase/tests/01600_admin_users.test.sql`, `supabase/tests/01700_admin_types.test.sql`, `supabase/tests/01800_admin_privacy.test.sql`. Replace `supabase/tests/01000_gear_conventions.test.sql`, `supabase/tests/01100_profile_setting.test.sql`, `supabase/tests/01300_list_contents.test.sql`, `supabase/tests/01400_save_item.test.sql`, `supabase/seed.sql`. (The gate regenerates `src/lib/database.types.ts` with the new functions.)

**Interfaces:** Consumes: `forge_private.is_app_admin()`, `public.profile (id, display_name, is_admin)`, `auth.users (email, created_at, last_sign_in_at)`, `forge.item`, `forge.collection`, `forge.collection_type`, `forge.household_member`, `forge.type`, `forge.trait`, `forge.type_trait`, `extensions.gen_random_bytes` (ForgeDB and Supabase); `gear.profile_setting`, `gear.list_contents`, `gear.list_weight`, `gear.save_item` and the seed's users (Tasks 3 and 4). Produces: column `gear.profile_setting.is_suspended boolean not null default false` (no client insert or update grant; the insert grant and the policy "people create their own unit setting" are gone); `gear.is_caller_suspended() returns boolean` and `gear.is_caller_set_up() returns boolean` (invoker); table `gear.invite (id, code text unique 22 URL-safe characters, note, created_by, created_at, used_by, used_at, revoked_at)` with RLS on and no client grant; security definer functions, `execute` to `authenticated` only: `gear.redeem_invite(p_code text) returns void`, `gear.admin_create_invite(p_note text) returns text` (the code), `gear.admin_list_invites() returns table (invite_id int, code text, note text, status text, created_at, created_by_name text, used_at, used_by_email text, revoked_at)` (code null unless pending; status `pending`, `used` or `revoked`), `gear.admin_revoke_invite(p_invite_id int)`, `gear.admin_users() returns table (profile_id uuid, email text, display_name text, is_admin boolean, is_suspended boolean, created_at, last_sign_in_at, item_count int, kit_count int, trip_count int, last_change_at)` (GearForge users only: decisions file, D2), `gear.admin_report() returns table (gear_user_count, active_7_day_count, active_30_day_count, suspended_count, admin_count, invite_pending_count, invite_used_count, item_count, kit_count, trip_count int)`, `gear.admin_set_admin(p_profile_id uuid, p_is_admin boolean)` (never makes a suspended person an admin), `gear.admin_set_suspended(p_profile_id uuid, p_is_suspended boolean)` (never suspends an admin; D25), `gear.admin_list_types() returns table (key text, name text, item_count int)`, `gear.admin_add_type(p_name text) returns text` (the key), `gear.admin_rename_type(p_key text, p_name text)`; `gear.list_contents`, `gear.list_weight` and `gear.save_item` refuse a suspended caller and a caller who never finished setup (same signatures; D26); the seed's two sample invites (`devPendingInvite000001` pending, `devUsedInvite000000001` used by Sam).

- [x] **Step 1: Replace `supabase/tests/01000_gear_conventions.test.sql`**

The v1.1 catalog rules come first, so they judge every definer function as soon as its migration lands. Test 9 now names the only gear functions that may be `security definer`; tests 16 to 19 are new. With no definer function yet, all 19 pass at this step. This replacement is allowed by Global Constraints 4 and nothing else in this file changes.

Create `supabase/tests/01000_gear_conventions.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- GearForge's own rules, checked from the catalog like ForgeDB's 00100, so
-- they hold for every gear table and function later migrations add. Each
-- test lists the offenders, so a failure names exactly what to fix.
-- v1.1 (spec 2026-11-21, section 4): test 9 names the only gear functions
-- that may be security definer (the admin functions and redeem_invite), and
-- tests 16 to 19 hold those to their rules: the check comes first, before
-- anything else runs (no default in a declare section, no block before it),
-- and only authenticated may call them.
begin;
select plan(19);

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
  ('admin_set_suspended'), ('admin_users'), ('redeem_invite');

-- Nothing in public (ADR 0003): ForgeDB's profile table and its sign-up
-- trigger function are the only objects there that any migration made.
select is(
  (select array_agg(c.relname::text order by c.relname collate "C") from pg_catalog.pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and c.relname <> 'profile'),
  null, 'public holds no table, view or sequence except ForgeDB''s profile');

select is(
  (select array_agg(p.proname::text order by p.proname collate "C") from pg_catalog.pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname <> 'create_profile_for_auth_user'
     and not exists (select 1 from pg_catalog.pg_depend d
                     where d.classid = 'pg_catalog.pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')),
  null, 'public holds no function except ForgeDB''s sign-up trigger function (extensions aside)');

select is(
  (select array_agg(t.typname::text order by t.typname collate "C") from pg_catalog.pg_type t
   where t.typnamespace = 'public'::regnamespace and t.typtype in ('e', 'd', 'c')
     and t.typrelid = 0),
  null, 'public holds no enum, domain or composite type');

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
   where prosecdef and proname not in (select d.proname from definer_allowed d)),
  null, 'no gear function is security definer except the admin functions and redeem_invite (v1.1)');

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
select is(
  (select array_agg(tablename || ': ' || policyname order by tablename collate "C", policyname collate "C")
   from pg_catalog.pg_policies where schemaname = 'public'),
  array['profile: people read the profiles they are connected to', 'profile: users read their own profile',
        'profile: users update their own profile'],
  'public has no policy except ForgeDB''s three on profile');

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
   where prosecdef and proname not like 'admin\_%'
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
   where prosecdef and not has_function_privilege('authenticated', oid, 'execute')),
  null, 'authenticated can execute every security definer gear function (anon can''t: test 8)');

select * from finish();
rollback;
~~~

- [x] **Step 2: Write `supabase/migrations/20261121000100_create_invite.sql`, and replace `supabase/tests/01100_profile_setting.test.sql`**

They land together: the migration revokes the client insert on `gear.profile_setting`, which v1's test 4 relied on, so the gate after this step needs the new `01100` (Global Constraints 4). Don't run the migration by hand (Global Constraints 5).

Create `supabase/migrations/20261121000100_create_invite.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, sections 3 and 4): invites, the beta gate on
-- first-time setup, and the suspend flag.
--
-- During the beta only someone with an invite (or an app admin) can finish
-- first-time setup. An admin creates a one-time code and sends the link
-- themselves; GearForge sends no email. The client can no longer insert its
-- own gear.profile_setting row: setup calls gear.redeem_invite(), which checks
-- the code, marks it used and creates the row in one transaction.

-- Suspend: pauses one person's GearForge access; their data stays. It is in
-- no insert or update grant, so only gear.admin_set_suspended() changes it.
-- The table-wide select grant lets a person read their own flag (row level
-- security still shows them only their own row), so the app can show the
-- paused page.
alter table gear.profile_setting add column is_suspended boolean not null default false;
comment on column gear.profile_setting.is_suspended is
  'true while an admin has paused this person''s GearForge access. Only gear.admin_set_suspended() changes it.';

-- Setup goes through gear.redeem_invite() now. The v1 insert policy and
-- grant (20261117000100) are removed here; that file is never edited.
drop policy "people create their own unit setting" on gear.profile_setting;
revoke insert on table gear.profile_setting from authenticated;

-- True when the signed-in caller's GearForge access is paused. Every gear
-- function that does something for the caller refuses a suspended caller.
-- Answers only about the caller: no signed-in user, or no settings row,
-- means false.
create function gear.is_caller_suspended()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce((select s.is_suspended from gear.profile_setting s where s.profile_id = (select auth.uid())), false);
$$;
revoke execute on function gear.is_caller_suspended() from public, anon;
grant execute on function gear.is_caller_suspended() to authenticated;

-- True when the signed-in caller has finished GearForge's first-time setup
-- (has a settings row), which during the beta needed an invite. The gear
-- functions that work on the caller's own gear refuse anyone who hasn't
-- (decisions file, D26).
create function gear.is_caller_set_up()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (select 1 from gear.profile_setting s where s.profile_id = (select auth.uid()));
$$;
revoke execute on function gear.is_caller_set_up() from public, anon;
grant execute on function gear.is_caller_set_up() to authenticated;

create table gear.invite (
  id int generated always as identity primary key,
  code text not null unique check (code ~ '^[A-Za-z0-9_-]{22}$'),
  note text check (note is null or char_length(note) <= 200),
  created_by uuid references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  used_by uuid references public.profile (id) on delete set null,
  used_at timestamptz,
  revoked_at timestamptz,
  check (used_at is null or revoked_at is null)
);
comment on table gear.invite is
  'A one-time invite to GearForge''s beta: pending until used or revoked. Only the gear functions read or write it.';
comment on constraint invite_created_by_fkey on gear.invite is
  'set null: an audit column; deleting the admin''s account keeps the invite.';
comment on constraint invite_used_by_fkey on gear.invite is
  'set null: an audit column; deleting the account that used it keeps the invite, still used.';
create index invite_created_by_idx on gear.invite (created_by);
create index invite_used_by_idx on gear.invite (used_by);

-- Row level security on, with no policy and no client grant at all: only the
-- security definer functions below, which check the caller first, touch it.
alter table gear.invite enable row level security;
revoke all on table gear.invite from public, anon, authenticated;
grant all on table gear.invite to service_role;

-- First-time setup for the signed-in caller: uses up a valid invite and
-- creates their settings row, in one transaction. An app admin may pass no
-- code. Someone already set up gets nothing done and uses up no invite.
-- Every refusal is 42501, with one message, so a code can't be probed.
create function gear.redeem_invite(p_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_invite_id int;
begin
  if auth.uid() is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  -- One setup at a time per person, so two tabs can't use up two invites.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('gear.redeem_invite:' || auth.uid()::text, 0));
  if exists (select 1 from gear.profile_setting s where s.profile_id = auth.uid()) then
    return;
  end if;
  if pg_catalog.btrim(coalesce(p_code, '')) = '' then
    if not forge_private.is_app_admin() then
      raise exception 'GearForge is invite-only during the beta' using errcode = '42501';
    end if;
  else
    update gear.invite i
    set used_by = auth.uid(), used_at = pg_catalog.now()
    where i.code = pg_catalog.btrim(p_code) and i.used_at is null and i.revoked_at is null
    returning i.id into v_invite_id;
    if v_invite_id is null then
      raise exception 'GearForge is invite-only during the beta' using errcode = '42501';
    end if;
  end if;
  insert into gear.profile_setting (profile_id) values (auth.uid());
end;
$$;
revoke execute on function gear.redeem_invite(text) from public, anon;
grant execute on function gear.redeem_invite(text) to authenticated;

-- Admin: a new invite. Returns its code, 22 URL-safe characters from 16
-- random bytes; the app builds the link from it.
create function gear.admin_create_invite(p_note text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_code text;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  v_code := pg_catalog.translate(
    pg_catalog.rtrim(pg_catalog.encode(extensions.gen_random_bytes(16), 'base64'), '='), '+/', '-_');
  insert into gear.invite (code, note, created_by)
  values (v_code, nullif(pg_catalog.btrim(p_note), ''), auth.uid());
  return v_code;
end;
$$;
revoke execute on function gear.admin_create_invite(text) from public, anon;
grant execute on function gear.admin_create_invite(text) to authenticated;

-- Admin: every invite, newest first. The code is shown only while the
-- invite is pending: once used or revoked it is no use to anyone.
create function gear.admin_list_invites()
returns table (
  invite_id int,
  code text,
  note text,
  status text,
  created_at timestamptz,
  created_by_name text,
  used_at timestamptz,
  used_by_email text,
  revoked_at timestamptz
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  return query
  select i.id,
         case when i.used_at is null and i.revoked_at is null then i.code end,
         i.note,
         case when i.used_at is not null then 'used' when i.revoked_at is not null then 'revoked' else 'pending' end,
         i.created_at,
         cp.display_name,
         i.used_at,
         uu.email::text,
         i.revoked_at
  from gear.invite i
  left join public.profile cp on cp.id = i.created_by
  left join auth.users uu on uu.id = i.used_by
  order by i.created_at desc, i.id desc;
end;
$$;
revoke execute on function gear.admin_list_invites() from public, anon;
grant execute on function gear.admin_list_invites() to authenticated;

-- Admin: revoke a pending invite. A used or revoked one can't be.
create function gear.admin_revoke_invite(p_invite_id int)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  update gear.invite i set revoked_at = pg_catalog.now()
  where i.id = p_invite_id and i.used_at is null and i.revoked_at is null;
  if not found then
    raise exception 'there is no pending invite %', p_invite_id using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_revoke_invite(int) from public, anon;
grant execute on function gear.admin_revoke_invite(int) to authenticated;
~~~

Create `supabase/tests/01100_profile_setting.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- gear.profile_setting: your own row only (spec sections 6 and 13).
-- Pat and Sam are two people in separate households.
-- v1.1 (spec 2026-11-21, section 4): nobody inserts their own row any more;
-- first-time setup goes through gear.redeem_invite() (01500), so the rows
-- here are made by the owner, as the function would make them. Test 4 is
-- now that refusal; every other test is v1's.
begin;
select plan(19);

select tests.create_user('ps-pat@example.test') as pat \gset
select tests.create_user('ps-sam@example.test') as sam \gset

select has_table('gear', 'profile_setting', 'gear.profile_setting exists');
select col_default_is('gear', 'profile_setting', 'weight_unit', 'imperial', 'the weight unit defaults to imperial');

-- Pat creates and changes his own row through the API.
select tests.authenticate_as(:'pat'::uuid);
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 0::bigint,
  'before setup there is no row, which the app reads as the defaults');
select throws_ok(format($$insert into gear.profile_setting (profile_id) values (%L)$$, :'pat'), '42501', null,
  'a person cannot insert their own setting (setup goes through gear.redeem_invite)');
select tests.clear_authentication();
insert into gear.profile_setting (profile_id) values (:'pat'::uuid);
select tests.authenticate_as(:'pat'::uuid);
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'imperial', 'and gets imperial by default');
select throws_ok($$update gear.profile_setting set weight_unit = 'stones'$$, '23514', null, 'a weight unit other than metric or imperial is rejected');
update gear.profile_setting set weight_unit = 'metric' where profile_id = :'pat'::uuid;
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric', 'a person changes their own unit');
select has_trigger('gear', 'profile_setting', 'profile_setting_touch_updated_at', 'a change touches updated_at (the touch trigger)');
select throws_ok(format($$insert into gear.profile_setting (profile_id) values (%L)$$, :'sam'), '42501', null,
  'a person cannot create a setting for someone else');
select throws_ok(format($$update gear.profile_setting set profile_id = %L$$, :'sam'), '42501', null,
  'profile_id cannot be changed (no update grant)');
select throws_ok($$delete from gear.profile_setting$$, '42501', null, 'a setting cannot be deleted through the API');

-- Isolation: Sam can neither see nor change Pat's row.
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from gear.profile_setting), 0::bigint, 'another person reads no setting rows');
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 0::bigint,
  'another person cannot read a setting by its profile id');
update gear.profile_setting set weight_unit = 'imperial' where profile_id = :'pat'::uuid;
select tests.clear_authentication();
insert into gear.profile_setting (profile_id, weight_unit) values (:'sam'::uuid, 'imperial');
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric',
  'another person''s update changes nothing');
-- An update with no where clause reaches every row the update policy allows
-- (PostgREST refuses one, but SQL callers don't), so this guards the update
-- policy itself, not only the read policy.
select tests.authenticate_as(:'sam'::uuid);
update gear.profile_setting set weight_unit = 'imperial';
select tests.clear_authentication();
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric',
  'an update with no where clause changes only the caller''s own row');
select is((select count(*) from gear.profile_setting where profile_id in (:'pat'::uuid, :'sam'::uuid)), 2::bigint,
  'each person has exactly their own row');

-- anon gets nothing.
select tests.authenticate_as_anon();
select throws_ok($$select count(*) from gear.profile_setting$$, '42501', null, 'anon cannot read gear');
select tests.clear_authentication();

-- Deleting the account removes the setting (cascade through public.profile).
delete from auth.users where id = :'sam'::uuid;
select is((select count(*) from gear.profile_setting where profile_id = :'sam'::uuid), 0::bigint,
  'deleting the account deletes its setting');
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 1::bigint,
  'and leaves everyone else''s');

select * from finish();
rollback;
~~~

- [x] **Step 3: Write `supabase/tests/01500_invite.test.sql`**

Create `supabase/tests/01500_invite.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, sections 3, 4 and 7): invites and the beta gate on
-- first-time setup. Ada is an app admin; Pat, Sam and Kim are new people
-- with no settings row yet.
begin;
select plan(29);

select tests.create_user('in-ada@example.test') as ada \gset
select tests.create_user('in-pat@example.test') as pat \gset
select tests.create_user('in-sam@example.test') as sam \gset
select tests.create_user('in-kim@example.test') as kim \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid);

select has_table('gear', 'invite', 'gear.invite exists');
select is(
  (select array_agg(p.privilege_type::text order by p.privilege_type collate "C")
   from information_schema.role_table_grants p
   where p.table_schema = 'gear' and p.table_name = 'invite' and p.grantee in ('anon', 'authenticated', 'PUBLIC')),
  null, 'no client role has any grant on gear.invite');

-- An admin creates invites.
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_create_invite('TEST for Pat') as code_pat \gset
select gear.admin_create_invite('TEST for Sam') as code_sam \gset
select gear.admin_create_invite('  ') as code_blank \gset
select ok(:'code_pat' ~ '^[A-Za-z0-9_-]{22}$', 'an invite code is 22 URL-safe characters');
select isnt(:'code_pat'::text, :'code_sam'::text, 'each invite gets its own code');
select results_eq(
  format($$select status, code, note from gear.admin_list_invites() where code in (%L, %L) order by note collate "C"$$,
         :'code_pat', :'code_sam'),
  format($$values ('pending'::text, %L::text, 'TEST for Pat'::text), ('pending', %L, 'TEST for Sam')$$,
         :'code_pat', :'code_sam'),
  'a new invite is pending, and the admin sees its code and note');
select is((select i.note from gear.admin_list_invites() i where i.code = :'code_blank'), null,
  'a blank note is stored as no note');
select tests.clear_authentication();
select id as invite_pat from gear.invite where code = :'code_pat' \gset
select id as invite_sam from gear.invite where code = :'code_sam' \gset

-- Nobody else can create, list or revoke invites, or read the table.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_create_invite('TEST sneaky')$$, '42501', null, 'a non-admin cannot create an invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', null, 'a non-admin cannot list invites');
select throws_ok(format($$select gear.admin_revoke_invite(%s)$$, :invite_sam),
  '42501', null, 'a non-admin cannot revoke an invite');
select throws_ok($$select count(*) from gear.invite$$, '42501', null, 'a non-admin cannot read gear.invite');
select throws_ok(format($$update gear.invite set used_at = now() where code = %L$$, :'code_sam'), '42501', null,
  'a non-admin cannot mark an invite used by hand');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select throws_ok($$select gear.admin_create_invite('TEST anon')$$, '42501', null, 'anon cannot create an invite');
select throws_ok($$select gear.redeem_invite('x')$$, '42501', null, 'anon cannot redeem an invite');
select tests.clear_authentication();

-- Setup needs a valid invite.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.redeem_invite(null)$$, '42501', null, 'setup without an invite fails for a non-admin');
select throws_ok($$select gear.redeem_invite('')$$, '42501', null, 'and so does an empty code');
select throws_ok($$select gear.redeem_invite('AAAAAAAAAAAAAAAAAAAAAA')$$, '42501', null, 'a bad code fails');
select lives_ok(format($$select gear.redeem_invite(%L)$$, :'code_pat'), 'a valid code sets the person up');
select tests.clear_authentication();
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 1::bigint,
  'redeeming created the person''s settings row');
select is((select used_by::text || ',' || (used_at is not null) from gear.invite where code = :'code_pat'),
  :'pat' || ',true', 'the invite is marked used, by that person');

-- Single use.
select tests.authenticate_as(:'sam'::uuid);
select throws_ok(format($$select gear.redeem_invite(%L)$$, :'code_pat'), '42501', null, 'a used invite fails for anyone else');
select tests.clear_authentication();
select is((select count(*) from gear.profile_setting where profile_id = :'sam'::uuid), 0::bigint,
  'and sets nobody up');

-- Someone already set up uses up nothing.
select tests.authenticate_as(:'pat'::uuid);
select lives_ok(format($$select gear.redeem_invite(%L)$$, :'code_sam'), 'redeeming again once set up does nothing');
select tests.clear_authentication();
select is((select used_at from gear.invite where code = :'code_sam'), null, 'and leaves the other invite pending');

-- Revoked invites fail.
select tests.authenticate_as(:'ada'::uuid);
select lives_ok(format($$select gear.admin_revoke_invite(%s)$$, :invite_sam),
  'an admin revokes a pending invite');
select throws_ok(format($$select gear.admin_revoke_invite(%s)$$, :invite_pat),
  '22023', null, 'a used invite cannot be revoked');
select results_eq(
  format($$select status, coalesce(code, '-'), coalesce(used_by_email, '-') from gear.admin_list_invites()
           where invite_id in (%s, %s) order by note collate "C"$$, :invite_pat, :invite_sam),
  $$values ('used'::text, '-'::text, 'in-pat@example.test'::text), ('revoked', '-', '-')$$,
  'once used or revoked, the code is no longer shown, and a used invite shows who used it');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select throws_ok(format($$select gear.redeem_invite(%L)$$, :'code_sam'), '42501', null, 'a revoked invite fails');
select tests.clear_authentication();

-- An admin may set up without a code.
update public.profile set is_admin = true where id = :'kim'::uuid;
select tests.authenticate_as(:'kim'::uuid);
select lives_ok($$select gear.redeem_invite(null)$$, 'an admin sets up without an invite');
select tests.clear_authentication();
select is((select count(*) from gear.profile_setting where profile_id = :'kim'::uuid), 1::bigint,
  'and gets a settings row');

select * from finish();
rollback;
~~~

- [x] **Step 4: Write `supabase/migrations/20261121000200_create_admin_users.sql`**

Create `supabase/migrations/20261121000200_create_admin_users.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, sections 3, 4 and 6): the admin's user list, the
-- report, and making someone an admin or suspending them.
--
-- Privacy: these functions return who people are (email, display name),
-- which apps they use, their flags, dates and counts. They never return the
-- name or contents of anyone's items, kits or trips (01800 checks every
-- result column).

-- Everyone who uses GearForge (has finished setup: a gear.profile_setting
-- row), one row each, by email. Counts cover the households they belong to,
-- archived rows included. last_change_at is the newest created_at or
-- updated_at across those items and lists. (Which other apps a person uses
-- is left out of v1.1: decisions file, D2.)
create function gear.admin_users()
returns table (
  profile_id uuid,
  email text,
  display_name text,
  is_admin boolean,
  is_suspended boolean,
  created_at timestamptz,
  last_sign_in_at timestamptz,
  item_count int,
  kit_count int,
  trip_count int,
  last_change_at timestamptz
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  return query
  select p.id,
         u.email::text,
         p.display_name,
         p.is_admin,
         s.is_suspended,
         u.created_at,
         u.last_sign_in_at,
         (select count(*)::int from forge.item i
          where i.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)),
         (select count(*)::int from forge.collection c join forge.collection_type t on t.id = c.collection_type_id
          where t.key = 'kit'
            and c.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)),
         (select count(*)::int from forge.collection c join forge.collection_type t on t.id = c.collection_type_id
          where t.key = 'trip'
            and c.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)),
         greatest(
           (select max(greatest(i.created_at, i.updated_at)) from forge.item i
            where i.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)),
           (select max(greatest(c.created_at, c.updated_at)) from forge.collection c
            where c.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)))
  from gear.profile_setting s
  join public.profile p on p.id = s.profile_id
  join auth.users u on u.id = p.id
  order by u.email collate "C", p.id;
end;
$$;
revoke execute on function gear.admin_users() from public, anon;
grant execute on function gear.admin_users() to authenticated;

-- The report's totals (spec section 6), one row. The people figures come
-- from gear.admin_users(): active means signed in within the last 7 or 30
-- days. Items, kits and trips are counted once per household, across the
-- households that have at least one GearForge user, so a household shared by
-- two people is not counted twice. The per-person grid is gear.admin_users().
create function gear.admin_report()
returns table (
  gear_user_count int,
  active_7_day_count int,
  active_30_day_count int,
  suspended_count int,
  admin_count int,
  invite_pending_count int,
  invite_used_count int,
  item_count int,
  kit_count int,
  trip_count int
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  return query
  select count(*)::int,
         (count(*) filter (where a.last_sign_in_at >= pg_catalog.now() - interval '7 days'))::int,
         (count(*) filter (where a.last_sign_in_at >= pg_catalog.now() - interval '30 days'))::int,
         (count(*) filter (where a.is_suspended))::int,
         (count(*) filter (where a.is_admin))::int,
         (select count(*)::int from gear.invite i where i.used_at is null and i.revoked_at is null),
         (select count(*)::int from gear.invite i where i.used_at is not null),
         (select count(*)::int from forge.item i
          where i.household_id in (select m.household_id from forge.household_member m
                                   join gear.profile_setting s on s.profile_id = m.profile_id)),
         (select count(*)::int from forge.collection c join forge.collection_type t on t.id = c.collection_type_id
          where t.key = 'kit'
            and c.household_id in (select m.household_id from forge.household_member m
                                   join gear.profile_setting s on s.profile_id = m.profile_id)),
         (select count(*)::int from forge.collection c join forge.collection_type t on t.id = c.collection_type_id
          where t.key = 'trip'
            and c.household_id in (select m.household_id from forge.household_member m
                                   join gear.profile_setting s on s.profile_id = m.profile_id))
  from gear.admin_users() a;
end;
$$;
revoke execute on function gear.admin_report() from public, anon;
grant execute on function gear.admin_report() to authenticated;

-- Make someone an admin, or remove it. public.profile.is_admin is ForgeDB's
-- one admin flag, so this also decides who may write the vocabulary. Nobody
-- can leave the project with no admin, and an admin can't remove their own
-- flag (another admin must). A suspended person can't be made an admin
-- (unsuspend them first), so nobody is ever both (decisions file, D25). One
-- change at a time, with gear.admin_set_suspended, so two admins can't undo
-- each other's guards at the same moment.
create function gear.admin_set_admin(p_profile_id uuid, p_is_admin boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if p_is_admin is null then
    raise exception 'p_is_admin must be true or false' using errcode = '22023';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('gear.admin_set_admin', 0));
  -- Asked again after the lock: another admin may have just removed ours.
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if not exists (select 1 from public.profile p where p.id = p_profile_id) then
    raise exception 'there is no person %', p_profile_id using errcode = '22023';
  end if;
  if not p_is_admin
     and not exists (select 1 from public.profile p where p.is_admin and p.id <> p_profile_id) then
    raise exception 'the last admin can''t be removed' using errcode = '23514';
  end if;
  if not p_is_admin and p_profile_id = auth.uid() then
    raise exception 'you can''t remove your own admin flag; ask another admin' using errcode = '42501';
  end if;
  if p_is_admin and exists (select 1 from gear.profile_setting s where s.profile_id = p_profile_id and s.is_suspended) then
    raise exception 'a suspended person can''t be made an admin; unsuspend them first' using errcode = '23514';
  end if;
  update public.profile p set is_admin = p_is_admin where p.id = p_profile_id;
end;
$$;
revoke execute on function gear.admin_set_admin(uuid, boolean) from public, anon;
grant execute on function gear.admin_set_admin(uuid, boolean) to authenticated;

-- Suspend or unsuspend someone in GearForge. Only a GearForge user (one with
-- a settings row) can be, never the caller themselves, and never an admin:
-- remove their admin flag first (decisions file, D25), because ForgeDB's own
-- vocabulary policies ignore suspend. It takes gear.admin_set_admin's lock
-- and asks again after it, so a "make admin" and a "suspend" of the same
-- person, at the same moment, can't both succeed.
create function gear.admin_set_suspended(p_profile_id uuid, p_is_suspended boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if p_is_suspended is null then
    raise exception 'p_is_suspended must be true or false' using errcode = '22023';
  end if;
  if p_profile_id = auth.uid() then
    raise exception 'you can''t suspend or unsuspend yourself' using errcode = '42501';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('gear.admin_set_admin', 0));
  -- Asked again after the lock: another admin may have just changed ours.
  if not forge_private.is_app_admin() or gear.is_caller_suspended() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if p_is_suspended and exists (select 1 from public.profile p where p.id = p_profile_id and p.is_admin) then
    raise exception 'an admin can''t be suspended; remove their admin flag first' using errcode = '23514';
  end if;
  update gear.profile_setting s set is_suspended = p_is_suspended where s.profile_id = p_profile_id;
  if not found then
    raise exception 'person % doesn''t use GearForge', p_profile_id using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_set_suspended(uuid, boolean) from public, anon;
grant execute on function gear.admin_set_suspended(uuid, boolean) to authenticated;
~~~

- [x] **Step 5: Write `supabase/migrations/20261121000300_create_admin_types.sql`**

Create `supabase/migrations/20261121000300_create_admin_types.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, sections 3 and 4): an admin adds and renames gear
-- types. A new type's key comes from its name ('Bear canister' becomes
-- 'bear_canister') and never changes; rename changes only the name. A new
-- type offers the standard four item traits, like every starting type
-- (20261117000200). There is no delete.

-- Every type, by name, with how many items (everyone's) have it as their
-- main type. Counts only: never an item's name.
create function gear.admin_list_types()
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  return query
  select t.key,
         t.name,
         (select count(*)::int from forge.item_type it where it.type_id = t.id and it.is_primary)
  from forge.type t
  order by t.name collate "C", t.key collate "C";
end;
$$;
revoke execute on function gear.admin_list_types() from public, anon;
grant execute on function gear.admin_list_types() to authenticated;

-- Adds a type and returns its key. Refused (22023) when the name is blank or
-- gives no key that starts with a letter, and (23505) when the key is taken.
create function gear.admin_add_type(p_name text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
  v_key text;
  v_type_id int;
  v_traits int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a type name has 1 to 60 characters' using errcode = '22023';
  end if;
  v_key := pg_catalog.btrim(pg_catalog.regexp_replace(pg_catalog.lower(v_name), '[^a-z0-9]+', '_', 'g'), '_');
  if v_key !~ '^[a-z][a-z0-9_]*$' then
    raise exception 'a type name must start with a letter (a to z)' using errcode = '22023';
  end if;
  if exists (select 1 from forge.type t where t.key = v_key) then
    raise exception 'there is already a type with the key %', v_key using errcode = '23505';
  end if;
  insert into forge.type (key, name) values (v_key, v_name) returning id into v_type_id;
  insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
  select v_type_id, tr.id, false, v.sort_order
  from (values ('weight', 1), ('brand', 2), ('model', 3), ('consumable', 4)) as v (trait_key, sort_order)
  join forge.trait tr on tr.key = v.trait_key;
  get diagnostics v_traits = row_count;
  if v_traits <> 4 then
    raise exception 'the standard item traits are missing' using errcode = '22023';
  end if;
  return v_key;
end;
$$;
revoke execute on function gear.admin_add_type(text) from public, anon;
grant execute on function gear.admin_add_type(text) to authenticated;

-- Renames a type. Its key, and every item that has it, stay as they are.
create function gear.admin_rename_type(p_key text, p_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a type name has 1 to 60 characters' using errcode = '22023';
  end if;
  update forge.type t set name = v_name where t.key = p_key;
  if not found then
    raise exception 'there is no type %', p_key using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_rename_type(text, text) from public, anon;
grant execute on function gear.admin_rename_type(text, text) to authenticated;
~~~

- [x] **Step 6: Write `supabase/migrations/20261121000400_refuse_suspended_callers.sql`, and replace `01300` and `01400`**

The v1 functions' signatures, attributes, grants and queries stay exactly as they are; each gains two checks first: not suspended, and set up (a settings row; decisions file, D26). `gear.list_contents` and `gear.list_weight` become `plpgsql` so they can raise. v1's `01300_list_contents.test.sql` and `01400_save_item.test.sql` call these functions as test users with no settings row, so they land in this step with one fixture statement added (the owner sets both users up, as setup would) and nothing else changed (Global Constraints 4).

Create `supabase/migrations/20261121000400_refuse_suspended_callers.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, section 3): GearForge's own functions refuse a
-- suspended caller, and a caller who never finished setup (no settings row,
-- so no invite: decisions file, D26), both 42501. gear.list_contents,
-- gear.list_weight and gear.save_item are replaced with the same signatures,
-- attributes and grants (create or replace keeps the grants) and the same
-- bodies, plus those two checks first. The two list functions become plpgsql
-- only so that they can raise; their queries are v1's. The v1 migrations
-- (20261117000300, 20261117000400) are never edited.

create or replace function gear.list_contents(p_collection_id int)
returns table (
  item_id int,
  item_name text,
  type_key text,
  type_name text,
  via_collection_id int,
  path text,
  quantity int,
  weight_g numeric,
  line_weight_g numeric,
  is_worn boolean,
  is_consumable boolean,
  checked_at timestamptz
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  return query
    select cc.item_id,
           cc.item_name,
           ty.key,
           ty.name,
           cc.via_collection_id,
           cc.path,
           ic.quantity,
           w.value_num,
           w.value_num * ic.quantity,
           coalesce(worn.value_bool, false),
           coalesce(cons.value_bool, false),
           cc.checked_at
    from forge.collection_contents(p_collection_id) cc
    join forge.item_collection ic
      on ic.item_id = cc.item_id and ic.collection_id = cc.via_collection_id
    left join forge.item_type it on it.item_id = cc.item_id and it.is_primary
    left join forge.type ty on ty.id = it.type_id
    left join forge.item_trait w
      on w.item_id = cc.item_id and w.trait_id = (select t.id from forge.trait t where t.key = 'weight')
    left join forge.item_trait cons
      on cons.item_id = cc.item_id and cons.trait_id = (select t.id from forge.trait t where t.key = 'consumable')
    left join forge.item_collection_trait worn
      on worn.item_id = ic.item_id and worn.collection_id = ic.collection_id
     and worn.trait_id = (select t.id from forge.trait t where t.key = 'worn');
end;
$$;

create or replace function gear.list_weight(p_collection_id int)
returns table (
  total_g numeric,
  base_g numeric,
  worn_g numeric,
  consumable_g numeric,
  item_count int,
  checked_count int,
  unweighed_count int
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  return query
    select coalesce(sum(c.line_weight_g), 0),
           coalesce(sum(c.line_weight_g), 0)
             - coalesce(sum(c.line_weight_g) filter (where c.is_worn), 0)
             - coalesce(sum(c.line_weight_g) filter (where c.is_consumable and not c.is_worn), 0),
           coalesce(sum(c.line_weight_g) filter (where c.is_worn), 0),
           coalesce(sum(c.line_weight_g) filter (where c.is_consumable and not c.is_worn), 0),
           count(*)::int,
           count(c.checked_at)::int,
           (count(*) filter (where c.weight_g is null))::int
    from gear.list_contents(p_collection_id) c
    having exists (select 1 from forge.collection k where k.id = p_collection_id);
end;
$$;

create or replace function gear.save_item(p_name text, p_type_key text, p_values jsonb default '{}', p_item_id int default null)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int := p_item_id;
  v_type_id int;
  v_values jsonb := coalesce(p_values, '{}');
  v_key text;
  v_trait record;
  v_text text;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  select t.id into v_type_id from forge.type t where t.key = p_type_key;
  if v_type_id is null then
    raise exception 'there is no type %', p_type_key using errcode = '22023';
  end if;
  if pg_catalog.jsonb_typeof(v_values) <> 'object' then
    raise exception 'p_values must be a JSON object' using errcode = '22023';
  end if;
  for v_key in select pg_catalog.jsonb_object_keys(v_values) loop
    if not exists (select 1 from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
                   where tt.type_id = v_type_id and tr.key = v_key) then
      raise exception 'type % has no trait %', p_type_key, v_key using errcode = '22023';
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
  insert into forge.item_type (item_id, type_id, is_primary) values (v_item_id, v_type_id, true);

  for v_trait in
    select tr.id, tr.data_type, v_values -> tr.key as value
    from forge.type_trait tt
    join forge.trait tr on tr.id = tt.trait_id
    where tt.type_id = v_type_id and v_values ? tr.key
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
~~~

Create `supabase/tests/01300_list_contents.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- gear.list_contents and gear.list_weight (spec sections 6, 7 and 13).
-- Fixture, built by Pat through the API: Base kit B (tent; rain jacket x2;
-- stove), Cook kit C (stove x3; Fuel bag F nested inside it), Fuel bag F
-- (fuel canister x2, consumable; lighter with no weight). Trip T links B and
-- C and has trip-only entries: the rain jacket (x1, worn: it overrides B's
-- entry), food (consumable) and a snack (consumable and worn). Trip T2 links
-- B only. Sam is another household. B is made before C, so the stove's two
-- equally short routes go to B (lower collection id).
begin;
select plan(24);

select tests.create_user('lc-pat@example.test') as pat \gset
select tests.create_user('lc-sam@example.test') as sam \gset
-- v1.1: the gear functions serve only people who have finished setup (a
-- settings row), so both are set up here, by the owner, as setup would.
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid);
create temporary table k as
  select (select id from forge.collection_type where key = 'kit') as kit,
         (select id from forge.collection_type where key = 'trip') as trip,
         (select id from forge.trait where key = 'weight') as weight,
         (select id from forge.trait where key = 'consumable') as consumable,
         (select id from forge.trait where key = 'worn') as worn;
grant select on k to authenticated;

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
insert into forge.collection (collection_type_id, name) select kit, 'TEST Base kit' from k returning id as b \gset
insert into forge.collection (collection_type_id, name) select kit, 'TEST Cook kit' from k returning id as c \gset
insert into forge.collection (collection_type_id, name) select kit, 'TEST Fuel bag' from k returning id as f \gset
insert into forge.collection (collection_type_id, name) select trip, 'TEST Trip' from k returning id as t \gset
insert into forge.collection (collection_type_id, name) select trip, 'TEST Other trip' from k returning id as t2 \gset

insert into forge.item (name) values ('TEST tent') returning id as tent \gset
insert into forge.item (name) values ('TEST rain jacket') returning id as jacket \gset
insert into forge.item (name) values ('TEST stove') returning id as stove \gset
insert into forge.item (name) values ('TEST fuel canister') returning id as fuel \gset
insert into forge.item (name) values ('TEST lighter') returning id as lighter \gset
insert into forge.item (name) values ('TEST food') returning id as food \gset
insert into forge.item (name) values ('TEST snack') returning id as snack \gset

insert into forge.item_type (item_id, type_id, is_primary)
select v.item_id, ty.id, true
from (values (:tent, 'tent'), (:jacket, 'rain_gear'), (:stove, 'stove'), (:fuel, 'fuel'),
             (:lighter, 'other'), (:food, 'food'), (:snack, 'food')) as v (item_id, type_key)
join forge.type ty on ty.key = v.type_key;
insert into forge.item_trait (item_id, trait_id, value_num)
select v.item_id, k.weight, v.grams from k,
  (values (:tent, 1640), (:jacket, 310), (:stove, 85), (:fuel, 180), (:food, 900), (:snack, 100)) as v (item_id, grams);
insert into forge.item_trait (item_id, trait_id, value_bool)
select v.item_id, k.consumable, true from k, (values (:fuel), (:food), (:snack)) as v (item_id);

insert into forge.item_collection (item_id, collection_id, quantity) values
  (:tent, :b, 1), (:jacket, :b, 2), (:stove, :b, 1),
  (:stove, :c, 3),
  (:fuel, :f, 2), (:lighter, :f, 1),
  (:jacket, :t, 1), (:food, :t, 1), (:snack, :t, 1);
insert into forge.collection_member (parent_collection_id, child_collection_id) values
  (:c, :f), (:t, :b), (:t, :c), (:t2, :b);
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool)
select v.item_id, :t, k.worn, true from k, (values (:jacket), (:snack)) as v (item_id);

-- Contents: one row per item, with the entry it is reached by.
select results_eq(
  format($$select item_name, type_key, case via_collection_id when %s then 'trip' when %s then 'base' when %s then 'cook' when %s then 'fuel' end,
                  path, quantity, weight_g, line_weight_g, is_worn, is_consumable
           from gear.list_contents(%s) order by item_name collate "C"$$, :t, :b, :c, :f, :t),
  $$values
    ('TEST food'::text, 'food'::text, 'trip'::text, ''::text, 1, 900::numeric, 900::numeric, false, true),
    ('TEST fuel canister', 'fuel', 'fuel', 'TEST Fuel bag', 2, 180, 360, false, true),
    ('TEST lighter', 'other', 'fuel', 'TEST Fuel bag', 1, null, null, false, false),
    ('TEST rain jacket', 'rain_gear', 'trip', '', 1, 310, 310, true, false),
    ('TEST snack', 'food', 'trip', '', 1, 100, 100, true, true),
    ('TEST stove', 'stove', 'base', 'TEST Base kit', 1, 85, 85, false, false),
    ('TEST tent', 'tent', 'base', 'TEST Base kit', 1, 1640, 1640, false, false)$$,
  'a trip lists every item once, with its entry''s quantity, path and flags');
select is((select type_name from gear.list_contents(:t) where item_id = :jacket), 'Rain gear', 'type_name is the primary type''s name');
select is((select count(*) from gear.list_contents(:t) where item_id = :jacket), 1::bigint,
  'override: an item in a kit and on the trip appears once');
select is((select quantity::text || ',' || is_worn::text from gear.list_contents(:t) where item_id = :jacket), '1,true',
  'override: the trip''s own quantity and worn setting win over the kit''s');
select is((select quantity::text || ',' || is_worn::text from gear.list_contents(:b) where item_id = :jacket), '2,false',
  'and the kit itself keeps its own entry');
select is((select via_collection_id from gear.list_contents(:t) where item_id = :stove), :b,
  'an item in two kits on one trip shows once, under the kit with the lower id');
select is((select string_agg(item_name, ',' order by item_name collate "C") || '|' || string_agg(quantity::text, ',' order by item_name collate "C")
           from gear.list_contents(:c)), 'TEST fuel canister,TEST lighter,TEST stove|2,1,3',
  'a kit lists its own items and its nested kit''s, with their quantities');
select is((select count(*) from gear.list_contents(:t) where checked_at is not null), 0::bigint, 'nothing is ticked yet');

-- Totals, by hand: total 1640 + 310 + 85 + 360 + 900 + 100 = 3395; worn 310 + 100 = 410;
-- consumable 360 + 900 = 1260 (the worn snack counts as worn only); base 3395 - 410 - 1260 = 1725.
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :t),
  $$values (3395::numeric, 1725::numeric, 410::numeric, 1260::numeric, 7, 0, 1)$$,
  'the trip''s totals match the hand-computed ones, with a worn consumable counted as worn only');
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :c),
  $$values (615::numeric, 255::numeric, 0::numeric, 360::numeric, 3, 0, 1)$$,
  'a kit''s totals: 85 x 3 + 180 x 2, with the canisters consumable');
select is((select total_g from gear.list_weight(:t)), (select sum(line_weight_g) from gear.list_contents(:t)),
  'the total always matches the list');
insert into forge.collection (collection_type_id, name) select kit, 'TEST Empty kit' from k returning id as e \gset
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :e),
  $$values (0::numeric, 0::numeric, 0::numeric, 0::numeric, 0, 0, 0)$$,
  'an empty kit has one row of zeros');

-- Check-off is per trip: both trips use the base kit.
select forge.set_item_checked(:t, :tent, true);
select forge.set_item_checked(:t, :jacket, true);
select is((select checked_count from gear.list_weight(:t)), 2, 'ticking on a trip counts on that trip');
select is((select checked_count from gear.list_weight(:t2)), 0, 'and not on another trip that uses the same kit');
select ok((select checked_at is not null from gear.list_contents(:t) where item_id = :tent), 'list_contents shows the tick time');
select is((select count(*) from gear.list_contents(:b) where checked_at is not null), 0::bigint, 'the kit itself shows no ticks');

-- Isolation: another household gets nothing, even with the right ids.
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from gear.list_contents(:t)), 0::bigint, 'another household gets no rows from list_contents');
select is((select count(*) from gear.list_weight(:t)), 0::bigint, 'and no row from list_weight');
select is((select count(*) from gear.list_weight(:e)), 0::bigint, 'not even for an empty kit');
select tests.authenticate_as_anon();
select throws_ok(format('select * from gear.list_contents(%s)', :t), '42501', null, 'anon cannot call list_contents');
select throws_ok(format('select * from gear.list_weight(%s)', :t), '42501', null, 'anon cannot call list_weight');

-- Archiving drops an item or a kit from every trip's contents and totals.
select tests.authenticate_as(:'pat'::uuid);
update forge.item set is_active = false where id = :lighter;
select is((select item_count::text || ',' || unweighed_count::text from gear.list_weight(:t)), '6,0',
  'an archived item drops out of the trip and its counts');
update forge.collection set is_active = false where id = :c;
select is((select string_agg(item_name, ',' order by item_name collate "C") from gear.list_contents(:t)),
  'TEST food,TEST rain jacket,TEST snack,TEST stove,TEST tent',
  'an archived kit drops out with its nested kit (the stove stays, through the base kit)');
select is((select total_g from gear.list_weight(:t)), 3035::numeric, 'and the totals follow (3395 - 360)');
select tests.clear_authentication();

select * from finish();
rollback;
~~~

Create `supabase/tests/01400_save_item.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- gear.save_item: one transaction, under the caller's row level security.
-- Pat saves his own items; Sam is another household.
begin;
select plan(18);

select tests.create_user('si-pat@example.test') as pat \gset
select tests.create_user('si-sam@example.test') as sam \gset
-- v1.1: the gear functions serve only people who have finished setup (a
-- settings row), so both are set up here, by the owner, as setup would.
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid);
create temporary view saved as
  select i.id, i.name, ty.key as type_key,
         (select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_bool::text, v.value_date::text), ','
                            order by tr.key collate "C")
          from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = i.id) as traits
  from forge.item i
  left join forge.item_type it on it.item_id = i.id and it.is_primary
  left join forge.type ty on ty.id = it.type_id;
grant select on saved to authenticated;

select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam stove', 'stove', '{"weight": 85}') as sam_item \gset
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile() as pat_household \gset

-- A new item: name, primary type and trait values, in the caller's household.
select gear.save_item('TEST canteen', 'water_container', '{"weight": 354, "brand": " Nalgene ", "model": "", "consumable": false}') as item \gset
select is((select name || '|' || type_key || '|' || traits from saved where id = :item),
  'TEST canteen|water_container|brand=Nalgene,weight=354',
  'a new item gets its type and its values; an empty string and false store no row; text is trimmed');
select is((select household_id from forge.item where id = :item), :pat_household, 'a new item goes to the caller''s default household');
select is((select created_by from forge.item where id = :item), :'pat'::uuid, 'and is stamped with the caller');
select is((select count(*) from forge.item_type where item_id = :item and is_primary), 1::bigint, 'it has one primary type');

-- Saving again replaces the name, the type and every value.
select is(gear.save_item('TEST water', 'water', '{"weight": 1000, "consumable": true}', :item), :item, 'saving an item returns its id');
select is((select name || '|' || type_key || '|' || traits from saved where id = :item),
  'TEST water|water|consumable=true,weight=1000', 'a save replaces the name, the type and all the values (the brand is gone)');
select is((select count(*) from forge.item_type where item_id = :item), 1::bigint, 'the old type is gone, not kept beside the new one');
select gear.save_item('TEST water', 'water', '{"weight": 1000, "consumable": false}', :item);
select is((select traits from saved where id = :item), 'weight=1000', 'false removes a boolean value');

-- A bad value rolls the whole save back.
select throws_ok(format($$select gear.save_item('TEST renamed', 'tent', '{"weight": "heavy"}', %s)$$, :item), '22P02', null,
  'a weight that is not a number is refused');
select is((select name || '|' || type_key || '|' || traits from saved where id = :item), 'TEST water|water|weight=1000',
  'and nothing of that save is kept: not the name, the type or the values');
select throws_ok($$select gear.save_item('TEST tarp', 'no_such_type', '{}')$$, '22023', null, 'an unknown type is refused');
select throws_ok($$select gear.save_item('TEST tarp', 'tarp', '{"worn": true}')$$, '22023', null,
  'a trait the type doesn''t offer is refused (worn belongs to list entries)');
select throws_ok($$select gear.save_item('  ', 'tarp', '{}')$$, '23514', null, 'an empty name is refused');
select is((select count(*) from forge.item where name like 'TEST tarp%' or btrim(name) = ''), 0::bigint, 'and the refused new items were not created');

-- Another household's item: refused before anything changes.
select throws_ok(format($$select gear.save_item('TEST stolen', 'tent', '{"weight": 1}', %s)$$, :sam_item), '42501', null,
  'saving another household''s item is refused');
select tests.clear_authentication();
select is((select name || '|' || type_key || '|' || traits from saved where id = :sam_item), 'TEST Sam stove|stove|weight=85',
  'and that item keeps its name, type and values');
select is((select count(*) from forge.item where name = 'TEST water'), 1::bigint, 'Pat''s item is still there once');

select tests.authenticate_as_anon();
select throws_ok($$select gear.save_item('TEST anon', 'tent', '{}')$$, '42501', null, 'anon cannot call save_item');
select tests.clear_authentication();

select * from finish();
rollback;
~~~

- [x] **Step 7: Write the admin tests `01600`, `01700` and `01800`**

`01600` makes its fixture admin the only admin for the last-admin guard, and makes one person both admin and suspended by hand (as only the owner could); both roll back.

Create `supabase/tests/01600_admin_users.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, sections 3, 4, 6 and 7): the user list, the report,
-- the admin flag with its self and last-admin guards, suspend (never of an
-- admin: decisions file, D25), and the gear functions refusing anyone who
-- never finished setup (D26).
-- Fixture: Ada is an app admin. Pat uses GearForge (3 items, one archived;
-- a kit; a trip) and signed in yesterday. Sam uses GearForge with nothing in
-- it and signed in 20 days ago. Lee has a login but never set up GearForge.
-- The report is compared before and after the fixture, so the seed's rows
-- don't matter.
begin;
select plan(39);

select tests.create_user('au-ada@example.test') as ada \gset
update public.profile set is_admin = true, display_name = 'TEST Ada' where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid);

select tests.authenticate_as(:'ada'::uuid);
create temporary table report_before as select * from gear.admin_report();
select tests.clear_authentication();

select tests.create_user('au-pat@example.test') as pat \gset
select tests.create_user('au-sam@example.test') as sam \gset
select tests.create_user('au-lee@example.test') as lee \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid);
update auth.users set last_sign_in_at = now() - interval '1 day' where id = :'pat'::uuid;
update auth.users set last_sign_in_at = now() - interval '20 days' where id = :'sam'::uuid;
insert into gear.invite (code, note) values ('TESTpendingAAAAAAAAAAA', 'TEST pending'), ('TESTusedAAAAAAAAAAAAAA', 'TEST used');
update gear.invite set used_by = :'sam'::uuid, used_at = now() where code = 'TESTusedAAAAAAAAAAAAAA';

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
insert into forge.item (name) values ('TEST a'), ('TEST b');
insert into forge.item (name, is_active) values ('TEST c', false);
insert into forge.collection (collection_type_id, name)
select t.id, 'TEST ' || t.key from forge.collection_type t where t.key in ('kit', 'trip');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();

-- The user list.
select tests.authenticate_as(:'ada'::uuid);
select results_eq(
  format($$select email, is_admin, is_suspended, item_count, kit_count, trip_count, last_change_at is not null
           from gear.admin_users() where profile_id in (%L, %L, %L, %L) order by email collate "C"$$,
         :'ada', :'pat', :'sam', :'lee'),
  $$values ('au-ada@example.test'::text, true, false, 0, 0, 0, false),
           ('au-pat@example.test', false, false, 3, 1, 1, true),
           ('au-sam@example.test', false, false, 0, 0, 0, false)$$,
  'everyone who uses GearForge is listed with their flags and counts (archived items count), and Lee, who never set up, isn''t');
select is((select display_name from gear.admin_users() where profile_id = :'ada'::uuid), 'TEST Ada',
  'the list shows the display name');
select is((select last_sign_in_at from gear.admin_users() where profile_id = :'sam'::uuid), now() - interval '20 days',
  'and the last sign-in from Auth');
-- The report: before and after the fixture.
select results_eq(
  $$select r.gear_user_count - b.gear_user_count, r.active_7_day_count - b.active_7_day_count,
           r.active_30_day_count - b.active_30_day_count, r.suspended_count - b.suspended_count,
           r.admin_count - b.admin_count,
           r.invite_pending_count - b.invite_pending_count, r.invite_used_count - b.invite_used_count,
           r.item_count - b.item_count, r.kit_count - b.kit_count, r.trip_count - b.trip_count
    from gear.admin_report() r, report_before b$$,
  $$values (2, 1, 2, 0, 0, 1, 1, 3, 1, 1)$$,
  'the report adds up the fixture: people, activity, invites, items, kits and trips');
select tests.clear_authentication();

-- Only admins.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'a non-admin cannot list users');
select throws_ok($$select * from gear.admin_report()$$, '42501', null, 'a non-admin cannot read the report');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', null, 'a non-admin cannot make themselves admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'sam'), '42501', null, 'a non-admin cannot suspend anyone');
select throws_ok(format($$update public.profile set is_admin = true where id = %L$$, :'pat'), '42501', null,
  'and the admin flag still cannot be set through the API');
select tests.clear_authentication();

-- Make admin, remove admin, and the guards.
select tests.authenticate_as(:'ada'::uuid);
select lives_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), 'an admin makes someone an admin');
select tests.clear_authentication();
select is((select is_admin from public.profile where id = :'pat'::uuid), true, 'and they are one');
select tests.authenticate_as(:'pat'::uuid);
select lives_ok($$select * from gear.admin_users()$$, 'a new admin can use the admin functions');
select throws_ok(format($$select gear.admin_set_admin(%L, false)$$, :'pat'), '42501', null,
  'an admin cannot remove their own admin flag');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, gen_random_uuid()), '22023', null,
  'making an unknown person admin is refused');
select lives_ok(format($$select gear.admin_set_admin(%L, false)$$, :'pat'), 'an admin removes another admin');
select tests.clear_authentication();
select is((select is_admin from public.profile where id = :'pat'::uuid), false, 'and they are no longer one');
-- Ada becomes the only admin in the project (rolled back with the test).
update public.profile set is_admin = false where is_admin and id <> :'ada'::uuid;
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format($$select gear.admin_set_admin(%L, false)$$, :'ada'), '23514', null, 'the last admin cannot be removed');
select tests.clear_authentication();
select is((select is_admin from public.profile where id = :'ada'::uuid), true, 'and stays an admin');

-- Suspend.
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'ada'), '42501', null, 'an admin cannot suspend themselves');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'lee'), '22023', null,
  'someone who doesn''t use GearForge cannot be suspended');
select lives_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), 'an admin makes Pat an admin again');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'pat'), '23514', null,
  'an admin can''t be suspended (remove their admin flag first)');
select lives_ok(format($$select gear.admin_set_admin(%L, false)$$, :'pat'), 'and with the flag removed');
select lives_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'sam'), 'an admin suspends someone');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'sam'), '23514', null,
  'a suspended person can''t be made an admin');
select is((select is_suspended from gear.admin_users() where profile_id = :'sam'::uuid), true, 'the list shows them suspended');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select is(gear.is_caller_suspended(), true, 'a suspended person can see that they are');
select throws_ok($$select gear.save_item('TEST blocked', 'tent')$$, '42501', null, 'a suspended person cannot save an item');
select throws_ok($$select * from gear.list_contents(1)$$, '42501', null, 'or read a list');
select throws_ok($$select * from gear.list_weight(1)$$, '42501', null, 'or a list''s weights');
select throws_ok($$update gear.profile_setting set is_suspended = false$$, '42501', null, 'and cannot unsuspend themselves');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select lives_ok(format($$select gear.admin_set_suspended(%L, false)$$, :'sam'), 'an admin unsuspends them');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select lives_ok($$select gear.save_item('TEST unblocked', 'tent')$$, 'and they can save items again');
select tests.clear_authentication();

-- Someone both suspended and admin (only the owner can make that, by hand)
-- is still refused by the admin functions.
update public.profile set is_admin = true where id = :'sam'::uuid;
update gear.profile_setting set is_suspended = true where profile_id = :'sam'::uuid;
select tests.authenticate_as(:'sam'::uuid);
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'a suspended admin cannot use the admin functions');
select tests.clear_authentication();

-- Never set up (no settings row, so never invited): refused too (D26).
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select is(gear.is_caller_set_up(), false, 'Lee has not finished setup');
select throws_ok($$select gear.save_item('TEST uninvited', 'tent')$$, '42501', null, 'someone never set up cannot save an item');
select throws_ok($$select * from gear.list_contents(1)$$, '42501', null, 'or read a list');
select throws_ok($$select * from gear.list_weight(1)$$, '42501', null, 'or a list''s weights');
select tests.clear_authentication();

-- A household two GearForge users share is counted once in the totals.
-- Mo and Jo share Mo's household (the owner adds Jo, as sharing will).
select tests.create_user('au-mo@example.test') as mo \gset
select tests.create_user('au-jo@example.test') as jo \gset
insert into gear.profile_setting (profile_id) values (:'mo'::uuid);
select tests.authenticate_as(:'ada'::uuid);
create temporary table shared_before as select * from gear.admin_report();
select tests.clear_authentication();
insert into gear.profile_setting (profile_id) values (:'jo'::uuid);
select tests.authenticate_as(:'mo'::uuid);
select forge.ensure_profile() as mo_household \gset
insert into forge.item (name) values ('TEST shared a'), ('TEST shared b');
insert into forge.collection (collection_type_id, name)
select t.id, 'TEST shared ' || t.key from forge.collection_type t where t.key in ('kit', 'trip');
select tests.clear_authentication();
insert into forge.household_member (household_id, profile_id, role) values (:mo_household, :'jo'::uuid, 'member');
select tests.authenticate_as(:'ada'::uuid);
select results_eq(
  $$select r.gear_user_count - b.gear_user_count, r.item_count - b.item_count, r.kit_count - b.kit_count,
           r.trip_count - b.trip_count
    from gear.admin_report() r, shared_before b$$,
  $$values (1, 2, 1, 1)$$,
  'a household two people share counts its items, kits and trips once in the totals');
select tests.clear_authentication();

select * from finish();
rollback;
~~~

Create `supabase/tests/01700_admin_types.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, sections 3, 4 and 7): an admin adds and renames
-- gear types. Ada is an app admin; Pat is not.
begin;
select plan(17);

select tests.create_user('at-ada@example.test') as ada \gset
select tests.create_user('at-pat@example.test') as pat \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid);

select tests.authenticate_as(:'ada'::uuid);
select is(gear.admin_add_type('  Test Bear canister '), 'test_bear_canister', 'the key comes from the name');
select tests.clear_authentication();
select is((select name from forge.type where key = 'test_bear_canister'), 'Test Bear canister', 'the name is kept, trimmed');
select is(
  (select string_agg(tr.key || ':' || tt.is_required, ',' order by tt.sort_order)
   from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id
   where ty.key = 'test_bear_canister'),
  'weight:false,brand:false,model:false,consumable:false',
  'a new type offers the standard four fields, in order, none required');

select tests.authenticate_as(:'ada'::uuid);
select is(gear.admin_add_type('Test Bear-Canister 2!'), 'test_bear_canister_2', 'other characters become one underscore');
select throws_ok($$select gear.admin_add_type('test bear canister')$$, '23505', null, 'a name that gives a key already taken is refused');
select throws_ok($$select gear.admin_add_type('   ')$$, '22023', null, 'a blank name is refused');
select throws_ok($$select gear.admin_add_type('2 Test')$$, '22023', null, 'a name must start with a letter');
select lives_ok($$select gear.admin_rename_type('test_bear_canister', 'Test Bear can')$$, 'an admin renames a type');
select tests.clear_authentication();
select is((select key || ',' || name from forge.type where name = 'Test Bear can'), 'test_bear_canister,Test Bear can',
  'rename changes the name and keeps the key');

-- Items keep their type through a rename, and the list counts them.
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST canister', 'test_bear_canister', '{"weight": 700}');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_rename_type('test_bear_canister', 'Test Bear canister');
select is((select name || ',' || item_count from gear.admin_list_types() where key = 'test_bear_canister'),
  'Test Bear canister,1', 'the type list shows each type''s name and how many items have it');
select is((select count(*) from gear.admin_list_types()), (select count(*) from forge.type),
  'and lists every type');
select throws_ok($$select gear.admin_rename_type('test_no_such_type', 'Nothing')$$, '22023', null, 'renaming an unknown type is refused');
select throws_ok($$select gear.admin_rename_type('test_bear_canister', '')$$, '22023', null, 'renaming to a blank name is refused');
select tests.clear_authentication();

-- Only admins.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_add_type('Test sneaky')$$, '42501', null, 'a non-admin cannot add a type');
select throws_ok($$select gear.admin_rename_type('tent', 'Test sneaky')$$, '42501', null, 'a non-admin cannot rename a type');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'a non-admin cannot list type counts');
select tests.clear_authentication();
select is((select name from forge.type where key = 'tent'), 'Tent', 'and the type is unchanged');

select * from finish();
rollback;
~~~

Create `supabase/tests/01800_admin_privacy.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, sections 2, 3 and 7): every admin function refuses
-- non-admins and anon, and no admin function returns any item, kit or trip
-- name. The privacy check is made twice: on the result columns each function
-- declares (an added column fails it), and on the rows themselves, with
-- names planted in Pat's gear, kit and trip.
begin;
select plan(26);

select tests.create_user('ap-ada@example.test') as ada \gset
select tests.create_user('ap-pat@example.test') as pat \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid);

-- The admin functions this file covers are exactly the ones that exist.
select is(
  (select array_agg(p.proname::text order by p.proname collate "C") from pg_catalog.pg_proc p
   where p.pronamespace = 'gear'::regnamespace and p.proname like 'admin\_%'),
  array['admin_add_type', 'admin_create_invite', 'admin_list_invites', 'admin_list_types', 'admin_rename_type',
        'admin_report', 'admin_revoke_invite', 'admin_set_admin', 'admin_set_suspended', 'admin_users'],
  'the admin functions are the ten this file tests');

-- Each refuses a signed-in non-admin.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_add_type('Test refused')$$, '42501', null, 'non-admin: admin_add_type');
select throws_ok($$select gear.admin_create_invite('TEST refused')$$, '42501', null, 'non-admin: admin_create_invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', null, 'non-admin: admin_list_invites');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'non-admin: admin_list_types');
select throws_ok($$select gear.admin_rename_type('tent', 'Test refused')$$, '42501', null, 'non-admin: admin_rename_type');
select throws_ok($$select * from gear.admin_report()$$, '42501', null, 'non-admin: admin_report');
select throws_ok($$select gear.admin_revoke_invite(1)$$, '42501', null, 'non-admin: admin_revoke_invite');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', null, 'non-admin: admin_set_admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'ada'), '42501', null, 'non-admin: admin_set_suspended');
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'non-admin: admin_users');
select tests.clear_authentication();

-- And anon.
select tests.authenticate_as_anon();
select throws_ok($$select gear.admin_add_type('Test refused')$$, '42501', null, 'anon: admin_add_type');
select throws_ok($$select gear.admin_create_invite('TEST refused')$$, '42501', null, 'anon: admin_create_invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', null, 'anon: admin_list_invites');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'anon: admin_list_types');
select throws_ok($$select gear.admin_rename_type('tent', 'Test refused')$$, '42501', null, 'anon: admin_rename_type');
select throws_ok($$select * from gear.admin_report()$$, '42501', null, 'anon: admin_report');
select throws_ok($$select gear.admin_revoke_invite(1)$$, '42501', null, 'anon: admin_revoke_invite');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', null, 'anon: admin_set_admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'pat'), '42501', null, 'anon: admin_set_suspended');
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'anon: admin_users');
select tests.clear_authentication();

-- Privacy, on the declared result columns: only these, for every admin function.
select is(
  (select array_agg(p.proname || ': ' || pg_catalog.pg_get_function_result(p.oid) order by p.proname collate "C")
   from pg_catalog.pg_proc p where p.pronamespace = 'gear'::regnamespace and p.proname like 'admin\_%'),
  array[
    'admin_add_type: text',
    'admin_create_invite: text',
    'admin_list_invites: TABLE(invite_id integer, code text, note text, status text, created_at timestamp with time zone, created_by_name text, used_at timestamp with time zone, used_by_email text, revoked_at timestamp with time zone)',
    'admin_list_types: TABLE(key text, name text, item_count integer)',
    'admin_rename_type: void',
    'admin_report: TABLE(gear_user_count integer, active_7_day_count integer, active_30_day_count integer, suspended_count integer, admin_count integer, invite_pending_count integer, invite_used_count integer, item_count integer, kit_count integer, trip_count integer)',
    'admin_revoke_invite: void',
    'admin_set_admin: void',
    'admin_set_suspended: void',
    'admin_users: TABLE(profile_id uuid, email text, display_name text, is_admin boolean, is_suspended boolean, created_at timestamp with time zone, last_sign_in_at timestamp with time zone, item_count integer, kit_count integer, trip_count integer, last_change_at timestamp with time zone)'
  ],
  'admin functions return only counts, dates, flags, emails, display names, invites and type names: no item, kit or trip name');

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

- [x] **Step 8: Write `supabase/seed.sql` with the sample invites**

Task 4's seed, unchanged, plus one block at the end: two sample invites with fixed codes, so a re-run adds nothing.

Create `supabase/seed.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- Local development seed: the three dev users, their households and their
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
  ('9ea70000-0000-4000-8000-000000000003'::uuid, 'sam@gearforge.test', 'Sam Hiker', 'gearforge-sam')
) as v (id, email, display_name, secret)
on conflict (id) do nothing;

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select u.id, u.id, u.id::text, 'email',
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), now(), now(), now()
from auth.users u
where u.id in ('9ea70000-0000-4000-8000-000000000001', '9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003')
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
                              '9ea70000-0000-4000-8000-000000000003']::uuid[] loop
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
    ('9ea70000-0000-4000-8000-000000000003', 'metric')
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
~~~

- [x] **Step 9: Verify Task 9**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in supabase/migrations/20261121000100_create_invite.sql supabase/migrations/20261121000200_create_admin_users.sql supabase/migrations/20261121000300_create_admin_types.sql supabase/migrations/20261121000400_refuse_suspended_callers.sql supabase/tests/01000_gear_conventions.test.sql supabase/tests/01100_profile_setting.test.sql supabase/tests/01300_list_contents.test.sql supabase/tests/01400_save_item.test.sql supabase/tests/01500_invite.test.sql supabase/tests/01600_admin_users.test.sql supabase/tests/01700_admin_types.test.sql supabase/tests/01800_admin_privacy.test.sql supabase/seed.sql; do plan_match 9 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "13 MATCH"
sha256sum -c --quiet - <<'SUMS' && echo "FORGEDB v0.2.1 OK"
e0e9b5eb2b4ff0c0479bb3e4bddc695a2ba0841bc486629ec50ad4091a654fbb  supabase/migrations/20261108000000_create_forge_schemas.sql
fc980e35e789180303174ebb3396497c76f92cf307f8e12a050c840475c97de1  supabase/migrations/20261109000100_create_profile.sql
6240264233110a9180ee88f4f564dbcf2e86332b086848142a2a9b3ad9919b80  supabase/migrations/20261109000200_create_household.sql
268b359b0f019a23be19e9329757a8033dfca4a3cf5fa9e59061473a5943dac1  supabase/migrations/20261109000300_create_household_functions.sql
7dea1450de723d0ac69032e58da0a512a67ac372b71ca48247da252f1ae6e0b8  supabase/migrations/20261109000400_create_vocabulary.sql
2ce23c66af14d4aa9f7a86baf1b926e20e9779ff032e511aef80361fcc8923ae  supabase/migrations/20261109000500_create_item.sql
52e62a80d78731b124648103083888f58c313fe0d9f2b8236c3c0f689ec53fb4  supabase/migrations/20261109000600_create_collection.sql
0d78858c8ed53e8ba28daef0bae7cc35164e1c1187429a2218a807abab64a650  supabase/migrations/20261109000700_create_trait_value_guards.sql
2b18d3d5cad556e1afb411343deaff40a944a740f8871f30b351a32dd5f6b41b  supabase/migrations/20261109000800_create_access_helpers.sql
84e5f02e01a62cca6a16e26f5bf2192a1c8311d2c6c76d8c25a3137eacd59029  supabase/migrations/20261109000900_create_policies.sql
3bf2f9108d5602832ba8f7f36b96b01f9bb6d400711c162a95a0974eff3d45e5  supabase/migrations/20261109001000_create_check_off.sql
2a7b0fbb06ce2f8d0f6b1d6cd8f3a4248e272245bf8c5c7bf2844dead3626f95  supabase/migrations/20261116000100_add_item_collection_quantity.sql
a3aeaae58dfe5984a45ca465e797d09cc653b49c09c3d4f45ce37d6b636ad2b9  supabase/migrations/20261116000200_create_item_collection_trait.sql
e15021870ac4f974ba901e131da6225203157be9ffc025e9508d8273570b4b58  supabase/migrations/20261116000300_extend_trait_value_guards.sql
608ebb0e67b1876cb154f1c3b11fb028aca73f6ec7c91258608ce48ebd497cef  supabase/migrations/20261116000400_make_is_current_user_admin_use_is_app_admin.sql
ddc9f233efb36a42e25b29b84a0aa153ca88cf709431577348e43df8fcca1aeb  supabase/tests/00000_test_helpers.test.sql
929b5e79f9c25069cf7fd967620764f43516a30a8e0164bb7146b44d6b2d6fd1  supabase/tests/00010_test_helpers_work.test.sql
51b8e501869e9b47f4db4f23ba0dfa40493d9cbf2a51da45b4c09de3c742bae1  supabase/tests/00100_conventions.test.sql
e636086a47f06c37538c0fb4a932ad19dde4ec61687e42bcc2f61ead457d5e2b  supabase/tests/00200_profile.test.sql
278af7e81036509483c497a1e8fa026687d1d3691d836a72f9c86071eb02bc48  supabase/tests/00300_household.test.sql
f5f125a2c86bc4b17628120d9fac55df8e47cc40be3a788caba75009978d0baa  supabase/tests/00310_household_functions.test.sql
c3a2d08e86898853145a33c335aaa66566cb2aa7e093968f9363ccb5421838e3  supabase/tests/00320_vocabulary.test.sql
ffd59b16f6b346b1762c0069826d37ec2d73292941f92f706158bbd6d27ac6d7  supabase/tests/00400_item.test.sql
3561dfeaa876876f2251682d0c8f464421a81640e9a5fd3f8fc7edf177b6e2c1  supabase/tests/00410_collection.test.sql
cdb6d59f8baff1eb42be942282331c1053153cce7b3356b9f434069e9747ad70  supabase/tests/00500_isolation.test.sql
966007faffce36ed16106e125e6c7ccc7ed5852dce0ebc6843377f213c9bcfaa  supabase/tests/00510_household_roles.test.sql
e9f5afdbf9a419ed40c602860062a65162d42bbac44dd06ee510538090418f21  supabase/tests/00520_sharing.test.sql
4c0c0a98a2e6a855d6e34051796c0fe1457cd1277da17c3fe8cd6519470cbc40  supabase/tests/00530_profile_visibility.test.sql
39fdaa5be1825c727e8bd9172f2088d3e8818bd3d6560f5a00fd90561dd044be  supabase/tests/00540_helper_exposure.test.sql
df39ef4bc684cbcb29fc021d1716308e14091d14fee29ac89539f9df4f603c9f  supabase/tests/00600_check_off.test.sql
4bde8f0c73c90cb9acd72a82bd2e1ad67ba2efa1b6fb7309d4bbe29107bf6ba3  supabase/tests/00700_link_quantity_and_traits.test.sql
2757e5fdb2a34c5de2ae8fee764f5ba28c0203274ecaf1c7bbd1c8cae7a1909c  supabase/tests/00800_one_admin_rule.test.sql
SUMS
# expect: FORGEDB v0.2.1 OK   (all 32 files present and identical to the tag v0.2.1, commit e5b9203)
ls supabase/migrations/ | awk '$0 < "20261117000000"' | wc -l; ls supabase/tests/ | awk '$0 < "01000"' | wc -l
# expect: two lines: 15, then 17   (no ForgeDB file beyond v0.2.1's)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | tail -n 1
# expect: Result: PASS
timeout 60 psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -f supabase/seed.sql && echo SEED RERUN OK
# expect: SEED RERUN OK
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(code || ':' || (used_by is not null) || ':' || (revoked_at is not null), ' ' order by code collate \"C\") from gear.invite where code like 'dev%'"
# expect: devPendingInvite000001:false:false devUsedInvite000000001:true:false   (the re-run added nothing)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(proname || ':' || prosecdef, ',' order by proname collate \"C\") from pg_catalog.pg_proc where pronamespace = 'gear'::regnamespace"
# expect: admin_add_type:true,admin_create_invite:true,admin_list_invites:true,admin_list_types:true,admin_rename_type:true,admin_report:true,admin_revoke_invite:true,admin_set_admin:true,admin_set_suspended:true,admin_users:true,is_caller_set_up:false,is_caller_suspended:false,list_contents:false,list_weight:false,redeem_invite:true,save_item:false
git diff -U0 "$(git merge-base main HEAD)" -- supabase/tests/01300_list_contents.test.sql supabase/tests/01400_save_item.test.sql | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | LC_ALL=C sort | uniq -c | sed 's/^ *//'
# expect: exactly three lines: "2 +-- settings row), so both are set up here, by the owner, as setup would.", "2 +-- v1.1: the gear functions serve only people who have finished setup (a", "2 +insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid);"   (each file only gains the one fixture statement and its comment)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(policyname, '|' order by policyname collate \"C\") from pg_catalog.pg_policies where schemaname = 'gear'"
# expect: people change their own unit setting|people read their own unit setting   (the insert policy is gone, and gear.invite has none)
PAT=$(curl -s -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d '{"email":"pat@gearforge.test","password":"gearforge-pat"}' | jq -r .access_token); for fn in admin_users admin_report admin_list_invites admin_list_types; do curl -s -o /dev/null -w '%{http_code} ' -X POST "$SUPABASE_URL/rest/v1/rpc/$fn" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $PAT" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{}'; done; curl -s -o /dev/null -w '%{http_code}\n' "$SUPABASE_URL/rest/v1/invite?select=code" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $PAT" -H 'Accept-Profile: gear'
# expect: 403 403 403 403 403   (Pat, not an admin, through REST: every admin read is refused, and so is the invite table)
ADA=$(curl -s -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Type: application/json' -d '{"email":"admin@gearforge.test","password":"gearforge-admin"}' | jq -r .access_token); curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/admin_users" -H "apikey: $SUPABASE_ANON_KEY" -H "Authorization: Bearer $ADA" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{}' | jq -r '[.[] | select(.email | test("^(admin|pat|sam)@gearforge\\.test$")) | "\(.email | split("@")[0]):\(.is_admin):\(.item_count):\(.kit_count):\(.trip_count)"] | join(" ")'
# expect: admin:true:0:0:0 pat:false:27:3:2 sam:false:5:2:1   (the admin's user list through REST, with the seed users' counts)
curl -s -o /dev/null -w '%{http_code}\n' -X POST "$SUPABASE_URL/rest/v1/rpc/redeem_invite" -H "apikey: $SUPABASE_ANON_KEY" -H 'Content-Profile: gear' -H 'Content-Type: application/json' -d '{"p_code":"devPendingInvite000001"}'; timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select used_at is null from gear.invite where code = 'devPendingInvite000001'"
# expect: two lines: 401, then t   (anon can't redeem an invite, and it stays pending)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/migrations/ supabase/tests/ | grep -v '^A' | tr '\t' ' '
# expect: exactly four lines: "M supabase/tests/01000_gear_conventions.test.sql", "M supabase/tests/01100_profile_setting.test.sql", "M supabase/tests/01300_list_contents.test.sql", "M supabase/tests/01400_save_item.test.sql"   (Global Constraints 4: no other existing migration or test changed)
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
for f in $(ls supabase/migrations/*.sql | awk -F/ '$NF >= "20261117"'); do sed 's/--.*$//' "$f" | tr '\n' ' ' | tr ';' '\n' | tr 'A-Z' 'a-z' | grep -E '(create|alter|drop)( or replace)?( materialized)? (table|view|function|procedure|type|domain|sequence|extension)( if (not )?exists)? public\.|\bon (table |function |sequence |all tables in schema |all functions in schema |all sequences in schema |schema )?public\b|\bschema public\b|comment on [a-z ]+ public\.' | sed "s|^|$f: |"; done; echo "public grep done"
# expect: only the line "public grep done"   (no GearForge migration statement, even one spread over several lines, creates, changes or grants anything in public; references to public.profile are fine)
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e supabase/migrations/20261121000100_create_invite.sql -e supabase/migrations/20261121000200_create_admin_users.sql -e supabase/migrations/20261121000300_create_admin_types.sql -e supabase/migrations/20261121000400_refuse_suspended_callers.sql -e supabase/tests/01000_gear_conventions.test.sql -e supabase/tests/01100_profile_setting.test.sql -e supabase/tests/01300_list_contents.test.sql -e supabase/tests/01400_save_item.test.sql -e supabase/tests/01500_invite.test.sql -e supabase/tests/01600_admin_users.test.sql -e supabase/tests/01700_admin_types.test.sql -e supabase/tests/01800_admin_privacy.test.sql -e supabase/seed.sql; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
```

- [x] **Step 10: Commit Task 9**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add supabase/migrations/20261121000100_create_invite.sql supabase/migrations/20261121000200_create_admin_users.sql supabase/migrations/20261121000300_create_admin_types.sql supabase/migrations/20261121000400_refuse_suspended_callers.sql supabase/tests/01000_gear_conventions.test.sql supabase/tests/01100_profile_setting.test.sql supabase/tests/01300_list_contents.test.sql supabase/tests/01400_save_item.test.sql supabase/tests/01500_invite.test.sql supabase/tests/01600_admin_users.test.sql supabase/tests/01700_admin_types.test.sql supabase/tests/01800_admin_privacy.test.sql supabase/seed.sql src/lib/database.types.ts ralphloop/task.md
git commit -m "Task 9: invites, the beta gate on setup, suspend, and the admin functions"
```

**QC (for Shawn, in Studio and the PR):**
- Studio, schema `gear`: table `invite` with RLS on and no policies; `profile_setting` has `is_suspended` and two policies (read and change your own), no insert policy.
- Studio, SQL editor: `select * from gear.invite` shows the two sample invites, one pending and one used by Sam. (The SQL editor runs as the owner; the tests prove the access rules.)
- The PR's diff for the four replaced tests: `01000` (test 9's named list and tests 16 to 19), `01100` (test 4, and where the fixture rows come from), `01300` and `01400` (one fixture statement each).
- The PR's `activity.md` shows the suite passing (552 tests).

---

## Task 10: Invite-only first-time setup and the paused page

**Files:** Create `src/auth/invite.ts`. Replace `src/auth/account.ts`, `src/auth/session.tsx`, `src/pages/SignUpPage.tsx`, `src/pages/SignInPage.tsx`, `src/pages/SetupPage.tsx`, `src/components/auth/RequireAuth.tsx`.

**Interfaces:** Consumes: `gear.redeem_invite(p_code)`, `gear.profile_setting.is_suspended` and their generated types (Task 9); `forge.is_current_user_admin()` (ForgeDB); `errorCode()` and `failOn()` (Task 5). Produces: `type Account` gains `isAdmin` and `isSuspended`; `saveAccount(account, displayName, weightUnit)` now only updates (the profile page); `setUpAccount(account, inviteCode, displayName, weightUnit)` (redeems the invite, then saves; a refused invite throws a `DbError` with code `42501`); `inviteCode(params)`, `withInvite(path, code)`, `rememberInvite(code)`, `rememberedInvite()` and `forgetInvite()`; `signUp(email, secret, redirectPath)` (the email confirmation link opens setup with the invite); `/sign-up?invite=<code>` and `/sign-in?invite=<code>` carry the code into `/setup?invite=<code>` and keep it in this browser's storage, which setup falls back on when the address has none; setup without a code, for anyone but an admin, shows "Invite only"; a suspended person sees "Access paused" on every signed-in page, with no Nav, from the next page they open (RequireAuth loads the account again on every move to another page).

- [x] **Step 1: Write the account, session and invite modules**

Create the small invite helper (the code in the address, and a copy in this browser's storage so it survives an email confirmation or a detour before setup; decisions file, D28), give the account its admin and suspended flags and the invite-aware setup call, and give `signUp` the confirmation link's destination. `ProfilePage.tsx` keeps calling `saveAccount` unchanged.

Create `src/auth/invite.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
// An invite link is /sign-up?invite=<code>. The code stays in the address
// through sign-up (or sign-in, for someone who already has a login) into
// first-time setup, which redeems it. It is also kept in this browser's
// storage when the link is opened, so it survives an email confirmation or a
// detour before setup; setup forgets it once it has been redeemed or refused.
const STORAGE_KEY = 'gearforge.invite';

export function inviteCode(params: URLSearchParams): string | null {
  const code = params.get('invite')?.trim() ?? '';
  return code === '' ? null : code;
}

export function withInvite(path: string, code: string | null): string {
  return code === null ? path : `${path}?invite=${encodeURIComponent(code)}`;
}

// Storage can be missing or refused (a private window): then only the
// address carries the code.
export function rememberInvite(code: string | null): void {
  if (code === null) return;
  try {
    window.localStorage.setItem(STORAGE_KEY, code);
  } catch {
    // Not stored; the address still has it.
  }
}

export function rememberedInvite(): string | null {
  try {
    const code = window.localStorage.getItem(STORAGE_KEY)?.trim() ?? '';
    return code === '' ? null : code;
  } catch {
    return null;
  }
}

export function forgetInvite(): void {
  try {
    window.localStorage.removeItem(STORAGE_KEY);
  } catch {
    // Nothing to forget.
  }
}
~~~

Create `src/auth/session.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import type { Session } from '@supabase/supabase-js';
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

export async function signOut(): Promise<void> {
  await supabase.auth.signOut();
}
~~~

Create `src/auth/account.ts` with exactly this content (overwrite it if a previous call left a partial copy).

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

// Runs forge.ensure_profile() first, on every load: it creates the person's
// household the first time and repairs a missing default (ForgeDB README).
export async function loadAccount(userId: string, email: string): Promise<Account> {
  const ensured = await supabase.schema('forge').rpc('ensure_profile');
  if (ensured.error) throw new Error(ensured.error.message);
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

- [x] **Step 2: Write the sign-up, sign-in and setup pages and the paused page**

Sign-up and sign-in keep `?invite=` through to setup (someone who already has a login, from Campsites for example, signs in instead), and keep the code in storage. Setup uses the address's code, or the stored one, and forgets the stored one once it is redeemed or refused. It shows the invite-only message when there is no code, or when `gear.redeem_invite` refuses it (`42501`); an admin needs no code and never uses one up. `RequireAuth` shows the paused page before anything else, and loads the account again whenever the page changes (decisions file, D29).

Create `src/pages/SignUpPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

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
          You have an invite to GearForge. Create an account, or sign in if you already have one (from Campsites, for
          example).
        </Alert>
      )}
      <Card>
        {confirm ? (
          <div className="space-y-3">
            <Alert tone="success">Check your email for a link to confirm your account, then sign in.</Alert>
            <ButtonLink to={withInvite('/sign-in', invite)} variant="secondary">
              Sign in
            </ButtonLink>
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

Create `src/pages/SignInPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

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
          </div>
        </form>
      </Card>
    </div>
  );
}
~~~

Create `src/pages/SetupPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { setUpAccount, useAccount } from '../auth/account.ts';
import { forgetInvite, inviteCode, rememberedInvite } from '../auth/invite.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import Alert from '../components/ui/Alert.tsx';
import Card from '../components/ui/Card.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';
import { errorCode } from '../lib/errors.ts';

// First-time setup, shown once: RequireAuth sends people here until their
// settings row exists (and has already run forge.ensure_profile()). During
// the beta it needs the invite code from the link (in the address, or kept
// in this browser when the link was opened), unless the person is an app
// admin (who never uses one up); gear.redeem_invite() checks it again on the
// server.
export default function SetupPage() {
  const account = useAccount();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const [remembered] = useState(rememberedInvite);
  const invite = inviteCode(params) ?? remembered;
  const [isRefused, setIsRefused] = useState(false);

  if (isRefused || (invite === null && !account.isAdmin)) {
    return (
      <div className="max-w-md space-y-4">
        <PageHeader title="Invite only" />
        <Alert tone="warning">
          GearForge is invite-only during the beta. Ask the person who invited you for a new link.
        </Alert>
        <p className="text-sm text-gray-500">If you have an invite link you haven't used yet, open it again.</p>
        <p className="text-sm text-gray-500">Signed in as {account.email}.</p>
      </div>
    );
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader title="Welcome to GearForge" />
      <p className="text-sm text-gray-500">Two things before you start. You can change both later on your profile.</p>
      <Card>
        <AccountForm
          initialName={account.displayName ?? ''}
          initialUnit={account.weightUnit}
          submitLabel="Continue"
          onSave={async (name, unit) => {
            try {
              await setUpAccount(account, account.isAdmin ? null : invite, name, unit);
            } catch (err) {
              // The invite was used, revoked or never existed.
              if (errorCode(err) === '42501') {
                forgetInvite();
                setIsRefused(true);
                return;
              }
              throw err;
            }
            forgetInvite();
            await account.refresh();
            navigate('/', { replace: true });
          }}
        />
      </Card>
    </div>
  );
}
~~~

Create `src/components/auth/RequireAuth.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react';
import { Navigate, Outlet, useLocation, useNavigate } from 'react-router';
import { AccountContext, loadAccount, type Account, type AccountContextValue } from '../../auth/account.ts';
import { signOut, useSession } from '../../auth/session.tsx';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Nav from '../ui/Nav.tsx';
import PageHeader from '../ui/PageHeader.tsx';
import Spinner from '../ui/Spinner.tsx';

type Loaded = { userId: string; account: Account | null; error: string | null };

function Page({ children }: { children: ReactNode }) {
  return <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">{children}</main>;
}

// The signed-in layout. Nothing below it renders until the session and the
// account are known. It owns Nav for every signed-in page (a MyGear lesson),
// and sends anyone who hasn't finished first-time setup to /setup. A
// suspended person sees only the paused message, on every page. The account
// is loaded again on every move to another page (keeping the page shown
// meanwhile), so a suspension takes effect without a reload.
export default function RequireAuth() {
  const session = useSession();
  const location = useLocation();
  const navigate = useNavigate();
  const [loaded, setLoaded] = useState<Loaded | null>(null);
  const userId = session?.user.id ?? null;
  const email = session?.user.email ?? '';
  const pathname = location.pathname;

  useEffect(() => {
    if (!userId) return;
    let active = true;
    loadAccount(userId, email).then(
      (account) => {
        if (active) setLoaded({ userId, account, error: null });
      },
      (err: unknown) => {
        if (active) setLoaded({ userId, account: null, error: err instanceof Error ? err.message : String(err) });
      },
    );
    return () => {
      active = false;
    };
  }, [userId, email, pathname]);

  const refresh = useCallback(async () => {
    if (!userId) return;
    const account = await loadAccount(userId, email);
    setLoaded({ userId, account, error: null });
  }, [userId, email]);

  const value = useMemo<AccountContextValue | null>(
    () => (loaded?.account ? { ...loaded.account, refresh } : null),
    [loaded, refresh],
  );

  async function handleSignOut() {
    await signOut();
    navigate('/sign-in', { replace: true });
  }

  if (session === undefined) {
    return (
      <Page>
        <Spinner />
      </Page>
    );
  }
  if (session === null) return <Navigate to="/sign-in" replace />;
  if (!loaded || loaded.userId !== session.user.id) {
    return (
      <Page>
        <Spinner />
      </Page>
    );
  }
  if (loaded.error || !value) {
    return (
      <Page>
        <Alert tone="danger">Your account couldn't be loaded: {loaded.error}</Alert>
      </Page>
    );
  }

  if (value.isSuspended) {
    return (
      <Page>
        <div className="max-w-md space-y-4">
          <PageHeader title="Access paused" />
          <Alert tone="warning">Your access to GearForge is paused. Your gear, kits and trips are kept.</Alert>
          <Button variant="secondary" onClick={() => void handleSignOut()}>
            Sign out
          </Button>
        </div>
      </Page>
    );
  }

  const onSetup = location.pathname === '/setup';
  if (!value.isSetUp && !onSetup) return <Navigate to="/setup" replace />;
  if (value.isSetUp && onSetup) return <Navigate to="/" replace />;

  return (
    <AccountContext.Provider value={value}>
      <Nav displayName={value.displayName ?? value.email} onSignOut={handleSignOut} />
      <Page>
        <Outlet />
      </Page>
    </AccountContext.Provider>
  );
}
~~~

- [x] **Step 3: Verify Task 10**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The setup check makes three accounts and three invites (named `check-…` and `CHECK …`), suspends and unsuspends Sam, and the lines after it delete what it made.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/auth/invite.ts src/auth/session.tsx src/auth/account.ts src/pages/SignUpPage.tsx src/pages/SignInPage.tsx src/pages/SetupPage.tsx src/components/auth/RequireAuth.tsx; do plan_match 10 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "7 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
timeout 60 psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -c "delete from gear.invite where note like 'CHECK %'; delete from forge.item where name like 'CHECK %'; delete from auth.users where email like 'check-%@gearforge.test'; delete from forge.type_trait where type_id in (select id from forge.type where key like 'check\_%'); delete from forge.type where key like 'check\_%'; update public.profile set is_admin = false where id in ('9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003'); update gear.profile_setting set is_suspended = false where profile_id in ('9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003')"
# expect: exit 0   (clears anything an interrupted run of the browser checks may have left: their accounts, invites, items and types, and Pat's and Sam's flags back to the seed's)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/setup-check.mjs <<'EOF'
// Task 10 check: the route guard, sign-in, invite-only first-time setup and the paused page, in the production build.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const ONE = 'check-invite-1@gearforge.test';
const TWO = 'check-invite-2@gearforge.test';
const THREE = 'check-invite-3@gearforge.test';
const CODE_ONE = 'checkSetupInvite000001';
const CODE_TWO = 'checkSetupInvite000002';
const CODE_THREE = 'checkSetupInvite000003';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const path = (page) => new URL(page.url()).pathname;
const where3 = (page) => { const u = new URL(page.url()); return u.pathname + u.search; };
const h1 = async (page) => (await page.getByRole('heading', { level: 1 }).textContent({ timeout: 10000 })) ?? '';
async function signUp(browser, url, email, query) {
  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/sign-up${query}`);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('check-setup-only');
  await page.getByRole('button', { name: 'Create account' }).click();
  await page.waitForURL('**/setup**', { timeout: 10000 }).catch(() => {});
  await page.getByRole('heading', { level: 1 }).waitFor({ timeout: 10000 });
  return page;
}
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  sql(`insert into gear.invite (code, note) values ('${CODE_ONE}', 'CHECK one'), ('${CODE_TWO}', 'CHECK two'), ('${CODE_THREE}', 'CHECK three')`);

  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/profile`);
  await page.waitForURL('**/sign-in', { timeout: 10000 }).catch(() => {});
  ok('signed out, /profile goes to /sign-in', path(page) === '/sign-in', path(page));
  await page.getByLabel('Email').fill('sam@gearforge.test');
  await page.getByLabel('Password').fill('gearforge-sam');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL('**/gear', { timeout: 10000 }).catch(() => {});
  ok('signing in as sam lands on My gear', path(page) === '/gear', path(page));

  const one = await signUp(browser, url, ONE, '');
  ok('a new account without an invite is told GearForge is invite-only',
    path(one) === '/setup' && (await h1(one)) === 'Invite only' &&
    ((await one.getByRole('main').textContent()) ?? '').includes('GearForge is invite-only during the beta. Ask the person who invited you for a new link.'));
  ok('and has no way to finish setup', (await one.getByRole('button', { name: 'Continue' }).count()) === 0);
  await one.goto(`${url}/gear`);
  await one.waitForURL('**/setup', { timeout: 10000 }).catch(() => {});
  ok('before setup, other pages send it back to /setup', path(one) === '/setup');
  await one.goto(`${url}/setup?invite=${CODE_ONE}`);
  await one.getByLabel('Display name').fill('Check Invite');
  await one.getByLabel('Weight unit').selectOption('metric');
  await one.getByRole('button', { name: 'Continue' }).click();
  await one.waitForURL('**/gear', { timeout: 10000 }).catch(() => {});
  ok('with an invite in the address, setup finishes and lands on My gear', path(one) === '/gear', path(one));
  const saved = sql(`select coalesce(p.display_name, '') || ',' || s.weight_unit || ',' || (i.used_by = u.id) from auth.users u join public.profile p on p.id = u.id join gear.profile_setting s on s.profile_id = u.id join gear.invite i on i.code = '${CODE_ONE}' where u.email = '${ONE}'`);
  ok('setup saved the name and unit, and used up the invite', saved === 'Check Invite,metric,true', saved);
  await one.goto(`${url}/setup`);
  await one.waitForURL((u) => u.pathname !== '/setup', { timeout: 10000 }).catch(() => {});
  ok('setup is shown once', path(one) !== '/setup');

  const two = await signUp(browser, url, TWO, `?invite=${CODE_ONE}`);
  ok('sign-up keeps the invite into setup', new URL(two.url()).search === `?invite=${CODE_ONE}` && (await h1(two)) === 'Welcome to GearForge',
    new URL(two.url()).search);
  await two.getByRole('button', { name: 'Continue' }).click();
  await two.getByRole('heading', { level: 1, name: 'Invite only' }).waitFor({ timeout: 10000 }).catch(() => {});
  ok('a used invite is refused, with the invite-only message', (await h1(two)) === 'Invite only');
  ok('and sets nothing up', sql(`select count(*) from gear.profile_setting s join auth.users u on u.id = s.profile_id where u.email = '${TWO}'`) === '0');
  const again = await (await browser.newContext()).newPage();
  await again.goto(`${url}/sign-up?invite=${CODE_TWO}`);
  await again.getByRole('link', { name: 'I already have an account' }).click();
  await again.waitForURL((u) => u.pathname === '/sign-in', { timeout: 10000 }).catch(() => {});
  await again.getByRole('heading', { level: 1, name: 'Sign in' }).waitFor({ timeout: 10000 });
  ok('the sign-in link keeps the invite too', new URL(again.url()).search === `?invite=${CODE_TWO}`, new URL(again.url()).search);
  await again.getByLabel('Email').fill(TWO);
  await again.getByLabel('Password').fill('check-setup-only');
  await again.getByRole('button', { name: 'Sign in' }).click();
  await again.getByRole('button', { name: 'Continue' }).waitFor({ timeout: 10000 });
  await again.getByRole('button', { name: 'Continue' }).click();
  await again.waitForURL('**/gear', { timeout: 10000 }).catch(() => {});
  ok('signing in later, in another browser, with a fresh invite finishes setup', path(again) === '/gear', path(again));

  const three = await signUp(browser, url, THREE, `?invite=${CODE_THREE}`);
  await three.goto(`${url}/`);
  await three.waitForURL('**/setup', { timeout: 10000 }).catch(() => {});
  await three.getByRole('button', { name: 'Continue' }).waitFor({ timeout: 10000 }).catch(() => {});
  ok('after a detour that drops the code from the address, setup still has the invite', new URL(three.url()).search === '' &&
    (await h1(three)) === 'Welcome to GearForge', where3(three));
  await three.getByRole('button', { name: 'Continue' }).click();
  await three.waitForURL('**/gear', { timeout: 10000 }).catch(() => {});
  ok('and finishes with it', path(three) === '/gear' &&
    sql(`select count(*) from gear.invite i join auth.users u on u.id = i.used_by where i.code = '${CODE_THREE}' and u.email = '${THREE}'`) === '1', path(three));

  await page.getByRole('table').waitFor({ timeout: 10000 });
  sql("update gear.profile_setting set is_suspended = true where profile_id = '9ea70000-0000-4000-8000-000000000003'");
  await page.locator('nav').getByRole('link', { name: 'Kits' }).click();
  await page.getByRole('heading', { level: 1, name: 'Access paused' }).waitFor({ timeout: 10000 }).catch(() => {});
  ok('suspended while signed in, the next page shows the paused message without a reload', (await h1(page)) === 'Access paused');
  await page.goto(`${url}/gear`);
  await page.getByRole('heading', { level: 1, name: 'Access paused' }).waitFor({ timeout: 10000 }).catch(() => {});
  ok('a suspended person sees the paused message', (await h1(page)) === 'Access paused' &&
    ((await page.getByRole('main').textContent()) ?? '').includes('Your access to GearForge is paused'));
  ok('and nothing else: no nav and no gear', (await page.locator('nav').count()) === 0 && (await page.getByRole('table').count()) === 0);
  await page.goto(`${url}/trips`);
  await page.getByRole('heading', { level: 1 }).waitFor({ timeout: 10000 });
  ok('on every page', (await h1(page)) === 'Access paused');
  sql("update gear.profile_setting set is_suspended = false where profile_id = '9ea70000-0000-4000-8000-000000000003'");
  await page.goto(`${url}/gear`);
  await page.getByRole('table').waitFor({ timeout: 10000 }).catch(() => {});
  ok('unsuspended, My gear is back', (await h1(page)) === 'My gear');
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
  sql("update gear.profile_setting set is_suspended = false where profile_id = '9ea70000-0000-4000-8000-000000000003'");
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 240 node /tmp/gf-checks/setup-check.mjs; echo "setup check exit $?"
# expect: 20 PASS lines and no FAIL line, then "setup check exit 0"
timeout 60 psql "$DATABASE_URL" -X -q -t -A -v ON_ERROR_STOP=1 -c "delete from forge.type_trait where type_id in (select id from forge.type where key like 'check\_%'); with i as (delete from gear.invite where note like 'CHECK %' returning 1), u as (delete from auth.users where email like 'check-%@gearforge.test' returning 1), t as (delete from forge.type where key like 'check\_%' returning 1) select (select count(*) from i) || ',' || (select count(*) from u) || ',' || (select count(*) from t)"
# expect: 3,3,0   (the check's three invites and three accounts existed, and are now deleted; it adds no type)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ && echo SUPABASE UNCHANGED
# expect: SUPABASE UNCHANGED
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
{ grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
grep -rn "from('profile_setting').insert\|\.insert(" src/auth/; echo "setup insert grep exit $?"
# expect: only the line "setup insert grep exit 1"   (setup goes through gear.redeem_invite, never an insert)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/auth/invite.ts -e src/auth/session.tsx -e src/auth/account.ts -e src/pages/SignUpPage.tsx -e src/pages/SignInPage.tsx -e src/pages/SetupPage.tsx -e src/components/auth/RequireAuth.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 4: Commit Task 10**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src ralphloop/task.md
git commit -m "Task 10: invite-only first-time setup and the paused page"
```

**QC (for Shawn, in the browser):**
- Signed out, create an account with any `.test` email and no invite: setup says "Invite only" and "GearForge is invite-only during the beta. Ask the person who invited you for a new link.", and every other page sends you back there.
- Open `/sign-up?invite=devPendingInvite000001` (the seed's pending invite) in a private window: a note says you have an invite; create an account and you land on "Welcome to GearForge". Continue, and you're in. The same link again, with another new account, ends on "Invite only".
- The link's "I already have an account" keeps the invite on the sign-in page.
- Open a fresh pending invite's link in a private window, create an account, then click "GearForge" (the home link) before setting up: setup still has the invite.
- Signed in as Sam in one tab, set Sam's `gear.profile_setting.is_suspended` to true in Studio, then click any Nav link: the page shows only "Access paused" and Sign out, and so does every page after. Set it back.

---

## Task 11: The admin area: report, users, invites and gear types

**Files:** Create `src/lib/admin.ts`, `src/components/ui/Figures.tsx`, `src/components/auth/RequireAdmin.tsx`, `src/pages/admin/AdminPage.tsx`, `src/pages/admin/AdminUsersPage.tsx`, `src/pages/admin/AdminInvitesPage.tsx`, `src/pages/admin/AdminTypesPage.tsx`. Replace `src/lib/dates.ts`, `src/lib/vocabulary.ts`, `src/App.tsx`, `src/components/ui/Nav.tsx`, `src/components/auth/RequireAuth.tsx`, `docs/superpowers/Design.md` and `docs/superpowers/style-task.md` (Figures, the Admin link and the admin badges added).

**Interfaces:** Consumes: the `gear.admin_*` functions and their generated types (Task 9); `Account.isAdmin`, `useAccount()` (Task 10); the UI components (Tasks 2 and 5); `useLoad`, `failOn`, `errorMessage` (Task 5). Produces: `src/lib/admin.ts` (`AdminUser`, `AdminReport`, `Invite`, `AdminType`; `loadAdminUsers`, `lastActivity`, `byLastActivity`, `loadAdminReport`, `setUserAdmin`, `setUserSuspended`, `loadInvites`, `createInvite`, `revokeInvite`, `inviteLink`, `loadAdminTypes`, `addType`, `renameType`); `formatDay(timestamp)` in `dates.ts`; `forgetVocabulary()` in `vocabulary.ts`; `Figures({ figures })`; `Nav({ displayName, isAdmin, onSignOut })`; `RequireAdmin` (non-admins go to `/gear`); routes `/admin`, `/admin/users`, `/admin/invites`, `/admin/types`.

- [x] **Step 1: Write the admin data module, and add formatDay and forgetVocabulary**

Every admin call lives in `src/lib/admin.ts` (Global Constraints 17). `dates.ts` and `vocabulary.ts` keep everything they had and gain one function each.

Create `src/lib/admin.ts` with exactly this content (overwrite it if a previous call left a partial copy).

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

Create `src/lib/dates.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
// Trip dates are plain dates ('YYYY-MM-DD'), shown without time zones.
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

function parts(date: string): { year: number; month: string; day: number } {
  const [y, m, d] = date.split('-').map(Number);
  return { year: y ?? 0, month: MONTHS[(m ?? 1) - 1] ?? '', day: d ?? 0 };
}

// "Jun 12–16, 2026", "Jun 30 – Jul 2, 2026", "Dec 30, 2026 – Jan 2, 2027",
// "Jun 12, 2026" for one date, and "No dates".
export function formatDateRange(start: string | null, end: string | null): string {
  if (!start && !end) return 'No dates';
  if (!start || !end || start === end) {
    const one = parts((start ?? end)!);
    return `${one.month} ${one.day}, ${one.year}`;
  }
  const a = parts(start);
  const b = parts(end);
  if (a.year === b.year && a.month === b.month) return `${a.month} ${a.day}–${b.day}, ${a.year}`;
  if (a.year === b.year) return `${a.month} ${a.day} – ${b.month} ${b.day}, ${a.year}`;
  return `${a.month} ${a.day}, ${a.year} – ${b.month} ${b.day}, ${b.year}`;
}

// A moment (an ISO timestamp) as its day in the viewer's time zone,
// "Nov 21, 2026"; "—" for none. The admin pages use it for joined, last
// sign-in and last change.
export function formatDay(timestamp: string | null): string {
  if (!timestamp) return '—';
  const d = new Date(timestamp);
  if (Number.isNaN(d.getTime())) return '—';
  return `${MONTHS[d.getMonth()]} ${d.getDate()}, ${d.getFullYear()}`;
}
~~~

Create `src/lib/vocabulary.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// GearForge's vocabulary (a migration, not user data): gear types, the traits
// each one offers, and the two list kinds. It doesn't change while the app
// runs, so it is loaded once.
export type TraitDef = { id: number; key: string; label: string; dataType: string; unit: string | null };
export type TypeDef = { id: number; key: string; name: string; traits: TraitDef[] };
export type ListKind = 'kit' | 'trip';
export type Vocabulary = {
  types: TypeDef[];
  traitIds: Map<string, number>;
  listTypeIds: Record<ListKind, number>;
};

// The add form pre-ticks "consumable" for these types (spec section 3).
export const CONSUMABLE_TYPE_KEYS = new Set(['fuel', 'food', 'water']);

let cached: Promise<Vocabulary> | null = null;

async function fetchVocabulary(): Promise<Vocabulary> {
  const forge = supabase.schema('forge');
  const [types, traits, listTypes] = await Promise.all([
    forge.from('type').select('id, key, name, type_trait(sort_order, trait(id, key, label, data_type, unit))'),
    forge.from('trait').select('id, key'),
    forge.from('collection_type').select('id, key').in('key', ['kit', 'trip']),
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
          ? [{ id: tt.trait.id, key: tt.trait.key, label: tt.trait.label, dataType: tt.trait.data_type, unit: tt.trait.unit }]
          : [],
      ),
  }));
  // By name, with "Other" last.
  typeDefs.sort((a, b) => (a.key === 'other' ? 1 : 0) - (b.key === 'other' ? 1 : 0) || a.name.localeCompare(b.name));

  const ids = new Map((listTypes.data ?? []).map((c) => [c.key, c.id]));
  const kit = ids.get('kit');
  const trip = ids.get('trip');
  if (kit === undefined || trip === undefined) throw new Error('The kit and trip list kinds are missing from the vocabulary.');

  return {
    types: typeDefs,
    traitIds: new Map((traits.data ?? []).map((t) => [t.key, t.id])),
    listTypeIds: { kit, trip },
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

- [x] **Step 2: Write Figures, RequireAdmin and the four admin pages, and add them to Design.md**

Figures is a new shared component, so `Design.md` gains it in this step (`docs/superpowers/style-task.md`), with the admin badge tones and the Admin link that Step 3 adds to Nav. The pages are reachable only by typing their address until Step 3.

Create `src/components/ui/Figures.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
// A strip of labelled counts (Design.md: Figures), like the weight summary:
// the admin report's totals.
export type Figure = { label: string; value: number | string };

export default function Figures({ figures }: { figures: Figure[] }) {
  return (
    <div className="flex flex-wrap gap-x-4 gap-y-1 text-sm">
      {figures.map((f) => (
        <span key={f.label}>
          <span className="text-gray-500">{f.label}</span>{' '}
          <span className="font-semibold text-gray-900 tabular-nums">{f.value}</span>
        </span>
      ))}
    </div>
  );
}
~~~

Create `src/components/auth/RequireAdmin.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Navigate, Outlet } from 'react-router';
import { useAccount } from '../../auth/account.ts';

// Every /admin page: anyone who isn't an app admin goes to My gear. The
// gear.admin_* functions check again on the server, so this only keeps the
// pages out of sight.
export default function RequireAdmin() {
  const { isAdmin } = useAccount();
  if (!isAdmin) return <Navigate to="/gear" replace />;
  return <Outlet />;
}
~~~

Create `src/pages/admin/AdminPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Figures from '../../components/ui/Figures.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { byLastActivity, loadAdminReport, loadAdminUsers } from '../../lib/admin.ts';
import { formatDay } from '../../lib/dates.ts';
import { useLoad } from '../../lib/useLoad.ts';

// The admin report (spec 2026-11-21, section 6): totals at the top, then one
// row per GearForge user, most recently active first. Counts and dates only.
// (Which other apps people use is left out of v1.1: decisions file, D2.)
export default function AdminPage() {
  const load = useCallback(async () => {
    const [report, users] = await Promise.all([loadAdminReport(), loadAdminUsers()]);
    return { report, people: byLastActivity(users) };
  }, []);
  const { state } = useLoad(load);

  return (
    <div className="space-y-4">
      <PageHeader title="Admin" />
      <div className="flex flex-wrap gap-2">
        <ButtonLink to="/admin/users">Users</ButtonLink>
        <ButtonLink to="/admin/invites">Invites</ButtonLink>
        <ButtonLink to="/admin/types">Gear types</ButtonLink>
      </div>
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The report couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <>
          <Card>
            <div className="space-y-2">
              <Figures
                figures={[
                  { label: 'People', value: state.data.report.gearUserCount },
                  { label: 'Active in 7 days', value: state.data.report.active7DayCount },
                  { label: 'Active in 30 days', value: state.data.report.active30DayCount },
                  { label: 'Suspended', value: state.data.report.suspendedCount },
                  { label: 'Admins', value: state.data.report.adminCount },
                ]}
              />
              <Figures
                figures={[
                  { label: 'Invites pending', value: state.data.report.invitePendingCount },
                  { label: 'Invites used', value: state.data.report.inviteUsedCount },
                  { label: 'Items', value: state.data.report.itemCount },
                  { label: 'Kits', value: state.data.report.kitCount },
                  { label: 'Trips', value: state.data.report.tripCount },
                ]}
              />
              <p className="text-sm text-gray-500">Active means signed in. GearForge keeps no page-view logs.</p>
            </div>
          </Card>
          <h2 className="text-base font-semibold text-gray-900">People, by last activity</h2>
          {state.data.people.length === 0 ? (
            <EmptyState title="Nobody uses GearForge yet." description="Create an invite and send someone the link." />
          ) : (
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
                {state.data.people.map((u) => (
                  <Tr key={u.profileId}>
                    <Td>
                      <div className="text-gray-900">{u.displayName ?? u.email}</div>
                      {u.displayName && <div className="text-gray-500">{u.email}</div>}
                    </Td>
                    <Td>{formatDay(u.createdAt)}</Td>
                    <Td>{formatDay(u.lastSignInAt)}</Td>
                    <Td numeric>{u.itemCount}</Td>
                    <Td numeric>{u.kitCount}</Td>
                    <Td numeric>{u.tripCount}</Td>
                    <Td>{formatDay(u.lastChangeAt)}</Td>
                    <Td>
                      <div className="flex flex-wrap gap-2">
                        {u.isAdmin && <Badge tone="accent">admin</Badge>}
                        {u.isSuspended && <Badge tone="warning">suspended</Badge>}
                      </div>
                    </Td>
                  </Tr>
                ))}
              </TBody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}
~~~

Create `src/pages/admin/AdminUsersPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { loadAdminUsers, setUserAdmin, setUserSuspended, type AdminUser } from '../../lib/admin.ts';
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
      body: 'They will see only “Your access to GearForge is paused” until you unsuspend them. Their gear, kits and trips are kept.',
      label: 'Suspend',
      isDestructive: true,
    };
  }
  return { title: `Unsuspend ${name}?`, body: 'They get their GearForge access back.', label: 'Unsuspend', isDestructive: false };
}

// Everyone who uses GearForge (spec 2026-11-21, section 5): their flags,
// dates and counts, with Make admin / Remove admin and Suspend / Unsuspend.
// Nobody can change their own flags here, an admin can't be suspended, and a
// suspended person can't be made an admin (decisions file, D25).
export default function AdminUsersPage() {
  const { userId } = useAccount();
  const { state, reload } = useLoad(loadAdminUsers);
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
      <p className="text-sm text-gray-500">
        Everyone who uses GearForge. You see counts and dates, never anyone’s gear. An admin can’t be suspended: remove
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

Create `src/pages/admin/AdminInvitesPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { createInvite, inviteLink, loadInvites, revokeInvite, type Invite } from '../../lib/admin.ts';
import { formatDay } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

const STATUS_TONE = { pending: 'accent', used: 'neutral', revoked: 'warning' } as const;

// Invites (spec 2026-11-21, section 5): a one-time link the admin copies and
// sends by their own email or text. GearForge sends nothing.
export default function AdminInvitesPage() {
  const { state, reload } = useLoad(loadInvites);
  const [note, setNote] = useState('');
  const [link, setLink] = useState<string | null>(null);
  const [isCopied, setIsCopied] = useState(false);
  const [revoking, setRevoking] = useState<Invite | null>(null);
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

  function create() {
    void run(async () => {
      const code = await createInvite(note);
      setLink(inviteLink(code));
      setIsCopied(false);
      setNote('');
    });
  }

  async function copy() {
    if (!link) return;
    try {
      await navigator.clipboard.writeText(link);
      setIsCopied(true);
    } catch {
      setError('The browser wouldn’t copy it. Select the link and copy it yourself.');
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader title="Invites" back={BACK} />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              create();
            }}
          >
            <Input
              label="Who it's for"
              value={note}
              maxLength={200}
              onChange={(e) => setNote(e.target.value)}
              help="Only you and other admins see this, for example “Dave, paddling club”."
            />
            <Button type="submit" variant="primary" disabled={busy}>
              New invite
            </Button>
            {link && (
              <div className="space-y-2">
                <Input label="Invite link" readOnly value={link} help="Send it yourself, by email or text. It works once." />
                <div className="flex flex-wrap items-center gap-2">
                  <Button onClick={() => void copy()}>Copy link</Button>
                  {isCopied && <span className="text-sm text-gray-500">Copied.</span>}
                </div>
              </div>
            )}
          </form>
        </Card>
      </div>
      {error && <Alert tone="danger">Couldn't do that: {error}</Alert>}
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The invites couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && state.data.length === 0 && (
        <EmptyState title="No invites yet." description="Create one above and send the link to someone." />
      )}
      {state.status === 'ready' && state.data.length > 0 && (
        <Table>
          <THead>
            <Th>For</Th>
            <Th>Status</Th>
            <Th>Created</Th>
            <Th>Used by</Th>
            <Th />
          </THead>
          <TBody>
            {state.data.map((i) => (
              <Tr key={i.id}>
                <Td>{i.note ?? '—'}</Td>
                <Td>
                  <Badge tone={STATUS_TONE[i.status]}>{i.status}</Badge>
                </Td>
                <Td>{formatDay(i.createdAt)}</Td>
                <Td>{i.usedByEmail ? `${i.usedByEmail}, ${formatDay(i.usedAt)}` : '—'}</Td>
                <Td>
                  {i.status === 'pending' && i.code && (
                    <div className="flex flex-wrap gap-2">
                      <Button
                        disabled={busy}
                        onClick={() => {
                          setLink(inviteLink(i.code!));
                          setIsCopied(false);
                        }}
                      >
                        Show link
                      </Button>
                      <Button variant="danger" disabled={busy} onClick={() => setRevoking(i)}>
                        Revoke
                      </Button>
                    </div>
                  )}
                </Td>
              </Tr>
            ))}
          </TBody>
        </Table>
      )}
      <ConfirmDialog
        open={revoking !== null}
        title="Revoke this invite?"
        confirmLabel="Revoke"
        busy={busy}
        onCancel={() => setRevoking(null)}
        onConfirm={() => {
          const invite = revoking;
          setRevoking(null);
          if (invite) {
            void run(async () => {
              await revokeInvite(invite.id);
              setLink(null);
            });
          }
        }}
      >
        {revoking?.note ? `The link for “${revoking.note}” will stop working.` : 'The link will stop working.'} This can’t be undone.
      </ConfirmDialog>
    </div>
  );
}
~~~

Create `src/pages/admin/AdminTypesPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { addType, loadAdminTypes, renameType, type AdminType } from '../../lib/admin.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { forgetVocabulary } from '../../lib/vocabulary.ts';

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

// Gear types (spec 2026-11-21, section 5): add one, or rename one. A new
// type gets the standard fields (weight, brand, model, consumable). The key
// is made from the name once and never changes. There is no delete.
export default function AdminTypesPage() {
  const { state, reload } = useLoad(loadAdminTypes);
  const [name, setName] = useState('');
  const [editing, setEditing] = useState<AdminType | null>(null);
  const [newName, setNewName] = useState('');
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<string>) {
    setBusy(true);
    setError(null);
    setMessage(null);
    try {
      setMessage(await action());
      forgetVocabulary();
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader title="Gear types" back={BACK} />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void run(async () => {
                const key = await addType(name);
                setName('');
                return `Added, with the key ${key}.`;
              });
            }}
          >
            <Input
              label="New type"
              required
              maxLength={60}
              value={name}
              onChange={(e) => setName(e.target.value)}
              help="It gets the standard fields: weight, brand, model and consumable. Gear types are shared by every app on this project built on ForgeDB."
            />
            <Button type="submit" variant="primary" disabled={busy || name.trim() === ''}>
              Add type
            </Button>
          </form>
        </Card>
      </div>
      {message && <Alert tone="success">{message}</Alert>}
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The types couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <Table>
          <THead>
            <Th>Name</Th>
            <Th>Key</Th>
            <Th numeric>Items</Th>
            <Th />
          </THead>
          <TBody>
            {state.data.map((t) => (
              <Tr key={t.key}>
                <Td>
                  {editing?.key === t.key ? (
                    <form
                      className="flex flex-wrap items-end gap-2"
                      onSubmit={(e) => {
                        e.preventDefault();
                        void run(async () => {
                          await renameType(t.key, newName);
                          setEditing(null);
                          return 'Renamed. The key stays the same.';
                        });
                      }}
                    >
                      <Input label={`New name for ${t.name}`} required maxLength={60} value={newName} onChange={(e) => setNewName(e.target.value)} />
                      <Button type="submit" variant="primary" disabled={busy || newName.trim() === ''}>
                        Save
                      </Button>
                      <Button variant="ghost" onClick={() => setEditing(null)}>
                        Cancel
                      </Button>
                    </form>
                  ) : (
                    t.name
                  )}
                </Td>
                <Td>{t.key}</Td>
                <Td numeric>{t.itemCount}</Td>
                <Td>
                  {editing?.key !== t.key && (
                    <Button
                      disabled={busy}
                      onClick={() => {
                        setEditing(t);
                        setNewName(t.name);
                      }}
                    >
                      Rename
                    </Button>
                  )}
                </Td>
              </Tr>
            ))}
          </TBody>
        </Table>
      )}
    </div>
  );
}
~~~

Create `src/App.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Route, Routes } from 'react-router';
import RequireAdmin from './components/auth/RequireAdmin.tsx';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import AdminInvitesPage from './pages/admin/AdminInvitesPage.tsx';
import AdminPage from './pages/admin/AdminPage.tsx';
import AdminTypesPage from './pages/admin/AdminTypesPage.tsx';
import AdminUsersPage from './pages/admin/AdminUsersPage.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import HomePage from './pages/HomePage.tsx';
import KitDetailPage from './pages/kits/KitDetailPage.tsx';
import KitListPage from './pages/kits/KitListPage.tsx';
import NewKitPage from './pages/kits/NewKitPage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';
import NewTripPage from './pages/trips/NewTripPage.tsx';
import TripDetailPage from './pages/trips/TripDetailPage.tsx';
import TripListPage from './pages/trips/TripListPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route path="/gear" element={<GearListPage />} />
        <Route path="/gear/new" element={<ItemFormPage />} />
        <Route path="/gear/:itemId" element={<ItemFormPage />} />
        <Route path="/kits" element={<KitListPage />} />
        <Route path="/kits/new" element={<NewKitPage />} />
        <Route path="/kits/:kitId" element={<KitDetailPage />} />
        <Route path="/trips" element={<TripListPage />} />
        <Route path="/trips/new" element={<NewTripPage />} />
        <Route path="/trips/:tripId" element={<TripDetailPage />} />
        <Route element={<RequireAdmin />}>
          <Route path="/admin" element={<AdminPage />} />
          <Route path="/admin/users" element={<AdminUsersPage />} />
          <Route path="/admin/invites" element={<AdminInvitesPage />} />
          <Route path="/admin/types" element={<AdminTypesPage />} />
        </Route>
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
~~~

Create `docs/superpowers/Design.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge design system (v1 prototyping look)

The visual source of truth for GearForge v1. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: a prototyping look** (Shawn, 2026-11-15). It is dense and text-first, like a well-made spreadsheet. GearForge gets a fresh, real visual design of its own once the framework is built. Until then this file is binding.

Based on MyGear's `Design.MD` (same palette, same four button variants), with three changes:
- **Density:** the whitespace is tightened.
- **Tailwind v4:** the tokens live in CSS.
- **GearForge's own patterns:** lists, kits, trips and weights.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`).

## Principles

- **Dense, not cramped.** Tight rows and small gaps, so a trip with 40 items fits on one laptop screen without scrolling. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Neutral first, colour second.** The UI is mostly gray, white and black. Colour is for the one accent and for semantic states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Boring is correct.** No gradients, no animation for its own sake, no shadows on everything.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, …). The `gray` scale replaces Tailwind's default gray.

```css
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}
```

**Usage**
- **Page background:** `bg-gray-50`. Content surfaces are `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Borders and dividers:** `border-gray-200`.
- **Primary actions and links:** `accent-600`, hover `accent-700`.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

| Role | Classes |
|---|---|
| Page title (h1) | `text-xl font-semibold text-gray-900` |
| Section title (h2) | `text-base font-semibold text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-medium text-gray-700` |
| Table header, badge, small caption | `text-xs` (the only places `text-xs` is used) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

Use Tailwind's default line height.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `3` = 12px, `4` = 16px, `6` = 24px. **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-3 sm:px-4 py-4` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-3` |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-3 py-1.5` |
| Input | `px-2 py-1.5` |
| Table cell | `px-2 py-1` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- `rounded` (4px) for buttons, inputs, cards and panels. `rounded-full` only for badges.
- **No shadows**, except `shadow-lg` on the confirm dialog's panel, so it stands off the page.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-accent-600 text-white hover:bg-accent-700
secondary: bg-white text-gray-700 border border-gray-300 hover:bg-gray-50
danger:    bg-white text-danger-700 border border-danger-500 hover:bg-danger-50
ghost:     text-accent-600 hover:text-accent-700 hover:underline (no padding, border or background)
all but ghost: px-3 py-1.5 rounded text-sm font-medium
all:       disabled:opacity-50 disabled:cursor-not-allowed
           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all").

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-medium text-gray-700 mb-1
field:  w-full rounded border border-gray-300 bg-white px-2 py-1.5 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### WeightInput (`WeightInput.tsx`)

A number field with the user's unit shown at its right edge (`g`, or `oz`). The user types in their unit; the component reports **grams** (an integer) to its parent. Same field classes as Input. Empty means "no weight".

### Checkbox (`Checkbox.tsx`)

```
wrapper: inline-flex items-center gap-2 text-sm text-gray-700
box:     h-4 w-4 rounded border-gray-300 accent-accent-600
         focus:outline-none focus:ring-2 focus:ring-accent-500
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page.

### Card (`Card.tsx`)

`bg-white border border-gray-200 rounded p-3`. Use cards only where something must stand apart (a form, a summary). Lists and tables sit straight on a white panel, not in nested cards.

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
table:      w-full text-sm bg-white border border-gray-200 rounded
header row: bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide
cells:      px-2 py-1 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-gray-200, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th` and `Td`. `Th` and `Td` take `numeric` to right-align. The table scrolls sideways inside its own `overflow-x-auto` wrapper at phone width; the page never does.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line at every width over 400px:

```
row:  flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50
      [checkbox, trip only] [name, flex-1, truncate] [quantity] [weight] [badges] [row action]
```

Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns (`w-10` and `w-20`), so the columns line up down the list.

### Group header (`GroupHeader.tsx`)

The heading over one kit's rows on a trip, or over "Trip only":

```
flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1
  [name: text-sm font-semibold text-gray-900, flex-1] [ticked count "4/6": text-xs text-gray-500 tabular-nums]
  [Tick all: Button ghost]
```

### Weight summary (`WeightSummary.tsx`)

The totals strip at the top of a kit or trip:

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
  order: Total, Base, Worn, Consumables
  if unweighed_count > 0: text-warning-700 "3 items have no weight"
```

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium`. Tones:
- `neutral` (`bg-gray-100 text-gray-700`) for **worn** and **archived**;
- `accent` (`bg-accent-50 text-accent-700`) for **consumable**;
- `warning` (`bg-warning-50 text-warning-700`) for **no weight**.

On the admin pages (v1.1): `accent` for **admin** and a **pending** invite, `warning` for **suspended** and a **revoked** invite, `neutral` for a **used** invite.

### Figures (`Figures.tsx`)

A strip of labelled counts, laid out exactly like the weight summary: the admin report's totals (v1.1).

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
```

Prop `figures`: a list of `{ label, value }`. Weights never go in it (they are the weight summary's).

### Chip (`Chip.tsx`)

A filter that is switched on or off, such as a type on My gear. A row of chips sits in `flex flex-wrap gap-2`, and one of them ("All") clears the filter.

```
base:     inline-flex items-center rounded-full border px-2 py-0.5 text-sm
          focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
on:       bg-accent-50 border-accent-500 text-accent-700
off:      bg-white border-gray-300 text-gray-700 hover:bg-gray-50
```

It is a button with `aria-pressed`. Never use a chip for navigation (that is a ButtonLink) or for an action.

### Alert (`Alert.tsx`)

```
base:    rounded border p-2 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `text-sm font-medium text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4
panel:   w-full max-w-md rounded bg-white p-4 shadow-lg
title:   text-base font-semibold text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Page header (`PageHeader.tsx`)

The top of every signed-in page:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 text-xl font-semibold text-gray-900] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`.

### Nav (`Nav.tsx`)

```
bar:    bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4
title:  text-sm font-semibold text-gray-900 ("GearForge")
links:  text-sm text-gray-600 hover:text-gray-900; active: text-gray-900 font-medium
right:  the display name (text-sm text-gray-500) and Sign out (Button ghost)
```

Links: Gear, Kits, Trips, Profile, and **Admin** after them for app admins only (v1.1; `isAdmin` prop). The authenticated layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own). A detail page also has a "← Back to …" ghost link above its title.

## Layout

- **Every signed-in page:** Nav, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right.
- **Forms and settings:** single column, `max-w-md`.
- **Lists (gear, kits, trips):** full container width, a Table or a panel of List rows.
- **Phone width:** everything stacks to one column. A table scrolls inside its wrapper, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`).
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`).
- No shadows other than the dialog's.
- No `text-xs` for anything a person reads as body text.
- No second component that does an existing component's job.
~~~

Create `docs/superpowers/style-task.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# Loop instructions: styling and UI consistency

This keeps GearForge's UI consistent across many unattended loop passes, because "looks right" is something tests and type-checks don't catch. The worker prompt (rule 8) points every UI-touching step here.

## Before touching any UI code

1. Read `docs/superpowers/Design.md` if you haven't this session. It is the single source of truth for colours, spacing, type and component patterns.
2. Check `src/components/ui/` for a component that already does what you need (Button, ButtonLink, Input, Select, Textarea, WeightInput, Checkbox, Chip, Card, Table, ListRow, GroupHeader, WeightSummary, Figures, Badge, Alert, EmptyState, Spinner, ConfirmDialog, PageHeader, Nav). If it exists, import and use it. Never write a one-off version.
3. If the component you need is listed in `Design.md` but doesn't exist yet, create it in `src/components/ui/` exactly as `Design.md` describes, then use it.

## While building

- Use only the tokens, spacing scale and patterns in `Design.md`. No new hex value, no Tailwind colour outside the palette, no arbitrary value (`p-[13px]`), and no new shadow.
- If you genuinely need a pattern `Design.md` doesn't have, do both in the **same step**: add it to `Design.md` with the same level of detail as the existing entries, and implement it in `src/components/ui/`. Never improvise inline.
- Prefer composing existing components over new markup, even for a page that feels unique.

## Self-check before ticking a UI step

Run these from the worktree root. Each must print nothing:

```bash
grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'                     # arbitrary values (p-[13px], bg-[#fff]), in strings, templates or clsx()
grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'   # colours outside the palette
grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'   # shadows (only the dialog has one)
grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'   # hand-rolled buttons, including a multi-line <button
grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'  # hand-rolled checkboxes
grep -rnE 'window\.confirm' src/                                                    # native confirm
```

Then confirm by reading the step's own files:
- Weights, quantities and counts are right-aligned and `tabular-nums`, and are formatted only by `src/lib/weight.ts`.
- If a shared component was added, `Design.md` was updated in the same step.

If any check fails, fix it before ticking the step. Later steps tend to build on an inconsistency rather than fix it.

## Definition of done for a UI step

It renders and passes the gate, and also:
- it uses only `src/components/ui/` components and `Design.md` tokens;
- it doesn't duplicate an existing pattern with slightly different styling;
- it looks like it belongs on the same page as every other screen built so far.

## Escalation

If you keep wanting to deviate from `Design.md` for the same reason, the design system is missing something. Add it to `Design.md` properly; never deviate quietly.
~~~

- [x] **Step 3: Write the Admin link in Nav**

Only for app admins, so Pat's and Sam's crawls never reach `/admin` (Global Constraints 16).

Create `src/components/ui/Nav.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Link, NavLink } from 'react-router';
import Button from './Button.tsx';

const LINKS = [
  { to: '/gear', label: 'Gear' },
  { to: '/kits', label: 'Kits' },
  { to: '/trips', label: 'Trips' },
  { to: '/profile', label: 'Profile' },
];

function linkClass({ isActive }: { isActive: boolean }): string {
  return isActive ? 'text-sm text-gray-900 font-medium' : 'text-sm text-gray-600 hover:text-gray-900';
}

type NavProps = {
  displayName?: string | null;
  isAdmin?: boolean;
  onSignOut?: () => void;
};

// Rendered once by the signed-in layout for every signed-in page (Design.md:
// Nav). App admins also get an Admin link.
export default function Nav({ displayName, isAdmin = false, onSignOut }: NavProps) {
  const links = isAdmin ? [...LINKS, { to: '/admin', label: 'Admin' }] : LINKS;
  return (
    <nav className="bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4">
      <Link to="/" className="text-sm font-semibold text-gray-900">
        GearForge
      </Link>
      {links.map((l) => (
        <NavLink key={l.to} to={l.to} className={linkClass}>
          {l.label}
        </NavLink>
      ))}
      <div className="ml-auto flex items-center gap-4">
        {displayName && <span className="hidden sm:inline text-sm text-gray-500">{displayName}</span>}
        {onSignOut && (
          <Button variant="ghost" onClick={onSignOut}>
            Sign out
          </Button>
        )}
      </div>
    </nav>
  );
}
~~~

Create `src/components/auth/RequireAuth.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react';
import { Navigate, Outlet, useLocation, useNavigate } from 'react-router';
import { AccountContext, loadAccount, type Account, type AccountContextValue } from '../../auth/account.ts';
import { signOut, useSession } from '../../auth/session.tsx';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Nav from '../ui/Nav.tsx';
import PageHeader from '../ui/PageHeader.tsx';
import Spinner from '../ui/Spinner.tsx';

type Loaded = { userId: string; account: Account | null; error: string | null };

function Page({ children }: { children: ReactNode }) {
  return <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">{children}</main>;
}

// The signed-in layout. Nothing below it renders until the session and the
// account are known. It owns Nav for every signed-in page (a MyGear lesson),
// and sends anyone who hasn't finished first-time setup to /setup. A
// suspended person sees only the paused message, on every page. The account
// is loaded again on every move to another page (keeping the page shown
// meanwhile), so a suspension takes effect without a reload.
export default function RequireAuth() {
  const session = useSession();
  const location = useLocation();
  const navigate = useNavigate();
  const [loaded, setLoaded] = useState<Loaded | null>(null);
  const userId = session?.user.id ?? null;
  const email = session?.user.email ?? '';
  const pathname = location.pathname;

  useEffect(() => {
    if (!userId) return;
    let active = true;
    loadAccount(userId, email).then(
      (account) => {
        if (active) setLoaded({ userId, account, error: null });
      },
      (err: unknown) => {
        if (active) setLoaded({ userId, account: null, error: err instanceof Error ? err.message : String(err) });
      },
    );
    return () => {
      active = false;
    };
  }, [userId, email, pathname]);

  const refresh = useCallback(async () => {
    if (!userId) return;
    const account = await loadAccount(userId, email);
    setLoaded({ userId, account, error: null });
  }, [userId, email]);

  const value = useMemo<AccountContextValue | null>(
    () => (loaded?.account ? { ...loaded.account, refresh } : null),
    [loaded, refresh],
  );

  async function handleSignOut() {
    await signOut();
    navigate('/sign-in', { replace: true });
  }

  if (session === undefined) {
    return (
      <Page>
        <Spinner />
      </Page>
    );
  }
  if (session === null) return <Navigate to="/sign-in" replace />;
  if (!loaded || loaded.userId !== session.user.id) {
    return (
      <Page>
        <Spinner />
      </Page>
    );
  }
  if (loaded.error || !value) {
    return (
      <Page>
        <Alert tone="danger">Your account couldn't be loaded: {loaded.error}</Alert>
      </Page>
    );
  }

  if (value.isSuspended) {
    return (
      <Page>
        <div className="max-w-md space-y-4">
          <PageHeader title="Access paused" />
          <Alert tone="warning">Your access to GearForge is paused. Your gear, kits and trips are kept.</Alert>
          <Button variant="secondary" onClick={() => void handleSignOut()}>
            Sign out
          </Button>
        </div>
      </Page>
    );
  }

  const onSetup = location.pathname === '/setup';
  if (!value.isSetUp && !onSetup) return <Navigate to="/setup" replace />;
  if (value.isSetUp && onSetup) return <Navigate to="/" replace />;

  return (
    <AccountContext.Provider value={value}>
      <Nav displayName={value.displayName ?? value.email} isAdmin={value.isAdmin} onSignOut={handleSignOut} />
      <Page>
        <Outlet />
      </Page>
    </AccountContext.Provider>
  );
}
~~~

- [x] **Step 4: Verify Task 11**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The admin check makes Pat an admin and back, suspends and unsuspends Sam, creates two invites, signs up one account through a link, and adds a type; the lines after it delete what it made.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/admin.ts src/lib/dates.ts src/lib/vocabulary.ts src/components/ui/Figures.tsx src/components/auth/RequireAdmin.tsx src/pages/admin/AdminPage.tsx src/pages/admin/AdminUsersPage.tsx src/pages/admin/AdminInvitesPage.tsx src/pages/admin/AdminTypesPage.tsx src/App.tsx docs/superpowers/Design.md docs/superpowers/style-task.md src/components/ui/Nav.tsx src/components/auth/RequireAuth.tsx; do plan_match 11 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "14 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
grep -E '^  admin@gearforge\.test: ' /tmp/gf-app-check.log | grep -cF ' /admin/users /admin/invites /admin/types'; grep -E '^  (pat|sam)@gearforge\.test: ' /tmp/gf-app-check.log | grep -c '/admin'
# expect: two lines: 1, then 0   (the admin's crawl reaches all four admin pages by links; Pat's and Sam's never touch /admin)
timeout 60 psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -c "delete from gear.invite where note like 'CHECK %'; delete from forge.item where name like 'CHECK %'; delete from auth.users where email like 'check-%@gearforge.test'; delete from forge.type_trait where type_id in (select id from forge.type where key like 'check\_%'); delete from forge.type where key like 'check\_%'; update public.profile set is_admin = false where id in ('9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003'); update gear.profile_setting set is_suspended = false where profile_id in ('9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003')"
# expect: exit 0   (clears anything an interrupted run of the browser checks may have left: their accounts, invites, items and types, and Pat's and Sam's flags back to the seed's)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/admin-check.mjs <<'EOF'
// Task 11 check: the admin area in the production build, as Ada (admin) and Pat (not an admin).
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const NEW_EMAIL = 'check-admin-invite@gearforge.test';
const PAT = '9ea70000-0000-4000-8000-000000000002';
const SAM = '9ea70000-0000-4000-8000-000000000003';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const path = (page) => new URL(page.url()).pathname;
async function signIn(browser, url, email, secret) {
  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/sign-in`);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(secret);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL('**/gear', { timeout: 10000 });
  return page;
}
async function open(page, url, to, heading) {
  await page.goto(`${url}${to}`);
  await page.getByRole('heading', { level: 1, name: heading }).waitFor({ timeout: 10000 });
  await page.getByRole('table').waitFor({ timeout: 10000 });
  return (await page.getByRole('main').textContent()) ?? '';
}
async function confirm(page, rowName, button) {
  await page.getByRole('row', { name: rowName }).getByRole('button', { name: button, exact: true }).click();
  await page.getByRole('alertdialog').getByRole('button', { name: button, exact: true }).click();
  await page.getByRole('alertdialog').waitFor({ state: 'detached', timeout: 10000 });
  await page.waitForLoadState('networkidle');
}
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const pat = await signIn(browser, url, 'pat@gearforge.test', 'gearforge-pat');
  ok('Pat has no Admin link', (await pat.locator('nav').getByRole('link', { name: 'Admin' }).count()) === 0);
  await pat.goto(`${url}/admin/users`);
  await pat.waitForURL('**/gear', { timeout: 10000 }).catch(() => {});
  ok('Pat opening /admin/users goes to My gear', path(pat) === '/gear', path(pat));

  const ada = await signIn(browser, url, 'admin@gearforge.test', 'gearforge-admin');
  await ada.locator('nav').getByRole('link', { name: 'Admin' }).click();
  await ada.getByRole('table').waitFor({ timeout: 10000 });
  ok('the admin has an Admin link to the report', path(ada) === '/admin');
  const report = (await ada.getByRole('main').textContent()) ?? '';
  const people = sql('select count(*) from gear.profile_setting');
  ok('the report counts the GearForge users, and says nothing about other apps', report.includes(`People ${people}`) && !report.includes('Campsites'), `People ${people}`);
  ok("the per-person grid shows Pat's 27 items", ((await ada.getByRole('row', { name: /Pat Paddler/ }).textContent()) ?? '').includes('27'));

  const names = sql(`select string_agg(n, '|') from (select i.name as n from forge.item i join forge.household_member m on m.household_id = i.household_id where m.profile_id = '${PAT}' union select c.name from forge.collection c join forge.household_member m on m.household_id = c.household_id where m.profile_id = '${PAT}') x`).split('|');
  const pages = report + (await open(ada, url, '/admin/users', 'Users')) + (await open(ada, url, '/admin/invites', 'Invites')) + (await open(ada, url, '/admin/types', 'Gear types'));
  const typeNames = new Set(sql("select string_agg(name, '|') from forge.type").split('|'));
  const leaked = names.filter((n) => !typeNames.has(n) && pages.includes(n));
  ok(`no admin page shows any of Pat's ${names.length} item, kit or trip names`, names.length > 30 && leaked.length === 0, leaked.join(', '));

  await open(ada, url, '/admin/users', 'Users');
  const self = (await ada.getByRole('row', { name: /\(you\)/ }).textContent()) ?? '';
  ok('your own row has no buttons', self.includes('admin@gearforge.test') && (await ada.getByRole('row', { name: /\(you\)/ }).getByRole('button').count()) === 0);
  await confirm(ada, /Pat Paddler/, 'Make admin');
  ok('Make admin asks first, then makes Pat an admin', sql(`select is_admin from public.profile where id = '${PAT}'`) === 't');
  ok('an admin has no Suspend button (remove admin first)', (await ada.getByRole('row', { name: /Pat Paddler/ }).getByRole('button', { name: 'Suspend', exact: true }).count()) === 0);
  await confirm(ada, /Pat Paddler/, 'Remove admin');
  ok('Remove admin takes it away again', sql(`select is_admin from public.profile where id = '${PAT}'`) === 'f');
  await confirm(ada, /Sam Hiker/, 'Suspend');
  ok('Suspend pauses Sam', sql(`select is_suspended from gear.profile_setting where profile_id = '${SAM}'`) === 't');
  ok('and the list shows it, with no Make admin button', ((await ada.getByRole('row', { name: /Sam Hiker/ }).textContent()) ?? '').includes('suspended') &&
    (await ada.getByRole('row', { name: /Sam Hiker/ }).getByRole('button', { name: 'Make admin', exact: true }).count()) === 0);
  await confirm(ada, /Sam Hiker/, 'Unsuspend');
  ok('Unsuspend gives Sam access back', sql(`select is_suspended from gear.profile_setting where profile_id = '${SAM}'`) === 'f');

  await open(ada, url, '/admin/invites', 'Invites');
  await ada.getByLabel("Who it's for").fill('CHECK invite');
  await ada.getByRole('button', { name: 'New invite' }).click();
  await ada.getByLabel('Invite link').waitFor({ timeout: 10000 });
  const link = await ada.getByLabel('Invite link').inputValue();
  ok('New invite shows a one-time link', new RegExp(`^${url}/sign-up\\?invite=[A-Za-z0-9_-]{22}$`).test(link), link);
  const fresh = await (await browser.newContext()).newPage();
  await fresh.goto(link);
  await fresh.getByLabel('Email').fill(NEW_EMAIL);
  await fresh.getByLabel('Password').fill('check-admin-only');
  await fresh.getByRole('button', { name: 'Create account' }).click();
  await fresh.getByRole('button', { name: 'Continue' }).waitFor({ timeout: 10000 });
  await fresh.getByRole('button', { name: 'Continue' }).click();
  await fresh.waitForURL('**/gear', { timeout: 10000 }).catch(() => {});
  ok('someone signs up through the link and sets up', path(fresh) === '/gear', path(fresh));
  await open(ada, url, '/admin/invites', 'Invites');
  const used = (await ada.getByRole('row', { name: /CHECK invite/ }).textContent()) ?? '';
  ok('the invite now shows as used, by them', used.includes('used') && used.includes(NEW_EMAIL), used);
  await ada.getByLabel("Who it's for").fill('CHECK revoke');
  await ada.getByRole('button', { name: 'New invite' }).click();
  await ada.getByRole('row', { name: /CHECK revoke/ }).waitFor({ timeout: 10000 });
  await confirm(ada, /CHECK revoke/, 'Revoke');
  ok('Revoke asks first, then revokes it', sql("select count(*) from gear.invite where note = 'CHECK revoke' and revoked_at is not null") === '1' &&
    ((await ada.getByRole('row', { name: /CHECK revoke/ }).textContent()) ?? '').includes('revoked'));

  await open(ada, url, '/admin/types', 'Gear types');
  await ada.getByLabel('New type').fill('Check bear canister');
  await ada.getByRole('button', { name: 'Add type' }).click();
  await ada.getByText('Added, with the key check_bear_canister.').waitFor({ timeout: 10000 });
  ok('Add type makes the key from the name', sql("select count(*) from forge.type_trait tt join forge.type t on t.id = tt.type_id where t.key = 'check_bear_canister'") === '4');
  await ada.getByRole('row', { name: /Check bear canister/ }).getByRole('button', { name: 'Rename' }).click();
  await ada.getByLabel('New name for Check bear canister').fill('Check bear can');
  await ada.getByRole('button', { name: 'Save' }).click();
  await ada.getByText('Renamed. The key stays the same.').waitFor({ timeout: 10000 });
  ok('Rename changes the name and keeps the key', sql("select name from forge.type where key = 'check_bear_canister'") === 'Check bear can' &&
    ((await ada.getByRole('row', { name: /Check bear can/ }).textContent()) ?? '').includes('check_bear_canister'));
  await pat.goto(`${url}/gear/new`);
  await pat.getByLabel('Type').waitFor({ timeout: 10000 });
  ok('the new type is offered on the add-item form', (await pat.getByLabel('Type').locator('option', { hasText: 'Check bear can' }).count()) === 1);
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 300 node /tmp/gf-checks/admin-check.mjs; echo "admin check exit $?"
# expect: 20 PASS lines and no FAIL line, then "admin check exit 0"
timeout 60 psql "$DATABASE_URL" -X -q -t -A -v ON_ERROR_STOP=1 -c "delete from forge.type_trait where type_id in (select id from forge.type where key like 'check\_%'); with i as (delete from gear.invite where note like 'CHECK %' returning 1), u as (delete from auth.users where email like 'check-%@gearforge.test' returning 1), t as (delete from forge.type where key like 'check\_%' returning 1) select (select count(*) from i) || ',' || (select count(*) from u) || ',' || (select count(*) from t)"
# expect: 2,1,1   (the check's two invites, its one account and its one type existed, and are now deleted)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select string_agg(is_admin::text, ',' order by id) from public.profile where id in ('9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003')) || ' ' || (select string_agg(is_suspended::text, ',' order by profile_id) from gear.profile_setting where profile_id in ('9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003'))"
# expect: false,false false,false   (Pat and Sam are back as the seed has them)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ && echo SUPABASE UNCHANGED
# expect: SUPABASE UNCHANGED
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
{ grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
grep -rln "rpc('admin_" src/ | grep -vx 'src/lib/admin.ts'; echo "admin calls grep exit $?"
# expect: only the line "admin calls grep exit 1"   (every admin call is in src/lib/admin.ts)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/admin.ts -e src/lib/dates.ts -e src/lib/vocabulary.ts -e src/components/ui/Figures.tsx -e src/components/auth/RequireAdmin.tsx -e src/pages/admin/AdminPage.tsx -e src/pages/admin/AdminUsersPage.tsx -e src/pages/admin/AdminInvitesPage.tsx -e src/pages/admin/AdminTypesPage.tsx -e src/App.tsx -e docs/superpowers/Design.md -e docs/superpowers/style-task.md -e src/components/ui/Nav.tsx -e src/components/auth/RequireAuth.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 5: Commit Task 11**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src docs/superpowers/Design.md docs/superpowers/style-task.md ralphloop/task.md
git commit -m "Task 11: the admin area: report, users, invites and gear types"
```

**QC (for Shawn, in the browser):**
- Sign in as `admin@gearforge.test`: Nav ends with Admin. The report shows the totals (people, active in 7 and 30 days, suspended, admins; invites pending and used; items, kits and trips), then everyone who uses GearForge, most recently active first, with counts and dates only.
- Users: everyone who uses GearForge (decisions file, D2). Make Pat an admin and remove it again, and suspend and unsuspend Sam; each asks first. Your own row has no buttons, an admin's row has no Suspend, and a suspended person's has no Make admin.
- Invites: New invite with a note shows a link and Copy link. Open it in a private window, sign up, set up; back on Invites it shows as used, with that email. Revoke a pending one.
- Gear types: add "Bear canister" (key `bear_canister`), rename it, and see it in Pat's Add item form. There is no delete: remove it in Studio if you don't want it.
- Sign in as Pat: no Admin link, and `/admin` goes to My gear.
- No admin page shows anyone's item, kit or trip names.

---

## Task 12: Paging through gear

**Files:** Create `src/lib/gearFilter.ts`, `src/components/ui/Pager.tsx`. Replace `src/lib/items.ts`, `src/pages/gear/GearListPage.tsx`, `src/pages/gear/ItemFormPage.tsx`, `docs/superpowers/Design.md` and `docs/superpowers/style-task.md` (Pager added).

**Interfaces:** Consumes: `loadItem(id)`, `GearItem` (Task 5); the UI components (Tasks 2 and 5). Produces: `loadItems()` ordered by name, then id, so items with the same name keep one order (decisions file, D30); `type GearFilter = { typeKey, search, showArchived }`, `readFilter(params)`, `filterParams(filter)`, `filterQuery(filter)` (`''` or `?type=…&q=…&archived=1`), `shownItems`, `filterItems`, `pageOf(items, filter, id)` (`{ position, total, previousId, nextId }` or `null`); `Pager({ position, total, previousTo, nextTo })`; My gear keeps its filter in the address, and an item's page shows "← Previous · 3 of 27 · Next →" through that filtered list, with every way back keeping it.

- [x] **Step 1: Write the gear filter and the Pager, and add Pager to Design.md**

`items.ts` changes in one line: `loadItems()` also orders by id.

Create `src/lib/items.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';
import type { TypeDef } from './vocabulary.ts';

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
};

// What the add and edit form saves: the name, the type, and a value for each
// of the type's traits (null or '' means none).
export type ItemDraft = {
  name: string;
  type: TypeDef;
  values: Record<string, TraitValue | null>;
};

const ITEM_COLUMNS =
  'id, name, is_active, item_type(is_primary, type(id, key, name)), item_trait(value_text, value_num, value_bool, value_date, trait(key))';

type ItemRow = {
  id: number;
  name: string;
  is_active: boolean;
  item_type: { is_primary: boolean; type: { id: number; key: string; name: string } | null }[];
  item_trait: {
    value_text: string | null;
    value_num: number | null;
    value_bool: boolean | null;
    value_date: string | null;
    trait: { key: string } | null;
  }[];
};

function toGearItem(row: ItemRow): GearItem {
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
  };
}

export function itemWeight(item: GearItem): number | null {
  return typeof item.values.weight === 'number' ? item.values.weight : null;
}

export function itemText(item: GearItem, key: string): string {
  const value = item.values[key];
  return typeof value === 'string' ? value : '';
}

export function isConsumable(item: GearItem): boolean {
  return item.values.consumable === true;
}

// Every item of the person's household, by name, then by id, so two items
// with the same name always come in the same order (paging relies on it).
export async function loadItems(): Promise<GearItem[]> {
  const { data, error } = await supabase.schema('forge').from('item').select(ITEM_COLUMNS).order('name').order('id');
  failOn(error);
  return ((data ?? []) as ItemRow[]).map(toGearItem);
}

export async function loadItem(id: number): Promise<GearItem | null> {
  const { data, error } = await supabase.schema('forge').from('item').select(ITEM_COLUMNS).eq('id', id).maybeSingle();
  failOn(error);
  return data ? toGearItem(data as ItemRow) : null;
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

// One call, one transaction: gear.save_item writes the name, the primary
// type and every trait value together, under the caller's row level security
// (a false boolean is stored as no row). A new item goes to the person's
// default household.
export async function createItem(draft: ItemDraft): Promise<number> {
  const { data, error } = await supabase
    .schema('gear')
    .rpc('save_item', { p_name: draft.name.trim(), p_type_key: draft.type.key, p_values: draftValues(draft) });
  failOn(error);
  return data!;
}

export async function updateItem(item: GearItem, draft: ItemDraft): Promise<void> {
  const { error } = await supabase.schema('gear').rpc('save_item', {
    p_name: draft.name.trim(),
    p_type_key: draft.type.key,
    p_values: draftValues(draft),
    p_item_id: item.id,
  });
  failOn(error);
}

export async function setItemArchived(id: number, isArchived: boolean): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').update({ is_active: !isArchived }).eq('id', id);
  failOn(error);
}

// How many kits and trips list the item directly (for the delete dialog).
export async function countItemEntries(id: number): Promise<number> {
  const { count, error } = await supabase
    .schema('forge')
    .from('item_collection')
    .select('item_id', { count: 'exact', head: true })
    .eq('item_id', id);
  failOn(error);
  return count ?? 0;
}

// Deleting an item removes it from every kit and trip; the lists survive.
export async function deleteItem(id: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').delete().eq('id', id);
  failOn(error);
}
~~~

Create `src/lib/gearFilter.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import type { GearItem } from './items.ts';

// The gear list's filter (spec 2026-11-21, section 3): a type chip, the name
// search and "Show archived". It lives in the address (?type=tent&q=pad&
// archived=1), so an item's page can page through exactly the list the
// person came from, in the same order. No filter means all active gear.
export type GearFilter = { typeKey: string | null; search: string; showArchived: boolean };

export function readFilter(params: URLSearchParams): GearFilter {
  const typeKey = params.get('type');
  return {
    typeKey: typeKey === null || typeKey === '' ? null : typeKey,
    search: params.get('q') ?? '',
    showArchived: params.get('archived') === '1',
  };
}

export function filterParams(filter: GearFilter): URLSearchParams {
  const params = new URLSearchParams();
  if (filter.typeKey !== null) params.set('type', filter.typeKey);
  if (filter.search !== '') params.set('q', filter.search);
  if (filter.showArchived) params.set('archived', '1');
  return params;
}

// '' for no filter, otherwise '?…', to add to /gear or /gear/<id>.
export function filterQuery(filter: GearFilter): string {
  const query = filterParams(filter).toString();
  return query === '' ? '' : `?${query}`;
}

// The gear "Show archived" lets through; the type chips are made from these.
export function shownItems(items: GearItem[], filter: GearFilter): GearItem[] {
  return items.filter((i) => filter.showArchived || i.isActive);
}

// The rows the list shows, in the order loadItems() gives (by name, then id).
export function filterItems(items: GearItem[], filter: GearFilter): GearItem[] {
  const needle = filter.search.trim().toLowerCase();
  return shownItems(items, filter).filter(
    (i) => (filter.typeKey === null || i.typeKey === filter.typeKey) && i.name.toLowerCase().includes(needle),
  );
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
~~~

Create `src/components/ui/Pager.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import Button from './Button.tsx';
import ButtonLink from './ButtonLink.tsx';

type PagerProps = {
  position: number;
  total: number;
  previousTo: string | null;
  nextTo: string | null;
};

// "← Previous · 3 of 27 · Next →" (Design.md: Pager). Previous and Next are
// links, so every page stays reachable by <a href>; at either end the button
// is shown disabled instead. No wrap-around.
export default function Pager({ position, total, previousTo, nextTo }: PagerProps) {
  return (
    <div role="group" aria-label="Previous and next" className="flex flex-wrap items-center gap-2 text-sm">
      {previousTo ? (
        <ButtonLink to={previousTo} variant="ghost">
          ← Previous
        </ButtonLink>
      ) : (
        <Button variant="ghost" disabled>
          ← Previous
        </Button>
      )}
      <span className="text-gray-500" aria-hidden="true">
        ·
      </span>
      <span className="text-gray-500 tabular-nums">
        {position} of {total}
      </span>
      <span className="text-gray-500" aria-hidden="true">
        ·
      </span>
      {nextTo ? (
        <ButtonLink to={nextTo} variant="ghost">
          Next →
        </ButtonLink>
      ) : (
        <Button variant="ghost" disabled>
          Next →
        </Button>
      )}
    </div>
  );
}
~~~

Create `docs/superpowers/Design.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge design system (v1 prototyping look)

The visual source of truth for GearForge v1. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: a prototyping look** (Shawn, 2026-11-15). It is dense and text-first, like a well-made spreadsheet. GearForge gets a fresh, real visual design of its own once the framework is built. Until then this file is binding.

Based on MyGear's `Design.MD` (same palette, same four button variants), with three changes:
- **Density:** the whitespace is tightened.
- **Tailwind v4:** the tokens live in CSS.
- **GearForge's own patterns:** lists, kits, trips and weights.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`).

## Principles

- **Dense, not cramped.** Tight rows and small gaps, so a trip with 40 items fits on one laptop screen without scrolling. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Neutral first, colour second.** The UI is mostly gray, white and black. Colour is for the one accent and for semantic states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Boring is correct.** No gradients, no animation for its own sake, no shadows on everything.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, …). The `gray` scale replaces Tailwind's default gray.

```css
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}
```

**Usage**
- **Page background:** `bg-gray-50`. Content surfaces are `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Borders and dividers:** `border-gray-200`.
- **Primary actions and links:** `accent-600`, hover `accent-700`.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

| Role | Classes |
|---|---|
| Page title (h1) | `text-xl font-semibold text-gray-900` |
| Section title (h2) | `text-base font-semibold text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-medium text-gray-700` |
| Table header, badge, small caption | `text-xs` (the only places `text-xs` is used) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

Use Tailwind's default line height.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `3` = 12px, `4` = 16px, `6` = 24px. **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-3 sm:px-4 py-4` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-3` |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-3 py-1.5` |
| Input | `px-2 py-1.5` |
| Table cell | `px-2 py-1` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- `rounded` (4px) for buttons, inputs, cards and panels. `rounded-full` only for badges.
- **No shadows**, except `shadow-lg` on the confirm dialog's panel, so it stands off the page.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-accent-600 text-white hover:bg-accent-700
secondary: bg-white text-gray-700 border border-gray-300 hover:bg-gray-50
danger:    bg-white text-danger-700 border border-danger-500 hover:bg-danger-50
ghost:     text-accent-600 hover:text-accent-700 hover:underline (no padding, border or background)
all but ghost: px-3 py-1.5 rounded text-sm font-medium
all:       disabled:opacity-50 disabled:cursor-not-allowed
           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all").

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-medium text-gray-700 mb-1
field:  w-full rounded border border-gray-300 bg-white px-2 py-1.5 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### WeightInput (`WeightInput.tsx`)

A number field with the user's unit shown at its right edge (`g`, or `oz`). The user types in their unit; the component reports **grams** (an integer) to its parent. Same field classes as Input. Empty means "no weight".

### Checkbox (`Checkbox.tsx`)

```
wrapper: inline-flex items-center gap-2 text-sm text-gray-700
box:     h-4 w-4 rounded border-gray-300 accent-accent-600
         focus:outline-none focus:ring-2 focus:ring-accent-500
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page.

### Card (`Card.tsx`)

`bg-white border border-gray-200 rounded p-3`. Use cards only where something must stand apart (a form, a summary). Lists and tables sit straight on a white panel, not in nested cards.

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
table:      w-full text-sm bg-white border border-gray-200 rounded
header row: bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide
cells:      px-2 py-1 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-gray-200, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th` and `Td`. `Th` and `Td` take `numeric` to right-align. The table scrolls sideways inside its own `overflow-x-auto` wrapper at phone width; the page never does.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line at every width over 400px:

```
row:  flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50
      [checkbox, trip only] [name, flex-1, truncate] [quantity] [weight] [badges] [row action]
```

Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns (`w-10` and `w-20`), so the columns line up down the list.

### Group header (`GroupHeader.tsx`)

The heading over one kit's rows on a trip, or over "Trip only":

```
flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1
  [name: text-sm font-semibold text-gray-900, flex-1] [ticked count "4/6": text-xs text-gray-500 tabular-nums]
  [Tick all: Button ghost]
```

### Weight summary (`WeightSummary.tsx`)

The totals strip at the top of a kit or trip:

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
  order: Total, Base, Worn, Consumables
  if unweighed_count > 0: text-warning-700 "3 items have no weight"
```

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium`. Tones:
- `neutral` (`bg-gray-100 text-gray-700`) for **worn** and **archived**;
- `accent` (`bg-accent-50 text-accent-700`) for **consumable**;
- `warning` (`bg-warning-50 text-warning-700`) for **no weight**.

On the admin pages (v1.1): `accent` for **admin** and a **pending** invite, `warning` for **suspended** and a **revoked** invite, `neutral` for a **used** invite.

### Figures (`Figures.tsx`)

A strip of labelled counts, laid out exactly like the weight summary: the admin report's totals (v1.1).

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
```

Prop `figures`: a list of `{ label, value }`. Weights never go in it (they are the weight summary's).

### Chip (`Chip.tsx`)

A filter that is switched on or off, such as a type on My gear. A row of chips sits in `flex flex-wrap gap-2`, and one of them ("All") clears the filter.

```
base:     inline-flex items-center rounded-full border px-2 py-0.5 text-sm
          focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
on:       bg-accent-50 border-accent-500 text-accent-700
off:      bg-white border-gray-300 text-gray-700 hover:bg-gray-50
```

It is a button with `aria-pressed`. Never use a chip for navigation (that is a ButtonLink) or for an action.

### Alert (`Alert.tsx`)

```
base:    rounded border p-2 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `text-sm font-medium text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4
panel:   w-full max-w-md rounded bg-white p-4 shadow-lg
title:   text-base font-semibold text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Pager (`Pager.tsx`)

Previous and next through a list, above an item's form (v1.1): "← Previous · 3 of 27 · Next →".

```
flex flex-wrap items-center gap-2 text-sm
  [← Previous: ButtonLink ghost] [· text-gray-500] [3 of 27: text-gray-500 tabular-nums] [·] [Next →: ButtonLink ghost]
```

Previous and Next are links (so the console check can follow them). At either end that one is a disabled ghost Button instead: no wrap-around. The links keep the list's filter in the address, so paging follows the list the person came from.

### Page header (`PageHeader.tsx`)

The top of every signed-in page:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 text-xl font-semibold text-gray-900] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`.

### Nav (`Nav.tsx`)

```
bar:    bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4
title:  text-sm font-semibold text-gray-900 ("GearForge")
links:  text-sm text-gray-600 hover:text-gray-900; active: text-gray-900 font-medium
right:  the display name (text-sm text-gray-500) and Sign out (Button ghost)
```

Links: Gear, Kits, Trips, Profile, and **Admin** after them for app admins only (v1.1; `isAdmin` prop). The authenticated layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own). A detail page also has a "← Back to …" ghost link above its title.

## Layout

- **Every signed-in page:** Nav, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right.
- **Forms and settings:** single column, `max-w-md`.
- **Lists (gear, kits, trips):** full container width, a Table or a panel of List rows.
- **Phone width:** everything stacks to one column. A table scrolls inside its wrapper, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`).
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`).
- No shadows other than the dialog's.
- No `text-xs` for anything a person reads as body text.
- No second component that does an existing component's job.
~~~

Create `docs/superpowers/style-task.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# Loop instructions: styling and UI consistency

This keeps GearForge's UI consistent across many unattended loop passes, because "looks right" is something tests and type-checks don't catch. The worker prompt (rule 8) points every UI-touching step here.

## Before touching any UI code

1. Read `docs/superpowers/Design.md` if you haven't this session. It is the single source of truth for colours, spacing, type and component patterns.
2. Check `src/components/ui/` for a component that already does what you need (Button, ButtonLink, Input, Select, Textarea, WeightInput, Checkbox, Chip, Card, Table, ListRow, GroupHeader, WeightSummary, Figures, Badge, Alert, EmptyState, Spinner, ConfirmDialog, Pager, PageHeader, Nav). If it exists, import and use it. Never write a one-off version.
3. If the component you need is listed in `Design.md` but doesn't exist yet, create it in `src/components/ui/` exactly as `Design.md` describes, then use it.

## While building

- Use only the tokens, spacing scale and patterns in `Design.md`. No new hex value, no Tailwind colour outside the palette, no arbitrary value (`p-[13px]`), and no new shadow.
- If you genuinely need a pattern `Design.md` doesn't have, do both in the **same step**: add it to `Design.md` with the same level of detail as the existing entries, and implement it in `src/components/ui/`. Never improvise inline.
- Prefer composing existing components over new markup, even for a page that feels unique.

## Self-check before ticking a UI step

Run these from the worktree root. Each must print nothing:

```bash
grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'                     # arbitrary values (p-[13px], bg-[#fff]), in strings, templates or clsx()
grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'   # colours outside the palette
grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'   # shadows (only the dialog has one)
grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'   # hand-rolled buttons, including a multi-line <button
grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'  # hand-rolled checkboxes
grep -rnE 'window\.confirm' src/                                                    # native confirm
```

Then confirm by reading the step's own files:
- Weights, quantities and counts are right-aligned and `tabular-nums`, and are formatted only by `src/lib/weight.ts`.
- If a shared component was added, `Design.md` was updated in the same step.

If any check fails, fix it before ticking the step. Later steps tend to build on an inconsistency rather than fix it.

## Definition of done for a UI step

It renders and passes the gate, and also:
- it uses only `src/components/ui/` components and `Design.md` tokens;
- it doesn't duplicate an existing pattern with slightly different styling;
- it looks like it belongs on the same page as every other screen built so far.

## Escalation

If you keep wanting to deviate from `Design.md` for the same reason, the design system is missing something. Add it to `Design.md` properly; never deviate quietly.
~~~

- [x] **Step 2: Write My gear's filter in the address, and the pager on an item's page**

My gear reads its filter from state, so a chip or a keystroke shows at once, and writes it to the address as well (v1's gear check clicks and reads straight away). The item page loads the whole list once to find its place in it.

Create `src/pages/gear/GearListPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { Link, useSearchParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import Chip from '../../components/ui/Chip.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { filterItems, filterParams, filterQuery, readFilter, shownItems, type GearFilter } from '../../lib/gearFilter.ts';
import { isConsumable, itemText, itemWeight, loadItems } from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

export default function GearListPage() {
  const { weightUnit } = useAccount();
  const { state } = useLoad(loadItems);
  // The filter is kept in the address too, so an item's page can page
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
  const { typeKey, search, showArchived } = filter;
  function setFilter(change: Partial<GearFilter>) {
    const next = { ...filter, ...change };
    setFilterState(next);
    setParams(filterParams(next), { replace: true });
  }

  const items = state.status === 'ready' ? state.data : [];
  // One chip per type the shown gear uses, by name.
  const byKey = new Map<string, string>();
  for (const i of shownItems(items, filter)) if (i.typeKey && i.typeName) byKey.set(i.typeKey, i.typeName);
  const types = [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  const rows = filterItems(items, filter);
  const itemQuery = filterQuery(filter);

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
        <EmptyState title="No gear yet." description="Add your first item." action={addItem} />
      )}
      {state.status === 'ready' && items.length > 0 && (
        <>
          <div className="flex flex-wrap items-end gap-2">
            <div className="w-full sm:w-64">
              <Input label="Search by name" type="search" value={search} onChange={(e) => setFilter({ search: e.target.value })} />
            </div>
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setFilter({ showArchived: e.target.checked })} />
          </div>
          <div className="flex flex-wrap gap-2">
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
            <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />
          ) : (
            <Table>
              <THead>
                <Th>Name</Th>
                <Th>Type</Th>
                <Th>Brand</Th>
                <Th numeric>Weight</Th>
                <Th />
              </THead>
              <TBody>
                {rows.map((item) => (
                  <Tr key={item.id}>
                    <Td>
                      <Link to={`/gear/${item.id}${itemQuery}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {item.name}
                      </Link>
                    </Td>
                    <Td>{item.typeName ?? ''}</Td>
                    <Td>{itemText(item, 'brand')}</Td>
                    <Td numeric>{formatWeight(itemWeight(item), weightUnit)}</Td>
                    <Td>
                      <div className="flex flex-wrap gap-2">
                        {isConsumable(item) && <Badge tone="accent">consumable</Badge>}
                        {itemWeight(item) === null && <Badge tone="warning">no weight</Badge>}
                        {!item.isActive && <Badge tone="neutral">archived</Badge>}
                      </div>
                    </Td>
                  </Tr>
                ))}
              </TBody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}
~~~

Create `src/pages/gear/ItemFormPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useState, type ReactNode } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { useAccount, type WeightUnit } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Pager from '../../components/ui/Pager.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightInput from '../../components/ui/WeightInput.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { filterQuery, pageOf, readFilter } from '../../lib/gearFilter.ts';
import {
  countItemEntries,
  createItem,
  deleteItem,
  loadItem,
  loadItems,
  setItemArchived,
  updateItem,
  type GearItem,
  type TraitValue,
} from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { CONSUMABLE_TYPE_KEYS, loadVocabulary, type TraitDef, type Vocabulary } from '../../lib/vocabulary.ts';

// One-line hints at the point of use, by trait key.
const HINTS: Record<string, string> = {
  weight: 'Leave it empty if you haven’t weighed it yet.',
  consumable: 'Used up on a trip, like food or fuel. It counts toward consumable weight, not base weight.',
};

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
    const vocabulary = await loadVocabulary();
    const isExisting = id !== null && Number.isInteger(id);
    const [item, items] = isExisting ? await Promise.all([loadItem(id), loadItems()]) : [null, []];
    return { vocabulary, item, items };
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
  return <ItemForm key={id ?? 'new'} vocabulary={state.data.vocabulary} item={state.data.item} listPath={listPath} pager={pager} />;
}

type FieldProps = {
  trait: TraitDef;
  value: TraitValue | null;
  unit: WeightUnit;
  onChange: (value: TraitValue | null, isValid?: boolean) => void;
};

// One trait's field, chosen by its data type (spec: the type's fields appear
// once it is chosen).
function TraitField({ trait, value, unit, onChange }: FieldProps) {
  const hint = HINTS[trait.key];
  if (trait.dataType === 'number' && trait.key === 'weight') {
    return (
      <WeightInput
        label={trait.label}
        unit={unit}
        initialGrams={typeof value === 'number' ? value : null}
        help={hint}
        onChange={({ grams, isValid }) => onChange(grams, isValid)}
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
  return (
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
}

type ItemFormProps = { vocabulary: Vocabulary; item: GearItem | null; listPath: string; pager: ReactNode };

function ItemForm({ vocabulary, item, listPath, pager }: ItemFormProps) {
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const [typeId, setTypeId] = useState<number | null>(item?.typeId ?? null);
  const [name, setName] = useState(item?.name ?? '');
  const [values, setValues] = useState<Record<string, TraitValue | null>>(item?.values ?? {});
  const [invalid, setInvalid] = useState<Set<string>>(new Set());
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [confirming, setConfirming] = useState<number | null>(null);

  const type = vocabulary.types.find((t) => t.id === typeId) ?? null;
  const canSave = type !== null && name.trim() !== '' && invalid.size === 0 && !busy;

  function chooseType(next: string) {
    const nextType = vocabulary.types.find((t) => String(t.id) === next) ?? null;
    setTypeId(nextType?.id ?? null);
    // The add form pre-ticks consumable for food, fuel and water.
    if (!item && nextType) setValues((v) => ({ ...v, consumable: CONSUMABLE_TYPE_KEYS.has(nextType.key) }));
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

  function save() {
    if (!type) return;
    void run(async () => {
      const draft = { name, type, values };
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
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              save();
            }}
          >
            {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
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
                {type.traits.map((trait) => (
                  <TraitField
                    key={trait.key}
                    trait={trait}
                    unit={weightUnit}
                    value={values[trait.key] ?? null}
                    onChange={(value, isValid) => setValue(trait.key, value, isValid)}
                  />
                ))}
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

- [x] **Step 3: Verify Task 12**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The paging check re-saves one of Pat's items unchanged and adds two items named `CHECK twin`, which it deletes; v1's gear check (Task 5, taken again from the plan on `main`) deletes the item it adds.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/items.ts src/lib/gearFilter.ts src/components/ui/Pager.tsx docs/superpowers/Design.md docs/superpowers/style-task.md src/pages/gear/GearListPage.tsx src/pages/gear/ItemFormPage.tsx; do plan_match 12 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "7 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/paging-check.mjs <<'EOF'
// Task 12 check: Previous and Next on an item's page follow the gear list's filter, in the production build, as Pat.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const PAT = '9ea70000-0000-4000-8000-000000000002';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const id = (name) => sql(`select i.id from forge.item i join forge.household_member m on m.household_id = i.household_id where m.profile_id = '${PAT}' and i.name = '${name}'`);
const where = (page) => { const u = new URL(page.url()); return u.pathname + u.search; };
async function title(page, name) {
  await page.getByRole('heading', { level: 1, name }).waitFor({ timeout: 10000 });
}
const pager = (page) => page.getByRole('group', { name: 'Previous and next' });
// The pager's text without spaces (its parts are flex items, so textContent has none between them).
const squash = (text) => text.replace(/\s+/g, '');
async function pagerText(page) {
  return squash((await pager(page).textContent({ timeout: 10000 })) ?? '');
}
const isOff = async (page, label) => (await pager(page).getByRole('button', { name: label }).count()) === 1 &&
  (await pager(page).getByRole('button', { name: label }).isDisabled());
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const pat = await (await browser.newContext()).newPage();
  await pat.goto(`${url}/sign-in`);
  await pat.getByLabel('Email').fill('pat@gearforge.test');
  await pat.getByLabel('Password').fill('gearforge-pat');
  await pat.getByRole('button', { name: 'Sign in' }).click();
  await pat.getByRole('table').waitFor({ timeout: 10000 });

  await pat.getByRole('button', { name: 'Food', exact: true }).click();
  await pat.waitForURL('**/gear?type=food', { timeout: 10000 }).catch(() => {});
  ok('a type chip puts the filter in the address', where(pat) === '/gear?type=food', where(pat));
  await pat.getByRole('link', { name: 'Dinner, freeze-dried' }).click();
  await title(pat, 'Dinner, freeze-dried');
  ok('the item link carries the filter', where(pat) === `/gear/${id('Dinner, freeze-dried')}?type=food`, where(pat));
  ok('the first of the filtered list shows "1 of 2"', (await pagerText(pat)) === squash('← Previous · 1 of 2 · Next →'), await pagerText(pat));
  ok('and Previous is disabled there', await isOff(pat, '← Previous'));
  await pager(pat).getByRole('link', { name: 'Next →' }).click();
  await title(pat, 'Trail mix');
  ok('Next goes to the next item of the filtered list', where(pat) === `/gear/${id('Trail mix')}?type=food`, where(pat));
  ok('the last shows "2 of 2", with Next disabled (no wrap-around)', (await pagerText(pat)) === squash('← Previous · 2 of 2 · Next →') && (await isOff(pat, 'Next →')));
  await pager(pat).getByRole('link', { name: '← Previous' }).click();
  await title(pat, 'Dinner, freeze-dried');
  ok('Previous goes back', where(pat) === `/gear/${id('Dinner, freeze-dried')}?type=food`, where(pat));
  await pat.getByRole('button', { name: 'Save' }).click();
  await pat.waitForURL('**/gear?type=food', { timeout: 10000 }).catch(() => {});
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  ok('Save returns to the same filtered list', where(pat) === '/gear?type=food' &&
    (await pat.getByRole('button', { name: 'Food', exact: true }).getAttribute('aria-pressed')) === 'true', where(pat));

  await pat.goto(`${url}/gear?q=pad`);
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  const names = await pat.locator('tbody tr td:first-child').allTextContents();
  ok('the search in the address filters the list', names.join(',') === 'Canoe paddle,Sleeping pad', names.join(','));
  await pat.getByRole('link', { name: 'Canoe paddle' }).click();
  await title(pat, 'Canoe paddle');
  ok('a search pages too', (await pagerText(pat)) === squash('← Previous · 1 of 2 · Next →'), await pagerText(pat));
  await pat.getByRole('link', { name: '← Back to gear' }).click();
  await pat.waitForURL('**/gear?q=pad', { timeout: 10000 }).catch(() => {});
  ok('Back to gear returns to the search', where(pat) === '/gear?q=pad' && (await pat.getByLabel('Search by name').inputValue()) === 'pad', where(pat));

  const tent = id('Tent, 2P');
  const position = sql(`select n from (select i.id, row_number() over (order by i.name) as n from forge.item i join forge.household_member m on m.household_id = i.household_id where m.profile_id = '${PAT}' and i.is_active) x where id = ${tent}`);
  const total = sql(`select count(*) from forge.item i join forge.household_member m on m.household_id = i.household_id where m.profile_id = '${PAT}' and i.is_active`);
  await pat.goto(`${url}/gear/${tent}`);
  await title(pat, 'Tent, 2P');
  ok('opened directly, it pages all active gear by name', (await pagerText(pat)) === squash(`← Previous · ${position} of ${total} · Next →`), await pagerText(pat));
  await pat.goto(`${url}/gear/${tent}?type=food`);
  await title(pat, 'Tent, 2P');
  ok('an item the filter doesn\'t show has no pager', (await pager(pat).count()) === 0);
  const household = sql(`select default_household_id from forge.profile_setting where profile_id = '${PAT}'`);
  const twins = sql(`with t as (insert into forge.item (household_id, name) values (${household}, 'CHECK twin'), (${household}, 'CHECK twin') returning id) select string_agg(id::text, ',' order by id) from t`).split(',');
  await pat.goto(`${url}/gear?q=CHECK%20twin`);
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  const hrefs = await pat.locator('tbody tr td:first-child a').evaluateAll((as) => as.map((a) => new URL(a.href).pathname));
  ok('two items with the same name are listed by id', hrefs.join(',') === `/gear/${twins[0]},/gear/${twins[1]}`, hrefs.join(','));
  await pat.goto(`${url}/gear/${twins[0]}?q=CHECK%20twin`);
  await title(pat, 'CHECK twin');
  await pager(pat).getByRole('link', { name: 'Next →' }).click();
  await pat.waitForURL(`**/gear/${twins[1]}?q=CHECK%20twin`, { timeout: 10000 }).catch(() => {});
  ok('and paging steps from one to the other in that order', (await pagerText(pat)) === squash('← Previous · 2 of 2 · Next →') &&
    new URL(pat.url()).pathname === `/gear/${twins[1]}`, await pagerText(pat));
  sql("delete from forge.item where name = 'CHECK twin'");
  await pat.goto(`${url}/gear/new`);
  await title(pat, 'Add item');
  ok('Add item has no pager', (await pager(pat).count()) === 0);
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
  sql("delete from forge.item where name = 'CHECK twin'");
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 240 node /tmp/gf-checks/paging-check.mjs; echo "paging check exit $?"
# expect: 16 PASS lines and no FAIL line, then "paging check exit 0"
mkdir -p /tmp/gf-checks && git show "$(git merge-base main HEAD):ralphloop/task.md" | awk 'index($0, "cat > /tmp/gf-checks/gear-check.mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > /tmp/gf-checks/gear-check.mjs; timeout 240 node /tmp/gf-checks/gear-check.mjs > /tmp/gf-checks/gear-check.log 2>&1; echo "gear check exit $? $(grep -c '^PASS' /tmp/gf-checks/gear-check.log) $(grep -c '^FAIL' /tmp/gf-checks/gear-check.log)"
# expect: gear check exit 0 12 0   (v1's My gear check still passes with the filter in the address)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select count(*) from forge.item where name like 'CHECK %'"
# expect: 0
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ && echo SUPABASE UNCHANGED
# expect: SUPABASE UNCHANGED
grep -rnIiP '(?<![\d.])(?!127\.0\.0\.1(?![\d.])|0\.0\.0\.0(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])|/home/|~/|claude\.ai/|\.secrets/|\.supabase\.co|eyJ[A-Za-z0-9_-]{10,}|sb_(?:secret|publishable)_|sk-ant-|\bpassword\s*[=:]|\b(?:lisa|bart)\b|\bralph\b(?![ -](?:wiggum|loop)|-architect|\.sh)' supabase/ docs/ README.md; echo "private-details grep exit $?"
# expect: only the line "private-details grep exit 1"
grep -rnIE 'https?://|eyJ[A-Za-z0-9_-]{10,}|sb_(secret|publishable)_|([0-9]{1,3}\.){3}[0-9]{1,3}' src/ index.html --exclude=database.types.ts; echo "source grep exit $?"
# expect: only the line "source grep exit 1"   (no URL, address or key in the app's source: they come from .env.local)
grep -rnwiE 'household|households|collection|collections' src/ --include='*.tsx'; echo "UI words grep exit $?"
# expect: only the line "UI words grep exit 1"   (pages use CONTEXT.md's words; data access lives in src/lib/ and src/auth/)
{ grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'
  grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/items.ts -e src/lib/gearFilter.ts -e src/components/ui/Pager.tsx -e docs/superpowers/Design.md -e docs/superpowers/style-task.md -e src/pages/gear/GearListPage.tsx -e src/pages/gear/ItemFormPage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 4: Commit Task 12**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src docs/superpowers/Design.md docs/superpowers/style-task.md ralphloop/task.md
git commit -m "Task 12: Previous and Next through the gear list"
```

**QC (for Shawn, in the browser):**
- As Pat, open an item from My gear: "← Previous · k of 27 · Next →" above the form, in name order. Previous is disabled on the first item and Next on the last; nothing wraps around.
- Pick the Food chip, open Dinner: "1 of 2", and Next goes to Trail mix. Type "pad" in the search and open Canoe paddle: "1 of 2". "← Back to gear", Save and Cancel all return to the same filtered list.
- Tick "Show archived" with an archived item: it pages through the archived ones too.

---

## Task 13: README and the full check (v1.1)

Like Task 8: the README, then every browser check in the plan again, against the finished v1.1 app, as one regression pass before Shawn's QC. v1's auth check (Task 3) is not rerun: it sets up a new account without an invite, which v1.1 refuses on purpose; Task 10's setup check covers the same ground with invites.

**Files:** Replace `README.md`.

**Interfaces:** Consumes: everything from Tasks 2 to 12. Produces: the README with the admin area, invites, the sample invite and what v1.1 doesn't do.

- [x] **Step 1: Write `README.md`**

Create `README.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge

A private, text-first gear list and trip packing planner for long-distance paddlers and backpackers. You keep your gear, group it into kits, and plan trips from those kits, with check-off and weights (total, base, worn and consumable).

GearForge is the first app built on [ForgeDB](https://github.com/Farmer-Forge/ForgeDB), the Farmer-Forge item model. It is built by a Ralph loop: one reviewed pull request per task, with a database gate, an app gate and a ratify step.

- Design spec: `docs/superpowers/specs/2026-11-15-gearforge-design.md` (v1), and `docs/superpowers/specs/2026-11-21-gearforge-v1.1-admin-design.md` (v1.1: the admin area, invites, and paging through gear)
- Glossary: `CONTEXT.md`
- Decisions: `docs/adr/`
- Look: `docs/superpowers/Design.md` (a dense prototyping look, for v1)

## ForgeDB version

**ForgeDB v0.2.1** (tag `v0.2.1`, commit `e5b9203`): v0.1.0 plus a quantity and trait values on every list entry (v0.2.0), and one admin rule (v0.2.1: `forge.is_current_user_admin()` asks `forge_private.is_app_admin()`). Its migrations and tests are copied byte for byte into `supabase/migrations/` and `supabase/tests/`, and are never edited here. To upgrade, copy the new files from a later tag. Every GearForge migration sorts after every ForgeDB one (GearForge's start at `20261117000000`).

## Schemas

| Schema | Owner | Holds |
|---|---|---|
| `public` | ForgeDB | `profile` only: the shared identity. GearForge creates nothing here. |
| `forge`, `forge_private` | ForgeDB | The item model: households, vocabulary, items, lists (collections), list entries, check-off. |
| `gear` | GearForge | `profile_setting` (the weight unit, and the suspend flag), `invite`, `list_contents()`, `list_weight()`, `save_item()`, `redeem_invite()`, and the `admin_*` functions. |

**The admin area (v1.1).** An app admin (ForgeDB's `public.profile.is_admin`) gets an Admin link: a report, the user list (make or remove admin, suspend or unsuspend), invites, and gear types. Every `gear.admin_*` function is `security definer`, checks `forge_private.is_app_admin()` before anything else, and returns counts and dates only, never anyone's items, kits or trips. During the beta, first-time setup needs a one-time invite link (`/sign-up?invite=<code>`), which the admin copies and sends; GearForge sends no email. Nothing uses Supabase's service role. The admin flag and the gear types are ForgeDB's, so they are shared by every app on the project built on ForgeDB.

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

The seed (`supabase/seed.sql`, local only) makes three users, each with a dev-only password, and gives them sample data:

| Email | Dev password | What they have |
|---|---|---|
| `admin@gearforge.test` | `gearforge-admin` | An app admin with no gear, so the empty states show. The Admin pages show everyone. |
| `pat@gearforge.test` | `gearforge-pat` | 27 items, three kits (Base kit, and Cook kit holding Fuel bag), and two trips. Boundary Waters is part-ticked and has a worn rain jacket on the trip only. Imperial units. |
| `sam@gearforge.test` | `gearforge-sam` | A few items, Day kit holding Snack bag, and one trip. Metric units. Another household, so Pat and Sam never see each other's data. |

The seed also makes two sample invites: one Sam used, and one pending, whose link works on a local stack: `/sign-up?invite=devPendingInvite000001`.

These passwords are for a local stack only. They are not secrets, and must never be used anywhere else.

## What v1.1 doesn't do

Sharing lists with other people, account deletion, trip snapshots (editing a kit changes past trips too), importing data, storage locations, and the hosted deploy (v1 spec, section 12). From v1.1 (its spec, section 8): anything that needs the service role (deleting accounts, banning at the login level, emailed invites), choosing fields for a new gear type, and page-view analytics.
~~~

- [x] **Step 2: Verify Task 13**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The checks are taken again from the plan on `main`.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in README.md; do plan_match 13 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "1 MATCH"
sha256sum -c --quiet - <<'SUMS' && echo "FORGEDB v0.2.1 OK"
e0e9b5eb2b4ff0c0479bb3e4bddc695a2ba0841bc486629ec50ad4091a654fbb  supabase/migrations/20261108000000_create_forge_schemas.sql
fc980e35e789180303174ebb3396497c76f92cf307f8e12a050c840475c97de1  supabase/migrations/20261109000100_create_profile.sql
6240264233110a9180ee88f4f564dbcf2e86332b086848142a2a9b3ad9919b80  supabase/migrations/20261109000200_create_household.sql
268b359b0f019a23be19e9329757a8033dfca4a3cf5fa9e59061473a5943dac1  supabase/migrations/20261109000300_create_household_functions.sql
7dea1450de723d0ac69032e58da0a512a67ac372b71ca48247da252f1ae6e0b8  supabase/migrations/20261109000400_create_vocabulary.sql
2ce23c66af14d4aa9f7a86baf1b926e20e9779ff032e511aef80361fcc8923ae  supabase/migrations/20261109000500_create_item.sql
52e62a80d78731b124648103083888f58c313fe0d9f2b8236c3c0f689ec53fb4  supabase/migrations/20261109000600_create_collection.sql
0d78858c8ed53e8ba28daef0bae7cc35164e1c1187429a2218a807abab64a650  supabase/migrations/20261109000700_create_trait_value_guards.sql
2b18d3d5cad556e1afb411343deaff40a944a740f8871f30b351a32dd5f6b41b  supabase/migrations/20261109000800_create_access_helpers.sql
84e5f02e01a62cca6a16e26f5bf2192a1c8311d2c6c76d8c25a3137eacd59029  supabase/migrations/20261109000900_create_policies.sql
3bf2f9108d5602832ba8f7f36b96b01f9bb6d400711c162a95a0974eff3d45e5  supabase/migrations/20261109001000_create_check_off.sql
2a7b0fbb06ce2f8d0f6b1d6cd8f3a4248e272245bf8c5c7bf2844dead3626f95  supabase/migrations/20261116000100_add_item_collection_quantity.sql
a3aeaae58dfe5984a45ca465e797d09cc653b49c09c3d4f45ce37d6b636ad2b9  supabase/migrations/20261116000200_create_item_collection_trait.sql
e15021870ac4f974ba901e131da6225203157be9ffc025e9508d8273570b4b58  supabase/migrations/20261116000300_extend_trait_value_guards.sql
608ebb0e67b1876cb154f1c3b11fb028aca73f6ec7c91258608ce48ebd497cef  supabase/migrations/20261116000400_make_is_current_user_admin_use_is_app_admin.sql
ddc9f233efb36a42e25b29b84a0aa153ca88cf709431577348e43df8fcca1aeb  supabase/tests/00000_test_helpers.test.sql
929b5e79f9c25069cf7fd967620764f43516a30a8e0164bb7146b44d6b2d6fd1  supabase/tests/00010_test_helpers_work.test.sql
51b8e501869e9b47f4db4f23ba0dfa40493d9cbf2a51da45b4c09de3c742bae1  supabase/tests/00100_conventions.test.sql
e636086a47f06c37538c0fb4a932ad19dde4ec61687e42bcc2f61ead457d5e2b  supabase/tests/00200_profile.test.sql
278af7e81036509483c497a1e8fa026687d1d3691d836a72f9c86071eb02bc48  supabase/tests/00300_household.test.sql
f5f125a2c86bc4b17628120d9fac55df8e47cc40be3a788caba75009978d0baa  supabase/tests/00310_household_functions.test.sql
c3a2d08e86898853145a33c335aaa66566cb2aa7e093968f9363ccb5421838e3  supabase/tests/00320_vocabulary.test.sql
ffd59b16f6b346b1762c0069826d37ec2d73292941f92f706158bbd6d27ac6d7  supabase/tests/00400_item.test.sql
3561dfeaa876876f2251682d0c8f464421a81640e9a5fd3f8fc7edf177b6e2c1  supabase/tests/00410_collection.test.sql
cdb6d59f8baff1eb42be942282331c1053153cce7b3356b9f434069e9747ad70  supabase/tests/00500_isolation.test.sql
966007faffce36ed16106e125e6c7ccc7ed5852dce0ebc6843377f213c9bcfaa  supabase/tests/00510_household_roles.test.sql
e9f5afdbf9a419ed40c602860062a65162d42bbac44dd06ee510538090418f21  supabase/tests/00520_sharing.test.sql
4c0c0a98a2e6a855d6e34051796c0fe1457cd1277da17c3fe8cd6519470cbc40  supabase/tests/00530_profile_visibility.test.sql
39fdaa5be1825c727e8bd9172f2088d3e8818bd3d6560f5a00fd90561dd044be  supabase/tests/00540_helper_exposure.test.sql
df39ef4bc684cbcb29fc021d1716308e14091d14fee29ac89539f9df4f603c9f  supabase/tests/00600_check_off.test.sql
4bde8f0c73c90cb9acd72a82bd2e1ad67ba2efa1b6fb7309d4bbe29107bf6ba3  supabase/tests/00700_link_quantity_and_traits.test.sql
2757e5fdb2a34c5de2ae8fee764f5ba28c0203274ecaf1c7bbd1c8cae7a1909c  supabase/tests/00800_one_admin_rule.test.sql
SUMS
# expect: FORGEDB v0.2.1 OK   (all 32 files present and identical to the tag v0.2.1, commit e5b9203)
ls supabase/migrations/ | awk '$0 < "20261117000000"' | wc -l; ls supabase/tests/ | awk '$0 < "01000"' | wc -l
# expect: two lines: 15, then 17   (no ForgeDB file beyond v0.2.1's)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | tail -n 1
# expect: Result: PASS
grep -cE '`gearforge-(admin|pat|sam)`' README.md; grep -cF 'v0.2.1' README.md; grep -cF 'devPendingInvite000001' README.md
# expect: three lines: 3, then 1 or more, then 1   (the three dev logins, the ForgeDB version in use, and the sample invite)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ && echo SUPABASE UNCHANGED
# expect: SUPABASE UNCHANGED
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
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
grep -rn 'set_collection_checked' src/ --exclude=database.types.ts; echo "whole-kit tick grep exit $?"
# expect: only the line "whole-kit tick grep exit 1"
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e README.md; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
mkdir -p /tmp/gf-checks && for n in weight-check gear-check kit-check trip-check setup-check admin-check paging-check; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > "/tmp/gf-checks/$n.mjs"; done; wc -l /tmp/gf-checks/*.mjs | tail -n 1
# expect: a "total" line of more than 550   (the seven checks, taken from Tasks 5, 6, 7, 10, 11 and 12 of the plan on main)
timeout 60 psql "$DATABASE_URL" -X -q -v ON_ERROR_STOP=1 -c "delete from gear.invite where note like 'CHECK %'; delete from forge.item where name like 'CHECK %'; delete from auth.users where email like 'check-%@gearforge.test'; delete from forge.type_trait where type_id in (select id from forge.type where key like 'check\_%'); delete from forge.type where key like 'check\_%'; update public.profile set is_admin = false where id in ('9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003'); update gear.profile_setting set is_suspended = false where profile_id in ('9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003')"
# expect: exit 0   (clears anything an interrupted run of the browser checks may have left: their accounts, invites, items and types, and Pat's and Sam's flags back to the seed's)
for n in weight-check gear-check kit-check trip-check setup-check admin-check paging-check; do timeout 300 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; done
# expect: seven lines: "weight-check exit 0 0 0", "gear-check exit 0 12 0", "kit-check exit 0 12 0", "trip-check exit 0 18 0", "setup-check exit 0 20 0", "admin-check exit 0 20 0", "paging-check exit 0 16 0"   (exit code, PASS count, FAIL count; the weight check prints a single PASSED line instead)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -v ON_ERROR_STOP=1 -c "delete from forge.type_trait where type_id in (select id from forge.type where key like 'check\_%'); with i as (delete from gear.invite where note like 'CHECK %' returning 1), u as (delete from auth.users where email like 'check-%@gearforge.test' returning 1), t as (delete from forge.type where key like 'check\_%' returning 1) select (select count(*) from i) || ',' || (select count(*) from u) || ',' || (select count(*) from t)"
# expect: 5,4,1   (the setup and admin checks' invites, accounts and type, now deleted)
```

- [x] **Step 3: Commit Task 13**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add README.md ralphloop/task.md
git commit -m "Task 13: README and the full check for v1.1"
```

**QC (for Shawn, in the browser):**
- The v1.1 walk-through on the review app (spec 2026-11-21, section 9): as the admin, create an invite, open the link in a private window, sign up and set up, and see the new person on Users and in the report. Invite one real test person the same way.
- Read the README on the PR: the admin area, invites, the sample invite, and what v1.1 doesn't do.

---

## Self-Review Notes (v1.1)

*(Architect's draft, 2026-11-22; revised 2026-11-24 after plan-adversary round 1 (0 High, 3 Med, 5 Low) and Shawn's answers to D1 to D5 and D25 to D27. Tasks 1 to 8 and their notes above are unchanged. The only edits above Task 9 are the v1.1 lines in the header, Global Constraints 1, 4, 7, 9, 16 and 17, the new Global Constraints 18, and Review Focus 13 to 21.)*

**How the code was checked.** Every file in Tasks 9 to 13 was written in a scratch copy of the repository, one snapshot per task, and this file was generated from those snapshots, so each block is the tested file byte for byte.
- **SQL**, on a fresh throwaway Supabase stack on the loop server for each round: its own `project_id`, ports 55411 to 55416, and GearForge's, Campsites' and ForgeDB's stacks untouched. ForgeDB v0.2.1's files are on `main`. `supabase db reset` and `supabase test db` give **552** tests: 437 from v1 and v0.2.1, plus 4 in `01000`, 29 in `01500`, 39 in `01600`, 17 in `01700` and 26 in `01800`. `01100`, `01300` and `01400` keep their counts. The seed applies inside the reset and re-runs cleanly. Round 0 also checked the Task 9 step states, each with a reset and the whole suite. After Step 1 (only the new `01000`), all 19 of `01000`'s tests pass before any definer function exists. After Step 2, the suite passes, while the same state with v1's `01100` fails its tests 4 to 7. Steps 3 and 6 pass too. In round 1, Step 6 also carries the two fixture lines that `01300` and `01400` need once the set-up check lands.
- **The app**, at each task's end state: `npm run lint`, `npm run typecheck` and `vite build` pass with no warnings on Node 24, and `ralphloop/app-check.sh` passes in `gearforge-claude-worker:latest` (Node 22) against the throwaway stack. That includes the console check's crawl: the admin's 12 pages include `/admin`, `/admin/users`, `/admin/invites` and `/admin/types`, while Pat's 25 and Sam's 16 never reach `/admin`.
- **End to end, like the loop:** a scratch `main` was set to `main` plus this plan, then Tasks 9 to 13 were taken in order. Each task's files went on a branch from that `main`, the gate ran (reset, test, seed, types, app check), then that task's Verify block ran exactly as written here, extracted from the plan on `main`, inside the worker image. Each task was then squashed onto `main` before the next. Every command gave its `# expect:` result.
- **Browser checks**: the setup check (20 cases), the admin check (20) and the paging check (16) pass, and v1's weight, gear (12), kit (12) and trip (18) checks still pass on the finished app. v1's auth check isn't rerun (decisions file, D21).

**Round 1 fixes.**
- **D2 (Shawn):** "uses Campsites" is gone: `admin_users` lists GearForge users only, with no `uses_gear` or `uses_campsites` column. The report, the Users page, `01600`, `01800` and the admin check follow.
- **F1:** the invite code is also kept in `localStorage` when the link is opened, setup falls back on it, and the confirmation email opens setup with the code (D28). The setup check signs up through a link, goes to `/` (which drops the code from the address), and still finishes setup with that invite.
- **F2 (D25, approved):** an admin can't be suspended, and a suspended person can't be made an admin (`01600` 22 and 25). The Users page offers neither.
- **F3:** `admin_set_suspended` takes `admin_set_admin`'s advisory lock and asks again after it. Two sessions racing (Ada makes Sam an admin while Pat suspends Sam) end with Sam an admin and not suspended, Pat's call refused; with the lock removed, Sam ends up both.
- **F4:** `01000` tests 16 and 17 allow only plain declarations (a name and a type) before `begin`, and the check must be the first statement after it. A nested block before the check, or a `declare … :=` that runs a query, now fails test 16 (both break-tested).
- **F5:** `RequireAuth` loads the account again on every move to another page (D29). The setup check suspends Sam while his tab is open, clicks a Nav link, and sees the paused page.
- **F6 (D26, approved):** `save_item`, `list_contents` and `list_weight` refuse anyone with no settings row (`gear.is_caller_set_up()`; `01600` 35 to 38). `01300` and `01400` gain one fixture statement each (Global Constraints 4), and Task 9's Verify shows those are their only changes.
- **F7:** `loadItems()` orders by name, then id (D30). The paging check adds two items with the same name and pages between them in id order.
- **Code review (after round 1):** `admin_report` summed each person's counts, so a household two people share would be counted twice. Its item, kit and trip totals now count once per household, across the households that have at least one GearForge user. `01600` test 39 shares one household between two people and expects its 2 items, 1 kit and 1 trip once; the old sum-of-people form fails it (break-tested).
- **F8 (D27, approved):** accepted. The Make admin dialog, the Gear types page and the README say the admin flag and the types are shared by every ForgeDB app on the project.

**Break-tests, SQL.** Each change was applied to a freshly reset scratch database, and the whole suite was run. It failed as shown; then the database was reset again. (Round 1 numbers.)
- `admin_users` without its admin check: `01000` 16, `01600` 5, `01800` 11. `admin_create_invite` without it: `01000` 16, `01500` 7, `01800` 3. A statement before `admin_list_types`' checks: `01000` 16. A nested block before `admin_revoke_invite`'s checks: `01000` 16. A `declare` default with a query in `admin_create_invite`: `01000` 16. An unlisted definer function in `gear`: `01000` 9 and 17. `anon` usage and execute on `admin_report`: `01000` 6 and 8.
- `redeem_invite` reusing a used invite: `01500` 20, 21, 26 and 27; accepting a revoked one: 27; letting anyone set up without a code: 14 to 16, 19 to 21, 26 and 27. A select grant and policy on `gear.invite`: `01500` 2 and 10. The v1 insert grant and policy back on `gear.profile_setting`: `01100` 4. `admin_list_invites` showing used codes: `01500` 26.
- `admin_set_admin` without the self guard: `01600` 13; without the last-admin guard: 17; making a suspended person admin: 25. `admin_set_suspended` without the self guard: 19; suspending an admin: 22. An update grant on `is_suspended`: 31. `save_item` ignoring suspend: 28; `list_contents` ignoring it: 29. `save_item` serving someone never set up: 36; `list_contents`: 37. `admin_report` counting 30 days as 7: 4. `admin_report` summing people's counts instead of households': 39.
- `admin_users` with an extra column holding an item name: `01800` 22 and 23.
- `admin_add_type` without lower-casing: `01700` 1 to 5; with only one of the four traits: 3. `admin_rename_type` changing the key: 9.
- The F3 race, in two concurrent sessions, with and without the lock (above).

**Break-tests, app.** Each change was built, the check rerun and seen to fail, and the change undone.
- `RequireAdmin` letting everyone through: the admin check's "Pat opening /admin/users goes to My gear" fails.
- `SetupPage` showing the form without an invite: the setup check's "told GearForge is invite-only" and "no way to finish setup" fail.
- `RequireAuth` without the paused page: the setup check's paused cases fail. `RequireAuth` loading the account only once (no reload on navigation): its "suspended while signed in … without a reload" case fails.
- `SetupPage` ignoring the stored invite: the setup check's "after a detour … setup still has the invite" fails.
- `pageOf` wrapping Previous around from the first item to the last: the paging check's "Previous is disabled there" case fails. `loadItems()` breaking ties by id descending: its "two items with the same name are listed by id" case fails.
- My gear reading its filter only from the address (no state): v1's gear check fails twice ("a type chip shows only that type" and "search by name filters the table"), because the address updates a moment after the click. This was found while testing and is why the page keeps the filter in state as well.

**Found and fixed while testing.**
- `pg_catalog.greatest` doesn't exist: `greatest` is SQL syntax, not a function.
- A SQL `list_weight` can skip calling `list_contents` when its `having` is false, so a suspended caller got no row instead of a refusal; both list functions are now `plpgsql` and check first (decisions file, D18).
- `01100`: the owner must insert Sam's row after the isolation tests, not before, or test 12 counts it.
- `01500`: an admin has no grant on `gear.invite` either, so the test reads invite ids as the owner before switching user.
- The browser checks: the pager's parts are flex items, so its `textContent` has no spaces and the check compares without them. A sign-out followed at once by a sign-in in the same tab raced in Playwright, so the setup check signs in again in a fresh browser context, as a real invitee would.

**Spec section 7 coverage (row: task, file).**
- Every admin function refuses non-admins and `anon`: Task 9, `01800` 2 to 21, plus `01500` 7 to 13 and `01600` 5 to 9.
- The self and last-admin guards: `01600` 13, 17 and 19, plus the admin-and-suspend rule, 22 and 25.
- Single-use, revoked and bad invites: `01500` 16 to 27.
- Setup without an invite fails for a non-admin and works for an admin: `01500` 14, 15, 28 and 29, and `01100` 4. Never-set-up callers are refused: `01600` 35 to 38.
- Suspended users refused by gear functions: `01600` 27 to 34.
- The report and user counts match a fixture: `01600` 1 to 4, and 39 for a shared household.
- No admin function returns any item, kit or trip name: `01800` 22 to 26.
- New types get the four fields, and rename keeps the key: `01700` 1 to 13.
- Browser: the admin pages as admin, their absence and the redirect for Pat, and the invite round trip are Task 11's admin check (and Task 10's setup check). Paging with a filter is Task 12's paging check.

No row is without a test.

**Task boundaries.** Task 9 is the whole database: each security rule lands with its test in the same task. Task 10 makes setup work again on `main` right after (decisions file, D20). The admin pages come in Task 11, once their functions and types exist. Paging (Task 12) touches only `items.ts`, My gear and the item page. Task 13 is the README and the regression pass. The largest task, Task 11, has 14 files.

**Order check.** Nothing is used before the step that creates it:
- `01000`'s definer rules come in Task 9 Step 1, before the first definer migration.
- Each migration comes before the test that needs it. `01100`'s replacement lands in the same step as the revoke, and `01300`'s and `01400`'s in the same step as the set-up check.
- The app uses `redeem_invite`, `is_suspended` and the admin functions' generated types from Task 10 on, after Task 9's gates.
- `Design.md` gains Figures in Task 11 Step 2, with its component, and Pager in Task 12 Step 1, with its component.

**Parse.** `check-task-md.sh` prints `FAIL: Task N has no unchecked steps` for Tasks 2 to 8, which are finished (it does the same on `main`). With those tasks unticked in a scratch copy, it prints `PARSE OK` with no WARN line (decisions file, D24).

---

## Task 14: Sort My gear

The column headers on My gear sort the list: Name, Type, Brand and Weight, ascending, then descending on a second click (spec 2026-11-26, section 4). The sort lives in the address with the filter, so an item's Previous and Next follow it. Front-end only: no migration, test file or seed change.

**Files:** Replace `src/lib/gearFilter.ts`, `src/components/ui/Table.tsx` (`SortTh` added), `docs/superpowers/Design.md` (sortable headers added) and `src/pages/gear/GearListPage.tsx`.

**Interfaces:** Consumes: `loadItems()` ordered by name, then id, `GearItem`, `itemText`, `itemWeight` (Tasks 5 and 12); `GearFilter`, `readFilter`, `filterParams`, `filterQuery`, `shownItems`, `filterItems`, `pageOf` (Task 12); the UI components (Tasks 2 and 5). Produces: `type GearSort = 'name' | 'type' | 'brand' | 'weight'`; `GearFilter` gains `sort: GearSort` and `desc: boolean`, read from and written to the address as `sort` (left out for `name`) and `desc=1` (left out when ascending), with an unknown `sort` read as `name`; `filterItems` (and so `pageOf`) returns the rows in that sort, blanks last and ties in name order in both directions; `type SortDirection = 'ascending' | 'descending'` and `SortTh({ numeric?, sorted: SortDirection | null, onSort })` in `Table.tsx`; My gear's four sortable headers.

- [x] **Step 1: Write the sort into the gear filter, and the sortable header with its Design.md entry**

`gearFilter.ts` gains the sort: `GearFilter`'s two new fields, reading and writing them in the address, and the sort in `filterItems`, which `pageOf` already uses. `Table.tsx` gains `SortTh`, and `Design.md`'s Table entry describes it (style-task.md: a new pattern goes into `Design.md` in the same step). Nothing uses `SortTh` until Step 2; the app builds and behaves as before, by name.

Create `src/lib/gearFilter.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { itemText, itemWeight, type GearItem } from './items.ts';

// The gear list's filter (spec 2026-11-21, section 3): a type chip, the name
// search and "Show archived", and its sort (spec 2026-11-26): a column and a
// direction. It lives in the address (?type=tent&q=pad&archived=1&sort=weight
// &desc=1), so an item's page can page through exactly the list the person
// came from, in the same order. No filter means all active gear, by name.
export type GearSort = 'name' | 'type' | 'brand' | 'weight';
export type GearFilter = { typeKey: string | null; search: string; showArchived: boolean; sort: GearSort; desc: boolean };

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
    sort: readSort(params.get('sort')),
    desc: params.get('desc') === '1',
  };
}

export function filterParams(filter: GearFilter): URLSearchParams {
  const params = new URLSearchParams();
  if (filter.typeKey !== null) params.set('type', filter.typeKey);
  if (filter.search !== '') params.set('q', filter.search);
  if (filter.showArchived) params.set('archived', '1');
  if (filter.sort !== 'name') params.set('sort', filter.sort);
  if (filter.desc) params.set('desc', '1');
  return params;
}

// '' for no filter, otherwise '?…', to add to /gear or /gear/<id>.
export function filterQuery(filter: GearFilter): string {
  const query = filterParams(filter).toString();
  return query === '' ? '' : `?${query}`;
}

// The gear "Show archived" lets through; the type chips are made from these.
export function shownItems(items: GearItem[], filter: GearFilter): GearItem[] {
  return items.filter((i) => filter.showArchived || i.isActive);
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
~~~

Create `src/components/ui/Table.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import type { ReactNode } from 'react';

// Design.md: Table. Scrolls sideways inside its own wrapper at phone width.
export function Table({ children }: { children: ReactNode }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-sm bg-white border border-gray-200 rounded">{children}</table>
    </div>
  );
}

export function THead({ children }: { children: ReactNode }) {
  return (
    <thead className="bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide">
      <tr>{children}</tr>
    </thead>
  );
}

export function TBody({ children }: { children: ReactNode }) {
  return <tbody className="divide-y divide-gray-200">{children}</tbody>;
}

export function Tr({ children }: { children: ReactNode }) {
  return <tr className="hover:bg-gray-50">{children}</tr>;
}

export function Th({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <th className={numeric ? 'px-2 py-1 text-right' : 'px-2 py-1 text-left'}>{children}</th>;
}

// How a column sorts the table now; null when another column does.
export type SortDirection = 'ascending' | 'descending';

// A header that sorts the table by its column (Design.md: Table, sortable
// headers): the label is a button, and the sorted column shows ▲ or ▼ and
// carries aria-sort. The page decides what a click does.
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
    <th aria-sort={sorted ?? undefined} className={numeric ? 'px-2 py-1 text-right' : 'px-2 py-1 text-left'}>
      <button
        type="button"
        onClick={onSort}
        className="inline-flex items-center gap-1 uppercase tracking-wide hover:text-gray-700 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500"
      >
        {children}
        <span aria-hidden="true" className={sorted === null ? 'invisible' : 'text-gray-700'}>
          {sorted === 'descending' ? '▼' : '▲'}
        </span>
      </button>
    </th>
  );
}

export function Td({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <td className={numeric ? 'px-2 py-1 text-right tabular-nums' : 'px-2 py-1 text-left'}>{children}</td>;
}
~~~

Create `docs/superpowers/Design.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge design system (v1 prototyping look)

The visual source of truth for GearForge v1. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: a prototyping look** (Shawn, 2026-11-15). It is dense and text-first, like a well-made spreadsheet. GearForge gets a fresh, real visual design of its own once the framework is built. Until then this file is binding.

Based on MyGear's `Design.MD` (same palette, same four button variants), with three changes:
- **Density:** the whitespace is tightened.
- **Tailwind v4:** the tokens live in CSS.
- **GearForge's own patterns:** lists, kits, trips and weights.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`).

## Principles

- **Dense, not cramped.** Tight rows and small gaps, so a trip with 40 items fits on one laptop screen without scrolling. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Neutral first, colour second.** The UI is mostly gray, white and black. Colour is for the one accent and for semantic states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Boring is correct.** No gradients, no animation for its own sake, no shadows on everything.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, …). The `gray` scale replaces Tailwind's default gray.

```css
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}
```

**Usage**
- **Page background:** `bg-gray-50`. Content surfaces are `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Borders and dividers:** `border-gray-200`.
- **Primary actions and links:** `accent-600`, hover `accent-700`.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

| Role | Classes |
|---|---|
| Page title (h1) | `text-xl font-semibold text-gray-900` |
| Section title (h2) | `text-base font-semibold text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-medium text-gray-700` |
| Table header, badge, small caption | `text-xs` (the only places `text-xs` is used) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

Use Tailwind's default line height.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `3` = 12px, `4` = 16px, `6` = 24px. **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-3 sm:px-4 py-4` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-3` |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-3 py-1.5` |
| Input | `px-2 py-1.5` |
| Table cell | `px-2 py-1` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- `rounded` (4px) for buttons, inputs, cards and panels. `rounded-full` only for badges.
- **No shadows**, except `shadow-lg` on the confirm dialog's panel, so it stands off the page.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-accent-600 text-white hover:bg-accent-700
secondary: bg-white text-gray-700 border border-gray-300 hover:bg-gray-50
danger:    bg-white text-danger-700 border border-danger-500 hover:bg-danger-50
ghost:     text-accent-600 hover:text-accent-700 hover:underline (no padding, border or background)
all but ghost: px-3 py-1.5 rounded text-sm font-medium
all:       disabled:opacity-50 disabled:cursor-not-allowed
           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all").

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-medium text-gray-700 mb-1
field:  w-full rounded border border-gray-300 bg-white px-2 py-1.5 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### WeightInput (`WeightInput.tsx`)

A number field with the user's unit shown at its right edge (`g`, or `oz`). The user types in their unit; the component reports **grams** (an integer) to its parent. Same field classes as Input. Empty means "no weight".

### Checkbox (`Checkbox.tsx`)

```
wrapper: inline-flex items-center gap-2 text-sm text-gray-700
box:     h-4 w-4 rounded border-gray-300 accent-accent-600
         focus:outline-none focus:ring-2 focus:ring-accent-500
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page.

### Card (`Card.tsx`)

`bg-white border border-gray-200 rounded p-3`. Use cards only where something must stand apart (a form, a summary). Lists and tables sit straight on a white panel, not in nested cards.

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
table:      w-full text-sm bg-white border border-gray-200 rounded
header row: bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide
cells:      px-2 py-1 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-gray-200, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th`, `SortTh` and `Td`. `Th`, `SortTh` and `Td` take `numeric` to right-align. The table scrolls sideways inside its own `overflow-x-auto` wrapper at phone width; the page never does.

**Sortable headers (`SortTh`, v1.2).** A column that sorts the table has `SortTh` in place of `Th`. Its label is a button in the header's own type (no padding, border or background), with an arrow after it:

```
button: inline-flex items-center gap-1 uppercase tracking-wide hover:text-gray-700
        focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
arrow:  ▲ ascending, ▼ descending, text-gray-700, aria-hidden; invisible when the column isn't sorted (so headers don't shift)
```

The sorted header carries `aria-sort` (`ascending` or `descending`); the others carry none. Clicking a header sorts by that column, ascending; clicking the sorted header reverses it. The sort lives in the address with the page's filter (My gear), so paging follows it. A sort is a button, never a link: it changes this page, it doesn't go to another one.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line at every width over 400px:

```
row:  flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50
      [checkbox, trip only] [name, flex-1, truncate] [quantity] [weight] [badges] [row action]
```

Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns (`w-10` and `w-20`), so the columns line up down the list.

### Group header (`GroupHeader.tsx`)

The heading over one kit's rows on a trip, or over "Trip only":

```
flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1
  [name: text-sm font-semibold text-gray-900, flex-1] [ticked count "4/6": text-xs text-gray-500 tabular-nums]
  [Tick all: Button ghost]
```

### Weight summary (`WeightSummary.tsx`)

The totals strip at the top of a kit or trip:

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
  order: Total, Base, Worn, Consumables
  if unweighed_count > 0: text-warning-700 "3 items have no weight"
```

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium`. Tones:
- `neutral` (`bg-gray-100 text-gray-700`) for **worn** and **archived**;
- `accent` (`bg-accent-50 text-accent-700`) for **consumable**;
- `warning` (`bg-warning-50 text-warning-700`) for **no weight**.

On the admin pages (v1.1): `accent` for **admin** and a **pending** invite, `warning` for **suspended** and a **revoked** invite, `neutral` for a **used** invite.

### Figures (`Figures.tsx`)

A strip of labelled counts, laid out exactly like the weight summary: the admin report's totals (v1.1).

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
```

Prop `figures`: a list of `{ label, value }`. Weights never go in it (they are the weight summary's).

### Chip (`Chip.tsx`)

A filter that is switched on or off, such as a type on My gear. A row of chips sits in `flex flex-wrap gap-2`, and one of them ("All") clears the filter.

```
base:     inline-flex items-center rounded-full border px-2 py-0.5 text-sm
          focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
on:       bg-accent-50 border-accent-500 text-accent-700
off:      bg-white border-gray-300 text-gray-700 hover:bg-gray-50
```

It is a button with `aria-pressed`. Never use a chip for navigation (that is a ButtonLink) or for an action.

### Alert (`Alert.tsx`)

```
base:    rounded border p-2 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `text-sm font-medium text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4
panel:   w-full max-w-md rounded bg-white p-4 shadow-lg
title:   text-base font-semibold text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Pager (`Pager.tsx`)

Previous and next through a list, above an item's form (v1.1): "← Previous · 3 of 27 · Next →".

```
flex flex-wrap items-center gap-2 text-sm
  [← Previous: ButtonLink ghost] [· text-gray-500] [3 of 27: text-gray-500 tabular-nums] [·] [Next →: ButtonLink ghost]
```

Previous and Next are links (so the console check can follow them). At either end that one is a disabled ghost Button instead: no wrap-around. The links keep the list's filter in the address, so paging follows the list the person came from.

### Page header (`PageHeader.tsx`)

The top of every signed-in page:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 text-xl font-semibold text-gray-900] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`.

### Nav (`Nav.tsx`)

```
bar:    bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4
title:  text-sm font-semibold text-gray-900 ("GearForge")
links:  text-sm text-gray-600 hover:text-gray-900; active: text-gray-900 font-medium
right:  the display name (text-sm text-gray-500) and Sign out (Button ghost)
```

Links: Gear, Kits, Trips, Profile, and **Admin** after them for app admins only (v1.1; `isAdmin` prop). The authenticated layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own). A detail page also has a "← Back to …" ghost link above its title.

## Layout

- **Every signed-in page:** Nav, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right.
- **Forms and settings:** single column, `max-w-md`.
- **Lists (gear, kits, trips):** full container width, a Table or a panel of List rows.
- **Phone width:** everything stacks to one column. A table scrolls inside its wrapper, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`).
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`).
- No shadows other than the dialog's.
- No `text-xs` for anything a person reads as body text.
- No second component that does an existing component's job.
~~~

- [x] **Step 2: Write My gear's sortable headers**

Name, Type, Brand and Weight use `SortTh`; the badges column stays a plain `Th`. A click on a header sorts by it ascending; a click on the sorted header reverses it. Either way the filter (type chip, search, "Show archived") stays.

Create `src/pages/gear/GearListPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import { Link, useSearchParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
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
  readFilter,
  shownItems,
  type GearFilter,
  type GearSort,
} from '../../lib/gearFilter.ts';
import { isConsumable, itemText, itemWeight, loadItems } from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

export default function GearListPage() {
  const { weightUnit } = useAccount();
  const { state } = useLoad(loadItems);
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
  const { typeKey, search, showArchived, sort, desc } = filter;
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

  const items = state.status === 'ready' ? state.data : [];
  // One chip per type the shown gear uses, by name.
  const byKey = new Map<string, string>();
  for (const i of shownItems(items, filter)) if (i.typeKey && i.typeName) byKey.set(i.typeKey, i.typeName);
  const types = [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  const rows = filterItems(items, filter);
  const itemQuery = filterQuery(filter);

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
        <EmptyState title="No gear yet." description="Add your first item." action={addItem} />
      )}
      {state.status === 'ready' && items.length > 0 && (
        <>
          <div className="flex flex-wrap items-end gap-2">
            <div className="w-full sm:w-64">
              <Input label="Search by name" type="search" value={search} onChange={(e) => setFilter({ search: e.target.value })} />
            </div>
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setFilter({ showArchived: e.target.checked })} />
          </div>
          <div className="flex flex-wrap gap-2">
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
            <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />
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
                <SortTh numeric sorted={sortedBy('weight')} onSort={() => sortBy('weight')}>
                  Weight
                </SortTh>
                <Th />
              </THead>
              <TBody>
                {rows.map((item) => (
                  <Tr key={item.id}>
                    <Td>
                      <Link to={`/gear/${item.id}${itemQuery}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {item.name}
                      </Link>
                    </Td>
                    <Td>{item.typeName ?? ''}</Td>
                    <Td>{itemText(item, 'brand')}</Td>
                    <Td numeric>{formatWeight(itemWeight(item), weightUnit)}</Td>
                    <Td>
                      <div className="flex flex-wrap gap-2">
                        {isConsumable(item) && <Badge tone="accent">consumable</Badge>}
                        {itemWeight(item) === null && <Badge tone="warning">no weight</Badge>}
                        {!item.isActive && <Badge tone="neutral">archived</Badge>}
                      </div>
                    </Td>
                  </Tr>
                ))}
              </TBody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}
~~~

- [x] **Step 3: Verify Task 14**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The sort rules check runs `gearFilter.ts` on made-up items in Node (no database). The sort check adds one item named `CHECK blank` to Pat's gear (no type, brand or weight), which it deletes; v1's gear check (Task 5) and v1.1's paging check (Task 12), taken again from the plan on `main`, delete what they add.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in src/lib/gearFilter.ts src/components/ui/Table.tsx docs/superpowers/Design.md src/pages/gear/GearListPage.tsx; do plan_match 14 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "4 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/sort-check.mjs <<'EOF'
// Task 14 check: My gear sorts by name, type, brand and weight, keeps the sort in the address, and paging follows it, in the production build, as Pat.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const PAT = '9ea70000-0000-4000-8000-000000000002';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const id = (name) => sql(`select i.id from forge.item i join forge.household_member m on m.household_id = i.household_id where m.profile_id = '${PAT}' and i.name = '${name}'`);
const where = (page) => { const u = new URL(page.url()); return u.pathname + u.search; };
// Pat's seeded gear (27 items) plus one planted item with no type, brand or weight, in each sort.
// Rows equal on the sort column keep the name order; blanks go last in both directions.
const TYPE_ASC = ['Backpack 60 L', 'Fleece jacket', 'Cook pot 1 L', 'Dry bag 20 L', 'Phone', 'First aid kit', 'Dinner, freeze-dried', 'Trail mix', 'Boots', 'Fuel canister', 'Headlamp', 'Pocket knife', 'Map and compass', 'Canoe paddle', 'PFD', 'Pillow', 'Rain jacket', 'Duct tape', 'Sleeping bag 20°F', 'Sleeping pad', 'Stove', 'Tarp', 'Tent, 2P', 'Toothbrush and paste', 'Spork', 'Water bottle 1 L', 'Water filter', 'CHECK blank'];
const TYPE_DESC = ['Water filter', 'Water bottle 1 L', 'Spork', 'Toothbrush and paste', 'Tent, 2P', 'Tarp', 'Stove', 'Sleeping pad', 'Sleeping bag 20°F', 'Duct tape', 'Rain jacket', 'Pillow', 'PFD', 'Canoe paddle', 'Map and compass', 'Pocket knife', 'Headlamp', 'Fuel canister', 'Boots', 'Dinner, freeze-dried', 'Trail mix', 'First aid kit', 'Phone', 'Dry bag 20 L', 'Cook pot 1 L', 'Fleece jacket', 'Backpack 60 L', 'CHECK blank'];
const NO_BRAND = ['Boots', 'CHECK blank', 'Dinner, freeze-dried', 'Dry bag 20 L', 'Duct tape', 'First aid kit', 'Fleece jacket', 'Map and compass', 'Phone', 'Pillow', 'Pocket knife', 'Spork', 'Toothbrush and paste', 'Trail mix', 'Water bottle 1 L'];
const BRAND_ASC = ['Canoe paddle', 'Tent, 2P', 'Backpack 60 L', 'Fuel canister', 'Stove', 'PFD', 'Rain jacket', 'Headlamp', 'Water filter', 'Tarp', 'Sleeping pad', 'Cook pot 1 L', 'Sleeping bag 20°F', ...NO_BRAND];
const BRAND_DESC = ['Sleeping bag 20°F', 'Cook pot 1 L', 'Sleeping pad', 'Tarp', 'Water filter', 'Headlamp', 'Rain jacket', 'PFD', 'Fuel canister', 'Stove', 'Backpack 60 L', 'Tent, 2P', 'Canoe paddle', ...NO_BRAND];
const WEIGHT_ASC = ['Spork', 'Toothbrush and paste', 'Pillow', 'Pocket knife', 'Stove', 'Water filter', 'Headlamp', 'Dry bag 20 L', 'Map and compass', 'Cook pot 1 L', 'Dinner, freeze-dried', 'Fuel canister', 'Water bottle 1 L', 'Phone', 'First aid kit', 'Rain jacket', 'Fleece jacket', 'Tarp', 'Trail mix', 'Sleeping pad', 'Canoe paddle', 'PFD', 'Sleeping bag 20°F', 'Boots', 'Backpack 60 L', 'Tent, 2P', 'CHECK blank', 'Duct tape'];
const WEIGHT_DESC = ['Tent, 2P', 'Backpack 60 L', 'Boots', 'Sleeping bag 20°F', 'PFD', 'Canoe paddle', 'Sleeping pad', 'Trail mix', 'Fleece jacket', 'Tarp', 'Rain jacket', 'First aid kit', 'Phone', 'Fuel canister', 'Water bottle 1 L', 'Dinner, freeze-dried', 'Cook pot 1 L', 'Dry bag 20 L', 'Map and compass', 'Headlamp', 'Pillow', 'Pocket knife', 'Stove', 'Water filter', 'Toothbrush and paste', 'Spork', 'CHECK blank', 'Duct tape'];
const names = (page) => page.locator('tbody tr td:first-child').allTextContents();
// The rows once the list shows the expected order (a click re-sorts at once; this allows a moment), or what it shows after 5 s.
async function rowsBecome(page, expected) {
  let rows = [];
  for (let i = 0; i < 25; i++) {
    rows = await names(page);
    if (rows.join('|') === expected.join('|')) break;
    await page.waitForTimeout(200);
  }
  return rows;
}
const same = (rows, expected) => rows.join('|') === expected.join('|');
const first = (rows) => rows.slice(0, 3).join(', ');
// Each header that carries aria-sort, as "Label:value" (the label is the button's own text, without the arrow).
const sortedHeaders = (page) => page.locator('thead th').evaluateAll((ths) =>
  ths.filter((th) => th.hasAttribute('aria-sort')).map((th) => `${(th.querySelector('button')?.firstChild?.textContent ?? '').trim()}:${th.getAttribute('aria-sort')}`).join(','));
const header = (page, label) => page.locator('thead').getByRole('button', { name: label, exact: true });
async function sortBy(page, label, path) {
  await header(page, label).click();
  await page.waitForURL((u) => u.pathname + u.search === path, { timeout: 10000 }).catch(() => {});
}
async function title(page, name) {
  await page.getByRole('heading', { level: 1, name }).waitFor({ timeout: 10000 });
}
const pager = (page) => page.getByRole('group', { name: 'Previous and next' });
const squash = (text) => text.replace(/\s+/g, '');
async function pagerText(page) {
  return squash((await pager(page).textContent({ timeout: 10000 })) ?? '');
}
const isOff = async (page, label) => (await pager(page).getByRole('button', { name: label }).count()) === 1 &&
  (await pager(page).getByRole('button', { name: label }).isDisabled());
const household = sql(`select default_household_id from forge.profile_setting where profile_id = '${PAT}'`);
sql("delete from forge.item where name = 'CHECK blank'");
sql(`insert into forge.item (household_id, name) values (${household}, 'CHECK blank')`);
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const pat = await (await browser.newContext()).newPage();
  await pat.goto(`${url}/sign-in`);
  await pat.getByLabel('Email').fill('pat@gearforge.test');
  await pat.getByLabel('Password').fill('gearforge-pat');
  await pat.getByRole('button', { name: 'Sign in' }).click();
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  const byName = await names(pat);
  ok('by default the list is by name, with Name marked ascending', where(pat) === '/gear' && byName.length === 28 &&
    (await sortedHeaders(pat)) === 'Name:ascending', `${where(pat)} ${byName.length} ${await sortedHeaders(pat)}`);

  await sortBy(pat, 'Name', '/gear?desc=1');
  let rows = await rowsBecome(pat, [...byName].reverse());
  ok('Name again reverses the list', where(pat) === '/gear?desc=1' && same(rows, [...byName].reverse()) &&
    (await sortedHeaders(pat)) === 'Name:descending', `${where(pat)} ${first(rows)}`);
  await sortBy(pat, 'Name', '/gear');
  rows = await rowsBecome(pat, byName);
  ok('and again back to the default, with nothing in the address', where(pat) === '/gear' && same(rows, byName), where(pat));

  for (const [label, key, asc, desc] of [['Type', 'type', TYPE_ASC, TYPE_DESC], ['Brand', 'brand', BRAND_ASC, BRAND_DESC], ['Weight', 'weight', WEIGHT_ASC, WEIGHT_DESC]]) {
    await sortBy(pat, label, `/gear?sort=${key}`);
    rows = await rowsBecome(pat, asc);
    ok(`${label} sorts ascending, blanks last`, where(pat) === `/gear?sort=${key}` && same(rows, asc) &&
      (await sortedHeaders(pat)) === `${label}:ascending`, `${where(pat)} ${first(rows)} ${await sortedHeaders(pat)}`);
    await sortBy(pat, label, `/gear?sort=${key}&desc=1`);
    rows = await rowsBecome(pat, desc);
    ok(`${label} again sorts descending, blanks still last`, where(pat) === `/gear?sort=${key}&desc=1` && same(rows, desc) &&
      (await sortedHeaders(pat)) === `${label}:descending`, `${where(pat)} ${first(rows)} ${await sortedHeaders(pat)}`);
  }
  await sortBy(pat, 'Brand', '/gear?sort=brand');
  rows = await rowsBecome(pat, BRAND_ASC);
  ok('another header sorts that column ascending', where(pat) === '/gear?sort=brand' && same(rows, BRAND_ASC), where(pat));

  await pat.goto(`${url}/gear?sort=weight&desc=1`);
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  rows = await rowsBecome(pat, WEIGHT_DESC);
  ok('the sort in the address is read when the page opens', same(rows, WEIGHT_DESC) && (await sortedHeaders(pat)) === 'Weight:descending', first(rows));
  await pat.getByRole('button', { name: 'Food', exact: true }).click();
  await pat.waitForURL((u) => u.pathname + u.search === '/gear?type=food&sort=weight&desc=1', { timeout: 10000 }).catch(() => {});
  rows = await rowsBecome(pat, ['Trail mix', 'Dinner, freeze-dried']);
  ok('a type chip keeps the sort', where(pat) === '/gear?type=food&sort=weight&desc=1' && same(rows, ['Trail mix', 'Dinner, freeze-dried']), `${where(pat)} ${rows.join(', ')}`);
  await pat.getByRole('button', { name: 'All', exact: true }).click();
  await pat.waitForURL((u) => u.pathname + u.search === '/gear?sort=weight&desc=1', { timeout: 10000 }).catch(() => {});
  rows = await rowsBecome(pat, WEIGHT_DESC);
  ok('and clearing it keeps the sort too', where(pat) === '/gear?sort=weight&desc=1' && same(rows, WEIGHT_DESC), where(pat));

  await pat.getByRole('link', { name: 'Tent, 2P' }).click();
  await title(pat, 'Tent, 2P');
  ok('an item link carries the sort', where(pat) === `/gear/${id('Tent, 2P')}?sort=weight&desc=1`, where(pat));
  ok('paging counts in the sorted order', (await pagerText(pat)) === squash('← Previous · 1 of 28 · Next →') && (await isOff(pat, '← Previous')), await pagerText(pat));
  await pager(pat).getByRole('link', { name: 'Next →' }).click();
  await title(pat, 'Backpack 60 L');
  ok('Next goes to the next item in the sorted order', where(pat) === `/gear/${id('Backpack 60 L')}?sort=weight&desc=1` &&
    (await pagerText(pat)) === squash('← Previous · 2 of 28 · Next →'), `${where(pat)} ${await pagerText(pat)}`);
  await pat.getByRole('link', { name: '← Back to gear' }).click();
  await pat.waitForURL((u) => u.pathname + u.search === '/gear?sort=weight&desc=1', { timeout: 10000 }).catch(() => {});
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  rows = await rowsBecome(pat, WEIGHT_DESC);
  ok('Back to gear returns to the same sort', where(pat) === '/gear?sort=weight&desc=1' && same(rows, WEIGHT_DESC) &&
    (await sortedHeaders(pat)) === 'Weight:descending', where(pat));
  await pat.goto(`${url}/gear/${id('CHECK blank')}?sort=weight&desc=1`);
  await title(pat, 'CHECK blank');
  ok('an item with no weight pages near the end, before Duct tape', (await pagerText(pat)) === squash('← Previous · 27 of 28 · Next →'), await pagerText(pat));

  await pat.goto(`${url}/gear?q=pad&sort=weight`);
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  rows = await rowsBecome(pat, ['Sleeping pad', 'Canoe paddle']);
  ok('a search sorts too', same(rows, ['Sleeping pad', 'Canoe paddle']), rows.join(', '));
  await pat.goto(`${url}/gear?sort=bogus&desc=0`);
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  rows = await rowsBecome(pat, byName);
  ok('an unknown sort in the address reads as the default', same(rows, byName) && (await sortedHeaders(pat)) === 'Name:ascending', `${first(rows)} ${await sortedHeaders(pat)}`);
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
  sql("delete from forge.item where name = 'CHECK blank'");
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 300 node /tmp/gf-checks/sort-check.mjs; echo "sort check exit $?"
# expect: 20 PASS lines and no FAIL line, then "sort check exit 0"
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/sort-rules-check.mjs <<'EOF'
// Task 14 check: the sort rules the seed can't show, on made-up items, through the real gearFilter.ts (run under a Swedish default locale).
import { register } from 'node:module';
// gearFilter.ts imports items.ts, which imports the Supabase client; this check needs neither, so the client is a stub.
register('data:text/javascript,' + encodeURIComponent(
  "export async function resolve(s, c, next) { if (s.endsWith('/supabase.ts')) return { url: 'data:text/javascript,export const supabase = {};', shortCircuit: true }; return next(s, c); }"));
const { filterItems, pageOf, readFilter } = await import(`${process.cwd()}/src/lib/gearFilter.ts`);
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
let next = 1;
// Made-up items, in the order loadItems() would give them (by name, then id).
const item = (name, typeKey, typeName, values = {}) => ({ id: next++, name, isActive: true, typeId: typeKey === null ? null : 1, typeKey, typeName, values });
const sorted = (items, query) => filterItems(items, readFilter(new URLSearchParams(query))).map((i) => i.name).join(',');
try {
  ok('this check runs under a Swedish default locale', new Intl.Collator().resolvedOptions().locale.startsWith('sv'), new Intl.Collator().resolvedOptions().locale);

  const types = [item('A', 'zz_last_key', 'Apple'), item('B', 'aa_first_key', 'Zebra')];
  ok('Type sorts by the type name, not its key', sorted(types, 'sort=type') === 'A,B', sorted(types, 'sort=type'));

  const spaces = [item('A', null, null, { brand: 'Zed' }), item('B', null, null, { brand: '   ' }), item('C', null, null, { brand: 'Acme' }), item('D', null, null)];
  ok('a brand of only spaces is a blank, last ascending', sorted(spaces, 'sort=brand') === 'C,A,B,D', sorted(spaces, 'sort=brand'));
  ok('and last descending', sorted(spaces, 'sort=brand&desc=1') === 'A,C,B,D', sorted(spaces, 'sort=brand&desc=1'));

  const lower = [item('A', null, null, { brand: 'Banana' }), item('B', null, null, { brand: 'apple' })];
  ok('text compares without regard to case (apple before Banana)', sorted(lower, 'sort=brand') === 'B,A', sorted(lower, 'sort=brand'));
  const variants = [item('A', null, null, { brand: 'MSR' }), item('B', null, null, { brand: 'msr' })];
  ok('brands that differ only in case are a tie, kept in name order both ways', sorted(variants, 'sort=brand') === 'A,B' && sorted(variants, 'sort=brand&desc=1') === 'A,B',
    `${sorted(variants, 'sort=brand')} ${sorted(variants, 'sort=brand&desc=1')}`);

  const swedish = [item('A', null, null, { brand: 'Zeta' }), item('B', null, null, { brand: 'Ärla' })];
  ok('text compares in English whatever the default locale (Ärla before Zeta)', sorted(swedish, 'sort=brand') === 'B,A', sorted(swedish, 'sort=brand'));

  const twins = [item('Apple', null, null), item('Pair', null, null), item('Pair', null, null), item('Zed', null, null)];
  const ids = (query) => filterItems(twins, readFilter(new URLSearchParams(query))).map((i) => i.id).join(',');
  const [apple, pair1, pair2, zed] = twins.map((i) => i.id);
  ok('Name descending reverses the names but keeps same-named items in id order', ids('desc=1') === [zed, pair1, pair2, apple].join(','), ids('desc=1'));
  const page = pageOf(twins, readFilter(new URLSearchParams('desc=1')), pair1);
  ok('and paging follows it', page !== null && page.position === 2 && page.previousId === zed && page.nextId === pair2, JSON.stringify(page));

  const grams = [item('A', null, null, { weight: 1000 }), item('B', null, null, { weight: 90 }), item('C', null, null, { weight: 900 })];
  ok('weight compares grams as numbers', sorted(grams, 'sort=weight') === 'B,C,A', sorted(grams, 'sort=weight'));
} catch (err) {
  ok('the check ran', false, String(err?.message ?? err).split('\n')[0]);
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
LC_ALL=sv_SE.UTF-8 timeout 60 node --experimental-strip-types --no-warnings /tmp/gf-checks/sort-rules-check.mjs; echo "sort rules check exit $?"
# expect: 10 PASS lines and no FAIL line, then "sort rules check exit 0"   (the rules the seed can't show, through the real gearFilter.ts, under a Swedish default locale)
mkdir -p /tmp/gf-checks && for n in gear-check paging-check; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > "/tmp/gf-checks/$n.mjs"; done; for n in gear-check paging-check; do timeout 300 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; done
# expect: two lines: "gear-check exit 0 12 0", "paging-check exit 0 16 0"   (exit code, PASS count, FAIL count: v1's My gear check and v1.1's paging check still pass with the sort in the filter)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select count(*) from forge.item where name like 'CHECK %'"
# expect: 0
git diff --quiet "$(git merge-base main HEAD)" -- supabase/ && echo SUPABASE UNCHANGED
# expect: SUPABASE UNCHANGED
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
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e src/lib/gearFilter.ts -e src/components/ui/Table.tsx -e docs/superpowers/Design.md -e src/pages/gear/GearListPage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 4: Commit Task 14**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add src docs/superpowers/Design.md ralphloop/task.md
git commit -m "Task 14: Sort My gear by name, type, brand or weight"
```

**QC (for Shawn, in the browser):**
- As Pat, on My gear: Name shows ▲. Click Type: the list goes by type (Backpack first), Type shows ▲, and the address ends `?sort=type`. Click Type again: ▼, reversed, address `&desc=1`.
- Click Weight: lightest first (Spork), with Duct tape (no weight) last; again: heaviest first (Tent, 2P), Duct tape still last. Brand: items with no brand stay at the bottom both ways.
- With Weight ▼, pick the Food chip: Trail mix, then Dinner. Pick All, open Tent, 2P: "1 of 27", and Next goes to Backpack 60 L. "← Back to gear" returns to the list still sorted by weight, heaviest first.

---

## Self-Review Notes (v1.2)

*(Architect's draft, 2026-11-26, revised the same day after plan-adversary round 1 (0 High, 2 Med, 1 Low). Tasks 1 to 13 and their notes are unchanged; Task 14 comes after the v1.1 notes, so its section (which ratify reads) holds only its own notes. The only other edits are the title, the v1.2 lines in the header (the iteration paragraph, the spec and the goal) and Review Focus 22.)*

**How the code was checked.** Every file in Task 14 was written in a scratch copy of the repository at `main` (`8de5a33`, the v1.1 app), and this section was generated from those files, so each block is the tested file byte for byte.
- **A throwaway Supabase stack** on the loop server: its own `project_id`, ports 55531 to 55538, and GearForge's, Campsites' and the other stacks untouched. `supabase start` applied every migration and the seed (32 items: Pat 27, Sam 5).
- **The app:** `ralphloop/app-check.sh` passes in `gearforge-claude-worker:latest` against that stack: lint, typecheck, `vite build` and the console check ("56 page loads, no console errors", the same crawl as v1.1, because the sort headers are buttons, not links). `vite build`'s chunk-size note is there on `main` too; it isn't new.
- **Step 1 on its own** builds and passes lint and typecheck: `GearListPage` and `ItemFormPage` don't name the new fields, and `SortTh` is unused until Step 2.
- **Checks:** the sort check passes all **20** cases, and the sort rules check all **10**. v1's weight, gear (12), kit (12) and trip (18) checks, and v1.1's setup (20), admin (20) and paging (16) checks, all still pass on the Task 14 app. The Verify reruns the two that read My gear (gear and paging).

**The expected orders.** The sort check writes out Pat's 27 seeded items plus `CHECK blank` in each sort, from the seed's names, types, brands and grams. They hold on any machine:
- every pair of rows that ties on a column (Food: Dinner and Trail mix; MSR: Fuel canister and Stove; 85 g, 120 g, 180 g, 340 g; the 15 items with no brand; the 2 with no weight) differs at a letter whose order is the same in every collation, so the name order that breaks the tie doesn't depend on the database's collation;
- the type and brand comparisons use `localeCompare(…, 'en', { sensitivity: 'base' })`, so they don't depend on the browser's language either. "Paddle, PFD, Pillow" is the case that tells it apart from a case-sensitive sort (which puts PFD first);
- the name order itself is whatever `loadItems()` gives (the database's collation). The check reads it from the page instead of writing it out, and expects Name descending to be exactly that list reversed.

**Round 1 fixes.**
- **F1 (D42, default stands):** the spec said both "Name descending is that order reversed" and "ties keep the load order in both directions", which disagree for two items with the same name. Now Name descending reverses the names and keeps same-named items in id order, like a tie on any other column (`reverseByName`). The rules check pages through such a pair. The spec copy says so.
- **F2:** the browser check couldn't fail for three rules, because the seed's type keys sort like their names, and no seeded brand is all spaces or differs from another only in case. The new **sort rules check** runs the real `gearFilter.ts` in Node (the Supabase client stubbed, no database), under a Swedish default locale, on made-up items, and covers those three plus the fixed locale, same-named items and grams. Review Focus 22 says which check covers which rule.
- **F3:** Task 14 comes after `## Self-Review Notes (v1.1)`, so ratify's copy of the Task 14 section doesn't carry v1.1's notes.

**Break-tests, sort rules check.** Each change was made in `gearFilter.ts`, the rules check rerun and seen to fail, and the change undone (failures out of 10): sorting by type key, 1; no trim, 1; a bare `localeCompare(b)`, 2; the browser's locale (`undefined`), 1; the default sensitivity, 1; a code-point comparison, 3; a plain reverse for Name descending, 2; weight as text, 1.

**Break-tests, sort check.** Each change was built, the sort check rerun and seen to fail, and the change undone (failures out of 20):
- weight compared as text: 6;
- blanks following the direction (first when descending): 9;
- ties reversed when descending: 6;
- a case-sensitive comparison: 2 (both Type cases);
- the sort not written to the address: 12;
- the sort not read from the address: 9;
- a header that never reverses: 4;
- `SortTh` without `aria-sort`: 11.

**Spec coverage (section 6 → the sort check, and the rules check where the seed can't show a rule).**
- Each column, both directions, blanks last: cases 2 and 4 to 9.
- Weight by grams across units: cases 8 and 9 run as Pat, whose unit is imperial, and text order of his weights differs from their gram order.
- The address gets `sort` / `desc` (cases 2 to 10), and opening it directly gives the same order (case 11).
- From a sorted list, Previous / Next and "n of N" follow the sort, and the back link keeps it: cases 14 to 18.
- A type chip together with a sort: cases 12 and 13; a search with a sort: case 19.
- The default address still gives today's order: cases 1, 3 and 20, plus v1's gear check and v1.1's paging check.
- Type by name, an all-spaces brand, case, the fixed locale, same-named items under Name descending, and grams: the sort rules check, one case each.
- The console check stays clean, and the database suite is unchanged (`SUPABASE UNCHANGED`).

**Task boundaries.** One task: the four files change together and nothing else depends on them. No migration, test file or seed change, so no ratify proof run.

**Order check.** `SortTh` and its `Design.md` entry come in Step 1, before Step 2 uses them. The gate runs after Step 1 with `GearFilter`'s new fields and no caller of `SortTh`, and that state was built and checked.

---

## Task 15: Purchase, condition, expiry and size details on gear

Eleven new fields on a gear item, as traits, in three groups, each offered by the types it fits (spec 2026-11-27, section 4): **Purchase and condition** on every type, including types an admin adds later; **Expiry** on food, fuel, first aid, toiletries and electronics; **Size and material** on the craft, shelter, pack and bag types. Condition is a pick-list. On the gear form the groups sit under their own headings after the standard fields; a length is stored in centimetres and shown in inches to people on imperial. GearForge-only: vocabulary rows and one replaced admin function, no ForgeDB change, no new table, no seed change.

**Files:** Create `supabase/migrations/20261127000100_add_gear_details.sql`, `supabase/tests/01900_gear_details.test.sql`, `src/lib/measure.ts` and `src/components/ui/MeasureInput.tsx`. Replace `supabase/tests/01200_gear_vocabulary.test.sql` and `supabase/tests/01700_admin_types.test.sql` (one assertion each; Global Constraints 4, v1.3), `docs/superpowers/Design.md` (MeasureInput, the link out of GearForge, field groups), `src/lib/vocabulary.ts`, `src/pages/gear/ItemFormPage.tsx` and `src/pages/admin/AdminTypesPage.tsx`.

**Interfaces:** Consumes: ForgeDB's vocabulary tables and its option check (`forge_private.validate_trait_value`, `23514` for a value that isn't an option); `gear.save_item` (Task 4), which already stores option values as text and refuses a trait the type doesn't offer (`22023`); `gear.admin_add_type` (Task 9); `loadVocabulary()`, `TraitDef`, `TypeDef` (Task 4); `draftValues` in `items.ts`, which already drops empty values and traits the type doesn't offer (Task 4); `WeightUnit` (Task 3); the UI components and `buttonClasses` (Task 2). Produces: traits `purchase_date`, `purchase_price` (USD), `vendor`, `serial_number`, `warranty_until`, `condition` (option: New, Good, Worn, Needs repair), `manual_url`, `expires_on`, `material`, `length` (cm), `packed_volume` (L), linked to types at sort orders 10 to 16, 20 and 30 to 32; `gear.admin_add_type` giving a new type 11 fields; `TraitDef.options: string[]`; `FIELD_GROUPS` (vocabulary.ts); `lengthInputUnit`, `cmToInput`, `inputToCm`, `inputToAmount`, `amountToInput`, `CM_PER_INCH` (measure.ts); `MeasureInput({ label, suffix, initialText, parse, onChange, help })`.

- [x] **Step 1: Write the detail traits, their type links, the replaced `gear.admin_add_type`, and their tests**

The migration inserts vocabulary rows only (by key, skipping rows that exist) and replaces one function's body; it creates no table and changes no column, so the generated types don't change. Two existing tests expected exactly the four standard fields and are replaced with versions that differ in exactly that one assertion each (Global Constraints 4, v1.3); `01900` is new. The app needs no change for this step: the form already shows every trait its type offers (the new ones as plain fields until Step 2), and saving drops empty ones.

Create `supabase/migrations/20261127000100_add_gear_details.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.3 (spec 2026-11-27): purchase, condition, expiry and size details on
-- gear. They are single values, so they are traits: vocabulary rows in
-- ForgeDB's tables, like 20261117000200, and no new table. Three groups, each
-- offered by the types it fits:
--   Purchase and condition: every type, now and later (gear.admin_add_type
--     is replaced below, so a type an admin adds gets them too);
--   Expiry: food, fuel, first aid, toiletries and electronics;
--   Size and material: boat, paddle, tent, tarp, backpack, sleeping bag,
--     quilt, sleeping pad and dry bag.
-- Everything refers to vocabulary by key and skips rows that already exist,
-- so re-running it changes nothing.

-- Length is always stored in centimetres; the app converts for display.
insert into forge.trait (key, label, data_type, unit) values
  ('purchase_date', 'Purchase date', 'date', null),
  ('purchase_price', 'Purchase price', 'number', 'USD'),
  ('vendor', 'Bought from', 'text', null),
  ('serial_number', 'Serial number', 'text', null),
  ('warranty_until', 'Warranty until', 'date', null),
  ('condition', 'Condition', 'option', null),
  ('manual_url', 'Manual or product page', 'text', null),
  ('expires_on', 'Expires on', 'date', null),
  ('material', 'Material', 'text', null),
  ('length', 'Length', 'number', 'cm'),
  ('packed_volume', 'Packed volume', 'number', 'L')
on conflict (key) do nothing;

-- Condition is a pick-list. Gear that is out of use for good is archived, so
-- there is no "retired" option.
insert into forge.trait_option (trait_id, value, sort_order)
select tr.id, v.value, v.sort_order
from (values ('New', 1), ('Good', 2), ('Worn', 3), ('Needs repair', 4)) as v (value, sort_order)
join forge.trait tr on tr.key = 'condition'
on conflict (trait_id, value) do nothing;

-- Purchase and condition: every type there is, after the four standard
-- traits (sort orders 1 to 4).
insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
select ty.id, tr.id, false, v.sort_order
from forge.type ty
cross join (values ('purchase_date', 10), ('purchase_price', 11), ('vendor', 12), ('serial_number', 13),
                   ('warranty_until', 14), ('condition', 15), ('manual_url', 16)) as v (trait_key, sort_order)
join forge.trait tr on tr.key = v.trait_key
on conflict (type_id, trait_id) do nothing;

-- Expiry.
insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
select ty.id, tr.id, false, 20
from forge.type ty
join forge.trait tr on tr.key = 'expires_on'
where ty.key in ('food', 'fuel', 'first_aid', 'toiletries', 'electronics')
on conflict (type_id, trait_id) do nothing;

-- Size and material.
insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
select ty.id, tr.id, false, v.sort_order
from forge.type ty
cross join (values ('material', 30), ('length', 31), ('packed_volume', 32)) as v (trait_key, sort_order)
join forge.trait tr on tr.key = v.trait_key
where ty.key in ('boat', 'paddle', 'tent', 'tarp', 'backpack', 'sleeping_bag', 'quilt', 'sleeping_pad', 'dry_bag')
on conflict (type_id, trait_id) do nothing;

-- Adds a type and returns its key, as 20261121000300 did, except that a new
-- type now offers the four standard traits and the seven purchase and
-- condition traits (11), in the same order as every starting type. Refused
-- (22023) when the name is blank or gives no key that starts with a letter,
-- and (23505) when the key is taken.
create or replace function gear.admin_add_type(p_name text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
  v_key text;
  v_type_id int;
  v_traits int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a type name has 1 to 60 characters' using errcode = '22023';
  end if;
  v_key := pg_catalog.btrim(pg_catalog.regexp_replace(pg_catalog.lower(v_name), '[^a-z0-9]+', '_', 'g'), '_');
  if v_key !~ '^[a-z][a-z0-9_]*$' then
    raise exception 'a type name must start with a letter (a to z)' using errcode = '22023';
  end if;
  if exists (select 1 from forge.type t where t.key = v_key) then
    raise exception 'there is already a type with the key %', v_key using errcode = '23505';
  end if;
  insert into forge.type (key, name) values (v_key, v_name) returning id into v_type_id;
  insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
  select v_type_id, tr.id, false, v.sort_order
  from (values ('weight', 1), ('brand', 2), ('model', 3), ('consumable', 4),
               ('purchase_date', 10), ('purchase_price', 11), ('vendor', 12), ('serial_number', 13),
               ('warranty_until', 14), ('condition', 15), ('manual_url', 16)) as v (trait_key, sort_order)
  join forge.trait tr on tr.key = v.trait_key;
  get diagnostics v_traits = row_count;
  if v_traits <> 11 then
    raise exception 'the standard item traits are missing' using errcode = '22023';
  end if;
  return v_key;
end;
$$;
revoke execute on function gear.admin_add_type(text) from public, anon;
grant execute on function gear.admin_add_type(text) to authenticated;
~~~

Create `supabase/tests/01200_gear_vocabulary.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- GearForge's vocabulary (spec section 5), looked up by key. v1.3 (spec
-- 2026-11-27): the standard four come first (sort orders 1 to 4); the detail
-- traits after them are checked in 01900.
begin;
select plan(6);

select results_eq(
  $$select key::text, name::text from forge.collection_type where key in ('trip', 'kit') order by key collate "C"$$,
  $$values ('kit'::text, 'Kit'::text), ('trip', 'Trip')$$,
  'the two list kinds exist');

select results_eq(
  $$select key::text, data_type::text, coalesce(unit, '')::text from forge.trait
    where key in ('weight', 'brand', 'model', 'consumable', 'worn', 'trip_start', 'trip_end')
    order by key collate "C"$$,
  $$values ('brand'::text, 'text'::text, ''::text), ('consumable', 'boolean', ''), ('model', 'text', ''),
           ('trip_end', 'date', ''), ('trip_start', 'date', ''), ('weight', 'number', 'g'), ('worn', 'boolean', '')$$,
  'the seven traits exist with the right data_type, and weight is in grams');

select results_eq(
  $$select string_agg(key, ',' order by key collate "C") from forge.type
    where key in ('tent', 'tarp', 'bivy', 'sleeping_bag', 'quilt', 'sleeping_pad', 'pillow', 'backpack', 'dry_bag',
                  'stuff_sack', 'stove', 'cookware', 'utensil', 'water_filter', 'water_container', 'fuel', 'food',
                  'water', 'clothing', 'rain_gear', 'footwear', 'headlamp', 'navigation', 'first_aid', 'repair_kit',
                  'boat', 'paddle', 'pfd', 'spray_skirt', 'toiletries', 'electronics', 'knife_tool', 'other')$$,
  $$values ('backpack,bivy,boat,clothing,cookware,dry_bag,electronics,first_aid,food,footwear,fuel,headlamp,knife_tool,navigation,other,paddle,pfd,pillow,quilt,rain_gear,repair_kit,sleeping_bag,sleeping_pad,spray_skirt,stove,stuff_sack,tarp,tent,toiletries,utensil,water,water_container,water_filter'::text)$$,
  'all 33 starting types exist');

select is(
  (select array_agg(ty.key::text order by ty.key collate "C") from forge.type ty
   where ty.key in ('tent', 'tarp', 'bivy', 'sleeping_bag', 'quilt', 'sleeping_pad', 'pillow', 'backpack', 'dry_bag',
                    'stuff_sack', 'stove', 'cookware', 'utensil', 'water_filter', 'water_container', 'fuel', 'food',
                    'water', 'clothing', 'rain_gear', 'footwear', 'headlamp', 'navigation', 'first_aid', 'repair_kit',
                    'boat', 'paddle', 'pfd', 'spray_skirt', 'toiletries', 'electronics', 'knife_tool', 'other')
     and (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
          where tt.type_id = ty.id and not tt.is_required and tt.sort_order < 10) is distinct from 'weight,brand,model,consumable'),
  null, 'every starting type offers weight, brand, model and consumable first, in that order, none required');

select is(
  (select count(*) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
   where tr.key in ('worn', 'trip_start', 'trip_end')),
  0::bigint, 'worn and the trip dates are not item traits: no type offers them');

select tests.authenticate_as(tests.create_user('vocab-reader@example.test'));
select is((select count(*) from forge.type where key = 'tent'), 1::bigint, 'any signed-in person reads the vocabulary');
select tests.clear_authentication();

select * from finish();
rollback;
~~~

Create `supabase/tests/01700_admin_types.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.1 (spec 2026-11-21, sections 3, 4 and 7): an admin adds and renames
-- gear types. Ada is an app admin; Pat is not. v1.3 (spec 2026-11-27): a new
-- type also gets the purchase and condition fields.
begin;
select plan(17);

select tests.create_user('at-ada@example.test') as ada \gset
select tests.create_user('at-pat@example.test') as pat \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid);

select tests.authenticate_as(:'ada'::uuid);
select is(gear.admin_add_type('  Test Bear canister '), 'test_bear_canister', 'the key comes from the name');
select tests.clear_authentication();
select is((select name from forge.type where key = 'test_bear_canister'), 'Test Bear canister', 'the name is kept, trimmed');
select is(
  (select string_agg(tr.key || ':' || tt.is_required, ',' order by tt.sort_order)
   from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id
   where ty.key = 'test_bear_canister'),
  'weight:false,brand:false,model:false,consumable:false,purchase_date:false,purchase_price:false,vendor:false,serial_number:false,warranty_until:false,condition:false,manual_url:false',
  'a new type offers the standard four fields, then the purchase and condition fields, in order, none required');

select tests.authenticate_as(:'ada'::uuid);
select is(gear.admin_add_type('Test Bear-Canister 2!'), 'test_bear_canister_2', 'other characters become one underscore');
select throws_ok($$select gear.admin_add_type('test bear canister')$$, '23505', null, 'a name that gives a key already taken is refused');
select throws_ok($$select gear.admin_add_type('   ')$$, '22023', null, 'a blank name is refused');
select throws_ok($$select gear.admin_add_type('2 Test')$$, '22023', null, 'a name must start with a letter');
select lives_ok($$select gear.admin_rename_type('test_bear_canister', 'Test Bear can')$$, 'an admin renames a type');
select tests.clear_authentication();
select is((select key || ',' || name from forge.type where name = 'Test Bear can'), 'test_bear_canister,Test Bear can',
  'rename changes the name and keeps the key');

-- Items keep their type through a rename, and the list counts them.
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST canister', 'test_bear_canister', '{"weight": 700}');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_rename_type('test_bear_canister', 'Test Bear canister');
select is((select name || ',' || item_count from gear.admin_list_types() where key = 'test_bear_canister'),
  'Test Bear canister,1', 'the type list shows each type''s name and how many items have it');
select is((select count(*) from gear.admin_list_types()), (select count(*) from forge.type),
  'and lists every type');
select throws_ok($$select gear.admin_rename_type('test_no_such_type', 'Nothing')$$, '22023', null, 'renaming an unknown type is refused');
select throws_ok($$select gear.admin_rename_type('test_bear_canister', '')$$, '22023', null, 'renaming to a blank name is refused');
select tests.clear_authentication();

-- Only admins.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_add_type('Test sneaky')$$, '42501', null, 'a non-admin cannot add a type');
select throws_ok($$select gear.admin_rename_type('tent', 'Test sneaky')$$, '42501', null, 'a non-admin cannot rename a type');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'a non-admin cannot list type counts');
select tests.clear_authentication();
select is((select name from forge.type where key = 'tent'), 'Tent', 'and the type is unchanged');

select * from finish();
rollback;
~~~

Create `supabase/tests/01900_gear_details.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.3 (spec 2026-11-27, sections 4 and 6): the purchase, condition, expiry
-- and size details, as traits, each group offered by the types it fits.
-- Looked up by key. Pat saves a tent with details; Ada is an app admin.
begin;
select plan(16);

select results_eq(
  $$select key::text, label::text, data_type::text, coalesce(unit, '')::text from forge.trait
    where key in ('purchase_date', 'purchase_price', 'vendor', 'serial_number', 'warranty_until', 'condition',
                  'manual_url', 'expires_on', 'material', 'length', 'packed_volume')
    order by key collate "C"$$,
  $$values ('condition'::text, 'Condition'::text, 'option'::text, ''::text),
           ('expires_on', 'Expires on', 'date', ''),
           ('length', 'Length', 'number', 'cm'),
           ('manual_url', 'Manual or product page', 'text', ''),
           ('material', 'Material', 'text', ''),
           ('packed_volume', 'Packed volume', 'number', 'L'),
           ('purchase_date', 'Purchase date', 'date', ''),
           ('purchase_price', 'Purchase price', 'number', 'USD'),
           ('serial_number', 'Serial number', 'text', ''),
           ('vendor', 'Bought from', 'text', ''),
           ('warranty_until', 'Warranty until', 'date', '')$$,
  'the eleven detail traits exist with their labels, data types and units (length in centimetres)');

select is(
  (select string_agg(o.value, ',' order by o.sort_order) from forge.trait_option o join forge.trait tr on tr.id = o.trait_id
   where tr.key = 'condition'),
  'New,Good,Worn,Needs repair', 'condition offers New, Good, Worn and Needs repair, in that order');

select is(
  (select array_agg(ty.key::text order by ty.key collate "C") from forge.type ty
   where (select string_agg(tr.key || ':' || tt.sort_order || ':' || tt.is_required, ',' order by tt.sort_order)
          from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
          where tt.type_id = ty.id and tt.sort_order between 10 and 19)
         is distinct from 'purchase_date:10:false,purchase_price:11:false,vendor:12:false,serial_number:13:false,warranty_until:14:false,condition:15:false,manual_url:16:false'),
  null, 'every type offers the seven purchase and condition fields, at sort orders 10 to 16, none required');

select is(
  (select string_agg(ty.key, ',' order by ty.key collate "C") from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id
   where tr.key = 'expires_on' and tt.sort_order = 20 and not tt.is_required),
  'electronics,first_aid,food,fuel,toiletries', 'expiry is offered by food, fuel, first aid, toiletries and electronics');

select is(
  (select count(*) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id where tr.key = 'expires_on'),
  5::bigint, 'and by no other type');

select results_eq(
  $$select tr.key::text, string_agg(ty.key, ',' order by ty.key collate "C")::text from forge.type_trait tt
    join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id
    where tr.key in ('material', 'length', 'packed_volume') and not tt.is_required
      and tt.sort_order = case tr.key when 'material' then 30 when 'length' then 31 else 32 end
    group by tr.key order by tr.key collate "C"$$,
  $$values ('length'::text, 'backpack,boat,dry_bag,paddle,quilt,sleeping_bag,sleeping_pad,tarp,tent'::text),
           ('material', 'backpack,boat,dry_bag,paddle,quilt,sleeping_bag,sleeping_pad,tarp,tent'),
           ('packed_volume', 'backpack,boat,dry_bag,paddle,quilt,sleeping_bag,sleeping_pad,tarp,tent')$$,
  'size and material are offered by the craft, shelter, pack and bag types, at sort orders 30 to 32');

select is(
  (select count(*) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
   where tr.key in ('material', 'length', 'packed_volume')),
  27::bigint, 'and by no other type');

select is(
  (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id where ty.key = 'utensil'),
  'weight,brand,model,consumable,purchase_date,purchase_price,vendor,serial_number,warranty_until,condition,manual_url',
  'a utensil offers the standard fields and the purchase and condition fields only');

select is(
  (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id where ty.key = 'food'),
  'weight,brand,model,consumable,purchase_date,purchase_price,vendor,serial_number,warranty_until,condition,manual_url,expires_on',
  'food adds expiry');

select is(
  (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id where ty.key = 'tent'),
  'weight,brand,model,consumable,purchase_date,purchase_price,vendor,serial_number,warranty_until,condition,manual_url,material,length,packed_volume',
  'a tent adds size and material');

-- Saving details through gear.save_item.
select tests.create_user('gd-pat@example.test') as pat \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid);
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST tent', 'tent',
  '{"weight": 1640, "purchase_date": "2025-05-01", "purchase_price": 549.99, "vendor": "TEST shop",
    "condition": "Worn", "length": 254, "packed_volume": 4.5}') as tent \gset
select tests.clear_authentication();

select is(
  (select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_date::text, v.value_bool::text), ','
                     order by tr.key collate "C")
   from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = :tent),
  'condition=Worn,length=254,packed_volume=4.5,purchase_date=2025-05-01,purchase_price=549.99,vendor=TEST shop,weight=1640',
  'a tent saves its details, each in the column for its data type');

select tests.authenticate_as(:'pat'::uuid);
select throws_ok(
  format($$select gear.save_item('TEST tent', 'tent', '{"condition": "Broken"}', %s)$$, :tent),
  '23514', null, 'a condition that is not one of the options is refused');
select tests.clear_authentication();
select is(
  (select v.value_text from forge.item_trait v join forge.trait tr on tr.id = v.trait_id
   where v.item_id = :tent and tr.key = 'condition'),
  'Worn', 'and the item keeps its details');

select tests.authenticate_as(:'pat'::uuid);
select throws_ok(
  format($$select gear.save_item('TEST tent', 'tent', '{"expires_on": "2027-01-31"}', %s)$$, :tent),
  '22023', null, 'a tent has no expiry date to save');
select is(
  (select count(*) from forge.trait_option o join forge.trait tr on tr.id = o.trait_id where tr.key = 'condition'),
  4::bigint, 'a signed-in person reads the condition options (the form needs them)');
select tests.clear_authentication();

-- A type an admin adds gets the purchase and condition fields, not expiry or size.
select tests.create_user('gd-ada@example.test') as ada \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid);
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_add_type('Test canoe cart');
select tests.clear_authentication();
select is(
  (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id where ty.key = 'test_canoe_cart'),
  'weight,brand,model,consumable,purchase_date,purchase_price,vendor,serial_number,warranty_until,condition,manual_url',
  'a type an admin adds offers the standard fields and the purchase and condition fields');

select * from finish();
rollback;
~~~

- [x] **Step 2: Write the detail fields on the gear form, `MeasureInput` and its Design.md entries, and the admin types page's help text**

`measure.ts` converts lengths (centimetres stored; cm or inches shown, by the person's unit) and parses plain amounts. `MeasureInput` is a number field with its unit at the right edge, like WeightInput, which stays as it is. `vocabulary.ts` loads each option trait's options and names the field groups. The form shows the standard fields first, then each group the type offers under its own heading, a pick-list for Condition, the unit on Purchase price, Length and Packed volume, and an "Open link" under the manual field for a web address only. `Design.md` gains MeasureInput, the link out of GearForge and field groups, in this same step (style-task.md).

Create `src/lib/measure.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
// Numbers on the gear form other than weight (spec 2026-11-27, section 5):
// lengths, and plain amounts (a price, a packed volume). The database always
// holds a length in centimetres; the person's unit (the same setting as for
// weight) only changes what they see and type: centimetres, or inches.
import type { WeightUnit } from '../auth/account.ts';

export const CM_PER_INCH = 2.54;

// What the length field shows at its right edge.
export function lengthInputUnit(unit: WeightUnit): string {
  return unit === 'metric' ? 'cm' : 'in';
}

// One decimal, without a trailing ".0".
function oneDecimal(value: number): string {
  return String(Math.round(value * 10) / 10);
}

// Centimetres as the person would type them: centimetres, or inches, to one decimal.
export function cmToInput(cm: number | null, unit: WeightUnit): string {
  if (cm === null) return '';
  return oneDecimal(unit === 'metric' ? cm : cm / CM_PER_INCH);
}

// Typed text to a number of zero or more: null for empty, 'invalid' for anything else.
export function inputToAmount(text: string): number | null | 'invalid' {
  const trimmed = text.trim();
  if (trimmed === '') return null;
  const value = Number(trimmed);
  if (!Number.isFinite(value) || value < 0) return 'invalid';
  return value;
}

// Typed text to centimetres, to one decimal: null for empty, 'invalid' for
// anything that isn't a number of zero or more.
export function inputToCm(text: string, unit: WeightUnit): number | null | 'invalid' {
  const value = inputToAmount(text);
  if (value === null || value === 'invalid') return value;
  return Math.round((unit === 'metric' ? value : value * CM_PER_INCH) * 10) / 10;
}

// A stored amount as the person would type it.
export function amountToInput(value: number | null): string {
  return value === null ? '' : String(value);
}
~~~

Create `src/components/ui/MeasureInput.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useId, useState } from 'react';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

type MeasureInputProps = {
  label: string;
  suffix: string;
  initialText: string;
  parse: (text: string) => number | null | 'invalid';
  onChange: (value: { value: number | null; isValid: boolean }) => void;
  help?: string;
};

// A number with its unit at the right edge (USD, L, cm or in), for any number
// trait but weight (Design.md: MeasureInput). The person types in the unit
// shown; parse (from src/lib/measure.ts) turns that into what is stored.
export default function MeasureInput({ label, suffix, initialText, parse, onChange, help }: MeasureInputProps) {
  const id = useId();
  const [text, setText] = useState(initialText);
  const error = parse(text) === 'invalid' ? 'Enter a number, such as 12.5, or leave it empty.' : null;

  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <div className="relative">
        <input
          id={id}
          inputMode="decimal"
          className={`${fieldClasses(Boolean(error))} pr-12 text-right tabular-nums`}
          value={text}
          onChange={(e) => {
            setText(e.target.value);
            const next = parse(e.target.value);
            onChange(next === 'invalid' ? { value: null, isValid: false } : { value: next, isValid: true });
          }}
        />
        <span className="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-2 text-sm text-gray-500">
          {suffix}
        </span>
      </div>
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
~~~

Create `docs/superpowers/Design.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge design system (v1 prototyping look)

The visual source of truth for GearForge v1. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: a prototyping look** (Shawn, 2026-11-15). It is dense and text-first, like a well-made spreadsheet. GearForge gets a fresh, real visual design of its own once the framework is built. Until then this file is binding.

Based on MyGear's `Design.MD` (same palette, same four button variants), with three changes:
- **Density:** the whitespace is tightened.
- **Tailwind v4:** the tokens live in CSS.
- **GearForge's own patterns:** lists, kits, trips and weights.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`).

## Principles

- **Dense, not cramped.** Tight rows and small gaps, so a trip with 40 items fits on one laptop screen without scrolling. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Neutral first, colour second.** The UI is mostly gray, white and black. Colour is for the one accent and for semantic states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Boring is correct.** No gradients, no animation for its own sake, no shadows on everything.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, …). The `gray` scale replaces Tailwind's default gray.

```css
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}
```

**Usage**
- **Page background:** `bg-gray-50`. Content surfaces are `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Borders and dividers:** `border-gray-200`.
- **Primary actions and links:** `accent-600`, hover `accent-700`.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

| Role | Classes |
|---|---|
| Page title (h1) | `text-xl font-semibold text-gray-900` |
| Section title (h2) | `text-base font-semibold text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-medium text-gray-700` |
| Table header, badge, small caption | `text-xs` (the only places `text-xs` is used) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

Use Tailwind's default line height.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `3` = 12px, `4` = 16px, `6` = 24px. **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-3 sm:px-4 py-4` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-3` |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-3 py-1.5` |
| Input | `px-2 py-1.5` |
| Table cell | `px-2 py-1` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- `rounded` (4px) for buttons, inputs, cards and panels. `rounded-full` only for badges.
- **No shadows**, except `shadow-lg` on the confirm dialog's panel, so it stands off the page.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-accent-600 text-white hover:bg-accent-700
secondary: bg-white text-gray-700 border border-gray-300 hover:bg-gray-50
danger:    bg-white text-danger-700 border border-danger-500 hover:bg-danger-50
ghost:     text-accent-600 hover:text-accent-700 hover:underline (no padding, border or background)
all but ghost: px-3 py-1.5 rounded text-sm font-medium
all:       disabled:opacity-50 disabled:cursor-not-allowed
           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all").

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

**A link out of GearForge** (only the manual link on the gear form) is a plain `<a href target="_blank" rel="noopener noreferrer">` with the ghost Button classes (`buttonClasses('ghost')`), labelled "Open link". It is shown only for an `http:` or `https:` address; any other value (a `javascript:` link, a bare word) shows no link.

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-medium text-gray-700 mb-1
field:  w-full rounded border border-gray-300 bg-white px-2 py-1.5 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### WeightInput (`WeightInput.tsx`)

A number field with the user's unit shown at its right edge (`g`, or `oz`). The user types in their unit; the component reports **grams** (an integer) to its parent. Same field classes as Input. Empty means "no weight".

### MeasureInput (`MeasureInput.tsx`)

A number field with its unit shown at its right edge, for every number trait except weight: `USD` (purchase price), `L` (packed volume), and `cm` or `in` for length, by the user's unit setting. Same markup and field classes as WeightInput (`pr-12` for the longer units). The parent gives the text to start with and a `parse` function from `src/lib/measure.ts`, which turns what the user typed into the stored number (a length always in **centimetres**, to one decimal) or `'invalid'`, shown as the same error line as WeightInput. Empty means "no value". Weight keeps WeightInput.

### Checkbox (`Checkbox.tsx`)

```
wrapper: inline-flex items-center gap-2 text-sm text-gray-700
box:     h-4 w-4 rounded border-gray-300 accent-accent-600
         focus:outline-none focus:ring-2 focus:ring-accent-500
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page.

### Card (`Card.tsx`)

`bg-white border border-gray-200 rounded p-3`. Use cards only where something must stand apart (a form, a summary). Lists and tables sit straight on a white panel, not in nested cards.

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
table:      w-full text-sm bg-white border border-gray-200 rounded
header row: bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide
cells:      px-2 py-1 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-gray-200, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th`, `SortTh` and `Td`. `Th`, `SortTh` and `Td` take `numeric` to right-align. The table scrolls sideways inside its own `overflow-x-auto` wrapper at phone width; the page never does.

**Sortable headers (`SortTh`, v1.2).** A column that sorts the table has `SortTh` in place of `Th`. Its label is a button in the header's own type (no padding, border or background), with an arrow after it:

```
button: inline-flex items-center gap-1 uppercase tracking-wide hover:text-gray-700
        focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
arrow:  ▲ ascending, ▼ descending, text-gray-700, aria-hidden; invisible when the column isn't sorted (so headers don't shift)
```

The sorted header carries `aria-sort` (`ascending` or `descending`); the others carry none. Clicking a header sorts by that column, ascending; clicking the sorted header reverses it. The sort lives in the address with the page's filter (My gear), so paging follows it. A sort is a button, never a link: it changes this page, it doesn't go to another one.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line at every width over 400px:

```
row:  flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50
      [checkbox, trip only] [name, flex-1, truncate] [quantity] [weight] [badges] [row action]
```

Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns (`w-10` and `w-20`), so the columns line up down the list.

### Group header (`GroupHeader.tsx`)

The heading over one kit's rows on a trip, or over "Trip only":

```
flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1
  [name: text-sm font-semibold text-gray-900, flex-1] [ticked count "4/6": text-xs text-gray-500 tabular-nums]
  [Tick all: Button ghost]
```

### Weight summary (`WeightSummary.tsx`)

The totals strip at the top of a kit or trip:

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
  order: Total, Base, Worn, Consumables
  if unweighed_count > 0: text-warning-700 "3 items have no weight"
```

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium`. Tones:
- `neutral` (`bg-gray-100 text-gray-700`) for **worn** and **archived**;
- `accent` (`bg-accent-50 text-accent-700`) for **consumable**;
- `warning` (`bg-warning-50 text-warning-700`) for **no weight**.

On the admin pages (v1.1): `accent` for **admin** and a **pending** invite, `warning` for **suspended** and a **revoked** invite, `neutral` for a **used** invite.

### Figures (`Figures.tsx`)

A strip of labelled counts, laid out exactly like the weight summary: the admin report's totals (v1.1).

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
```

Prop `figures`: a list of `{ label, value }`. Weights never go in it (they are the weight summary's).

### Chip (`Chip.tsx`)

A filter that is switched on or off, such as a type on My gear. A row of chips sits in `flex flex-wrap gap-2`, and one of them ("All") clears the filter.

```
base:     inline-flex items-center rounded-full border px-2 py-0.5 text-sm
          focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
on:       bg-accent-50 border-accent-500 text-accent-700
off:      bg-white border-gray-300 text-gray-700 hover:bg-gray-50
```

It is a button with `aria-pressed`. Never use a chip for navigation (that is a ButtonLink) or for an action.

### Alert (`Alert.tsx`)

```
base:    rounded border p-2 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `text-sm font-medium text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4
panel:   w-full max-w-md rounded bg-white p-4 shadow-lg
title:   text-base font-semibold text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Pager (`Pager.tsx`)

Previous and next through a list, above an item's form (v1.1): "← Previous · 3 of 27 · Next →".

```
flex flex-wrap items-center gap-2 text-sm
  [← Previous: ButtonLink ghost] [· text-gray-500] [3 of 27: text-gray-500 tabular-nums] [·] [Next →: ButtonLink ghost]
```

Previous and Next are links (so the console check can follow them). At either end that one is a disabled ghost Button instead: no wrap-around. The links keep the list's filter in the address, so paging follows the list the person came from.

### Page header (`PageHeader.tsx`)

The top of every signed-in page:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 text-xl font-semibold text-gray-900] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`.

### Nav (`Nav.tsx`)

```
bar:    bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4
title:  text-sm font-semibold text-gray-900 ("GearForge")
links:  text-sm text-gray-600 hover:text-gray-900; active: text-gray-900 font-medium
right:  the display name (text-sm text-gray-500) and Sign out (Button ghost)
```

Links: Gear, Kits, Trips, Profile, and **Admin** after them for app admins only (v1.1; `isAdmin` prop). The authenticated layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own). A detail page also has a "← Back to …" ghost link above its title.

## Layout

- **Every signed-in page:** Nav, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right.
- **Forms and settings:** single column, `max-w-md`.
- **Field groups on a form:** fields that belong together (on the gear form: Purchase and condition, Expiry, Size and material) sit after the main fields in a `<section aria-labelledby>` with a Group heading (h3, Typography) and `space-y-3 pt-1`. A group with no fields shows no heading.
- **Lists (gear, kits, trips):** full container width, a Table or a panel of List rows.
- **Phone width:** everything stacks to one column. A table scrolls inside its wrapper, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`).
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`).
- No shadows other than the dialog's.
- No `text-xs` for anything a person reads as body text.
- No second component that does an existing component's job.
~~~

Create `src/lib/vocabulary.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// GearForge's vocabulary (a migration, not user data): gear types, the traits
// each one offers (with an option trait's options, in order), and the two
// list kinds. It doesn't change while the app runs, so it is loaded once.
export type TraitDef = { id: number; key: string; label: string; dataType: string; unit: string | null; options: string[] };
export type TypeDef = { id: number; key: string; name: string; traits: TraitDef[] };
export type ListKind = 'kit' | 'trip';
export type Vocabulary = {
  types: TypeDef[];
  traitIds: Map<string, number>;
  listTypeIds: Record<ListKind, number>;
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

let cached: Promise<Vocabulary> | null = null;

async function fetchVocabulary(): Promise<Vocabulary> {
  const forge = supabase.schema('forge');
  const [types, traits, listTypes] = await Promise.all([
    forge.from('type').select('id, key, name, type_trait(sort_order, trait(id, key, label, data_type, unit, trait_option(value, sort_order)))'),
    forge.from('trait').select('id, key'),
    forge.from('collection_type').select('id, key').in('key', ['kit', 'trip']),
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

  return {
    types: typeDefs,
    traitIds: new Map((traits.data ?? []).map((t) => [t.key, t.id])),
    listTypeIds: { kit, trip },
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

Create `src/pages/gear/ItemFormPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useId, useState, type ReactNode } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { useAccount, type WeightUnit } from '../../auth/account.ts';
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
  updateItem,
  type GearItem,
  type TraitValue,
} from '../../lib/items.ts';
import { amountToInput, cmToInput, inputToAmount, inputToCm, lengthInputUnit } from '../../lib/measure.ts';
import { useLoad } from '../../lib/useLoad.ts';
import {
  CONSUMABLE_TYPE_KEYS,
  FIELD_GROUPS,
  loadVocabulary,
  type TraitDef,
  type Vocabulary,
} from '../../lib/vocabulary.ts';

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
    const vocabulary = await loadVocabulary();
    const isExisting = id !== null && Number.isInteger(id);
    const [item, items] = isExisting ? await Promise.all([loadItem(id), loadItems()]) : [null, []];
    return { vocabulary, item, items };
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
  return <ItemForm key={id ?? 'new'} vocabulary={state.data.vocabulary} item={state.data.item} listPath={listPath} pager={pager} />;
}

type FieldProps = {
  trait: TraitDef;
  value: TraitValue | null;
  unit: WeightUnit;
  onChange: (value: TraitValue | null, isValid?: boolean) => void;
};

// One trait's field, chosen by its data type (spec: the type's fields appear
// once it is chosen).
function TraitField({ trait, value, unit, onChange }: FieldProps) {
  const hint = HINTS[trait.key];
  if (trait.dataType === 'number' && trait.key === 'weight') {
    return (
      <WeightInput
        label={trait.label}
        unit={unit}
        initialGrams={typeof value === 'number' ? value : null}
        help={hint}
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

type ItemFormProps = { vocabulary: Vocabulary; item: GearItem | null; listPath: string; pager: ReactNode };

function ItemForm({ vocabulary, item, listPath, pager }: ItemFormProps) {
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const [typeId, setTypeId] = useState<number | null>(item?.typeId ?? null);
  const [name, setName] = useState(item?.name ?? '');
  const [values, setValues] = useState<Record<string, TraitValue | null>>(item?.values ?? {});
  const [invalid, setInvalid] = useState<Set<string>>(new Set());
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [confirming, setConfirming] = useState<number | null>(null);

  const type = vocabulary.types.find((t) => t.id === typeId) ?? null;
  const grouped = new Set(FIELD_GROUPS.flatMap((g) => g.keys));
  const field = (trait: TraitDef) => (
    <TraitField
      key={trait.key}
      trait={trait}
      unit={weightUnit}
      value={values[trait.key] ?? null}
      onChange={(value, isValid) => setValue(trait.key, value, isValid)}
    />
  );
  // Only the chosen type's fields count: a field the type doesn't offer isn't shown, so its mark can't hold Save back.
  const canSave = type !== null && name.trim() !== '' && type.traits.every((t) => !invalid.has(t.key)) && !busy;

  function chooseType(next: string) {
    const nextType = vocabulary.types.find((t) => String(t.id) === next) ?? null;
    setTypeId(nextType?.id ?? null);
    // A field the new type doesn't offer disappears, and so does its invalid mark: shown again later, it starts empty and valid.
    setInvalid((s) => new Set([...s].filter((key) => nextType?.traits.some((t) => t.key === key))));
    // The add form pre-ticks consumable for food, fuel and water.
    if (!item && nextType) setValues((v) => ({ ...v, consumable: CONSUMABLE_TYPE_KEYS.has(nextType.key) }));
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

  function save() {
    if (!type) return;
    void run(async () => {
      const draft = { name, type, values };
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
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              save();
            }}
          >
            {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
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

Create `src/pages/admin/AdminTypesPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { addType, loadAdminTypes, renameType, type AdminType } from '../../lib/admin.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { forgetVocabulary } from '../../lib/vocabulary.ts';

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

// Gear types (spec 2026-11-21, section 5): add one, or rename one. A new
// type gets the standard fields (weight, brand, model, consumable) and the
// purchase and condition fields (spec 2026-11-27, section 6). The key
// is made from the name once and never changes. There is no delete.
export default function AdminTypesPage() {
  const { state, reload } = useLoad(loadAdminTypes);
  const [name, setName] = useState('');
  const [editing, setEditing] = useState<AdminType | null>(null);
  const [newName, setNewName] = useState('');
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<string>) {
    setBusy(true);
    setError(null);
    setMessage(null);
    try {
      setMessage(await action());
      forgetVocabulary();
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader title="Gear types" back={BACK} />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void run(async () => {
                const key = await addType(name);
                setName('');
                return `Added, with the key ${key}.`;
              });
            }}
          >
            <Input
              label="New type"
              required
              maxLength={60}
              value={name}
              onChange={(e) => setName(e.target.value)}
              help="It gets the standard fields (weight, brand, model and consumable) and the purchase and condition fields. Gear types are shared by every app on this project built on ForgeDB."
            />
            <Button type="submit" variant="primary" disabled={busy || name.trim() === ''}>
              Add type
            </Button>
          </form>
        </Card>
      </div>
      {message && <Alert tone="success">{message}</Alert>}
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The types couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <Table>
          <THead>
            <Th>Name</Th>
            <Th>Key</Th>
            <Th numeric>Items</Th>
            <Th />
          </THead>
          <TBody>
            {state.data.map((t) => (
              <Tr key={t.key}>
                <Td>
                  {editing?.key === t.key ? (
                    <form
                      className="flex flex-wrap items-end gap-2"
                      onSubmit={(e) => {
                        e.preventDefault();
                        void run(async () => {
                          await renameType(t.key, newName);
                          setEditing(null);
                          return 'Renamed. The key stays the same.';
                        });
                      }}
                    >
                      <Input label={`New name for ${t.name}`} required maxLength={60} value={newName} onChange={(e) => setNewName(e.target.value)} />
                      <Button type="submit" variant="primary" disabled={busy || newName.trim() === ''}>
                        Save
                      </Button>
                      <Button variant="ghost" onClick={() => setEditing(null)}>
                        Cancel
                      </Button>
                    </form>
                  ) : (
                    t.name
                  )}
                </Td>
                <Td>{t.key}</Td>
                <Td numeric>{t.itemCount}</Td>
                <Td>
                  {editing?.key !== t.key && (
                    <Button
                      disabled={busy}
                      onClick={() => {
                        setEditing(t);
                        setNewName(t.name);
                      }}
                    >
                      Rename
                    </Button>
                  )}
                </Td>
              </Tr>
            ))}
          </TBody>
        </Table>
      )}
    </div>
  );
}
~~~

- [x] **Step 3: Verify Task 15**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The details check signs in as Pat, Sam and Ada, gives details to three seeded items (Pat's `Tent, 2P` and `Trail mix`, Sam's `Kayak paddle`) and adds one type (`check_canoe_cart`); it removes all of that at the end. v1's gear check (Task 5), v1.1's paging check (Task 12) and v1.2's sort check (Task 14), taken again from the plan on `main`, delete what they add. v1.1's admin check (Task 11) is **not** rerun: its "Add type" case counts the 4 fields a new type had then, and a new type now has 11 (decisions file, D48); `01700` and `01900` cover that function. A later task that wants the admin check back writes its new version under a **new file name** (the rerun above takes the first copy of a name it finds in the plan, which would be Task 11's).

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in supabase/migrations/20261127000100_add_gear_details.sql supabase/tests/01200_gear_vocabulary.test.sql supabase/tests/01700_admin_types.test.sql supabase/tests/01900_gear_details.test.sql src/lib/measure.ts src/components/ui/MeasureInput.tsx docs/superpowers/Design.md src/lib/vocabulary.ts src/pages/gear/ItemFormPage.tsx src/pages/admin/AdminTypesPage.tsx; do plan_match 15 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "10 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | tail -n 1
# expect: Result: PASS
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/01200_gear_vocabulary.test.sql supabase/tests/01700_admin_types.test.sql supabase/tests/01900_gear_details.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+'
# expect: Files=3, Tests=39   (01200's 6, 01700's 17 and 01900's 16: the two replaced files keep their plan counts)
git diff --name-status "$(git merge-base main HEAD)" -- supabase/migrations/ supabase/tests/ | grep -v '^A' | tr '\t' ' '
# expect: exactly two lines: "M supabase/tests/01200_gear_vocabulary.test.sql", "M supabase/tests/01700_admin_types.test.sql"   (Global Constraints 4, v1.3: no other existing migration or test changed)
git diff -U0 "$(git merge-base main HEAD)" -- supabase/tests/01200_gear_vocabulary.test.sql supabase/tests/01700_admin_types.test.sql | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]--' | grep -cE '^-'
# expect: 4   (besides comments, each replaced file changes only its one assertion: 01200 loses two lines of test 4, 01700 two lines of test 3)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select count(*) from forge.type_trait"; { echo 'begin;'; cat supabase/migrations/20261127000100_add_gear_details.sql; echo 'select count(*) from forge.type_trait;'; echo 'rollback;'; } | timeout 60 psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -X -q -t -A
# expect: two lines: 395, then 395   (33 types with 4 standard and 7 purchase fields, 5 with expiry, 9 with 3 size fields; running the migration again adds nothing)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select string_agg(p.proname || ':' || p.prosecdef || ':' || has_function_privilege('anon', p.oid, 'execute') || ':' || has_function_privilege('authenticated', p.oid, 'execute'), ',') from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'gear' and p.proname = 'admin_add_type'"
# expect: admin_add_type:true:false:true   (still security definer, still not for anon, still for authenticated)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/details-check.mjs <<'EOF'
// Task 15 check: the detail fields on the gear form (spec 2026-11-27, sections 4 to 6), as Pat (imperial), Sam (metric) and Ada (admin).
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const PAT = '9ea70000-0000-4000-8000-000000000002';
const SAM = '9ea70000-0000-4000-8000-000000000003';
const DETAILS = "('purchase_date', 'purchase_price', 'vendor', 'serial_number', 'warranty_until', 'condition', 'manual_url', 'expires_on', 'material', 'length', 'packed_volume')";
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const id = (owner, name) => sql(`select i.id from forge.item i join forge.household_member m on m.household_id = i.household_id where m.profile_id = '${owner}' and i.name = '${name}'`);
// An item's detail values, as "key=value" in key order.
const saved = (itemId) => sql(`select coalesce(string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_date::text), ',' order by tr.key collate "C"), '') from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = ${itemId} and tr.key in ${DETAILS}`);
// The three seeded items this check gives details to (the seed gives them none), and the type it adds; all undone at the end.
const touched = () => [id(PAT, 'Tent, 2P'), id(PAT, 'Trail mix'), id(SAM, 'Kayak paddle')].join(', ');
const cleanUp = () => {
  sql(`delete from forge.item_trait v using forge.trait tr where tr.id = v.trait_id and tr.key in ${DETAILS} and v.item_id in (${touched()})`);
  sql("delete from forge.item where name like 'CHECK %'");
  sql("delete from forge.type_trait tt using forge.type ty where ty.id = tt.type_id and ty.key like 'check_%'");
  sql("delete from forge.type where key like 'check_%'");
};
async function signIn(browser, url, email, secret) {
  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/sign-in`);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(secret);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.getByRole('button', { name: 'Sign out' }).waitFor({ timeout: 10000 });
  return page;
}
async function openItem(page, url, itemId, name) {
  await page.goto(`${url}/gear/${itemId}`);
  await page.getByRole('heading', { level: 1, name }).waitFor({ timeout: 10000 });
  await page.getByLabel('Name', { exact: true }).waitFor({ timeout: 10000 });
}
const headings = (page) => page.locator('form h3').allTextContents();
const labelsIn = (page, group) => page.getByRole('region', { name: group }).locator('label').allTextContents();
const suffix = (page, label) => page.getByLabel(label, { exact: true }).locator('xpath=following-sibling::span').textContent();
const field = (page, label) => page.getByLabel(label, { exact: true });
async function save(page) {
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  await page.waitForURL((u) => u.pathname === '/gear', { timeout: 10000 }).catch(() => {});
}
const PURCHASE = ['Purchase date', 'Purchase price', 'Bought from', 'Serial number', 'Warranty until', 'Condition', 'Manual or product page'];
cleanUp();
ok('the three items start with no details', [id(PAT, 'Tent, 2P'), id(PAT, 'Trail mix'), id(SAM, 'Kayak paddle')].every((i) => saved(i) === ''));
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const pat = await signIn(browser, url, 'pat@gearforge.test', 'gearforge-pat');
  const tent = id(PAT, 'Tent, 2P');
  await openItem(pat, url, tent, 'Tent, 2P');
  ok('a tent shows Purchase and condition, then Size and material, and no Expiry', (await headings(pat)).join('|') === 'Purchase and condition|Size and material',
    (await headings(pat)).join('|'));
  ok('the purchase and condition fields are under their heading, in order', (await labelsIn(pat, 'Purchase and condition')).join('|') === PURCHASE.join('|'),
    (await labelsIn(pat, 'Purchase and condition')).join('|'));
  ok('the size fields are under theirs', (await labelsIn(pat, 'Size and material')).join('|') === 'Material|Length|Packed volume',
    (await labelsIn(pat, 'Size and material')).join('|'));
  const standard = await pat.locator('form > div label').allTextContents();
  const every = await pat.locator('form label').allTextContents();
  ok('the standard fields come first, under no heading, then the groups in order',
    standard.join('|') === 'Type|Name|Weight|Brand|Model|Consumable' &&
    every.join('|') === ['Type', 'Name', 'Weight', 'Brand', 'Model', 'Consumable', ...PURCHASE, 'Material', 'Length', 'Packed volume'].join('|'), every.join('|'));
  const options = await field(pat, 'Condition').locator('option').allTextContents();
  ok('Condition is a pick-list: blank, New, Good, Worn, Needs repair', options.join('|') === '—|New|Good|Worn|Needs repair', options.join('|'));
  ok('the units show at the right: USD, in (imperial), L', `${await suffix(pat, 'Purchase price')} ${await suffix(pat, 'Length')} ${await suffix(pat, 'Packed volume')}` === 'USD in L',
    `${await suffix(pat, 'Purchase price')} ${await suffix(pat, 'Length')} ${await suffix(pat, 'Packed volume')}`);

  await field(pat, 'Length').fill('abc');
  ok('a length that is not a number is an error, and Save is off', (await pat.getByText('Enter a number, such as 12.5, or leave it empty.').count()) === 1 &&
    (await pat.getByRole('button', { name: 'Save', exact: true }).isDisabled()));
  await field(pat, 'Type').selectOption({ label: 'Utensil' });
  ok('changing to a type without Length turns Save back on', (await field(pat, 'Length').count()) === 0 &&
    (await pat.getByRole('button', { name: 'Save', exact: true }).isEnabled()));
  await field(pat, 'Type').selectOption({ label: 'Tent' });
  ok('and changing back shows Length empty, with no error, and Save on', (await field(pat, 'Length').inputValue()) === '' &&
    (await pat.getByText('Enter a number, such as 12.5, or leave it empty.').count()) === 0 &&
    (await pat.getByRole('button', { name: 'Save', exact: true }).isEnabled()));
  await field(pat, 'Purchase date').fill('2025-05-01');
  await field(pat, 'Purchase price').fill('549.99');
  await field(pat, 'Bought from').fill('CHECK shop');
  await field(pat, 'Serial number').fill('CHECK-123');
  await field(pat, 'Warranty until').fill('2030-05-01');
  await field(pat, 'Condition').selectOption('Worn');
  await field(pat, 'Manual or product page').fill('https://example.org/manual');
  await field(pat, 'Material').fill('Nylon');
  await field(pat, 'Length').fill('100');
  await field(pat, 'Packed volume').fill('4.5');
  await save(pat);
  ok('the details save, with 100 in stored as 254 cm', saved(tent) ===
    'condition=Worn,length=254,manual_url=https://example.org/manual,material=Nylon,packed_volume=4.5,purchase_date=2025-05-01,purchase_price=549.99,serial_number=CHECK-123,vendor=CHECK shop,warranty_until=2030-05-01',
    saved(tent));
  ok('and the weight, brand and model are as they were', sql(`select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text), ',' order by tr.key collate "C") from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = ${tent} and tr.key in ('weight', 'brand', 'model')`) ===
    'brand=Big Agnes,weight=1640');

  await openItem(pat, url, tent, 'Tent, 2P');
  ok('they show again when the item opens, the length in inches', `${await field(pat, 'Length').inputValue()} ${await field(pat, 'Condition').inputValue()} ${await field(pat, 'Purchase price').inputValue()}` === '100 Worn 549.99',
    `${await field(pat, 'Length').inputValue()} ${await field(pat, 'Condition').inputValue()} ${await field(pat, 'Purchase price').inputValue()}`);
  const link = pat.getByRole('link', { name: 'Open link' });
  ok('a web address shows an Open link that opens in a new tab', (await link.count()) === 1 && (await link.getAttribute('href')) === 'https://example.org/manual' &&
    (await link.getAttribute('target')) === '_blank' && (await link.getAttribute('rel')) === 'noopener noreferrer', String(await link.getAttribute('href')));
  await field(pat, 'Manual or product page').fill('javascript:alert(1)');
  ok('a javascript: link shows no link', (await link.count()) === 0);
  await field(pat, 'Manual or product page').fill('JavaScript:alert(1)');
  ok('nor does one in mixed case', (await link.count()) === 0);
  await field(pat, 'Manual or product page').fill('data:text/html,hello');
  ok('nor a data: address', (await link.count()) === 0);
  await field(pat, 'Manual or product page').fill('example.org/manual');
  ok('nor an address without http or https', (await link.count()) === 0);
  await field(pat, 'Manual or product page').fill('https://example.org/manual');
  await field(pat, 'Condition').selectOption('');
  await field(pat, 'Length').fill('');
  await save(pat);
  ok('clearing Condition and Length removes them', saved(tent) ===
    'manual_url=https://example.org/manual,material=Nylon,packed_volume=4.5,purchase_date=2025-05-01,purchase_price=549.99,serial_number=CHECK-123,vendor=CHECK shop,warranty_until=2030-05-01',
    saved(tent));

  await openItem(pat, url, tent, 'Tent, 2P');
  await field(pat, 'Length').fill('15.3');
  await save(pat);
  const inches = sql(`select v.value_num from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = ${tent} and tr.key = 'length'`);
  await openItem(pat, url, tent, 'Tent, 2P');
  ok('a length that doesn\'t convert exactly is stored to 0.1 cm and shown to 0.1 in', inches === '38.9' && (await field(pat, 'Length').inputValue()) === '15.3',
    `${inches} ${await field(pat, 'Length').inputValue()}`);

  const mix = id(PAT, 'Trail mix');
  await openItem(pat, url, mix, 'Trail mix');
  ok('food shows Purchase and condition, then Expiry, and no Size', (await headings(pat)).join('|') === 'Purchase and condition|Expiry', (await headings(pat)).join('|'));
  await field(pat, 'Expires on').fill('2027-01-31');
  await save(pat);
  ok('an expiry date saves', saved(mix) === 'expires_on=2027-01-31', saved(mix));
  await openItem(pat, url, id(PAT, 'Spork'), 'Spork');
  ok('a utensil shows only Purchase and condition', (await headings(pat)).join('|') === 'Purchase and condition', (await headings(pat)).join('|'));

  const sam = await signIn(browser, url, 'sam@gearforge.test', 'gearforge-sam');
  const paddle = id(SAM, 'Kayak paddle');
  await openItem(sam, url, paddle, 'Kayak paddle');
  ok('for a metric person, length is in cm', (await suffix(sam, 'Length')) === 'cm', await suffix(sam, 'Length'));
  await field(sam, 'Length').fill('230.55');
  await save(sam);
  await openItem(sam, url, paddle, 'Kayak paddle');
  ok('and saves to 0.1 cm', saved(paddle) === 'length=230.6' && (await field(sam, 'Length').inputValue()) === '230.6',
    `${saved(paddle)} ${await field(sam, 'Length').inputValue()}`);
  await openItem(pat, url, paddle, 'Item not found').catch(() => {});
  ok('Pat cannot open Sam\'s paddle to see its details', (await pat.getByRole('heading', { level: 1, name: 'Item not found' }).count()) === 1);

  const ada = await signIn(browser, url, 'admin@gearforge.test', 'gearforge-admin');
  await ada.goto(`${url}/admin/types`);
  await ada.getByLabel('New type').waitFor({ timeout: 10000 });
  ok('the types page says a new type gets the purchase and condition fields',
    (await ada.getByText('It gets the standard fields (weight, brand, model and consumable) and the purchase and condition fields.', { exact: false }).count()) === 1);
  await ada.getByLabel('New type').fill('Check canoe cart');
  await ada.getByRole('button', { name: 'Add type' }).click();
  await ada.getByText('Added, with the key check_canoe_cart.').waitFor({ timeout: 10000 }).catch(() => {});
  await ada.goto(`${url}/gear/new`);
  await ada.getByLabel('Type').waitFor({ timeout: 10000 });
  await ada.getByLabel('Type').selectOption({ label: 'Check canoe cart' });
  ok('a type an admin adds shows the purchase and condition fields, and no other group', (await headings(ada)).join('|') === 'Purchase and condition' &&
    (await labelsIn(ada, 'Purchase and condition')).join('|') === PURCHASE.join('|'), (await headings(ada)).join('|'));
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
  cleanUp();
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 400 node /tmp/gf-checks/details-check.mjs; echo "details check exit $?"
# expect: 28 PASS lines and no FAIL line, then "details check exit 0"
mkdir -p /tmp/gf-checks && for n in gear-check paging-check sort-check; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > "/tmp/gf-checks/$n.mjs"; done; for n in gear-check paging-check sort-check; do timeout 300 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; done
# expect: three lines: "gear-check exit 0 12 0", "paging-check exit 0 16 0", "sort-check exit 0 20 0"   (exit code, PASS count, FAIL count: v1's My gear check, v1.1's paging check and v1.2's sort check still pass with the new fields on the form)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from forge.item where name like 'CHECK %') || ',' || (select count(*) from forge.type where key like 'check_%') || ',' || (select count(*) from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where tr.key in ('purchase_date', 'purchase_price', 'vendor', 'serial_number', 'warranty_until', 'condition', 'manual_url', 'expires_on', 'material', 'length', 'packed_volume'))"
# expect: 0,0,0   (no item or type a check added is left, and no item has details: the seed gives none and the details check removes its own)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/seed.sql supabase/config.toml src/lib/database.types.ts src/lib/items.ts src/components/ui/WeightInput.tsx src/lib/weight.ts && echo SEED TYPES AND WEIGHT UNCHANGED
# expect: SEED TYPES AND WEIGHT UNCHANGED   (no seed change, no schema change for the types, and weight works as before)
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
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e supabase/migrations/20261127000100_add_gear_details.sql -e supabase/tests/01200_gear_vocabulary.test.sql -e supabase/tests/01700_admin_types.test.sql -e supabase/tests/01900_gear_details.test.sql -e src/lib/measure.ts -e src/components/ui/MeasureInput.tsx -e docs/superpowers/Design.md -e src/lib/vocabulary.ts -e src/pages/gear/ItemFormPage.tsx -e src/pages/admin/AdminTypesPage.tsx; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [x] **Step 4: Commit Task 15**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add supabase/migrations/20261127000100_add_gear_details.sql supabase/tests/01200_gear_vocabulary.test.sql supabase/tests/01700_admin_types.test.sql supabase/tests/01900_gear_details.test.sql src docs/superpowers/Design.md ralphloop/task.md
git commit -m "Task 15: Purchase, condition, expiry and size details on gear"
```

**QC (for Shawn, in the browser):**
- As Pat, open Tent, 2P: after Weight, Brand, Model and Consumable come **Purchase and condition** (seven fields) and **Size and material** (Material, Length in `in`, Packed volume in `L`); there's no Expiry. Condition is a pick-list: New, Good, Worn, Needs repair.
- Type a length of 100 and a manual link starting `https`; save, reopen: the length still reads 100, and "Open link" opens the page in a new tab. Change the link to `javascript:alert(1)`: the link goes away.
- Open Trail mix: Expiry is there, Size isn't. Open Spork: only Purchase and condition. As Sam, the Kayak paddle's length is in `cm`.
- As the admin, add a gear type: its form shows Purchase and condition, and no other group.

---

## Self-Review Notes (v1.3)

*(Architect's draft, 2026-11-27. Tasks 1 to 14 and their notes are unchanged; Task 15 comes after the v1.2 notes, so its section (which ratify reads) holds only its own notes. The only other edits are the title, the v1.3 lines in the header (the iteration paragraph, the spec and the goal), Global Constraints 4 and 7 (v1.3 sentences) and Review Focus 23.)*

**How the code was checked.** Every file in Task 15 was written in a scratch copy of the repository at `main` (`214497f`, the v1.2 app), and this section was generated from those files, so each block is the tested file byte for byte.
- **A throwaway Supabase stack** on the loop server: its own `project_id`, ports 55531 to 55538, and GearForge's, Campsites' and the other stacks untouched. `supabase start` applied every migration and the seed.
- **Database:** `supabase test db` passes **568** tests (552 on `main`, plus `01900`'s 16; `01200` and `01700` keep 6 and 17). Running the migration a second time changes nothing (395 type links before and after). `supabase gen types` gives a `database.types.ts` identical to `main`'s.
- **The app:** `ralphloop/app-check.sh` passes in `gearforge-claude-worker:latest` against that stack: lint, typecheck, `vite build` and the console check ("56 page loads, no console errors", the same crawl as v1.2: the new link only appears once a manual link is saved, and the seed saves none).
- **Step 1 on its own:** the app builds and the console check passes with the new traits shown as plain fields (the existing `TraitField` falls through to a text, number or date input; an option trait shows as text until Step 2), and saving drops empty ones.
- **Checks:** the details check passes all **28** cases; v1's gear check (12), v1.1's paging check (16) and v1.2's sort check (20) still pass on the Task 15 app.

**Break-tests, database** (each change made in the migration, `supabase db reset` and `supabase test db` rerun and seen to fail, the change undone): no expiry links, 3 of `01900`'s 16; size and material on a utensil too, 3; condition as a text trait, 3; `admin_add_type` still linking only the standard four, every test in `01700` (its count check raises) and 1 in `01900`; the purchase group marked required, 1.

**Break-tests, details check** (each change built, the check rerun and seen to fail, the change undone). Round 0, out of 23 cases: any link protocol allowed (`javascript:` too), 1; length never converted to inches, 2; Condition drawn as a text field, the check stops at its pick-list case (2 FAIL, the rest not reached); no `rel` on the link, 1; the group headings not headings (`<p>` for `<h3>`), 4. Round 1, out of 28: the F1 fix undone (Save counting every invalid mark, and type changes keeping them), 2; lengths not rounded to 0.1 cm, 2; a `javascript:` blocklist in place of the http/https rule, 2.

**Round 1 fixes** (plan-adversary round 1, 0 High, 2 Med, 2 Low: `docs/superpowers/specs/2026-11-27-gearforge-v1.3-plan-adversary-r1.md`).
- **F1 (Med):** an invalid Length, then a type without Length, left Save disabled with no error shown, and switching back showed Length empty but Save still off. Now Save counts only the chosen type's fields, and changing type drops the marks of fields it no longer shows. Two new cases cover it.
- **F2 (Med):** three rules the check couldn't fail for: the standard fields' place (now the exact order of every label on the tent form), rounding (now 15.3 in → 38.9 cm → 15.3 in, and 230.55 cm → 230.6), and other link schemes (now `JavaScript:` and `data:` too).
- **F3 (Low, D54):** vocabulary is shared by every ForgeDB app on a project; accepted for now, to settle before the hosted beta.
- **F4 (Low):** D48's follow-up now says a later admin check needs a new file name, here and in the decisions file.

**Spec coverage (sections 4 to 6 → the checks).**
- The eleven traits, their data types and units, the condition options in order: `01900` 1 and 2.
- Purchase and condition on every type, at 10 to 16, none required: `01900` 3; Expiry on exactly five types: 4 and 5; Size and material on exactly nine: 6 and 7; whole lists for utensil, food and tent: 8 to 10.
- Changing type with an invalid field: details check cases 9 and 10 (F1). Saving each data type, an option round trip, a non-option refused with nothing lost, a trait the type doesn't offer refused, options readable by a signed-in person: `01900` 11 to 15.
- A type an admin adds gets 11 fields, not Expiry or Size: `01700` 3 and `01900` 16, and in the browser.
- The form: headings and their order per type (tent, food, utensil, the admin's new type), labels under each heading, standard fields first with no heading, the pick-list, units (USD, in, L; cm for metric), an invalid length, the save and reopen round trip in inches, clearing a value, the link for `https` only with `target` and `rel`, nothing shown for `javascript:` or an address without a scheme: the details check.
- Weight, brand and model unchanged by a save with details: details check case 10, `SEED TYPES AND WEIGHT UNCHANGED`, and the three rerun checks.

**Why `01200` and `01700` are replaced (D46).** Both asserted that a type offers exactly the four standard fields. With this spec both fail by design, so each gets a new full version that changes only that one assertion: `01200` test 4 now looks only at sort orders 1 to 4 (the standard four, still in order and not required), and `01700` test 3 expects the eleven fields. Their plan counts don't change, `01900` checks everything else, and the Verify shows exactly those two files modified and four lines removed.

**Task boundaries.** One task: the migration, its tests and the form change together, and Step 1 leaves a working app. A ratify proof run isn't needed: no grant, policy or definer check changes (the replaced function keeps its two checks first, its `security definer` and its grants, which `01000` tests 9 and 16 to 18 still judge, and the Verify reads its privileges).

**Order check.** Step 1's migration comes before the tests that need it, in the same step (the gate runs after the step). `measure.ts` and `MeasureInput` come in Step 2 with their `Design.md` entry and their only caller.

---

## Task 16: Storage locations

Gear gets a place it's kept (spec 2026-11-28): Garage, then Shelf 2 inside it, then Blue bin. A location is a ForgeDB collection of a new type `location`, and an item's location is its one `item_collection` link to one, so there's no ForgeDB change. A **Locations** page (`/locations`, in the nav) shows every location nested, each with the gear in it, and adds, renames, moves and deletes them. The gear form gets a **Location** picker right after Name, and My gear a **Location** column with the item's path. Writes go through two new `security invoker` functions: `gear.save_location`, and `gear.save_item_with_location`, which the gear form now saves with.

**Files:** Create `supabase/migrations/20261128000100_create_locations.sql`, `supabase/tests/02000_locations.test.sql`, `src/lib/locations.ts` and `src/pages/locations/LocationsPage.tsx`. Replace `src/lib/vocabulary.ts`, `src/lib/items.ts`, `src/App.tsx`, `src/components/ui/Nav.tsx`, `src/pages/gear/ItemFormPage.tsx`, `src/pages/gear/GearListPage.tsx`, `docs/superpowers/Design.md` (the Nav's links, the location tree) and `CONTEXT.md` (location).

**Interfaces:** Consumes: ForgeDB's collections (nesting by `parent_collection_id`, its same-household and cycle triggers, `23514`, and its reparent trigger on delete), `forge.item_collection`, and the collection policies (members add and edit, admins and owners delete); `gear.save_item`, `gear.is_caller_suspended()`, `gear.is_caller_set_up()` (Tasks 4 and 9); `loadVocabulary()`, `loadItems()`, `GearItem`, `ItemDraft`, `countItemEntries` (Tasks 4 and 5); `errorCode`, `errorMessage`; the UI components (Tasks 2 and 5) and the Task 15 form. Produces: collection type `location`; `gear.save_location(p_name text, p_parent_id int default null, p_location_id int default null) returns int`; `gear.save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id int, p_item_id int default null) returns int`; `Vocabulary.locationTypeId`; `ItemDraft.locationId: number | null`; `Location`, `Locations`, `PATH_SEPARATOR`, `loadLocations`, `locationOptions`, `locationAndInside`, `itemLocationPath`, `addLocation`, `saveLocation`, `deleteLocation` (locations.ts); `LocationsPage` at `/locations`.

- [ ] **Step 1: Write the location type, `gear.save_location`, `gear.save_item_with_location` and their tests**

The migration adds one vocabulary row and two new functions; it changes no table, grant or policy. Both functions are `security invoker` and start with the suspended and set-up refusals, like `gear.save_item`, so `01000`'s rules (only the named functions may be `security definer`; nothing for PUBLIC or `anon`) judge them as they stand. Nothing calls them until Step 2, so the app builds and behaves as before after this step (the gate also writes their types into `database.types.ts`, which Step 2 then uses).

Create `supabase/migrations/20261128000100_create_locations.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.4 (spec 2026-11-28): storage locations. A location is a collection of
-- type 'location' (Garage, then Shelf 2 inside it, then Blue bin): ForgeDB's
-- collections already nest, refuse cycles and keep one household, and move
-- their children up when deleted. An item's location is one item_collection
-- row from the item to a location, the same link kits and trips use. No
-- ForgeDB change: the type is vocabulary data, and the two functions below
-- are GearForge's.
--
-- Both functions are security invoker, like gear.save_item, so ForgeDB's row
-- level security decides what the caller may see and change, and they start
-- with the same two refusals (42501): a suspended caller, and one who never
-- finished setup.

insert into forge.collection_type (key, name) values
  ('location', 'Location')
on conflict (key) do nothing;

-- Adds a location (p_location_id null) or renames and moves one, and returns
-- its id. The name is trimmed and has 1 to 60 characters; the parent is null
-- (top level) or a location the caller can see. Refused (22023) for a bad
-- name, a parent that isn't such a location, or a location the caller can't
-- see. A move into itself, or into a location inside it, is refused by
-- ForgeDB's cycle check (23514).
create function gear.save_location(p_name text, p_parent_id int default null, p_location_id int default null)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_name text;
  v_type_id int;
  v_id int := p_location_id;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a location name has 1 to 60 characters' using errcode = '22023';
  end if;
  select t.id into v_type_id from forge.collection_type t where t.key = 'location';
  if p_parent_id is not null and not exists (
       select 1 from forge.collection c where c.id = p_parent_id and c.collection_type_id = v_type_id) then
    raise exception 'there is no location % to put it in', p_parent_id using errcode = '22023';
  end if;
  if v_id is null then
    insert into forge.collection (collection_type_id, parent_collection_id, name)
    values (v_type_id, p_parent_id, v_name)
    returning id into v_id;
  else
    -- Row level security hides other households' collections, so for them
    -- this updates nothing.
    update forge.collection c set name = v_name, parent_collection_id = p_parent_id
    where c.id = v_id and c.collection_type_id = v_type_id;
    if not found then
      raise exception 'there is no location % to save', v_id using errcode = '22023';
    end if;
  end if;
  return v_id;
end;
$$;
revoke execute on function gear.save_location(text, int, int) from public, anon;
grant execute on function gear.save_location(text, int, int) to authenticated;

-- Saves an item exactly as gear.save_item does (its checks, its refusals,
-- its one transaction), then gives it at most one location: it removes the
-- item's links to locations and adds one to p_location_id (none when null).
-- p_location_id must be a location the caller can see (22023 otherwise, and
-- nothing of the save is kept). Returns the item's id.
create function gear.save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id int,
                                             p_item_id int default null)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int;
  v_type_id int;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  select t.id into v_type_id from forge.collection_type t where t.key = 'location';
  if p_location_id is not null and not exists (
       select 1 from forge.collection c where c.id = p_location_id and c.collection_type_id = v_type_id) then
    raise exception 'there is no location %', p_location_id using errcode = '22023';
  end if;
  -- Saving an existing item updates its row first, which locks it until
  -- commit, so two saves of one item can't both leave a location behind.
  v_item_id := gear.save_item(p_name, p_type_key, p_values, p_item_id);
  delete from forge.item_collection ic
  using forge.collection c
  where ic.item_id = v_item_id and c.id = ic.collection_id and c.collection_type_id = v_type_id;
  if p_location_id is not null then
    insert into forge.item_collection (item_id, collection_id) values (v_item_id, p_location_id);
  end if;
  return v_item_id;
end;
$$;
revoke execute on function gear.save_item_with_location(text, text, jsonb, int, int) from public, anon;
grant execute on function gear.save_item_with_location(text, text, jsonb, int, int) to authenticated;
~~~

Create `supabase/tests/02000_locations.test.sql` with exactly this content (overwrite it if a previous call left a partial copy).

~~~sql
-- v1.4 (spec 2026-11-28, sections 4 and 5): storage locations. Pat builds
-- Garage > Shelf 2 > Blue bin and keeps gear in them; Sam is in another
-- household; Lee never finished setup; Sue is suspended.
begin;
select plan(35);

select is((select name from forge.collection_type where key = 'location'), 'Location', 'the location collection type exists');

select tests.create_user('loc-pat@example.test') as pat \gset
select tests.create_user('loc-sam@example.test') as sam \gset
select tests.create_user('loc-lee@example.test') as lee \gset
select tests.create_user('loc-sue@example.test') as sue \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'sue'::uuid);
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;

-- Pat's locations.
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_location('  TEST Garage ') as garage \gset
select gear.save_location('TEST Shelf 2', :garage) as shelf \gset
select gear.save_location('TEST Blue bin', :shelf) as bin \gset
select gear.save_location('TEST Attic') as attic \gset
select tests.clear_authentication();

select is((select name || ':' || coalesce(parent_collection_id::text, 'top') from forge.collection where id = :garage),
  'TEST Garage:top', 'a location is added at the top level, its name trimmed');
select is((select parent_collection_id from forge.collection where id = :bin), :shelf, 'and inside another location');
select is((select t.key from forge.collection c join forge.collection_type t on t.id = c.collection_type_id where c.id = :bin),
  'location', 'as a collection of type location');
select is((select household_id from forge.collection where id = :bin),
  (select default_household_id from forge.profile_setting where profile_id = :'pat'::uuid), 'in Pat''s household');

select tests.authenticate_as(:'pat'::uuid);
select is(gear.save_location('TEST Blue tub', :shelf, :bin), :bin, 'a rename returns the same id');
select is((select name from forge.collection where id = :bin), 'TEST Blue tub', 'and changes the name');
select lives_ok(format($$select gear.save_location('TEST Shelf 2', %s, %s)$$, :attic, :shelf), 'a move puts it inside another location');
select is((select parent_collection_id from forge.collection where id = :shelf), :attic, 'with its new parent');
select is((select parent_collection_id from forge.collection where id = :bin), :shelf, 'and what is inside it moves with it');
select lives_ok(format($$select gear.save_location('TEST Shelf 2', null, %s)$$, :shelf), 'a move to the top level');
select is((select parent_collection_id from forge.collection where id = :shelf), null, 'clears the parent');
select throws_ok(format($$select gear.save_location('TEST Shelf 2', %s, %s)$$, :bin, :shelf), '23514', null,
  'a location cannot go inside a location inside it');
select throws_ok(format($$select gear.save_location('TEST Shelf 2', %s, %s)$$, :shelf, :shelf), '23514', null,
  'or inside itself');
select throws_ok($$select gear.save_location('   ')$$, '22023', null, 'a blank name is refused');
select throws_ok(format($$select gear.save_location(%L)$$, repeat('x', 61)), '22023', null, 'and one over 60 characters');
select throws_ok(format($$select gear.save_location('TEST In a kit', %s)$$, :garage + 100000), '22023', null,
  'a parent that is no location is refused');
select tests.clear_authentication();

-- Gear in a location.
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item_with_location('TEST Rain jacket', 'rain_gear', '{"weight": 310}', :bin) as jacket \gset
select tests.clear_authentication();
select is(
  (select string_agg(c.name, ',') from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where ic.item_id = :jacket),
  'TEST Blue tub', 'saving gear with a location puts it there');
select is((select string_agg(tr.key || '=' || v.value_num, ',') from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = :jacket),
  'weight=310', 'and saves it exactly as gear.save_item does');

select tests.authenticate_as(:'pat'::uuid);
select is(gear.save_item_with_location('TEST Rain jacket', 'rain_gear', '{"weight": 310}', :garage, :jacket), :jacket,
  'saving it again with another location');
select tests.clear_authentication();
select is(
  (select string_agg(c.name, ',') from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where ic.item_id = :jacket),
  'TEST Garage', 'moves it: it is never in two locations');

-- Kits and trips are left alone: put the jacket in a kit, then save it with no location.
insert into forge.collection (household_id, collection_type_id, name)
select (select default_household_id from forge.profile_setting where profile_id = :'pat'::uuid), t.id, 'TEST Day kit'
from forge.collection_type t where t.key = 'kit'
returning id as kit \gset
insert into forge.item_collection (item_id, collection_id) values (:jacket, :kit);
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item_with_location('TEST Rain jacket', 'rain_gear', '{"weight": 310}', null, :jacket);
select tests.clear_authentication();
select is(
  (select string_agg(c.name, ',') from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where ic.item_id = :jacket),
  'TEST Day kit', 'no location clears it, and its kit stays');

select tests.authenticate_as(:'pat'::uuid);
select throws_ok(format($$select gear.save_item_with_location('TEST Renamed', 'rain_gear', '{}', %s, %s)$$, :kit, :jacket), '22023', null,
  'a kit is not a location');
select throws_ok(format($$select gear.save_item_with_location('TEST Renamed', 'rain_gear', '{"color": 1}', %s, %s)$$, :garage, :jacket), '22023', null,
  'gear.save_item''s own refusals still apply');
select tests.clear_authentication();
select is((select name from forge.item where id = :jacket), 'TEST Rain jacket', 'and a refused save keeps nothing');

-- Sam's household sees none of it and can use none of it.
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select is((select count(*) from forge.collection c join forge.collection_type t on t.id = c.collection_type_id where t.key = 'location'),
  0::bigint, 'another household sees none of Pat''s locations');
select throws_ok(format($$select gear.save_location('TEST Sneaky', %s)$$, :garage), '22023', null,
  'cannot put a location inside one of Pat''s');
select throws_ok(format($$select gear.save_location('TEST Sneaky', null, %s)$$, :garage), '22023', null,
  'cannot rename one of Pat''s');
select throws_ok(format($$select gear.save_item_with_location('TEST Sneaky', 'tent', '{}', %s)$$, :garage), '22023', null,
  'cannot keep gear in one of Pat''s');
select tests.clear_authentication();
select is((select name from forge.collection where id = :garage), 'TEST Garage', 'and Pat''s location is unchanged');

-- The usual refusals.
select tests.authenticate_as(:'sue'::uuid);
select forge.ensure_profile();
select throws_ok($$select gear.save_location('TEST Shed')$$, '42501', null, 'a suspended person cannot add a location');
select throws_ok($$select gear.save_item_with_location('TEST Shed', 'tent', '{}', null)$$, '42501', null, 'or save gear');
select tests.clear_authentication();
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select throws_ok($$select gear.save_location('TEST Shed')$$, '42501', null, 'someone never set up cannot add a location');
select tests.clear_authentication();

-- Deleting a location: its gear keeps no location, and what is inside it moves up.
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item_with_location('TEST Headlamp', 'headlamp', '{}', :shelf) as lamp \gset
select gear.save_location('TEST Shelf 2', :garage, :shelf);
delete from forge.collection where id = :shelf;
select tests.clear_authentication();
select is((select count(*) from forge.item_collection where item_id = :lamp), 0::bigint,
  'deleting a location leaves its gear with no location');
select is((select parent_collection_id from forge.collection where id = :bin), :garage, 'and moves the location inside it up a level');

select * from finish();
rollback;
~~~

- [ ] **Step 2: Write the Locations page, the Location picker on the gear form, the Location column on My gear, and their Design.md and CONTEXT.md entries**

`locations.ts` loads the person's locations (one query, with their gear links), builds the tree in name order and each one's path, and writes through `gear.save_location` or a plain delete. `items.ts` saves through `gear.save_item_with_location` and counts only kits and trips for the delete warning. The Locations page, its route and its nav link, the gear form's picker and My gear's column use them. `Design.md` (Nav's links, the location tree) and `CONTEXT.md` (location) change in this same step (style-task.md).

Create `src/lib/vocabulary.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// GearForge's vocabulary (a migration, not user data): gear types, the traits
// each one offers (with an option trait's options, in order), the two list
// kinds, and the location collection type (spec 2026-11-28). It doesn't
// change while the app runs, so it is loaded once.
export type TraitDef = { id: number; key: string; label: string; dataType: string; unit: string | null; options: string[] };
export type TypeDef = { id: number; key: string; name: string; traits: TraitDef[] };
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

Create `src/lib/locations.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary } from './vocabulary.ts';

// Storage locations (spec 2026-11-28): Garage, then Shelf 2 inside it, then
// Blue bin. A location is a collection of the location type; an item's
// location is its one link to a location. Writes go through
// gear.save_location (add, rename, move); a delete is a plain delete, after
// which ForgeDB moves the locations inside it up a level and its gear keeps
// no location.
export type Location = {
  id: number;
  name: string;
  parentId: number | null;
  path: string; // "Garage › Shelf 2 › Blue bin"
  depth: number; // 0 at the top level
  itemIds: number[];
};

export type Locations = {
  // Every location in tree order: each one, then the locations inside it, by name.
  list: Location[];
  byId: Map<number, Location>;
  // Each item's location (the lowest id, if a crafted call ever gave it two).
  ofItem: Map<number, number>;
};

export const PATH_SEPARATOR = ' › ';

const byName = (a: { name: string }, b: { name: string }) => a.name.localeCompare(b.name, 'en', { sensitivity: 'base' });

export async function loadLocations(): Promise<Locations> {
  const vocabulary = await loadVocabulary();
  const { data, error } = await supabase
    .schema('forge')
    .from('collection')
    .select('id, name, parent_collection_id, item_collection(item_id)')
    .eq('collection_type_id', vocabulary.locationTypeId)
    .order('id');
  failOn(error);
  const rows = data ?? [];
  const ids = new Set(rows.map((r) => r.id));
  const children = new Map<number | null, typeof rows>();
  for (const r of rows) {
    // A parent that isn't a visible location reads as the top level.
    const parent = r.parent_collection_id !== null && ids.has(r.parent_collection_id) ? r.parent_collection_id : null;
    children.set(parent, [...(children.get(parent) ?? []), r]);
  }
  const list: Location[] = [];
  const seen = new Set<number>();
  function walk(parentId: number | null, prefix: string, depth: number) {
    for (const r of [...(children.get(parentId) ?? [])].sort(byName)) {
      if (seen.has(r.id)) continue;
      seen.add(r.id);
      const path = prefix === '' ? r.name : `${prefix}${PATH_SEPARATOR}${r.name}`;
      list.push({ id: r.id, name: r.name, parentId, path, depth, itemIds: r.item_collection.map((ic) => ic.item_id) });
      walk(r.id, path, depth + 1);
    }
  }
  walk(null, '', 0);
  const ofItem = new Map<number, number>();
  for (const l of [...list].sort((a, b) => a.id - b.id)) {
    for (const itemId of l.itemIds) if (!ofItem.has(itemId)) ofItem.set(itemId, l.id);
  }
  return { list, byId: new Map(list.map((l) => [l.id, l])), ofItem };
}

// Every location by path, for a picker.
export function locationOptions(locations: Locations): { value: string; label: string }[] {
  return [...locations.list]
    .sort((a, b) => a.path.localeCompare(b.path, 'en', { sensitivity: 'base' }))
    .map((l) => ({ value: String(l.id), label: l.path }));
}

// The location and every location inside it (a location can't move into these).
export function locationAndInside(locations: Locations, id: number): Set<number> {
  const out = new Set<number>([id]);
  for (const l of locations.list) if (l.parentId !== null && out.has(l.parentId)) out.add(l.id);
  return out;
}

export function itemLocationPath(locations: Locations, itemId: number): string | null {
  const id = locations.ofItem.get(itemId);
  return id === undefined ? null : (locations.byId.get(id)?.path ?? null);
}

export async function addLocation(name: string, parentId: number | null): Promise<number> {
  const { data, error } = await supabase
    .schema('gear')
    .rpc('save_location', { p_name: name.trim(), p_parent_id: parentId ?? undefined });
  failOn(error);
  return data!;
}

// A rename or a move: gear.save_location takes the name and the parent together.
// No parent (top level) is sent as no argument, which the function reads as null.
export async function saveLocation(location: Location, name: string, parentId: number | null): Promise<void> {
  const { error } = await supabase
    .schema('gear')
    .rpc('save_location', { p_name: name.trim(), p_parent_id: parentId ?? undefined, p_location_id: location.id });
  failOn(error);
}

export async function deleteLocation(id: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection').delete().eq('id', id);
  failOn(error);
}
~~~

Create `src/lib/items.ts` with exactly this content (overwrite it if a previous call left a partial copy).

~~~ts
import { failOn } from './errors.ts';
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
};

// What the add and edit form saves: the name, the type, a value for each of
// the type's traits (null or '' means none), and its location (null: none).
export type ItemDraft = {
  name: string;
  type: TypeDef;
  values: Record<string, TraitValue | null>;
  locationId: number | null;
};

const ITEM_COLUMNS =
  'id, name, is_active, item_type(is_primary, type(id, key, name)), item_trait(value_text, value_num, value_bool, value_date, trait(key))';

type ItemRow = {
  id: number;
  name: string;
  is_active: boolean;
  item_type: { is_primary: boolean; type: { id: number; key: string; name: string } | null }[];
  item_trait: {
    value_text: string | null;
    value_num: number | null;
    value_bool: boolean | null;
    value_date: string | null;
    trait: { key: string } | null;
  }[];
};

function toGearItem(row: ItemRow): GearItem {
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
  };
}

export function itemWeight(item: GearItem): number | null {
  return typeof item.values.weight === 'number' ? item.values.weight : null;
}

export function itemText(item: GearItem, key: string): string {
  const value = item.values[key];
  return typeof value === 'string' ? value : '';
}

export function isConsumable(item: GearItem): boolean {
  return item.values.consumable === true;
}

// Every item of the person's household, by name, then by id, so two items
// with the same name always come in the same order (paging relies on it).
export async function loadItems(): Promise<GearItem[]> {
  const { data, error } = await supabase.schema('forge').from('item').select(ITEM_COLUMNS).order('name').order('id');
  failOn(error);
  return ((data ?? []) as ItemRow[]).map(toGearItem);
}

export async function loadItem(id: number): Promise<GearItem | null> {
  const { data, error } = await supabase.schema('forge').from('item').select(ITEM_COLUMNS).eq('id', id).maybeSingle();
  failOn(error);
  return data ? toGearItem(data as ItemRow) : null;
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

Create `src/pages/locations/LocationsPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useState } from 'react';
import { Link } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import Card from '../../components/ui/Card.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { errorCode, errorMessage } from '../../lib/errors.ts';
import { loadItems, type GearItem } from '../../lib/items.ts';
import {
  addLocation,
  deleteLocation,
  locationAndInside,
  locationOptions,
  loadLocations,
  saveLocation,
  type Location,
  type Locations,
} from '../../lib/locations.ts';
import { useLoad } from '../../lib/useLoad.ts';

// The Locations page (spec 2026-11-28, section 5): every location, nested,
// each with the gear directly in it; add, rename, move and delete. Gear is
// given a location on its own page.
type Editing = { id: number; mode: 'rename' | 'move' } | null;

function plainError(err: unknown): string {
  return errorCode(err) === '23514' ? 'A location can’t go inside itself or a location inside it.' : errorMessage(err);
}

function itemsLabel(n: number): string {
  return n === 1 ? '1 item' : `${n} items`;
}

export default function LocationsPage() {
  const load = useCallback(async () => {
    const [locations, items] = await Promise.all([loadLocations(), loadItems()]);
    return { locations, items };
  }, []);
  const { state, reload } = useLoad(load);
  const [name, setName] = useState('');
  const [parentId, setParentId] = useState('');
  const [editing, setEditing] = useState<Editing>(null);
  const [draft, setDraft] = useState('');
  const [deleting, setDeleting] = useState<Location | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(plainError(err));
    } finally {
      setBusy(false);
    }
  }

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">Your locations couldn't be loaded: {state.error}</Alert>;
  const { locations, items } = state.data;
  const active = new Map(items.filter((i) => i.isActive).map((i) => [i.id, i]));
  const options = locationOptions(locations);

  return (
    <div className="space-y-4">
      <PageHeader title="Locations" />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void run(async () => {
                await addLocation(name, parentId === '' ? null : Number(parentId));
                setName('');
              });
            }}
          >
            <Input label="Name" required maxLength={60} value={name} onChange={(e) => setName(e.target.value)} />
            <Select
              label="Inside"
              placeholder="Top level"
              options={options}
              value={parentId}
              onChange={(e) => setParentId(e.target.value)}
            />
            <Button type="submit" variant="primary" disabled={busy || name.trim() === ''}>
              Add location
            </Button>
          </form>
        </Card>
      </div>
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {locations.list.length === 0 ? (
        <EmptyState title="No locations yet." description="Add where you keep gear, like Garage, then Shelf 2 inside it." />
      ) : (
        <Tree
          parentId={null}
          locations={locations}
          active={active}
          editing={editing}
          draft={draft}
          busy={busy}
          onDraft={setDraft}
          onEdit={(location, mode) => {
            setEditing({ id: location.id, mode });
            setDraft(mode === 'rename' ? location.name : location.parentId === null ? '' : String(location.parentId));
          }}
          onCancel={() => setEditing(null)}
          onSave={(location) =>
            void run(async () => {
              if (editing?.mode === 'rename') await saveLocation(location, draft, location.parentId);
              else await saveLocation(location, location.name, draft === '' ? null : Number(draft));
              setEditing(null);
            })
          }
          onDelete={setDeleting}
        />
      )}
      <ConfirmDialog
        open={deleting !== null}
        title={`Delete ${deleting?.name ?? ''}?`}
        confirmLabel="Delete"
        isDestructive
        busy={busy}
        onCancel={() => setDeleting(null)}
        onConfirm={() =>
          void run(async () => {
            if (deleting) await deleteLocation(deleting.id);
            setDeleting(null);
          })
        }
      >
        {deleting && deleteText(deleting, locations, active)}
      </ConfirmDialog>
    </div>
  );
}

function deleteText(location: Location, locations: Locations, active: Map<number, GearItem>): string {
  const n = location.itemIds.filter((id) => active.has(id)).length;
  const hasInside = locations.list.some((l) => l.parentId === location.id);
  const gear = n === 0 ? 'No gear is in it.' : `The ${itemsLabel(n)} in it will have no location.`;
  return hasInside ? `${gear} The locations inside it move up a level.` : gear;
}

type TreeProps = {
  parentId: number | null;
  locations: Locations;
  active: Map<number, GearItem>;
  editing: Editing;
  draft: string;
  busy: boolean;
  onDraft: (value: string) => void;
  onEdit: (location: Location, mode: 'rename' | 'move') => void;
  onCancel: () => void;
  onSave: (location: Location) => void;
  onDelete: (location: Location) => void;
};

// One level of the tree: its locations by name, each with its gear, then the
// level inside it (Design.md: Location tree).
function Tree(props: TreeProps) {
  const { parentId, locations, active, editing, draft, busy, onDraft, onEdit, onCancel, onSave, onDelete } = props;
  const level = locations.list.filter((l) => l.parentId === parentId);
  if (level.length === 0) return null;
  return (
    <ul className={parentId === null ? 'space-y-2' : 'mt-1 space-y-2 border-l border-gray-200 pl-4'}>
      {level.map((location) => {
        const gear = location.itemIds
          .map((id) => active.get(id))
          .filter((i): i is GearItem => i !== undefined)
          .sort((a, b) => a.name.localeCompare(b.name, 'en', { sensitivity: 'base' }));
        const isEditing = editing?.id === location.id;
        const inside = locationAndInside(locations, location.id);
        return (
          <li key={location.id} aria-label={location.path}>
            <div className="flex flex-wrap items-center gap-2">
              <h3 className="text-sm font-semibold text-gray-900">{location.name}</h3>
              <span className="text-sm text-gray-500 tabular-nums">{itemsLabel(gear.length)}</span>
              {!isEditing && (
                <>
                  <Button variant="ghost" aria-label={`Rename ${location.path}`} disabled={busy} onClick={() => onEdit(location, 'rename')}>
                    Rename
                  </Button>
                  <Button variant="ghost" aria-label={`Move ${location.path}`} disabled={busy} onClick={() => onEdit(location, 'move')}>
                    Move
                  </Button>
                  <Button variant="ghost" aria-label={`Delete ${location.path}`} disabled={busy} onClick={() => onDelete(location)}>
                    Delete
                  </Button>
                </>
              )}
            </div>
            {isEditing && (
              <form
                className="mt-1 flex max-w-md flex-wrap items-end gap-2"
                onSubmit={(e) => {
                  e.preventDefault();
                  onSave(location);
                }}
              >
                <div className="flex-1">
                  {editing.mode === 'rename' ? (
                    <Input label={`New name for ${location.name}`} required maxLength={60} value={draft} onChange={(e) => onDraft(e.target.value)} />
                  ) : (
                    <Select
                      label={`Move ${location.name} into`}
                      placeholder="Top level"
                      options={locationOptions(locations).filter((o) => !inside.has(Number(o.value)))}
                      value={draft}
                      onChange={(e) => onDraft(e.target.value)}
                    />
                  )}
                </div>
                <Button type="submit" variant="primary" disabled={busy || (editing.mode === 'rename' && draft.trim() === '')}>
                  Save
                </Button>
                <Button variant="ghost" onClick={onCancel}>
                  Cancel
                </Button>
              </form>
            )}
            {gear.length > 0 && (
              <ul className="mt-1 space-y-0.5 pl-4">
                {gear.map((item) => (
                  <li key={item.id} className="text-sm text-gray-700">
                    <Link to={`/gear/${item.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                      {item.name}
                    </Link>
                    {item.typeName && <span className="text-gray-500"> · {item.typeName}</span>}
                  </li>
                ))}
              </ul>
            )}
            <Tree {...props} parentId={location.id} />
          </li>
        );
      })}
    </ul>
  );
}
~~~

Create `src/App.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Route, Routes } from 'react-router';
import RequireAdmin from './components/auth/RequireAdmin.tsx';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import AdminInvitesPage from './pages/admin/AdminInvitesPage.tsx';
import AdminPage from './pages/admin/AdminPage.tsx';
import AdminTypesPage from './pages/admin/AdminTypesPage.tsx';
import AdminUsersPage from './pages/admin/AdminUsersPage.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import HomePage from './pages/HomePage.tsx';
import KitDetailPage from './pages/kits/KitDetailPage.tsx';
import KitListPage from './pages/kits/KitListPage.tsx';
import NewKitPage from './pages/kits/NewKitPage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';
import NewTripPage from './pages/trips/NewTripPage.tsx';
import TripDetailPage from './pages/trips/TripDetailPage.tsx';
import TripListPage from './pages/trips/TripListPage.tsx';
import LocationsPage from './pages/locations/LocationsPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route path="/gear" element={<GearListPage />} />
        <Route path="/gear/new" element={<ItemFormPage />} />
        <Route path="/gear/:itemId" element={<ItemFormPage />} />
        <Route path="/kits" element={<KitListPage />} />
        <Route path="/kits/new" element={<NewKitPage />} />
        <Route path="/kits/:kitId" element={<KitDetailPage />} />
        <Route path="/trips" element={<TripListPage />} />
        <Route path="/trips/new" element={<NewTripPage />} />
        <Route path="/trips/:tripId" element={<TripDetailPage />} />
        <Route path="/locations" element={<LocationsPage />} />
        <Route element={<RequireAdmin />}>
          <Route path="/admin" element={<AdminPage />} />
          <Route path="/admin/users" element={<AdminUsersPage />} />
          <Route path="/admin/invites" element={<AdminInvitesPage />} />
          <Route path="/admin/types" element={<AdminTypesPage />} />
        </Route>
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
~~~

Create `src/components/ui/Nav.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { Link, NavLink } from 'react-router';
import Button from './Button.tsx';

const LINKS = [
  { to: '/gear', label: 'Gear' },
  { to: '/kits', label: 'Kits' },
  { to: '/trips', label: 'Trips' },
  { to: '/locations', label: 'Locations' },
  { to: '/profile', label: 'Profile' },
];

function linkClass({ isActive }: { isActive: boolean }): string {
  return isActive ? 'text-sm text-gray-900 font-medium' : 'text-sm text-gray-600 hover:text-gray-900';
}

type NavProps = {
  displayName?: string | null;
  isAdmin?: boolean;
  onSignOut?: () => void;
};

// Rendered once by the signed-in layout for every signed-in page (Design.md:
// Nav). App admins also get an Admin link.
export default function Nav({ displayName, isAdmin = false, onSignOut }: NavProps) {
  const links = isAdmin ? [...LINKS, { to: '/admin', label: 'Admin' }] : LINKS;
  return (
    <nav className="bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4">
      <Link to="/" className="text-sm font-semibold text-gray-900">
        GearForge
      </Link>
      {links.map((l) => (
        <NavLink key={l.to} to={l.to} className={linkClass}>
          {l.label}
        </NavLink>
      ))}
      <div className="ml-auto flex items-center gap-4">
        {displayName && <span className="hidden sm:inline text-sm text-gray-500">{displayName}</span>}
        {onSignOut && (
          <Button variant="ghost" onClick={onSignOut}>
            Sign out
          </Button>
        )}
      </div>
    </nav>
  );
}
~~~

Create `src/pages/gear/ItemFormPage.tsx` with exactly this content (overwrite it if a previous call left a partial copy).

~~~tsx
import { useCallback, useId, useState, type ReactNode } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { useAccount, type WeightUnit } from '../../auth/account.ts';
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
  updateItem,
  type GearItem,
  type TraitValue,
} from '../../lib/items.ts';
import { loadLocations, locationOptions, type Locations } from '../../lib/locations.ts';
import { amountToInput, cmToInput, inputToAmount, inputToCm, lengthInputUnit } from '../../lib/measure.ts';
import { useLoad } from '../../lib/useLoad.ts';
import {
  CONSUMABLE_TYPE_KEYS,
  FIELD_GROUPS,
  loadVocabulary,
  type TraitDef,
  type Vocabulary,
} from '../../lib/vocabulary.ts';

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
    const [vocabulary, locations] = await Promise.all([loadVocabulary(), loadLocations()]);
    const isExisting = id !== null && Number.isInteger(id);
    const [item, items] = isExisting ? await Promise.all([loadItem(id), loadItems()]) : [null, []];
    return { vocabulary, locations, item, items };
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
  onChange: (value: TraitValue | null, isValid?: boolean) => void;
};

// One trait's field, chosen by its data type (spec: the type's fields appear
// once it is chosen).
function TraitField({ trait, value, unit, onChange }: FieldProps) {
  const hint = HINTS[trait.key];
  if (trait.dataType === 'number' && trait.key === 'weight') {
    return (
      <WeightInput
        label={trait.label}
        unit={unit}
        initialGrams={typeof value === 'number' ? value : null}
        help={hint}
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

type ItemFormProps = { vocabulary: Vocabulary; locations: Locations; item: GearItem | null; listPath: string; pager: ReactNode };

function ItemForm({ vocabulary, locations, item, listPath, pager }: ItemFormProps) {
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const [typeId, setTypeId] = useState<number | null>(item?.typeId ?? null);
  const [name, setName] = useState(item?.name ?? '');
  const [values, setValues] = useState<Record<string, TraitValue | null>>(item?.values ?? {});
  // The item's one location (spec 2026-11-28); a new item starts with none.
  const [locationId, setLocationId] = useState<number | null>(item ? (locations.ofItem.get(item.id) ?? null) : null);
  const [invalid, setInvalid] = useState<Set<string>>(new Set());
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [confirming, setConfirming] = useState<number | null>(null);

  const type = vocabulary.types.find((t) => t.id === typeId) ?? null;
  const grouped = new Set(FIELD_GROUPS.flatMap((g) => g.keys));
  const field = (trait: TraitDef) => (
    <TraitField
      key={trait.key}
      trait={trait}
      unit={weightUnit}
      value={values[trait.key] ?? null}
      onChange={(value, isValid) => setValue(trait.key, value, isValid)}
    />
  );
  // Only the chosen type's fields count: a field the type doesn't offer isn't shown, so its mark can't hold Save back.
  const canSave = type !== null && name.trim() !== '' && type.traits.every((t) => !invalid.has(t.key)) && !busy;

  function chooseType(next: string) {
    const nextType = vocabulary.types.find((t) => String(t.id) === next) ?? null;
    setTypeId(nextType?.id ?? null);
    // A field the new type doesn't offer disappears, and so does its invalid mark: shown again later, it starts empty and valid.
    setInvalid((s) => new Set([...s].filter((key) => nextType?.traits.some((t) => t.key === key))));
    // The add form pre-ticks consumable for food, fuel and water.
    if (!item && nextType) setValues((v) => ({ ...v, consumable: CONSUMABLE_TYPE_KEYS.has(nextType.key) }));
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

  function save() {
    if (!type) return;
    void run(async () => {
      const draft = { name, type, values, locationId };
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
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              save();
            }}
          >
            {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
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
import { useCallback, useState } from 'react';
import { Link, useSearchParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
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
  readFilter,
  shownItems,
  type GearFilter,
  type GearSort,
} from '../../lib/gearFilter.ts';
import { isConsumable, itemText, itemWeight, loadItems } from '../../lib/items.ts';
import { itemLocationPath, loadLocations } from '../../lib/locations.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

export default function GearListPage() {
  const { weightUnit } = useAccount();
  // The gear, and the locations for its Location column (spec 2026-11-28).
  const load = useCallback(async () => {
    const [items, locations] = await Promise.all([loadItems(), loadLocations()]);
    return { items, locations };
  }, []);
  const { state } = useLoad(load);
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
  const { typeKey, search, showArchived, sort, desc } = filter;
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

  const items = state.status === 'ready' ? state.data.items : [];
  const locations = state.status === 'ready' ? state.data.locations : null;
  // One chip per type the shown gear uses, by name.
  const byKey = new Map<string, string>();
  for (const i of shownItems(items, filter)) if (i.typeKey && i.typeName) byKey.set(i.typeKey, i.typeName);
  const types = [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  const rows = filterItems(items, filter);
  const itemQuery = filterQuery(filter);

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
        <EmptyState title="No gear yet." description="Add your first item." action={addItem} />
      )}
      {state.status === 'ready' && items.length > 0 && (
        <>
          <div className="flex flex-wrap items-end gap-2">
            <div className="w-full sm:w-64">
              <Input label="Search by name" type="search" value={search} onChange={(e) => setFilter({ search: e.target.value })} />
            </div>
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setFilter({ showArchived: e.target.checked })} />
          </div>
          <div className="flex flex-wrap gap-2">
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
            <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />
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
                {rows.map((item) => (
                  <Tr key={item.id}>
                    <Td>
                      <Link to={`/gear/${item.id}${itemQuery}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {item.name}
                      </Link>
                    </Td>
                    <Td>{item.typeName ?? ''}</Td>
                    <Td>{itemText(item, 'brand')}</Td>
                    <Td>{(locations && itemLocationPath(locations, item.id)) ?? '—'}</Td>
                    <Td numeric>{formatWeight(itemWeight(item), weightUnit)}</Td>
                    <Td>
                      <div className="flex flex-wrap gap-2">
                        {isConsumable(item) && <Badge tone="accent">consumable</Badge>}
                        {itemWeight(item) === null && <Badge tone="warning">no weight</Badge>}
                        {!item.isActive && <Badge tone="neutral">archived</Badge>}
                      </div>
                    </Td>
                  </Tr>
                ))}
              </TBody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}
~~~

Create `docs/superpowers/Design.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge design system (v1 prototyping look)

The visual source of truth for GearForge v1. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: a prototyping look** (Shawn, 2026-11-15). It is dense and text-first, like a well-made spreadsheet. GearForge gets a fresh, real visual design of its own once the framework is built. Until then this file is binding.

Based on MyGear's `Design.MD` (same palette, same four button variants), with three changes:
- **Density:** the whitespace is tightened.
- **Tailwind v4:** the tokens live in CSS.
- **GearForge's own patterns:** lists, kits, trips and weights.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`).

## Principles

- **Dense, not cramped.** Tight rows and small gaps, so a trip with 40 items fits on one laptop screen without scrolling. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Neutral first, colour second.** The UI is mostly gray, white and black. Colour is for the one accent and for semantic states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Boring is correct.** No gradients, no animation for its own sake, no shadows on everything.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, …). The `gray` scale replaces Tailwind's default gray.

```css
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}
```

**Usage**
- **Page background:** `bg-gray-50`. Content surfaces are `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Borders and dividers:** `border-gray-200`.
- **Primary actions and links:** `accent-600`, hover `accent-700`.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

| Role | Classes |
|---|---|
| Page title (h1) | `text-xl font-semibold text-gray-900` |
| Section title (h2) | `text-base font-semibold text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-medium text-gray-700` |
| Table header, badge, small caption | `text-xs` (the only places `text-xs` is used) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

Use Tailwind's default line height.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `3` = 12px, `4` = 16px, `6` = 24px. **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-3 sm:px-4 py-4` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-3` |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-3 py-1.5` |
| Input | `px-2 py-1.5` |
| Table cell | `px-2 py-1` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- `rounded` (4px) for buttons, inputs, cards and panels. `rounded-full` only for badges.
- **No shadows**, except `shadow-lg` on the confirm dialog's panel, so it stands off the page.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-accent-600 text-white hover:bg-accent-700
secondary: bg-white text-gray-700 border border-gray-300 hover:bg-gray-50
danger:    bg-white text-danger-700 border border-danger-500 hover:bg-danger-50
ghost:     text-accent-600 hover:text-accent-700 hover:underline (no padding, border or background)
all but ghost: px-3 py-1.5 rounded text-sm font-medium
all:       disabled:opacity-50 disabled:cursor-not-allowed
           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all").

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

**A link out of GearForge** (only the manual link on the gear form) is a plain `<a href target="_blank" rel="noopener noreferrer">` with the ghost Button classes (`buttonClasses('ghost')`), labelled "Open link". It is shown only for an `http:` or `https:` address; any other value (a `javascript:` link, a bare word) shows no link.

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-medium text-gray-700 mb-1
field:  w-full rounded border border-gray-300 bg-white px-2 py-1.5 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### WeightInput (`WeightInput.tsx`)

A number field with the user's unit shown at its right edge (`g`, or `oz`). The user types in their unit; the component reports **grams** (an integer) to its parent. Same field classes as Input. Empty means "no weight".

### MeasureInput (`MeasureInput.tsx`)

A number field with its unit shown at its right edge, for every number trait except weight: `USD` (purchase price), `L` (packed volume), and `cm` or `in` for length, by the user's unit setting. Same markup and field classes as WeightInput (`pr-12` for the longer units). The parent gives the text to start with and a `parse` function from `src/lib/measure.ts`, which turns what the user typed into the stored number (a length always in **centimetres**, to one decimal) or `'invalid'`, shown as the same error line as WeightInput. Empty means "no value". Weight keeps WeightInput.

### Checkbox (`Checkbox.tsx`)

```
wrapper: inline-flex items-center gap-2 text-sm text-gray-700
box:     h-4 w-4 rounded border-gray-300 accent-accent-600
         focus:outline-none focus:ring-2 focus:ring-accent-500
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page.

### Card (`Card.tsx`)

`bg-white border border-gray-200 rounded p-3`. Use cards only where something must stand apart (a form, a summary). Lists and tables sit straight on a white panel, not in nested cards.

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
table:      w-full text-sm bg-white border border-gray-200 rounded
header row: bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide
cells:      px-2 py-1 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-gray-200, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th`, `SortTh` and `Td`. `Th`, `SortTh` and `Td` take `numeric` to right-align. The table scrolls sideways inside its own `overflow-x-auto` wrapper at phone width; the page never does.

**Sortable headers (`SortTh`, v1.2).** A column that sorts the table has `SortTh` in place of `Th`. Its label is a button in the header's own type (no padding, border or background), with an arrow after it:

```
button: inline-flex items-center gap-1 uppercase tracking-wide hover:text-gray-700
        focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
arrow:  ▲ ascending, ▼ descending, text-gray-700, aria-hidden; invisible when the column isn't sorted (so headers don't shift)
```

The sorted header carries `aria-sort` (`ascending` or `descending`); the others carry none. Clicking a header sorts by that column, ascending; clicking the sorted header reverses it. The sort lives in the address with the page's filter (My gear), so paging follows it. A sort is a button, never a link: it changes this page, it doesn't go to another one.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line at every width over 400px:

```
row:  flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50
      [checkbox, trip only] [name, flex-1, truncate] [quantity] [weight] [badges] [row action]
```

Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns (`w-10` and `w-20`), so the columns line up down the list.

### Location tree (on the Locations page)

Locations nested as lists, one level inside another (v1.4):

```
level:     ul space-y-2; a nested level adds mt-1 border-l border-gray-200 pl-4
location:  li aria-label="<its path>"
  line:    flex flex-wrap items-center gap-2
           [name: h3, Group heading] [count: text-sm text-gray-500 tabular-nums, "3 items"]
           [Rename] [Move] [Delete]: Button ghost, each with aria-label "<action> <path>"
  editing: an inline form (mt-1 flex max-w-md flex-wrap items-end gap-2): a name Input or an
           "into" Select ("Top level" first), then Save (primary) and Cancel (ghost)
  gear:    ul mt-1 space-y-0.5 pl-4; each item a link (the ghost link colours) and its type in text-gray-500
```

A path is the names from the top joined with " › " ("Garage › Shelf 2 › Blue bin"), and every picker lists locations by path. Deleting a location always asks first (Confirm dialog), saying what happens to its gear and to the locations inside it.

### Group header (`GroupHeader.tsx`)

The heading over one kit's rows on a trip, or over "Trip only":

```
flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1
  [name: text-sm font-semibold text-gray-900, flex-1] [ticked count "4/6": text-xs text-gray-500 tabular-nums]
  [Tick all: Button ghost]
```

### Weight summary (`WeightSummary.tsx`)

The totals strip at the top of a kit or trip:

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
  order: Total, Base, Worn, Consumables
  if unweighed_count > 0: text-warning-700 "3 items have no weight"
```

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium`. Tones:
- `neutral` (`bg-gray-100 text-gray-700`) for **worn** and **archived**;
- `accent` (`bg-accent-50 text-accent-700`) for **consumable**;
- `warning` (`bg-warning-50 text-warning-700`) for **no weight**.

On the admin pages (v1.1): `accent` for **admin** and a **pending** invite, `warning` for **suspended** and a **revoked** invite, `neutral` for a **used** invite.

### Figures (`Figures.tsx`)

A strip of labelled counts, laid out exactly like the weight summary: the admin report's totals (v1.1).

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
```

Prop `figures`: a list of `{ label, value }`. Weights never go in it (they are the weight summary's).

### Chip (`Chip.tsx`)

A filter that is switched on or off, such as a type on My gear. A row of chips sits in `flex flex-wrap gap-2`, and one of them ("All") clears the filter.

```
base:     inline-flex items-center rounded-full border px-2 py-0.5 text-sm
          focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
on:       bg-accent-50 border-accent-500 text-accent-700
off:      bg-white border-gray-300 text-gray-700 hover:bg-gray-50
```

It is a button with `aria-pressed`. Never use a chip for navigation (that is a ButtonLink) or for an action.

### Alert (`Alert.tsx`)

```
base:    rounded border p-2 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `text-sm font-medium text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4
panel:   w-full max-w-md rounded bg-white p-4 shadow-lg
title:   text-base font-semibold text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Pager (`Pager.tsx`)

Previous and next through a list, above an item's form (v1.1): "← Previous · 3 of 27 · Next →".

```
flex flex-wrap items-center gap-2 text-sm
  [← Previous: ButtonLink ghost] [· text-gray-500] [3 of 27: text-gray-500 tabular-nums] [·] [Next →: ButtonLink ghost]
```

Previous and Next are links (so the console check can follow them). At either end that one is a disabled ghost Button instead: no wrap-around. The links keep the list's filter in the address, so paging follows the list the person came from.

### Page header (`PageHeader.tsx`)

The top of every signed-in page:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 text-xl font-semibold text-gray-900] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`.

### Nav (`Nav.tsx`)

```
bar:    bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4
title:  text-sm font-semibold text-gray-900 ("GearForge")
links:  text-sm text-gray-600 hover:text-gray-900; active: text-gray-900 font-medium
right:  the display name (text-sm text-gray-500) and Sign out (Button ghost)
```

Links: Gear, Kits, Trips, Locations (v1.4), Profile, and **Admin** after them for app admins only (v1.1; `isAdmin` prop). The authenticated layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own). A detail page also has a "← Back to …" ghost link above its title.

## Layout

- **Every signed-in page:** Nav, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right.
- **Forms and settings:** single column, `max-w-md`.
- **Field groups on a form:** fields that belong together (on the gear form: Purchase and condition, Expiry, Size and material) sit after the main fields in a `<section aria-labelledby>` with a Group heading (h3, Typography) and `space-y-3 pt-1`. A group with no fields shows no heading.
- **Lists (gear, kits, trips):** full container width, a Table or a panel of List rows.
- **Phone width:** everything stacks to one column. A table scrolls inside its wrapper, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`).
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`).
- No shadows other than the dialog's.
- No `text-xs` for anything a person reads as body text.
- No second component that does an existing component's job.
~~~

Create `CONTEXT.md` with exactly this content (overwrite it if a previous call left a partial copy).

~~~markdown
# GearForge

A private, text-first gear list and trip packing planner for long-distance paddlers and backpackers, built on the ForgeDB item model. Each person keeps their own gear, groups it into kits, and plans trips from those kits.

## Gear

**Item**:
One piece of gear a person owns, such as a tent, a stove or a bag of food.
_Avoid_: product, equipment, gear piece

**Type**:
The kind of thing an item is (tent, stove, food). Every item has one main type.
_Avoid_: category, item type

**Trait**:
A named property an item or list entry can carry, such as weight, brand, or worn. Users see traits as an item's fields.
_Avoid_: attribute, field (in code and docs), spec

**Vocabulary**:
The fixed set of types, traits and list kinds GearForge ships with. Users don't edit it in v1.
_Avoid_: taxonomy, categories

**Consumable**:
An item that gets used up on a trip, such as food, fuel or water. It belongs to the item, so it's the same on every list.
_Avoid_: disposable, supplies

**Archived**:
An item or list that is kept but hidden. An archived item or kit drops out of every trip, past trips included.
_Avoid_: deleted, inactive, retired

**Location**:
A place gear is kept: a garage, a shelf, a bin. Locations nest (Garage › Shelf 2 › Blue bin), and each item has at most one. Shown by its path.
_Avoid_: place, storage, bin (as the general word), collection (outside ForgeDB code)

## Lists

**List**:
Either a kit or a trip: a named group of items and kits.
_Avoid_: collection (outside ForgeDB code)

**Kit**:
A reusable group of items and other kits that is packed together, such as a base kit or a cook kit. A kit is linked into trips, never copied, so changing a kit changes every trip that uses it.
_Avoid_: set, bundle, loadout, template

**Trip**:
The packing list for one outing. It links kits and holds trip-only items. A trip never sits inside another list.
_Avoid_: packing list, manifest, outing, plan

**List entry**:
One item's place on one list, with that place's quantity and its worn setting.
_Avoid_: line, link, membership, row

**Quantity**:
How many of an item a list entry stands for, such as 2 fuel canisters. It is always at least 1.
_Avoid_: count, amount

**Worn**:
A list entry for something carried on the body (boots, a rain jacket), so it doesn't count toward base weight. It belongs to the list entry, not the item.
_Avoid_: on-body, wearing

**Trip-only item**:
An item added straight to a trip instead of coming from a kit. If the same item is also in one of the trip's kits, the trip-only entry wins for that trip.
_Avoid_: extra, override, one-off

## Packing

**Ticked**:
An item marked as packed on one particular trip. Ticking on one trip never affects another trip, even one that uses the same kit.
_Avoid_: checked (in the UI), packed, done

**Tick all**:
Ticking every item shown under one kit's heading on a trip, all at once.
_Avoid_: check kit, select all

## Weight

**Total weight**:
Everything on a trip or kit: each entry's weight multiplied by its quantity.
_Avoid_: pack weight, gross weight

**Base weight**:
Total weight minus worn weight and consumable weight. It's the number backpackers compare between setups.
_Avoid_: dry weight, skin-out weight

**Worn weight**:
The weight of the worn entries.

**Consumable weight**:
The weight of consumable items that aren't worn. A worn consumable counts only as worn.

**Unweighed item**:
An item with no weight entered. It's counted on screen so totals are never silently short.
_Avoid_: missing weight

**Weight unit**:
A person's display choice, metric (g, kg) or imperial (oz, lb). Weights are always stored the same way, whatever the setting.
_Avoid_: units system

## People

**Household**:
The owner of items and lists. In v1 each person has exactly one, created on first sign-in, and it's never shown in the app.
_Avoid_: account, family, team, group

**Profile**:
A person's identity shared across Farmer-Forge outdoor apps: display name and the admin flag.
_Avoid_: user record, account
~~~

- [ ] **Step 3: Verify Task 16**

Run each command from the worktree root. Every one must give exactly the expected result; if one doesn't, follow Global Constraints 3. The locations check signs in as Pat and Sam, adds four locations named `CHECK …` to Pat's household, gives two of Pat's seeded items (Rain jacket and Headlamp) a location, and deletes all of it at the end. v1's gear check (Task 5), v1.1's paging check (Task 12) and v1.2's sort check (Task 14), taken again from the plan on `main`, delete what they add. v1.3's details check (Task 15) is **not** rerun: its first case asserts the gear form's exact field list, which now has Location after Name (decisions file, D59); the locations check asserts the new order.

```bash
plan_match() { awk -v t="$1" -v p="$2" 'index($0, "## Task " t ":") == 1 { s = 1; next } s && /^## Task [0-9]+:/ { s = 0 } s && index($0, "Create `" p "` with exactly this content") == 1 { f = 1; buf = ""; next } f && !b && /^~~~/ { b = 1; next } b && /^~~~$/ { b = 0; f = 0; last = buf; next } b { buf = buf $0 "\n" } END { printf "%s", last }' <(git show "$(git merge-base main HEAD):ralphloop/task.md") | cmp -s - <(sed -e '$a\' "$2") && echo "MATCH $2" || echo "DIFFERS $2"; }; for f in supabase/migrations/20261128000100_create_locations.sql supabase/tests/02000_locations.test.sql src/lib/vocabulary.ts src/lib/locations.ts src/lib/items.ts src/pages/locations/LocationsPage.tsx src/App.tsx src/components/ui/Nav.tsx src/pages/gear/ItemFormPage.tsx src/pages/gear/GearListPage.tsx docs/superpowers/Design.md CONTEXT.md; do plan_match 16 "$f"; done | awk '{ n[$1]++ } END { for (k in n) print n[k], k }'
# expect: exactly one line: "12 MATCH"
timeout 600 bash ralphloop/app-check.sh > /tmp/gf-app-check.log 2>&1; echo "app check exit $?"; tail -n 1 /tmp/gf-app-check.log
# expect: "app check exit 0", then a line starting "CONSOLE CHECK PASSED:"   (it also builds dist/, which the browser checks below serve)
grep -E '^  (admin|pat|sam)@gearforge\.test: ' /tmp/gf-app-check.log | grep -c ' /locations '
# expect: 3   (every dev user's crawl reaches the Locations page through the nav)
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/*.test.sql 2>&1 | tail -n 1
# expect: Result: PASS
timeout 300 pg_prove -d "$DATABASE_URL" supabase/tests/02000_locations.test.sql 2>&1 | grep -oE '^Files=[0-9]+, Tests=[0-9]+'
# expect: Files=1, Tests=35
git diff --name-status "$(git merge-base main HEAD)" -- supabase/migrations/ supabase/tests/ | grep -v '^A'; echo "existing migrations and tests untouched exit $?"
# expect: only the line "existing migrations and tests untouched exit 1"   (a task only adds migration and test files)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from forge.collection_type where key = 'location') || ' ' || (select string_agg(p.proname || ':' || p.prosecdef || ':' || has_function_privilege('anon', p.oid, 'execute') || ':' || has_function_privilege('authenticated', p.oid, 'execute'), ',' order by p.proname collate \"C\") from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'gear' and p.proname in ('save_location', 'save_item_with_location'))"
# expect: 1 save_item_with_location:false:false:true,save_location:false:false:true   (one location type; both functions security invoker, not for anon, for authenticated)
mkdir -p /tmp/gf-checks && cat > /tmp/gf-checks/locations-check.mjs <<'EOF'
// Task 16 check: storage locations (spec 2026-11-28, section 5), in the production build, as Pat, with Sam for isolation.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const { serveSpa } = await import(`${process.cwd()}/ralphloop/serve-spa.mjs`);
const PAT = '9ea70000-0000-4000-8000-000000000002';
const SAM = '9ea70000-0000-4000-8000-000000000003';
const sql = (q) => execFileSync('psql', [process.env.DATABASE_URL, '-X', '-q', '-t', '-A', '-c', q], { encoding: 'utf8' }).trim();
const results = [];
const ok = (name, pass, detail = '') => results.push(`${pass ? 'PASS' : 'FAIL'} ${name}${detail ? ` (${detail})` : ''}`);
const id = (owner, name) => sql(`select i.id from forge.item i join forge.household_member m on m.household_id = i.household_id where m.profile_id = '${owner}' and i.name = '${name}'`);
const LOCATION = "(select id from forge.collection_type where key = 'location')";
const loc = (name) => sql(`select id from forge.collection where collection_type_id = ${LOCATION} and name = '${name}'`);
// An item's locations, by name (it should only ever have one).
const homes = (itemId) => sql(`select coalesce(string_agg(c.name, ',' order by c.id), '') from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where ic.item_id = ${itemId} and c.collection_type_id = ${LOCATION}`);
const cleanUp = () => sql(`delete from forge.collection where collection_type_id = ${LOCATION} and name like 'CHECK %'`);
async function signIn(browser, url, email, secret) {
  const page = await (await browser.newContext()).newPage();
  await page.goto(`${url}/sign-in`);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(secret);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.getByRole('button', { name: 'Sign out' }).waitFor({ timeout: 10000 });
  return page;
}
async function openLocations(page, url) {
  await page.goto(`${url}/locations`);
  await page.getByRole('heading', { level: 1, name: 'Locations' }).waitFor({ timeout: 10000 });
  await page.getByLabel('Inside', { exact: true }).waitFor({ timeout: 10000 });
}
async function openItem(page, url, itemId, name) {
  await page.goto(`${url}/gear/${itemId}`);
  await page.getByRole('heading', { level: 1, name }).waitFor({ timeout: 10000 });
  await page.getByLabel('Location', { exact: true }).waitFor({ timeout: 10000 });
}
// The tree's locations by path, in page order.
const tree = (page) => page.locator('li[aria-label]').evaluateAll((lis) => lis.map((li) => li.getAttribute('aria-label')).join('|'));
async function treeBecomes(page, expected) {
  let got = '';
  for (let i = 0; i < 25; i++) {
    got = await tree(page);
    if (got === expected) break;
    await page.waitForTimeout(200);
  }
  return got;
}
const optionsOf = async (page, label) => (await page.getByLabel(label, { exact: true }).locator('option').allTextContents()).join('|');
async function add(page, name, inside) {
  await page.getByLabel('Name', { exact: true }).fill(name);
  await page.getByLabel('Inside', { exact: true }).selectOption({ label: inside });
  await page.getByRole('button', { name: 'Add location' }).click();
  await page.locator(`li[aria-label$="${name}"]`).first().waitFor({ timeout: 10000 });
}
async function save(page) {
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  await page.waitForURL((u) => u.pathname === '/gear', { timeout: 10000 }).catch(() => {});
  await page.getByRole('table').waitFor({ timeout: 10000 });
}
const row = (page, name) => page.getByRole('row', { name: new RegExp(`^${name}`) });
const G = 'CHECK Garage';
const S = 'CHECK Garage › CHECK Shelf 2';
cleanUp();
const { server, url } = await serveSpa('dist');
const browser = await chromium.launch();
try {
  const pat = await signIn(browser, url, 'pat@gearforge.test', 'gearforge-pat');
  ok('the nav has a Locations link', (await pat.getByRole('link', { name: 'Locations', exact: true }).getAttribute('href')) === '/locations');
  await openLocations(pat, url);
  ok('with no locations, the page says so', (await pat.getByText('No locations yet.').count()) === 1);

  await add(pat, 'CHECK Garage', 'Top level');
  await add(pat, 'CHECK Shelf 2', G);
  await add(pat, 'CHECK Blue bin', S);
  await add(pat, 'CHECK Attic', 'Top level');
  ok('locations nest, each level by name', (await treeBecomes(pat, `CHECK Attic|${G}|${S}|${S} › CHECK Blue bin`)) === `CHECK Attic|${G}|${S}|${S} › CHECK Blue bin`,
    await tree(pat));
  ok('the database has them as nested locations of Pat\'s', sql(`select string_agg(c.name || '<' || coalesce(p.name, 'top'), ',' order by c.name) from forge.collection c left join forge.collection p on p.id = c.parent_collection_id join forge.profile_setting s on s.default_household_id = c.household_id where c.collection_type_id = ${LOCATION} and s.profile_id = '${PAT}'`) ===
    'CHECK Attic<top,CHECK Blue bin<CHECK Shelf 2,CHECK Garage<top,CHECK Shelf 2<CHECK Garage');
  ok('the Inside picker lists every location by path', (await optionsOf(pat, 'Inside')) === `Top level|CHECK Attic|${G}|${S}|${S} › CHECK Blue bin`, await optionsOf(pat, 'Inside'));

  await pat.getByRole('button', { name: `Rename ${S} › CHECK Blue bin`, exact: true }).click();
  await pat.getByLabel('New name for CHECK Blue bin').fill('CHECK Blue tub');
  await pat.getByRole('button', { name: 'Save', exact: true }).click();
  ok('Rename changes the name', (await treeBecomes(pat, `CHECK Attic|${G}|${S}|${S} › CHECK Blue tub`)) === `CHECK Attic|${G}|${S}|${S} › CHECK Blue tub`, await tree(pat));

  await pat.getByRole('button', { name: `Move ${S}`, exact: true }).click();
  ok('Move offers neither the location nor anything inside it', (await optionsOf(pat, 'Move CHECK Shelf 2 into')) === `Top level|CHECK Attic|${G}`, await optionsOf(pat, 'Move CHECK Shelf 2 into'));
  await pat.getByLabel('Move CHECK Shelf 2 into').selectOption({ label: 'CHECK Attic' });
  await pat.getByRole('button', { name: 'Save', exact: true }).click();
  const moved = `CHECK Attic|CHECK Attic › CHECK Shelf 2|CHECK Attic › CHECK Shelf 2 › CHECK Blue tub|${G}`;
  ok('Move puts it, and what is inside it, in the other location', (await treeBecomes(pat, moved)) === moved, await tree(pat));

  const jacket = id(PAT, 'Rain jacket');
  const TUB = 'CHECK Attic › CHECK Shelf 2 › CHECK Blue tub';
  await openItem(pat, url, jacket, 'Rain jacket');
  ok('the gear form has Location right after Name, with every location by path',
    (await pat.locator('form label').allTextContents()).slice(0, 4).join('|') === 'Type|Name|Location|Weight' &&
    (await optionsOf(pat, 'Location')) === `—|CHECK Attic|CHECK Attic › CHECK Shelf 2|${TUB}|${G}`,
    `${(await pat.locator('form label').allTextContents()).slice(0, 4).join('|')} ${await optionsOf(pat, 'Location')}`);
  await pat.getByLabel('Location', { exact: true }).selectOption({ label: TUB });
  await save(pat);
  ok('saving puts the gear in that location', homes(jacket) === 'CHECK Blue tub', homes(jacket));
  ok('and My gear shows its path', ((await row(pat, 'Rain jacket').textContent()) ?? '').includes(TUB));
  ok('gear with no location shows a dash', ((await row(pat, 'Tent, 2P').textContent()) ?? '').includes('—'));
  ok('and the weight, brand and kits are as they were', sql(`select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text), ',' order by tr.key collate "C") from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = ${jacket}`) ===
    'brand=Outdoor Research,weight=310' && sql(`select count(*) from forge.item_collection where item_id = ${jacket}`) === '3');

  await openLocations(pat, url);
  const tub = pat.getByRole('listitem', { name: TUB, exact: true });
  ok('the Locations page lists the gear in it, with a count', (await tub.getByRole('link', { name: 'Rain jacket' }).getAttribute('href')) === `/gear/${jacket}` &&
    (await tub.getByText('1 item', { exact: true }).count()) === 1);

  await openItem(pat, url, jacket, 'Rain jacket');
  ok('the form shows the location it has', (await pat.getByLabel('Location', { exact: true }).inputValue()) === loc('CHECK Blue tub'));
  await pat.getByLabel('Location', { exact: true }).selectOption({ label: G });
  await save(pat);
  ok('another location moves it: never in two', homes(jacket) === 'CHECK Garage', homes(jacket));

  await openItem(pat, url, jacket, 'Rain jacket');
  await pat.getByRole('button', { name: 'Delete', exact: true }).click();
  const warning = (await pat.getByRole('alertdialog').textContent({ timeout: 10000 })) ?? '';
  ok('the delete warning counts only its kits and trips, not its location', warning.includes('It is on 2 kits and trips'), warning.slice(0, 120));
  await pat.getByRole('button', { name: 'Cancel', exact: true }).click();
  await pat.getByLabel('Location', { exact: true }).selectOption({ label: '—' });
  await save(pat);
  ok('— takes it out of every location, and its kits and trips stay', homes(jacket) === '' && sql(`select count(*) from forge.item_collection where item_id = ${jacket}`) === '2' &&
    ((await row(pat, 'Rain jacket').textContent()) ?? '').includes('—'), homes(jacket));

  const lamp = id(PAT, 'Headlamp');
  await openItem(pat, url, lamp, 'Headlamp');
  await pat.getByLabel('Location', { exact: true }).selectOption({ label: 'CHECK Attic › CHECK Shelf 2' });
  await save(pat);
  await openLocations(pat, url);
  await pat.getByRole('button', { name: 'Delete CHECK Attic › CHECK Shelf 2', exact: true }).click();
  const confirm = (await pat.getByRole('alertdialog').textContent({ timeout: 10000 })) ?? '';
  ok('deleting asks first, saying what happens', confirm.includes('The 1 item in it will have no location. The locations inside it move up a level.'), confirm.slice(0, 160));
  await pat.getByRole('alertdialog').getByRole('button', { name: 'Delete', exact: true }).click();
  const after = `CHECK Attic|CHECK Attic › CHECK Blue tub|${G}`;
  ok('after the delete, what was inside moves up a level', (await treeBecomes(pat, after)) === after, await tree(pat));
  ok('and its gear has no location', homes(lamp) === '', homes(lamp));

  await pat.goto(`${url}/gear/new`);
  await pat.getByLabel('Type').waitFor({ timeout: 10000 });
  await pat.getByLabel('Type').selectOption({ label: 'Tent' });
  ok('a new item starts with no location', (await pat.getByLabel('Location', { exact: true }).inputValue()) === '');
  await pat.goto(`${url}/kits`);
  await pat.getByRole('heading', { level: 1, name: 'Kits' }).waitFor({ timeout: 10000 });
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  const kits = (await pat.locator('body').textContent()) ?? '';
  await pat.goto(`${url}/trips`);
  await pat.getByRole('heading', { level: 1, name: 'Trips' }).waitFor({ timeout: 10000 });
  await pat.getByRole('table').waitFor({ timeout: 10000 });
  const trips = (await pat.locator('body').textContent()) ?? '';
  ok('no location shows up as a kit or a trip', !kits.includes('CHECK') && !trips.includes('CHECK'));

  const sam = await signIn(browser, url, 'sam@gearforge.test', 'gearforge-sam');
  await openLocations(sam, url);
  ok('another household sees none of Pat\'s locations', (await sam.getByText('No locations yet.').count()) === 1 && (await optionsOf(sam, 'Inside')) === 'Top level');
  await openItem(sam, url, id(SAM, 'Day pack'), 'Day pack');
  ok('nor in its gear form', (await optionsOf(sam, 'Location')) === '—', await optionsOf(sam, 'Location'));
} catch (err) {
  ok('the check ran', false, err.message.split('\n')[0]);
} finally {
  await browser.close();
  server.close();
  cleanUp();
}
console.log(results.join('\n'));
process.exit(results.some((r) => r.startsWith('FAIL')) ? 1 : 0);
EOF
timeout 400 node /tmp/gf-checks/locations-check.mjs; echo "locations check exit $?"
# expect: 25 PASS lines and no FAIL line, then "locations check exit 0"
mkdir -p /tmp/gf-checks && for n in gear-check paging-check sort-check; do git show "$(git merge-base main HEAD):ralphloop/task.md" | awk -v n="$n" 'index($0, "cat > /tmp/gf-checks/" n ".mjs <<") { f = 1; next } f && /^EOF$/ { exit } f' > "/tmp/gf-checks/$n.mjs"; done; for n in gear-check paging-check sort-check; do timeout 300 node "/tmp/gf-checks/$n.mjs" > "/tmp/gf-checks/$n.log" 2>/dev/null; echo "$n exit $? $(grep -c '^PASS' "/tmp/gf-checks/$n.log") $(grep -c '^FAIL' "/tmp/gf-checks/$n.log")"; done
# expect: three lines: "gear-check exit 0 12 0", "paging-check exit 0 16 0", "sort-check exit 0 20 0"   (exit code, PASS count, FAIL count: v1's My gear check, v1.1's paging check and v1.2's sort check still pass with the Location column and picker)
timeout 60 psql "$DATABASE_URL" -X -q -t -A -c "select (select count(*) from forge.item where name like 'CHECK %') || ',' || (select count(*) from forge.collection where collection_type_id = (select id from forge.collection_type where key = 'location')) || ',' || (select count(*) from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where c.collection_type_id = (select id from forge.collection_type where key = 'location'))"
# expect: 0,0,0   (no item a check added is left, and no location or location link: the seed gives none and the locations check deletes its own)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/seed.sql supabase/config.toml src/lib/weight.ts src/components/ui/WeightInput.tsx src/lib/lists.ts && echo SEED WEIGHT AND LISTS UNCHANGED
# expect: SEED WEIGHT AND LISTS UNCHANGED   (no seed change, and weights, kits and trips work as before)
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
  grep -rnE '\bshadow(-(sm|md|lg|xl|2xl|inner))?\b' src/ --include='*.tsx' | grep -v 'src/components/ui/ConfirmDialog.tsx'
  grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'
  grep -rnE 'window\.confirm' src/; } ; echo "style self-check done"
# expect: only the line "style self-check done"   (the six greps from docs/superpowers/style-task.md print nothing)
grep -rnE 'service_role|auth\.admin' src/ --exclude=database.types.ts; echo "service-role grep exit $?"
# expect: only the line "service-role grep exit 1"   (Global Constraints 18)
git diff --quiet "$(git merge-base main HEAD)" -- supabase/config.toml && git diff --quiet "$(git merge-base main HEAD)" -- ralphloop/ ':!ralphloop/task.md' ':!ralphloop/activity.md' && echo LOOP AND CONFIG UNCHANGED
# expect: LOOP AND CONFIG UNCHANGED
git diff -U0 "$(git merge-base main HEAD)" -- ralphloop/task.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -vE '^[-+]- \[[ x]\] \*\*Step [0-9]+: '; echo "task.md ticks only exit $?"
# expect: only the line "task.md ticks only exit 1"   (this task changed nothing in ralphloop/task.md but its own step boxes)
{ git diff --name-only "$(git merge-base main HEAD)"; git ls-files --others --exclude-standard; } | sort -u | grep -vxF -e ralphloop/task.md -e ralphloop/activity.md -e src/lib/database.types.ts -e supabase/migrations/20261128000100_create_locations.sql -e supabase/tests/02000_locations.test.sql -e src/lib/vocabulary.ts -e src/lib/locations.ts -e src/lib/items.ts -e src/pages/locations/LocationsPage.tsx -e src/App.tsx -e src/components/ui/Nav.tsx -e src/pages/gear/ItemFormPage.tsx -e src/pages/gear/GearListPage.tsx -e docs/superpowers/Design.md -e CONTEXT.md; echo "unlisted files exit $?"
# expect: only the line "unlisted files exit 1"   (this task changed only the files its Files line lists, plus its boxes, its log and the generated types)
```

- [ ] **Step 4: Commit Task 16**

Checkpoint commits usually hold these files already; then `git commit` says "nothing to commit", which is expected. Confirm each file appears in `git log main..HEAD --stat`.

```bash
git add supabase/migrations/20261128000100_create_locations.sql supabase/tests/02000_locations.test.sql src docs/superpowers/Design.md CONTEXT.md ralphloop/task.md
git commit -m "Task 16: Storage locations"
```

**QC (for Shawn, in the browser):**
- As Pat, open Locations from the nav: "No locations yet." Add Garage, then Shelf 2 inside Garage, then Blue bin inside Shelf 2: they show nested, each with "0 items".
- Open Rain jacket: Location sits right after Name. Pick "Garage › Shelf 2 › Blue bin" and save: My gear's Location column shows that path, and on Locations, Blue bin lists Rain jacket with "1 item".
- Move Shelf 2 to the top level: Blue bin moves with it. Delete Shelf 2: it asks first, then Blue bin moves up, and Rain jacket keeps Blue bin.
- Rain jacket's Delete still says "It is on 2 kits and trips" (its location doesn't count). Sam sees none of Pat's locations.

---

## Self-Review Notes (v1.4)

*(Architect's draft, 2026-11-28. Tasks 1 to 15 and their notes are unchanged; Task 16 comes after the v1.3 notes, so its section (which ratify reads) holds only its own notes. The only other edits are the title, the v1.4 lines in the header (the iteration paragraph, the spec and the goal), Global Constraints 7 and 17 (v1.4 sentences) and Review Focus 24.)*

**How the code was checked.** Every file in Task 16 was written in a scratch copy of the repository at `main` (`112e5e0`, the v1.3 app), and this section was generated from those files, so each block is the tested file byte for byte.
- **A throwaway Supabase stack** on the loop server: its own `project_id`, ports 55531 to 55538, and GearForge's, Campsites' and the other stacks untouched. `supabase start` applied every migration and the seed.
- **Database:** `supabase test db` passes **603** tests (568 on `main`, plus `02000`'s 35). `supabase gen types` adds exactly the two new functions to `database.types.ts`.
- **The app:** `ralphloop/app-check.sh` passes in `gearforge-claude-worker:latest` against that stack: lint, typecheck, `vite build` and the console check ("58 page loads, no console errors"; every dev user's crawl now includes `/locations`; Pat's 25-page budget ends one item page earlier than before, and Sam's crawl still reaches item, kit and trip pages).
- **Step 1 on its own:** nothing calls the new functions, so the app builds and behaves as before; Step 2's calls compile only against the types the gate writes after Step 1 (Global Constraints 6).
- **Checks:** the locations check passes all **25** cases; v1's gear check (12), v1.1's paging check (16) and v1.2's sort check (20) still pass. v1.3's details check fails exactly one case (its exact field list, which now has Location), which is why it isn't rerun (D59).

**Break-tests, database** (each change made in the migration, `supabase db reset` and `supabase test db` rerun and seen to fail, the change undone; failures out of `02000`'s 35): the old location kept when saving a new one, 2; a kit accepted as a location, 2; the kit link removed along with the location link, 1; the parent not checked to be a location, 2; `save_location` without the suspended and set-up refusals, 2.

**Break-tests, locations check** (each change built, the check rerun and seen to fail, the change undone; failures out of 25): the delete warning counting the location link too, 1; Move offering the locations inside the one being moved, 1; My gear showing the location's name instead of its path, 1; the gear form not showing the item's location, 1.

**Spec coverage (sections 4 and 5 → the checks).**
- The location type; adding, nesting, renaming and moving (with what is inside), a move to the top level, a cycle refused (into itself, into a location inside it), name limits, a parent that isn't a location: `02000` 1 to 17.
- Saving gear with a location, exactly as `gear.save_item` saves it; another location moves it (never two); no location clears it and keeps its kits; a kit isn't a location; `save_item`'s own refusals and nothing kept: `02000` 18 to 25.
- Another household sees and can use none of it; suspended and never-set-up callers refused: `02000` 26 to 33. Deleting a location: its gear has none, what was inside moves up: 34 and 35.
- The page: the nav link, the empty state, the nested tree by name, the Inside picker by path, Rename, Move without itself or its insides, the gear in each location with its count, Delete asking first with the right words and the tree after it: the locations check.
- The gear form: Location after Name, every location by path, saving, showing, changing and clearing it, a new item starting with none; My gear's path and dash; the delete warning counting only kits and trips; no location as a kit or trip; Sam seeing none of Pat's: the locations check.

**Task boundaries.** One task: the migration, its tests, the data module and the three screens change together, and Step 1 leaves a working app. No ratify proof run: no grant, policy or definer function changes; the two new functions are invoker, and `01000` already judges every gear function's security and grants.

**Order check.** The migration and its tests come in Step 1; `locations.ts`, `items.ts` and the pages that call the new functions come in Step 2, after the gate has written their types. `Design.md` and `CONTEXT.md` change with the UI that uses them.
