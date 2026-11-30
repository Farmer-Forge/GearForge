# GearForge: storage locations (design)

- Date: 2026-11-28
- Status: **approved by Shawn, 2026-11-28** ("build both your recommendations are good"): both the Location picker with a Location column, and a Locations page; GearForge-only, on ForgeDB's existing item-to-collection link. Every call below that isn't his is marked **(the planner's call)**.
- Piece 2 of 5 of the gear record extensions (tongs `TODO.md`). Builds on Task 15 (v1.3, `main` `112e5e0`).
- Built by: GearForge's loop, as Task 16 (v1.4), architect → adversary → `doloop.sh`. The planner merges.

## 1. What and why

Shawn keeps gear in nested places (Garage › Shelf 2 › Blue bin) and wants two answers: **where is this piece of gear?** and **what is in this place?** Each item has at most one location.

ForgeDB was built for this: a collection is "a place, a container, a list", collections nest through `parent_collection_id` (with ForgeDB's own cycle and same-household checks, and children moving up when a parent is deleted), and `forge.item_collection` is the generic item-in-collection link that kits and trips already use. So a location is a collection of a new type `location`, and an item's location is one `item_collection` row. **No ForgeDB change** (no column on `forge.item`, unlike the 2026-11-27 draft).

## 2. Goals, non-goals, anti-goals

**Goals**
- A **Locations** page (`/locations`, in the nav): every location as a nested list, each with the gear in it; add, rename, move (put inside another location, or at the top) and delete locations.
- On the gear form, a **Location** picker with every location by its full path.
- On My gear, a **Location** column with the item's full path.

**Non-goals (later)**
- Sorting or filtering My gear by location.
- Moving gear from the Locations page (it's done on the gear form).
- Counting gear in nested places together (each location lists only what is directly in it).
- Locations on kits or trips, or more than one location per item.
- Sharing locations between households.

**Anti-goals**
- **A location showing up as a kit or a trip,** or a kit or trip in the Locations page or picker.
- **Gear in two places at once** through the app.
- **The delete warning counting a location as a kit or trip** ("It is on 1 kit or trip"): today `countItemEntries` counts every `item_collection` row, so it must count only kits and trips.
- **A ForgeDB change.**
- **Anything else changing:** saving gear, the sort, paging, kits, trips, weights and the detail fields work as before.

## 3. Approaches

- **A. GearForge-only, on `forge.item_collection` (chosen, Shawn 2026-11-28).** One home per item is a GearForge rule, enforced by the function that saves.
- **B. A `location_collection_id` column on `forge.item`** (the 2026-11-27 draft). Rejected: it needs a ForgeDB release, and ForgeDB already has a link for "an item is in a collection".
- **C. A `gear.item_location` table.** Rejected: a parallel table for what `item_collection` already is (db-conventions: "Is there a table for this already?").

## 4. Data

- **Vocabulary:** a collection type `location` ("Location"), added by a GearForge migration like `kit` and `trip`.
- **A location** is a `forge.collection` of type `location` in the person's household. Its parent is null (top level) or another location.
- **An item's location** is one `forge.item_collection` row from the item to a location. If more than one ever exists (only a crafted API call could do it), the app shows the one with the lowest collection id. **(the planner's call)**
- **Writes go through two new `gear` functions,** `security invoker`, like `gear.save_item`, so ForgeDB's RLS decides and the same caller checks run first (suspended, then set up, both `42501`):
  - `gear.save_location(p_name text, p_parent_id int default null, p_location_id int default null) returns int`: adds a location (p_location_id null) or renames and moves one. The name is trimmed, 1 to 60 characters (`22023`). The parent must be a location the caller can see (`22023` otherwise), and a location the caller can't see can't be saved (`22023`). A move into itself or a location inside it is refused by ForgeDB's cycle check (`23514`).
  - `gear.save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id int, p_item_id int default null) returns int`: calls `gear.save_item` (all its checks and behaviour) and then sets the item's location in the same transaction: it removes the item's location links and adds one to p_location_id (none when null). p_location_id must be a location the caller can see (`22023`). The gear form saves with this one call, so a failed location never leaves a half-saved item.
- **Deleting a location** is a direct delete of the collection, like deleting a kit (ForgeDB's policy: household admins and owners). The gear in it keeps no location (the link cascades); locations inside it move up a level (ForgeDB's reparent trigger).
- **Not enforced in the database (the planner's call):** a client writing to `forge.collection` or `forge.item_collection` directly could give a kit a location as its parent, or an item a second location, in their own household. The app never does; the app's reads stay deterministic (lowest id). A trigger on ForgeDB's tables would be GearForge code inside ForgeDB's objects, which ADR 0002 keeps out.

## 5. Behaviour

**Nav:** Gear, Kits, Trips, **Locations**, Profile (then Admin for admins).

**Locations page (`/locations`):**
- Page header "Locations".
- An add form (a card): **Name**, and **Inside** (a select: "Top level" then every location by path), and an **Add location** button. After adding, the form clears and the new location shows in the list.
- The list: top-level locations by name, each with the gear directly in it (active items only, by name, each a link to its gear page), then the locations inside it, indented one step per level, by name. Each location's row shows its name, how many items are directly in it, and three buttons: **Rename** (inline: a name field, Save, Cancel), **Move** (inline: an "Inside" select without itself and the locations inside it, Save, Cancel), and **Delete**.
- **Delete** asks first (ConfirmDialog): "Delete Blue bin? The 3 items in it will have no location, and the locations inside it move up a level." (wording adapts: no items, no locations inside). It counts all the gear in it, archived too, since archived gear keeps its location and loses it here as well.
- An **Inside** choice that has since been deleted reads as the top level. **(the planner's call, plan review)**
- Same-named locations side by side are allowed. **(the planner's call, plan review, D64)**
- No locations yet: an empty state, "No locations yet.", "Add where you keep gear, like Garage, then Shelf 2 inside it."
- Errors show in an Alert; ForgeDB's cycle refusal shows "A location can't go inside itself or a location inside it."

**Gear form:** a **Location** select right after Name: "—" (no location), then every location by path ("Garage › Shelf 2 › Blue bin"), sorted by path. Help: "Where it's kept. Add locations on the Locations page." Saving uses `gear.save_item_with_location`. A new item starts with no location.

**My gear:** a **Location** column after Brand, showing the item's path, "—" for none. Not sortable.

**Paths:** location names joined with " › ", top level first. Sorted with the same `localeCompare(…, 'en', { sensitivity: 'base' })` rule as the sort.

**Delete warning on gear:** "It is on N kits or trips" counts only kits and trips.

## 6. Glossary

`CONTEXT.md` gains **location**: a place gear is kept (a garage, a shelf, a bin); locations nest; each item has at most one. **(the planner's call)** One word everywhere in the UI: "location", never "place" or "storage" as a noun on its own.

## 7. Where it lands

- **Migration** `supabase/migrations/20261128000100_create_locations.sql`: the `location` collection type and the two functions.
- **Tests (pgTAP)** `supabase/tests/02000_locations.test.sql`: the vocabulary row; save_location (add, rename, move, parent checks, a cycle refused, another household's location refused, name limits, suspended and not set up refused, anon refused); save_item_with_location (sets, changes, clears, never two homes, a non-location refused with nothing saved, another household's location refused, save_item's own refusals still apply); deleting a location leaves its gear with no location and moves its children up.
- **App:** `src/lib/locations.ts` (load, paths, add/rename/move/delete), `src/lib/vocabulary.ts` (the location type id), `src/lib/items.ts` (save with location, kit-and-trip count), `src/pages/locations/LocationsPage.tsx` (new), `src/App.tsx` (route), `src/components/ui/Nav.tsx` (link), `src/pages/gear/ItemFormPage.tsx` (picker), `src/pages/gear/GearListPage.tsx` (column), `docs/superpowers/Design.md` (Nav links, the location tree), `CONTEXT.md`.
- **Browser checks:** a new locations check (as Pat, with Sam for isolation): build a three-level tree, rename, move, a refused move into its own child, set an item's location from the form and see it in My gear and on the Locations page, change and clear it, delete a location and see its gear lose its location and its children move up, the delete warning counting only kits and trips, Sam seeing none of Pat's locations; and the earlier gear, paging and sort checks still pass.
- **Not changed:** ForgeDB, the seed, `gear.save_item`, kits and trips pages.
- **Earlier checks:** Task 15's details check asserts the gear form's exact field list, which gains Location, so it isn't rerun (like v1.1's admin check, D48); the new check asserts the new list.

## 8. Left to the builder (plan)

- Component and file names, the exact indentation markup, test numbering.
- Whether the tree loads in one query or two.
