import { useId, useState } from 'react';
import type { WeightUnit } from '../../auth/account.ts';
import { gramsToInput, inputToGrams, weightInputUnit } from '../../lib/weight.ts';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

type WeightInputProps = {
  label: string;
  unit: WeightUnit;
  initialGrams: number | null;
  onChange: (value: { grams: number | null; isValid: boolean }) => void;
  help?: string;
};

// The person types in their own unit (g; or oz, or pounds and ounces); the parent always gets whole
// grams, or null for "no weight" (Design.md: WeightInput).
export default function WeightInput({ label, unit, initialGrams, onChange, help }: WeightInputProps) {
  const id = useId();
  const [text, setText] = useState(() => gramsToInput(initialGrams, unit));
  const parsed = inputToGrams(text, unit);
  const example = unit === 'metric' ? '12.5' : '12.5, or 3 lb 4 oz';
  const error = parsed === 'invalid' ? `Enter a number, such as ${example}, or leave it empty.` : null;

  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <div className="relative">
        <input
          id={id}
          // A phone's number pad has no letters, and pounds need them.
          inputMode={unit === 'metric' ? 'decimal' : 'text'}
          className={`${fieldClasses(Boolean(error))} pr-8 text-right tabular-nums`}
          value={text}
          onChange={(e) => {
            setText(e.target.value);
            const next = inputToGrams(e.target.value, unit);
            onChange(next === 'invalid' ? { grams: null, isValid: false } : { grams: next, isValid: true });
          }}
        />
        <span className="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-2 text-sm text-gray-500">
          {weightInputUnit(unit)}
        </span>
      </div>
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
