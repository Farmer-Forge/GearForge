import type { ReactNode } from 'react';

type ListRowProps = {
  checkbox?: ReactNode;
  name: string;
  quantity: number;
  weight: string;
  badges?: ReactNode;
  action?: ReactNode;
};

// One item on a kit or trip, on a single line (Design.md: List row).
export default function ListRow({ checkbox, name, quantity, weight, badges, action }: ListRowProps) {
  return (
    <div className="flex items-center gap-2 px-2 py-1 text-sm hover:bg-gray-50">
      {checkbox}
      <span className="flex-1 truncate text-gray-900">{name}</span>
      <span className="w-10 text-right tabular-nums">{quantity}</span>
      <span className="w-20 text-right tabular-nums">{weight}</span>
      {badges && <span className="flex flex-wrap gap-2">{badges}</span>}
      {action}
    </div>
  );
}
