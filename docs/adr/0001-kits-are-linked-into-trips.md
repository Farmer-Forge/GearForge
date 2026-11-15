# Kits are linked into trips, not copied

A trip links its kits (ForgeDB `collection_member`) instead of copying their items. Fixing a kit fixes every trip that uses it, and the database doesn't fill up with copies of the same kit. The cost, accepted by Shawn on 2026-11-15: editing or archiving a kit, or an item in it, also changes how past trips read, including their weights. Ticks aren't affected, because check-off is recorded per trip. Trip snapshots, which would freeze a past trip, are a later phase.

## Considered options

- **Copy the kit's items into each trip.** Each trip becomes a fixed record, but every trip duplicates its kits' entries, and a fix to a kit has to be repeated on every trip.
