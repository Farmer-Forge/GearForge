import { useState } from 'react';
import { useAccount } from '../../auth/account.ts';
import { hasTypicalWeight, itemWeight, type GearItem } from '../../lib/items.ts';
import {
  changeLine,
  changePiece,
  leaderOf,
  pieceOf,
  pieceRef,
  usableItems,
  type DraftKit,
  type DraftLine,
  type KitDraft,
  type StartContext,
} from '../../lib/kitStart.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';
import Button from '../ui/Button.tsx';
import Checkbox from '../ui/Checkbox.tsx';
import Select from '../ui/Select.tsx';

type StartLineProps = {
  kit: DraftKit;
  line: DraftLine;
  draft: KitDraft;
  context: StartContext;
  itemById: Map<number, GearItem>;
  onChange: (draft: KitDraft) => void;
};

// One thing a kit calls for: a tick for "I have it", and, under its name, what
// it is shared with and what else it could be.
export default function StartLine({ kit, line, draft, context, itemById, onChange }: StartLineProps) {
  const { weightUnit } = useAccount();
  const [isChoosing, setIsChoosing] = useState(false);
  const libraryItem = context.library.byKey.get(line.itemKey);
  if (!libraryItem) return null;
  const { items } = context;
  const label = line.quantity > 1 ? `${libraryItem.name} × ${line.quantity}` : libraryItem.name;

  if (line.isOut) {
    return (
      <div className="flex min-h-11 items-center justify-between gap-3 py-1.5 text-sm sm:min-h-0">
        <span className="text-gray-500">{label}: left out</span>
        <Button variant="ghost" aria-label={`Put back: ${libraryItem.name}`} onClick={() => onChange(changeLine(draft, items, kit.ref, line.itemKey, { isOut: false }))}>
          Put back
        </Button>
      </div>
    );
  }

  const ref = pieceRef(kit, line);
  const piece = pieceOf(draft, kit, line);
  const item = piece.itemId === null ? null : (itemById.get(piece.itemId) ?? null);
  const leader = line.isOwn ? null : leaderOf(draft, line.itemKey);
  const isFollower = leader !== null && leader.ref !== kit.ref;
  // Gear the person has can't be unticked here, only left out or replaced.
  const isFixed = isFollower || (item !== null && !item.isNeeded);
  const usable = isFollower || kit.isAlwaysSeparate || item !== null ? [] : usableItems(draft, items, ref, libraryItem);
  const weight = item
    ? formatMaybeTypical(scale(itemWeight(item), line.quantity), weightUnit, hasTypicalWeight(item))
    : formatMaybeTypical(libraryItem.weightG * line.quantity, weightUnit, true);

  const own = (
    <Button variant="ghost" aria-label={`This kit has its own: ${libraryItem.name}`} onClick={() => onChange(changeLine(draft, items, kit.ref, line.itemKey, { isOwn: true }))}>
      This kit has its own
    </Button>
  );

  return (
    <div className="py-1.5 text-sm">
      <div className="flex min-h-11 items-center gap-3 sm:min-h-0">
        <span className="min-w-0 flex-1">
          <Checkbox
            label={item && item.name !== libraryItem.name ? `${label}: using your ${item.name}` : label}
            checked={piece.isHad}
            disabled={isFixed}
            onChange={(e) => onChange(changePiece(draft, items, ref, { isHad: e.target.checked }))}
          />
        </span>
        <span className="shrink-0 text-right tabular-nums">{weight}</span>
        <Button variant="ghost" aria-label={`Leave out: ${libraryItem.name}`} onClick={() => onChange(changeLine(draft, items, kit.ref, line.itemKey, { isOut: true }))}>
          Leave out
        </Button>
      </div>
      <div className="flex flex-wrap items-center gap-x-3 gap-y-1 pl-7 text-gray-500 empty:hidden">
        {isFollower && (
          <>
            <span>Same one as in {leader.name}.</span>
            {own}
          </>
        )}
        {!isFollower && piece.chosen === 'found' && (
          <>
            <span>{item?.isNeeded ? 'It’s on your Still need list.' : 'You have this already.'}</span>
            {own}
          </>
        )}
        {!isFollower && piece.chosen === 'picked' && (
          <>
            {item?.isNeeded && <span>It’s on your Still need list.</span>}
            <Button variant="ghost" aria-label={`Use a new one instead: ${libraryItem.name}`} onClick={() => onChange(changePiece(draft, items, ref, { itemId: null, chosen: null, isHad: false }))}>
              Use a new one instead
            </Button>
          </>
        )}
        {line.isOwn && !kit.isAlwaysSeparate && (
          <Button variant="ghost" aria-label={`Share it with other kits: ${libraryItem.name}`} onClick={() => onChange(changeLine(draft, items, kit.ref, line.itemKey, { isOwn: false }))}>
            Share it with other kits
          </Button>
        )}
        {usable.length > 0 && !isChoosing && (
          <Button variant="ghost" aria-label={`Use something I have: ${libraryItem.name}`} onClick={() => setIsChoosing(true)}>
            Use something I have
          </Button>
        )}
      </div>
      {usable.length > 0 && isChoosing && (
        <div className="max-w-sm pl-7 pt-1">
          <Select
            label={`Use for ${libraryItem.name}`}
            placeholder="Choose from your gear"
            options={usable.map((i) => ({ value: String(i.id), label: i.name }))}
            value=""
            onChange={(e) => {
              setIsChoosing(false);
              if (e.target.value !== '') onChange(changePiece(draft, items, ref, { itemId: Number(e.target.value), chosen: 'picked', isHad: true }));
            }}
          />
        </div>
      )}
    </div>
  );
}

function scale(grams: number | null, quantity: number): number | null {
  return grams === null ? null : grams * quantity;
}
