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

// What WeightInput shows at its right edge.
export function weightInputUnit(unit: WeightUnit): string {
  return unit === 'metric' ? 'g' : 'oz';
}

// Grams as the person would type them: whole grams, or ounces to one decimal.
export function gramsToInput(grams: number | null, unit: WeightUnit): string {
  if (grams === null) return '';
  return unit === 'metric' ? String(Math.round(grams)) : (grams / GRAMS_PER_OUNCE).toFixed(1);
}

// Typed text to whole grams: null for empty, 'invalid' for anything that
// isn't a number of zero or more.
export function inputToGrams(text: string, unit: WeightUnit): number | null | 'invalid' {
  const trimmed = text.trim();
  if (trimmed === '') return null;
  const value = Number(trimmed);
  if (!Number.isFinite(value) || value < 0) return 'invalid';
  return Math.round(unit === 'metric' ? value : value * GRAMS_PER_OUNCE);
}
