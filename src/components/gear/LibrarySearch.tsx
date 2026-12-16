import { useState } from 'react';
import type { WeightUnit } from '../../auth/account.ts';
import { searchLibrary, type LibraryItem } from '../../lib/library.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';
import Button from '../ui/Button.tsx';
import Input from '../ui/Input.tsx';

type LibrarySearchProps = {
  items: LibraryItem[];
  chosen: LibraryItem | null;
  unit: WeightUnit;
  onChoose: (item: LibraryItem | null) => void;
};

const SHOWN = 8;

// "Find it in the library" on Add item: optional, and choosing one fills in
// the type and the name, and gives the item its typical weight.
export default function LibrarySearch({ items, chosen, unit, onChoose }: LibrarySearchProps) {
  const [text, setText] = useState('');
  if (chosen) {
    return (
      <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
        <span className="text-gray-700">
          From the library: <span className="font-semibold text-gray-900">{chosen.name}</span>
        </span>
        <Button variant="ghost" onClick={() => onChoose(null)}>
          Clear
        </Button>
      </div>
    );
  }
  const found = searchLibrary(items, text);
  return (
    <div className="space-y-2">
      <Input
        label="Find it in the library"
        type="search"
        autoComplete="off"
        value={text}
        onChange={(e) => setText(e.target.value)}
        // Enter would save the form; here it only means "search".
        onKeyDown={(e) => {
          if (e.key === 'Enter') e.preventDefault();
        }}
        help="Optional. It fills in the type and a typical weight. Or choose a type below and type it in yourself."
      />
      {text.trim() !== '' && found.length === 0 && <p className="text-sm text-gray-500">Nothing in the library matches. Choose a type below instead.</p>}
      {found.length > 0 && (
        <ul aria-label="Library matches" className="divide-y divide-dashed divide-gray-300 text-sm">
          {found.slice(0, SHOWN).map((item) => (
            <li key={item.key} className="flex items-center justify-between gap-3 py-1.5">
              <Button
                variant="ghost"
                onClick={() => {
                  setText('');
                  onChoose(item);
                }}
              >
                {item.name}
              </Button>
              <span className="shrink-0 tabular-nums">{formatMaybeTypical(item.weightG, unit, true)}</span>
            </li>
          ))}
          {found.length > SHOWN && <li className="py-1.5 text-gray-500">{found.length - SHOWN} more. Type more of the name.</li>}
        </ul>
      )}
    </div>
  );
}
