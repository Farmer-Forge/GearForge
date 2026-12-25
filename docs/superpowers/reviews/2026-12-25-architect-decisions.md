# GearForge v1.12: architect decisions (2026-12-25)

## Must answer before the loop runs

None. The spec settles who is offered what, and nothing here changes what the database allows.

## Default stands unless you object

D169: Where a badge sits on a wide screen. Draft: between the name and the quantity, against the numbers (task.md: `ListRow.tsx`). Other: straight after the name's text.

D170: The earlier browser checks. Draft: they are taken from the archived plans with the swaps Task 31 used and one more: the logbook check answers the export's second batch with an empty one by matching `offset=1000`, and the export no longer sends an offset, so it matches `id=lt.` instead. What it expects is unchanged. Other: leave it, and expect that one case to fail.

D171: On a phone, the action's place exists only on rows that have an action, so a trip's Trip only group ends its numbers 44 px left of the kits' groups (spec, check 1). Other: keep the place on every row, which leaves long names about 88 px.

D172: Below the gear's name on Maintenance, at every width, not only on a phone (spec design 3). The empty last column is gone. Other: keep a separate column on wide screens, which means two buttons for one action.

D173: Two person-facing words are new: "Still needed." on the page of gear that isn't the person's own. Everything else is existing copy. Other: "Its owner still needs this."

D174: The archive. Draft: plan v1.11 is archived as `ralphloop/archive/task-v1.11.md` and `activity-v1.11.md`. It ran with `doloop.sh` only, so it has no QC checklist PR to wait for. Global Constraints and Review Focus 1 to 31 carry over unchanged.
