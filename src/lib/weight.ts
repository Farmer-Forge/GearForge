// The one place weights are formatted and parsed (Design.md: Weight summary).
// The database always holds grams; the person's weight unit only changes what
// they see and type.
import type { WeightUnit } from '../auth/account.ts';

export const GRAMS_PER_OUNCE = 28.349523125;

// metric: "850 g" below 1,000 g, then "11.4 kg". imperial: "12.3 oz" below
// 16 oz, then "3 lb 4.1 oz". No weight: an em dash.
export function formatWeight(grams: number | null, unit: WeightUnit): string {
  if (grams === null || !Number.isFinite(grams)) return '—';
  if (unit === 'metric') {
    if (grams < 1000) return `${Math.round(grams)} g`;
    return `${(grams / 1000).toFixed(1)} kg`;
  }
  const tenths = Math.round((grams / GRAMS_PER_OUNCE) * 10);
  if (tenths < 160) return `${(tenths / 10).toFixed(1)} oz`;
  const pounds = Math.floor(tenths / 160);
  return `${pounds} lb ${((tenths - pounds * 160) / 10).toFixed(1)} oz`;
}

// A weight with ~ before it when it is the library's typical one, or adds up
// any, so it never reads as a measured weight.
export function formatMaybeTypical(grams: number | null, unit: WeightUnit, isTypical: boolean): string {
  const text = formatWeight(grams, unit);
  return isTypical && grams !== null ? `~${text}` : text;
}

// A weight as typed: pounds and ounces, or kilograms and grams (Design.md: WeightInput).
export type WeightText = { big: string; small: string };

// The two boxes of WeightInput, by the person's unit: what shows at the right
// edge, the name a screen reader says, and what else may follow the number.
export const WEIGHT_BOXES = {
  imperial: {
    big: { suffix: 'lb', name: 'pounds', pattern: /^(\d+\.?\d*|\.\d+)\s*(?:lbs?\.?)?$/i },
    small: { suffix: 'oz', name: 'ounces', pattern: /^(\d+\.?\d*|\.\d+)\s*(?:oz\.?)?$/i },
  },
  metric: {
    big: { suffix: 'kg', name: 'kilograms', pattern: /^(\d+\.?\d*|\.\d+)\s*(?:kg)?$/i },
    small: { suffix: 'g', name: 'grams', pattern: /^(\d+\.?\d*|\.\d+)\s*(?:g)?$/i },
  },
} as const;

// Grams as the person would type them: whole grams, or ounces to one decimal,
// rounded before they are split, so 16 oz is always 1 lb. A small part of
// zero is left empty when there is a big part.
export function gramsToInput(grams: number | null, unit: WeightUnit): WeightText {
  if (grams === null) return { big: '', small: '' };
  // In grams, or in tenths of an ounce.
  const total = Math.round(unit === 'metric' ? grams : (grams / GRAMS_PER_OUNCE) * 10);
  const perBig = unit === 'metric' ? 1000 : 160;
  const big = Math.floor(total / perBig);
  const small = (total % perBig) / (unit === 'metric' ? 1 : 10);
  return { big: big === 0 ? '' : String(big), small: big > 0 && small === 0 ? '' : String(small) };
}

// A ready-made kit's typical weight, rounded, because nobody weighed it:
// "~27 lb" or "~12 kg"; under a pound or a kilogram, the exact form.
export function formatRoughWeight(grams: number, unit: WeightUnit): string {
  const whole = unit === 'metric' ? grams / 1000 : grams / (GRAMS_PER_OUNCE * 16);
  return whole < 1 ? `~${formatWeight(grams, unit)}` : `~${Math.round(whole)} ${unit === 'metric' ? 'kg' : 'lb'}`;
}

// One box's text to a number of zero or more: null for empty, 'invalid' for
// anything else. It may repeat its own unit ("68 lb" in the pounds box).
export function boxToNumber(text: string, unit: WeightUnit, box: keyof WeightText): number | null | 'invalid' {
  const trimmed = text.trim();
  if (trimmed === '') return null;
  const match = WEIGHT_BOXES[unit][box].pattern.exec(trimmed);
  return match ? Number(match[1]) : 'invalid';
}

// Both boxes added up, in whole grams: null when both are empty, 'invalid'
// when either one isn't a number of zero or more.
export function inputToGrams(text: WeightText, unit: WeightUnit): number | null | 'invalid' {
  const big = boxToNumber(text.big, unit, 'big');
  const small = boxToNumber(text.small, unit, 'small');
  if (big === 'invalid' || small === 'invalid') return 'invalid';
  if (big === null && small === null) return null;
  const grams = unit === 'metric' ? (big ?? 0) * 1000 + (small ?? 0) : ((big ?? 0) * 16 + (small ?? 0)) * GRAMS_PER_OUNCE;
  // Hundreds of digits are more than a number holds.
  return Number.isFinite(grams) ? Math.round(grams) : 'invalid';
}
