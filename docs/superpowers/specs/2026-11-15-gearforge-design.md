# GearForge v1: design spec

- Date: 2026-11-15
- Status: **approved by Shawn, 2026-11-15**
- Repo: `Farmer-Forge/GearForge`. The loop runs on the loop server, from its own clone.
- Depends on: ForgeDB v0.1.0 (released) and **v0.2.0** (ForgeDB's `docs/superpowers/specs/2026-11-15-forgedb-v0.2.0-design.md`, built side by side).
- Background:
  - MyGear's concept doc and `Design.MD` (the `Farmer-Forge/MyGear` repo, `docs/superpowers/`);
  - the ForgeDB spec (ForgeDB's `docs/superpowers/specs/2026-11-05-forgedb-design.md`);
  - the shared hosted project spec (kept outside the repo);
  - the kickoff notes (kept outside the repo).

## 1. What this is and why

GearForge replaces MyGear. It's a private, text-first gear list and trip packing planner for long-distance paddlers and backpackers. The MyGear concept doc describes the audience: detail-oriented, longtime hobbyists who are badly served by bloated, flashy or ad-driven tools. They'd pay for a dense, honest tool that takes their gear seriously.

It's the **first app built on ForgeDB**. GearForge proves that the model works for a real app and drives the model's next features. Shawn's goal for v1 is **beta testers**.

It's also hands-on practice with the Ralph loop on a full app (database plus React UI), with the gate and ratify.

## 2. Goals, non-goals, anti-goals

**Goals (v1)**
- Each person keeps their own **gear list**: name, type, brand, model, weight, and whether it's consumable.
- **Kits:** reusable groups of gear (base kit, cook kit), each with its quantities and worn settings.
- **Trips:** a packing list that links kits and adds trip-only items. You tick items off, one at a time or a whole kit at once.
- **Weights** for every trip and kit: total, base (excluding worn and consumable items), worn, and consumable, shown in grams and kilograms or in ounces and pounds.
- Built by the loop on the loop server, one reviewed PR per task, with the database gate, an app gate and ratify.

**Non-goals (v1)**: see section 12 for where each one goes.
- Sharing lists or households between people.
- Maintenance history and rigging profiles (MyGear's original Concept 1).
- Trip snapshots, importing data, a vocabulary admin screen, and account deletion.
- The hosted deploy.

**Anti-goals (a failure even if every test passes)**
- **Gear words in ForgeDB.** Anything gear-specific lives in GearForge: the `gear` schema, the vocabulary migration and the app. ForgeDB's migrations are copied byte for byte from a tag and never edited here.
- **A flashy UI.** Dense, text-first, high-contrast and fast. No animation for its own sake, no images required, no feeds.
- **Leaking one person's data to another.** In v1 every rule comes down to "only your own household".
- **Weakened tests**, as in ForgeDB: never edit or remove an existing test to get a pass.
- **Private details in the repo**: no machine names, IP addresses, hosted project refs, keys or passwords.

## 3. Decisions

### Made by Shawn (2026-11-15)

| Topic | Decision |
|---|---|
| v1 scope | Gear list plus packing lists with check-off and weights. |
| Users | Each person keeps their own gear and lists. Sharing comes later. |
| Database home | The same hosted Supabase project as Campsites, so GearForge's own objects go in a **`gear` schema**. Campsites will also get its own schema, since more data is coming, and its names will keep changing. |
| Reuse | Use ForgeDB's tables wherever possible. New ForgeDB tables are fine where they make sense. |
| List-entry data | Quantity and entry traits go into **ForgeDB v0.2.0**, not a `gear` table. |
| Kits on trips | **Linked**, not copied: editing a kit changes every trip using it, past trips included. This also keeps the database small. |
| Build order | Side by side: GearForge's early tasks run while ForgeDB v0.2.0 is built. GearForge's database task waits for the v0.2.0 tag. |
| Loop | A copy of ForgeDB's loop plus an app gate like Campsites', written for Vite and React. The loop template waits. |
| Old MyGear data | Not carried over. A new data plan comes later. |
| Hosted decisions | Still open (shared-project spec D0, D1, D7, D9–D11). They don't block v1's local build. |
| Where the work happens | In this repo, not the old MyGear repo. |
| Look | **A dense prototyping look for v1.** GearForge gets a fresh, real visual design of its own once the framework is built (section 12). |

### The planner's calls, for Shawn to check on review

| Topic | Call | Consequence |
|---|---|---|
| Stack | Vite, React 19, **TypeScript**, Tailwind v4, React Router, supabase-js. | Like MyGear, but in TypeScript, so Supabase's generated database types catch column-name mistakes at build time. That suits a C# background. |
| Weight storage | The `weight` trait is a number in **grams** (`unit = 'g'`). The app converts for display. | One unit in the database makes the totals simple. Imperial users type ounces and the app stores grams. |
| Units setting | `gear.profile_setting.weight_unit`, `metric` or `imperial`, default `imperial`. | Per user and app-specific, so it lives in `gear`, not ForgeDB. |
| Consumable | A boolean **item** trait. The add form pre-ticks it for consumable types (food, fuel, water), and the user can untick it. | Food is consumable on every trip, so it belongs on the item, not the list entry. |
| Worn | A boolean **entry** trait (ForgeDB v0.2.0 `item_collection_trait`). | Set where the item sits. To make one trip differ, add the item to that trip directly (section 7). |
| List kinds | Two collection types, `trip` and `kit`. | No storage locations (bins, shelves) in v1. `parent_collection_id` is unused by the app for now. |
| A kit inside a kit | Allowed, through `collection_member`. ForgeDB's cycle checks guard it. Rows are grouped under the kit they sit in directly. | ForgeDB's `path` follows only physical locations (`parent_collection_id`), which v1 doesn't use, so an item in Fuel bag shows "Fuel bag", not "Cook kit › Fuel bag". A full logical path is a later nicety; it would need a tie rule, since a kit can sit in several kits. |
| Household | `forge.ensure_profile()` runs on first sign-in and creates the personal household. The UI never says "household". | Matches ForgeDB's "app data is created on first use" decision. Campsites users never get one. |
| Vocabulary | Seeded by a **migration** in GearForge, so it reaches the hosted project, with an `other` type. Keys use plain names (`tent`, `stove`). | Vocabulary is global to the Supabase project. If a second ForgeDB app ever shares the project, key collisions need a decision then (section 12). |
| Account deletion | Out of v1. | It needs a server-side function, and its cross-app wording (D10) is still open. It must exist before the hosted beta. |
| Worker model | `claude-sonnet-5-5` for workers, `claude-opus-5-5` for ratify and the plan adversary, as in ForgeDB. | Same as ForgeDB. |
| Ports on the loop server | api 54331, db 54332, studio 54333, mail 54334, shadow 54335, pooler 54336, analytics 54337, inspector 54338. Review app on 5173. | The MyGear handoff kept 54331–54334 and 5173 free. On 2026-11-15, nothing listened on 54330–54339 or 5173. Re-check before committing. |

## 4. Schemas in the shared project

| Schema | Owner | Holds |
|---|---|---|
| `public` | ForgeDB (`profile` only) and Campsites (today) | The shared identity, `public.profile`, plus Campsites' current tables until it moves to its own schema |
| `forge`, `forge_private` | ForgeDB | The item model, copied from tagged releases |
| `gear` | **GearForge** | Everything app-specific: the units setting and the weight and contents functions |
| Campsites' own schema | Campsites | Later. Its name isn't decided. |
| `geo` | ForgeGeo (planned, its own repo) | Shared geography, first for Campsites' state fill-in (Campsites' state backfill design, kept outside the repo). GearForge v1 doesn't use it. |

**Name-clash check.** Campsites' names will keep changing, so the check that GearForge, ForgeDB and Campsites don't clash is a **standing check, not a one-time check**. the planner re-runs it before every hosted `db push`, and whenever any of the three adds a migration that creates names in `public`. Inside the loop, GearForge workers can't see Campsites. Their rule is simpler: **GearForge creates nothing in `public`**, and a Verify grep enforces it.

## 5. Vocabulary (GearForge migration)

Every insert refers to vocabulary by `key` and uses `on conflict (key) do nothing`, so it's safe to re-run and leaves rows that already exist alone.

**Collection types:** `trip` (Trip), `kit` (Kit).

**Traits**

| key | data_type | unit | Used on |
|---|---|---|---|
| `weight` | number | `g` | items |
| `brand` | text | | items |
| `model` | text | | items |
| `consumable` | boolean | | items |
| `worn` | boolean | | list entries (`item_collection_trait`) |
| `trip_start` | date | | trips (`collection_trait`) |
| `trip_end` | date | | trips (`collection_trait`) |

**Types**, starting list, each linked by `type_trait` to `weight`, `brand`, `model` and `consumable` (none required):

| Area | Types |
|---|---|
| Shelter | `tent`, `tarp`, `bivy` |
| Sleep | `sleeping_bag`, `quilt`, `sleeping_pad`, `pillow` |
| Packs and bags | `backpack`, `dry_bag`, `stuff_sack` |
| Cooking | `stove`, `cookware`, `utensil` |
| Water | `water_filter`, `water_container` |
| Consumables | `fuel`, `food`, `water` (the add form pre-ticks `consumable` for these) |
| Clothing | `clothing`, `rain_gear`, `footwear` |
| Safety | `headlamp`, `navigation`, `first_aid`, `repair_kit` |
| Paddling | `boat`, `paddle`, `pfd`, `spray_skirt` |
| Everything else | `toiletries`, `electronics`, `knife_tool`, `other` |

Shawn can edit this list on review. Adding types later is a new migration.

## 6. The `gear` schema

**`gear.profile_setting`**
- `profile_id uuid` PK → `public.profile`, cascading on delete, with a comment saying why.
- `weight_unit text not null default 'imperial'`, checked to be `metric` or `imperial`.
- `created_at` and `updated_at`, with the touch trigger.
- RLS: read, insert and update your own row only. No delete, and `anon` gets nothing.
- Created in first-time setup (an insert from the app; the profile page then updates it) and readable before it exists: the app treats a missing row as "not set up yet" and as the default unit. There is no API upsert: `profile_id` has no update grant, and an upsert updates every column it sends.

**`gear.list_contents(p_collection_id int)`**: one row per item under a trip or kit, for the screens.
- **`security invoker`**. It calls `forge.collection_contents(p_collection_id)`, which checks access and returns nothing without it. It then joins:
  - `forge.item_collection` on `(item_id, via_collection_id)`, for quantity;
  - `forge.item_collection_trait`, for `worn`;
  - `forge.item_trait`, for weight, brand, model and consumable;
  - the item's primary type.

  All of those are already behind ForgeDB's RLS.
- Columns: `item_id`, `item_name`, `type_key`, `type_name`, `via_collection_id`, `path`, `quantity`, `weight_g` (null if not entered), `line_weight_g` (weight × quantity), `is_worn`, `is_consumable`, `checked_at`.
- `set search_path = ''`, every name schema-qualified, `execute` revoked from `public` and `anon` and granted to `authenticated`.

**`gear.list_weight(p_collection_id int)`**: one row of totals, computed from `gear.list_contents`, so the totals always match the list:
- `total_g` is the sum of `line_weight_g`;
- `worn_g` is the sum over worn rows;
- `consumable_g` is the sum over consumable rows that aren't worn;
- `base_g` is `total_g − worn_g − consumable_g`;
- `item_count`, `checked_count`, and `unweighed_count` (rows with no weight; the screen says "3 items have no weight").
- A worn consumable counts as worn only.

**`gear.save_item(p_name text, p_type_key text, p_values jsonb, p_item_id int)`**: saves one item, its primary type and its trait values in one transaction, so a failed save never leaves an item without its type or its weight (added by the architect's plan, decision D5).
- **`security invoker`**: ForgeDB's RLS decides, as for the separate API calls it replaces. Another household's item id is refused (`42501`) before anything changes.
- `p_values` holds one value per trait key the type offers; any other key is refused (`22023`). An empty value or `false` is stored as no row. A new item (`p_item_id` null) goes to the caller's default household.
- `set search_path = ''`, `execute` revoked from `public` and `anon` and granted to `authenticated`.

`gear` gets `usage` for `authenticated` and `service_role`. It's added to `[api] schemas` in `config.toml` **by hand in Task 1**, together with a bootstrap migration that creates the `gear` schema. This mirrors ForgeDB's `20261108000000_create_forge_schemas.sql`, because PostgREST won't start with a listed schema that doesn't exist, and the gate refuses any `config.toml` change a worker makes. The README says a hosted project needs the same setting.

## 7. How lists behave

- A **kit** holds items and other kits. A **trip** holds kits and trip-only items, both through ForgeDB's `collection_member` and `item_collection`.
- **A trip never sits inside another list.** In v1 the app enforces this by offering only kits in "+ Kit". The database doesn't, because ForgeDB allows any nesting. The glossary is in `CONTEXT.md` at the repo root.
- **Check-off is per trip.** Ticking the stove on one trip doesn't tick it on another trip using the same kit. That's ForgeDB's `collection_check` rule.
- **"Tick all" ticks exactly the rows shown under that header** (`forge.set_item_checked` for each one), so the header's count and the button always agree. It doesn't use `forge.set_collection_checked`. That function also reaches nested kits, trip-only overrides and items shown under another kit, which would tick rows the user can't see under that header.
- **An item in two kits on one trip** shows once, under one kit, with that kit's quantity: ForgeDB's shortest-route rule, with ties going to the lower collection id. It's one physical item, so packing it once is right.
- **One row per item.** If an item is reachable more than one way, ForgeDB uses the shortest route. So **adding an item directly to a trip overrides its kit entry** for that trip. The trip's own quantity and worn setting win, and the trip shows the item once. This is how "worn on this trip only" works. The trip screen labels such rows "Trip only".
- **Editing a kit changes past trips.** Accepted (section 3). Snapshots are later.
- **Archiving:** `is_active = false` on an item or a kit drops it from every trip's contents and weights, past trips included (a ForgeDB rule). So retiring a piece of gear changes old trips' weights, which follows from linking. An archived trip still returns its full contents; only the screens hide it. Deleting is also allowed. Items survive when a list is deleted.

## 8. Screens

All screens follow `docs/superpowers/Design.md`. They're dense, text-first and readable at phone width. Every authenticated page has a way back (a MyGear lesson).

**`Design.md` for v1** starts from MyGear's `Design.MD` with the same colours and principles, except that "whitespace does the work" gives way to density:
- compact tables and lists, with tight row padding and smaller gaps between sections;
- cards only where something must stand apart;
- body text stays at a readable size, so it's dense without small type.

the planner drafts the token changes in Task 1 and Shawn approves them before the scaffold task runs. This is a prototyping look; the real visual design is a later phase.

1. **Sign up / sign in / sign out.** Supabase email and password. Email confirmation is **off** in the local `config.toml`, as in ForgeDB and Campsites. The hosted setting is part of the hosted-beta phase (D9).
2. **First-time setup**, shown once: display name (into `profile.display_name`) and units. It runs `forge.ensure_profile()` first.
3. **My gear:** a table of name, type, brand, weight and consumable, with type filter chips and search by name. **Add / edit item:** choose the type first, and its fields appear (from `type_trait`). Weight is entered in the user's units. You can archive or delete an item.
4. **Kits:** the list of kits with total and base weight. **Kit detail:** the same layout as the trip screen, without check-off. You can add an item or a kit, set quantity and worn, and remove things.
5. **Trips:** the list of trips with dates and base weight. **Trip detail:** the sketch below. You can add a kit or a trip-only item, tick items and kits off, set dates, and archive the trip.
6. **Profile:** display name and units.

```
Trip: Boundary Waters, Jun 12–16             [+ Kit] [+ Item]
Total 11.4 kg   Base 6.2 kg   Worn 1.3 kg   Consumables 3.9 kg
-------------------------------------------------------------
Base kit                                   4/6     [tick all]
  [x] Tent, 2P             1   1,640 g
  [x] Sleeping bag 20°F    1   1,050 g
  [ ] Pad                  1     480 g
Fuel bag                                   1/4     [tick all]
  [x] Stove                1      85 g
  [ ] Fuel canister        2     360 g   consumable
Trip only                                  0/2
  [ ] Rain jacket          1     310 g   worn
```

Empty states say what to do next ("No gear yet. Add your first item."). The dev seed fills every screen for review (section 10).

## 9. Repo layout

```
README.md                  purpose, schemas, local setup, ForgeDB version in use
.env.example               names only
.gitignore
forge/db-conventions.md    copied from ForgeDB, plus a short "gear schema" note
docs/superpowers/specs/    a copy of this spec, without private details
docs/superpowers/Design.md MyGear's Design.MD, tightened for density and moved to Tailwind v4's CSS config
docs/superpowers/style-task.md   the UI self-check, from MyGear
supabase/config.toml       project_id "GearForge", ports in section 3, api schemas incl. forge and gear
supabase/migrations/       ForgeDB v0.1.0 + v0.2.0 files, byte for byte from their tags, then GearForge's own
supabase/tests/            ForgeDB's tests and helpers, byte for byte, then GearForge's own
supabase/seed.sql          local only: dev users and sample data (section 10)
src/                       the app
ralphloop/                 the loop (section 11)
```

- **ForgeDB files are copied, never edited.** A Verify step diffs `supabase/migrations/` and `supabase/tests/` against the ForgeDB tag and must print nothing for those files.
- **Migration order:** ForgeDB's files keep their own names. Every GearForge migration sorts after every ForgeDB migration in the repo. GearForge's timestamps start at `20261117000000`, after v0.2.0's last file (`20261116000300`), so copying v0.2.0 in later needs no renames. A later ForgeDB upgrade may need GearForge's newest migrations renamed while nothing is hosted; after the hosted deploy, upgrades go into a new GearForge migration instead.
- Running ForgeDB's tests here proves the copied model still behaves inside GearForge.

## 10. Seeds (local only)

`supabase/seed.sql` and the loop's `seed-dev.sh` follow the old MyGear pattern:
- every block checks `to_regclass(...)` first, so it's safe at every stage of the build;
- re-runnable;
- the GoTrue token columns are set to `''`, never NULL.

Contents:
- **A dev admin**, `admin@gearforge.test`, with a dev-only password in the seed, and `is_admin` set.
- **Two sample users** in separate households, `pat@gearforge.test` and `sam@gearforge.test`, so isolation can be seen in the review app.
- **Pat's data:** about 25 items across the types, two kits (Base kit, Cook kit with a nested Fuel bag), and two trips. One trip is part-checked and has a trip-only worn rain jacket. One item has no weight.
- Vocabulary isn't in the seed. It comes from the migration.

## 11. The loop

**The copy.** The engine files come from ForgeDB `main` (`721d080`): `doloop.sh`, `chain.sh`, `loop-lib.sh`, the ratify step, the tests and the stubs. The ratify prompt is adapted (see below).
- Only names change: repo, worktree root, image, secrets file names, log and lock names.
- App-specific behaviour goes into **separate files** wherever possible, so a later template extraction is mechanical.
- The code-fence fix must come across intact. Its test is in `tests/test-lib.sh`.

**The gate after every ticked step, stopping at the first failure:**
1. **Database:** `supabase db reset` then `supabase test db`, on the host, from the worktree (ForgeDB's gate).
2. **Dev seed** again, as in Campsites.
3. **App:** `ralphloop/app-check.sh` in the worker image:
   - `npm ci` when `node_modules` is missing;
   - ESLint;
   - `tsc --noEmit`;
   - `vite build`;
   - then a headless Chromium console check that serves the build (Campsites' `console-check.mjs` and `serve-spa.mjs`, adapted) and fails on any console error.

   Until the scaffold task writes `package.json`, the app part is skipped with a clear message.

**Generated types.** Workers have no Supabase CLI, so types are generated **on the host**, in GearForge's gate:
- after `db reset` and `test db` pass, the gate runs `supabase gen types typescript --local` for `public`, `forge` and `gear`, into `src/lib/database.types.ts` in the worktree;
- the app check's `tsc --noEmit` then runs against them;
- the file is committed with the step's checkpoint;
- workers never hand-edit it.

This hook lives in a separate GearForge file, not in the engine.

**Ratify prompt.** `ratify-prompt.md` counts as an app-specific file, like the worker rules. GearForge's version starts from **Campsites'**, which already knows the app gate, the dev-seed logins and the headless browser check, combined with ForgeDB's database checks. Ratify still runs nothing that listens. For UI tasks it re-runs `app-check.sh` (which builds and console-checks without leaving a server running) and reviews the diff against the task and `style-task.md`.

**Worker prompt rule 8:**
- SQL steps follow `forge/db-conventions.md` and its self-check.
- UI steps follow `docs/superpowers/style-task.md` and `Design.md`.
- Never edit a file copied from ForgeDB.
- Never create anything in `public`.

**Other pieces**
- **Schema lock:** not used. GearForge builds its own `gear` schema. The rule above protects the ForgeDB files.
- **Worker image** `gearforge-claude-worker`: ForgeDB's image (with `pg_prove` and `jq`) plus Playwright and Chromium, as in Campsites.
- **`review.sh`** serves the production build of `main` on 5173 for Shawn's QC from his PC (`--dev` for the Vite dev server). It runs the seed first.
- **Secrets on the loop server:** a `gearforge-ralph-loop.env` (a repo-scoped PAT Shawn creates) and a `gearforge-supabase.env`, both outside the repo.
- **Never touch Campsites' or ForgeDB's stacks.** `supabase stop` runs only from this project. No `link` and no `db push`.
- **Roles:** the planner runs architect and adversary (at most 3 rounds) before the loop. Ratify runs in `doloop.sh` on every task. Shawn approves `task.md` and merges every PR.
- **QC lists** are "QC (for Shawn, in the browser):".

**Order, as a guide for the plan** (the architect sets the final boundaries):
1. **Manual**, by the planner with Shawn:
   - the first commit;
   - the clone on the loop server, `supabase init` and ports;
   - `config.toml`, settled before the loop runs because the gate locks it: `[api] schemas` with `forge` and `gear`, email confirmation off, and `site_url` and redirect URLs through `env()` so no the loop server address is committed;
   - the bootstrap migration that creates the `gear` schema;
   - the dense `Design.md` and `style-task.md`, approved by Shawn;
   - the loop copy with the app gate and its stub tests green on the loop server;
   - the worker image, secrets and the PAT;
   - ForgeDB v0.1.0 migrations and tests copied in, `db reset` and `test db` green.
2. **Scaffold:** Vite, React, TypeScript, Tailwind, the router, the supabase-js client, the design tokens and the shared UI components (one button, input, card, table and checkbox), an app shell with navigation, and an empty home page. The app gate passes.
3. **Sign-in and first-time setup:** the auth pages, `ensure_profile()` on first sign-in, `gear.profile_setting` with its pgTAP tests, and the setup and profile pages.
4. **Gear database.** **Blocked until ForgeDB v0.2.0 is tagged**; the plan says so, and the step fails its precondition check if the tag is missing. It covers:
   - copying the v0.2.0 migrations and tests;
   - the vocabulary migration;
   - `gear.list_contents` and `gear.list_weight` with pgTAP tests (section 13);
   - generated database types for the app.
5. **My gear:** the list, filters, and add, edit, archive and delete.
6. **Kits:** the list and the detail page, with nesting, quantity and worn.
7. **Trips:** the list and the detail page, with linking kits, trip-only items, check-off, tick-all, dates and weight totals.
8. **Seed, README and a full QC pass.**

Tasks 2 and 3 can run while ForgeDB v0.2.0 is still being built. the loop server runs two loops safely.

## 12. Out of scope, by later phase

| Phase | What |
|---|---|
| **Visual design** | GearForge's own fresh look, designed once the framework is built, replacing the prototyping `Design.md` |
| **Hosted beta** | Creating GearForge's Vercel project, the domain (D7), pushing migrations to the shared project (D1), Auth sender and redirect URLs (D9), **account deletion** with the cross-app wording (D10), nightly backup covering `forge` and `gear`, inviting beta testers |
| **Sharing** | Sharing a trip with a partner (ForgeDB `collection_share`, viewer or editor), family households, invite and accept (ForgeDB v2) |
| **Ledger** | Maintenance history and rigging profiles (MyGear Concept 1). Needs new tables, probably event history in ForgeDB. |
| **Logbook** | Trip history and a gear-life timeline (MyGear Concept 3) |
| **Data** | Shawn's new data plan: importing, a shared gear catalogue |
| **Later model work** | Trip snapshots (so past trips don't change), use-up tracking, storage locations (bins, shelves), required-gear checks ("no navigation on this trip"), vocabulary namespacing if a second ForgeDB app shares the project, a vocabulary admin screen |
| **Loop template** | Pull the shared loop out of ForgeDB, Campsites and GearForge once all three exist |

## 13. Tests

**pgTAP** for everything in `gear` and the vocabulary:

| Area | Test |
|---|---|
| Isolation | Pat can't read Sam's `profile_setting`, and gets no rows from `list_contents` or `list_weight` on Sam's trip. `anon` gets nothing from `gear`. |
| Settings | Your own row only. A bad `weight_unit` is rejected. No delete. |
| Saving an item | `save_item` writes the name, type and values in one transaction: a bad value keeps nothing of the save. Another household's item and `anon` are refused. |
| Contents | For a fixture trip (kit inside a kit, a trip-only override, a quantity of 2, a worn item, a consumable item, an unweighed item, an item in two kits): the exact rows, quantities, `via_collection_id`, paths (as ForgeDB returns them) and flags. |
| Override | An item in a kit and added directly to the trip appears once, with the trip's quantity and worn setting. |
| Totals | `list_weight` matches hand-computed totals for the fixture, including a worn consumable counting as worn only, and `unweighed_count`. |
| Check-off | Ticking on trip A doesn't change trip B's `checked_count` when both use the same kit. |
| Vocabulary | Every type and trait in section 5 exists with the right `data_type` and unit. Re-running the migration changes nothing. |
| No `public` | GearForge's migrations create nothing in `public` (a catalog query, plus a Verify grep). |

**The app** has no unit test suite in v1. That follows MyGear's "app tests on hold" decision, which still stands. The app gate (lint, types, build, console check) and Shawn's QC in the review app cover it. Each task's Verify may use a Playwright script for a specific check, as Campsites' `scroll-check.mjs` does.

## 14. Done means

- The gate passes on the loop server from a clean stack, and every task was `RATIFIED`.
- The ForgeDB files diff clean against their tags, and ForgeDB's own tests pass inside GearForge.
- Every row of section 13 has a test.
- The greps return nothing: no objects in `public`, no private details.
- Shawn has clicked through every QC list in the review app: sign up, set up, add gear, build two kits, plan a trip, tick it off, and check the weights in both unit systems.
- The README says which ForgeDB version is in use and how to run it locally.

## 15. Left to the builder

- Component structure, routes and state management (plain React and supabase-js; add no state library unless a task needs one).
- Exact SQL bodies.
- Migration boundaries and file names (following the conventions).
- Seed details beyond section 10.
- Exact task boundaries in `task.md`.
