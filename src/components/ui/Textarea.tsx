import { useId, type TextareaHTMLAttributes } from 'react';
import { ERROR_CLASSES, HELP_CLASSES, LABEL_CLASSES, fieldClasses } from './fieldStyles.ts';

type TextareaProps = Omit<TextareaHTMLAttributes<HTMLTextAreaElement>, 'className' | 'id'> & {
  label: string;
  error?: string | null;
  help?: string;
};

// Several lines of text (Design.md: Input, Select and Textarea): the same
// label, field, help and error classes as Input.
export default function Textarea({ label, error, help, rows = 3, ...props }: TextareaProps) {
  const id = useId();
  return (
    <div>
      <label htmlFor={id} className={LABEL_CLASSES}>
        {label}
      </label>
      <textarea id={id} rows={rows} className={fieldClasses(Boolean(error))} {...props} />
      {error ? <p className={ERROR_CLASSES}>{error}</p> : help ? <p className={HELP_CLASSES}>{help}</p> : null}
    </div>
  );
}
