import { useId } from 'react';
import Button from '../../components/ui/Button.tsx';
import Select from '../../components/ui/Select.tsx';
import { LABEL_CLASSES } from '../../components/ui/fieldStyles.ts';
import type { TypeDef } from '../../lib/vocabulary.ts';

type OtherTypesProps = {
  types: TypeDef[]; // every type there is, in the order the selects list them
  mainId: number;
  others: TypeDef[];
  onChange: (others: TypeDef[]) => void;
};

// The types an item has beside its main one (spec 2026-12-25, section 5;
// Design.md: Other types): each on a line with Remove, then a select that
// adds the one picked straight away.
export default function OtherTypes({ types, mainId, others, onChange }: OtherTypesProps) {
  const id = useId();
  const chosen = types.filter((t) => others.some((o) => o.id === t.id));
  const free = types.filter((t) => t.id !== mainId && !chosen.includes(t));
  return (
    <div className="space-y-2">
      {chosen.length > 0 && (
        <div>
          <p id={id} className={LABEL_CLASSES}>
            Other types
          </p>
          <ul aria-labelledby={id} className="divide-y divide-dashed divide-gray-300">
            {chosen.map((t) => (
              <li key={t.id} className="flex items-center justify-between gap-2 text-sm text-gray-900">
                {t.name}
                <Button variant="ghost" aria-label={`Remove type: ${t.name}`} onClick={() => onChange(others.filter((o) => o.id !== t.id))}>
                  Remove
                </Button>
              </li>
            ))}
          </ul>
        </div>
      )}
      <Select
        label="Add another type"
        placeholder="—"
        options={free.map((t) => ({ value: String(t.id), label: t.name }))}
        value=""
        help="For gear that is more than one kind of thing. It gets the fields and care tasks of all its types."
        onChange={(e) => {
          const next = free.find((t) => String(t.id) === e.target.value);
          if (next) onChange([...others, next]);
        }}
      />
    </div>
  );
}
