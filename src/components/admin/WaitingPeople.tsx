import { loadWaitingPeople } from '../../lib/admin.ts';
import { formatDay } from '../../lib/dates.ts';
import { useLoad } from '../../lib/useLoad.ts';
import Alert from '../ui/Alert.tsx';
import ButtonLink from '../ui/ButtonLink.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../ui/Table.tsx';

// People who signed in to Gear without finishing setup, so an admin can send
// them an invite (spec 2026-12-28, section 3). It loads by itself: if it
// fails, the user list below still works, and the other way round. It shows
// nothing while it loads and when nobody is waiting.
export default function WaitingPeople() {
  const { state } = useLoad(loadWaitingPeople);
  if (state.status === 'loading') return null;
  if (state.status === 'error') {
    return <Alert tone="danger">The people waiting for an invite couldn't be loaded: {state.error}</Alert>;
  }
  if (state.data.length === 0) return null;
  return (
    <section aria-labelledby="waiting-heading" className="space-y-4">
      <h2 id="waiting-heading" className="font-display text-2xl text-gray-900">
        Waiting for an invite
      </h2>
      <p className="text-sm text-gray-500">
        They signed up but haven't used an invite. Create one on the Invites page and send them the link.
      </p>
      <Table>
        <THead>
          <Th>Person</Th>
          <Th>Signed up</Th>
          <Th>First opened Gear</Th>
          <Th>Last sign-in</Th>
        </THead>
        <TBody>
          {state.data.map((p) => (
            <Tr key={p.profileId}>
              <Td>
                <div className="text-gray-900">{p.displayName ?? p.email}</div>
                {p.displayName && <div className="text-gray-500">{p.email}</div>}
              </Td>
              <Td>{formatDay(p.signedUpAt)}</Td>
              <Td>{formatDay(p.firstOpenedAt)}</Td>
              <Td>{formatDay(p.lastSignInAt)}</Td>
            </Tr>
          ))}
        </TBody>
      </Table>
      <ButtonLink to="/admin/invites">Go to Invites</ButtonLink>
    </section>
  );
}
