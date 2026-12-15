# The library is GearForge's own, and typical weights are read live

The gear library, its typical weights and the kit templates are GearForge tables that a migration fills (spec 2026-12-15). Gear that came from the library remembers which library item it came from, and until the person enters a weight of their own, the library item's typical weight counts, read at that moment. So a better typical weight reaches everyone who never weighed theirs, and a person's own weight is never touched. The cost, the same trade as ADR 0001: correcting a library weight also changes the totals of past trips whose gear was never weighed. A library item that should go is retired, never deleted, so the gear that came from it keeps its weight.

## Considered options

- **Library items as ForgeDB items that no household owns.** ForgeDB's central rule is that a household owns every item and list: the column is required, links across households are refused, and every policy starts from membership. All three would have to be loosened for everyone.
- **A generic catalogue in ForgeDB.** ADR 0002 sends what another app could use there, but no second app needs one yet. Events, care tasks and photos also started in `gear`.
- **Copy the typical weight into the person's item.** The totals stay simple, but a copied weight can't be told from a measured one, so the app could neither mark it as typical nor correct it later.
