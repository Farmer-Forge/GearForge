import { useState } from 'react';
import { useAccount } from '../../auth/account.ts';
import WaitingPeople from '../../components/admin/WaitingPeople.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { loadAdminUsers, setUserAdmin, setUserSuspended, type AdminUser } from '../../lib/admin.ts';
import { formatDay } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';

type Change = { user: AdminUser; kind: 'admin' | 'suspend'; value: boolean };

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

function nameOf(user: AdminUser): string {
  return user.displayName ?? user.email;
}

// What the confirm dialog says for each change.
function describe(change: Change): { title: string; body: string; label: string; isDestructive: boolean } {
  const name = nameOf(change.user);
  if (change.kind === 'admin' && change.value) {
    return {
      title: `Make ${name} an admin?`,
      body: 'An admin sees every user, creates invites, suspends people and changes gear types. Admins never see anyone’s gear, kits or trips. The admin flag is shared with every app on this project built on ForgeDB.',
      label: 'Make admin',
      isDestructive: false,
    };
  }
  if (change.kind === 'admin') {
    return { title: `Remove admin from ${name}?`, body: 'They keep their own gear and lose the admin pages.', label: 'Remove admin', isDestructive: true };
  }
  if (change.value) {
    return {
      title: `Suspend ${name}?`,
      body: 'They will see only “Your access to Gear is paused” until you unsuspend them. Their gear, kits and trips are kept.',
      label: 'Suspend',
      isDestructive: true,
    };
  }
  return { title: `Unsuspend ${name}?`, body: 'They get their Gear access back.', label: 'Unsuspend', isDestructive: false };
}

// Everyone who uses GearForge (spec 2026-11-21, section 5): their flags,
// dates and counts, with Make admin / Remove admin and Suspend / Unsuspend.
// Nobody can change their own flags here, an admin can't be suspended, and a
// suspended person can't be made an admin (decisions file, D25). People who
// opened Gear without an invite are listed above them (spec 2026-12-28).
export default function AdminUsersPage() {
  const { userId } = useAccount();
  const { state, reload } = useLoad(loadAdminUsers);
  const [change, setChange] = useState<Change | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function apply(next: Change) {
    setBusy(true);
    setError(null);
    try {
      if (next.kind === 'admin') await setUserAdmin(next.user.profileId, next.value);
      else await setUserSuspended(next.user.profileId, next.value);
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
      setChange(null);
    }
  }

  const dialog = change ? describe(change) : null;

  return (
    <div className="space-y-4">
      <PageHeader title="Users" back={BACK} />
      <WaitingPeople />
      <p className="text-sm text-gray-500">
        Everyone who uses Gear. You see counts and dates, never anyone’s gear. An admin can’t be suspended: remove
        their admin flag first.
      </p>
      {error && <Alert tone="danger">Couldn't change that: {error}</Alert>}
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The users couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <Table>
          <THead>
            <Th>Person</Th>
            <Th>Joined</Th>
            <Th>Last sign-in</Th>
            <Th numeric>Items</Th>
            <Th numeric>Kits</Th>
            <Th numeric>Trips</Th>
            <Th>Last change</Th>
            <Th />
          </THead>
          <TBody>
            {state.data.map((u) => {
              const isSelf = u.profileId === userId;
              return (
                <Tr key={u.profileId}>
                  <Td>
                    <div className="text-gray-900">
                      {nameOf(u)}
                      {isSelf && <span className="text-gray-500"> (you)</span>}
                    </div>
                    {u.displayName && <div className="text-gray-500">{u.email}</div>}
                    <div className="mt-1 flex flex-wrap gap-2">
                      {u.isAdmin && <Badge tone="accent">admin</Badge>}
                      {u.isSuspended && <Badge tone="warning">suspended</Badge>}
                    </div>
                  </Td>
                  <Td>{formatDay(u.createdAt)}</Td>
                  <Td>{formatDay(u.lastSignInAt)}</Td>
                  <Td numeric>{u.itemCount}</Td>
                  <Td numeric>{u.kitCount}</Td>
                  <Td numeric>{u.tripCount}</Td>
                  <Td>{formatDay(u.lastChangeAt)}</Td>
                  <Td>
                    {!isSelf && (
                      <div className="flex flex-wrap gap-2">
                        {!u.isSuspended && (
                          <Button disabled={busy} onClick={() => setChange({ user: u, kind: 'admin', value: !u.isAdmin })}>
                            {u.isAdmin ? 'Remove admin' : 'Make admin'}
                          </Button>
                        )}
                        {!u.isAdmin && (
                          <Button
                            variant={u.isSuspended ? 'secondary' : 'danger'}
                            disabled={busy}
                            onClick={() => setChange({ user: u, kind: 'suspend', value: !u.isSuspended })}
                          >
                            {u.isSuspended ? 'Unsuspend' : 'Suspend'}
                          </Button>
                        )}
                      </div>
                    )}
                  </Td>
                </Tr>
              );
            })}
          </TBody>
        </Table>
      )}
      <ConfirmDialog
        open={change !== null}
        title={dialog?.title ?? ''}
        confirmLabel={dialog?.label ?? ''}
        isDestructive={dialog?.isDestructive ?? false}
        busy={busy}
        onCancel={() => setChange(null)}
        onConfirm={() => {
          if (change) void apply(change);
        }}
      >
        {dialog?.body}
      </ConfirmDialog>
    </div>
  );
}
