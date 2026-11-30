# GearForge v1.4: architect decisions (2026-11-28)

For `ralphloop/task.md`, Task 16, on the `plan/task-16` branch, revised after plan-adversary round 1 (0 High, 3 Med, 3 Low; `docs/superpowers/specs/2026-11-28-gearforge-v1.4-plan-adversary-r1.md`). Silence counts as yes for every **Default stands** line. Numbering continues from v1.3's file (D44 to D54).

The spec's own decisions (`docs/superpowers/specs/2026-11-28-gearforge-storage-locations-design.md`) are recorded in `task.md` as facts, not repeated here: both the Locations page and the picker with its column (Shawn's pick); GearForge-only, on `forge.item_collection` (Shawn's pick, approach A); at most one location per item; writes through two `security invoker` gear functions; deleting a location like deleting a kit.

**Who decided:** Shawn approved the scope and the approach ("build both your recommendations are good", 2026-11-28), and the planner merges plans and tasks (owner, 2026-11-27). Every line below is the planner's call, for Shawn to check afterwards.

## Must answer before doloop.sh

None. Task 16 changes no grant, policy, auth guard, loop file or infrastructure. Who may do what is ForgeDB's as it stands: household members add and edit collections and links, household admins and owners delete collections, and nobody sees another household's.

## Default stands unless you object

D55: "One location per item" and "a location's parent is a location" are enforced by the app's functions, not by the database (task.md: Task 16 Step 1; spec section 4). A person writing to `forge.collection` or `forge.item_collection` directly could give an item a second location, or put a location inside a kit, in their own household only. The app's reads stay deterministic (the lowest collection id wins). Other: a trigger on ForgeDB's tables, which would be GearForge code inside ForgeDB's objects (ADR 0002).

D56: The Location picker sits right after Name on the gear form, before the standard fields (task.md: Task 16 Step 2, `ItemFormPage.tsx`). Other: its own group at the end, like the detail fields.

D57: My gear's Location column shows the full path ("Garage › Shelf 2 › Blue bin"), after Brand, and isn't sortable (task.md: Task 16 Step 2, `GearListPage.tsx`). Other: only the last name; a sortable column (a spec non-goal).

D58: The Locations page lists only active gear in each location; archived gear keeps its location (the gear form shows it) but isn't listed there, and a location's delete warning counts it too, since it loses its location as well (round 1, F3) (task.md: Task 16 Step 2, `LocationsPage.tsx`). Other: list archived gear with its badge.

D59 (revised after round 1, F6): v1.3's details check (Task 15) is rerun by Task 16 and must fail **exactly one** case, the one asserting the gear form's exact field list, which now has Location after Name; its other 27 cases still save and read the detail fields through the new save call. The locations check asserts the new order. A later task that wants that case back writes a new version under a **new file name** (D48). Other: not rerun at all (the first draft).

D60: The nav order is Gear, Kits, Trips, Locations, Profile (task.md: Task 16 Step 2, `Nav.tsx` and `Design.md`). Other: Locations after Gear.

D61: No seed change (task.md: the Verify's `SEED WEIGHT AND LISTS UNCHANGED`). The review app's Locations page starts empty; the locations check makes and removes its own. Other: seed Pat a small tree, which would ripple into the earlier checks.

D62: The console check's crawl. `/locations` takes one of Pat's 25 pages, so his crawl now ends one item page earlier; Sam's and the admin's crawls still reach every kind of page (task.md: Task 16 Self-Review Notes; the Verify counts `/locations` in all three crawls). Other: raise the crawl budget (a loop file change).

D63: Run with `doloop.sh` (one task), not `chain.sh`; the planner checks the PR (files byte-identical to the plan, own boxes only) and merges it (owner, 2026-11-27).

D64: Two locations with the same name inside the same location (or both at the top level) are allowed, as today (round 1, F5). Every picker shows paths, so only such siblings look alike. Other: refuse a sibling with the same name (a database rule and its tests), or tell them apart in the pickers.
