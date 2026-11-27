# GearForge: purchase, condition, expiry and size details on gear (design)

- Date: 2026-11-27
- Status: **approved by Shawn, 2026-11-27.** He picked approach B, "three groups", and then said "dive in using your own recommendation, I have to walk away for the afternoon". Every call below that isn't his is marked **(the planner's call)**, for him to check afterwards.
- Piece 1 of 5 of the gear record extensions (tongs `TODO.md`, 2026-11-27). Inputs (kept outside the repository): the gear record draft SQL (section 5, traits) and the concept and decisions log ("Gear record — what's missing").
- Built by: GearForge's loop. The plan is a new iteration appended to `ralphloop/task.md` (Task 15), with the same architect → adversary flow as Task 14, run with `doloop.sh`. The planner merges (owner, 2026-11-27).

## 1. What and why

A gear record today holds a name, a type, weight, brand, model and "consumable". Shawn wants it to hold what a long-time owner actually keeps about a piece of gear: when and where it was bought and for how much, its serial number and warranty, its condition, when it expires, its size and material, and where its manual is.

These are all single values, so by the schema's own rule they're **traits**: no new tables. GearForge already seeds its traits into ForgeDB's vocabulary tables from its own migrations (`20261117000200_create_gear_vocabulary.sql`), so **this is GearForge-only work, with no ForgeDB release.**

## 2. Goals, non-goals, anti-goals

**Goals**
- 11 new fields on gear, each offered only by the types it makes sense for (three groups, section 4).
- Condition is a pick-list, not free text.
- The longer form stays easy to scan: fields under small group headings.
- Gear types an admin adds later get the "every type" group automatically.

**Non-goals (later pieces or the backlog)**
- Reminders for expiry or warranty (piece 3, maintenance, owns reminders).
- A receipt or manual upload (piece 5, photos).
- Showing or sorting any new field in the My gear list.
- Filtering by condition.
- Currencies other than USD.
- An admin screen for choosing which fields a type offers.
- Units on trip dates or other existing fields.

**Anti-goals**
- **Weight changes behaviour.** Weight, brand, model and consumable work exactly as today, including the sort (Task 14), paging and the consumable pre-tick.
- **A field shows on a type it doesn't fit,** like Length on a spoon.
- **A `javascript:` (or any non-http) link becomes clickable** from the manual field.
- **A ForgeDB change of any kind.** No `forge` objects change. Only vocabulary rows are inserted.

## 3. Approaches

- **A. Every type gets all 11 fields.** Simplest, but it puts Length on a headlamp and "Expires on" on a spoon, and the form gets about four times longer. Rejected by Shawn.
- **B. Three groups of fields, each on the types it fits (chosen, Shawn 2026-11-27).**
- **C. New columns or a details table.** Rejected: it breaks the schema's own "single values are traits" rule, and needs a ForgeDB release.

## 4. The fields

All new traits are added with `on conflict (key) do nothing`, like the existing vocabulary migration.

| Group | key | Label | data_type | unit | On which types |
|---|---|---|---|---|---|
| Purchase and condition | `purchase_date` | Purchase date | date | | **every type**, including types added later |
| | `purchase_price` | Purchase price | number | USD | |
| | `vendor` | Bought from | text | | |
| | `serial_number` | Serial number | text | | |
| | `warranty_until` | Warranty until | date | | |
| | `condition` | Condition | option | | |
| | `manual_url` | Manual or product page | text | | |
| Expiry | `expires_on` | Expires on | date | | `food`, `fuel`, `first_aid`, `toiletries`, `electronics` |
| Size and material | `material` | Material | text | | `boat`, `paddle`, `tent`, `tarp`, `backpack`, `sleeping_bag`, `quilt`, `sleeping_pad`, `dry_bag` |
| | `length` | Length | number | cm | |
| | `packed_volume` | Packed volume | number | L | |

- **Condition options,** in this order: New, Good, Worn, Needs repair. **(the planner's call)** The draft also had "retired", but GearForge already has Archive for gear that's out of use, and two ways to say "retired" would disagree.
- **Expiry types (Shawn's group, the planner's list):** batteries live under Electronics, and sunscreen and meds under Toiletries and First aid. Water is left out (it doesn't expire in a useful way).
- **Size types (Shawn's group, the planner's list):** craft and shelter, plus the packs and bags where packed size matters.
- **Order on the form:** the four standard fields keep sort orders 1–4. Purchase and condition take 10–16 in the table's order, Expiry 20, and Size and material 30–32. **(the planner's call)** The gaps leave room for later fields.
- **Not required:** every new `type_trait` row has `is_required = false`.
- **Types that exist at migration time:** "every type" means every row in `forge.type` when the migration runs, so types an admin already added get the group too. The two named lists only use keys from the starting vocabulary. A key that's missing (renamed keys can't happen: `key` never changes) is skipped.

## 5. Behaviour on the gear form

