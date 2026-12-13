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

---

# GearForge v1.7: architect decisions (2026-12-12)

For `ralphloop/task.md`, Task 20, on the `plan/task-20` branch. Silence counts as yes for every **Default stands** line. Numbering continues from v1.6's (D81 to D91, above).

The spec's own decisions (`docs/superpowers/specs/2026-12-12-gearforge-photos-design.md`, approved by the Codex gate) are recorded in `task.md` as facts, not repeated here: a child table with no `household_id`; household-only rows and files, with reads for suspended and never-set-up members (D91); 20 photos and one main photo kept by the database under a per-item advisory lock; the path shape and `gear.is_photo_path_mine`; a private 5 MB JPEG-only bucket with no update policy; files removed before rows and before the item; the conversion (orientation applied, 2,048 px, quality 0.85, no EXIF); the card between Care and History.

**Who decides:** the Codex gate approves specs, plans and these decisions (Shawn approves only deploys). Every line below is the planner's call.

## Must answer before doloop.sh

None. The authorization rule is the spec's (section 4) and D80's. The one infrastructure fact, the Storage service running on the loop server's GearForge stack, was done before this plan (spec section 7) and is checked by Task 20 Step 1, which stops with `BLOCKED:` if it isn't. No existing grant, policy, definer function, loop file or `config.toml` changes.

## Default stands unless you object

D92: The database's messages: a 21st photo raises "An item holds up to 20 photos." and unsetting the main photo "Make another photo the main one instead." (both `23514`). The card checks the limit before uploading, so people normally see the card's own sentence. Other: shorter technical messages.

D93: The advisory lock is the two-key form `pg_advisory_xact_lock(20261212, item_id)`; the first key marks it as the photos lock, so it can't collide with another feature's single-key lock on the same id. Other: a hash of a name.

D94: A refused file's message names it: "<name> isn't a photo this browser can read.", "<name> couldn't be converted." or "<name> is still over 5 MB after resizing." All refused and skipped files show together in one warning Alert after the batch (spec: "show together"). Other: a toast per file.

D95: The file input accepts JPEG, PNG and WebP (the spec's list), not HEIC: Chromium and Firefox can't decode it, and iPhones' browsers hand a JPEG to the page. Other: `image/*`, refused per file when the browser can't read it.

D96: Signed URLs are made fresh on every load of the card, for an hour, and not refreshed; a page left open longer shows broken images until it is reloaded or a photo is changed (which reloads). Other: a refresh timer.

D97: A caption is trimmed; a blank one is stored as no caption. The caption editor is not offered for a photo whose file is missing (only Make main and Delete); its caption still shows.

D98: `removeItemPhotoFiles` lives in `src/lib/photos.ts` and `ItemFormPage` calls it before `deleteItem`; `src/lib/items.ts` doesn't change (the spec allowed either).

D99: The file input is visually hidden (`sr-only`, out of the tab order), opened by the Add photos button; it keeps the label "Choose photos", which the photos check uses.

D100: Deleting the main photo asks "Delete this photo?" with "The newest other photo becomes the main one. This can't be undone."; any other photo, "This can't be undone."

D101: The concurrency rules are proven by a command in Task 20's Verify, not by `02400`: pgTAP runs in one session and can't hold two transactions open. The command's first session holds its insert open for 2 seconds while the second inserts. The triggers' single-session behaviour (first photo main, make main, the unset refusal, promotion on delete, the cascade) is `02400`'s.

D102: The photos check reaches 19 photos with rows whose files don't exist (the missing-file case uses one too), and at its start and end it deletes any file in the bucket that has no row, directly in SQL with Storage's `storage.allow_delete_query` setting. That is the local stack's own clean-up of the check's files, never the app's way of deleting. Other: deleting through the Storage API as Pat, which leaves files from a crashed run behind.

D103: "A file already gone counts as removed" relies on the Storage API's `remove`, which returns the files it removed and no error for a missing one; the photos check deletes a photo whose file is missing to prove it.

D104 (found in the Verify replay): v1.5's care check asserts that an item's page has exactly the headings `Care|History`. The Photos card, placed between them by the spec, adds a heading, so that one case now fails. The earlier checks are taken unchanged from the plan on `main` (tests are never weakened, Global Constraints 4), so Task 20's Verify expects the care check to fail exactly that case, as it does for v1.3's details check (D59, D73). The photos check asserts the new order exactly (`Care|Photos|History`) and the "No care tasks yet." line that the failing case also covered. Other: moving the Photos card below History, against the spec.

D105 (round 1, F5, for the gate): `gear.lock_item_photos` stays as the spec gives it, executable by `authenticated`. Anyone signed in can call it through the API for any item id, but the lock lasts only for that one request, so the most it does is make another person's photo change wait a moment. Other: inline `pg_advisory_xact_lock(20261212, …)` in the three triggers and drop the helper (a spec change).

D106 (round 1, F6, for the gate): An item deleted other than through the gear form (straight through the API, by another app on the same project, or by a household or account cascade) leaves its photos' files in Storage, where nobody can reach them. The spec's sentence on when a file is left behind covers only the app's own flows. `removeItemPhotoFiles` now lists the item's folder after the removal and refuses the delete if any of its files are still there, because Storage reports success for files its rules kept (the photos check plays that). A sweep of files without rows, using the service role, is a later follow-up, not this task. Other: a server-side delete function for items (it can't delete files either, because the database can't call the Storage API).

D107 (round 1, F8, for the gate): Someone a kit is shared with who opens an item in it sees the Photos card as empty ("No photos yet."), with Add photos enabled, and an upload fails with the database's message. The History and Care cards behave the same way since D80, because all three are household-only. Hiding the household-only cards from people who aren't members is a follow-up for all three together. Other: hide the Photos card alone now.

D108 (round 1, F4): A converted photo is drawn on white, so the transparent parts of a PNG or WebP are stored white, not black (JPEG has no transparency). The photos check uploads a PNG that is clear on its left half and finds white there.

D109 (Codex gate on the plan, round 1): The app's Make main and Delete call `gear.make_item_photo_main(p_photo_id)` and `gear.delete_item_photo(p_photo_id)`, `security invoker` functions that take the item's lock before touching any row; the spec is revised to say so. The column grants (update of `is_main`, delete) stay, because invoker functions need them, so a direct API update or delete still works under every rule and can, at worst, meet a deadlock error against a concurrent change; it never leaves wrong data. Make main raises `42501` when nothing was changed (not the caller's photo, or gone); Delete is silent, like a direct delete of a row that is already gone. Other: `security definer` functions with the grants revoked (each definer needs `01000` test 9 to name it, and that test file can't change).

D110 (v1.7.1, Codex gate on Task 20's first PR): After removing an item's files, `removeItemPhotoFiles` checks them with one `createSignedUrls` call on exactly those paths (an entry with a URL is a file still there), not by listing the item's folder, whose first 1,000 entries could miss one. It replaces the listing in D106; the rest of D106 stands. Other: page through the folder listing.
