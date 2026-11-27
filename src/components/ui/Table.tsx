import type { ReactNode } from 'react';

// Design.md: Table. Scrolls sideways inside its own wrapper at phone width.
export function Table({ children }: { children: ReactNode }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-sm bg-white border border-gray-200 rounded">{children}</table>
    </div>
  );
}

export function THead({ children }: { children: ReactNode }) {
  return (
    <thead className="bg-gray-50 text-xs font-medium text-gray-500 uppercase tracking-wide">
      <tr>{children}</tr>
    </thead>
  );
}

export function TBody({ children }: { children: ReactNode }) {
  return <tbody className="divide-y divide-gray-200">{children}</tbody>;
}

export function Tr({ children }: { children: ReactNode }) {
  return <tr className="hover:bg-gray-50">{children}</tr>;
}

export function Th({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <th className={numeric ? 'px-2 py-1 text-right' : 'px-2 py-1 text-left'}>{children}</th>;
}

// How a column sorts the table now; null when another column does.
export type SortDirection = 'ascending' | 'descending';

// A header that sorts the table by its column (Design.md: Table, sortable
// headers): the label is a button, and the sorted column shows ▲ or ▼ and
// carries aria-sort. The page decides what a click does.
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
    <th aria-sort={sorted ?? undefined} className={numeric ? 'px-2 py-1 text-right' : 'px-2 py-1 text-left'}>
      <button
        type="button"
        onClick={onSort}
        className="inline-flex items-center gap-1 uppercase tracking-wide hover:text-gray-700 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500"
      >
        {children}
        <span aria-hidden="true" className={sorted === null ? 'invisible' : 'text-gray-700'}>
          {sorted === 'descending' ? '▼' : '▲'}
        </span>
      </button>
    </th>
  );
}

export function Td({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <td className={numeric ? 'px-2 py-1 text-right tabular-nums' : 'px-2 py-1 text-left'}>{children}</td>;
}
