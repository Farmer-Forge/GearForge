import type { ReactNode } from 'react';

// Design.md: Table. A card holds the table, which scrolls sideways inside it
// at phone width; the page never does.
export function Table({ children }: { children: ReactNode }) {
  return (
    <div className="bg-card border-3 border-gray-900 rounded-xl shadow-block overflow-hidden">
      <div className="overflow-x-auto">
        <table className="w-full text-sm">{children}</table>
      </div>
    </div>
  );
}

export function THead({ children }: { children: ReactNode }) {
  return (
    <thead className="bg-gray-900 text-cream text-xs font-extrabold uppercase tracking-wider">
      <tr>{children}</tr>
    </thead>
  );
}

export function TBody({ children }: { children: ReactNode }) {
  return <tbody className="divide-y divide-dashed divide-gray-300">{children}</tbody>;
}

export function Tr({ children }: { children: ReactNode }) {
  return <tr className="hover:bg-gray-50">{children}</tr>;
}

export function Th({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <th className={numeric ? 'px-4 py-2.5 text-right whitespace-nowrap' : 'px-4 py-2.5 text-left'}>{children}</th>;
}

// How a column sorts the table now; null when another column does.
export type SortDirection = 'ascending' | 'descending';

// A header that sorts the table by its column (Design.md: Table, sortable
// headers): the label is a button, and the sorted column shows ▲ or ▼ and
// carries aria-sort. On a number column the arrow shows before the label, so
// the label ends where the numbers do. The page decides what a click does. The header is ink,
// so its focus ring is cream.
export function SortTh({
  children,
  numeric = false,
  sorted,
  onSort,
}: {
  children: ReactNode;
  numeric?: boolean;
  sorted: SortDirection | null;
  onSort: () => void;
}) {
  return (
    <th aria-sort={sorted ?? undefined} className={numeric ? 'px-4 py-2.5 text-right whitespace-nowrap' : 'px-4 py-2.5 text-left'}>
      <button
        type="button"
        onClick={onSort}
        className={`inline-flex items-center gap-1 uppercase tracking-wider hover:text-gray-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-cream focus-visible:ring-offset-2 focus-visible:ring-offset-gray-900 ${numeric ? 'flex-row-reverse' : ''}`}
      >
        {children}
        <span aria-hidden="true" className={sorted === null ? 'invisible' : 'text-cream'}>
          {sorted === 'descending' ? '▼' : '▲'}
        </span>
      </button>
    </th>
  );
}

export function Td({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <td className={numeric ? 'px-4 py-2 text-right whitespace-nowrap tabular-nums' : 'px-4 py-2 text-left'}>{children}</td>;
}
