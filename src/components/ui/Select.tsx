import { useId, type SelectHTMLAttributes } from 'react';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

export type SelectOption = { value: string; label: string };

type SelectProps = Omit<SelectHTMLAttributes<HTMLSelectElement>, 'className' | 'id' | 'children'> & {
  label: string;
  options: SelectOption[];
  placeholder?: string;
  error?: string | null;
  help?: string;
};

export default function Select({ label, options, placeholder, error, help, ...props }: SelectProps) {
  const id = useId();
  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <select id={id} className={fieldClasses(Boolean(error))} {...props}>
        {placeholder !== undefined && <option value="">{placeholder}</option>}
        {options.map((o) => (
          <option key={o.value} value={o.value}>
            {o.label}
          </option>
        ))}
      </select>
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
