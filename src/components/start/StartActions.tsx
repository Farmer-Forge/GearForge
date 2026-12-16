import type { ReactNode } from 'react';

// Each step's buttons. They stay at the bottom of the window while the list
// above scrolls, because a step can be many screens long on a phone.
export default function StartActions({ children }: { children: ReactNode }) {
  return (
    <div className="sticky bottom-0 -mx-4 flex flex-wrap items-center gap-x-3 gap-y-2 border-t-2 border-gray-900 bg-gray-50 px-4 py-3">
      {children}
    </div>
  );
}
