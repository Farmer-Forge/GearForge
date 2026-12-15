import type { ReactNode } from 'react';

// A raised surface (Design.md: Card). flush drops the padding and clips the
// contents, for a list panel whose rows and group headers run to the edges.
export default function Card({ children, flush = false }: { children: ReactNode; flush?: boolean }) {
  const inside = flush ? 'overflow-hidden' : 'p-4';
  return <div className={`bg-card border-3 border-gray-900 rounded-xl shadow-block ${inside}`}>{children}</div>;
}
