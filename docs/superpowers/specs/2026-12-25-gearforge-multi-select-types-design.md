# GearForge v1.13: gear with more than one type

- Date: 2026-12-25
- Status: Codex gate `APPROVE` (2026-12-25, round 2; round 1 had one Med, fixed). Every **(call)** was accepted.
- Builds on `main` `1402534` (v1.12, 1068 tests).
- Tier for the plan: **L** (a migration that replaces functions, a trigger function and a view).
- Decided by the owner (2026-12-18): an item can have more than one type, and the My gear Type filter picks several at once, showing an item if it has any of them. Everything marked **(call)** is this spec's own decision, open to the gate and the owner.

## 1. Why

Some gear is more than one kind of thing: a tarp that is also the tent, a rain jacket that is also clothing. Today an item has exactly one type, so the person has to pick one, and the filter, the type's care tasks and the type's fields all miss the other. The filter also takes one type at a time, so "everything I sleep in" can't be shown.

ForgeDB already allows this: `forge.item_type` holds any number of types per item, at most one of them primary. GearForge's own code is what limits it to one.

## 2. Goals, non-goals, anti-goals

**Goals**
- A person can give an item a main type and any number of other types, and change them later.
- The item's form offers the fields of all its types.
- My gear filters by several types at once, on a computer and on a phone.
- The filter, type care tasks, "use gear you have" in ready-made kits, and the admin's item counts all treat an item as belonging to each of its types.

**Non-goals**
- Several types on a library item. It keeps one, which becomes the main type of gear made from it.
- An "all of these types" filter, or saved filters.
- Several types in the Admin library's filter.
- People making their own types.
- Changing the fields a type offers.
- The two other database messages that still say "GearForge" (`gear.admin_add_type` and the invite functions).

**Anti-goals (a failure even if it works)**
- An item with one type looks or behaves differently from today, except where section 5 says so.
- Changing which type is the main one loses a field's value while the item still has both types.
- An item shows under a filter with nothing on its row saying why.
- A care task covers one item twice, or reaches another household's gear.

## 3. The model

- **Main type:** required, exactly one, as today (`is_primary`). It names the item wherever there is room for one type: the Logbook and its CSV, Locations, the Add item panel on kits and trips, and `gear.list_contents`. None of these change.
- **Other types:** none or more (`is_primary = false`), in no order of their own. They are shown by name.
- An item **is of** a type if that type is its main type or one of its others.

`CONTEXT.md`'s entry for **Type** changes to say this, and gains **Main type** and **Other types**. "Primary" stays a code word and never shows on screen.

Existing items need no data change: each already has one main type and no others.

## 4. Database

One new migration in `gear`, named later than `20261220000200`. No `forge` object, table, policy or existing migration changes.

1. **`gear.save_item` and `gear.save_item_with_location`** gain a last argument, `p_other_type_keys text[] default '{}'`.
   - The call states the item's whole set of types, as `p_values` already states all its values. Leaving the argument out means no other types. **(call)**
   - Null counts as an empty list. A repeated key, or the main type's key, counts once. An unknown or null key in the list is refused (`22023`), and nothing is saved.
   - A value is accepted if **any** of the item's types offers that trait, and is stored once. A trait none of them offers is still refused (`22023`).
   - Adding an argument means dropping and re-creating both functions, so each gets its `revoke` and `grant` again. No older signature may remain: with two, the API can't tell which one a call means.
   - Everything else stays: `security invoker`, one transaction, the suspended and set-up checks, the row lock on an existing item, and the refusals. `gear.save_item`'s two access messages take the current "Gear" wording, since the function is rewritten anyway.
2. **`gear.care_due` and `gear.check_item_event_care_task`** cover an item if it **is of** the task's type, not only by its main type. Each still tests with `exists`, so a task and an item make one row at most. The household rule stays as it is.
3. **`gear.admin_list_types`** counts every item that is of the type. The counts can then add up to more than the number of items. It also takes the "Gear" wording.

`gear.list_contents`, `gear.logbook` and `gear.create_kits_from_templates` don't change. `database.types.ts` is regenerated.

## 5. Screens

**Item form.** "Type" becomes **Main type**. Under it, once a main type is chosen, comes **Other types**:

```
Main type
[ Tarp                      v ]
Other types
Tent  [Remove]
[ Add another type          v ]
Its fields and care tasks come from all its types.
```

- "Add another type" is the existing Select. It lists the types the item doesn't have, and picking one adds it straight away. Each added type is a line with a ghost **Remove** button (`aria-label` "Remove type: Tent").
- **Choosing a main type that is already an other type swaps them**, so the old main type is kept as an other type. Any other choice replaces the main type, as today. **(call)**
- **Fields** are those of all its types, each once, in the order fields have today: the lowest `sort_order` any of its types gives the trait, then the key.
- Removing a type removes the fields only that type offered, and Save drops their values. That is today's rule for changing the type. Save isn't held back by an invalid value in a field that is no longer shown.
- Pre-ticking "consumable" on a new item follows the main type only.
- Choosing a library item sets the main type to the library item's, with no swap, and takes that type out of the others. Adding or removing other types keeps the library item. Changing the main type away from it drops the library item, as today, and that includes a swap.

