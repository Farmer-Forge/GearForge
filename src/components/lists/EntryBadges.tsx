import type { ContentRow } from '../../lib/lists.ts';
import Badge from '../ui/Badge.tsx';

// The badges a list row carries: worn, consumable, no weight.
export default function EntryBadges({ row }: { row: ContentRow }) {
  return (
    <>
      {row.isWorn && <Badge tone="neutral">worn</Badge>}
      {row.isConsumable && <Badge tone="accent">consumable</Badge>}
      {row.weightG === null && <Badge tone="warning">no weight</Badge>}
    </>
  );
}
