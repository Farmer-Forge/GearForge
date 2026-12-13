# GearForge design system (v1 prototyping look)

The visual source of truth for GearForge v1. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: a prototyping look** (Shawn, 2026-11-15). It is dense and text-first, like a well-made spreadsheet. GearForge gets a fresh, real visual design of its own once the framework is built. Until then this file is binding.

Based on MyGear's `Design.MD` (same palette, same four button variants), with three changes:
- **Density:** the whitespace is tightened.
- **Tailwind v4:** the tokens live in CSS.
- **GearForge's own patterns:** lists, kits, trips and weights.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`).

## Principles

- **Dense, not cramped.** Tight rows and small gaps, so a trip with 40 items fits on one laptop screen without scrolling. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Neutral first, colour second.** The UI is mostly gray, white and black. Colour is for the one accent and for semantic states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Boring is correct.** No gradients, no animation for its own sake, no shadows on everything.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, …). The `gray` scale replaces Tailwind's default gray.

```css
@theme {
  --color-gray-50: #fafafa;
  --color-gray-100: #f4f4f5;
  --color-gray-200: #e4e4e7;
  --color-gray-300: #d4d4d8;
  --color-gray-400: #a1a1aa;
  --color-gray-500: #71717a;
  --color-gray-600: #52525b;
  --color-gray-700: #3f3f46;
  --color-gray-800: #27272a;
  --color-gray-900: #18181b;

  --color-accent-50: #eff6ff;
  --color-accent-100: #dbeafe;
  --color-accent-400: #60a5fa;
  --color-accent-500: #3b82f6;
  --color-accent-600: #2563eb;
  --color-accent-700: #1d4ed8;

  --color-success-50: #f0fdf4;
  --color-success-100: #dcfce7;
  --color-success-500: #22c55e;
  --color-success-700: #15803d;
  --color-warning-50: #fffbeb;
  --color-warning-100: #fef3c7;
  --color-warning-500: #f59e0b;
  --color-warning-700: #b45309;
  --color-danger-50: #fef2f2;
  --color-danger-100: #fee2e2;
  --color-danger-500: #ef4444;
  --color-danger-700: #b91c1c;

  --font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
}
```

**Usage**
- **Page background:** `bg-gray-50`. Content surfaces are `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Borders and dividers:** `border-gray-200`.
- **Primary actions and links:** `accent-600`, hover `accent-700`.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

| Role | Classes |
|---|---|
| Page title (h1) | `text-xl font-semibold text-gray-900` |
| Section title (h2) | `text-base font-semibold text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-medium text-gray-700` |
| Table header, badge, small caption | `text-xs` (the only places `text-xs` is used) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

Use Tailwind's default line height.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `3` = 12px, `4` = 16px, `6` = 24px. **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-3 sm:px-4 py-4` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-3` |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-3 py-1.5` |
| Input | `px-2 py-1.5` |
| Table cell | `px-2 py-1` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- `rounded` (4px) for buttons, inputs, cards and panels. `rounded-full` only for badges.
- **No shadows**, except `shadow-lg` on the confirm dialog's panel, so it stands off the page.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-accent-600 text-white hover:bg-accent-700
secondary: bg-white text-gray-700 border border-gray-300 hover:bg-gray-50
danger:    bg-white text-danger-700 border border-danger-500 hover:bg-danger-50
ghost:     text-accent-600 hover:text-accent-700 hover:underline (no padding, border or background)
all but ghost: px-3 py-1.5 rounded text-sm font-medium
all:       disabled:opacity-50 disabled:cursor-not-allowed
           focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all").

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

**A link out of GearForge** (only the manual link on the gear form) is a plain `<a href target="_blank" rel="noopener noreferrer">` with the ghost Button classes (`buttonClasses('ghost')`), labelled "Open link". It is shown only for an `http:` or `https:` address; any other value (a `javascript:` link, a bare word) shows no link.

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-medium text-gray-700 mb-1
field:  w-full rounded border border-gray-300 bg-white px-2 py-1.5 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### WeightInput (`WeightInput.tsx`)

A number field with the user's unit shown at its right edge (`g`, or `oz`). The user types in their unit; the component reports **grams** (an integer) to its parent. Same field classes as Input. Empty means "no weight".

### MeasureInput (`MeasureInput.tsx`)

