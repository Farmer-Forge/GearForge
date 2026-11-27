# GearForge v1.3: architect decisions (2026-11-27)

For `ralphloop/task.md`, Task 15, on the `plan/task-15` branch, revised after plan-adversary round 1 (0 High, 2 Med, 2 Low; `docs/superpowers/specs/2026-11-27-gearforge-v1.3-plan-adversary-r1.md`). Silence counts as yes for every **Default stands** line. Numbering continues from v1.2's file (D31 to D43).

The spec's own decisions (`docs/superpowers/specs/2026-11-27-gearforge-gear-details-design.md`) are recorded in `task.md` as facts, not repeated here: the details are traits, not tables; three groups (Shawn's pick, approach B); Purchase and condition on every type, Expiry and Size and material on named types; Condition a pick-list; groups under headings after the standard fields; length stored in centimetres; GearForge-only, with no ForgeDB change.

**Who decided:** Shawn approved approach B and then said "dive in using your own recommendation, I have to walk away for the afternoon" (2026-11-27), and the planner merges plans and tasks (owner, 2026-11-27). Every line below is the planner's call, for Shawn to check afterwards.

## Must answer before doloop.sh

None. The spec settles the scope and every rule a user would notice. Task 15 changes no grant, policy, auth guard, loop file or infrastructure: vocabulary stays readable by every signed-in person and writable only by an app admin, as ForgeDB has it.

## Default stands unless you object

D44: Condition's options. Draft: New, Good, Worn, Needs repair, in that order (task.md: Task 15 Step 1, the migration). Other: add "Retired". Left out because Archive already means "out of use for good", and two ways to say it would disagree.

D45: Which types get Expiry and Size and material. Draft: Expiry on food, fuel, first aid, toiletries and electronics (batteries); Size and material on boat, paddle, tent, tarp, backpack, sleeping bag, quilt, sleeping pad and dry bag (task.md: Task 15 Step 1, the migration). Other: any other split; a later migration can add links, since nothing removes them.

D46: Replacing `01200_gear_vocabulary.test.sql` and `01700_admin_types.test.sql` (task.md: Global Constraints 4, v1.3; Task 15 Step 1). Both asserted exactly four standard fields and fail by design once the details exist. Draft: each gets a full new version changing only that assertion and its header comment, with the same plan count; the Verify shows only those two files modified and four lines removed. Other: leave them and accept a red suite (not possible: the gate would block).

D47: Units. Draft: length stored in cm to 0.1, shown and typed in cm (metric) or inches (imperial, to 0.1, no feet field), following the person's existing weight setting; purchase price in USD only; packed volume in litres for everyone (task.md: Task 15 Step 2, `measure.ts`). Other: feet and inches for long boats; a currency setting.

D48: v1.1's admin check (Task 11) is not rerun by Task 15. Its "Add type" case counts 4 type links for a new type, and a new type now has 11, so it would fail on that one case. `01700` test 3, `01900` test 16 and the details check's last case cover `admin_add_type` now (task.md: Task 15 Step 3, intro). Follow-up: a later task that wants the admin check back gives its new version a **new file name**, because the Verify's rerun takes the first copy of a name it finds in the plan (Task 11's); plan-adversary round 1, F4. Other: rerun it and expect exactly one known failure.

D49: The manual link. Draft: "Open link" under the field, a plain link with the ghost button look, `target="_blank"` and `rel="noopener noreferrer"`, only for an `http:` or `https:` address (task.md: Task 15 Step 2, `ItemFormPage.tsx` and `Design.md`). Other: no link at all, or the field itself clickable.

D50: A type an admin adds gets the standard four and the purchase and condition group (11 fields), not Expiry or Size (task.md: Task 15 Step 1, `gear.admin_add_type`). Other: a choice of groups on the admin page (a spec non-goal).

D51: No seed change (task.md: Task 15, Files; the Verify's `SEED TYPES AND WEIGHT UNCHANGED`). The review app shows the new fields empty; the details check fills them in and removes them. Other: seed a few of Pat's items with details, which would ripple into the earlier checks' expectations.

D52: The field groups live in the app (`FIELD_GROUPS` in `vocabulary.ts`), not in the database (task.md: Task 15 Step 2). A trait not in the map goes with the standard fields. Other: a group column on `forge.type_trait`, which would be a ForgeDB change.

D53: Run with `doloop.sh` (one task), not `chain.sh`; the planner checks the PR (files byte-identical to the plan, own boxes only) and merges it (owner, 2026-11-27).

D54: Shared vocabulary (plan-adversary round 1, F3). Gear types and traits are global to the Supabase project, so if another ForgeDB app's vocabulary is ever on the same project, this migration links GearForge's seven purchase fields to that app's types too ("every type"), and a trait key that app already defines (`condition`, `length`, `material`) is kept as it is and reused (`on conflict do nothing`). Draft: accept it for now, under the v1 spec's rule to decide vocabulary collisions when a second app arrives; GearForge is the only ForgeDB app on its project today. Add it to the hosted-beta checklist (vocabulary namespacing is already in the backlog). Other: a guard that stops the migration when an existing trait differs, or "every type" limited to GearForge's own types (a spec change).
