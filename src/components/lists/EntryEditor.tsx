import { useState } from 'react';
import Button from '../ui/Button.tsx';
import Checkbox from '../ui/Checkbox.tsx';
import Input from '../ui/Input.tsx';

type EntryEditorProps = {
  initialQuantity: number;
  initialWorn: boolean;
  busy: boolean;
  onSave: (quantity: number, isWorn: boolean) => void;
  onRemove: () => void;
  onCancel: () => void;
};

// Opens under a list row: the entry's quantity and worn setting.
export default function EntryEditor({ initialQuantity, initialWorn, busy, onSave, onRemove, onCancel }: EntryEditorProps) {
  const [quantity, setQuantity] = useState(String(initialQuantity));
  const [isWorn, setIsWorn] = useState(initialWorn);
  const parsed = Number(quantity);
  const isValid = Number.isInteger(parsed) && parsed >= 1;

  return (
    <div className="flex flex-wrap items-end gap-2 border-t border-dashed border-gray-300 px-4 py-2">
      <div className="w-24">
        <Input
          label="Quantity"
          type="number"
          min={1}
          step={1}
          value={quantity}
          error={isValid ? null : 'At least 1'}
          onChange={(e) => setQuantity(e.target.value)}
        />
      </div>
      <div className="py-1.5">
        <Checkbox label="Worn" checked={isWorn} onChange={(e) => setIsWorn(e.target.checked)} />
      </div>
      <Button variant="secondary" disabled={!isValid || busy} onClick={() => onSave(parsed, isWorn)}>
        Save
      </Button>
      <Button variant="danger" disabled={busy} onClick={onRemove}>
        Remove
      </Button>
      <Button variant="ghost" disabled={busy} onClick={onCancel}>
        Cancel
      </Button>
    </div>
  );
}
