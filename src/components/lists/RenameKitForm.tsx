import { useState } from 'react';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Input from '../ui/Input.tsx';

type RenameKitFormProps = {
  initialName: string;
  busy: boolean;
  onSave: (name: string) => void;
  onCancel: () => void;
};

// A kit's name, changed on its page.
export default function RenameKitForm({ initialName, busy, onSave, onCancel }: RenameKitFormProps) {
  const [name, setName] = useState(initialName);
  return (
    <Card>
      <form
        className="space-y-3"
        onSubmit={(e) => {
          e.preventDefault();
          if (name.trim() !== '') onSave(name);
        }}
      >
        <Input label="Name" required value={name} onChange={(e) => setName(e.target.value)} />
        <div className="flex flex-wrap gap-2">
          <Button type="submit" variant="primary" disabled={busy || name.trim() === ''}>
            Save name
          </Button>
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
        </div>
      </form>
    </Card>
  );
}