**My gear, the filter.**
- From `sm`: the same chips, now switched on and off one by one. **All** clears them, and is on when none is chosen.
- Below `sm`: the Select can't hold several choices, so a secondary button takes its place, reading "Type: all", "Type: Tent" or "Type: 3 chosen". It opens and closes the same chips under it (`aria-expanded`). It starts closed and stays open while the person picks. **(call)**
- The choices are every type the shown gear is of, by name, plus any chosen type that no longer has gear, as today.
- The address holds one `type` per choice (`?type=tarp&type=tent`), without repeats and sorted by key. Old links with one type still work. Previous and Next on an item's page follow the same filter.
- Turning "Still need" on or off clears the types, as today.

**My gear, the rows.**
- The Type column shows the main type. Under it, in the small muted style the kits line uses, comes "also Tent, Shelter". Rows with one type look as they do today.
- Sorting by Type uses the main type's name.
- Rows fold into one line only if their **whole set of types and main type** match, along with the name and needed state. Otherwise the folded line would show types some of its gear doesn't have. **(call)**

**Care on the item's page.**
- An item shows the care tasks of every type it is of. **(call:** a rain jacket filed under Clothing should still come due for its waterproofing.**)** Adding a type can therefore make a task due at once, as changing the type can today.
- The badge ("all Rain gear") and the delete warning name the **task's** type, not the item's main type.
- When adding a task to an item with several types, the checkbox "For every Tent item" gives way to a Select, **For**: "Only this item" (first), then "Every Tarp item", "Every Tent item", main type first. With one type, the checkbox stays. The choice uses the item's **saved** types.

**Ready-made kits.** "Use gear you have" offers an item that is of the library item's type. Its other conditions stay.

**Admin → Gear types.** The Items column counts as in section 4. The page needs no other change.

`Design.md` is updated for the form's Other types, the phone filter and the care form's Select.

## 6. Approaches considered

**How the types are saved**
- **One more argument on the two save functions (chosen).** The types, fields and values change in one transaction, and the check that a value belongs to one of the types stays in one place.
- **One array, main type first.** Shorter, but it hides which type is the main one in the order of a list, and it breaks every existing call and test.
- **The page writes `forge.item_type` itself.** Two requests, so a failure between them leaves values without the type that offers them.

**What a type means for care tasks and kits**
- **Any of the item's types (chosen).** It matches the filter, so a type means one thing everywhere.
- **Only the main type.** The database would change less, but a jacket shown under Rain gear would miss the Rain gear care tasks, with nothing to say why.

**The filter on a phone**
- **A button that opens the chips (chosen).** It uses parts the app has, and stays small until opened.
- **A native multiple Select.** It looks different on every phone, and shows as a tall list box in a narrow computer window.

## 7. When it can be built

**It can be built and merged on `main` now.** The shared project is pinned to `455bca5` in outdoor-db's `sources.lock`, which holds 34 of GearForge's migrations; `main` already has 36, from v1.10. The Stage A live window therefore doesn't see this migration, as long as nobody moves that pin before the window. The hosted database gets it afterwards, with v1.10's two, through a new pin, a new rehearsal and the owner's go.

The app and this migration belong together: the new app calls the new argument. No hosted GearForge exists yet, so there is no older app to keep working.

## 8. What must be proved

Each new check is break-tested: undo what it guards, and it must fail.

**Database (pgTAP)**
1. Saving with other types stores one main row and the others. Saving again replaces the whole set, and leaving the argument out clears the others. Repeats and the main key count once.
2. A value offered only by an other type is saved. One that no type offers is refused, and so is an unknown or null type key; in each case the existing item is unchanged.
3. Swapping the main and an other type keeps a value that only one of the two offers.
4. Someone outside the household can't save the item's types, and neither can a suspended person, someone not set up, or `anon`. Exactly one signature of each save function exists.
5. A task for a type covers an item that has it as an other type: one row in `care_due`, and logging it works. After the type is removed, the item is no longer covered, a new log is refused (`23514`), and the old entry stays and can still be edited.
6. A type task still doesn't cover another household's item with that type as an other type.
7. `admin_list_types` counts an item once under each of its types.
8. The Logbook and `list_contents` still give one row per event and per entry, with the main type, for an item with three types.

**Browser (production build, at 1440 and 390 px)**
1. Add an item with two types, fill in a field only the second offers, save and reopen: both types and the value are there. Swap the types and save: the value is still there. Remove the second type and save: the field and value are gone.
2. Two chips show the gear of either type and nothing else. An item with both shows once. Its row names the type that matched. Reloading, the back link, and Previous and Next keep the filter. An old `?type=tent` link works.
3. At 390 px the button says what is chosen, opens and closes the chips, and the page body doesn't scroll sideways.
4. Two items with the same name fold when their types match, and don't when only one has an other type.
5. Care on an item with two saved types:
   - **For** lists "Only this item", then the main type, then the other type, in that order.
   - Adding or removing a type in the form without saving doesn't change what **For** lists. After saving and reopening, it does.
   - A task added for the second type shows there and on another item of that type. Its badge, and the warning when deleting it, name the second type, not the main one.
   - An item with one type has the checkbox and no **For** Select.
6. In a ready-made kit, gear is offered through its other type.
7. For an item with one type, the item page and its My gear row are as before, apart from the labels in section 5.

The full database suite and the earlier browser checks pass, apart from changes this spec causes, which the plan lists one by one. The sample data gains at least one item with two types, so the owner can see it in the review app.

## 9. Left to the planner

The split into tasks, component names, how the types sit on `GearItem`, which sample item gets two types, and the wording of small help lines.
