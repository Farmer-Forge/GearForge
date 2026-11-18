// Button and ButtonLink share these classes (Design.md: Button).
export type ButtonVariant = 'primary' | 'secondary' | 'danger' | 'ghost';

const VARIANT: Record<ButtonVariant, string> = {
  primary: 'bg-accent-600 text-white hover:bg-accent-700',
  secondary: 'bg-white text-gray-700 border border-gray-300 hover:bg-gray-50',
  danger: 'bg-white text-danger-700 border border-danger-500 hover:bg-danger-50',
  ghost: 'text-accent-600 hover:text-accent-700 hover:underline',
};

const BOXED = 'px-3 py-1.5 rounded text-sm font-medium';
const ALL =
  'inline-flex items-center disabled:opacity-50 disabled:cursor-not-allowed focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-500';

export function buttonClasses(variant: ButtonVariant): string {
  const box = variant === 'ghost' ? 'text-sm' : BOXED;
  return `${ALL} ${box} ${VARIANT[variant]}`;
}
