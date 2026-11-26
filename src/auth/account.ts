import { createContext, useContext } from 'react';
import { failOn } from '../lib/errors.ts';
import { supabase } from '../lib/supabase.ts';

export type WeightUnit = 'metric' | 'imperial';

// What every signed-in page knows about the person. isSetUp is false until
// first-time setup has created their gear.profile_setting row. isAdmin is
// ForgeDB's admin flag, asked through forge.is_current_user_admin() (nobody
// can read the flag itself). isSuspended is true while an admin has paused
// their GearForge access.
export type Account = {
  userId: string;
  email: string;
  displayName: string | null;
  weightUnit: WeightUnit;
  isSetUp: boolean;
  isAdmin: boolean;
  isSuspended: boolean;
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
  const [profile, setting, admin] = await Promise.all([
    supabase.from('profile').select('display_name').eq('id', userId).maybeSingle(),
    supabase.schema('gear').from('profile_setting').select('weight_unit, is_suspended').eq('profile_id', userId).maybeSingle(),
    supabase.schema('forge').rpc('is_current_user_admin'),
  ]);
  if (profile.error) throw new Error(profile.error.message);
  if (setting.error) throw new Error(setting.error.message);
  if (admin.error) throw new Error(admin.error.message);
  return {
    userId,
    email,
    displayName: profile.data?.display_name ?? null,
    weightUnit: asWeightUnit(setting.data?.weight_unit),
    isSetUp: setting.data !== null,
    isAdmin: admin.data === true,
    isSuspended: setting.data?.is_suspended === true,
  };
}

// The display name and the weight unit, once set up (the profile page).
export async function saveAccount(account: Account, displayName: string, weightUnit: WeightUnit): Promise<void> {
  const name = displayName.trim() === '' ? null : displayName.trim();
  const profile = await supabase.from('profile').update({ display_name: name }).eq('id', account.userId);
  if (profile.error) throw new Error(profile.error.message);
  const updated = await supabase
    .schema('gear')
    .from('profile_setting')
    .update({ weight_unit: weightUnit })
    .eq('profile_id', account.userId);
  if (updated.error) throw new Error(updated.error.message);
}

// First-time setup. gear.redeem_invite() checks the invite code (an admin
// may have none), uses it up and creates the settings row, all in one
// transaction; a refused invite is a DbError with code 42501, and then
// nothing has changed. After that it saves the name and unit as the profile
// page does.
export async function setUpAccount(
  account: Account,
  inviteCode: string | null,
  displayName: string,
  weightUnit: WeightUnit,
): Promise<void> {
  const redeemed = await supabase.schema('gear').rpc('redeem_invite', { p_code: inviteCode ?? '' });
  failOn(redeemed.error);
  await saveAccount(account, displayName, weightUnit);
}
