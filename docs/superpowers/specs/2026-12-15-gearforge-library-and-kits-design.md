# GearForge: the gear library, ready-made kits and the first run (design)

- Date: 2026-12-15
- Status: **approved by the Codex gate, 2026-12-15** (round 1: 3 High, 5 Med, 2 Low; round 2: 2 High, 1 Med; round 3: `CODEX: APPROVE`). Every **(the planner's call)** was accepted by the gate; Shawn can still overrule any of them before the plan.
- Inputs: tongs thread `2026-12-15-gearforge-generic-library-kits-pricing.md` (Shawn's direction, through desktop), and Shawn's answer on 2026-12-15 about shared gear (section 5).
- Starting content: `docs/superpowers/specs/2026-12-15-gearforge-library-data.txt` (199 items, 16 kit templates, 9 new gear types). It is part of this spec.
- Builds on `main` `1d8f297` (v1.8, 753 tests). Built by GearForge's loop as plan v1.9.
- This is **piece 1 of 2**. Piece 2 (people submit library items and templates, a moderator approves them) gets its own spec (section 11).

## 1. What and why

**Ease of use (Shawn).** Today a new person faces an empty list and has to type in every piece of gear, with its weight, before the app is any use. After this piece they pick ready-made kits, check off what they own, and can plan a trip with believable weights in a few minutes. They correct names and weights later, or never.

**Kits are real (Shawn).** A kit is the bag, bin or dry box you actually grab, built for one use. There are no base kits. Kits nest: the kayak race kit holds the kayak race first aid kit, which is not the one in the car.

## 2. Goals, non-goals, anti-goals

**Goals**
- A library of generic gear, each with a type and a typical weight, readable by everyone signed in.
- Ready-made kits by use, with small kits inside them, that a person copies and changes.
- A first run: pick kits, check off what you have, adjust details (optional), done. The same flow stays available later from Kits.
- "Still need": gear a kit calls for that the person doesn't own yet, kept apart from what they own and out of packed weights.
- Typical weights that count until the person enters their own, and are visibly typical.
- The same piece of gear can be in several kits, or each kit can have its own **(Shawn)**.

**Non-goals (later)**
- Submissions, moderation, and an admin screen for the library (piece 2).
- Pricing, caps and billing. Affiliate links on the still-need list.
- Adding library gear straight from a kit's or trip's "+ Item" panel. Until then: add it to My gear from the library, then to the kit.
- Comparing a kit with its template later, or pushing template changes into copied kits.
- Renaming a trip. Importing gear.

**Anti-goals**
- **A long form before any value.** Every step after picking kits can be skipped or left at its defaults.
- **Weights that lie.** Gear the person doesn't have never counts as packed weight, and a typical weight never looks like a measured one.
- **Losing hand-typed gear.** Custom gear works exactly as today, and can stand in for a library item in a kit.
- **One household seeing another's gear.** The library is shared; nobody's links to it or needs are, beyond who can already read the item.

## 3. Approaches

**Where the library lives**
- **A. Catalogue tables in `gear` (chosen) (the planner's call).** Product data that migrations write and everyone reads.
- **B. ForgeDB items and collections that no household owns.** Rejected: `forge.item.household_id` and `forge.collection.household_id` are `not null`, the same-household trigger would refuse links to them, and every `forge` policy starts from household membership. It would loosen ForgeDB's central rule.
- **C. A ForgeDB release with a generic catalogue.** Rejected for now. ADR 0002 sends what another app could use to ForgeDB, but no second app needs this, and events, care tasks and photos set the precedent of starting in `gear`.

**How a person's gear gets its typical weight**
- **A. Read it live from the library until the person enters a weight (chosen).** It matches "store only what they changed", shows which weights are typical without extra bookkeeping, and a corrected library weight reaches everyone. Cost: each place that reads a weight has to know the rule; there are two (section 6).
- **B. Copy the weight at creation.** Rejected: nothing could tell a typical weight from a measured one, and a wrong library weight would be copied for good.

**Two kits that call for the same thing**
- **Share by default, with "this kit has its own" (chosen) (Shawn:** "it could be the same headlamp or it could be two"**).** Always sharing is wrong when each bin has its own. Always separate turns one tent into three.

**Saving the first run**
- **One function, one transaction, at the end (chosen).** Saving each step through the API would leave half-made kits after a dropped connection.

## 4. Data (all in `gear`; ForgeDB doesn't change)

**The library (product data, written only by migrations in this piece):**

| Table | Columns |
|---|---|
| `library_item` | `id`, `key` unique, `name`, `type_id` → `forge.type` (block), `weight_g numeric not null` (> 0), `is_consumable`, `is_active`, timestamps |
| `kit_template` | `id`, `key` unique, `name`, `description`, `group_name`, `sort_order`, `is_always_separate`, `is_active`, timestamps |
| `kit_template_entry` | `kit_template_id` (cascade), `library_item_id` (block), `quantity` (≥ 1), `is_worn`, `sort_order`; pk on the two ids |
| `kit_template_member` | `parent_kit_template_id`, `child_kit_template_id` (both cascade), `copy_name` (the name the small kit gets), `sort_order`; pk on the two ids, parent ≠ child |

- Templates nest **one level only**: a template that is a child has no children. A pgTAP test holds the content to it.
- `is_always_separate` is true for the first aid and repair templates: their contents are never shared with another kit **(Shawn's first aid example; the repair kits and the column are the planner's call)**. Cook kits are shared by default like any other kit.
- **Nothing is ever deleted from the library.** Retiring sets `is_active = false`: the row leaves the pickers and the search, and gear that came from it keeps its typical weight. A retired library item is also left out of templates when they're copied.
- **Access:** RLS on. `authenticated` may select every row (`using (true)`, on these four tables only: they hold no personal data, and the migration's comment says so). No insert, update or delete for `authenticated`; nothing for `anon`.

**A person's side:**

| Table | Columns | Meaning |
|---|---|---|
| `item_source` | `item_id` pk → `forge.item` (cascade), `library_item_id` → `library_item` (block), `is_separate boolean default false`, `created_at` | This gear came from, or stands in for, that library item. One per item. `is_separate`: it belongs to one kit and is never offered for another. |
| `item_need` | `item_id` pk → `forge.item` (cascade), `created_at` | A row means the person still needs it; no row means they have it (the same shape as a tick). |
| `kit_request` | `request_id uuid` pk, `profile_id` → `public.profile` (cascade), `result jsonb`, `created_at` | One finished call of the copy function, so a retry returns its result instead of making the kits again (section 5). |

- **Why tables and not traits:** `gear.save_item` deletes and rewrites all of an item's trait values on every save, so a trait would be lost the first time the form is used.
- **Read (`item_source`, `item_need`):** RLS on, `grant select` to `authenticated`, and a select policy `using (forge_private.can_read_item(item_id))`. So a person sees these rows exactly for the items they can already read: their household's, and those on a list shared with them, whose totals then add up the same for both. They show a library item and a yes or no, nothing about the household, so D80's household-only rule for events and care tasks isn't needed here. Anyone else gets no rows; `anon` has no grant.
- **Insert** (both) and **delete** (`item_need` only): members of the item's household who are set up and not suspended, the same three checks as `gear.item_event`'s insert policy. No update. `item_source` has no delete grant; it goes with its item.
- **`kit_request`:** a person selects and inserts only their own rows (`profile_id = auth.uid()`, set up and not suspended to insert). No update or delete.
- **A needed item has no ticks.** A trigger on `item_need`, after insert **and** after delete, removes the item's `forge.collection_check` rows on every list. So marking something as needed unticks it, and Got it always starts unticked, even if the API ticked it meanwhile. The trigger function is `security definer` because nobody has a delete grant on ticks; it acts only on the row's own item, after that row's policy has passed, and Postgres refuses to run a trigger function directly. It can't refuse a signed-out caller, as `01000_gear_conventions` asks of every other `security definer` function in `gear`, because deleting an account removes items with no one signed in. So that test is replaced with one that names this function as the single exception and checks that it returns `trigger` and has no execute grant.

**New gear types:** hammock, camp furniture, cooler, lantern, rope and hardware, safety and signals, boat accessory, vehicle gear, RV gear. Each offers the 11 traits `gear.admin_add_type` gives a new type. Inserted by key, `on conflict do nothing`, as the first vocabulary migration does. If an admin already made a type with one of these keys, theirs stays.

**Content rules:** the migration holds exactly the data file's rows. Names are generic, never a brand. Weights are typical values I estimated, rounded; nobody has weighed these. Shawn can correct any of them, before the plan or later through a new migration.

## 5. Copying templates into kits

**`gear.create_kits_from_templates(p_request_id uuid, p_items jsonb, p_kits jsonb)`**, `security invoker`, `search_path = ''`, one transaction, `execute` for `authenticated` only. It refuses a suspended caller and one who isn't set up (42501), like `gear.save_item`.

`p_items`, one per piece of gear, each with a `ref` the client makes up:
- **New gear:** `library_item` (key), `is_needed`, `is_separate`, and optionally `name`, `brand`, `weight_g`. It creates the item in the caller's default household with the library item's type, its name unless one is given, `consumable` if the library says so, the optional brand and weight, its `item_source` row, and an `item_need` row if needed.
- **Gear the person already has:** `item_id` and `library_item`, and `is_needed`. The item must be active and in the caller's **default household**, checked explicitly, because being able to read an item isn't enough. If it has no `item_source` row it gets one. **If it already has one, for this or another library item, that stays as it is:** an item keeps its one source, the kit's entry points at the item itself, and nothing in a kit records a library item. So a 2-person tent standing in for the 4-person one is simply that tent in the kit, its typical weight is still a 2-person tent's, and later kits offer it for "2-person tent" only. Its existing source may even be retired: that's the history of gear the person really has, so it can still go in any kit. **The `library_item` key in the call is different: it must always be active**, for new and for existing gear, so nothing new is ever linked to a retired library item. `is_needed: false` removes its `item_need` row; `is_needed: true` never adds one, so a kit can't turn owned gear into needed gear.

`p_kits`, one per kit: `ref`, `name`, `entries` (`item_ref`, `quantity`, `is_worn`) and `children` (kit refs). It creates the kits, entries, worn settings and nesting, all in the caller's default household.

- **What it may touch.** The only existing record a call can name is an `item_id`, and each is checked as above before anything is written. Kits and children are refs to kits **made in the same call**; there's no way to pass an existing kit's id, so it can't add to or nest someone else's. It runs as the caller, so ForgeDB's insert policies and same-household triggers apply as a second line, not the only one.
- **Returns** each kit's `ref` and new id, and `was_already_done`.
- **Safe to retry.** The client makes `p_request_id` once per run of the flow and sends the same one on every try. **Calls with one request id run one at a time:** the function's first act after the caller checks is `pg_advisory_xact_lock` on the id, held until commit or rollback, and only then, in a new statement, does it look for the caller's `kit_request` row. So a second call that arrives while the first is still working waits, then sees the first one's committed row (or, if the first failed, none, and does the work itself). If there is one, it changes nothing and returns that result with `was_already_done` true. Otherwise it does the work and saves the row in the same transaction, so a refused call leaves no row and can be corrected and sent again. A request id that belongs to someone else is refused by the primary key, and nothing is saved.
- **Refused as 22023, with nothing saved:** a `ref` used twice or not found; an unknown or retired library key; an item that isn't active in the caller's default household; the same item twice in one kit, whether by `ref` or because two refs name one `item_id`; a child kit that has children, or is a child twice (the function nests one level, like the templates); a kit's or an item's name that is given but blank after trimming (leave it out to take the library's); a blank brand is simply not stored; a quantity that isn't a whole number of at least 1; a `weight_g` that isn't a JSON number from 0 to 1,000,000 (so no text, no NaN; null or left out means no weight of their own); more than 1,000 items or 50 kits.
- **The server doesn't compare kits with templates.** A template is a starting point, and the person may have left things out.

**Which existing gear is offered.** For each entry of a template that isn't `is_always_separate`, the app offers the caller's lowest-id active gear whose `item_source` is that library item and isn't `is_separate`, in their default household. Entries of an always-separate template get new gear every time, with `is_separate` true.

**Trips:** an item shared by two kits on one trip is one item, counted once (how `forge.collection_contents` already works). Two separate headlamps count twice. Both are right.

## 6. Weights and needs, everywhere they show

**The rule:** an item's weight is the person's own value if there is one, else its library item's typical weight, else none.

**`gear.list_contents`** gains `is_typical_weight` and `is_needed`, and its weight follows the rule. For needed rows `checked_at` is null. **`gear.list_weight`** gains `typical_count`, `needed_count` and `needed_g`, and:
- every existing figure (total, base, worn, consumable, item, ticked and unweighed counts) is over gear the person **has**;
- `needed_count` and `needed_g` cover the needed rows only, and `typical_count` the rows they have with a typical weight.

Both change their return type, so a new migration drops and recreates them with the same checks, attributes and grants. For lists with no library gear, every existing figure stays the same.

**The app's `loadItems` and `loadItem`** fetch `item_source` (with its library item) and `item_need` next to `forge.item`, because PostgREST can't embed across schemas. They're the only two functions that read items for display, so My gear, its sort and paging, the item page, Locations and the pickers all get it. `itemWeight()` follows the rule.

**Every weight read on `main` was checked:** in SQL, `gear.list_contents` (and `gear.list_weight`, which sums it); in the app, `itemWeight()`, used by My gear's column, badge and sort; and the form's own weight field, which shows the person's value only, with the typical one as a hint. The Logbook, Locations, Maintenance and the admin pages show no weights. So the rule is written twice, in `gear.list_contents` and in `itemWeight()`, and a browser check compares them.

**What people see:**
- **Typical weights** read `~1 lb 13 oz`. The weight panel adds "14 weights are typical. Weigh yours to be sure."
- **The weight panel** adds "Still need 7 things (3 lb 2 oz)" when there are any. They aren't in the total.
- **Kit and trip rows** for needed gear show a **need it** badge, and on a trip a **Got it** button where the tick would be. Tick all skips them, and "Packed 4 of 18" leaves them out.
- **My gear** shows what the person has. A **Still need (7)** switch beside Show archived shows only needed gear instead, each row with **Got it**. It lives in the address (`?need=1`) with the other filters, and paging follows it.
- **My gear's rows** name the kits an item is in, in small text under its name ("in Vehicle first aid kit"), so three sets of bandages can be told apart. The "+ Item" picker does the same for `is_separate` gear.
- **An item's page:** needed gear has a banner, "You still need this", with **Got it**. Its Care, History and Photos cards are hidden until then. Owned gear gets **Mark as still needed** beside Archive, to undo a mistake. With no weight of its own, the weight field says "Typical: 1 lb 13 oz. Leave it empty to use that."
- **Maintenance:** `gear.care_due` leaves out needed gear, through `create or replace view` with the same columns, `security_invoker` and grants. The Maintenance page, the Care card and My gear's due badge all read it, so all three follow. The care tasks and events themselves stay, and count again after Got it.
- **Unchanged:** the Logbook, Locations, and the admin counts (which count every item record, needed ones included).

**Ticks on needed gear:** the app never offers one. `forge.set_item_checked` would still accept one through the API, because ForgeDB doesn't know about needs; `gear.list_contents` reports it as not ticked, `ticked` doesn't count it, and Got it clears it (section 4's trigger).

## 7. The flow: `/kits/start`

Reached after first-time setup (which goes here instead of My gear), from a **Ready-made kits** button on Kits, and from the empty states of My gear and Kits. **Skip for now** goes to My gear.

```
 Step 1 of 3: Pick your kits
 A kit is a bag or bin you actually grab. Change anything later.

 HIKING                                  PADDLING
 [x] Backpacking kit    ~27 lb           [ ] Kayak float kit    ~94 lb
     50 things, 3 small kits inside      [x] Kayak race kit     ~53 lb
 [ ] Day hike kit       ~8 lb            [ ] Canoe trip kit     ~100 lb
 CAMPING ...   VEHICLE ...   SMALL KITS (first aid, cook, repair) ...

                                   [ Skip for now ]  [ Next: check off your gear ]
```

```
 Step 2 of 3: What do you have?
 Tick what you own. The rest goes on your Still need list.

 Name [ Kayak race kit            ]             [ I have all of these ]
 [x] Race kayak                         ~30 lb 14 oz            Leave out
 [x] Headlamp                           ~3 oz                   Leave out
     Same one as in Backpacking kit.  [ This kit has its own ]
 [x] PFD: using your NRS PFD            1 lb 9 oz               Leave out
 [ ] GPS unit                           ~8.1 oz                 Leave out
     [ Use something I have ]
   Small kit inside: [ Kayak race first aid kit ]  [ I have all of these ]  Leave out
   [x] Bandages, assorted ...
```

```
 Step 3 of 3: Make it yours (optional)
 Only what you have. Leave a weight empty to use the typical one.
 Race kayak      Name [            ]  Brand [        ]  Weight [    ] lb [   ] oz
                                              [ Back ]  [ Create my kits ]
```

**Step 2 in detail**
- Everything starts unticked, except gear the app found the person already has: that is ticked and can't be unticked here, only left out or replaced by "This kit has its own". If the match is on their Still need list, it starts unticked, and ticking it means Got it.
- An entry shared with a kit higher up the page follows that entry's tick. "This kit has its own" makes a separate one with its own tick, and can be switched back. Leaving the gear out of the first kit moves the tick to the next kit that shares it.
- **Use something I have** lists the person's active gear of the same type that isn't `is_separate`, so hand-typed gear can fill the line. Already-used gear can't be chosen twice in one kit. Not offered in always-separate kits.
- Small kits can be renamed or left out whole. If a name is already taken by one of the person's kits, the suggested name gets " 2".
- If a small kit was also picked on its own in step 1, that makes a second, separate kit.

**Finishing:** one call to the function. Then "Your kits are ready", with a link to each, the number of things still needed, and **Plan a trip with these**, which opens New trip with those kits chosen.

**Keeping the work:** the choices are kept in `sessionStorage`, per person, so a reload or a phone dropping the tab doesn't lose them. They are cleared on finish, skip and sign-out. When restored, lines whose gear or library item is gone are dropped.

**If saving fails:** the choices stay, the message shows, and **Try again** sends the same request id (kept with the choices), so a lost answer can never make the kits twice. If the first try had in fact been saved, the last page says so: "Your kits had already been saved. You can change them on their own pages."

**Phones:** every step works at 390 wide with no sideways scrolling.

## 8. Smaller changes that go with it

- **Add item** starts with "Find it in the library" (a search by name over active library items). Choosing one fills in the type, name and consumable, and shows the typical weight; leaving the search empty works as today. To save the link with the item, `gear.save_item_with_location` (the only function the app saves items through) is dropped and recreated with one more argument, `p_library_item text default null`, and the same checks and grants. With a key, and only for a new item, it adds the `item_source` row in the same transaction; a key together with `p_item_id`, or an unknown or retired key, is 22023. Saving an existing item never touches its source or its need, because `gear.save_item` only rewrites types and traits.
- **Rename a kit** on its page (there's no way to today, and a kit a person has changed should carry their name).
- **New trip** lists the person's active kits to tick, so a trip starts as "the kits I'm taking". Each ticked kit is one link, as "+ Kit" makes today, and its small kits come with it. Kits that sit inside another kit are listed under it, so they can be ticked alone; ticking both is harmless, since an item reached twice counts once.
- **Wording:** "base kit" goes from the empty states and hints. "Base weight" stays; it's a different, standard term.
- **Type filter on phones:** below `sm`, My gear's type chips become one Type select. They already fill the first screen, and nine more types make it worse.
- **Two v1.8 fixes that are waiting:** Display name's help text ("Shown at the top of every page." is false), and the phone header scrolling to the current page's pill.

## 9. Dev seed

- **A new dev user, Robin River (`robin@gearforge.test`, imperial),** has been through the first run: Kayak float, Kayak race and Vehicle kits, made by calling `gear.create_kits_from_templates` as Robin. Some gear has its own name, brand and weight; some is shared between the paddling kits; one headlamp is separate; about eight things are still needed.
- Robin also fills the states no screenshot has covered: a locations tree, three years of events, care tasks overdue, due soon and later, and a part-ticked trip with two kits. Dates are relative to today, so "overdue" stays true.
- **Pat, Sam and Ada stay as they are (the planner's call).** They're the hand-typed case, and about a hundred lines of the loop's existing checks name their gear. Robin becomes the one to review with.
- Photos can't be seeded from SQL (the files live in Storage). They get looked at by hand.
- The planner adds Robin to the loop's console check and dev login lists in the plan PR, because tasks may not touch those files. Expected counts in rerun checks that assume no care tasks or events are updated in the new tasks.

## 10. Glossary and decisions (in the plan PR)

`CONTEXT.md`:
- **Library**: the gear Farmer-Forge describes for everyone, each with a type and a typical weight. _Avoid_: catalogue, database
- **Library item**: one generic piece of gear in the library, such as "Headlamp". Nobody owns it; a person's item can come from it. _Avoid_: product, generic item
- **Kit template**: a ready-made kit for one use that a person copies and changes. The copy is theirs and never follows the template. On screen: "ready-made kit". _Avoid_: base kit, preset
- **Typical weight**: a library item's weight, used for an item until the person enters their own. Shown with `~`. _Avoid_: default weight, estimate
- **Needed**: an item a person's kit calls for that they don't have yet. On screen: "still need". It's never ticked and never in a total. _Avoid_: wishlist, missing
- **Separate item**: an item that belongs to one kit only, such as the bandages in a first aid kit, so no other kit offers to share it. _Avoid_: dedicated, duplicate
- **Kit** changes to: "The bag, bin or box a person grabs for one use, with the items and smaller kits in it, such as a kayak race kit holding its own first aid kit. A kit is linked into trips, never copied…" Its _Avoid_ keeps "template" (a kit is not a kit template) and gains "base kit".

**ADR 0004, "The library is GearForge's own, and typical weights are read live":** section 3's first two choices, with the cost: correcting a library weight also changes the totals of past trips whose gear was never weighed (the same trade as ADR 0001).

## 11. Out of scope, named for later

- **Piece 2, submissions and moderation (Shawn):** people submit items and templates, they stay usable as the submitter's own meanwhile, and a moderator approves them. Moderators are the Forge Outdoors role Campsites already has (`public.users.role`), not a GearForge one. Its spec settles how GearForge reads that role on the shared project, the local stand-in, and whether an approved submission can still be edited. It comes after the hosted beta's shared project exists, because the role is there **(the planner's call on the split and the order)**.
- **Pricing (Shawn, recorded in the thread):** nothing to build. "Custom or changed" gear can be worked out later from what this piece stores: no `item_source` row, or a different name, brand or weight.
- Everything under Non-goals.

## 12. Where it lands, and the checks

**Suggested tasks (the plan decides):**
1. The two v1.8 fixes and the phone type filter.
2. The library, `item_source`, `item_need`, the weight rule and needs in SQL and on the gear, kit and trip pages.
3. The copy function, `/kits/start`, setup's redirect, the library search on Add item, and renaming a kit.
4. New trip's kits, Robin, the README, and a full regression.

**Database tests**
- The content matches the data file: counts, every key, type, weight and flag; one-level nesting; no item both in a template and in its small kits.
- Corrections, through a migration-style update in the test: a changed typical weight changes the totals of unweighed gear and not of weighed gear; a retired item leaves the search and new copies, and gear that came from it keeps its weight. **This is how the library is corrected in this piece:** a new migration, never an edit to the first.
- Library tables: any signed-in person reads; nobody writes; `anon` gets nothing. No other `gear` table has a `using (true)` policy.
- `item_source` and `item_need`: another household can't read or write them; a person a list is shared with can read and not write; suspended and not-set-up callers can't write; both go when the item goes.
- The copy function: a full copy with nesting, quantities and worn; a shared item in two kits is one row; a separate one is two; hand-typed gear gets linked and keeps its values; Got it on existing gear; every refusal in section 5, each leaving nothing behind; the same request id twice makes one set of kits and returns the same ids (and two overlapping sessions with one id, checked with two `psql` connections, also make one set), and another person's id is refused; gear standing in for a second library item keeps its first source; another household's `item_id` refused, including one the caller can read through a share.
- Weights: own, typical and none; needed gear out of every old figure; a list with no library gear gives the same figures as before.
- Ticks: marking as needed clears them on every list, a tick made through the API on needed gear isn't reported or counted, and Got it starts unticked.
- `save_item_with_location`: the link is saved with a new item and refused with an existing one; its earlier calls work unchanged.
- `care_due` leaves out needed gear and is otherwise unchanged.

**Browser checks**
- The whole first run from a fresh invite, at 1440 and 390: two kits, a shared item, a separate one, a left-out one, a renamed one with its own weight, then the kits, totals, Still need and a trip made from them.
- The flow again with gear already there, including hand-typed gear standing in, and a reload in step 2. A save whose answer is lost (the check drops the response), then Try again: one set of kits.
- Got it and Mark as still needed, and their effect on totals, the trip's packed count and Maintenance.
- Robin's pages and Pat's, with My gear's weights equal to `gear.list_contents`' for the same items.
- The existing checks rerun. Existing tests that count types or name the list functions' columns are replaced only where this spec changes the fact they state.

**Screenshots** of every new screen and of Robin's Logbook, Maintenance and Locations, at both widths, each one opened and looked at before the merge, and listed in the PR.

## 13. Left to the builder

File and component names, test numbering, exact markup, the wording of refusals (plain, and saying what to do), how the content migration is laid out, and extra indexes if a plan shows a need.
