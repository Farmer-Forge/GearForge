import { useState } from 'react';
import type { KitInput } from '../../lib/libraryAdmin.ts';
import Button from '../ui/Button.tsx';
import Checkbox from '../ui/Checkbox.tsx';
import Input from '../ui/Input.tsx';
import Textarea from '../ui/Textarea.tsx';

type KitFormProps = {
  groups: string[];
  initial: KitInput | null;
  submitLabel: string;
  busy: boolean;
  onSave: (input: KitInput) => void;
};

// A ready-made kit's details: name, description, group (an existing one or a
// new one), and whether its copy always gets gear of its own. Used by
// Ready-made kits (New kit) and a kit's own page (Details).
export default function KitForm({ groups, initial, submitLabel, busy, onSave }: KitFormProps) {
  const [name, setName] = useState(initial?.name ?? '');
  const [description, setDescription] = useState(initial?.description ?? '');
  const [groupName, setGroupName] = useState(initial?.groupName ?? '');
  const [isAlwaysSeparate, setIsAlwaysSeparate] = useState(initial?.isAlwaysSeparate ?? false);
  return (
    <form
      className="space-y-3"
      onSubmit={(e) => {
        e.preventDefault();
        onSave({ name, description, groupName, isAlwaysSeparate });
      }}
    >
      <Input label="Name" required maxLength={60} value={name} onChange={(e) => setName(e.target.value)} />
      <Textarea label="Description" required maxLength={300} value={description} onChange={(e) => setDescription(e.target.value)} />
      <Input
        label="Group"
        required
        maxLength={40}
        list="kit-groups"
        value={groupName}
        onChange={(e) => setGroupName(e.target.value)}
        help={`An existing group (${groups.join(', ')}) or a new one, which goes last.`}
      />
      <datalist id="kit-groups">
        {groups.map((g) => (
          <option key={g} value={g} />
        ))}
      </datalist>
      <Checkbox
        label="Always gets its own gear"
        checked={isAlwaysSeparate}
        onChange={(e) => setIsAlwaysSeparate(e.target.checked)}
      />
      <div>
        <Button
          type="submit"
          variant="primary"
          disabled={busy || name.trim() === '' || description.trim() === '' || groupName.trim() === ''}
        >
          {submitLabel}
        </Button>
      </div>
    </form>
  );
}
