# GearForge: the Forge Outdoors look (design)

- Date: 2026-12-13
- Status: **approved by the Codex gate** (`CODEX: APPROVE`, round 5, 2026-12-13, after Shawn's naming change; no findings). Round 3 had approved it (`CODEX: APPROVE`, 2026-12-13; it withdrew the `shadow-none` finding after running the grep itself; one Low: run the utility proof on the build machine, which section 10 already does). **Then Shawn named the app (2026-12-13): "lets just call it Gear for now much like Campsite."** The name changes are marked **(Shawn, naming)**. Round 4: `CHANGES REQUESTED` (1 Med: the name check would also match comments), fixed in section 6. Round 1: `CHANGES REQUESTED` (2 Med: the shadow self-check's exact pattern, the utility proof missing the side-border classes), both addressed and marked **(Codex gate, spec round 1)**. Round 2: `CHANGES REQUESTED` (2 Med): the proof list wasn't explicit (now written out in full, section 10), and a claim that the shadow grep rejects `shadow-none` (rebutted with a test run, section 7). Every call not taken from the inputs is marked **(the planner's call)**.
- Shawn's decision (2026-12-13): GearForge takes the **Forge Outdoors** look, direction **B, "Campsites frame, compact data"**. The chrome (header, page titles, cards, main buttons) is chunky like Campsites. The data inside (tables, kit and trip lists) stays dense. Direction A (chunky cards everywhere) was rejected.
- Replaces the prototyping look in `docs/superpowers/Design.md` ("GearForge gets a fresh, real visual design of its own once the framework is built"). It comes **before the hosted beta** (Shawn, 2026-11-26).
- Built by: GearForge's loop. The plan is v1.8, Tasks 21 onward. The flow is architect → adversary → Codex gate → `doloop.sh` → the planner's check → Codex gate → merge.
- Inputs:
  - **the comparison canvas** "GearForge look: two directions" (artboards B · My gear, B · Packing list, B · Packing on a phone);
  - the family's live pages: forgeoutdoors.app (the hub, which gives Gear the rust colour) and campsites.forgeoutdoors.app;
  - Campsites' `src/styles.scss`: the `--rt-*` tokens, buttons, inputs, page cards, and the `.rt-table` admin table;
  - Shawn's screenshots of Campsites' Trips, trip detail, Favorites and Account pages (2026-12-13);
  - the contrast table in section 4.

## 1. What and why

GearForge still wears its prototyping look: grey, white and Tailwind blue, with no brand. It's going to beta as part of the Forge Outdoors family (the hub lists it as **Gear** at `gear.forgeoutdoors.app`), next to Campsites, which already has the family look.

This piece restyles GearForge into that family:
- paper and cream surfaces, ink outlines with hard offset shadows;
- pill-shaped buttons and nav, Alfa Slab One titles, Archivo text, and the "Forge Outdoors" wordmark in Yellowtail;
- **rust**, Gear's colour on the hub, where Campsites uses teal.

GearForge is a lookup and packing tool, and a trip can have 40+ items. So the chunky style stays on the frame, and tables and lists keep tight rows, thin dashed dividers and lined-up numbers.

## 2. Goals, non-goals, anti-goals

