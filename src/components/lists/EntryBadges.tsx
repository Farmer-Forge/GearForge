import type { ContentRow } from '../../lib/lists.ts';
import Badge from '../ui/Badge.tsx';

// The badges a list row carries: need it, worn, consumable, no weight (which
// only matters once they have it).
export default function EntryBadges({ row }: { row: ContentRow }) {
  return (
    <>
      {row.isNeeded && <Badge tone="warning">need it</Badge>}
      {row.isWorn && <Badge tone="neutral">worn</Badge>}
      {row.isConsumable && <Badge tone="accent">consumable</Badge>}
      {row.weightG === null && !row.isNeeded && <Badge tone="warning">no weight</Badge>}
    </>
  );
}
