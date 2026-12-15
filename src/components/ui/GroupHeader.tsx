import type { ReactNode } from 'react';

type GroupHeaderProps = {
  title: ReactNode;
  count?: string;
  actions?: ReactNode;
};

// The heading over one kit's rows, or over a list's own entries
// (Design.md: Group header). count is the ticked count on a trip ("4/6").
// The first one in a flush Card has no top border (the Card's own is there).
export default function GroupHeader({ title, count, actions }: GroupHeaderProps) {
  return (
    <div className="flex items-center gap-3 bg-gray-100 border-y-2 border-gray-900 px-4 py-2 first:border-t-0">
      <span className="flex-1 font-display text-lg text-gray-900">{title}</span>
      {count && <span className="text-xs text-gray-600 tabular-nums">{count}</span>}
      {actions}
    </div>
  );
}
