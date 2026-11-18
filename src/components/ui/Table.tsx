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

export function Td({ children, numeric = false }: { children?: ReactNode; numeric?: boolean }) {
  return <td className={numeric ? 'px-2 py-1 text-right tabular-nums' : 'px-2 py-1 text-left'}>{children}</td>;
}
