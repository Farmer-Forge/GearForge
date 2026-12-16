import type { KitDraft } from './kitStart.ts';

// The Ready-made kits choices, kept in this tab per person until they finish,
// skip or sign out, so a reload or a phone dropping the tab loses nothing.
const PREFIX = 'gearforge.kit-start.';

// Storage can be missing or refused (a private window): then the choices last
// only as long as the page.
export function saveKitDraft(userId: string, draft: KitDraft): void {
  try {
    window.sessionStorage.setItem(PREFIX + userId, JSON.stringify(draft));
  } catch {
    // Not kept.
  }
}

export function savedKitDraft(userId: string): KitDraft | null {
  try {
    const draft = JSON.parse(window.sessionStorage.getItem(PREFIX + userId) ?? 'null') as Partial<KitDraft> | null;
    const isDraft =
      draft !== null && draft.version === 1 && Array.isArray(draft.kits) && Array.isArray(draft.picks) && typeof draft.pieces === 'object';
    return isDraft ? (draft as KitDraft) : null;
  } catch {
    return null;
  }
}

// Everyone's: nothing is left behind in the tab after a sign-out.
export function forgetKitDrafts(): void {
  try {
    const keys = Object.keys(window.sessionStorage).filter((k) => k.startsWith(PREFIX));
    for (const key of keys) window.sessionStorage.removeItem(key);
  } catch {
    // Nothing to forget.
  }
}
