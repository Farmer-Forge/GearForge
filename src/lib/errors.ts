// Errors from Supabase calls, with the Postgres error code kept, so a page can
// tell "that would make a cycle" (23514) from anything else.
export class DbError extends Error {
  readonly code: string | null;

  constructor(message: string, code: string | null) {
    super(message);
    this.name = 'DbError';
    this.code = code;
  }
}

type SupabaseError = { message: string; code?: string | null } | null;

export function failOn(error: SupabaseError): void {
  if (error) throw new DbError(error.message, error.code ?? null);
}

// What Chrome, Safari and Firefox say when no answer came back; a sentence
// around it stays.
const NO_ANSWER = /(?:TypeError: )?(?:Failed to fetch(?: \([^)]*\))?|Load failed(?: \([^)]*\))?|NetworkError when attempting to fetch resource\.?)/;

export function errorMessage(err: unknown): string {
  const message = err instanceof Error ? err.message : String(err);
  return message.replace(NO_ANSWER, 'the connection was lost');
}

export function errorCode(err: unknown): string | null {
  return err instanceof DbError ? err.code : null;
}