The gear page (`/gear/:id` and `/gear/new`) is the form. After the type is chosen, it shows:

1. Name, then the type's standard fields (weight, brand, model, consumable), as today, with no heading.
2. Then one small heading per group the type offers, in this order: **Purchase and condition**, **Expiry**, **Size and material**, with that group's fields under it. A type without a group shows no heading for it.

The heading for each trait comes from an app-side map of trait key → group (`src/lib/vocabulary.ts` or next to `HINTS` in `ItemFormPage.tsx`). A trait not in the map goes in the first, unheaded part. **(the planner's call)** The database doesn't need to know about groups, and an admin can't add traits yet.

Field controls, by data type:

- **option** (new): a `Select` with the trait's options in `sort_order`, plus an empty choice ("—") that clears the value. The vocabulary loader also loads `forge.trait_option` for option traits (`TraitDef` gains `options: string[]`). The saved value is the option text, which `gear.save_item` already stores as `value_text`, and ForgeDB already rejects values that aren't options.
- **number with a unit:** the unit shows to the right of the input, the way WeightInput shows g/oz. Purchase price shows `USD` and packed volume shows `L`.
- **Length:** stored in **centimetres**. People on metric enter and see cm. **People on imperial enter and see inches**, converted the way weight is (`src/lib/weight.ts` is the pattern; `src/lib/measure.ts` next to it). **(the planner's call)** Shawn's audience is US paddlers, and boat lengths are thought of in feet and inches. Inches with decimals, no feet field. Stored to 0.1 cm, shown to 0.1 in.
- **date:** the existing date input.
- **text:** the existing text input. **Manual or product page** also shows an "Open link" link under the field when the value starts with `http://` or `https://` (`target="_blank"`, `rel="noopener noreferrer"`). Any other value shows no link. **(the planner's call)**
- **Hints** (the existing `HINTS` map): `condition`: "How it is now. Archive it when it's out of use for good." `expires_on`: "For food, fuel, first aid and batteries." `manual_url`: "A link to the manual or the maker's product page." Others: none.

Saving, loading, paging, the sort, archiving and kits/trips are unchanged. Changing an item's type drops values for fields the new type doesn't offer, as it does today (`save_item` rejects keys the type doesn't offer, and the form sends only the chosen type's fields).

## 6. Admin: adding a type

`gear.admin_add_type` today links exactly the four standard traits and raises an error unless 4 rows were inserted. It's replaced (`create or replace`, a new migration) so a new type gets **the four standard traits plus the Purchase and condition group (11 fields)**, with the same sort orders as section 4, and the count check becomes 11. Expiry and Size and material are not added to new types. **(the planner's call)** An admin can't pick groups yet, and that screen is a non-goal.

The admin types page's help text ("A new type gets the standard fields (weight, brand, model, consumable)") changes to say it also gets the purchase and condition fields.

## 7. Where it lands

- **New migration** `supabase/migrations/2026112700xxxx_add_gear_details.sql`: the 11 traits, the 4 condition options, the `type_trait` links (section 4), and the replaced `gear.admin_add_type`.
- **Tests (pgTAP):** `supabase/tests/01200_gear_vocabulary.test.sql` gains checks for the new traits, options and links (which types have which groups, and that `spoon`-like types (`utensil`) don't get Size or Expiry). `01700_admin_types.test.sql`'s "standard four fields" check becomes the 11 fields in order, and `01200` test 4 ("every starting type offers the standard four, in that order") checks only sort orders 1 to 4. Those two existing tests would otherwise fail by design; each changes in exactly one assertion and keeps its `plan()` count. A save test shows an option value round-trips, and a non-option value is refused.
- **App:** `src/lib/vocabulary.ts` (options, group map), `src/pages/gear/ItemFormPage.tsx` (headings, option select, unit suffix, length input, link), `src/lib/measure.ts` (new), `src/components/ui/MeasureInput.tsx` (new; WeightInput is untouched), `docs/superpowers/Design.md` (MeasureInput, the link out, field groups), `src/pages/admin/AdminTypesPage.tsx` (help text).
- **Browser checks** (the loop's app check): on a tent, all three groups are present except Expiry, Condition is a select with the four options, Length shows `in` for an imperial user and `cm` for a metric one, and a saved length round-trips. On food, Expiry shows and Size doesn't. On a utensil, only Purchase and condition shows. A `javascript:` manual value shows no link.
- **Not changed:** `database.types.ts` (no schema change: data and one function body), ForgeDB, the list page, sort and paging.
- **No seed change.** **(the planner's call, revised while planning:** an earlier draft gave a few of Pat's items details. Dropped, because nobody QCs before the merge now, and a seed change would ripple into the earlier browser checks. The details check fills details in itself and removes them.)

## 8. Left to the builder (plan)

- The exact migration timestamp, test numbering and component names.
- Whether the unit suffix is a new component or WeightInput generalised. Weight must behave exactly as today either way.
- The browser-check mechanics, following Task 14's.
