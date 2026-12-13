# Plan adversary: ralphloop/task.md (v1.7, Task 20: Photos of gear), round 1, 2026-12-13

**Verdict:** 0 High, 2 Med, 6 Low. Architect can fix: 5. Decision for the gate: 3.

## Findings

### F1. Deleting a photo locks the item only when the photo is main, and only after the row is locked, so a concurrent delete can leave an item with photos and no main photo
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 20, Step 1 (`gear.after_item_photo_delete`); Task 20, Step 3 (the race command)
- **Failure:** Member B deletes a photo R that isn't main while member A deletes the main photo M. B's delete takes no advisory lock, so A's promotion picks R (B hasn't committed), waits on R's row lock, and then updates nothing once B commits. The item is left with 1 photo and 0 main, which breaks the spec's "exactly one main photo whenever an item has any". The card then shows no large photo. Separately, because a delete row-locks M before it asks for the advisory lock, while make main takes the advisory lock before it row-locks M, a delete of the main photo running at the same time as Make main can deadlock (reasoning only; the result is an error, not bad data).
- **Fix:** In `after_item_photo_delete`, take `gear.lock_item_photos(old.item_id)` for every deleted row whose item still exists, before testing `old.is_main`, so that every delete is serialised. Then extend the race command to cover a delete of the main photo racing a delete of the newest other photo, with the expected result of 1 photo and 1 main.
- **Evidence:** confirmed (on the throwaway stack, as the table owner: three items with 3 photos each; session B ran `delete` on the newest photo and held its transaction for 2 s, while session A deleted the main photo. All 3 runs ended "1 photos, 0 main". Cleaned up afterwards.)

### F2. `02400` never tests writes by a member who isn't set up, or the file delete policy at all, so those checks can be removed and all 44 tests still pass
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 20, Step 1 (`02400`); Self-Review Notes ("What the tests cover")
- **Failure:** Lee (never set up) only reads in `02400`. No test inserts, updates or deletes a row as Lee, or uploads a file as Lee, and no test deletes from `storage.objects` as anyone. The spec's test list requires "a suspended or never-set-up member reads them but can't add, change or delete", and the Self-Review Notes say this is covered. With `gear.is_caller_set_up()` removed from the row insert, update and delete policies and from the file upload policy, and with both the set-up and suspended checks removed from the file delete policy, `02400` still passes 44 of 44.
- **Fix:** Add tests where Lee's row insert and file insert throw `42501`, and where Lee's caption update and row delete leave the row unchanged. Add file delete tests under `set local storage.allow_delete_query = 'true'`, one per user: Sue's, Lee's and Sam's deletes leave the file, and Pat's removes it. Then bump `plan()` and the `Tests=` expectation.
- **Evidence:** confirmed (on the throwaway stack: those policies were changed inside a transaction, `02400` was run in the same transaction and rolled back by its own `rollback`, giving 0 `not ok` out of 44; afterwards the policies were checked and found unchanged. Lee's and Sue's writes against the real policies were refused: insert errors, `UPDATE 0`, `DELETE 0`.)

### F3. `loadPhotos` reads the item with `.single()`
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 20, Step 2 (`src/lib/photos.ts`, `loadPhotos`); Global Constraints 16
- **Failure:** Global Constraints 16 says reads by id use `.maybeSingle()`, because `.single()` on no rows is an HTTP 406 that the browser logs as a console error. If the item disappears between the page's load and the card's load (another member deletes it), the card logs a 406. The code's own `if (!item.data)` guard is the `.maybeSingle()` pattern, so the line looks like a slip.
- **Fix:** Use `.maybeSingle()`.
- **Evidence:** reasoning only

### F4. Transparent areas of a PNG or WebP turn black
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 20, Step 2 (`convertPhoto`)
- **Failure:** `convertPhoto` draws the image onto a new, transparent canvas and encodes it as JPEG. JPEG has no alpha channel, so transparent pixels (screenshots, product cut-outs) are stored as black.
- **Fix:** Fill the canvas white (`context.fillStyle = '#fff'; context.fillRect(...)`) before `drawImage`, record it as a decision, and add a semi-transparent PNG case to the photos check.
- **Evidence:** reasoning only (standard canvas behaviour)

