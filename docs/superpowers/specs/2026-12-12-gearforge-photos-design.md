# GearForge: photos of gear (design)

- Date: 2026-12-12
- Status: **approved by the Codex gate** (`CODEX: APPROVE`, round 4, 2026-12-12; since 2026-12-12 the gate approves specs; Shawn approves only deploys). Round 1: `CHANGES REQUESTED` (1 High, 5 Med), all addressed below and marked **(Codex gate, spec round 1)**. Round 2: `CHANGES REQUESTED` (2 Med: 10-digit ids, the function grants), addressed and marked **(Codex gate, spec round 2)**. Round 3: `CHANGES REQUESTED` (1 Med: the test list's wording for the path helper), addressed **(Codex gate, spec round 3)**. Round 4: `APPROVE`, no High or Med. **Revised after the plan's Codex gate, round 1** (1 Med: a delete of the main photo and a make main at the same moment could deadlock): the app's Make main and Delete go through two functions that take the item's lock first; marked **(Codex gate, plan round 1)**. Every call not taken from the inputs is marked **(the planner's call)**.
- Piece 5 of 5 of the gear record extensions (the shared to-do list: "A private `item-photos` bucket and `item_photo`, under `<household_id>/<item_id>/…`. It's last because no loop has worked with Storage before. Known draft gaps: the `::integer` cast on the path's first folder can error; nothing checks the path's item belongs to that household; and people who see an item through a shared collection can't load its photos."). Builds on Tasks 17–19 (`main` `cb7d900`).
- Built by: GearForge's loop as **Task 20**, one plan (v1.7), architect → adversary → Codex gate → `doloop.sh` → the planner's check → Codex gate → merge.
- Inputs: the concept doc ("an `item_photo` table (many per item: before/after repairs, receipts, labels), files in a private Storage bucket under `<household_id>/<item_id>/…`, one optional 'main' photo per item, optional link to the event it documents"), the 2026-11-27 draft SQL (section 3 and its storage policies), D80 (household-only reads for an item's own records).

## 1. What and why

A gear record without a picture is hard to recognise years later, and the things worth keeping (a receipt, a serial-number label, a repair before and after) are easiest kept as photos. Piece 5 adds **photos** to a piece of gear: several per item, one of them the main photo, each with an optional caption, kept privately for the household.

## 2. Goals, non-goals, anti-goals

**Goals**
- A **Photos** card on a gear item's page: add photos, see them, give each a caption, pick the main one, delete one.
- The main photo first and larger; the others after it, newest first.
- Photos are private to the household that owns the item.

**Non-goals (later)**
- Linking a photo to an event, and photos in the History or the Logbook (**the planner's call**: the concept calls it optional; it adds a second form and a second place photos show, and can come later without a schema break: a nullable `item_event_id` added then).
- A photo on My gear, kits or trips (a thumbnail column means a signed URL per row).
- Sharing photos with people a collection is shared with (see anti-goals), public links, albums, reordering by hand, cropping or rotating in the app, non-image files (PDF manuals).
- The hosted project: this piece runs on the local stacks only, like everything GearForge has built so far.

**Anti-goals**
- **Another household, or a person a collection is shared with, seeing or changing a photo.** D80's rule for an item's own records (household-only) holds for the rows and the files alike. This closes the draft's third gap by decision, not by accident.
- **A file under a path that names another household or another household's item**, or a path the policies can't parse, getting written or read. (The draft's first two gaps.)
- **A photo carrying where it was taken.** Phone photos hold GPS coordinates in their EXIF data; an uploaded photo must not keep them.
- **Anything else changing:** History, Care, the Logbook, My gear, kits, trips, locations; ForgeDB.

## 3. Approaches

- **A. A `gear.item_photo` table plus a private Storage bucket, with storage policies on the bucket's objects (chosen) (the planner's call).** The row holds what the app lists (caption, main flag, the path); the file lives in Storage under `<household_id>/<item_id>/<uuid>.jpg`. Both are household-only. The page shows files through short-lived signed URLs.
- **B. Store the image bytes in Postgres (`bytea`).** Rejected: large rows in every backup and through the API, and no CDN-style serving later.
- **C. A public bucket with unguessable names.** Rejected: a leaked URL is a leaked photo forever, and it breaks the household-only anti-goal.

## 4. Data

**`gear.item_photo`** (GearForge's own table, in `gear`; no ForgeDB change):
- `id` (identity), `item_id` → `forge.item` (cascade), `storage_path` (text, unique, not null), `caption` (up to 200 characters; null for none), `is_main` (boolean, not null, default false), `created_by` (default `auth.uid()`, → `public.profile`, set null), `created_at`.
- **Ownership:** a child table of the item, like `forge.item_trait`, `forge.item_type` and `gear.item_event`: it has no `household_id` of its own, because the item's household owns it and an item never changes household (`db-conventions.md`: "`household_id` can never change on `item`"). Every policy reads the household through `item_id`. **(Codex gate, spec round 1)**
- **At most 20 photos per item, and exactly one main photo whenever an item has any** (the planner's call). The database keeps both, not the app, and serialises every change to an item's photos so concurrent uploads can't break them **(Codex gate, spec round 1)**:
  - a `before insert` trigger first takes a transaction-scoped advisory lock on the item (`pg_advisory_xact_lock` on a fixed key for photos and the item id), then refuses a 21st photo (`23514`), then sets `is_main` itself: true when the item has no main photo, else false. Clients don't send `is_main` on insert (it isn't in the insert grant), so a second concurrent upload waits for the first, sees its row, and isn't main;
  - a `before update of is_main` trigger takes the same lock; making a photo main clears the item's other main photo in the same statement; unsetting the main photo directly is refused (`23514`), because the main photo changes only by making another one main;
  - an `after delete` trigger takes the same lock and, when the deleted row was the main photo and the item still exists, makes the item's newest remaining photo main (none when no photo remains). When the item itself is being deleted (the rows cascade), it does nothing.
  - a partial unique index (`item_id` where `is_main`) is the backstop.
  - **the app's Make main and Delete go through two `security invoker` functions, `gear.make_item_photo_main(p_photo_id int)` and `gear.delete_item_photo(p_photo_id int)`, which take the item's lock before they touch any row.** A plain `update` or `delete` locks its row before its trigger can take the item's lock, so a delete of the main photo and a make main at the same moment could each hold what the other waits for (a deadlock: PostgreSQL cancels one with an error). Through the functions they queue instead. Make main raises `42501` when the photo isn't the caller's to change; Delete changes nothing for a photo already gone or not the caller's to delete. A direct update or delete through the API still obeys every rule above; at worst it meets that deadlock error, never wrong data. The after-delete trigger also tries its promotion again when the photo it picked is being deleted by someone else at that moment. **(Codex gate, plan round 1)**
- `storage_path` must have the exact shape `<household_id>/<item_id>/<uuid>.jpg` where `item_id` is the row's item and `household_id` that item's household (a check in the insert policy, see below), so a row can't point at another household's file.
- Row level security, household-only (D80's rule), exactly as `gear.item_event` **(Codex gate, spec round 1)**:
  - **read:** members of the item's household (`forge_private.is_household_member` of the item's `household_id`), including a suspended or never-set-up member, as for events (D91). Nobody else: not another household, not a person a collection is shared with, not `anon`;
  - **add, change, delete:** members of the item's household who are set up and not suspended (`gear.is_caller_set_up()`, `not gear.is_caller_suspended()`), checked in every insert `with check`, update `using` and `with check`, and delete `using`.
- Column grants: insert `item_id, storage_path, caption`; update `caption, is_main` only (a photo never moves to another item or file; the server keeps `created_by` and `created_at`).

**The bucket `item-photos`** (created by the migration: `insert into storage.buckets`): private (`public = false`), **`file_size_limit` 5 MB, `allowed_mime_types` `image/jpeg` only** (the app converts every upload to JPEG, section 5) **(the planner's call)**.

**Storage policies** on `storage.objects`, each limited to `bucket_id = 'item-photos'` and to `authenticated`:
- **read** (`select`): the path is a valid photo path for an item in a household the caller is a member of (a suspended or never-set-up member included, as for the rows);
- **upload** (`insert`): the same, and the caller is set up and not suspended;
- **delete**: the same as upload;
- **no update policy**: a photo's file is never overwritten (uploads use `upsert: false`).

"A valid photo path for an item in a household the caller is a member of" is one `security invoker` function, `gear.is_photo_path_mine(p_path text) returns boolean` (`stable`, `search_path = ''`). It never raises on any input, because a `case` tests each condition before the next one casts anything **(Codex gate, spec round 2)**:
1. false unless `p_path` matches `^[1-9][0-9]{0,9}/[1-9][0-9]{0,9}/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.jpg$` (any `int` id, written without leading zeros, as the app writes it);
2. false when either id, cast to `bigint` (safe for ten digits), is over 2,147,483,647;
3. otherwise, whether an item with that id exists in that household and the caller is a member of it.
**Grants:** `execute` on it to `authenticated` (the storage and row policies call it as the caller) and `service_role`, revoked from `public` and `anon`, as for every gear function. The trigger functions and the lock helper get the same revoke; the lock helper (`gear.lock_item_photos(int)`, a transaction-scoped advisory lock) also gets execute for `authenticated` and `service_role`, since the triggers run as the caller, and so do the two functions for Make main and Delete **(Codex gate, plan round 1)**. **(Closes the draft's first two gaps; the planner's call on the shape.)**

The insert policy on `gear.item_photo` also requires `gear.is_photo_path_mine(storage_path)` and that the path's second folder is the row's `item_id`.

**Deleting:** the database can't delete Storage files itself (Storage's `protect_objects_delete` trigger refuses a direct delete), so the app removes files through the Storage API, and its storage delete policy needs the item to still exist. So files always go first:
- **a photo:** its file, then its row. If the file's removal fails, nothing is deleted and the error shows. If the row's delete then fails, the row is left pointing at a missing file, which the card shows as missing (section 5) and can still delete.
- **an item:** all its photos' files (one Storage `remove` call), then the item (the rows cascade). If the files' removal fails, the item isn't deleted (section 5). If the item's delete then fails, the item stays, with its photos shown as missing.
A file is left behind only if its row's insert fails and the app's clean-up delete fails too; such a file is unreachable through the app and costs only space. **(the planner's call; Codex gate, spec round 1)**

## 5. Behaviour

**Photos card (on a gear item's page, between Care and History) (the planner's call):**
- **Heading:** "Photos", with "Add photos" (a file input, accepting JPEG, PNG and WebP, several at once).
- **Adding:** the chosen files are handled **one at a time, in the order chosen** **(Codex gate, spec round 1)**:
  - **convert first, upload only a converted file:** the file is decoded with its EXIF orientation applied (`createImageBitmap(file, { imageOrientation: 'from-image' })`, so a phone photo taken sideways is stored upright), drawn onto a canvas scaled so its longer side is at most **2,048 px** (never enlarged), and encoded as JPEG at quality 0.85 (`canvas.toBlob`). The canvas's output carries no EXIF block at all: no GPS, no orientation tag, no camera details (anti-goal). If decoding or encoding fails, or the result is over 5 MB, that file is refused with a message naming it, nothing of it is uploaded, and the next file goes on;
  - **then the file** (`<household_id>/<item_id>/<new uuid>.jpg`, `upsert: false`), **then the row**. If the row's insert fails (the 20 limit reached meanwhile, say), the app deletes the file it just uploaded and shows why;
  - **the limit:** once the item holds 20 photos, the files not yet handled are skipped, and the message says how many: "3 photos weren't added: an item holds up to 20 photos." The database refuses a 21st in any case.
  - While adding, the button reads "Uploading…" and is disabled; the messages for refused or skipped files show together when it finishes.
- **The first photo of an item becomes its main photo**, decided by the database (section 4); later ones don't.
- **List:** the main photo first, shown larger (up to 320 px wide); then the rest, newest first, as 96 px square thumbnails (`object-cover`). Each shows its caption under it. Images load through signed URLs valid for one hour, made in one batch call for the item's photos.
- **Each photo:** "Make main" (not on the main one), "Edit caption" (an inline input, up to 200 characters; blank = no caption), "Delete" (asks first, Confirm dialog). Deleting the main photo makes the newest remaining photo the main one, decided by the database (section 4) (the planner's call).
- **A missing file** (its signed URL can't be made because the file is gone): the photo shows "This photo's file is missing." in place of the image, with its caption and Delete; deleting it removes the row (a file that is already gone counts as removed).
- **Limit:** at 20 photos, "Add photos" is disabled with the note "An item holds up to 20 photos."
- **Empty:** "No photos yet."
- **New item (not yet saved):** no Photos card, like History and Care.
- **Errors:** an `Alert` with the message, like the other cards.

**Deleting an item** (the gear form's Delete, after its confirm): its photos' files are removed first (one Storage `remove` call with every path), then the item as today. If removing the files fails, the item isn't deleted and the form shows "The item's photos couldn't be removed, so it wasn't deleted: <message>." **(Codex gate, spec round 1)**

## 6. Glossary (`CONTEXT.md`)

**Photo**: a picture of an item, kept privately for its household; one of an item's photos can be its main photo. **(the planner's call)**

## 7. Where it lands

- **Infrastructure (before the loop, by the planner on the loop server):** the GearForge stack runs the Storage service (today it runs without it). Restart it with Storage included; `config.toml` already has `[storage] enabled = true` and doesn't change. The worker image reaches Storage through the same API URL.
- **Task 20:**
  - migration `20261212000200_create_item_photo.sql` (the table, its policies and grants, the limit trigger, `gear.is_photo_path_mine`, the Make main and Delete functions, the bucket, the storage policies);
  - test `02400_item_photo.test.sql`;
  - `src/lib/photos.ts` (list with signed URLs, convert, upload, caption, make main, delete, remove an item's files);
  - `src/pages/gear/ItemPhotos.tsx`, `ItemFormPage.tsx` (the card; delete removes files first), `src/lib/items.ts` only if the delete change lives there;
  - `Design.md` (Photos) and `CONTEXT.md` (Photo);
  - a photos browser check.
- **Tests (database):**
  - household-only rows: another household and a collection-share viewer see none; `anon` none; a suspended or never-set-up member reads them but can't add, change or delete;
  - the column grants; one main per item; the 20 limit; the insert policy refusing a path for another item or another household;
  - `gear.is_photo_path_mine`, never raising: **false** for malformed paths (`abc/1/x.jpg`, `1/abc/…`, `..`, extra folders, a non-UUID name, `.png`, a leading zero, an id over 2,147,483,647 such as `9999999999`, null); **false** for a well-formed path naming another household's item, a household the caller isn't in, or an item that doesn't exist; **true** for a well-formed path naming an item of the caller's household, including a ten-digit id within range (`2147483647`, made in the test with an explicit id), and for a suspended member (the helper answers membership only; refusing a suspended caller's upload is the upload policy's job, tested separately) **(Codex gate, spec round 3)**;
  - the storage policies, by inserting into and selecting from `storage.objects` as each person (bucket rows, no files): a member reads and uploads; a suspended member reads but can't upload; another household and a share viewer neither; no update;
  - the bucket's settings.
- **Tests (database), concurrency:** two sessions adding a photo to the same empty item at once end with exactly one main photo, and two adding the 20th and 21st end with 20 (the advisory lock); the main-photo triggers (make main clears the old one; unsetting refused; deleting the main promotes the newest; an item's cascade delete works); a delete of the main photo racing a delete of the newest other photo, and a delete of the main photo racing a make main, both through the functions, end with one main photo and no deadlock **(Codex gate, plan round 1)**.
- **Tests (browser):** the card and its empty state; a PNG uploaded and stored as JPEG; a large JPEG made by the check with an EXIF block holding GPS coordinates and orientation 6, stored with its longer side 2,048, turned upright (its width and height swapped), and **with no EXIF (APP1) segment in the stored bytes**, read back through the Storage API; the first photo main; captions; make main; delete (the file gone through the API too); deleting the main promotes the newest; a non-image refused by name while the others upload; choosing more files than the 20 limit leaves adds up to 20 and names how many were skipped; a missing file shown as missing and deletable; Sam can neither list Pat's photos nor download one by its path through the Storage API; deleting an item removes its files, and a failed file removal keeps the item.
- **Not changed:** ForgeDB, the seed, `config.toml`, History, Care, the Logbook, My gear.
- **Earlier checks rerun:** events, care, logbook, gear, paging, sort and locations; details with its one expected failure (D59).

## 8. Left to the builder (plan)

- File and component names, test numbering, exact markup.
- How the browser check makes its images (for example a PNG from a canvas, and a JPEG with an EXIF GPS block written byte by byte) and reads a stored file back.
- How the card passes the household id it needs for the path (the item's `household_id`, read with the item).
