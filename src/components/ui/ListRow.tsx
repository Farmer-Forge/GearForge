import type { ReactNode } from 'react';

type ListRowProps = {
  checkbox?: ReactNode;
  name: string;
  quantity: number;
  weight: string;
  badges?: ReactNode;
  action?: ReactNode;
};

// One item on a kit or trip (Design.md: List row). From sm, a single line.
// Below sm, at least 44px tall for a thumb; the name wraps rather than being
// cut short, and the badges take their own line under it.
export default function ListRow({ checkbox, name, quantity, weight, badges, action }: ListRowProps) {
  return (
    <div className="flex min-h-11 flex-wrap items-center gap-x-3 gap-y-1 px-4 py-1.5 text-sm hover:bg-gray-50 sm:min-h-0 sm:flex-nowrap">
      {checkbox}
      <span className="min-w-0 flex-1 break-words text-gray-900 sm:truncate">{name}</span>
      <span className="w-10 text-right tabular-nums">{quantity}</span>
      <span className="w-20 text-right tabular-nums">{weight}</span>
      {badges && (
        <span className={`order-last flex w-full flex-wrap gap-2 empty:hidden sm:order-none sm:w-auto ${checkbox ? 'pl-8 sm:pl-0' : ''}`}>
          {badges}
        </span>
      )}
      {action}
    </div>
  );
}
