import { useState } from 'react';
import type { ListRef } from '../../lib/lists.ts';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Select from '../ui/Select.tsx';

type AddKitPanelProps = {
  kits: ListRef[];
  busy: boolean;
  onAdd: (kitId: number) => void;
  onCancel: () => void;
};

// "+ Kit": offers only kits, never trips (a trip never sits inside a list).
export default function AddKitPanel({ kits, busy, onAdd, onCancel }: AddKitPanelProps) {
  const [kitId, setKitId] = useState('');

  return (
    <Card>
      <form
        className="space-y-3"
        onSubmit={(e) => {
          e.preventDefault();
          if (kitId !== '') onAdd(Number(kitId));
        }}
      >
        <Select
          label="Kit"
          placeholder={kits.length === 0 ? 'No kits left to add' : 'Choose a kit'}
          options={kits.map((k) => ({ value: String(k.id), label: k.name }))}
          value={kitId}
          onChange={(e) => setKitId(e.target.value)}
          help="Kits are linked, not copied: a change to the kit shows here too."
        />
        <div className="flex flex-wrap gap-2">
          <Button type="submit" variant="primary" disabled={kitId === '' || busy}>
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
