import type { ReactNode } from 'react';

type ChipProps = {
  selected: boolean;
  onClick: () => void;
  children: ReactNode;
};

// A filter you switch on and off (Design.md: Chip), such as a type on My gear.
export default function Chip({ selected, onClick, children }: ChipProps) {
  const tone = selected ? 'bg-accent-600 text-cream' : 'bg-card text-gray-900 hover:bg-gray-100';
  return (
    <button
      type="button"
      aria-pressed={selected}
      onClick={onClick}
      className={`inline-flex items-center rounded-full border-2 border-gray-900 px-3 py-1 text-sm font-semibold ${tone} focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gray-900 focus-visible:ring-offset-2 focus-visible:ring-offset-gray-50`}
    >
      {children}
    </button>
  );
}
