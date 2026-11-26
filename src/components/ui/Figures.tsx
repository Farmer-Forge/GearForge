// A strip of labelled counts (Design.md: Figures), like the weight summary:
// the admin report's totals.
export type Figure = { label: string; value: number | string };

export default function Figures({ figures }: { figures: Figure[] }) {
  return (
    <div className="flex flex-wrap gap-x-4 gap-y-1 text-sm">
      {figures.map((f) => (
        <span key={f.label}>
          <span className="text-gray-500">{f.label}</span>{' '}
          <span className="font-semibold text-gray-900 tabular-nums">{f.value}</span>
        </span>
      ))}
    </div>
  );
}
