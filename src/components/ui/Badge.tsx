import type { ReactNode } from 'react';

type Tone = 'neutral' | 'accent' | 'warning';

const TONE: Record<Tone, string> = {
  neutral: 'border-gray-900 text-gray-900',
  accent: 'border-teal-deep text-teal-deep',
  warning: 'border-warning-700 text-warning-700',
};

// Design.md: Badge. neutral for worn and archived, accent (drawn in teal) for
// consumable, warning for no weight.
export default function Badge({ tone = 'neutral', children }: { tone?: Tone; children: ReactNode }) {
  return (
    <span
      className={`inline-flex items-center rounded-full border-2 bg-card px-2 py-0.5 text-xs font-extrabold uppercase tracking-wide ${TONE[tone]}`}
    >
      {children}
    </span>
  );
}
