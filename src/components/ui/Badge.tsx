import type { ReactNode } from 'react';

type Tone = 'neutral' | 'accent' | 'warning';

const TONE: Record<Tone, string> = {
  neutral: 'bg-gray-100 text-gray-700',
  accent: 'bg-accent-50 text-accent-700',
  warning: 'bg-warning-50 text-warning-700',
};

// Design.md: Badge. neutral for worn and archived, accent for consumable,
// warning for no weight.
export default function Badge({ tone = 'neutral', children }: { tone?: Tone; children: ReactNode }) {
  return <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${TONE[tone]}`}>{children}</span>;
}
