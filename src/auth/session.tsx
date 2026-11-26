import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import type { Session } from '@supabase/supabase-js';
import { supabase } from '../lib/supabase.ts';

// undefined while supabase-js reads the stored session, null when signed out.
type SessionState = Session | null | undefined;

const SessionContext = createContext<SessionState>(undefined);

export function SessionProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<SessionState>(undefined);

  useEffect(() => {
    // The first event (INITIAL_SESSION) carries the stored session, if any.
    const { data } = supabase.auth.onAuthStateChange((_event, next) => setSession(next));
    return () => data.subscription.unsubscribe();
  }, []);

  return <SessionContext.Provider value={session}>{children}</SessionContext.Provider>;
}

export function useSession(): SessionState {
  return useContext(SessionContext);
}

export async function signIn(email: string, secret: string): Promise<string | null> {
  const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password: secret });
  return error ? 'Wrong email or password.' : null;
}

// Returns an error message, or null. needsConfirmation is true when the
// project asks new users to confirm their email first (hosted only); the
// confirmation link then opens redirectPath (setup, with the invite).
export async function signUp(
  email: string,
  secret: string,
  redirectPath = '/',
): Promise<{ error: string | null; needsConfirmation: boolean }> {
  const { data, error } = await supabase.auth.signUp({
    email: email.trim(),
    password: secret,
    options: { emailRedirectTo: `${window.location.origin}${redirectPath}` },
  });
  if (error) return { error: error.message, needsConfirmation: false };
  return { error: null, needsConfirmation: data.session === null };
}

export async function signOut(): Promise<void> {
  await supabase.auth.signOut();
}
