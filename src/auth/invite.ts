// An invite link is /sign-up?invite=<code>. The code stays in the address
// through sign-up (or sign-in, for someone who already has a login) into
// first-time setup, which redeems it. It is also kept in this browser's
// storage when the link is opened, so it survives an email confirmation or a
// detour before setup; setup forgets it once it has been redeemed or refused.
const STORAGE_KEY = 'gearforge.invite';

export function inviteCode(params: URLSearchParams): string | null {
  const code = params.get('invite')?.trim() ?? '';
  return code === '' ? null : code;
}

export function withInvite(path: string, code: string | null): string {
  return code === null ? path : `${path}?invite=${encodeURIComponent(code)}`;
}

// Storage can be missing or refused (a private window): then only the
// address carries the code.
export function rememberInvite(code: string | null): void {
  if (code === null) return;
  try {
    window.localStorage.setItem(STORAGE_KEY, code);
  } catch {
    // Not stored; the address still has it.
  }
}

export function rememberedInvite(): string | null {
  try {
    const code = window.localStorage.getItem(STORAGE_KEY)?.trim() ?? '';
    return code === '' ? null : code;
  } catch {
    return null;
  }
}

export function forgetInvite(): void {
  try {
    window.localStorage.removeItem(STORAGE_KEY);
  } catch {
    // Nothing to forget.
  }
}
