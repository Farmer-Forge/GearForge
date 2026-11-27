# GearForge: sort My gear by name, type, brand or weight (design)

- Date: 2026-11-26
- Status: **approved by Shawn, 2026-11-26** ("this is the way")
- **Clarified after approval (plan review, 2026-11-26; decisions file D42):** Name descending said both "that order reversed" and "ties keep the load order in both directions", which disagree for two items with the same name. The tie rule wins: same-named items stay in id order both ways.
- Repository copy: private details removed (the planning copy lives outside the repository). The build plan is `ralphloop/task.md`, Task 14, and the calls it makes beyond this spec are in `docs/superpowers/reviews/2026-11-26-architect-decisions.md`.
- Builds on: `docs/superpowers/specs/2026-11-21-gearforge-v1.1-admin-design.md` (v1.1, built, QC passed with PR #23). Its paging (section 5) still holds; this file only changes the order paging walks.
- Built by: GearForge's loop. The plan is a new iteration appended to `ralphloop/task.md` (Task 14), with the same architect → adversary → Shawn flow, run with `doloop.sh`.
- Request: Shawn, 2026-11-26: "on the main gear page I want to be able to sort by gear type", then "a plain re-sort, and the same with Brands and weight".

## 1. What and why

My gear always lists by name. Shawn wants to re-sort it by gear type, brand or weight, to find things. This is a plain re-sort: no headings or grouping per type. The type chips already filter to one type, and they stay as they are.

## 2. Goals, non-goals, anti-goals

**Goals**
- On My gear (`/gear`), the Name, Type, Brand and Weight column headers sort the list.
- Previous / Next on a gear item's page walks the list in the order it was sorted, and the back link returns to the same sort.

**Non-goals (later)**
- Sorting the Kits or Trips lists.
- Sorting by more than one column at once.
- Remembering a sort between visits (it lives in the address only).
- A sortable badges column.
- Grouping or headings per type.

**Anti-goals**
- **Paging that disagrees with the list.** Previous / Next must give exactly the row above / below in the list as sorted.
- **Weight sorted as text.** `1.2 kg` must come after `900 g`.
- A database change of any kind. This is front-end only.

## 3. Approaches

- **Clickable column headers, the sort kept in the address (chosen, Shawn 2026-11-26).** It matches the table that's already there, and the address is how paging already gets the filter (`gearFilter.ts`), so paging gets the sort the same way.
- **A sort drop-down by the search box.** Rejected: another control, when the headers already do the job.
- **Sort kept in page state only.** Rejected: paging reads the list from the address, so it would page in a different order from the list.

## 4. Behaviour

- **Headers.** Name, Type, Brand and Weight are buttons inside their `<th>`. Clicking a column sorts ascending by it: A→Z, or lightest first. Clicking the sorted column again reverses it. Clicking another column sorts that one ascending. The sorted header shows ▲ (ascending) or ▼ (descending) and carries `aria-sort` (`ascending` / `descending`); the others carry none.
- **Default:** Name ascending, the order today (`loadItems()`: by name, then id). The address has no sort parameters in the default.
- **Address:** `sort=type|brand|weight|name` and `desc=1`, next to the existing `type`, `q` and `archived`. `sort` is left out for the default `name`; `desc` is left out when ascending. An unknown `sort` value reads as `name`; any `desc` value other than `1` reads as ascending.
- **What each column sorts by:**
  - Name: the load order (`loadItems()`, by name then id). Descending reverses the names; items with the same name keep their id order (the tie rule below).
  - Type: the type's name as shown (`typeName`), not its key.
  - Brand: `itemText(item, 'brand')`.
  - Weight: grams, `itemWeight(item)`, as a number, whatever unit the person displays.
  - Text compares case-insensitively (`localeCompare` with `sensitivity: 'base'`).
- **Blanks go last in both directions:** no type, an empty brand, no weight.
- **Ties:** rows equal on the sort column keep the load order (name, then id), in both directions. So the order is always fully decided, and paging can rely on it.
- **With the filter:** the type chip, the search and "Show archived" work with any sort; the sort orders what the filter lets through. Changing the filter keeps the sort, and changing the sort keeps the filter.
- **Paging:** `filterQuery()` carries the sort into each item's link, so `/gear/<id>?sort=weight&desc=1` pages heaviest first, and the back link returns to the list sorted the same way. Position "n of N" counts in the sorted order.

## 5. Where it lands

- `src/lib/gearFilter.ts`: `GearFilter` gains the sort column and direction; `readFilter`, `filterParams` and `filterQuery` read and write them; `filterItems` (and so `pageOf`) sorts.
- `src/components/ui/Table.tsx`: `Th` (or a new sortable header next to it) takes an optional sort state and click handler. Headers that aren't sortable stay as they are.
- `src/pages/gear/GearListPage.tsx`: wires the four headers to the filter's sort.
- No migration, no change to `gear` or ForgeDB, no change to `database.types.ts`.

## 6. Tests

The loop's browser checks (as Task 12 did for paging), on Pat's seeded gear:
- each of the four columns, both directions: the row order matches the rule above, blanks last;
- weight orders by grams across units;
- the address gets `sort` / `desc`, and loading that address directly gives the same order;
- from a sorted list, an item's Previous / Next and "n of N" follow the sorted order, and the back link returns to the same sort;
- a type chip plus a sort together;
- the default address (`/gear`) still gives today's order;
- the console check stays clean, and the existing database suite still passes unchanged.

## 7. Done means

Task 14 is `RATIFIED`, Shawn has QC'd it on the review app (port 5173) and merged it.

## 8. Left to the builder

The exact markup and class names of the sortable header (following `Design.md`), whether `Th` takes the sort props or a new `SortableTh` sits beside it, and the helper that does the comparison.
