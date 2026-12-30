# ForgeDB database conventions

Loop instructions for every step that writes SQL: a migration, a seed, a function, a policy, or a pgTAP test.

**Why this file exists:** a database outlives every app built on it, and unattended loop passes drift unless the rules are written down. These are the Forge's naming and design rules for Postgres/Supabase, adapted to this model.
- The design spec for this repo (`docs/superpowers/specs/`, once it is copied in) wins wherever it is more specific than this file.
- When a rule isn't obvious, the reason is given.
- If you think a rule should be broken, stop and log `BLOCKED:` for Shawn. Never break it quietly.

## The model (what you are extending)

ForgeDB tracks **physical things owned by groups of people: what they have, where it is, how it's grouped, and whether it's been checked.** It is generic. Only the vocabulary loaded on top of it is domain-specific.

```
auth.users ─ public.profile ─< public.profile_app     (profile 1:1 auth.users; profile_app: which apps a person uses)
forge.household ─< household_member >─ profile       profile_setting: a profile's default household

type ─< type_trait >─ trait ─< trait_option          vocabulary: global to the project
collection_type

household ─< item ─< item_type >─ type               an item is owned by a household
              item ─< item_trait >─ trait
household ─< collection >─ collection_type           a collection is owned by a household
              collection ─< collection_trait >─ trait
              item_collection:   item <-> collection             (an item is IN a collection)
              collection_member: collection <-> collection       (a collection is IN a collection)
              collection.parent_collection_id                    (where a collection physically is)
              collection_share:  collection -> profile           (sharing, viewer or editor)
              collection_check:  collection x item               (checked off, per collection being checked)
```

**The pattern is a thing plus a thing type.** An item type or collection type is a class: it says which traits an item or collection can carry. Types and traits are vocabulary (any signed-in user reads them, only an app admin writes them). Items and collections belong to a household, and what a household member can do is decided by their role.

**Database names are generic.** Words that belong to an app (gear, trip, bag, tent, stove) never appear in a migration, not even in a comment. Apps load their own vocabulary as data. Nothing here is for recipes, tasks or contacts: traits give flexibility inside this domain, not a way to rebuild Postgres inside Postgres.

## Before writing SQL

