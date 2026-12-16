import type { WeightUnit } from '../../auth/account.ts';
import type { ListWeight } from '../../lib/lists.ts';
import { formatWeight } from '../../lib/weight.ts';

// How much of a trip is ticked: rows with a tick, of the rows the person has.
export type Packed = { ticked: number; total: number };

const PARTS = [
  { label: 'Base', grams: (w: ListWeight) => w.baseG, fill: 'bg-accent-600' },
  { label: 'Worn', grams: (w: ListWeight) => w.wornG, fill: 'bg-gray-900' },
  { label: 'Consumables', grams: (w: ListWeight) => w.consumableG, fill: 'bg-teal-deep' },
];

// A share of a whole as a CSS width. These widths are the only inline styles
// in the app (Design.md: Weight panel).
function share(part: number, whole: number): string {
  return `${(part / whole) * 100}%`;
}

// The weight panel beside a kit's or trip's list (Design.md: Weight panel):
// the total on a rust band, a bar and figures for base, worn and
// consumables, how many weights are missing or typical, what is still needed
// (never in the total), and on a trip how much is packed.
export default function WeightSummary({ weight, unit, packed }: { weight: ListWeight; unit: WeightUnit; packed?: Packed }) {
  return (
    <div className="bg-card border-3 border-gray-900 rounded-xl shadow-block overflow-hidden">
      <div>
        <div className="bg-accent-600 border-b-3 border-gray-900 px-4 py-3">
          <span className="block text-xs font-extrabold uppercase tracking-widest text-cream">Total</span>{' '}
          <span className="block font-display text-2xl lg:text-3xl text-cream text-shadow-block tabular-nums">
            {formatWeight(weight.totalG, unit)}
          </span>
        </div>
        <div className="p-4 space-y-3">
          {weight.totalG > 0 && (
            <div aria-hidden="true" className="flex h-3 rounded-full border-2 border-gray-900 overflow-hidden">
              {PARTS.filter((p) => p.grams(weight) > 0).map((p) => (
                <div key={p.label} className={p.fill} style={{ width: share(p.grams(weight), weight.totalG) }} />
              ))}
            </div>
          )}
          <div className="flex flex-wrap gap-x-4 gap-y-1 lg:flex-col">
            {PARTS.map((p) => (
              <span key={p.label} className="flex items-center gap-2 lg:justify-between">
                <span className="inline-flex items-center gap-2">
                  <span aria-hidden="true" className={`h-3 w-3 shrink-0 rounded-sm border-2 border-gray-900 ${p.fill}`} />
                  <span className="text-xs font-extrabold uppercase tracking-wider text-gray-600">{p.label}</span>
                </span>{' '}
                <span className="font-bold text-gray-900 tabular-nums">{formatWeight(p.grams(weight), unit)}</span>
              </span>
            ))}
          </div>
          {(weight.unweighedCount > 0 || weight.typicalCount > 0 || weight.neededCount > 0) && (
            <div className="space-y-1 border-t-2 border-dashed border-gray-900 pt-3 text-sm">
              {weight.unweighedCount > 0 && (
                <p className="font-semibold text-warning-700">
                  {weight.unweighedCount === 1 ? '1 item has no weight' : `${weight.unweighedCount} items have no weight`}
                </p>
              )}
              {weight.typicalCount > 0 && (
                <p className="text-gray-700">
                  {weight.typicalCount === 1 ? '1 weight is typical.' : `${weight.typicalCount} weights are typical.`} Weigh yours to be sure.
                </p>
              )}
              {weight.neededCount > 0 && (
                <p className="font-semibold text-warning-700">
                  {weight.neededCount === 1 ? 'Still need 1 thing' : `Still need ${weight.neededCount} things`}
                  {weight.neededG > 0 && ` (${formatWeight(weight.neededG, unit)})`}
                </p>
              )}
            </div>
          )}
        </div>
      </div>
      {packed && packed.total > 0 && (
        <div className="px-4 pb-4">
          <div className="border-t-2 border-dashed border-gray-900 pt-3 space-y-2">
            <p className="flex items-center justify-between text-sm">
              <span className="text-xs font-extrabold uppercase tracking-wider text-gray-600">Packed</span>
              <span className="font-bold text-gray-900 tabular-nums">
                {packed.ticked} of {packed.total}
              </span>
            </p>
            <div aria-hidden="true" className="h-2.5 rounded-full border-2 border-gray-900 bg-cream overflow-hidden">
              <div className="h-full bg-mustard" style={{ width: share(packed.ticked, packed.total) }} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
