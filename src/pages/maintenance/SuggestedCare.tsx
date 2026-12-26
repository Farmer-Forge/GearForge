import { useState } from 'react';
import Button from '../../components/ui/Button.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import { intervalLabel } from '../../lib/care.ts';
import type { CareSuggestion } from '../../lib/starterCare.ts';

type SuggestedCareProps = {
  suggestions: CareSuggestion[];
  busy: boolean;
  onAdd: (suggestions: CareSuggestion[]) => void;
  onCancel?: () => void;
};

// "2-person tent, Tarp and 3 more"
function names(all: string[]): string {
  const shown = all.length > 4 ? all.slice(0, 3) : all;
  return all.length > shown.length ? `${shown.join(', ')} and ${all.length - shown.length} more` : shown.join(', ');
}

// Typical care for the gear the person has, all ticked to start with
// (Design.md: Starter choices).
export default function SuggestedCare({ suggestions, busy, onAdd, onCancel }: SuggestedCareProps) {
  const [off, setOff] = useState<ReadonlySet<string>>(new Set());
  const chosen = suggestions.filter((s) => !off.has(s.title));

  function toggle(title: string, on: boolean) {
    const next = new Set(off);
    if (on) next.delete(title);
    else next.add(title);
    setOff(next);
  }

  return (
    <Card>
      <section aria-labelledby="suggested-care-title" className="space-y-3">
        <h2 id="suggested-care-title" className="font-display text-xl text-gray-900">
          Suggested care for your gear
        </h2>
        <p className="text-sm text-gray-500">
          Typical care, to change or delete on the gear's own page. Follow the maker's instructions where they differ. The first date counts from
          the day you bought the gear, or from today.
        </p>
        <Checkbox
          label="Select all"
          checked={chosen.length === suggestions.length}
          disabled={busy}
          onChange={(e) => setOff(e.target.checked ? new Set() : new Set(suggestions.map((s) => s.title)))}
        />
        <ul className="grid gap-x-6 gap-y-3 border-t-2 border-dashed border-gray-900 pt-3 lg:grid-cols-2" aria-label="Suggested care">
          {suggestions.map((s) => (
            <li key={s.title}>
              <Checkbox label={s.title} checked={!off.has(s.title)} disabled={busy} onChange={(e) => toggle(s.title, e.target.checked)} />
              <div className="pl-7 text-sm text-gray-500">
                <p>
                  {intervalLabel(s.intervalDays)} · {s.typeName === null ? '' : `all ${s.typeName}: `}
                  {names(s.itemNames)}
                </p>
                <p>{s.instructions}</p>
              </div>
            </li>
          ))}
        </ul>
        <div className="flex flex-wrap items-center gap-2">
          <Button variant="primary" disabled={busy || chosen.length === 0} onClick={() => onAdd(chosen)}>
            {chosen.length === 0 ? 'Add care' : `Add ${chosen.length} of ${suggestions.length}`}
          </Button>
          {onCancel && (
            <Button variant="ghost" onClick={onCancel}>
              Cancel
            </Button>
          )}
        </div>
      </section>
    </Card>
  );
}
