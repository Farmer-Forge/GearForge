import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// The admin area's data (spec 2026-11-21). Every call is a gear.admin_*
// function, which refuses anyone but an app admin on the server. None of them
// returns the name or contents of anyone's items, kits or trips.

export type AdminUser = {
  profileId: string;
  email: string;
  displayName: string | null;
  isAdmin: boolean;
  isSuspended: boolean;
  createdAt: string;
  lastSignInAt: string | null;
  itemCount: number;
  kitCount: number;
  tripCount: number;
  lastChangeAt: string | null;
};

// Someone who has opened Gear signed in but hasn't finished setup (spec
// 2026-12-28, section 3).
export type WaitingPerson = {
  profileId: string;
  email: string;
  displayName: string | null;
  signedUpAt: string;
  firstOpenedAt: string;
  lastSignInAt: string | null;
};

export type AdminReport = {
  gearUserCount: number;
  active7DayCount: number;
  active30DayCount: number;
  suspendedCount: number;
  adminCount: number;
  invitePendingCount: number;
  inviteUsedCount: number;
  itemCount: number;
  kitCount: number;
  tripCount: number;
};

export type InviteStatus = 'pending' | 'used' | 'revoked';

export type Invite = {
  id: number;
  code: string | null;
  note: string | null;
  status: InviteStatus;
  createdAt: string;
  createdByName: string | null;
  usedAt: string | null;
  usedByEmail: string | null;
  revokedAt: string | null;
};

export type AdminType = { key: string; name: string; itemCount: number };

const gear = () => supabase.schema('gear');

// Everyone who uses GearForge (has finished setup), by email.
export async function loadAdminUsers(): Promise<AdminUser[]> {
  const { data, error } = await gear().rpc('admin_users');
  failOn(error);
  return (data ?? []).map((u) => ({
    profileId: u.profile_id,
    email: u.email,
    displayName: (u.display_name as string | null) ?? null,
    isAdmin: u.is_admin,
    isSuspended: u.is_suspended,
    createdAt: u.created_at,
    lastSignInAt: (u.last_sign_in_at as string | null) ?? null,
    itemCount: u.item_count,
    kitCount: u.kit_count,
    tripCount: u.trip_count,
    lastChangeAt: (u.last_change_at as string | null) ?? null,
  }));
}

// Everyone stopped at the invite, the newest first. Admins aren't in it.
// Anyone can sign up and give themselves a blank name, so a blank one counts
// as none: the page then shows the email.
export async function loadWaitingPeople(): Promise<WaitingPerson[]> {
  const { data, error } = await gear().rpc('admin_waiting_people');
  failOn(error);
  return (data ?? []).map((p) => ({
    profileId: p.profile_id,
    email: p.email,
    displayName: (p.display_name as string | null)?.trim() || null,
    signedUpAt: p.signed_up_at,
    firstOpenedAt: p.first_opened_at,
    lastSignInAt: (p.last_sign_in_at as string | null) ?? null,
  }));
}

// A person's last activity: their last sign-in or their last change to an
// item or list, whichever is newer (spec section 6). null if neither.
export function lastActivity(user: AdminUser): string | null {
  const times = [user.lastSignInAt, user.lastChangeAt].filter((t): t is string => t !== null);
  if (times.length === 0) return null;
  return times.reduce((a, b) => (new Date(a) >= new Date(b) ? a : b));
}

// Most recently active first; never-active people last.
export function byLastActivity(users: AdminUser[]): AdminUser[] {
  const time = (u: AdminUser) => {
    const t = lastActivity(u);
    return t === null ? -Infinity : new Date(t).getTime();
  };
  return [...users].sort((a, b) => time(b) - time(a) || a.email.localeCompare(b.email));
}

export async function loadAdminReport(): Promise<AdminReport> {
  const { data, error } = await gear().rpc('admin_report');
  failOn(error);
  const r = data?.[0];
  if (!r) throw new Error('The report returned no row.');
  return {
    gearUserCount: r.gear_user_count,
    active7DayCount: r.active_7_day_count,
    active30DayCount: r.active_30_day_count,
    suspendedCount: r.suspended_count,
    adminCount: r.admin_count,
    invitePendingCount: r.invite_pending_count,
    inviteUsedCount: r.invite_used_count,
    itemCount: r.item_count,
    kitCount: r.kit_count,
    tripCount: r.trip_count,
  };
}

export async function setUserAdmin(profileId: string, isAdmin: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_set_admin', { p_profile_id: profileId, p_is_admin: isAdmin });
  failOn(error);
}

export async function setUserSuspended(profileId: string, isSuspended: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_set_suspended', { p_profile_id: profileId, p_is_suspended: isSuspended });
  failOn(error);
}

// Every invite, newest first. The code is there only while it is pending.
export async function loadInvites(): Promise<Invite[]> {
  const { data, error } = await gear().rpc('admin_list_invites');
  failOn(error);
  return (data ?? []).map((i) => ({
    id: i.invite_id,
    code: (i.code as string | null) ?? null,
    note: (i.note as string | null) ?? null,
    status: i.status === 'used' || i.status === 'revoked' ? i.status : 'pending',
    createdAt: i.created_at,
    createdByName: (i.created_by_name as string | null) ?? null,
    usedAt: (i.used_at as string | null) ?? null,
    usedByEmail: (i.used_by_email as string | null) ?? null,
    revokedAt: (i.revoked_at as string | null) ?? null,
  }));
}

// Returns the new invite's code.
export async function createInvite(note: string): Promise<string> {
  const { data, error } = await gear().rpc('admin_create_invite', { p_note: note.trim() });
  failOn(error);
  return data!;
}

export async function revokeInvite(id: number): Promise<void> {
  const { error } = await gear().rpc('admin_revoke_invite', { p_invite_id: id });
  failOn(error);
}

// The link an admin sends: sign-up keeps the code through to setup.
export function inviteLink(code: string): string {
  return `${window.location.origin}/sign-up?invite=${encodeURIComponent(code)}`;
}

export async function loadAdminTypes(): Promise<AdminType[]> {
  const { data, error } = await gear().rpc('admin_list_types');
  failOn(error);
  return (data ?? []).map((t) => ({ key: t.key, name: t.name, itemCount: t.item_count }));
}

// Returns the new type's key.
export async function addType(name: string): Promise<string> {
  const { data, error } = await gear().rpc('admin_add_type', { p_name: name.trim() });
  failOn(error);
  return data!;
}

export async function renameType(key: string, name: string): Promise<void> {
  const { error } = await gear().rpc('admin_rename_type', { p_key: key, p_name: name.trim() });
  failOn(error);
}
