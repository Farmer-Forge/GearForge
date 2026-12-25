# GearForge

A private, text-first gear list and trip packing planner for long-distance paddlers and backpackers, built on the ForgeDB item model. Each person keeps their own gear, groups it into kits, and plans trips from those kits.

## Library

**Library**:
The gear Farmer-Forge describes for everyone, each piece with a type and a typical weight.
_Avoid_: catalogue, database

**Library item**:
One generic piece of gear in the library, such as "Headlamp". Nobody owns it; a person's item can come from it.
_Avoid_: product, generic item

**Kit template**:
A ready-made kit for one use that a person copies and changes. The copy is theirs and never follows the template. On screen: "ready-made kit".
_Avoid_: base kit, preset

**Typical weight**:
A library item's weight, used for an item that came from it until the person enters their own. Shown with `~`.
_Avoid_: default weight, estimate

**Retired**:
A library item or kit template that is no longer offered: Add item's search and the ready-made kits leave it out, but it keeps its key, and gear that came from it keeps its typical weight. Only an admin retires or restores one. A person's own gear is archived, never retired.
_Avoid_: deleted, archived (for library things)

## Gear

**Item**:
One piece of gear a person owns, such as a tent, a stove or a bag of food.
_Avoid_: product, equipment, gear piece

**Type**:
A kind of thing an item is (tent, stove, food). Every item has one main type and can have other types; it is of each of them, so its fields, its care tasks and the type filter follow them all.
_Avoid_: category, item type

**Main type**:
The one type that names an item where there is room for one, such as the logbook. A library item's type becomes the main type of the gear made from it.
_Avoid_: primary type (outside code)

**Other types**:
The types an item is of beside its main one, shown as "also Tent, Tarp". In no order of their own, so they are shown by name.
_Avoid_: secondary types, tags

**Trait**:
A named property an item or list entry can carry, such as weight, brand, or worn. Users see traits as an item's fields.
_Avoid_: attribute, field (in code and docs), spec

**Vocabulary**:
The fixed set of types, traits and list kinds GearForge ships with. Users don't edit it in v1.
_Avoid_: taxonomy, categories

**Consumable**:
An item that gets used up on a trip, such as food, fuel or water. It belongs to the item, so it's the same on every list.
_Avoid_: disposable, supplies

**Needed**:
An item a person's kit calls for that they don't have yet. On screen: "still need". It's never ticked and never in a total.
_Avoid_: wishlist, missing

**Separate item**:
An item that belongs to one kit only, such as the bandages in a first aid kit, so no other kit offers to share it.
_Avoid_: dedicated, duplicate

**Archived**:
An item or list that is kept but hidden. An archived item or kit drops out of every trip, past trips included.
_Avoid_: deleted, inactive, retired (that word is for the library)

**Location**:
A place gear is kept: a garage, a shelf, a bin. Locations nest (Garage › Shelf 2 › Blue bin), and each item has at most one. Shown by its path.
_Avoid_: place, storage, bin (as the general word), collection (outside ForgeDB code)

**Event**:
Something that happened to an item, on a date: maintenance, an inspection, a repair, a modification, its purchase, a loan, a milestone or a note. An item's events are its history.
_Avoid_: log entry, record, activity

**Care task**:
What an item needs, such as re-applying DWR, with an optional interval in days ("as needed" without one). It is for one item, or for all gear of a type in the household, main type or not. Doing it is an event tied to the task.
_Avoid_: reminder, chore, job

**Due**:
A care task whose next date has passed (overdue) or comes within 30 days (due soon). The next date counts the interval from the last time it was done, else from the purchase date, else from the day the task was made.
_Avoid_: expiring (that is the Expires on field)

**Logbook**:
Every event on the household's gear in one list, newest first, archived gear's included; an item's history is its part of it. On the page, its lines are entries.
_Avoid_: timeline, journal, activity feed

**Photo**:
A picture of an item, with an optional caption. An item holds up to 20; one of them is its main photo, shown first and larger.
_Avoid_: image, picture (in the app's words), attachment, gallery

## Lists

**List**:
Either a kit or a trip: a named group of items and kits.
_Avoid_: collection (outside ForgeDB code)

**Kit**:
The bag, bin or box a person grabs for one use, with the items and smaller kits in it, such as a kayak race kit holding its own first aid kit. A kit is linked into trips, never copied, so changing a kit changes every trip that uses it.
_Avoid_: set, bundle, loadout, template (a kit is not a kit template), base kit

**Trip**:
The packing list for one outing. It links kits and holds trip-only items. A trip never sits inside another list.
_Avoid_: packing list, manifest, outing, plan

**List entry**:
One item's place on one list, with that place's quantity and its worn setting.
_Avoid_: line, link, membership, row

**Quantity**:
How many of an item a list entry stands for, such as 2 fuel canisters. It is always at least 1.
_Avoid_: count, amount

**Worn**:
A list entry for something carried on the body (boots, a rain jacket), so it doesn't count toward base weight. It belongs to the list entry, not the item.
_Avoid_: on-body, wearing

**Trip-only item**:
An item added straight to a trip instead of coming from a kit. If the same item is also in one of the trip's kits, the trip-only entry wins for that trip.
_Avoid_: extra, override, one-off

## Packing

**Ticked**:
An item marked as packed on one particular trip. Ticking on one trip never affects another trip, even one that uses the same kit.
_Avoid_: checked (in the UI), packed, done

**Tick all**:
Ticking every item shown under one kit's heading on a trip, all at once.
_Avoid_: check kit, select all

## Weight

**Total weight**:
Everything on a trip or kit that the person has: each entry's weight multiplied by its quantity. Needed items are left out.
_Avoid_: pack weight, gross weight

**Base weight**:
Total weight minus worn weight and consumable weight. It's the number backpackers compare between setups.
_Avoid_: dry weight, skin-out weight

**Worn weight**:
The weight of the worn entries.

**Consumable weight**:
The weight of consumable items that aren't worn. A worn consumable counts only as worn.

**Unweighed item**:
An item with neither a weight of its own nor a typical one. It's counted on screen so totals are never silently short.
_Avoid_: missing weight

**Weight unit**:
A person's display choice, metric (g, kg) or imperial (oz, lb). Weights are always stored the same way, whatever the setting.
_Avoid_: units system

## People

**Household**:
The owner of items and lists. In v1 each person has exactly one, created on first sign-in, and it's never shown in the app.
_Avoid_: account, family, team, group

**Profile**:
A person's identity shared across Farmer-Forge outdoor apps: display name and the admin flag.
_Avoid_: user record, account