### F5. `gear.lock_item_photos` can be called through the REST API by any signed-in user, for any item
- **Severity:** Low
- **For:** decision for the gate
- **Where:** Task 20, Step 1 (`gear.lock_item_photos` and its grant); spec section 4 (Grants)
- **Failure:** The helper sits in the exposed `gear` schema, with execute granted to `authenticated`. Sam's `POST /rest/v1/rpc/lock_item_photos {p_item_id: <Pat's item>}` returns 204. The lock lasts only for that request, so all Sam can do is briefly stall Pat's photo writes. The helper isn't needed: the triggers could call `pg_catalog.pg_advisory_xact_lock(20261212, …)` directly, since that is executable by PUBLIC.
- **Fix:** Gate: the spec names the helper and its grant, so dropping it changes the spec. Options: (a) keep it as specified (the architect's default, since the effect is negligible); (b) inline the lock call in the three triggers and drop the helper.
- **Evidence:** confirmed (on the throwaway stack: Sam's RPC call on Pat's item returned 204)

### F6. An item deleted any way other than the gear form leaves its files in Storage for good, and the file removal can't tell when a file was silently skipped
- **Severity:** Low
- **For:** decision for the gate
- **Where:** Task 20, Step 2 (`removeItemPhotoFiles`, `ItemFormPage`); spec section 4 (Deleting); Blast radius
- **Failure:** The spec says a file is left behind only when a row insert and its clean-up both fail. But ForgeDB's `forge.item` delete policy doesn't check suspension or setup, and the app removes files only from the form. So a member's direct API delete, a suspended member's API delete, another ForgeDB app on the same project deleting an item, or a household or account cascade all drop the rows and leave unreachable files (household photos kept after deletion). Also, Storage's `remove` returns 200 with no error for files that row level security filters out (Sue's delete: `DELETE 0`), so `removeItemPhotoFiles` would report success without removing anything. Today the form can't hit that case, because suspended people see only the paused page.
- **Fix:** Gate: (a) accept it and correct the spec's sentence (the architect's default); (b) also compare the number of paths removed with the number asked for in `removeItemPhotoFiles`; (c) add an orphan-file sweep later (out of scope here).
- **Evidence:** reasoning only, plus confirmed that the policies give a suspended member's file delete `DELETE 0`, not an error

### F7. Global Constraints 9 says a change by a suspended or never-set-up member is `42501`, but their updates and deletes just affect no rows
- **Severity:** Low
- **For:** architect can fix
- **Where:** Global Constraints 9 (the v1.7 sentence)
- **Failure:** Only inserts raise `42501`. Updates and deletes by Sue or Lee, or by another household, are filtered by `using` and return `UPDATE 0` / `DELETE 0`. `02400` itself asserts that (it checks the row is unchanged, not an error code). A worker or reviewer who reads the constraint literally would expect an error the database never raises.
- **Fix:** Reword the sentence: inserts are `42501`, while updates and deletes outside the rules change nothing.
- **Evidence:** confirmed (Lee's and Sue's update and delete gave `UPDATE 0` / `DELETE 0` on the throwaway stack)

### F8. A person shared a kit sees "No photos yet." and an enabled Add photos that fails on every file with a raw row level security message
- **Severity:** Low
- **For:** decision for the gate
- **Where:** Task 20, Step 2 (`ItemPhotos`, `ItemFormPage`)
- **Failure:** `loadItem` reads `forge.item` under row level security, and that shows a shared kit's items to the person it's shared with. So that person gets the full item page, and the Photos card says "No photos yet." even when the item has photos. Each file they choose is converted, then refused as "new row violates row-level security policy for table "objects"". It isn't a leak, but the message is wrong and confusing. The Care and History cards already show the same empty state.
- **Fix:** Gate: (a) accept it, as with Care and History (the architect's default); (b) show the card only to household members (for example, use the household id `loadPhotos` already reads and check membership); (c) disable Add photos with a note when the caller isn't a member.
- **Evidence:** reasoning only

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | F5, F6, F8. Checked and found clean: RLS on; the column grants (insert `item_id, storage_path, caption`, update `caption, is_main`); the linking attack is closed (path household = item's household, path item = row's item, both under the caller's RLS); `created_by`/`created_at` are the server's; anon is revoked; every function is invoker with `search_path` empty; no update policy on files; triggers counting under the caller's RLS leak nothing to non-members. `is_photo_path_mine` called with a literal or a prepared 10-digit id returns false, with no error from constant folding, and through RPC gives 200 false. |
| 2 Interfaces | clean. `gear.is_caller_set_up`/`is_caller_suspended` exist on `main` (`20261121000100`); `useLoad` returns `{ state, reload: () => Promise<void> }`; Button defaults to `secondary` (as Design.md says); `ItemFormPage.tsx`, `Design.md` and `CONTEXT.md` differ from `main` only by the Photos additions. |
| 3 Dark code | F4 (the background of a transparent image is left open). Every file is given verbatim and byte-checked (`7 MATCH`). |
| 4 Verification | F2 (never-set-up writes and the file delete policy untested); F1 (the race command covers only insert against insert). |
| 5 Snippets | Not re-run in full (the architect's Verify replay covers it). Run on the throwaway stack, all in rolled-back transactions or cleaned up: the 10-digit literal and prepared calls; Lee's and Sue's writes; the F2 break-test; the delete races (F1); signed URLs when every file is missing (200, with per-entry errors, so the card still loads, which matters for the spec's "item delete failed after files removed" case); RPC exposure (F5). Storage there is v1.72.1, the same image as the live stack's, with no `storage.prefixes` table, so listing doesn't leak folder names. |
| 6 Loop fit | clean. One PR; the Step 1 Storage probe needs `curl`, which the worker image has; no browser-only step in the loop (QC is post-merge); D104's expected care-check failure is stated exactly. |
| 7 Defaults and retro | not checked: `create-new-project.md` and `retro-findings.md` weren't among this review's inputs. |
| 8 Blast radius | Policies on the shared `storage.objects` table are each limited to `bucket_id = 'item-photos'`, so other buckets are unaffected. A generic bucket id could collide with another ForgeDB app on the same project, and item deletes by other apps orphan files (F6). On the loop server, Storage runs per stack (each stack has its own container), so Task 20 needs no shared change. |
| 9 Free pass | F7, F8. |
