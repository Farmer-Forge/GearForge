import { useCallback } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Figures from '../../components/ui/Figures.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { byLastActivity, loadAdminReport, loadAdminUsers } from '../../lib/admin.ts';
import { formatDay } from '../../lib/dates.ts';
import { useLoad } from '../../lib/useLoad.ts';

// The admin report (spec 2026-11-21, section 6): totals at the top, then one
// row per GearForge user, most recently active first. Counts and dates only.
// (Which other apps people use is left out of v1.1: decisions file, D2.)
export default function AdminPage() {
  const load = useCallback(async () => {
    const [report, users] = await Promise.all([loadAdminReport(), loadAdminUsers()]);
    return { report, people: byLastActivity(users) };
  }, []);
  const { state } = useLoad(load);

  return (
    <div className="space-y-4">
      <PageHeader title="Admin" />
      <div className="flex flex-wrap gap-2">
        <ButtonLink to="/admin/users">Users</ButtonLink>
        <ButtonLink to="/admin/invites">Invites</ButtonLink>
        <ButtonLink to="/admin/types">Gear types</ButtonLink>
        <ButtonLink to="/admin/library">Library items</ButtonLink>
        <ButtonLink to="/admin/kits">Ready-made kits</ButtonLink>
      </div>
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The report couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <>
          <Card>
            <div className="space-y-2">
              <Figures
                figures={[
                  { label: 'People', value: state.data.report.gearUserCount },
                  { label: 'Active in 7 days', value: state.data.report.active7DayCount },
                  { label: 'Active in 30 days', value: state.data.report.active30DayCount },
                  { label: 'Suspended', value: state.data.report.suspendedCount },
                  { label: 'Admins', value: state.data.report.adminCount },
                ]}
              />
              <Figures
                figures={[
                  { label: 'Invites pending', value: state.data.report.invitePendingCount },
                  { label: 'Invites used', value: state.data.report.inviteUsedCount },
                  { label: 'Items', value: state.data.report.itemCount },
                  { label: 'Kits', value: state.data.report.kitCount },
                  { label: 'Trips', value: state.data.report.tripCount },
                ]}
              />
              <p className="text-sm text-gray-500">Active means signed in. Gear keeps no page-view logs.</p>
            </div>
          </Card>
          <h2 className="font-display text-xl text-gray-900">People, by last activity</h2>
          {state.data.people.length === 0 ? (
            <EmptyState title="Nobody uses Gear yet." description="Create an invite and send someone the link." />
          ) : (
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
                {state.data.people.map((u) => (
                  <Tr key={u.profileId}>
                    <Td>
                      <div className="text-gray-900">{u.displayName ?? u.email}</div>
                      {u.displayName && <div className="text-gray-500">{u.email}</div>}
                    </Td>
                    <Td>{formatDay(u.createdAt)}</Td>
                    <Td>{formatDay(u.lastSignInAt)}</Td>
                    <Td numeric>{u.itemCount}</Td>
                    <Td numeric>{u.kitCount}</Td>
                    <Td numeric>{u.tripCount}</Td>
                    <Td>{formatDay(u.lastChangeAt)}</Td>
                    <Td>
                      <div className="flex flex-wrap gap-2">
                        {u.isAdmin && <Badge tone="accent">admin</Badge>}
                        {u.isSuspended && <Badge tone="warning">suspended</Badge>}
                      </div>
                    </Td>
                  </Tr>
                ))}
              </TBody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}
