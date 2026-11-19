import type { WeightUnit } from '../../auth/account.ts';
import type { ListWeight } from '../../lib/lists.ts';
import { formatWeight } from '../../lib/weight.ts';

// The totals strip at the top of a kit or trip (Design.md: Weight summary).
export default function WeightSummary({ weight, unit }: { weight: ListWeight; unit: WeightUnit }) {
  const figures: [string, number][] = [
    ['Total', weight.totalG],
    ['Base', weight.baseG],
    ['Worn', weight.wornG],
    ['Consumables', weight.consumableG],
  ];
  return (
    <div className="flex flex-wrap gap-x-4 gap-y-1 text-sm">
      {figures.map(([label, grams]) => (
        <span key={label}>
          <span className="text-gray-500">{label}</span>{' '}
          <span className="font-semibold text-gray-900 tabular-nums">{formatWeight(grams, unit)}</span>
        </span>
      ))}
      {weight.unweighedCount > 0 && (
        <span className="text-warning-700">
          {weight.unweighedCount === 1 ? '1 item has no weight' : `${weight.unweighedCount} items have no weight`}
        </span>
      )}
    </div>
  );
}
