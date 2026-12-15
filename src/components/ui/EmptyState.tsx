import type { ReactNode } from 'react';

type EmptyStateProps = {
  title: string;
  description?: string;
  action?: ReactNode;
};

// Always says what to do next (Design.md: Empty state).
export default function EmptyState({ title, description, action }: EmptyStateProps) {
  return (
    <div className="py-6 text-center">
      <p className="font-display text-lg text-gray-900">{title}</p>
      {description && <p className="text-sm text-gray-500 mt-1">{description}</p>}
      {action && <div className="mt-3">{action}</div>}
    </div>
  );
}
