// Button and ButtonLink share these classes (Design.md: Button).
export type ButtonVariant = 'primary' | 'secondary' | 'danger' | 'ghost';

const VARIANT: Record<ButtonVariant, string> = {
  primary:
    'bg-mustard text-gray-900 border-gray-900 shadow-block-sm hover:bg-mustard-dark active:translate-x-px active:translate-y-px active:shadow-none',
  secondary: 'bg-card text-gray-900 border-gray-900 hover:bg-gray-100',
  danger: 'bg-transparent text-danger-700 border-danger-700 hover:bg-danger-50',
  ghost: 'text-accent-700 hover:text-gray-900 hover:underline',
};

const BOXED = 'rounded-full border-2 px-4 py-2 text-sm font-bold';
const ALL =
  'inline-flex items-center justify-center disabled:opacity-50 disabled:cursor-not-allowed focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gray-900 focus-visible:ring-offset-2 focus-visible:ring-offset-gray-50';

export function buttonClasses(variant: ButtonVariant): string {
  const box = variant === 'ghost' ? 'text-sm font-bold' : BOXED;
  return `${ALL} ${box} ${VARIANT[variant]}`;
}