A number field with its unit shown at its right edge, for every number trait except weight: `USD` (purchase price), `L` (packed volume), and `cm` or `in` for length, by the user's unit setting. Same markup and field classes as WeightInput (`pr-12` for the longer units). The parent gives the text to start with and a `parse` function from `src/lib/measure.ts`, which turns what the user typed into the stored number (a length always in **centimetres**, to one decimal) or `'invalid'`, shown as the same error line as WeightInput. Empty means "no value". Weight keeps WeightInput.

### Checkbox (`Checkbox.tsx`)

```
wrapper: inline-flex items-center gap-2 text-sm text-gray-700
box:     h-4 w-4 rounded border-gray-300 accent-accent-600
         focus:outline-none focus:ring-2 focus:ring-accent-500
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page.

### Card (`Card.tsx`)

`bg-white border border-gray-200 rounded p-3`. Use cards only where something must stand apart (a form, a summary). Lists and tables sit straight on a white panel, not in nested cards.

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
table:      w-full text-sm bg-white border border-gray-200 rounded
header row: bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide
cells:      px-2 py-1 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-gray-200, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th`, `SortTh` and `Td`. `Th`, `SortTh` and `Td` take `numeric` to right-align. The table scrolls sideways inside its own `overflow-x-auto` wrapper at phone width; the page never does.

**Sortable headers (`SortTh`, v1.2).** A column that sorts the table has `SortTh` in place of `Th`. Its label is a button in the header's own type (no padding, border or background), with an arrow after it:

```
button: inline-flex items-center gap-1 uppercase tracking-wide hover:text-gray-700
        focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
arrow:  ▲ ascending, ▼ descending, text-gray-700, aria-hidden; invisible when the column isn't sorted (so headers don't shift)
```

The sorted header carries `aria-sort` (`ascending` or `descending`); the others carry none. Clicking a header sorts by that column, ascending; clicking the sorted header reverses it. The sort lives in the address with the page's filter (My gear), so paging follows it. A sort is a button, never a link: it changes this page, it doesn't go to another one.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line at every width over 400px:

```
row:  flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50
      [checkbox, trip only] [name, flex-1, truncate] [quantity] [weight] [badges] [row action]
```

Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns (`w-10` and `w-20`), so the columns line up down the list.

### Location tree (on the Locations page)

Locations nested as lists, one level inside another (v1.4):

```
level:     ul space-y-2; a nested level adds mt-1 border-l border-gray-200 pl-4
location:  li aria-label="<its path>"
  line:    flex flex-wrap items-center gap-2
           [name: h3, Group heading] [count: text-sm text-gray-500 tabular-nums, "3 items"]
           [Rename] [Move] [Delete]: Button ghost, each with aria-label "<action> <path>"
  editing: an inline form (mt-1 flex max-w-md flex-wrap items-end gap-2): a name Input or an
           "into" Select ("Top level" first), then Save (primary) and Cancel (ghost)
  gear:    ul mt-1 space-y-0.5 pl-4; each item a link (the ghost link colours) and its type in text-gray-500
```

A path is the names from the top joined with " › " ("Garage › Shelf 2 › Blue bin"), and every picker lists locations by path. Deleting a location always asks first (Confirm dialog), saying what happens to its gear and to the locations inside it.

### Event history (on a gear item's page)

The item's events in a Card under its form (v1.5):

```
title:    h2, Section title: "History"
list:     ul divide-y divide-gray-200; each li py-2 space-y-0.5, aria-label "<date> <title>"
  line:   flex flex-wrap items-center gap-2
          [date: text-sm text-gray-500 tabular-nums, "May 1, 2026"] [kind: Badge neutral, lower case]
          [title: text-sm font-medium text-gray-900] [cost: text-sm text-gray-700 tabular-nums, "$12.50"]
          [who: text-sm text-gray-500, "by me"]
  notes:  text-sm text-gray-700, line breaks kept
  actions: Edit, Delete (Button ghost, aria-label "<action> <title>")
none:     text-sm text-gray-500 "Nothing logged yet."
form:     a Group heading (h3, outside the form, border-t border-gray-200 pt-3): "Log an event" or "Edit the event";
          Date, Kind, What happened, Notes (Textarea), Cost (MeasureInput, USD), Done by; "Log event" or "Save event" (primary), Cancel (ghost) when editing
```

Newest first: by date, then the newest entry. Delete asks first (Confirm dialog). Dates are shown with `formatDate` from `src/lib/dates.ts`.

