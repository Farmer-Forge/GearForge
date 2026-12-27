import { supabase } from './supabase.ts';

// Deletes the signed-in person's Forge Outdoors account, for every app
// (spec 2026-12-26, section 5). The delete-account Edge Function, which
// Campsites uses too, removes their photo files and then the user; the
// database takes everything else with it.

// True once Supabase no longer knows the person this session belongs to.
async function isGone(): Promise<boolean> {
  const { error } = await supabase.auth.getUser();
  return error?.code === 'user_not_found';
}

// False when the account is still there. A failed answer isn't proof of that:
// the connection can drop after the account went, or another tab may have
// deleted it. So a failure is checked before it is believed.
export async function deleteAccount(): Promise<boolean> {
  const { error } = await supabase.functions.invoke('delete-account');
  return !error || (await isGone());
}
