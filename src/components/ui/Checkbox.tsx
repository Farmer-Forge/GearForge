import { useId, type InputHTMLAttributes } from 'react';

type CheckboxProps = Omit<InputHTMLAttributes<HTMLInputElement>, 'className' | 'id' | 'type'> & {
  label: string;
};

// The one checkbox (Design.md: Checkbox). Pages never write a bare checkbox
// input. The real input is drawn as the box itself (appearance-none), so a
// click lands on it; the tick is an SVG over it that lets clicks through.
// The label's padding, undone by the same negative margin, gives a 32px hit
// area without moving the row.
export default function Checkbox({ label, ...props }: CheckboxProps) {
  const id = useId();
  return (
    <label htmlFor={id} className="-m-1.5 inline-flex items-center gap-2 p-1.5 text-sm text-gray-700">
      <span className="relative inline-flex h-5 w-5 shrink-0">
        <input
          id={id}
          type="checkbox"
          className="peer h-5 w-5 appearance-none rounded border-2 border-gray-900 bg-card checked:bg-accent-600 disabled:opacity-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gray-900 focus-visible:ring-offset-2 focus-visible:ring-offset-gray-50"
          {...props}
        />
        <svg
          aria-hidden="true"
          viewBox="0 0 20 20"
          fill="none"
          className="pointer-events-none absolute inset-0 hidden h-5 w-5 text-cream peer-checked:block peer-disabled:opacity-50"
        >
          <path d="M5 10.5l3 3 7-7" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" />
        </svg>
      </span>
      {label}
    </label>
  );
}
