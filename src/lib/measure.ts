// Numbers on the gear form other than weight (spec 2026-11-27, section 5):
// lengths, and plain amounts (a price, a packed volume). The database always
// holds a length in centimetres; the person's unit (the same setting as for
// weight) only changes what they see and type: centimetres, or inches.
import type { WeightUnit } from '../auth/account.ts';

export const CM_PER_INCH = 2.54;

// What the length field shows at its right edge.
export function lengthInputUnit(unit: WeightUnit): string {
  return unit === 'metric' ? 'cm' : 'in';
}

// One decimal, without a trailing ".0".
function oneDecimal(value: number): string {
  return String(Math.round(value * 10) / 10);
}

// Centimetres as the person would type them: centimetres, or inches, to one decimal.
export function cmToInput(cm: number | null, unit: WeightUnit): string {
  if (cm === null) return '';
  return oneDecimal(unit === 'metric' ? cm : cm / CM_PER_INCH);
}

// Typed text to a number of zero or more: null for empty, 'invalid' for anything else.
export function inputToAmount(text: string): number | null | 'invalid' {
  const trimmed = text.trim();
  if (trimmed === '') return null;
  const value = Number(trimmed);
  if (!Number.isFinite(value) || value < 0) return 'invalid';
  return value;
}

// Typed text to centimetres, to one decimal: null for empty, 'invalid' for
// anything that isn't a number of zero or more.
export function inputToCm(text: string, unit: WeightUnit): number | null | 'invalid' {
  const value = inputToAmount(text);
  if (value === null || value === 'invalid') return value;
  return Math.round((unit === 'metric' ? value : value * CM_PER_INCH) * 10) / 10;
}

// A stored amount as the person would type it.
export function amountToInput(value: number | null): string {
  return value === null ? '' : String(value);
}
