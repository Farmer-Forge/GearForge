import { createContext, useContext } from 'react';
import { supabase } from '../lib/supabase.ts';

export type WeightUnit = 'metric' | 'imperial';

// What every signed-in page knows about the person. isSetUp is false until
// first-time setup has created their gear.profile_setting row.
export type Account = {
  userId: string;
  email: string;
  displayName: string | null;
  weightUnit: WeightUnit;
  isSetUp: boolean;
};

export type AccountContextValue = Account & { refresh: () => Promise<void> };

export const AccountContext = createContext<AccountContextValue | null>(null);

export function useAccount(): AccountContextValue {
  const value = useContext(AccountContext);
  if (!value) throw new Error('useAccount() is only available inside RequireAuth');
  return value;
}

function asWeightUnit(value: string | null | undefined): WeightUnit {
  return value === 'metric' ? 'metric' : 'imperial';
}

// Runs forge.ensure_profile() first, on every load: it creates the person's
// household the first time and repairs a missing default (ForgeDB README).
export async function loadAccount(userId: string, email: string): Promise<Account> {
  const ensured = await supabase.schema('forge').rpc('ensure_profile');
  if (ensured.error) throw new Error(ensured.error.message);
  const [profile, setting] = await Promise.all([
    supabase.from('profile').select('display_name').eq('id', userId).maybeSingle(),
    supabase.schema('gear').from('profile_setting').select('weight_unit').eq('profile_id', userId).maybeSingle(),
  ]);
  if (profile.error) throw new Error(profile.error.message);
  if (setting.error) throw new Error(setting.error.message);
  return {
    userId,
    email,
    displayName: profile.data?.display_name ?? null,
    weightUnit: asWeightUnit(setting.data?.weight_unit),
    isSetUp: setting.data !== null,
  };
}

// Saves the display name and the weight unit. First-time setup inserts the
// settings row; after that it is updated. (No API upsert: profile_id has no
// update grant, and an upsert updates every column it sends.)
export async function saveAccount(account: Account, displayName: string, weightUnit: WeightUnit): Promise<void> {
  const name = displayName.trim() === '' ? null : displayName.trim();
  const profile = await supabase.from('profile').update({ display_name: name }).eq('id', account.userId);
  if (profile.error) throw new Error(profile.error.message);

  const settings = supabase.schema('gear').from('profile_setting');
  if (!account.isSetUp) {
    const inserted = await settings.insert({ profile_id: account.userId, weight_unit: weightUnit });
    if (!inserted.error) return;
    if (inserted.error.code !== '23505') throw new Error(inserted.error.message);
    // The row appeared meanwhile (another tab): fall through to an update.
  }
  const updated = await settings.update({ weight_unit: weightUnit }).eq('profile_id', account.userId);
  if (updated.error) throw new Error(updated.error.message);
}
