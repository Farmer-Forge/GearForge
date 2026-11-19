import type { ReactNode } from 'react';

type ChipProps = {
  selected: boolean;
  onClick: () => void;
  children: ReactNode;
};

// A filter you switch on and off (Design.md: Chip), such as a type on My gear.
export default function Chip({ selected, onClick, children }: ChipProps) {
  const tone = selected
    ? 'bg-accent-50 border-accent-500 text-accent-700'
    : 'bg-white border-gray-300 text-gray-700 hover:bg-gray-50';
  return (
    <button
      type="button"
      aria-pressed={selected}
      onClick={onClick}
      className={`inline-flex items-center rounded-full border px-2 py-0.5 text-sm ${tone} focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500`}
    >
      {children}
    </button>
  );
}