### Care tasks (on a gear item's page, and the Maintenance page)

The Care card sits between the gear form and the History card (v1.5), laid out like Event history:

```
title:    h2, Section title: "Care"
list:     ul divide-y divide-gray-200; each li py-2 space-y-0.5, aria-label "<task>"
  line:   [task: text-sm font-medium text-gray-900] [type task: Badge neutral "all <Type>"] [interval: text-sm text-gray-500, "every 365 days" / "as needed"]
  dates:  text-sm text-gray-700: "Last done May 1, 2026" or "Not done yet", then " · Next due …", or, overdue, " · Overdue since …" in text-warning-700 font-medium
  how:    instructions, text-sm text-gray-500, line breaks kept
  actions: Log it, Edit, Delete (Button ghost, aria-label "Log it: <task>", "Edit care task: <task>", "Delete care task: <task>")
none:     text-sm text-gray-500 "No care tasks yet."
form:     Group heading outside the form (as in Event history): "Add a care task" or "Edit the care task";
          Task, Instructions (Textarea), Every (days) with its help line, and, when adding, the Checkbox "For every <Type> item"
```

**Log it** opens an inline form in its place (`LogCareForm`, the same on both pages): Done on (today), Note, Log (primary), Cancel (ghost). It logs a maintenance event titled with the task.

**The Maintenance page** (`/maintenance`): an h2 section per group, **Overdue** then **Due in the next 30 days**, each a Table: Gear (a link), Care task, Due (overdue in text-warning-700 font-medium), Last done, and Log it. Nothing due: an Empty state.

### Photos (on a gear item's page)

The Photos card sits between the Care card and the History card (v1.7):

```
title:    h2, Section title: "Photos"; then Add photos (Button secondary; "Uploading…" and disabled while it works;
          disabled once the item holds 20), with a hidden file input, aria-label "Choose photos" (JPEG, PNG or WebP, several at once)
full:     text-sm text-gray-500 "An item holds up to 20 photos."
list:     ul flex flex-wrap items-start gap-3, aria-label "Photos"; each li aria-label "Main photo: <caption>" or "Photo: <caption>"
  main:   first, w-full max-w-xs; img w-full rounded border border-gray-200
  others: newest first, w-24; img h-24 w-24 rounded border border-gray-200 object-cover
  missing: text-sm text-gray-500 "This photo's file is missing." in place of the img
  caption: text-sm text-gray-700; the img's alt is the caption, else "Main photo" or "Photo"
  actions: Make main (not on the main photo), Edit caption (not on a missing file), Delete (Button ghost, aria-label "<action>: <li label>", "Delete <li label>")
caption:  an inline form, aria-label "Edit the caption": Input "Caption" (up to 200 characters), Save caption (primary), Cancel (ghost)
none:     text-sm text-gray-500 "No photos yet."
```

Each file is turned into a JPEG of at most 2,048 px on its longer side, upright and without its EXIF, before it is uploaded, one at a time (`src/lib/photos.ts`). A file that can't be added is named in an Alert, warning; once the item holds 20, the rest are skipped and counted there. Delete asks first (Confirm dialog); deleting the main photo makes the newest other photo the main one. Deleting the item deletes its photos' files first.

### Logbook (the Logbook page)

The Logbook page (`/logbook`, v1.6): every event on the household's gear, newest first, laid out like Event history:

```
header:   Page header "Logbook"; actions: the count (text-sm text-gray-500 tabular-nums, "1 entry", "1,213 entries"), then Download CSV
          (Button secondary; "Preparing…" and disabled while it builds; disabled when nothing matches)
filters:  Input "Search gear, titles and notes" (type search, w-full sm:w-64), then Chips: All, then the eight kinds in the event form's order
years:    a section per year (aria-label "<year>"): a Group header with the year, then ul divide-y divide-gray-200, aria-label "Entries in <year>"
  entry:  li px-2 py-2 space-y-0.5, aria-label "<date> <title>"
  line:   as Event history, [date] [kind] [title], then [gear: a link, text-sm text-accent-600 hover:text-accent-700 hover:underline]
          [archived gear: Badge neutral "archived"] [type: text-sm text-gray-500] [cost] [who]
  notes:  as Event history
more:     Show older entries (Button secondary) while older entries remain; "Loading…" and disabled while it loads
none:     Empty state "Nothing logged yet." with "Log events from a piece of gear's page."; with a kind or a search, "No entries match."
```

