import type { ReactNode } from 'react';

type PageHeaderProps = {
  title: string;
  back?: ReactNode;
  actions?: ReactNode;
};

// The top of a page with no menu button of its own (Design.md: Page header): an optional
// "← Back to …" link, the h1, and the page's actions on the same line.
export default function PageHeader({ title, back, actions }: PageHeaderProps) {
  return (
    <div>
      {back && <div className="mb-1">{back}</div>}
      <div className="flex flex-wrap items-center gap-2">
        <h1 className="flex-1 font-display text-3xl sm:text-4xl leading-tight text-accent-600">{title}</h1>
        {actions && <div className="flex flex-wrap items-center gap-2">{actions}</div>}
      </div>
    </div>
  );
}
