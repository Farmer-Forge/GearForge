# GearForge

A private, text-first gear list and trip packing planner for long-distance paddlers and backpackers. You keep your gear, group it into kits, and plan trips from those kits, with check-off and weights (total, base, worn and consumable).

GearForge is the first app built on [ForgeDB](https://github.com/Farmer-Forge/ForgeDB), the Farmer-Forge item model. It is built by a Ralph loop: one reviewed pull request per task, with a database gate, an app gate and a ratify step.

- Design spec: `docs/superpowers/specs/2026-11-15-gearforge-design.md`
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
