import { useState } from 'react';
import type { TripDates } from '../../lib/trips.ts';
import Button from '../ui/Button.tsx';
import Input from '../ui/Input.tsx';

type TripDatesFormProps = {
  initial: TripDates;
  submitLabel: string;
  busy: boolean;
  onSave: (dates: TripDates) => void;
  onCancel?: () => void;
};

// Start and end dates, both optional. The end can't come before the start.
export default function TripDatesForm({ initial, submitLabel, busy, onSave, onCancel }: TripDatesFormProps) {
  const [start, setStart] = useState(initial.start ?? '');
  const [end, setEnd] = useState(initial.end ?? '');
  const backwards = start !== '' && end !== '' && end < start;

  return (
    <div className="space-y-3">
      <div className="flex flex-wrap gap-2">
        <Input label="Start date" type="date" value={start} onChange={(e) => setStart(e.target.value)} />
        <Input
          label="End date"
          type="date"
          value={end}
          onChange={(e) => setEnd(e.target.value)}
          error={backwards ? 'The end date is before the start date.' : null}
        />
      </div>
      <div className="flex flex-wrap gap-2">
        <Button
          variant="secondary"
          disabled={busy || backwards}
          onClick={() => onSave({ start: start === '' ? null : start, end: end === '' ? null : end })}
        >
          {submitLabel}
        </Button>
        {onCancel && (
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
        )}
      </div>
    </div>
  );
}
