import { useId, type InputHTMLAttributes } from 'react';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

type InputProps = Omit<InputHTMLAttributes<HTMLInputElement>, 'className' | 'id'> & {
  label: string;
  error?: string | null;
  help?: string;
};

export default function Input({ label, error, help, ...props }: InputProps) {
  const id = useId();
  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <input id={id} className={fieldClasses(Boolean(error))} {...props} />
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
