# GearForge: library admin, ready-made kit admin, and running setup again (design)

- Date: 2026-12-20
- Status: **approved by the Codex gate, 2026-12-20** (round 1: 3 Med, 1 Low, all fixed; round 2: `CODEX: APPROVE` with 1 Low, the empty-small-kit test, added after). Every **(the planner's call)** was accepted. Shawn approved it on 2026-12-20. Built by GearForge's loop as plan v1.10.
- Inputs: Shawn's answers on 2026-12-20 (each marked **(Shawn)** below).
- Builds on GearForge `main` `455bca5` (v1.9 plus #53, 920 tests). The v1.9 spec, `docs/superpowers/specs/2026-12-15-gearforge-library-and-kits-design.md`, still holds everything this one doesn't change.
- Working name: **v1.10**. The planner may renumber it.

## 1. What and why

**The shared library has to grow (Shawn).** The v1.9 library (199 items, 16 ready-made kits) "looks really good", but Shawn will need to add to it. Today the only way to change it is a new migration. v1.9 deferred an admin screen to piece 2.

**Running setup again helps the development cycle (Shawn).** The loop Shawn wants is: add an item, put it in a ready-made kit, then go through first-time setup again as a new person would and see it there.

## 2. Goals, non-goals, anti-goals

**Goals**
- Admins add, change, retire and restore **library items** in the app **(Shawn: "items and kits")**.
- Admins make and change **ready-made kits**: their details, and which library items they hold, how many, and whether each is worn **(Shawn)**.
- **Admins can start over:** their household is deleted, and they go through first-time setup from an empty account **(Shawn: "start over for admins"; "yes delete the old household")**.
- **Everyone can run setup again on top** of what they have. Nothing is deleted **(Shawn: "run on top for users")**.

**Non-goals (later)**
- Editing small kits inside kits (Fuel bag inside Cook kit). They stay migration-only and are shown read-only **(Shawn: "nested small kits later")**.
- Keeping what admins add across a local reset, for example exporting the library to a migration. The loop server's review data may be wiped this time **(Shawn: "we will add something on the next")**.
- Submissions and moderation (piece 2, as v1.9 section 11 says).
- Several types per item (the TODO item "Types are multi-select"): it gets its own spec. A library item keeps one type here.
- Deleting library rows. Retiring stays the only way out, as in v1.9.
- Switching between households, or keeping old households.

**Anti-goals**
- **An ordinary user can delete their data.** Start over is admin-only and is checked on the server, not just hidden in the page.
- **Start over reaches someone else's data.** It refuses whenever anyone else shares the household.
- **The library is written around the admin check.** Every write goes through an admin-checked function. No table gets an insert, update or delete grant, or a policy, for `authenticated`. v1.9's rule, "nobody writes them through the API", still holds for direct table writes.
- **Weights that lie.** v1.9's rules stay. A typical weight is still shown as typical, and an admin's change to a typical weight shows on everyone's gear that came from that item. That's v1.9's design ("copy at creation" was rejected), and the admin form says so.

## 3. Constraints

- ForgeDB's `forge` objects are byte copies and are never edited. Everything new goes in `gear` (and `forge_private` only if it's ForgeDB's own). The conventions test, `01000_gear_conventions`, must still pass.
- **No migration may reach the hosted database before Stage A's live push** (the shared project's Stage A plan, Task 6). outdoor-db pins GearForge at `455bca5`. The code can be planned and built on `main` before then, but outdoor-db picks this version up only through its own later re-pin. The multi-select types work is in the same position.
- New migrations are timestamp-named, as in GearForge today.
- Admin means `forge_private.is_app_admin()`. Every admin function also refuses a suspended caller (`gear.is_caller_suspended()`), as the existing admin functions do. Both refusals are `42501`.
- Merging needs the Codex gate.

## 4. Approaches

**How admins change the library.** The choice was admin-checked `security definer` functions, as Admin → Gear types already uses (`gear.admin_add_type`). The page writing to the tables directly under admin-only policies was rejected: it splits validation between the page and the policies, and it breaks v1.9's "no API writes" rule.

**What the admin screen covers (Shawn picked B).** The options were:
- **A.** Items only.
- **B.** Items plus what's in each ready-made kit.

A was rejected because the wizard only shows items that are in a ready-made kit. Shawn's test loop would stop at "put it in a kit".

**How Start over works (Shawn picked "delete the old household").** The options were:
- **Wipe table by table.** Rejected: too much code across ForgeDB's tables.
- **Make a fresh household and keep the old one.** This was Shawn's first pick, then dropped. ForgeDB requires a household to keep an owner, so the admin would stay a member, and every page shows all of a person's households. Their old gear would still show.
- **Keep the old household, and change every page to show only the default household.** Rejected: it touches most of the app, and any page that's missed leaks old data.
- **Delete the household (picked).** ForgeDB's foreign keys already cascade a household's gear, lists, care tasks, events, photo rows, sources and needs. Photo files live in Storage and are removed by the app first.

## 5. Library items (admin)

**Admin → Library items** (`/admin/library`), linked from the Admin page next to "Gear types":
- **The list:** every library item, active and retired. It shows the name, the type, the typical weight in the admin's own unit, consumable or not, active or retired, how many ready-made kits it's in, and how many people's gear came from it. Those are counts only, never whose gear. Search by name, filter by type, and a "Show retired" checkbox (off by default), as on My gear.
- **Add item:** name, type (from `forge.type`), typical weight (entered in the admin's unit, stored in grams), and consumable.
  - The key comes from the name, the way `gear.admin_add_type` makes one, and never changes.
  - The new item shows straight away in Add item's library search for everyone. It reaches the wizard once it's in a ready-made kit.
- **Edit item:** the same fields. The key stays.
  - The form says how many people's gear uses this typical weight. Changing the weight changes what their gear shows.
  - Changing the name or the type doesn't rename or retype anyone's gear: their gear keeps its own name and type. A new type only changes which of a person's gear the wizard offers for it.
- **Retire / Restore.** Retiring takes the item out of Add item's search and out of every ready-made kit's copy (v1.9 already drops retired items there). Gear that came from it keeps its typical weight (v1.9). Restore brings it back.

**Rules (the planner's call where marked):**
- **Names:** 1 to 60 characters after trimming. Unique ignoring case. Enforced by a unique index on `lower(btrim(name))` in `gear`, which is app-owned, so two admins racing can't both win. The function turns a clash into `23505` naming the clashing item. The migration that adds the index fails loudly if v1.9's rows already clash; the planner checks that first **(the planner's call)**.
- **Typical weight:** more than 0, and at most 1,000,000 g. That's the limit `gear.create_kits_from_templates` already uses for weights.
- **A taken key** (from a retired item, say) is refused with `23505`, like types. Retired items keep their keys, so the admin restores the old item instead.
- **Every write** updates `updated_at` through the existing touch trigger.
- **Later migrations:** library migrations insert by key and skip keys that exist (`on conflict do nothing`). Until the next version settles how admin additions are kept, a migration that adds a key an admin already made skips it silently. Library migrations in the meantime check for that first **(the planner's call)**.

## 6. Ready-made kits (admin)

**Admin → Ready-made kits** (`/admin/kits`):
- **The list:** every ready-made kit, grouped by group name, in the wizard's order (`sort_order`, then id). Active and retired, with the item count. Small kits inside each one are shown read-only ("Inside: Fuel bag"), marked as set up by migration.
- **New kit:** name, description, group (choose an existing group or type a new one), and "always gets its own gear" (`is_always_separate`). A new kit goes last in its group **(the planner's call)**. It starts with no items. The wizard offers a kit only when **it, or one of its active small kits, holds at least one active library item**. A retired small kit, or one with no active items, doesn't count. So a kit whose only content is a retired small kit isn't offered. The wizard has no such filter today, so this is new **(the planner's call)**.
- **The kit editor:**
  - Change the details, or retire or restore the kit.
  - **Add a library item** by searching the active items, reusing Add item's library search.
  - Set each line's **quantity** (1 to 99) and **worn**. **Remove** a line. A new line goes last.
  - **Order:** moving a line up or down is in scope, because the order is what the wizard shows **(the planner's call)**. Reordering kits within a group is not.
  - A retired item still on a kit shows as "Retired: left out of copies".
- **Keys:** a new kit's key comes from its name the same way as an item's, and never changes. Renaming changes only the name. A taken key is refused with `23505`, so the admin restores the retired kit instead.
- **Rules:** a kit name is 1 to 60 characters, unique ignoring case, enforced the same way as item names (a unique index on `lower(btrim(name))`, with clashes turned into `23505`). A description is 1 to 300. A group is 1 to 40. The same library item appears at most once per kit (the existing primary key). A refusal is `22023` or `23505`, with a message the page shows.
- Retiring a kit that's inside another kit leaves it out of that kit's copy as well. The wizard already reads only active kits. The editor says so on such a kit.

## 7. Running setup again

**Everyone (on top):**
- Profile gets a **"Run setup again"** link. It opens the Welcome screen again, with the person's name and unit filled in.
- "Continue" saves them, as the Profile form does, then goes to Ready-made kits. Kits and gear are added there as usual, and nothing is deleted.
- No invite is needed, because the person is already set up. Today `/setup` sends a set-up person away, so this is a separate route, for example `/setup/again` **(the planner's call)**.

**Admins (Start over):**
- Admins also see **"Start over"** on Profile, in a danger section. It says what goes: the counts of gear, kits, trips, locations and photos in their household. It says what stays: their account, admin rights and display name.
- The button stays disabled until they type **START OVER**.
- **The server function** (`gear.admin_start_over()`, name the planner's call) runs in one transaction. It is admin-only and refuses a suspended caller (`42501`).
- **It refuses (`22023`, with the reason)** when:
  - the caller's default household has any other member;
  - the caller isn't its owner;
  - the caller belongs to any other household. GearForge can't add household members today, so this is a guard, not a flow.
- **Which household:** the function takes no household id. It reads the target only from the caller's `forge.profile_setting.default_household_id`.
- **Locking:** in the same transaction, before its checks, it takes the caller's `ensure_profile` advisory lock (the same key, so a concurrent `ensure_profile()` can't interleave). It then locks the household row (`for update`) and checks membership, the owner role and the other members. The checks and the delete see the same state.
- **If allowed, it:**
  1. deletes the **`forge.household` row itself**, which ForgeDB cascades. It never deletes memberships first: `keep_household_owner()` refuses removing a lone owner while the household exists. Its cascade of the memberships runs after the household row is gone, so the trigger lets it through. `repoint_default_household()` then sets the caller's default to null, because they have no other membership;
  2. deletes the caller's `gear.kit_request` rows, because they name kits that no longer exist;
  3. deletes the caller's `gear.profile_setting` row, so the app treats them as not set up.

  It leaves the caller's `public.profile` row, `is_admin` flag, invites and sign-in alone.
- **Order in the app:**
  1. List the household's photo files and remove them from Storage while the caller is still a member. The storage delete policy needs that.
  2. Call the function.
  3. Forget the browser's kit drafts (`forgetKitDrafts`).
  4. Refresh the account. `forge.ensure_profile()` makes a fresh personal household on the next load, because the caller has no memberships. `RequireAuth` sends them to `/setup`, which an admin passes without an invite. Then Welcome, then Ready-made kits, exactly as for a new person.
- **Failure:**
  - If removing the files fails, stop before the function. Nothing in the database has changed, and trying again removes the rest.
  - If the function fails after the files are gone, the gear is still there with its photos missing, and trying again finishes. It's admin test data, and the page says to try again.
- **On the hosted project it deletes real data.** Shawn will be an admin there (Stage A Task 6). The confirm text and the counts are the guard. There is no undo.

## 8. What must be proved (for the plan's tests)

1. **Every new admin function** refuses a non-admin (`42501`), a suspended admin (`42501`) and `anon` (no execute grant). Direct table writes by `authenticated` to the four library tables still fail.
2. **Library items:** an added item is readable by any signed-in person and found by Add item's search. Name and key clashes and out-of-range weights are refused. A weight edit changes the typical weight shown on existing gear that came from the item. A retired item leaves the search and the copies, and that gear keeps its typical weight.
3. **Kits:** an item added to a kit appears in the wizard's copy of that kit, with its quantity, worn flag and position. Removing or retiring takes it out. A new kit with one item is offered in the wizard, and one with none isn't. A kit whose only content is an active small kit with items is offered, and it stops being offered once that small kit is retired, or once every item in that small kit is retired (an active small kit with no active items). Case-only name clashes and taken keys are refused for kits and items. Renaming keeps the key. Small kits are unchanged by any admin call.
4. **Start over:**
   - It deletes exactly the caller's household and what hangs off it. Another household's gear, lists, events and photos are untouched, row for row.
   - It refuses while another member shares the household.
   - The delete goes through the household row, not the memberships. The test shows `keep_household_owner()` doesn't block it, and that the caller's `forge.profile_setting.default_household_id` is null before the next `ensure_profile()`.
   - Its target comes only from the caller's default household. No argument can point it at another household.
   - Afterwards, `ensure_profile()` returns a new household, the caller isn't set up, and setup (with no invite, as an admin) leads to Ready-made kits.
   - A non-admin calling it is refused, and nothing changes.
5. **Run setup again:** a set-up user can open it, save, reach Ready-made kits, and end with all their old gear and kits plus the new ones.
6. **The app check:** the new pages load with no console errors. The review app shows them, and Start over is shown only to admins.

## 9. Left to the planner

The task split, and whether GearForge's loop builds it or the planner does. The exact function names and signatures. The page layouts within the existing look and feel (`Design.MD`). How the counts are read. The seed: Ada Admin's sample data, if Start over needs something to delete in the review app.
