import { useId, type InputHTMLAttributes } from 'react';

type CheckboxProps = Omit<InputHTMLAttributes<HTMLInputElement>, 'className' | 'id' | 'type'> & {
  label: string;
};

// The one checkbox (Design.md: Checkbox). Pages never write a bare checkbox input.
export default function Checkbox({ label, ...props }: CheckboxProps) {
  const id = useId();
  return (
    <label htmlFor={id} className="inline-flex items-center gap-2 text-sm text-gray-700">
      <input
        id={id}
        type="checkbox"
        className="h-4 w-4 rounded border-gray-300 accent-accent-600 focus:outline-none focus:ring-2 focus:ring-accent-500"
        {...props}
      />
      {label}
    </label>
  );
}
