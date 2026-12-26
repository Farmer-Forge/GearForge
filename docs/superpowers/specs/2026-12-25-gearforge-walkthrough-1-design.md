# GearForge walk-through, round 1: sort by type, menu titles off, a real front page

Owner's notes 2, 4 and 7 (`~/tongs/threads/2026-12-25-gearforge-owner-walkthrough.md`), and his go: "run with what you have". Small, display only, no database change. Lisa builds it herself on branch `walkthrough-1`, not through the loop.

## What changes

1. **My gear opens sorted by type, A to Z,** then by name inside a type. Gear with no type stays last, as the Type sort does today.
   - `gearFilter.ts`: the default sort is `type`. An address without `sort` means type; a name sort is written as `sort=name`. An item's Previous and Next follow the same order.
2. **The page title goes from the eight menu pages:** My gear, Kits, Trips, Locations, Maintenance, Logbook, Profile, Admin. Their h1 stays for screen readers (`MenuTitle.tsx`, `sr-only`). Pages without a menu button keep their titles.
   - Actions move to the right end of the first row of controls: Add item beside the search; Ready-made kits and New kit, and New trip, beside Show archived; the logbook's count and Download CSV beside its search.
   - With nothing to list, Add item, New kit and New trip are in the empty state.
3. **The signed-out front page** gets a headline, a description, four short cards on what Gear does, and Create account as the main button (again at the end of the page). A line says the beta is invite-only and an invite link is needed to finish setting up. That line goes at the soft launch.

`Design.md` gets the menu-title rule.

## Checks

- Lint, typecheck, build; the repo's app check on Ralph.
- In a browser, as Pat, at 1440 and 390: the type order on My gear; `sort=name` works and survives a visit to an item and back; no visible title and exactly one h1 on each menu page; every moved action is there and works; no sideways scroll; no console errors. As a user with no gear: the empty states. Signed out: the front page and its links.

## Out of scope

- Seed data for Locations and Maintenance (note 3, a later round); subscriptions; screenshots on the front page; opening sign-up without an invite.
- Deploying: merging GearForge's `main` goes live, so it waits for the owner's look at the preview.