The newest 100 first, then 100 more at a time. The kind and the search are kept in the address (`?kind=repair&q=zip`); the search applies 300 ms after typing stops. A failed load, a failed Show older entries and a failed export each show an Alert, danger. The CSV holds every entry that matches (`src/lib/logbook.ts`).

### Group header (`GroupHeader.tsx`)

The heading over one kit's rows on a trip, or over "Trip only":

```
flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1
  [name: text-sm font-semibold text-gray-900, flex-1] [ticked count "4/6": text-xs text-gray-500 tabular-nums]
  [Tick all: Button ghost]
```

### Weight summary (`WeightSummary.tsx`)

The totals strip at the top of a kit or trip:

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
  order: Total, Base, Worn, Consumables
  if unweighed_count > 0: text-warning-700 "3 items have no weight"
```

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium`. Tones:
- `neutral` (`bg-gray-100 text-gray-700`) for **worn** and **archived**;
- `accent` (`bg-accent-50 text-accent-700`) for **consumable**;
- `warning` (`bg-warning-50 text-warning-700`) for **no weight** and **due** (v1.5: gear with an overdue care task).

On the admin pages (v1.1): `accent` for **admin** and a **pending** invite, `warning` for **suspended** and a **revoked** invite, `neutral` for a **used** invite.

### Figures (`Figures.tsx`)

A strip of labelled counts, laid out exactly like the weight summary: the admin report's totals (v1.1).

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-gray-500, value font-semibold text-gray-900 tabular-nums
```

Prop `figures`: a list of `{ label, value }`. Weights never go in it (they are the weight summary's).

### Chip (`Chip.tsx`)

A filter that is switched on or off, such as a type on My gear. A row of chips sits in `flex flex-wrap gap-2`, and one of them ("All") clears the filter.

```
base:     inline-flex items-center rounded-full border px-2 py-0.5 text-sm
          focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500
on:       bg-accent-50 border-accent-500 text-accent-700
off:      bg-white border-gray-300 text-gray-700 hover:bg-gray-50
```

It is a button with `aria-pressed`. Never use a chip for navigation (that is a ButtonLink) or for an action.

### Alert (`Alert.tsx`)

```
base:    rounded border p-2 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `text-sm font-medium text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/50 p-4
panel:   w-full max-w-md rounded bg-white p-4 shadow-lg
title:   text-base font-semibold text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Pager (`Pager.tsx`)

Previous and next through a list, above an item's form (v1.1): "← Previous · 3 of 27 · Next →".

```
flex flex-wrap items-center gap-2 text-sm
  [← Previous: ButtonLink ghost] [· text-gray-500] [3 of 27: text-gray-500 tabular-nums] [·] [Next →: ButtonLink ghost]
```

Previous and Next are links (so the console check can follow them). At either end that one is a disabled ghost Button instead: no wrap-around. The links keep the list's filter in the address, so paging follows the list the person came from.

### Page header (`PageHeader.tsx`)

The top of every signed-in page:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 text-xl font-semibold text-gray-900] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`.

### Nav (`Nav.tsx`)

```
bar:    bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4
title:  text-sm font-semibold text-gray-900 ("GearForge")
links:  text-sm text-gray-600 hover:text-gray-900; active: text-gray-900 font-medium
right:  the display name (text-sm text-gray-500) and Sign out (Button ghost)
```

Links: Gear, Kits, Trips, Locations (v1.4), Maintenance (v1.5), Logbook (v1.6), Profile, and **Admin** after them for app admins only (v1.1; `isAdmin` prop). The authenticated layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own). A detail page also has a "← Back to …" ghost link above its title.

## Layout

- **Every signed-in page:** Nav, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right.
- **Forms and settings:** single column, `max-w-md`.
- **Field groups on a form:** fields that belong together (on the gear form: Purchase and condition, Expiry, Size and material) sit after the main fields in a `<section aria-labelledby>` with a Group heading (h3, Typography) and `space-y-3 pt-1`. A group with no fields shows no heading.
- **Lists (gear, kits, trips):** full container width, a Table or a panel of List rows.
- **Phone width:** everything stacks to one column. A table scrolls inside its wrapper, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`).
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`).
- No shadows other than the dialog's.
- No `text-xs` for anything a person reads as body text.
- No second component that does an existing component's job.
