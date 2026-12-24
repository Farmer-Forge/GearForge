# My gear list: fold same-name rows into one line ("Antihistamine ×3")

Status: approved by the owner (2026-12-23), Codex gate APPROVE (round 2). Plan: `ralphloop/task.md`, Task 31 (v1.11).

## Why

Copying ready-made kits into a person's gear makes one gear row per small kit that holds the item. A first aid kit is a physical bag with its own supplies, so Antihistamine appears three times on `/gear` (Kayak float first aid kit, Kayak race first aid kit, Vehicle first aid kit). Shawn confirmed these are three real bottles: **the data is right, the list is cluttered.** The fix is in how the list shows them, not in what is stored.

The same item in several kits is also by design. The library holds one Antihistamine, in four kits; 60 of the 199 library items are in more than one kit. Nothing here touches the library or the kits.

## Goals

- `/gear` shows rows that are the same thing as one line with a count, "Antihistamine ×3".
- The count line expands to the individual rows, each with its own kit line, link, "Got it" button and badges.
- A person can still tell, from the folded line, which kits the copies are in.

## Non-goals

- No change to stored gear, the library, kits, `item_source`, or any migration or database function.
- No merging or deleting of rows, and no change to "one bottle per first aid kit".
- Kit pages, trip pages, the item page and the library admin pages stay as they are.
- No "Got it" for a whole group at once (one click per bottle, as today).

## Anti-goals (a failure even if it works)

- A folded line that hides gear the person has, or a needed ("Still need") item folded into owned ones so they can't tell which they still have to get.
- Any change to what search, the type chips, Show archived and Still need let through.
- A group of one looking or acting differently from today.

## Approaches considered

- **A. Group by name and type, in the page (chosen).** After the list is filtered and sorted, collect every row with the same key, wherever it sits in the sorted list, into one group placed where its first member sits. No database change; the list is already filtered and sorted in the browser.
- **B. Group by library item** (`item_source.library_item_id`). Stricter, but gear added by hand with the same name would stay separate. Shawn asked for same-name.
- **C. Group in the database.** More work for a list that is small and already loaded whole. No benefit.

## Design (approach A)

**Group key:** the name with case and spaces at the ends ignored, plus the type, plus whether the row is still needed (`isNeeded`). Needed rows never fold into owned ones. (Archived rows fold with active ones, as decided in the conversation; see badge rule.)

**Where:** a new pure function `groupRows(rows: GearItem[]): GearGroup[]` in `src/lib/gearFilter.ts`, called in `GearListPage.tsx` on the result of `filterItems()`. Filtering and sorting are not changed; grouping comes last.

**Order:** a group sits where its first row sits in the sorted list. Members keep the order they have in the sorted list. Sort by any column works because the rows are sorted first. (Sorting by Brand, Location or Weight can put same-name rows apart; they still fold, at the first one's place.)

**The folded line (2 or more rows):**
- Name: the first member's name (in sorted order), then "×N", with a button that expands it. The button is a real `<button>` with `aria-expanded`, reachable by keyboard, with a label such as "Show the 3 Antihistamine".
- Under the name: "in " followed by the distinct kit names of all members, in order, each once.
- Type: the shared type.
- Brand and Location: the value if every row has the same one, else "Varies". A row with none counts as its own value.
- Weight: the total of the rows' weights, shown the way a weight is shown today (typical-weight marker as today). If any row has no weight, the total is of the rows that have one, and the line carries the "no weight" badge.
- Badges: "consumable" if all are; "archived" if all are, else "N archived" when some are; "due" if any is; "no weight" if any has none.

**The expanded rows:** exactly today's row for each member (name link to `/gear/<id>` with the current filter query, its own kit line, "Got it" when needed, its own badges), indented under the folded line.

**A group of one:** exactly today's row.

**Expanded state:** kept in the page's state while the person stays on the page, not in the address. Changing the filter or search keeps open groups open where the group still exists. A group is identified by its key.

**Item page paging:** unchanged. The item page's previous and next still step through the individual rows in the filtered, sorted order (`pageOf()` is not touched), folded or not.

**Empty and loading states:** unchanged.

## Constraints

- Only `src/lib/gearFilter.ts` (the grouping function) and `src/pages/gear/GearListPage.tsx` change, plus the check below. No migration, no generated types change.
- Must keep the app check, lint, typecheck and production build clean, with no console errors.
- Weight and location formatting use the existing helpers (`itemWeight`, `formatMaybeTypical`, `itemLocationPath`).

## Checking it

- A browser check, in the pattern of the earlier tasks' checks, as a person with gear copied from several kits:
  1. `/gear` shows Antihistamine once, "×3", with the three kit names; River map (one row) is unchanged.
  2. Expanding shows three rows, each with one kit; each link opens its own item page.
  3. Search "antihist", the First aid chip and Sort by each column keep the group intact; Still need shows needed rows in their own groups and never mixed with owned ones.
  4. Show archived folds an archived copy with active ones and the line says "1 archived".
  5. A group with different brands shows "Varies".
  6. The database suite and the earlier browser checks give the same results as before.
- Break-tests, as in v1.10: key without the needed flag (needed folds into owned), key without the type, key case-sensitive, group weight not totalled, "Got it" missing in expanded rows, kit line listing a kit twice.

## Left to the builder

The exact wording and look of the expand button and the indent, within the page's existing style (spec the "Got it" and badge classes from the current row). One task is expected: the grouping function with the row UI and the check together.

## Out of scope (later, only if asked)

Group-level "Got it"; grouping on kit and trip pages; a saved open/closed state; merging copies into one item.