- [ ] Is there a table for this already? Extend it (a column, or a row of vocabulary data) instead of making a parallel table.
- [ ] Is it a kind of thing that code or admins branch on? Then it is a row in a `type`-style table, not a new table.
- [ ] Which schema is it for? **`public`** holds only `profile` (Supabase's shared identity) and `profile_app` (which apps each person uses). **`forge`** holds the model. **`forge_private`** holds helper functions the API must not reach.
- [ ] Who may read it and who may write it? Write the policy together with the table, never later.

## Names

- [ ] **Case and keywords:** names are `snake_case`; SQL keywords are lowercase.
- [ ] **Table names are singular:** `item`, `collection`, `household_member`. *Why:* a row is one thing, and singular names read the same in a foreign key (`item_id`).
- [ ] **Child and link tables carry the parent's name first:** `item_trait`, `collection_share`, `household_member`.
- [ ] **Primary key:** `id int generated always as identity primary key`.
  - **Exception:** `public.profile.id` is a `uuid` that references `auth.users` (`on delete cascade`). The only other uuids are columns that reference it.
  - *Why:* use a uuid only when we have to.
- [ ] **Junction tables use a composite primary key** of their two foreign keys (`item_collection (item_id, collection_id)`). No surrogate `id`.
- [ ] **Foreign key columns are the referenced table's full singular name plus `_id`:** `household_id`, `collection_type_id`, `trait_id`.
  - Never a short form such as `parent_id` or `type`. A self-reference says which role it plays: `parent_collection_id`, and `parent_collection_id` / `child_collection_id` in a link table.
  - *Why:* the column then says exactly which table it points at.
- [ ] **Owner column:** tables are owned by a household, not a user: `household_id int not null references forge.household`, with an index `<table>_household_id_idx`. `household_id` can never change on `item` or `collection`.
- [ ] **Audit columns** (`created_by`, `updated_by`, `added_by`, `shared_by`, `invited_by`, `checked_by`) are `uuid references public.profile on delete set null`. A trigger sets them from `auth.uid()` and overrides whatever the client sent whenever `auth.uid()` is not null; seeds and the service role run with a null `auth.uid()` and may supply their own.
- [ ] **Booleans start with `is_` or `has_`:** `is_active`, `is_required`, `is_admin`.
- [ ] **Timestamps and dates:** `_at` means `timestamptz` (`created_at`, `checked_at`), and `_date` means `date`.
- [ ] **Units:** `trait.unit` is display text and values are stored as the user entered them. There is no "always metric" rule for user-defined traits.
- [ ] **Small fixed sets that only code branches on are `text` plus `check (col in (…))`:** `role`, `data_type`. Don't create Postgres enum types.
- [ ] **Indexes:** `<table>_<cols>_idx`. Index every foreign key, plus the columns the recursive walks use (`collection(parent_collection_id)`, `collection_member(child_collection_id)`, `item_collection(collection_id)`).
- [ ] **Triggers:** `<table>_<purpose>`, for example `item_touch_updated_at`, `collection_validate`. The one trigger on `auth.users` is `forge_auth_user_create_profile`.
- [ ] **Constraints are left to Postgres to name** (`item_pkey`, `item_household_id_fkey`, `trait_data_type_check`). Don't hand-name them.
- [ ] **Functions:** named verb first, `snake_case` (`ensure_profile()`, `create_household()`, `is_household_member()`), with parameters prefixed `p_` and typed `p_household_id int`.
- [ ] **Names that belong to someone else:** never use `on_auth_user_created`, `handle_new_user` or `public.is_admin`. Another app in the same Supabase project owns them.
- [ ] **RLS policy names are plain-English sentences:** "members read their household's items", "only admins write vocabulary".
- [ ] **Migration files:** `supabase/migrations/<YYYYMMDDHHMMSS>_<verb>_<thing>.sql`, for example `20261109120000_create_household.sql`. One migration per logical change.

## Vocabulary (types, traits, collection types)

- [ ] **Refer to vocabulary by `key`, never `id`,** in seeds, tests and function parameters (`p_type_key`). *Why:* ids change after a reset and a re-seed; keys don't.
- [ ] **`key` is unique, lowercase `^[a-z][a-z0-9_]*$`, and never changes once created:** it is left out of the column grant.
- [ ] **Vocabulary rows are global to the project.** Any authenticated user reads them; only `forge_private.is_app_admin()` writes them.
- [ ] **Deleting vocabulary that is in use is blocked** (`type_id`, `trait_id`, `collection_type_id` foreign keys block). A `trait_option` in use can't be deleted, and a trait's `data_type` can't change once values exist.

## Every table

- [ ] **`created_at timestamptz not null default now()`** on every table, except `public.profile_app`, whose `first_used_at` does that job.
- [ ] **`updated_at timestamptz not null default now()`** plus a `<table>_touch_updated_at` trigger on every user-edited table: `profile`, `household`, `item`, `collection`, `item_trait`, `collection_trait`.
- [ ] **RLS enabled on every table**, no exceptions, with `authenticated` policies only. `anon` gets nothing. `public.profile_app` has no policies on purpose: no API role reads or writes it.
- [ ] **Every foreign key has a comment** saying why it cascades, blocks or unlinks:
  - **cascade** when the child means nothing without its parent (`item` → `item_trait`, `household` → `item`);
  - **block** when the parent is shared vocabulary that must not vanish under its users;
  - **set null** for audit columns, so deleting an account never deletes data.
- [ ] **Columns users may not change** (`key`, `household_id`, audit columns, `profile.is_admin`) are kept out of `grant update (…)`. Read access to a column a user mustn't see (`is_admin`) is left out of the column grant too.
- [ ] **Grants are explicit.** `public` tables get Supabase's default grants, so `public.profile` revokes everything from `anon` and then grants only the listed columns to `authenticated`, and `public.profile_app` grants `anon` and `authenticated` nothing. `forge` gives `usage` to `authenticated` and `service_role`, nothing to `anon`. `forge_private` gives `usage` and `execute` to `authenticated` (RLS policies run as the caller) and is never in `[api] schemas`, so the API can't call it.

## Functions and access

- [ ] **Every function sets `set search_path = ''`** and schema-qualifies every name it uses (`forge.item`, `auth.uid()`, `pg_catalog.now()` where it matters).
- [ ] **`execute` is revoked from `public`, then granted** to `authenticated` only where the API needs it.
- [ ] **Every `security definer` function begins with an explicit authorization check,** before it reads or writes anything. *Why:* definer functions run as their owner, so the check is the only thing standing between the caller and every row. `ensure_profile()`, `create_household()` and `collection_contents()` are definer functions that ordinary users call. The one kind that needs no check is a function no API role may execute (a trigger function, or `forge_private.record_app_use()`): it says so in a comment, and a test holds it to it.
- [ ] **Policy helpers** live in `forge_private`, are `security definer` and `stable`, and answer one question each (`is_household_member`, `can_read_collection`, `can_check_collection`, `can_read_item`, `can_see_profile`, `is_app_admin`). Check household membership first, so the common case skips recursion.
- [ ] **Triggers that judge other rows are `security definer`** (the same-household checks), so they see the real rows, not only what the caller's RLS lets them see.
- [ ] **Two writers racing must not be able to break a rule:** take `pg_advisory_xact_lock` on the household before a check that spans rows (cycles), and lock the household row before the last-owner check.
- [ ] **Deletes must work for multi-row and cascaded deletes.** A `before delete` trigger that updates sibling rows can fail with "tuple to be deleted was already modified by an operation triggered by the current command". Test a parent and child deleted in one statement, and a household deleted with nested collections.

## Migrations

- [ ] **Migrations apply cleanly to an empty Supabase database and to one that already has `auth.users` rows.** A migration that adds a table to existing data backfills it, idempotently.
- [ ] **Additive only once a release is tagged:** after that, add a new migration and never edit an old one. Before the first tag, migrations may be edited freely.
- [ ] **No private details** in `supabase/`, `docs/` or the README: no machine names, IP addresses, project refs, keys or passwords.
- [ ] **Never touch `supabase/config.toml`, and never run `supabase link`, `db push` or anything against a hosted project.** The loop refuses to run if the config differs from `main`.

## Seeds

- [ ] **`supabase/seed.sql` is local only and safe to re-run.**
- [ ] **Refer to vocabulary by `key`.**
- [ ] **Users use reserved `.test` emails and no real passwords.** GoTrue's token columns (`confirmation_token`, `recovery_token`, `email_change_token_new`, `email_change`, and the rest) are `''`, never NULL, or sign-in breaks.
- [ ] Nothing creates households at sign-up. Seed users get theirs by calling the same logic as `ensure_profile()`.

## Tests (pgTAP)

- [ ] **Tests live in `supabase/tests/`** and run with `supabase test db`. A test file is `*.test.sql`.
- [ ] **Each file builds its own fixtures inside a transaction and rolls back:** `begin; select plan(n); … select * from finish(); rollback;`. Nothing a test creates may survive it.
- [ ] **Switch users with the test helpers,** never by hand-rolling `set local role`:
  `tests.create_user(email)`, `tests.authenticate_as(user_id)`, `tests.authenticate_as_anon()`, `tests.authenticate_as_service_role()`, `tests.clear_authentication()`. Call `clear_authentication()` before `finish()`.
  - The helpers live in `supabase/tests/00000_test_helpers.test.sql`, **never in `supabase/migrations/`**, so they can never reach production. They need no outside package.
  - That file runs first, commits, and proves its own functions exist; later files rely on them. It is proved to work by `00010_test_helpers_work.test.sql`.
- [ ] **A rule and the test that attacks it land together.** Every access rule gets an attack test as the unprivileged user, not only a happy-path test. Examples: link another household's id into your collection, set your own `is_admin`, forge a `created_by`, call a `forge_private` function through the API.
- [ ] **Never edit or remove an existing test to get a pass, and never weaken an assertion.** If you believe a test is wrong, log `BLOCKED:` for Shawn.
- [ ] **Tests don't depend on the order of ids or on seed data.** Look vocabulary up by `key`.

## Self-check before marking a SQL step done

- [ ] No table name is plural, and no foreign key column is a short form (`parent_id`, `group_id`).
- [ ] Every table has a household owner (or is `profile`, `profile_app` or vocabulary), `created_at` (`profile_app` has `first_used_at` instead), RLS enabled and its policies (none on `profile_app`); user-edited tables also have `updated_at` and the touch trigger.
- [ ] Every boolean starts with `is_` or `has_`, and every timestamp ends in `_at`.
- [ ] Every foreign key has a comment saying why it cascades, blocks or unlinks.
- [ ] Every function sets `search_path = ''`, qualifies its names, has `execute` revoked from `public`, and (if `security definer`) starts with an authorization check, or is one no API role may execute.
- [ ] Vocabulary is referred to by `key` in seeds, tests and parameters.
- [ ] The attack test for each new rule exists and was run as the unprivileged user.
- [ ] No existing test was edited, weakened or removed.
- [ ] No app words, and no private details, anywhere in `supabase/`.
- [ ] `supabase/config.toml` is untouched, and nothing was run against a hosted project.

---

## GearForge additions

Everything above is copied from ForgeDB `v0.3.0` and applies here unchanged. GearForge adds four rules:

- **The `gear` schema holds everything GearForge-specific.** It's in `[api] schemas`, with `usage` for `authenticated` and `service_role` only. Tables and functions there follow every rule above: singular names, RLS on, `search_path = ''`, commented and indexed foreign keys, server-side times.
- **Nothing in `public`.** GearForge shares a hosted project with other apps (ADR 0003). The only `public` objects it uses are ForgeDB's `public.profile` and `public.profile_app`.
- **ForgeDB files are never edited.** Every file in `supabase/migrations/` and `supabase/tests/` that came from a ForgeDB tag stays byte-identical to that tag. A change the model needs goes into ForgeDB as a new release (ADR 0002).
- **Migration order:** a GearForge migration sorts after every ForgeDB migration it uses. Up to v0.2.1 ForgeDB's files all came first; from v0.3.0 they are named later than GearForge's older ones, because the shared hosted project refuses a version older than its newest.

### Self-check additions for `gear` SQL

- [ ] The object is in `gear`, not `public` or `forge`.
- [ ] No ForgeDB file was changed (`git diff` against the tag shows nothing for those files).
