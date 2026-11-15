# Generic model changes go into ForgeDB; ForgeDB files are copied unchanged

GearForge is the first app on ForgeDB, and Farmer-Forge is still in its forge-building stage. Anything another app could use goes into ForgeDB as a tagged release, built and ratified by ForgeDB's own loop: for example, a list entry's quantity and its traits (v0.2.0). It does not go into GearForge's `gear` schema. GearForge copies ForgeDB's migrations and tests from the tag byte for byte, never edits them, and a Verify step diffs them against the tag. Only gear-specific things live in GearForge: the vocabulary, the `gear` schema and the app.

## Considered options

- **A `gear.list_entry` table.** Faster, and ForgeDB stays untouched. But it would need its own row-level security copied from ForgeDB's access rules, and the next app would have to build it again.

## Consequences

- A GearForge feature that needs a model change waits for a ForgeDB release.
- GearForge upgrades ForgeDB by copying new migrations from a newer tag.
