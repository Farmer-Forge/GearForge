import { useState } from 'react';
import type { GearItem } from '../../lib/items.ts';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Checkbox from '../ui/Checkbox.tsx';
import Input from '../ui/Input.tsx';
import Select from '../ui/Select.tsx';

type AddItemPanelProps = {
  items: GearItem[];
  kitNames: Map<number, string[]>;
  help?: string;
  busy: boolean;
  onAdd: (itemId: number, quantity: number, isWorn: boolean) => void;
  onCancel: () => void;
};

// An item in the picker: its name and type, and what tells it apart: the kit a
// separate item belongs to, and whether it is still needed.
function optionLabel(item: GearItem, kitNames: Map<number, string[]>): string {
  const kits = item.source?.isSeparate ? (kitNames.get(item.id) ?? []) : [];
  const notes = [...(kits.length > 0 ? [`in ${kits.join(', ')}`] : []), ...(item.isNeeded ? ['still need'] : [])];
  const label = item.typeName ? `${item.name} (${item.typeName})` : item.name;
  return notes.length > 0 ? `${label}, ${notes.join(', ')}` : label;
}

// "+ Item": one of the person's active items, with its quantity and worn setting.
export default function AddItemPanel({ items, kitNames, help, busy, onAdd, onCancel }: AddItemPanelProps) {
  const [itemId, setItemId] = useState('');
  const [quantity, setQuantity] = useState('1');
  const [isWorn, setIsWorn] = useState(false);
  const parsed = Number(quantity);
  const isValid = itemId !== '' && Number.isInteger(parsed) && parsed >= 1;

  return (
    <Card>
      <form
        className="space-y-3"
        onSubmit={(e) => {
          e.preventDefault();
          if (isValid) onAdd(Number(itemId), parsed, isWorn);
        }}
      >
        <Select
          label="Item"
          placeholder={items.length === 0 ? 'No gear left to add' : 'Choose an item'}
          options={items.map((i) => ({ value: String(i.id), label: optionLabel(i, kitNames) }))}
          value={itemId}
          onChange={(e) => setItemId(e.target.value)}
          help={help}
        />
        <div className="flex flex-wrap items-end gap-2">
          <div className="w-24">
            <Input label="Quantity" type="number" min={1} step={1} value={quantity} onChange={(e) => setQuantity(e.target.value)} />
          </div>
          <div className="py-1.5">
            <Checkbox label="Worn" checked={isWorn} onChange={(e) => setIsWorn(e.target.checked)} />
          </div>
        </div>
        <div className="flex flex-wrap gap-2">
          <Button type="submit" variant="primary" disabled={!isValid || busy}>
            Add
          </Button>
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
        </div>
      </form>
    </Card>
  );
}
