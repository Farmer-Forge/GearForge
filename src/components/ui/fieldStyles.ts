// Shared by Input, Select and WeightInput (Design.md: Input, Select and Textarea).
export const LABEL_CLASSES = 'block text-sm font-semibold text-gray-900 mb-1';
export const HELP_CLASSES = 'mt-1 text-sm text-gray-500';
export const ERROR_CLASSES = 'mt-1 text-sm text-danger-700';

export function fieldClasses(hasError: boolean): string {
  const border = hasError ? 'border-danger-500' : 'border-gray-900';
  return `w-full rounded-lg border-2 ${border} bg-card px-3 py-2 text-sm text-gray-900 placeholder:text-gray-400 focus:outline-none focus:border-accent-500 focus:ring-2 focus:ring-gray-900 focus:ring-offset-2 focus:ring-offset-gray-50`;
}
