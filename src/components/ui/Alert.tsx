import type { ReactNode } from 'react';

type Tone = 'info' | 'success' | 'warning' | 'danger';

const TONE: Record<Tone, string> = {
  info: 'bg-accent-50 border-accent-100 text-accent-700',
  success: 'bg-success-50 border-success-100 text-success-700',
  warning: 'bg-warning-50 border-warning-100 text-warning-700',
  danger: 'bg-danger-50 border-danger-100 text-danger-700',
};

export default function Alert({ tone = 'info', children }: { tone?: Tone; children: ReactNode }) {
  return (
    <div role={tone === 'danger' ? 'alert' : 'status'} className={`rounded-lg border-2 p-3 text-sm ${TONE[tone]}`}>
      {children}
    </div>
  );
}
