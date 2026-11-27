import { useId, useState } from 'react';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

type MeasureInputProps = {
  label: string;
  suffix: string;
  initialText: string;
  parse: (text: string) => number | null | 'invalid';
  onChange: (value: { value: number | null; isValid: boolean }) => void;
  help?: string;
};

// A number with its unit at the right edge (USD, L, cm or in), for any number
// trait but weight (Design.md: MeasureInput). The person types in the unit
// shown; parse (from src/lib/measure.ts) turns that into what is stored.
export default function MeasureInput({ label, suffix, initialText, parse, onChange, help }: MeasureInputProps) {
  const id = useId();
  const [text, setText] = useState(initialText);
  const error = parse(text) === 'invalid' ? 'Enter a number, such as 12.5, or leave it empty.' : null;

  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <div className="relative">
        <input
          id={id}
          inputMode="decimal"
          className={`${fieldClasses(Boolean(error))} pr-12 text-right tabular-nums`}
          value={text}
          onChange={(e) => {
            setText(e.target.value);
            const next = parse(e.target.value);
            onChange(next === 'invalid' ? { value: null, isValid: false } : { value: next, isValid: true });
          }}
        />
        <span className="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-2 text-sm text-gray-500">
          {suffix}
        </span>
      </div>
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
