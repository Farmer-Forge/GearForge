# GearForge design system (Forge Outdoors look)

The visual source of truth for GearForge. Every component, whether written by hand or by the loop, follows this file. Nothing outside it adds new colours, spacing values or component patterns. If something isn't covered here, add it here first, then use it (see `style-task.md`).

**Status: the Forge Outdoors look** (spec `docs/superpowers/specs/2026-12-13-gearforge-look-and-feel-design.md`, v1.8; Shawn chose direction B, "Campsites frame, compact data", 2026-12-13). It replaces the v1 prototyping look. GearForge is **Gear** to the people who use it, one app in the Forge Outdoors family next to Campsites: the frame (header, page titles, cards, main buttons) is chunky like Campsites, and the data inside it (tables, kit and trip lists) stays dense. Gear's colour is **rust**, where Campsites' is teal.

**Stack:** React 19, TypeScript, Tailwind CSS v4 (`@tailwindcss/vite`). The fonts are bundled with the app (Fontsource packages), never loaded from Google.

## Principles

- **Dense, not cramped.** The frame is chunky; the data isn't. Tables and lists keep single-line rows with thin dashed dividers, so a trip with 40 items still reads like a list. Body text stays at `text-sm` (14px); nothing a person reads in running text is smaller.
- **Paper, ink and one colour.** Surfaces are paper and card, outlines and shadows are ink, and rust is the one accent. Mustard marks the main action and where you are; teal, mustard and cherry are for states.
- **Numbers line up.** Every weight, quantity and count is right-aligned, in `tabular-nums`.
- **One way to do each thing.** One button, one input, one table, one list row. Never two components that do the same job differently.
- **Hard edges, no blur.** Shadows are solid ink offsets (the two block shadows); there are no soft shadows, gradients or animation for its own sake.

## Colour tokens

In `src/index.css`, after `@import "tailwindcss";`. Tailwind v4 reads these as utilities (`bg-accent-600`, `text-gray-500`, `bg-card`, …). The scale names stay from the prototyping look and take the family's colours, so a name no longer says its colour: `gray-50` is paper, `gray-900` is ink, `accent-600` is rust. This table is the one place that maps them.

| Token | Value | Brand name | Main use |
|---|---|---|---|
| `gray-50` | `#f3e9d2` | paper | page background, row hover |
| `gray-100` | `#e7dcc2` | sand | group header, secondary button and chip hover |
| `gray-200` | `#d6c8ab` | — | light dividers (location tree line, photo borders) |
| `gray-300` | `#9c8f80` | — | dashed row dividers |
| `gray-400` | `#73665a` | — | placeholder text, spinner |
| `gray-500` | `#66594e` | — | muted text |
| `gray-600` | `#54473e` | — | dialog body, small labels |
| `gray-700` | `#3d332d` | — | body text |
| `gray-800` | `#332a25` | — | (kept for the scale) |
| `gray-900` | `#2b2420` | ink | titles, strong text, outlines, shadows, table head |
| `accent-50` | `#f5e1d6` | rust tint | Alert info background |
| `accent-100` | `#e9c3b0` | — | Alert info border |
| `accent-400` | `#c8694b` | — | (kept for the scale) |
| `accent-500` | `#b9563a` | — | field focus border |
| `accent-600` | `#a8462a` | **rust** | header bar, page titles, links, chips on, ticks, base segment |
| `accent-700` | `#7f3320` | rust-deep | nav pills, ghost buttons, links on sand |
| `success-50` / `100` / `500` / `700` | `#dcefea` / `#b9ded5` / `#2f8f89` / `#1f6b66` | teal family | success alert |
| `warning-50` / `100` / `500` / `700` | `#f8ecc9` / `#efd89a` / `#e8a93a` / `#8a5a0c` | mustard family | warning alert, no-weight and due text |
| `danger-50` / `100` / `500` / `700` | `#f7e1da` / `#ecc0b3` / `#b8381f` / `#9a2e1d` | cherry family | danger button and alert, errors |
| `card` | `#fbf4e4` | card | every raised surface (cards, the table card, fields, the dialog) |
| `cream` | `#f5ead6` | cream | text and ticks on rust and ink, table head text |
| `mustard` | `#e8a93a` | mustard | Primary button, the active nav pill, the packed bar |
| `mustard-dark` | `#d4952a` | — | Primary hover |
| `teal` | `#2f8f89` | teal | (the family badge only) |
| `teal-deep` | `#1f6b66` | teal-deep | Badge accent tone (consumable), consumables segment |

The values are Campsites' `--rt-*` tokens wherever they exist and the hub's Gear colours (rust and rust-deep).

