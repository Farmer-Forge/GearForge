# GearForge: starter choices for Locations and Maintenance

Owner's note 3 (`~/tongs/threads/2026-12-25-gearforge-owner-walkthrough.md`: "location and maintaince both need seed data") and his go: "run with the seed data for locations and maintenance". Built by Lisa on branch `starter-choices`, not through the loop. No database change.

## The idea

Both pages start empty for a new person. Like the ready-made kits, they get typical entries to tick. What is ticked becomes the person's own, to rename, change or delete.

1. **Locations: Common places.** Garage, Basement, Gear closet, Shed, Vehicle, Camper or RV, Attic, Storage unit, most with a few places inside (Shelves, Roof box). Nothing is ticked at first. An inner place brings its outer one. A place they have (same name, same parent, case ignored) is shown as theirs and never added twice.
2. **Maintenance: Suggested care.** About 25 typical tasks, each with an interval and short instructions, offered only for active gear the person owns (not still needed, not shared from someone else). All are ticked at first.
   - Most are for a gear type and become the type's default, so they cover gear added later.
   - Where a type is too wide (every bandage is First aid), a suggestion names library items, and each such item gets its own task. The first aid kit also matches gear typed in by hand whose name has "first aid kit".
   - A suggestion they have (same title, same type or item, in that household) isn't offered.
   - Adding is one save: all or none.
3. Each panel opens by itself while the page has nothing, and waits behind a button after.

## Calls made here

- **The lists live in the app's code,** not in the database: no migration on the shared project, and a wording fix is an ordinary deploy. The cost: an admin can't edit them in Admin. Moving them to the library tables later changes nothing for people, because what they added is their own.
- **A purchase date counts.** Due dates count from the purchase date when there is one, as they do for any care task, so an old item can be overdue at once. The panel says so.
- The care is general advice and says to follow the maker's instructions where they differ.
- **A suggested task goes to the household of the gear it covers,** so a type's default is one task per household with gear of that type. (The care form still uses the person's default household: a known open item.)

## Checks

Lint, typecheck, build; the app check on Ralph. On a scratch stack, in a browser at 1440 and 390: both panels as a person with gear and none of these, with some, and with no gear; add, no duplicates on a second try, a failure half way; every type and library key in the list exists; no sideways scroll; no console errors.

## Out of scope

Suggested places per item, editing the lists in Admin, reminders by email, care for whole kits.
