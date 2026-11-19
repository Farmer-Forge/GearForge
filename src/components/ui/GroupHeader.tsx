import type { ReactNode } from 'react';

type GroupHeaderProps = {
  title: ReactNode;
  count?: string;
  actions?: ReactNode;
};

// The heading over one kit's rows, or over a list's own entries
// (Design.md: Group header). count is the ticked count on a trip ("4/6").
export default function GroupHeader({ title, count, actions }: GroupHeaderProps) {
  return (
    <div className="flex items-center gap-2 bg-gray-50 border-y border-gray-200 px-2 py-1">
      <span className="flex-1 text-sm font-semibold text-gray-900">{title}</span>
      {count && <span className="text-xs text-gray-500 tabular-nums">{count}</span>}
      {actions}
    </div>
  );
}