**Usage**
- **Page background:** `bg-gray-50` (paper). Raised surfaces are `bg-card`; there is no `bg-white`.
- **Text:** primary `text-gray-900`, body `text-gray-700`, muted `text-gray-500`.
- **Outlines:** `border-gray-900` (ink) on controls and frames. Light dividers `border-gray-200`; row dividers `divide-dashed divide-gray-300`.
- **Links:** `text-accent-600`, hover `text-accent-700`. **On sand (`gray-100`), a link is `text-accent-700`**, because rust on sand is only 4.31:1.
- **Contrast:** every text colour on its background is at least 4.5:1 (the spec's table, section 4). Row hover is paper, never sand, so a rust link in a hovered row keeps its contrast.
- **Never** use a raw hex value or a Tailwind colour outside this palette (no `blue-500`, `red-400`, `bg-[#…]`).

## Typography

Three families, bundled with the app and imported once in `src/main.tsx` (Fontsource: `@fontsource-variable/archivo`, `@fontsource/alfa-slab-one`, `@fontsource/yellowtail`, pinned):

| Token | Family | Use |
|---|---|---|
| `font-sans` | Archivo (variable), then `system-ui, sans-serif` | everything by default |
| `font-display` | Alfa Slab One, then `serif` | page titles, section titles, group headers, empty-state titles, the panel's total, dialog titles |
| `font-script` | Yellowtail, then `cursive` | the "Forge Outdoors" wordmark only |

| Role | Classes |
|---|---|
| Page title (h1) | `font-display text-3xl sm:text-4xl leading-tight text-accent-600` |
| Section title (h2) | `font-display text-xl text-gray-900` |
| Group heading (h3) | `text-sm font-semibold text-gray-900` |
| Body text | `text-sm text-gray-700` |
| Muted or help text | `text-sm text-gray-500` |
| Form label | `text-sm font-semibold text-gray-900` |
| Small label (table head, badges, pills, figure labels) | `text-xs font-extrabold uppercase tracking-wider` (the only places `text-xs` is used, with the trip's ticked count) |
| Numbers (weights, quantities, counts) | add `tabular-nums text-right` |

**Text shadow:** `text-shadow-block` (`2px 2px 0` ink), on the wordmark and the panel's total only. Use Tailwind's default line height elsewhere.

## Spacing

Use only Tailwind's default scale: `0.5` = 2px, `1` = 4px, `1.5` = 6px, `2` = 8px, `2.5` = 10px, `3` = 12px, `4` = 16px, `5` = 20px, `6` = 24px, `8` = 32px, `11` = 44px (the phone row height). **No arbitrary values** (`p-[13px]`).

| Where | Classes |
|---|---|
| Page container | `max-w-6xl mx-auto px-4 sm:px-8 py-6 sm:py-8` |
| Between page sections | `space-y-4` |
| Inside a card or panel | `p-4` (the dialog `p-5`) |
| Between form fields | `space-y-3` |
| Label to input | `mb-1` |
| Button | `px-4 py-2` |
| Input | `px-3 py-2` |
| Table cell | `px-4 py-2` (head `px-4 py-2.5`) |
| List row | `px-4 py-1.5` |
| Between inline items (chips, buttons) | `gap-2` |

## Radius and elevation

- **Radius:** `rounded-full` for pills (buttons, nav links, chips, badges, bars), `rounded-lg` for inputs and alerts, `rounded-xl` for cards, the table card and the weight panel, `rounded-2xl` for the dialog, `rounded` (4px) for the checkbox box.
- **Borders:** `border-2` on controls (buttons, inputs, chips, checkboxes, pills, badges), `border-3` on frames (cards, the table card, the weight panel, the dialog), `border-b-4` under the header bar.
- **Shadows** (in `@theme`): `shadow-block` (`5px 5px 0 0` ink) on frames, and `shadow-block-sm` (`3px 3px 0 0` ink) on the Primary button and Sign out, which drop it when pressed (`active:shadow-none` with a 1px nudge). **No soft shadows** (`shadow`, `shadow-sm` … `shadow-2xl`, `shadow-inner`) anywhere.
- **Focus:** every focus ring is the **ink ring**, `focus-visible:ring-2 focus-visible:ring-gray-900 focus-visible:ring-offset-2 focus-visible:ring-offset-gray-50` (fields use `focus:` for it, so it shows however they are reached). On rust (the header bar) it is the **cream ring**, `ring-cream` with `ring-offset-accent-600`, and on ink (a table head) `ring-cream` with `ring-offset-gray-900`.

## Components

All of these live in `src/components/ui/`, one component per file, and are the only way to draw these things. Pages compose them; pages never restyle them.

### Button (`Button.tsx`)

Four variants only. Prop `variant`: `primary` | `secondary` | `danger` | `ghost`. Prop `size` is not offered.

```
primary:   bg-mustard text-gray-900 border-gray-900 shadow-block-sm hover:bg-mustard-dark
           active:translate-x-px active:translate-y-px active:shadow-none
secondary: bg-card text-gray-900 border-gray-900 hover:bg-gray-100
danger:    bg-transparent text-danger-700 border-danger-700 hover:bg-danger-50
ghost:     text-sm font-bold text-accent-700 hover:text-gray-900 hover:underline (no padding, border or background)
all but ghost: rounded-full border-2 px-4 py-2 text-sm font-bold
all:       inline-flex items-center justify-center disabled:opacity-50 disabled:cursor-not-allowed, the ink ring
```

Use Primary for the one main action on a screen, Secondary for everything else, Danger for destructive actions (delete, remove), and Ghost for low-emphasis ones (cancel, "tick all"). A disabled button isn't pressed, so it never moves.

### Button link (`ButtonLink.tsx`)

A react-router `Link` drawn exactly like a Button, with the same four variants (the classes live in `buttonStyles.ts`, shared by both). Use it whenever the action **goes to another page** ("Add item", "New kit", "← Back to kits"), and Button when it **does something** on this page. Navigation is always a real link, so every page can be reached by `<a href>` (the loop's console check follows links, never buttons).

**A link out of GearForge** (only the manual link on the gear form) is a plain `<a href target="_blank" rel="noopener noreferrer">` with the ghost Button classes (`buttonClasses('ghost')`), labelled "Open link". It is shown only for an `http:` or `https:` address; any other value (a `javascript:` link, a bare word) shows no link.

### Input, Select and Textarea (`Input.tsx`, `Select.tsx`, `Textarea.tsx`)

```
label:  block text-sm font-semibold text-gray-900 mb-1
field:  w-full rounded-lg border-2 border-gray-900 bg-card px-3 py-2 text-sm text-gray-900
        placeholder:text-gray-400
        focus:outline-none focus:border-accent-500, and the ink ring (focus:ring-2 focus:ring-gray-900
        focus:ring-offset-2 focus:ring-offset-gray-50)
error:  border-danger-500, and a text-sm text-danger-700 message below (mt-1)
help:   text-sm text-gray-500 below (mt-1)
```

The classes live in `fieldStyles.ts`. Each takes `label`, `error` and `help` props and wires `id`/`htmlFor` itself. Any field whose purpose isn't obvious from its label gets a `help` line: a hint at the point of use, never a paragraph.

### Other types (`pages/gear/OtherTypes.tsx`, on the gear form)

Under the Select **Main type**, once one is chosen (v1.13):

```
heading:  the label's classes, "Other types", only when there are some
list:     ul divide-y divide-dashed divide-gray-300; each li flex justify-between: the type, and a ghost Remove (aria-label "Remove type: <Type>")
add:      Select "Add another type", the types the item doesn't have; picking one adds it at once
```

### WeightInput (`WeightInput.tsx`)

Two number fields side by side (`flex gap-2`, each `min-w-0 flex-1`) under one label: pounds and ounces, or kilograms and grams, by the user's unit setting. Each shows its unit at its right edge (`lb`, `oz`, `kg` or `g`, in `text-gray-500`; the field's `pr-8` keeps its text clear of it). The component adds the two up and reports **grams** (an integer) to its parent. A box may repeat its own unit ("68 lb"). Same field classes as Input. Both empty means "no weight", or, for gear from the library, its typical weight; the help line says which.

The pair is a `role="group"` named by the label; each box has its own name ("Weight in pounds") and the help or error line as its description.

### MeasureInput (`MeasureInput.tsx`)

A number field with its unit shown at its right edge, for every number trait except weight: `USD` (purchase price), `L` (packed volume), and `cm` or `in` for length, by the user's unit setting. Same markup and field classes as WeightInput (`pr-12` for the longer units). The parent gives the text to start with and a `parse` function from `src/lib/measure.ts`, which turns what the user typed into the stored number (a length always in **centimetres**, to one decimal) or `'invalid'`, shown as the same error line as WeightInput. Empty means "no value". Weight keeps WeightInput.

### Checkbox (`Checkbox.tsx`)

A real `<input type="checkbox">`, drawn as the box itself, with the same props as a plain checkbox:

```
label:  -m-1.5 inline-flex items-center gap-2 p-1.5 text-sm text-gray-700
        (the padding, undone by the negative margin, gives a 32px hit area without moving the row)
box:    peer h-5 w-5 appearance-none rounded border-2 border-gray-900 bg-card
        checked:bg-accent-600 disabled:opacity-50, the ink ring
tick:   an SVG over the box (pointer-events-none absolute inset-0, aria-hidden), text-cream,
        hidden peer-checked:block peer-disabled:opacity-50
```

Always the shared `<Checkbox label="…" />`. A bare `<input type="checkbox">` is never written in a page. A tick with no visible label (a trip's rows) passes `label=""` and an `aria-label`.

### Card (`Card.tsx`)

`bg-card border-3 border-gray-900 rounded-xl shadow-block p-4`. Use cards only where something must stand apart (a form, a summary, a list panel), never one inside another.

Prop **`flush`** (default false): no padding, and `overflow-hidden`, for a list panel whose group headers and rows run to the edges (the kit and trip lists).

### Table (`Table.tsx`: `Table`, `Th`, `Td`)

```
card:       bg-card border-3 border-gray-900 rounded-xl shadow-block overflow-hidden,
            around an overflow-x-auto wrapper holding the table (w-full text-sm)
header row: bg-gray-900 text-cream text-xs font-extrabold uppercase tracking-wider; cells px-4 py-2.5
cells:      px-4 py-2 text-left, numeric cells text-right tabular-nums
rows:       divide-y divide-dashed divide-gray-300, hover:bg-gray-50
```

`Table.tsx` exports `Table`, `THead`, `TBody`, `Tr`, `Th`, `SortTh` and `Td`. `Th`, `SortTh` and `Td` take `numeric` to right-align and keep the text on one line; on a numeric `SortTh` the arrow shows before the label (`flex-row-reverse`), so the label ends where the numbers do (v1.12). The table scrolls sideways inside its card at phone width; the page never does.

**Sortable headers (`SortTh`, v1.2).** A column that sorts the table has `SortTh` in place of `Th`. Its label is a button in the header's own type (no padding, border or background), with an arrow after it:

```
button: inline-flex items-center gap-1 uppercase tracking-wider hover:text-gray-50
        focus-visible:outline-none, the cream ring on ink (ring-cream, ring-offset-gray-900)
arrow:  ▲ ascending, ▼ descending, text-cream, aria-hidden; invisible when the column isn't sorted (so headers don't shift)
```

The sorted header carries `aria-sort` (`ascending` or `descending`); the others carry none. Clicking a header sorts by that column, ascending; clicking the sorted header reverses it. The sort lives in the address with the page's filter (My gear), so paging follows it. A sort is a button, never a link: it changes this page, it doesn't go to another one.

### List row (`ListRow.tsx`)

One item on a kit or trip. A single line from `sm`:

```
row:     flex min-h-11 flex-wrap items-center gap-x-3 gap-y-1 px-4 py-1.5 text-sm hover:bg-gray-50 sm:min-h-0 sm:flex-nowrap
         [checkbox, trip only] [name] [badges] [quantity] [weight] [row action]
name:    min-w-0 flex-1 break-words text-gray-900 sm:truncate
badges:  order-last flex w-full flex-wrap gap-2 empty:hidden sm:order-none sm:w-auto, plus pl-8 sm:pl-0 when the row has a checkbox
```

Below `sm` a row is at least 44px tall, for a thumb. The name wraps rather than being cut short, and the badges take their own line under it, lined up with the name. From `sm` the name truncates and the badges sit between it and the quantity. Quantity and weight are right-aligned and `tabular-nums`, in fixed-width columns that never shrink (`w-10` and `w-24`, the weight on one line), and the row action has a place of its own (`flex w-8 shrink-0 justify-end empty:hidden sm:empty:flex`) that a row without one keeps from `sm`, so the numbers line up down the list, across groups too (v1.12). A group's rows sit in one `divide-y divide-dashed divide-gray-300` container.

**Gear still needed (v1.9)** can't be ticked: on a trip, its row has a ghost Button **Got it** where the checkbox would be, and the header's count leaves it out. My gear hides it until **Still need (n)** (a Checkbox beside Show archived) shows only that gear, each with **Got it** under its name, where a phone shows it without scrolling the table. Only the gear's own household gets **Got it** and **Mark as still needed** (v1.12): on gear that reaches a person through a shared kit there is no button, and the item's page says "Still needed." and leaves out the Care, Photos and History cards. On the item's own page, a warning Alert says "You still need this." with **Got it** (secondary) at its right.

**The other types an item is of (v1.13)** show under its main type on My gear, `text-xs text-gray-500` ("also Tent, Tarp"), so a row that a type chip let through says why.

**The kits an item is in (v1.9)** show under its name on My gear, `text-xs text-gray-500` ("in Kayak race kit"), because a ready-made first aid kit has bandages of its own.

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

### Starter choices (Common places on Locations, Suggested care on Maintenance)

Typical entries to tick instead of typing, in a Card with a Section title, a line of help in `text-sm text-gray-500`, Checkboxes, and one Primary button that says how many it adds. The panel opens by itself while the page has nothing, and waits behind a Secondary button after ("Common places", "Suggested care (12)"), then with a ghost Cancel. What the person already has is never offered again: a place shows ticked, fixed and "(you have it)"; a suggestion is left out.

- **Common places:** nothing ticked. `grid gap-x-6 gap-y-4 sm:grid-cols-2 lg:grid-cols-4`, a place with those inside it at `pl-7`. Ticking an inner place ticks its outer one; unticking the outer one unticks those inside.
- **Suggested care:** all ticked, with Select all. Each has its interval, the gear it covers and its instructions under it at `pl-7 text-sm text-gray-500`.

The lists are in `src/lib/starterPlaces.ts` and `src/lib/starterCare.ts`.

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
  line:   [task: text-sm font-medium text-gray-900] [type task: Badge neutral "all <Type>", the task's own type] [interval: text-sm text-gray-500, "every 365 days" / "as needed"]
  dates:  text-sm text-gray-700: "Last done May 1, 2026" or "Not done yet", then " · Next due …", or, overdue, " · Overdue since …" in text-warning-700 font-medium
  how:    instructions, text-sm text-gray-500, line breaks kept
  actions: Log it, Edit, Delete (Button ghost, aria-label "Log it: <task>", "Edit care task: <task>", "Delete care task: <task>")
none:     text-sm text-gray-500 "No care tasks yet."
form:     Group heading outside the form (as in Event history): "Add a care task" or "Edit the care task";
          Task, Instructions (Textarea), Every (days) with its help line, and, when adding, the Checkbox "For every <Type> item"; an item of several types has a Select "For"
          instead: "Only this item", then "Every <Type> item" for each, the main type first (v1.13)
```

**Log it** opens an inline form in its place (`LogCareForm`, the same on both pages): Done on (today), Note, Log (primary), Cancel (ghost). It logs a maintenance event titled with the task.

**The Maintenance page** (`/maintenance`): an h2 section per group, **Overdue** then **Due in the next 30 days**, each a Table: Gear (a link), Care task, Due (overdue in text-warning-700 font-medium) and Last done. **Log it** sits under the gear's name (v1.12), where a phone shows it without scrolling the table; its form opens there in a `w-72 sm:w-md` box. Nothing due: an Empty state. Suggested care sits above them (Starter choices).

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
header:   Menu page title "Logbook"; beside the search, at the right: the count (text-sm text-gray-500 tabular-nums, "1 entry", "1,213 entries"), then Download CSV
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

The heading over one kit's rows on a kit or trip, or over its own entries ("Trip only"):

```
flex items-center gap-3 bg-gray-100 border-y-2 border-gray-900 px-4 py-2 first:border-t-0
  [name: flex-1 font-display text-lg text-gray-900; a kit link in it is text-accent-700]
  [ticked count "4/6": text-xs text-gray-600 tabular-nums] [Tick all, Remove: Button ghost]
```

The first header in a flush Card has no top border (the Card's own frame is there). `first:border-t-0` does this for the first header in any parent, so on the Logbook, where each year's header is the first child of its section, a year band has only its bottom rule, on purpose.

### Weight panel (`WeightSummary.tsx`)

The totals beside a kit's or trip's list. Props: `weight`, `unit`, and on a trip `packed` (`{ ticked, total }`: the rows with a tick, of the rows the person has). Every figure is over the gear they have; what they still need is only in its own note (v1.9).

```
frame:   bg-card border-3 border-gray-900 rounded-xl shadow-block overflow-hidden
band:    bg-accent-600 border-b-3 border-gray-900 px-4 py-3
         "Total": block text-xs font-extrabold uppercase tracking-widest text-cream
         total:   block font-display text-2xl lg:text-3xl text-cream text-shadow-block tabular-nums
body:    p-4 space-y-3
  bar:   (when the total is above 0) flex h-3 rounded-full border-2 border-gray-900 overflow-hidden, aria-hidden;
         a segment per part above 0, its width its share of the total: base bg-accent-600, worn bg-gray-900,
         consumables bg-teal-deep
  figures: flex flex-wrap gap-x-4 gap-y-1, from lg a column (lg:flex-col) with each value at the right
         (lg:justify-between); each: a swatch (h-3 w-3 rounded-sm border-2 border-gray-900, the segment's colour,
         aria-hidden), the label (text-xs font-extrabold uppercase tracking-wider text-gray-600), the value
         (font-bold text-gray-900 tabular-nums); order Base, Worn, Consumables
  notes:  (when there is one) space-y-1 border-t-2 border-dashed border-gray-900 pt-3 text-sm, in this order:
         no weight:  (unweighed_count > 0) font-semibold text-warning-700 "3 items have no weight"
         typical:    (typical_count > 0) text-gray-700 "35 weights are typical. Weigh yours to be sure."
         still need: (needed_count > 0) font-semibold text-warning-700 "Still need 3 things (1 lb 1.3 oz)"
packed:  (a trip with rows) px-4 pb-4, then border-t-2 border-dashed border-gray-900 pt-3 space-y-2:
         "Packed" (the label style) and "4 of 18" (font-bold tabular-nums), and a track
         h-2.5 rounded-full border-2 border-gray-900 bg-cream holding a bg-mustard fill
```

**Inline styles:** the bar's segments and the packed fill are sized with `style={{ width: '<n>%' }}`. These are the **only** inline styles in the app (the style self-check enforces it).

Weights are formatted by one shared helper (`src/lib/weight.ts`):
- **metric:** grams below 1,000 g ("850 g"), kilograms with one decimal from there ("11.4 kg");
- **imperial:** ounces below 16 oz, with one decimal ("12.3 oz"), then pounds and ounces ("3 lb 4.1 oz").

**Typical weights (v1.9).** A weight that is the library's, not the person's own, has `~` before it ("~3.4 oz") wherever one item's weight shows, and so has a total in a list of kits or trips when any weight in it is typical (`formatMaybeTypical`). The weight panel's own figures have no `~`: its note says how many weights are typical. Never write "estimated" or "default".

### Badge (`Badge.tsx`)

`inline-flex items-center rounded-full border-2 bg-card px-2 py-0.5 text-xs font-extrabold uppercase tracking-wide`. Tones:
- `neutral` (`border-gray-900 text-gray-900`) for **worn** and **archived**;
- `accent` (`border-teal-deep text-teal-deep`) for **consumable**: drawn in teal, so it reads apart from rust links;
- `warning` (`border-warning-700 text-warning-700`) for **no weight**, **due** (v1.5: gear with an overdue care task) and **need it** (v1.9: gear on a kit or trip the person doesn't have yet, which never also says no weight).

On the admin pages (v1.1): `accent` for **admin** and a **pending** invite, `warning` for **suspended** and a **revoked** invite, `neutral` for a **used** invite.

### Figures (`Figures.tsx`)

A strip of labelled counts, with the weight panel's label and value styles: the admin report's totals (v1.1). It is not a panel.

```
flex flex-wrap gap-x-4 gap-y-1 text-sm
  each figure: label text-xs font-extrabold uppercase tracking-wider text-gray-600,
               value font-bold text-gray-900 tabular-nums
```

Prop `figures`: a list of `{ label, value }`. Weights never go in it (they are the weight panel's).

### Chip (`Chip.tsx`)

A filter that is switched on or off, such as a type on My gear. A row of chips sits in `flex flex-wrap gap-2`, and one of them ("All") clears the filter.

```
base:     inline-flex items-center rounded-full border-2 border-gray-900 px-3 py-1 text-sm font-semibold, the ink ring
on:       bg-accent-600 text-cream
off:      bg-card text-gray-900 hover:bg-gray-100
```

It is a button with `aria-pressed`. Never use a chip for navigation (that is a ButtonLink) or for an action.

**Several at once (v1.13).** My gear's type chips switch on and off one by one, and gear of any type that is on shows. **All** clears them, and is on when no other is.

**On a phone (v1.13),** a row of chips that can grow with the data (My gear's types) would fill the first screen, so below `sm` it waits behind a Secondary Button in `sm:hidden` that says what is on: "Type: all", "Type: Tent" or "Type: 3 chosen". The button opens and closes the same chips under it (`aria-expanded`, `aria-controls`); they stay open while the person picks. The chips' row is `flex` when open and `hidden` when not, with `flex-wrap gap-2 sm:flex`. The Logbook's fixed, short set of kinds stays chips.

### Alert (`Alert.tsx`)

```
base:    rounded-lg border-2 p-3 text-sm
info:    bg-accent-50 border-accent-100 text-accent-700
success: bg-success-50 border-success-100 text-success-700
warning: bg-warning-50 border-warning-100 text-warning-700
danger:  bg-danger-50 border-danger-100 text-danger-700
```

### Empty state (`EmptyState.tsx`)

`py-6 text-center`, with the title in `font-display text-lg text-gray-900` and the description in `text-sm text-gray-500 mt-1`. The action, if any, is a Button at `mt-3`. It always says what to do next ("No gear yet. Add your first item.").

### Spinner (`Spinner.tsx`)

One inline spinner, `h-4 w-4` in `text-gray-400`, with "Loading…" beside it in `text-sm text-gray-500`. There is no other loading pattern.

### Confirm dialog (`ConfirmDialog.tsx`)

```
overlay: fixed inset-0 z-50 flex items-center justify-center bg-gray-900/60 p-4
panel:   w-full max-w-md bg-card border-3 border-gray-900 rounded-2xl shadow-block p-5
title:   font-display text-xl text-gray-900
body:    mt-2 text-sm text-gray-600
actions: mt-4 flex justify-end gap-2: [Cancel: secondary] [Confirm]
```

Every delete confirms first and says what else is affected ("Delete Cook kit? It is used by 2 trips."). Confirm is Danger for destructive actions and Primary otherwise. Escape cancels. Never `window.confirm`.

### Pager (`Pager.tsx`)

Previous and next through a list, above an item's form (v1.1) and again at the very end of its page: "← Previous · 3 of 27 · Next →".

```
flex flex-wrap items-center gap-2 text-sm
  [← Previous: ButtonLink ghost] [· text-gray-500] [3 of 27: text-gray-500 tabular-nums] [·] [Next →: ButtonLink ghost]
```

Previous and Next are links (so the console check can follow them). At either end that one is a disabled ghost Button instead: no wrap-around. The links keep the list's filter in the address, so paging follows the list the person came from. Prop `label` names each group for screen readers: "Previous and next", and "Previous and next, bottom of page".

### Page header (`PageHeader.tsx`)

The top of every signed-in page that has no menu button of its own:

```
[back: optional "← Back to …" ButtonLink ghost, mb-1]
flex flex-wrap items-center gap-2
  [h1: flex-1 font-display text-3xl sm:text-4xl leading-tight text-accent-600] [actions: flex flex-wrap items-center gap-2]
```

Props: `title`, `back` and `actions`. The page's one Primary action goes in `actions`, except on a kit or trip, where it is under the weight panel (Layout).

### Menu page title (`MenuTitle.tsx`)

A page with its own menu button (My gear, Kits, Trips, Locations, Maintenance, Logbook, Profile, Admin) shows no title: the mustard pill already says where you are. Its h1 is `sr-only`, for screen readers, and it has no Page header. The page's actions sit at the right end of its first row of controls, in `ml-auto` (beside the search on My gear and Logbook, beside Show archived on Kits and Trips), or in the empty state when there is nothing to list.

### Nav (`Nav.tsx`): the Forge Outdoors header bar

```
bar:     nav bg-accent-600 border-b-4 border-gray-900; inside, flex flex-wrap md:flex-nowrap items-center gap-x-4 gap-y-3 px-4 py-3
brand:   a link to /, aria-label "Forge Outdoors · Gear home", shrink-0, the cream ring:
         [badge: img /forge-outdoors-badge.svg, alt "", h-12 w-12 sm:h-14 sm:w-14]
         [wordmark "Forge Outdoors": font-script text-3xl sm:text-4xl text-cream text-shadow-block]
pills:   a row: order-last w-full -m-1 p-1 flex flex-nowrap gap-2 overflow-x-auto; from md
         md:order-none md:w-auto md:min-w-0 md:flex-1 md:flex-wrap md:overflow-visible
         each: inline-flex items-center h-10 px-3 rounded-full border-2 border-gray-900 text-xs font-extrabold
         uppercase tracking-wider shrink-0, the cream ring; off: bg-accent-700 text-cream hover:bg-gray-900;
         active: bg-mustard text-gray-900
sign out: a button at the right end (ml-auto shrink-0), the Primary button's classes with the cream ring
```

Links: Gear, Kits, Trips, Locations (v1.4), Maintenance (v1.5), Logbook (v1.6), Profile, and **Admin** after them for app admins only (v1.1; `isAdmin` prop). The signed-in layout renders `Nav` once for every signed-in page (a MyGear lesson: no page renders its own); the person's name isn't in the bar (it is on Profile). There is no app label beside the wordmark: Campsites has none either, and the tab title says Gear (2026-12-17). From `md` the brand, the pills and Sign out share the top row, as on Campsites: the pills fill the space between and wrap inside it, so only the pills that don't fit go to a second line, under the first ones. Below `md` the pills take a row of their own that scrolls sideways, and the page never does. That row scrolls to the current page's pill by itself (v1.9), so a phone never shows a bar with no pill lit. The public layout renders `<Nav brandOnly />`: the brand alone, with no pills and no Sign out. A detail page also has a "← Back to …" ghost link above its title.

The badge (`public/forge-outdoors-badge.svg`, the family's, from Campsites) is also the favicon, and the tab title is "Gear · Forge Outdoors".

### Ready-made kits (the `/kits/start` page, v1.9)

Three steps and a last page on one route, each step's heading from `StartHeading.tsx`:

```
"Step 2 of 3": text-xs font-extrabold uppercase tracking-wider text-gray-600
title:         h2 font-display text-2xl text-gray-900
one line:      mt-1 text-sm text-gray-500
```

- **Pick your kits:** a Card per use, two columns from `lg`, its title a section h3 in `font-display text-lg`; each kit a Checkbox with its rough weight at the right (`~27 lb`: `formatRoughWeight`, because nobody weighed it) and one line under it.
- **What do you have?:** a Card per picked kit, its small kits inside the same Card, each after a `border-t-2 border-dashed border-gray-900`. A line (`StartLine.tsx`) is a Checkbox, the weight and a ghost **Leave out**; under the name, in `text-gray-500`, what it is shared with and the ghost Buttons that change that.
- **Make it yours:** one line per new thing they have, with a ghost **Add details** that opens its Name, Brand and Weight in three columns from `sm`. Never all the fields at once: that is the long form this page exists to avoid.
- **The buttons (`StartActions.tsx`)** stay at the bottom of the window, because a step can be many screens long: `sticky bottom-0 -mx-4 flex flex-wrap items-center gap-x-3 gap-y-2 border-t-2 border-gray-900 bg-gray-50 px-4 py-3`. This is the app's only sticky bar. A message about saving goes in the bar too, above the buttons, so the reason is in view wherever the list is.
- Ghost Buttons that repeat down a list ("Leave out", "Got it") carry an `aria-label` that names the thing ("Leave out: Headlamp").

### Library search (`LibrarySearch.tsx`, v1.9)

At the top of Add item: an Input of type search, and up to eight matches as a `divide-y divide-dashed divide-gray-300` list of ghost Buttons, each with its typical weight at the right. Choosing one replaces the search with "From the library: **Headlamp**" and a ghost **Clear**.

### Library admin pages (`/admin/library`, `/admin/kits`, v1.10)

Admin tables like the other admin pages. A retired row carries a **Retired** Badge; a kit that holds nothing active carries "Not offered: holds nothing". A kit's group is an Input with a `datalist` of the groups that exist, so a new group is just typed. Up and Down on a kit's lines are ghost Buttons with an `aria-label` that names the line ("Move Headlamp up"). A line's quantity Input has no visible label, since the Quantity column heads it: it passes `label=""` and an `aria-label` ("How many Headlamp").

### Start over (on Profile, admins only, v1.10)

A Card whose h2 is `text-danger-700`. It says what is deleted (with the counts) and what is kept, and the Danger Button **Start over** stays disabled until the Input "Type START OVER to confirm" holds exactly that text. It is the app's only typed confirmation: everything else uses the Confirm dialog.

## Layout

- **Every page:** the header bar, then the page container with the h1 at the top, and the page's main action (a Primary button) on the same line as the h1, at the right (on a kit or trip, under the weight panel).
- **Forms and settings:** single column, `max-w-md`.
- **Field groups on a form:** fields that belong together (on the gear form: Purchase and condition, Expiry, Size and material) sit after the main fields in a `<section aria-labelledby>` with a Group heading (h3, Typography) and `space-y-3 pt-1`. A group with no fields shows no heading.
- **Lists (gear, kits, trips):** full container width, a Table, or List rows in a flush Card.
- **A kit or trip:** from `lg`, two columns (`lg:flex lg:items-start lg:gap-6`): the add panels, the empty state and the list on the left (`min-w-0 flex-1 space-y-4`), the weight panel on the right (`space-y-4 lg:order-last lg:w-80 lg:shrink-0`), with "+ Kit" and "+ Item" under it, sharing its width (`AddButtons.tsx`). Below `lg` the panel and its buttons come first and the list follows. The trip's date form sits above the columns, and the archive card below them.
- **Phone width:** everything stacks to one column. A table scrolls inside its card, the nav pills scroll in their row, and the page body never scrolls sideways.

## What not to do

- No arbitrary Tailwind values (`p-[17px]`, `text-[15px]`, `bg-[#…]`). A value the scale lacks becomes a token in `@theme` and a line here.
- No colours outside the palette, including Tailwind's defaults (`blue-500`, `red-400`), and no `bg-white`.
- No soft shadows; only `shadow-block` and `shadow-block-sm`.
- No Google Fonts or any other font URL: the fonts are bundled.
- No inline style (`style={{ … }}`), except the weight panel's bar and packed widths.
- No `text-xs` for anything a person reads as body text.
- No rust text on sand (`gray-100`): use `accent-700` there.
- No second component that does an existing component's job.
