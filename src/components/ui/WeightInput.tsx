import { useId, useState } from 'react';
import type { WeightUnit } from '../../auth/account.ts';
import type { WeightText } from '../../lib/weight.ts';
import { WEIGHT_BOXES, boxToNumber, gramsToInput, inputToGrams } from '../../lib/weight.ts';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

type WeightInputProps = {
  label: string;
  unit: WeightUnit;
  initialGrams: number | null;
  onChange: (value: { grams: number | null; isValid: boolean }) => void;
  help?: string;
};

// Two boxes in the person's own unit, pounds and ounces or kilograms and grams; the parent
// always gets whole grams, or null for "no weight" (Design.md: WeightInput).
export default function WeightInput({ label, unit, initialGrams, onChange, help }: WeightInputProps) {
  const id = useId();
  const [text, setText] = useState<WeightText>(() => gramsToInput(initialGrams, unit));
  const example = unit === 'metric' ? '1 kg and 250 g' : '3 lb and 4 oz';
  const error = inputToGrams(text, unit) === 'invalid' ? `Enter numbers only, such as ${example}, or leave both empty.` : null;

  function change(next: WeightText) {
    setText(next);
    const grams = inputToGrams(next, unit);
    onChange(grams === 'invalid' ? { grams: null, isValid: false } : { grams, isValid: true });
  }

  return (
    <div role="group" aria-labelledby={`${id}-label`}>
      <span id={`${id}-label`} className={LABEL_CLASSES}>
        {label}
      </span>
      <div className="flex gap-2">
        {(['big', 'small'] as const).map((box) => {
          const { suffix, name } = WEIGHT_BOXES[unit][box];
          return (
            <div key={box} className="relative min-w-0 flex-1">
              <input
                aria-label={`${label} in ${name}`}
                aria-describedby={error || help ? `${id}-note` : undefined}
                inputMode="decimal"
                className={`${fieldClasses(boxToNumber(text[box], unit, box) === 'invalid')} pr-8 text-right tabular-nums`}
                value={text[box]}
                onChange={(e) => change({ ...text, [box]: e.target.value })}
              />
              <span className="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-2 text-sm text-gray-500">{suffix}</span>
            </div>
          );
        })}
      </div>
      {(error || help) && (
        <p id={`${id}-note`} className={error ? ERROR_CLASSES : HELP_CLASSES}>
          {error ?? help}
        </p>
      )}
    </div>
  );
}
