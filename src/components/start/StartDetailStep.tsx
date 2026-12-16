import { useState } from 'react';
import { useAccount, type WeightUnit } from '../../auth/account.ts';
import { changePiece, usedPieces, type KitDraft, type Piece, type StartContext } from '../../lib/kitStart.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Input from '../ui/Input.tsx';
import WeightInput from '../ui/WeightInput.tsx';
import StartActions from './StartActions.tsx';
import StartHeading from './StartHeading.tsx';

type StartDetailStepProps = {
  draft: KitDraft;
  context: StartContext;
  busy: boolean;
  error: string | null;
  onChange: (draft: KitDraft) => void;
  onBack: () => void;
  onCreate: () => void;
};

// Step 3: a name, a brand and a weight for the new gear the person has, all
// optional, so each thing is one line until they ask for its fields. Gear they
// had before is changed on its own page.
export default function StartDetailStep({ draft, context, busy, error, onChange, onBack, onCreate }: StartDetailStepProps) {
  const { weightUnit } = useAccount();
  const [invalid, setInvalid] = useState<Set<string>>(new Set());
  const pieces = usedPieces(draft).filter((p) => p.piece.isHad && p.piece.itemId === null);

  function setValid(ref: string, isValid: boolean) {
    setInvalid((s) => {
      const next = new Set(s);
      if (isValid) next.delete(ref);
      else next.add(ref);
      return next;
    });
  }

  return (
    <div className="space-y-4">
      <StartHeading
        step={3}
        title="Make it yours"
        text="Optional: add a name, a brand or your own weight to anything here. You can also do it later, one piece at a time."
      />
      {pieces.length === 0 ? (
        <p className="text-sm text-gray-700">Nothing new to describe. Make your kits, then tick things off as you get them.</p>
      ) : (
        <Card>
          <fieldset disabled={busy || draft.isSent} aria-label="Details" className="min-w-0 divide-y divide-dashed divide-gray-300">
            {pieces.map(({ ref, itemKey, piece, isSeparate, kitName }) => {
              const libraryItem = context.library.byKey.get(itemKey);
              if (!libraryItem) return null;
              return (
                <DetailRow
                  key={ref}
                  name={libraryItem.name}
                  kitName={isSeparate ? kitName : null}
                  typicalG={libraryItem.weightG}
                  unit={weightUnit}
                  piece={piece}
                  onChange={(change) => onChange(changePiece(draft, context.items, ref, change))}
                  onValid={(isValid) => setValid(ref, isValid)}
                />
              );
            })}
          </fieldset>
        </Card>
      )}
      <StartActions>
        {/* In the bar, so it's in view wherever the list is. */}
        {draft.isSent && !busy && (
          <div className="w-full">
            <Alert tone="warning">
              We can't tell whether your kits were saved{error ? `: ${error}` : ''}. Try again to find out: the same kits are never made twice. Your choices
              stay as they are until then, and you can change the kits on their own pages.
            </Alert>
          </div>
        )}
        {error && !draft.isSent && (
          <div className="w-full">
            <Alert tone="danger">Your kits couldn't be saved: {error}. Your choices are kept, so you can try again.</Alert>
          </div>
        )}
        <Button variant="secondary" disabled={busy || draft.isSent} onClick={onBack}>
          Back
        </Button>
        <Button variant="primary" disabled={busy || invalid.size > 0} onClick={onCreate}>
          {error || (draft.isSent && !busy) ? 'Try again' : 'Create my kits'}
        </Button>
        {invalid.size > 0 && <span className="text-sm text-danger-700">A weight above needs fixing.</span>}
      </StartActions>
    </div>
  );
}

type DetailRowProps = {
  name: string;
  // The kit it belongs to, when it's that kit's own.
  kitName: string | null;
  typicalG: number;
  unit: WeightUnit;
  piece: Piece;
  onChange: (change: Partial<Piece>) => void;
  onValid: (isValid: boolean) => void;
};

function DetailRow({ name, kitName, typicalG, unit, piece, onChange, onValid }: DetailRowProps) {
  // Open when something was filled in before (Back and forth, or a reload).
  const [wasFilled] = useState(piece.name !== '' || piece.brand !== '' || piece.weightG !== null);
  const [isOpen, setIsOpen] = useState(wasFilled);
  const label = kitName === null ? name : `${name}, ${kitName}`;
  return (
    <div role="group" aria-label={label} className="py-1.5 text-sm">
      <div className="flex min-h-11 items-center gap-3 sm:min-h-0">
        <span className="min-w-0 flex-1 text-gray-900">
          {name}
          {kitName !== null && <span className="text-gray-500"> in {kitName}</span>}
        </span>
        <span className="shrink-0 text-right tabular-nums">{formatMaybeTypical(piece.weightG ?? typicalG, unit, piece.weightG === null)}</span>
        {!isOpen && (
          <Button variant="ghost" aria-label={`Add details: ${label}`} onClick={() => setIsOpen(true)}>
            Add details
          </Button>
        )}
      </div>
      {isOpen && (
        <div className="grid gap-3 pb-2 pt-1 sm:grid-cols-3">
          <Input label="Name" autoFocus={!wasFilled} placeholder={name} value={piece.name} onChange={(e) => onChange({ name: e.target.value })} />
          <Input label="Brand" value={piece.brand} onChange={(e) => onChange({ brand: e.target.value })} />
          <WeightInput
            label="Weight"
            unit={unit}
            initialGrams={piece.weightG}
            help={`Typical: ${formatMaybeTypical(typicalG, unit, false)}. Leave it empty to use that.`}
            onChange={({ grams, isValid }) => {
              onValid(isValid);
              onChange({ weightG: grams });
            }}
          />
        </div>
      )}
    </div>
  );
}
