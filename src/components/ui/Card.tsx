import type { ReactNode } from 'react';

export default function Card({ children }: { children: ReactNode }) {
  return <div className="bg-white border border-gray-200 rounded p-3">{children}</div>;
}
