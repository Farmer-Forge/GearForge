# GearForge: the logbook (every piece of gear's history in one place, with an export) (design)

- Date: 2026-12-12
- Status: **approved by the Codex gate, 2026-12-12** (round 1: three Meds, fixed; round 2: one Med, fixed; round 3: `CODEX: APPROVE`). Every **(the planner's call)** was accepted. Since 2026-12-12 the Codex gate approves specs and Shawn approves only deploys.
- Piece 4 of 5 of the gear record extensions (the shared to-do list: "a timeline … over `item_event`: mostly app work, after item 3 (Concept 3)"). Builds on Tasks 17–18 (v1.5.1, `main` `6d75607`). Piece 3's spec handed it "the logbook timeline across all gear".
- Built by: GearForge's loop as **Task 19**, one plan (v1.6), architect → adversary → Codex gate → `doloop.sh` → the planner's check → Codex gate → merge.
- Inputs (kept outside the repository): the concept doc (Concept 3: "a minimalist, diary-style logbook … a clear, high-signal timeline of each piece of gear's life", "a legacy logbook they can export or share cleanly with family"), piece 3's event log.

## 1. What and why

A long-time owner wants one record of everything that has happened to their gear over the years (rivers run, repairs, modifications, inspections) that they can read like a diary and take with them. Task 17 shows one item's history on its page. Piece 4 adds the **Logbook**: every event across the household's gear, newest first, grouped by year, filterable, and downloadable as a CSV file.

## 2. Goals, non-goals, anti-goals

**Goals**
- A **Logbook** page listing every event on the household's gear, archived gear included, newest first, under year headings.
- Filter by kind, and search by gear name, title or notes.
- Load older entries on demand, so a decades-long logbook stays quick.
- **Download CSV:** every entry matching the current filters, in a file a spreadsheet opens cleanly.

**Non-goals (later)**
- Usage history worked out from trips (nights or trips per item): the *Later* "Logbook" item on TODO.md.
- Photos on events (piece 5).
- Sharing the logbook with family, printing or PDF.
- Adding, editing or deleting events from the logbook. They stay on the item's page, where Task 17 put them.
- Date-range filters, cost totals, charts.

**Anti-goals**
- **Another household seeing an event.** D80's household-only reads hold for the logbook and the export, a collection share included.
- **A CSV that runs a formula** when opened in a spreadsheet (CSV injection).
- **Anything else changing:** the item page's History and Care, maintenance, the gear list, kits, trips, locations.

## 3. Approaches

- **A. A `security_invoker` view, `gear.logbook`, read through a `security invoker` function `gear.logbook_entries(p_query)` (chosen) (the planner's call; accepted by the Codex gate).** One row per event with its item's name, archived flag and primary type name, plus a lower-case `search_text`. The function adds the literal search (section 4); the page applies the kind filter, the order and the range to its result, as PostgREST allows on a set-returning function. The view runs as the caller, so `gear.item_event`'s household-only policy (D80) and `forge.item`'s own policy apply unchanged.
- **B. Read `gear.item_event` and join the item names in the app.** Rejected: PostgREST can't embed `forge.item` from `gear` across schemas, so searching by gear name would need every item loaded first.
- **C. A `security definer` function.** Rejected: it would have to repeat the household rule by hand, which is the mistake D80 just fixed.

## 4. Data

**`gear.logbook`** (a view, `security_invoker = true`): `id`, `item_id`, `item_name`, `item_is_active`, `type_name` (the item's primary type's name, null if none), `kind`, `occurred_on`, `title`, `notes`, `cost`, `performed_by`, `care_task_id`, `created_at`, and `search_text` = lower-case item name, title and notes. `select` is granted to `authenticated` only (`anon` gets nothing); `service_role` as usual. **`gear.logbook_entries(p_query text default null)`** (`returns setof gear.logbook`, `language sql`, `stable`, `security invoker`, `search_path = ''`): every row of `gear.logbook` when `p_query` is null or blank after trimming, else the rows whose `search_text` contains `lower(btrim(p_query))` as a **literal substring** (`strpos(...) > 0`). **No pattern matching anywhere:** `%`, `_`, `\` and `*` in a search are ordinary characters. (`ilike` was rejected because PostgREST also turns `*` into a wildcard, and that can't be escaped.) `execute` is granted to `authenticated` only. **(Codex gate, spec round 1)**

**Every read goes through `gear.logbook_entries`** (`supabase.schema('gear').rpc('logbook_entries', { p_query }, { count: 'exact' })`). The search is the function's only input. **The kind filter is applied by PostgREST to the function's result** (`.eq('kind', …)`), and so are the order and `.range(…)`. **The exact count, each page of 100 and each export batch are all built by one client helper in `src/lib/logbook.ts` that takes the same search and kind**, so they can't disagree. Every object the view and function name is schema-qualified (`gear.`, `forge.`, `pg_catalog.`), as `search_path = ''` requires. **(Codex gate, spec round 2)**

No new table and no change to `gear.item_event`, `gear.care_task` or ForgeDB.

**Order:** `occurred_on` desc, then `id` desc (the newest entry first within a day, as on the item page), on **every** request: each page of 100 and each export batch. The count is exact (`count: 'exact'`) over the same filters. **(Codex gate, spec round 1)**

## 5. Behaviour

**Logbook page (`/logbook`, in the nav after Maintenance) (the planner's call):**
- **Header:** "Logbook", with "N entries" for the current filters (an exact count) and a **Download CSV** button.
- **Filters:**
  - Kind chips: All, then the eight kinds in the order of the event form.
  - A search box (gear, title or notes), matched case-insensitively as a substring.
  - Both kept in the URL (`?kind=repair&q=zip`), like My gear's filters. The search applies after a short pause in typing.
- **Entries:** under a year heading (`2026`), one line each:
  - the date (`Nov 30, 2026`), the kind, the title;
  - the gear: its name, a link to its page; an **archived** badge if archived; its type in muted text;
  - the cost (`$12.50`) and who did it, when set;
  - the notes under the line, as on the item page.
- **Loading:** the newest **100** first, then **Show older entries** loads the next 100, until there are none left. **(the planner's call)**
- **Empty states:**
  - no events at all: "Nothing logged yet. Log events from a piece of gear's page.";
  - nothing matches the filters: "No entries match."
- **Errors:** an `Alert` with the message, like the other pages.

**Download CSV (the planner's call):**
- Every entry matching the current filters (not just the loaded ones). The export first gets the exact count, then fetches batches of 1,000 by range in the order above, continuing from however many rows actually came back. So a server that caps responses below 1,000 (PostgREST's `max_rows`) slows the export down but never shortens it.
- **It stops with an error if a batch comes back empty before the count is reached, or the total doesn't match it.** The error reads "The export stopped early. Try again." and no file is offered. It never downloads a partial file. **(Codex gate, spec round 1)**
- Columns: `Date` (`YYYY-MM-DD`), `Gear`, `Type`, `Kind`, `What happened`, `Notes`, `Cost` (a plain number, `12.50`), `Done by`, `Archived` (`yes`/`no`).
- RFC 4180 quoting: fields with a comma, quote or line break are quoted, and quotes are doubled. UTF-8 with a byte-order mark, so a spreadsheet reads accents correctly. Line endings `\r\n`.
- **Formula guard, then quoting:** every **text** cell (Gear, Type, Kind, What happened, Notes, Done by) starting with `=`, `+`, `-`, `@`, a tab, a carriage return or a line feed gets a leading `'`. That happens first; RFC 4180 quoting is applied to the result. Numbers (Cost), dates (Date) and Archived are written as they are and never guarded. **(Codex gate, spec round 1: line feed added)**
- The file is named `gearforge-logbook-YYYY-MM-DD.csv` (today's local date). While it builds, the button is disabled and reads "Preparing…".

## 6. Glossary (`CONTEXT.md`)

**Logbook**: every event on the household's gear in one list, newest first; the item page's History is one item's part of it. **(the planner's call)**

## 7. Where it lands

- **Task 19:**
  - migration `20261212000100_create_logbook.sql` (the view and its grants);
  - test `02300_logbook.test.sql`;
  - `src/lib/logbook.ts` (load, count, the CSV builder);
  - `src/pages/logbook/LogbookPage.tsx`, `App.tsx`, `Nav.tsx`;
  - `Design.md` (the logbook list) and `CONTEXT.md` (Logbook);
  - a logbook browser check.
- **Tests (database):**
  - the household's own events show, archived gear's included, with the item name and the primary type name;
  - another household sees none, and a person a collection is shared with sees none (D80), through the view and through `gear.logbook_entries`;
  - `anon` can neither read the view nor execute the function;
  - the view is `security_invoker`, and the function is `security invoker`;
  - search: by name, by title and by notes, case-insensitively; a blank query returns everything; `%`, `_`, `\` and `*` match only themselves.
- **Tests (browser):** the nav link; the empty state; the year headings and order; the kind chips and the search, both kept in the URL; the archived badge; Show older entries after 100; the search with `%` and `_` in it (matching literally); the CSV's header, quoting, BOM and CRLF; the formula guard on `=`, `+`, `-`, `@`, tab, carriage return and line feed in text cells, but not on a cost; an export of more than 1,000 matching entries (multi-batch) with its row count equal to the filtered count; Sam seeing none of Pat's.
- **Not changed:** ForgeDB, the seed, `gear.item_event`, `gear.care_task`, `gear.care_due`, the item page.
- **Earlier checks rerun:** events, care, gear, paging, sort and locations; details with its one expected failure (D59).

## 8. Left to the builder (plan)

- File and component names, test numbering, exact markup.
- How the CSV download is triggered in the browser (a Blob URL), and how the browser check reads the file.
- The debounce length for the search.
- How the browser check makes more than 1,000 events (for example a `generate_series` insert as Pat's household, removed afterwards).
