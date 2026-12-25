import { useState } from 'react';
import Button from '../../components/ui/Button.tsx';
import Input from '../../components/ui/Input.tsx';
import { todayLocal } from '../../lib/dates.ts';

type LogCareFormProps = {
  title: string; // the care task's title, which names the form
  busy: boolean;
  onLog: (occurredOn: string, notes: string) => void;
  onCancel: () => void;
};

// "Log it" on a care task (spec 2026-11-30, section 5): when it was done
// (today unless changed) and an optional note. The item page and the
// Maintenance page both use it (Design.md: Care tasks).
export default function LogCareForm({ title, busy, onLog, onCancel }: LogCareFormProps) {
  const [occurredOn, setOccurredOn] = useState(todayLocal);
  const [notes, setNotes] = useState('');
  return (
    <form
      className="mt-1 flex max-w-md flex-wrap items-end gap-2"
      aria-label={`Log ${title}`}
      onSubmit={(e) => {
        e.preventDefault();
        onLog(occurredOn, notes);
      }}
    >
      <div className="w-40">
        <Input label="Done on" type="date" required value={occurredOn} onChange={(e) => setOccurredOn(e.target.value)} />
      </div>
      <div className="min-w-36 flex-1">
        <Input label="Note" maxLength={4000} value={notes} onChange={(e) => setNotes(e.target.value)} />
      </div>
      <Button type="submit" variant="primary" disabled={busy || occurredOn === ''}>
        Log
      </Button>
      <Button variant="ghost" onClick={onCancel}>
        Cancel
      </Button>
    </form>
  );
}
