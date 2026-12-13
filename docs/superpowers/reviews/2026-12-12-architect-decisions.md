# GearForge v1.6: architect decisions (2026-12-12)

For `ralphloop/task.md`, Task 19, on the `plan/task-19` branch, revised after plan-adversary round 1 (0 High, 0 Med, 3 Low; `docs/superpowers/specs/2026-12-12-gearforge-v1.6-plan-adversary-r1.md`). Silence counts as yes for every **Default stands** line. Numbering continues from v1.5's file (D65 to D80).

The spec's own decisions (`docs/superpowers/specs/2026-12-12-gearforge-logbook-design.md`, approved by the Codex gate) are recorded in `task.md` as facts, not repeated here: a `security_invoker` view and a `security invoker` search function; a literal `strpos` search, never a pattern; the kind filter, order and range applied to the function's result by one client helper; the newest 100, then 100 more; the CSV's columns, guard, quoting, BOM and line endings; an export in batches of 1,000 that stops with an error rather than offering a partial file; the page in the nav after Maintenance.

**Who decides:** since 2026-12-12 the Codex gate approves specs, plans and these decisions (Shawn approves only deploys). Every line below is the planner's call.

## Must answer before doloop.sh

None. The authorization rule is the spec's (section 4) and D80's: the logbook runs as the caller, so `gear.item_event`'s household-only read policy decides what anyone sees. No grant on an existing object, loop file or infrastructure changes.

## Default stands unless you object

D81: The CSV's Kind column holds the kind's label as the chips show it (`Repair`); the page's badge shows it in lower case, as the item page's History does (task.md: Task 19 Step 2, `logbookCsv`). Other: the stored key (`repair`).

D82: The search applies 300 ms after typing stops (`SEARCH_PAUSE_MS`). The box shows what is typed at once; the address and the list follow (Task 19 Step 2, `LogbookPage`). Other: a search button.

D83: The count reads "1 entry" for one and "N entries" otherwise, with thousands separators ("1,213 entries"). Download CSV is disabled when nothing matches, as well as while it builds (Task 19 Step 2). Other: always enabled, downloading a header-only file.

D84: `search_text` joins the gear name, title and notes with a line break, so a search never runs from one field into the next (`02300` test 16); the search box is one line, so a search can't hold one. Other: a space, which would let "tent fixed" match a tent's "Fixed the zip".

D85: Any failed export batch (an error as well as an empty batch) shows "The export stopped early. Try again." and offers no file; a failed count shows its own message (Task 19 Step 2, `loadAllEntries`). Other: the raw error message for a failed batch.

D86: Show older entries pages by offset, like the rest of the app, and drops an entry it already shows (by id). An event deleted while the page is open can shift the offsets so that one older entry is skipped until the page is reloaded. Other: keyset paging by (`occurred_on`, `id`), which PostgREST can express only with an `or` filter on two columns.

D87: The export reads every matching entry into memory, 1,000 per request, before building the file. A household's logbook holds thousands of entries, not millions. Other: streaming the file.

D88: The logbook check makes its 1,205 entries with one `generate_series` insert through `psql`, dated before 2020, and deletes them, with its other `CHECK` events and items, at the end. It simulates a server capped at 500 rows a request, an empty batch and a slow server with Playwright's request interception (Task 19 Step 3).

D89: The search box is labelled "Search gear, titles and notes". Year headings are Group headers without a count, because only the loaded entries are known (Task 19 Step 2, Design.md: Logbook).

D90: `type_name` is the item's primary type's name; an item with no primary type shows none, and its CSV Type cell is empty (`02300` test 5).

D91 (round 1, F2): `gear.logbook_entries` doesn't refuse a suspended or never-set-up caller, unlike GearForge's other functions (Global Constraints 9). It only reads, through `gear.item_event`'s read rule, which doesn't refuse them either, so a refusal would hide nothing they can't already read. Other: a `plpgsql` function that raises `42501` first (it could no longer be inlined, and the view would still be readable).
