import { useState } from 'react';
import type { WeightUnit } from '../../auth/account.ts';
import { errorMessage } from '../../lib/errors.ts';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Input from '../ui/Input.tsx';
import Select from '../ui/Select.tsx';

const UNIT_OPTIONS = [
  { value: 'imperial', label: 'Imperial (oz, lb)' },
  { value: 'metric', label: 'Metric (g, kg)' },
];

type AccountFormProps = {
  initialName: string;
  initialUnit: WeightUnit;
  submitLabel: string;
  onSave: (displayName: string, weightUnit: WeightUnit) => Promise<void>;
  savedMessage?: string;
};

// Display name and weight unit: first-time setup and the profile page share it.
export default function AccountForm({ initialName, initialUnit, submitLabel, onSave, savedMessage }: AccountFormProps) {
  const [name, setName] = useState(initialName);
  const [unit, setUnit] = useState<WeightUnit>(initialUnit);
  const [error, setError] = useState<string | null>(null);
  const [saved, setSaved] = useState(false);
  const [busy, setBusy] = useState(false);

  async function submit() {
    setBusy(true);
    setError(null);
    setSaved(false);
    try {
      await onSave(name, unit);
      setSaved(true);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <form
      className="space-y-3"
      onSubmit={(e) => {
        e.preventDefault();
        void submit();
      }}
    >
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {saved && savedMessage && <Alert tone="success">{savedMessage}</Alert>}
      <Input
        label="Display name"
        autoComplete="nickname"
        value={name}
        onChange={(e) => setName(e.target.value)}
        help="Optional. Gear’s admins see it next to your email."
      />
      <Select
        label="Weight unit"
        options={UNIT_OPTIONS}
        value={unit}
        onChange={(e) => setUnit(e.target.value === 'metric' ? 'metric' : 'imperial')}
        help="How weights are shown and typed. They are stored the same way either way."
      />
      <Button type="submit" variant="primary" disabled={busy}>
        {submitLabel}
      </Button>
    </form>
  );
}
