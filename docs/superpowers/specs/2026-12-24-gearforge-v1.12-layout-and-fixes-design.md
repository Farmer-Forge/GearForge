# GearForge v1.12: columns that line up, a whole CSV, and no buttons that can't work

Status: Codex gate `APPROVE` (2026-12-24, round 2); check 1's phone rule was made to agree with design 1 afterwards, with the plan. The owner asked for this iteration in chat on 2026-12-24.

## Why

Three kinds of small defect are left from the v1.8 to v1.11 builds. All were confirmed in the review app or in the code on 2026-12-24, on `main` at `5966d45`.

1. **Columns don't line up.** On a kit or trip, a row with a badge or an Edit button pushes its quantity and weight to the left (measured at 1440 px: the weight ends at 901 px on a plain row and at 794 px beside a "no weight" badge). On My gear, the Weight heading's text ends 17 px left of its numbers, because the hidden sort arrow holds a space there. At 390 px, weights wrap onto two or three lines, and on Maintenance the "Log it" button is past the card's edge, so a person has to scroll the table to find it.
2. **The logbook CSV can repeat or lose an entry.** The export reads batches by offset. If an entry is logged, deleted or re-dated between two batches, every later offset is off by one.
3. **Actions that can only fail.** Row level security lets a person open an item that reaches them through a shared kit. Its page then shows Care, Photos and History cards that look empty and refuse every save, and "Got it" and "Mark as still needed", which the database refuses too (decision D107, 2026-12-12).

## Goals

- Quantity and weight each form one straight column down a kit or trip, whatever badges or buttons a row has.
- A number column's heading ends where its numbers end, and a weight never wraps.
- "Log it" shows without sideways scrolling at 390 px.
- No entry is in the CSV twice, and every matching entry that was already saved when the export began, and that nobody edits or deletes while it runs, is in it. An entry added, edited or deleted while the export runs may be in the file or not: the export isn't a snapshot, and doesn't claim to be.
- A person who isn't a member of an item's household isn't offered the household-only cards or the needed-state buttons.

## Design

**1. List row (`ListRow.tsx`), from `sm`:** the order becomes checkbox, name, badges, quantity, weight, action. Badges now sit after the name, so they no longer move the numbers. The action keeps a fixed-width place at the right even when a row has none, so rows with and without Edit line up, across groups as well. The weight column widens to `w-24` and never wraps, which fits "~12 lb 12.1 oz". Below `sm` nothing moves: badges stay on their own line under the name, and there is no empty action place.

**2. Tables (`Table.tsx`):** a sortable number heading shows its arrow before its label, so the label ends at the cell's edge. Only the visual order changes; the label still comes first in the document. Number cells and headings don't wrap.

**3. Maintenance (`MaintenancePage.tsx`):** "Log it" moves under the gear's name, as "Got it" already does on My gear, at every width. The empty last column goes. The form still opens in the button's place, in a width that fits a phone, and its Note field (`LogCareForm.tsx`, used on the item page too) is never narrower than 144 px: it takes its own line instead.

**4. CSV export (`logbook.ts`):** each batch asks for the newest entries with an id below the last one read (`id < last`, by id, newest first), rather than at an offset. Ids never change, so a new, deleted or re-dated entry can't shift the rest, which is all the guarantee above needs. (An entry added meanwhile usually has a higher id than the cursor and is left out, but one whose transaction took its id earlier and commits late can be included. Both are allowed.) The finished list is then sorted as the page shows it: by date, newest first, then by id, newest first. Each response carries the exact count of what is left below its cursor, taken in the same statement as its rows; the export ends when a batch holds all of it. The count only tells a finished export from one cut short; it says nothing about the set that matched at the start. An empty batch when some are left, a missing count or a failed request stops the export with today's message, and no file is offered. The page's own list and "show more" are unchanged.

**5. Someone else's gear:** `GearItem` gains `isMember`: true when the person belongs to the item's household. It comes from `forge.household_member`, whose existing read policy returns only the person's own households' rows. No policy or grant changes.
- Item page: Care, Photos and History cards, "Mark as still needed" and "Got it" show only when `isMember`. A needed item that isn't theirs still says it is needed ("Still needed."), with no button.
- My gear and the trip page: "Got it" shows only when `isMember`. On a trip, such a row keeps its "need it" badge and has no checkbox, as today.
- This is display only. Row level security remains the protection.

`Design.md` is updated for 1, 2, 3 and 5.

## Anti-goals (a failure even if it works)

- A household member losing any card or button they have today.
- An export that quietly gives part of the logbook.
- Sideways scrolling of the page body at 390 px.

## Checking it

Browser checks on the production build, as Pat (member) and Sam (another household):
1. At 1440 px, on a kit and on a trip that have rows with no badge, with badges and with Edit, all quantities end at one x and all weights at one x. At 390 px the same holds inside each group (a row's action place exists there only when the row has one, so a group with Edit and a group without may differ; keeping it empty would leave names too narrow), and the page body doesn't scroll sideways.
2. On My gear, the Weight heading's label ends within 1 px of the numbers, sorted and unsorted, and every weight is one line at 390 px.
3. On Maintenance at 390 px, with a task due, "Log it" is wholly inside the visible card. It opens the form, wholly visible too, and logging works.
4. An export of more than 1,000 entries, with an entry added, one deleted and one unread entry re-dated between two batches: no entry twice, every untouched entry present, page order kept. Whether the added, deleted and re-dated entries are in the file isn't checked, except that none is there twice. An empty batch or a missing count gives the error and no file.
5. With a kit of Pat's shared to Sam, Sam opens an owned and a needed item of Pat's: no Care, Photos or History, no "Got it", no "Mark as still needed", on the item page and on My gear. Pat sees all of them. A trip of Pat's shared to Sam shows no "Got it" to Sam.
6. The database suite is unchanged and passes, and the earlier browser checks pass apart from changes this spec causes, which the plan lists one by one.

Each new check is break-tested: the fix is undone and the check must fail.

## Out of scope

- Any migration, policy, grant, seed or stored data change.
- Save, Archive and Delete on another household's item (still refused by the database with a message), and hiding shared items from My gear. Both belong with the sharing design.
- Paging in the Logbook page's own list.
- Admin tables scrolling inside their card on a phone, which is the design rule.
- The type choices on a phone: already a single Select since v1.9.
- Multi-select types (needs a migration after the shared-database live window), the two database messages that say "GearForge" (a migration), and the sweep of photo files with no row (needs the service role).
