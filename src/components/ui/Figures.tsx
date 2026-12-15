// A strip of labelled counts (Design.md: Figures), with the weight panel's
// label and value styles: the admin report's totals.
export type Figure = { label: string; value: number | string };

export default function Figures({ figures }: { figures: Figure[] }) {
  return (
    <div className="flex flex-wrap gap-x-4 gap-y-1 text-sm">
      {figures.map((f) => (
        <span key={f.label}>
          <span className="text-xs font-extrabold uppercase tracking-wider text-gray-600">{f.label}</span>{' '}
          <span className="font-bold text-gray-900 tabular-nums">{f.value}</span>
        </span>
      ))}
    </div>
  );
}
