// Shared by Input, Select and WeightInput (Design.md: Input, Select and Textarea).
export const LABEL_CLASSES = 'block text-sm font-medium text-gray-700 mb-1';
export const HELP_CLASSES = 'mt-1 text-sm text-gray-500';
export const ERROR_CLASSES = 'mt-1 text-sm text-danger-700';

export function fieldClasses(hasError: boolean): string {
  const border = hasError ? 'border-danger-500' : 'border-gray-300';
  return `w-full rounded border ${border} bg-white px-2 py-1.5 text-sm text-gray-900 placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-accent-500 focus:border-accent-500`;
}