**Goals**
- **Every page in the family look.** Every page, signed in or out, uses the new tokens, fonts and components. Nothing keeps the old grey and blue.
- **The app is called Gear on screen,** the way Campsites is "Campsites". The header reads "Forge Outdoors" with a GEAR label, the tab reads "Gear · Forge Outdoors", and the copy says Gear **(Shawn, naming)**.
- **A Forge Outdoors header.** The family badge and wordmark on a rust bar, with pill-shaped nav links. The active link is mustard.
- **Dense data.** Tables and the kit and trip lists keep single-line rows, with thin dashed dividers. A desktop row is about 37px (`py-2`; today's are about 29px). Weights and counts stay right-aligned in `tabular-nums`.
- **Kit and trip pages in two columns.** The list sits on the left and a weight panel on the right (from `lg`). The panel has the total, a base / worn / consumables bar, the no-weight warning, and on a trip, how much is packed.
- **Usable on a phone.** The nav scrolls sideways on one row, and checklist rows are at least 44px tall.
- **Accessible contrast.** Every text colour pairing is at least 4.5:1 (section 4), and focus is always visible.
- **Design.md and the loop rules match the new look.** `Design.md` is rewritten for the new look and stays the one source of truth. The loop's style self-check (`style-task.md`) is updated to fit it.

**Non-goals (later, or someone else's)**
- **The domain** (`gear.forgeoutdoors.app` on the hub's card) stays with the hosted-beta decisions (D7).
- **Internal names.** The repo, the Supabase `project_id`, the planning session, code comments, docs, `Design.md`'s title and `package.json` keep "GearForge". Only text a user sees changes **(Shawn, naming)**.
- **The two database error messages that say "GearForge":** "your access to GearForge is paused" (`20261127000100`) and "GearForge is invite-only during the beta" (`20261121000100`). They can reach the screen through an Alert, but changing them needs a migration and pgTAP changes. That is a follow-up for a later database piece, on `TODO.md` **(the planner's call)**.
- **Per-page tab titles, a help page, a mobile hamburger menu, dark mode, illustrations or empty-state art.**
- **Direction A's ideas.** My gear as cards, and postcard kit cards with script names. The Kits page could take the postcard cards later, as a piece of its own.
- **Other repos.** Changes to Campsites, the hub, or the brand pack (desktop's open `#b8381f` item).
- **The hosted beta, and any database, ForgeDB or Supabase change.**

**Anti-goals**
- **Any change to behaviour, data or copy,** other than what section 6 lists:
  - the app is called **Gear** wherever a user sees its name (Shawn, naming);
  - the display name leaves the bar;
  - the trip page gains a "Packed" figure;
  - two kit links get darker for contrast.

  No route, query, function, migration or test changes. `database.types.ts` is unchanged.
- **A second way to draw something.** Pages keep composing `src/components/ui/`, and no page restyles a component.
- **Requests the loop's checks can't control.** Fonts are bundled with the app, not loaded from Google, so the console check never depends on the network **(the planner's call)**.
- **Contrast below 4.5:1 for text,** or a focus ring that disappears on any surface.

## 3. Approaches

- **A. Re-value the existing tokens, add a few brand tokens, restyle the shared components (chosen) (the planner's call).**
  - **What changes:** the `gray`, `accent`, `success`, `warning` and `danger` scales keep their names and take the family's colours (gray-900 becomes ink, gray-50 paper, accent-600 rust). The colours no scale covers get names without numbers (`card`, `cream`, `mustard`…).
  - **The pages:** 18 page files use about 150 colour classes, mostly `text-gray-500/700/900` and `text-accent-600/700`. They pick up the new look with no edits.
  - **The style self-check:** its palette regex already allows these scale names, and unnumbered names don't match it.
  - **What's left:** only the components, the layouts and the few page spots in section 6 change.
- **B. Rename everything to brand names (`ink`, `paper`, `rust`) and rewrite every page's classes.** Rejected: every page file changes for no visible gain, and the risk sits in the loop's byte-identical plan files.
- **C. Copy Campsites' SCSS classes in.** Rejected: Campsites is Angular with SCSS, and GearForge is React with Tailwind v4 utilities and a component library. Its class names would be a second system.

The cost of A is that a scale name no longer describes its colour (gray-50 is paper-yellow, accent is rust). `Design.md` gives each token its brand name in one table, so the mapping is written down once.

## 4. Tokens, fonts, shadows

### Colour (`src/index.css`, `@theme`)

| Token | Value | Brand name | Main use |
|---|---|---|---|
| `gray-50` | `#f3e9d2` | paper | page background, row hover |
| `gray-100` | `#e7dcc2` | sand | group header, Badge neutral fill, secondary button hover |
| `gray-200` | `#d6c8ab` | — | light dividers (location tree line, photo borders) |
| `gray-300` | `#9c8f80` | — | dashed row dividers |
| `gray-400` | `#73665a` | — | placeholder text, spinner |
| `gray-500` | `#66594e` | — | muted text |
| `gray-600` | `#54473e` | — | dialog body |
| `gray-700` | `#3d332d` | — | body text |
| `gray-800` | `#332a25` | — | (kept for the scale) |
| `gray-900` | `#2b2420` | ink | titles, strong text, outlines, shadows, table head |
| `accent-50` | `#f5e1d6` | rust tint | Alert info background |
| `accent-100` | `#e9c3b0` | — | Alert info border |
| `accent-400` | `#c8694b` | — | (kept for the scale) |
| `accent-500` | `#b9563a` | — | field focus border |
| `accent-600` | `#a8462a` | **rust** | header bar, page titles, links, chips on, ticks, base segment |
| `accent-700` | `#7f3320` | rust-deep | nav pills, link hover, ghost buttons, links on sand |
| `success-50` / `100` / `500` / `700` | `#dcefea` / `#b9ded5` / `#2f8f89` / `#1f6b66` | teal family | success alert |
| `warning-50` / `100` / `500` / `700` | `#f8ecc9` / `#efd89a` / `#e8a93a` / `#8a5a0c` | mustard family | warning alert, no-weight and due text |
| `danger-50` / `100` / `500` / `700` | `#f7e1da` / `#ecc0b3` / `#b8381f` / `#9a2e1d` | cherry family | danger button and alert, errors |
| `card` | `#fbf4e4` | card | every raised surface (replaces `bg-white`) |
| `cream` | `#f5ead6` | cream | text and ticks on rust and ink, table head text |
| `mustard` | `#e8a93a` | mustard | Primary button, the active nav pill |
| `mustard-dark` | `#d4952a` | — | Primary hover |
| `teal` | `#2f8f89` | teal | (the family badge only) |
| `teal-deep` | `#1f6b66` | teal-deep | Badge accent tone (consumable), consumables segment |

The values are Campsites' `--rt-*` tokens wherever they exist (paper, card, cream, sand, ink, teal, teal-deep, cherry, mustard, mustard-dark) and the hub's Gear colours (rust `#a8462a`, rust-deep `#7f3320`). The rest of the scale steps are the planner's call.

**Contrast** (WCAG ratio, computed 2026-12-13; text needs 4.5):

| Pair | Ratio |
|---|---|
| gray-900 on paper | 12.64 |
| gray-700 on paper | 10.17 |
| gray-500 on paper, card, sand | 5.60, 6.17, 4.97 |
| gray-400 (placeholder) on card, paper | 5.07, 4.61 |
| accent-600 (links) on paper, card | 4.87, 5.36 |
| **accent-600 on sand** | **4.31: not allowed.** A link on sand uses accent-700 (6.43). |
| accent-700 on paper, on accent-50 | 7.26, 6.94 |
| cream on rust | 4.93 |
| cream on rust-deep | 7.35 |
| cream on ink | 12.81 |
| cream on teal-deep | 5.26 |
| ink on mustard, on mustard-dark | 7.39, 5.91 |
| teal-deep on card | 5.71 |
| success-700 on success-50 | 5.24 |
| warning-700 on paper, card, warning-50 | 4.90, 5.40, 5.03 |
| danger-700 on paper, danger-50 | 6.25, 6.02 |
| danger-500 on paper, card | 4.80, 5.29 |
| ink on sand | 11.2 |

Row hover is paper (`gray-50`), never sand, so a rust link in a hovered row stays at 4.87 or better.

### Fonts

Three families, **bundled with the app through Fontsource packages**, never loaded from Google (the planner's call: no outside request in the console check, no tracking, and it works offline on the local stacks). Archivo and Alfa Slab One are under the SIL Open Font License 1.1, and Yellowtail under the Apache License 2.0 (corrected after the plan review: the package's licence field).

| Token | Family | Package | Use |
|---|---|---|---|
| `--font-sans` | Archivo (variable, 400–800), then `system-ui, sans-serif` | `@fontsource-variable/archivo` | everything by default |
| `--font-display` | Alfa Slab One, then `serif` | `@fontsource/alfa-slab-one` | page titles, section titles, group headers, the panel's total, dialog titles |
| `--font-script` | Yellowtail, then `cursive` | `@fontsource/yellowtail` | the "Forge Outdoors" wordmark only |

The packages are pinned to exact versions (the repo pins every dependency), Latin subset, and imported once (in `src/main.tsx` or `src/index.css`).

### Shadows, text shadow, borders, radius

- **Shadows** (`@theme`): `--shadow-block: 5px 5px 0 0 var(--color-gray-900)` and `--shadow-block-sm: 3px 3px 0 0 var(--color-gray-900)`. These are hard, ink, offset shadows; GearForge has no soft shadows. ConfirmDialog's `shadow-lg` becomes `shadow-block`.
- **Text shadow:** `--text-shadow-block: 2px 2px 0 var(--color-gray-900)` (Tailwind v4's `text-shadow-*` namespace), for the wordmark and the panel's total only.
- **Borders:** `border-2` on controls (buttons, inputs, chips, checkboxes, pills, badges are `border-2` too), `border-3` on the frame (cards, the table card, the weight panel, the dialog), `border-b-4` under the header bar, `divide-dashed` for row dividers.
- **Radius:** `rounded-full` for pills (buttons, nav, chips, badges), `rounded-lg` for inputs and alerts, `rounded-xl` for cards, the table card and the weight panel, `rounded-2xl` for the dialog, `rounded` (4px) for the checkbox box.

## 5. Components (`src/components/ui/`)

Each keeps its name, file, props and behaviour, unless this section says otherwise. Only the classes change. Every focus ring is `focus-visible:ring-2 focus-visible:ring-gray-900 focus-visible:ring-offset-2 focus-visible:ring-offset-gray-50`, written below as **ink ring**, except on the header bar, where it's `ring-cream` with `ring-offset-accent-600` (**cream ring**).

- **Button / ButtonLink (`buttonStyles.ts`).** Four variants, as today.
  - **boxed (all but ghost):** `rounded-full border-2 px-4 py-2 text-sm font-bold`.
  - **primary:** `bg-mustard text-gray-900 border-gray-900 shadow-block-sm hover:bg-mustard-dark active:translate-x-px active:translate-y-px active:shadow-none`.
  - **secondary:** `bg-card text-gray-900 border-gray-900 hover:bg-gray-100`.
  - **danger:** `bg-transparent text-danger-700 border-danger-700 hover:bg-danger-50`.
  - **ghost:** `text-sm font-bold text-accent-700 hover:text-gray-900 hover:underline`.
  - **all:** the ink ring, `disabled:opacity-50 disabled:cursor-not-allowed`, and no press effect when disabled.
- **Input / Select / Textarea / WeightInput / MeasureInput (`fieldStyles.ts`).**
  - **label:** `text-sm font-semibold text-gray-900 mb-1`.
  - **field:** `rounded-lg border-2 border-gray-900 bg-card px-3 py-2 text-sm text-gray-900 placeholder:text-gray-400`, and on focus `border-accent-500` plus the ink ring.
  - **error:** `border-danger-500` and a `text-danger-700` message. **help:** `text-gray-500`.
  - **unit suffix (WeightInput, MeasureInput):** `text-gray-500`, with the field's right padding kept clear of it.
- **Checkbox.** It stays a real `<input type="checkbox">` with the same props: visually hidden (`peer sr-only`) and drawn as a box next to it.
  - **box:** `h-5 w-5 rounded border-2 border-gray-900 bg-card`.
  - **ticked:** `bg-accent-600` with a cream tick (an inline SVG, `aria-hidden`).
  - **disabled:** `opacity-50`. **focus:** the ink ring on the box.
  - **hit area:** the `<label>` gives at least 32×32px (padding with a matching negative margin), so the row doesn't move.
  - **label text:** `text-sm text-gray-700`, as now. The `label=""` plus `aria-label` use on trips keeps working.
- **Chip.** `rounded-full border-2 border-gray-900 px-3 py-1 text-sm font-semibold`, with the ink ring.
  - **on:** `bg-accent-600 text-cream`.
  - **off:** `bg-card text-gray-900 hover:bg-gray-100`.
- **Card.** `bg-card border-3 border-gray-900 rounded-xl shadow-block p-4`.
  - **New prop `flush` (boolean, default false):** no padding, plus `overflow-hidden`, for a list panel whose rows run to the edges. The kit and trip pages use it in place of their hand-made `bg-white border … rounded` div.
- **Table (`Table`, `THead`, `TBody`, `Tr`, `Th`, `SortTh`, `Td`).**
  - **wrapper:** an outer `bg-card border-3 border-gray-900 rounded-xl shadow-block overflow-hidden`, around an inner `overflow-x-auto` holding a `w-full text-sm` table. The table scrolls sideways inside the card at phone width, and the page never does.
  - **head:** `bg-gray-900 text-cream text-xs font-extrabold uppercase tracking-wider`, with cells `px-4 py-2.5`.
  - **body:** `divide-y divide-dashed divide-gray-300`; `Tr` gets `hover:bg-gray-50`.
  - **cells:** `px-4 py-2`. `numeric` adds `text-right tabular-nums`, as now.
  - **SortTh:** its button is `uppercase tracking-wider hover:text-gray-50` with the cream ring (it sits on ink). The ▲ / ▼ arrow is `text-cream`, invisible when the column isn't sorted. `aria-sort` stays as today.
- **ListRow.** `flex items-center gap-3 px-4 text-sm hover:bg-gray-50`.
  - **height:** `min-h-11 py-1.5` below `sm` (a 44px touch row), `sm:min-h-0 sm:py-1.5` above.
  - **name:** `text-gray-900`. **quantity and weight:** `tabular-nums text-right` in the same fixed widths (`w-10`, `w-20`).
  - **dividers:** rows in a group are separated by `divide-y divide-dashed divide-gray-300` on their container. The kit and trip pages wrap each group's rows in one `div` for that.
- **GroupHeader.** `flex items-center gap-3 bg-gray-100 border-y-2 border-gray-900 px-4 py-2`; the first header in a Card `flush` has no top border.
  - **title:** `flex-1 font-display text-lg text-gray-900`. **count:** `text-xs text-gray-600 tabular-nums`.
  - A link in the title uses `text-accent-700` (the contrast rule for sand, section 4).
- **WeightSummary: becomes the weight panel.** Props: `weight`, `unit`, and a **new optional `packed: { ticked: number; total: number }`**. `formatWeight` still formats every weight.
  - **frame:** `bg-card border-3 border-gray-900 rounded-xl shadow-block overflow-hidden`.
  - **band:** `bg-accent-600 border-b-3 border-gray-900 px-4 py-3`, holding the label "Total" (`text-xs font-extrabold uppercase tracking-widest text-cream`) and the total (`font-display text-2xl lg:text-3xl text-cream text-shadow-block tabular-nums`).
  - **body:** `p-4 space-y-3`.
    - **bar** (only when the total is above 0): `flex h-3 rounded-full border-2 border-gray-900 overflow-hidden`, `aria-hidden` (the figures say the same in text). Three segments sized by `style={{ width: '<n>%' }}`, each segment's grams ÷ total × 100: base `bg-accent-600`, worn `bg-gray-900`, consumables `bg-teal-deep`. These inline widths are the **only** inline styles allowed (Design.md says so). A zero segment isn't drawn.
    - **figures** Base, Worn, Consumables: each a small square swatch in its segment's colour (`aria-hidden`), the label (`text-xs font-extrabold uppercase tracking-wider text-gray-600`), and the value (`font-bold text-gray-900 tabular-nums`). They run in a row (`flex flex-wrap gap-x-4 gap-y-1`) below `lg` and stack with the value on the right (`flex justify-between`) from `lg`.
    - **no weight** (when `unweighedCount > 0`): the same words as today, `text-sm font-semibold text-warning-700`, above a `border-t-2 border-dashed border-gray-900 pt-3`.
    - **packed** (when `packed` is given and `packed.total > 0`): "Packed" and "4 of 18" (`font-bold tabular-nums`) on one line, above a `h-2.5 rounded-full border-2 border-gray-900 bg-cream` track with a `bg-mustard` fill sized the same inline way. Separated by the same dashed line.
- **Figures** (admin report). The same strip as today, with the weight panel's label and value styles: label `text-xs font-extrabold uppercase tracking-wider text-gray-600`, value `font-bold text-gray-900 tabular-nums`. It is not a panel.
- **Badge.** `inline-flex items-center rounded-full border-2 px-2 py-0.5 text-xs font-extrabold uppercase tracking-wide`, on `bg-card`, with the same three tones (and the same callers):
  - **neutral:** `border-gray-900 text-gray-900`;
  - **accent:** `border-teal-deep text-teal-deep`. The "accent" tone draws in teal, so consumable reads apart from rust links.
  - **warning:** `border-warning-700 text-warning-700`.
- **Alert.** `rounded-lg border-2 p-3 text-sm`, with the same four tone recipes as today, on the new scale values.
- **EmptyState.** The title becomes `font-display text-lg text-gray-900`. The rest stays the same.
- **Spinner.** Unchanged classes. It takes the new `gray-400` and `gray-500`.
- **ConfirmDialog.**
  - **overlay:** `bg-gray-900/60`.
  - **panel:** `bg-card border-3 border-gray-900 rounded-2xl shadow-block p-5`.
  - **title:** `font-display text-xl text-gray-900`.
  - **body, actions, Escape:** as today.
- **Pager.** Unchanged markup, so it takes the ghost buttons' new look.
- **PageHeader.** The h1 becomes `flex-1 font-display text-3xl sm:text-4xl leading-tight text-accent-600`. The back link and actions stay as today.
- **Nav: becomes the Forge Outdoors header bar.**
  - **bar:** `bg-accent-600 border-b-4 border-gray-900`, with an inner `flex flex-wrap items-center gap-x-4 gap-y-3 px-4 py-3`.
  - **brand:** a link to `/`, the family badge and the wordmark.
    - **badge:** `public/forge-outdoors-badge.svg`, copied byte for byte from Campsites, `alt=""`, 48px (56px from `sm`).
    - **wordmark:** "Forge Outdoors", `font-script text-3xl sm:text-4xl text-cream text-shadow-block`.
    - **app label** (Campsites' CAMPSITES label, as Gear) **(Shawn, naming)**: "Gear", `text-xs font-extrabold uppercase tracking-widest text-cream`, beside the wordmark. Like Campsites, it hides where the row is tight: `hidden sm:inline xl:hidden 2xl:inline`. That means it's hidden on phones, where the brand row also holds Sign out, and from 1280 to 1535px, where brand, pills and Sign out share one row.
    - **name:** the link's accessible name is "Forge Outdoors · Gear home".
  - **pills:** the links Gear, Kits, Trips, Locations, Maintenance, Logbook, Profile, then Admin for admins. Order, targets and the admin rule are as today.
    - **every pill:** `inline-flex items-center h-10 px-3 rounded-full border-2 border-gray-900 text-xs font-extrabold uppercase tracking-wider`, with the cream ring.
    - **off:** `bg-accent-700 text-cream hover:bg-gray-900`. **active:** `bg-mustard text-gray-900`.
  - **Sign out:** stays a `<button>` (it's an action) drawn as a mustard pill: the Primary button classes, with the cream ring in place of the ink ring. It sits at the bar's right end at every width.
  - **Widths:**
    - **from `xl` (1280px):** brand, pills, Sign out on one row.
    - **below `xl`:** the pills move to their own full-width row under the brand (`order-last w-full`), on one line that scrolls sideways (`flex-nowrap overflow-x-auto`). The page body never scrolls sideways.
  - **Display name:** no longer shown in the bar **(the planner's call: the mockup has none, Profile is one click away, and the name crowded the row)**. The `displayName` prop and its value in the signed-in layout are removed.
  - **Public pages:** the bar shows the brand only, with no pills and no Sign out. The public layout renders it (one Nav component with an explicit prop for this; the plan names the prop).

## 6. Layouts and page edits

Only these, beyond what the tokens and components change by themselves:

1. **Signed-in layout** (`RequireAuth.tsx`):
   - the page container becomes `max-w-6xl mx-auto px-4 sm:px-8 py-6 sm:py-8`;
   - Nav no longer gets `displayName`.
2. **Public layout** (`PublicLayout.tsx`): renders the brand-only header bar, then the same container.
3. **Trip page** (`TripDetailPage.tsx`):
   - **two columns from `lg`:** `lg:flex lg:items-start lg:gap-6`. The left column (`flex-1 min-w-0`) holds the add panels, the empty state and the list. The right column (`lg:w-80 lg:shrink-0`) holds the weight panel. Below `lg`, the panel comes first and the list follows. The date form and the archive section stay where they are, above and below the columns.
   - **list panel:** `Card flush` replaces the hand-made div. Each group's rows sit in a `divide-y divide-dashed divide-gray-300` container.
   - **kit link:** the link in a kit's group header uses `text-accent-700` (on sand, section 4).
   - **packed:** the panel gets `packed`, where ticked = rows with `checkedAt` set and total = all rows, across every group. That is the same data the group counts use today **(the planner's call: it was in the approved mockup and needs no new query)**.
4. **Kit page** (`KitDetailPage.tsx`): the same two columns, `Card flush` and kit-link changes as the trip page. No `packed` (kits have no ticks).
5. **`index.html`:** a `<link rel="icon" type="image/svg+xml" href="/forge-outdoors-badge.svg">`, and the `<title>` becomes **"Gear · Forge Outdoors"** (Campsites' "Campsites · Forge Outdoors"; one title for every page, as today) **(Shawn, naming)**.
6. **The app's name in the copy (Shawn, naming).** Every user-visible "GearForge" in `src/` becomes "Gear", and nothing else in those strings changes:

   | File | Today | Becomes |
   |---|---|---|
   | `src/pages/HomePage.tsx` | page title "GearForge" | "Gear" |
   | `src/pages/SetupPage.tsx` | "Welcome to GearForge"; "GearForge is invite-only during the beta. …" | "Welcome to Gear"; "Gear is invite-only during the beta. …" |
   | `src/pages/SignUpPage.tsx` | "You have an invite to GearForge. …" | "You have an invite to Gear. …" |
   | `src/components/auth/RequireAuth.tsx` | "Your access to GearForge is paused. …" | "Your access to Gear is paused. …" |
   | `src/pages/admin/AdminPage.tsx` | "… GearForge keeps no page-view logs."; "Nobody uses GearForge yet." | "… Gear keeps no page-view logs."; "Nobody uses Gear yet." |
   | `src/pages/admin/AdminUsersPage.tsx` | "… “Your access to GearForge is paused” …"; "They get their GearForge access back."; "Everyone who uses GearForge. …" | the same with "Gear" |
   | `src/components/ui/Nav.tsx` | the "GearForge" home link | replaced by the brand (section 5) |

   Comments keep "GearForge" (non-goals). On `main`, 6 comment lines in `src/` say it (`src/auth/account.ts`, `src/lib/vocabulary.ts`, `src/lib/admin.ts`, and the admin pages), so the check skips lines that start as a comment **(Codex gate, spec round 4)**:

   ```bash
   grep -rn 'GearForge' src/ index.html | grep -vE '^[^:]+:[0-9]+:\s*(//|/?\*|\{/\*)'   # user-visible "GearForge" (comments skipped)
   ```

   The planner ran it on `main` (`1f6b08e`, GNU grep 3.12): it prints exactly the 12 lines in the table above (11 in `src/`, plus `index.html`'s title) and no comment line. After the edits it prints nothing.

No other page file changes, apart from the name edits in item 6. Every other page takes the new look through the tokens and the restyled components. A one-off colour class in a page (`text-gray-500`, `text-accent-600`, `border-gray-200`…) is kept as it is and reads in the new palette.

## 7. The loop's rule files

- **`docs/superpowers/Design.md`** is rewritten as **"GearForge design system (Forge Outdoors look)"**. The status line names this spec. The sections are:
  - the principles, keeping "dense, not cramped", "numbers line up", "one way to do each thing";
  - the section 4 token table with brand names and the contrast rule for sand;
  - typography, spacing (the default scale with 2.5, 5, 8 and 11 added), radius and elevation (the two block shadows; no soft shadows);
  - every component recipe in section 5, and the layouts in section 6.

  The GearForge-specific entries (location tree, event history, care tasks, photos, logbook, pager) keep their structure and wording, with their class names updated where they name a changed token use. The "What not to do" list keeps every rule and adds: no Google Fonts or other font URLs, no inline style except the weight panel's bar and track widths.
- **`docs/superpowers/style-task.md`**, the self-check:
  - the shadow grep is replaced by this exact line, which fails on Tailwind's soft shadows (`shadow`, `shadow-sm`, `-md`, `-lg`, `-xl`, `-2xl`, `-inner`) anywhere, ConfirmDialog included, and passes `shadow-block`, `shadow-block-sm` and `shadow-none` (a name that continues past the size, with `-` or a letter, doesn't match). The planner tested it on samples, including a line holding both `shadow-block` and `shadow-md`, which it catches **(Codex gate, spec round 1)**:

    ```bash
    grep -rnP '\bshadow(?:-(?:sm|md|lg|xl|2xl|inner))?(?![-\w])' src/ --include='*.ts' --include='*.tsx'   # soft shadows (only the block shadows are allowed)
    ```

    Why `shadow-none` passes **(rebuttal, Codex gate, spec round 2)**: after `shadow` the optional size group doesn't match `-none`, and the lookahead `(?![-\w])` then sees `-` and fails, so there is no match. The planner ran it (GNU grep `-P`, 2026-12-13) on `shadow-none`, `x active:shadow-none y` and `className="shadow-block-sm active:shadow-none"`: no match, exit 1. The same run matched `shadow-lg`, a bare `shadow`, `shadow-sm`, `shadow-inner`, `shadow-2xl`, and `shadow-block shadow-md` on one line.
  - the component list adds nothing (no new component; `Card` gains `flush`);
  - a new check fails on `fonts.googleapis.com` or `fonts.gstatic.com` anywhere in `src/` or `index.html`;
  - a new check fails on `style={{` outside `src/components/ui/WeightSummary.tsx`.

  Every self-check must print nothing on the finished branch.
- **The loop prompt, ratify prompt and gate scripts** are unchanged. They already point UI work at `Design.md` and `style-task.md`.

## 8. How it's checked

- **The gate**, unchanged:
  - `db reset` + `test db`, with the same **753** tests passing (no database change);
  - the dev seed;
  - `supabase gen types` with `database.types.ts` byte-identical;
  - lint, typecheck, the production build;
  - the console check (signed out, then as Pat, Sam and the admin).
- **The style self-check** in `style-task.md` (as updated) prints nothing.
- **The name:** section 6 item 6's check prints nothing.
- **Contrast:** no text pairing outside the section 4 table appears in the components. Ratify checks it by reading the diff.
- **The planner's look check before the merge.** Screenshots from the loop server's review app (port 5173, production build) at 1440×900 and 390×844, as Pat, compared against the canvas's B artboards and listed in the PR, of:
  - **signed out:** home, sign in;
  - **as Pat:** My gear, a gear item (with History, Care and Photos), Kits, a kit, Trips, Boundary Waters, Locations, Maintenance, Logbook, Profile;
  - **as the admin:** Admin.

  Every screenshot must show the new look and no blue or white surface, the header on one row at 1440 and a scrolling pill row at 390, and the weight panel beside the list at 1440.
- **The Codex gate** on the spec, on the plan, and on each task PR, as always.

## 9. Where it lands

| File | Change |
|---|---|
| `package.json`, `package-lock.json` | three Fontsource packages, exact versions |
| `public/forge-outdoors-badge.svg` | new: copied from Campsites |
| `index.html` | the favicon link |
| `src/index.css` | the `@theme` tokens, fonts, shadows, text shadow (section 4) |
| `src/main.tsx` (or `index.css`) | the font imports |
| `src/components/ui/*` | the restyles in section 5 (Button styles, field styles, Checkbox, Chip, Card, Table, ListRow, GroupHeader, WeightSummary, Figures, Badge, Alert, EmptyState, ConfirmDialog, PageHeader, Nav) |
| `src/components/auth/RequireAuth.tsx`, `src/components/PublicLayout.tsx` | section 6, items 1–2 |
| `src/pages/trips/TripDetailPage.tsx`, `src/pages/kits/KitDetailPage.tsx` | section 6, items 3–4 |
| `src/pages/HomePage.tsx`, `SetupPage.tsx`, `SignUpPage.tsx`, `admin/AdminPage.tsx`, `admin/AdminUsersPage.tsx` | section 6, item 6 (the name only) |
| `docs/superpowers/Design.md`, `docs/superpowers/style-task.md` | section 7 |
| `docs/superpowers/specs/2026-12-13-gearforge-look-and-feel-design.md` | this spec, copied into the repo with the plan (as for earlier pieces) |

No file under `supabase/`, `forge/`, `src/lib/` or `src/auth/` changes, and no page file other than those named.

## 10. Left to the builder (plan)

- **Prove the utilities first.** Tailwind drops an unknown class silently, so no check would catch a typo in a recipe. The first task's first step builds the app and greps `dist/assets/*.css` for one rule of each utility this spec relies on that GearForge doesn't use yet: every utility in sections 4–6 that no file under `src/` on `main` (`1f6b08e`) uses yet. The planner computed the list from this spec against `main` (each recipe class without its variant prefix, compared with every class-like word in `src/`) **(Codex gate, spec rounds 1–2)**:

  `bg-card` `bg-cream` `bg-gray-900/60` `bg-mustard` `bg-mustard-dark` `bg-teal-deep` `bg-transparent` `border-2` `border-3` `border-b-3` `border-b-4` `border-t-2` `border-y-2` `border-dashed` `border-danger-700` `border-gray-900` `border-teal-deep` `border-warning-700` `divide-dashed` `divide-gray-300` `flex-nowrap` `font-bold` `font-display` `font-extrabold` `font-script` `gap-6` `gap-y-3` `h-10` `h-2.5` `h-3` `h-5` `justify-between` `leading-tight` `min-h-0` `min-h-11` `order-last` `overflow-hidden` `p-5` `px-8` `py-2.5` `py-3` `py-8` `ring-cream` `ring-gray-900` `ring-offset-2` `ring-offset-accent-600` `ring-offset-gray-50` `rounded-2xl` `rounded-lg` `rounded-xl` `shadow-block` `shadow-block-sm` `shadow-none` `shrink-0` `text-2xl` `text-3xl` `text-4xl` `text-cream` `text-gray-50` `text-lg` `text-shadow-block` `text-teal-deep` `tracking-wider` `tracking-widest` `translate-x-px` `translate-y-px` `w-5` `w-80`

  (`peer` is left out: it's a marker with no CSS rule of its own.) The recipes use no other one-side border: no `border-b-2`, and no `border-l-*` or `border-r-*`. The step checks each class's rule in the built CSS (escaped as Tailwind writes it, e.g. `.h-2\.5`, `.bg-gray-900\/60`). If the plan adds a utility the list lacks, it adds it to the list. The step's own check says so; a missing one stops the task (BLOCKED), never a workaround. The planner could not compile it on the planning machine (no `node_modules` there).
- **Task split.** The planner's suggestion: Task 21 does the tokens, fonts, favicon, `Design.md`, `style-task.md` and every component except Nav and WeightSummary. Task 22 does Nav, both layouts, the weight panel, the kit and trip pages, the title and the name edits. Each task ends with the gate green.
- **The Fontsource versions** (current at planning time, pinned), and whether the imports go in `main.tsx` or `index.css`.
- **The Checkbox's exact markup** (sibling tick vs a `group`), within section 5's rules.
- **The name of Nav's public-only prop.**
- **Any arbitrary-value need the recipes missed.** It becomes a token in `@theme` and a line in `Design.md`, never a `[…]` class.
