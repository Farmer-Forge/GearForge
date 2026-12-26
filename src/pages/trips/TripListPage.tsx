import { useCallback, useState } from 'react';
import { Link } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import MenuTitle from '../../components/ui/MenuTitle.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { formatDateRange } from '../../lib/dates.ts';
import { loadLists } from '../../lib/lists.ts';
import { loadTripDates } from '../../lib/trips.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

export default function TripListPage() {
  const { weightUnit } = useAccount();
  const load = useCallback(async () => {
    const trips = await loadLists('trip');
    const dates = await loadTripDates(trips.map((t) => t.id));
    // Newest first by start date; trips without dates last, by name.
    return trips
      .map((t) => ({ ...t, dates: dates.get(t.id) ?? { start: null, end: null } }))
      .sort((a, b) => (b.dates.start ?? '').localeCompare(a.dates.start ?? '') || a.name.localeCompare(b.name));
  }, []);
  const { state } = useLoad(load);
  const [showArchived, setShowArchived] = useState(false);

  const newTrip = (
    <ButtonLink to="/trips/new" variant="primary">
      New trip
    </ButtonLink>
  );
  const trips = state.status === 'ready' ? state.data.filter((t) => showArchived || t.isActive) : [];

  return (
    <div className="space-y-4">
      <MenuTitle>Trips</MenuTitle>
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">Your trips couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && state.data.length === 0 && (
        <EmptyState title="No trips yet." description="Plan a trip, then add your kits and anything else you're bringing." action={newTrip} />
      )}
      {state.status === 'ready' && state.data.length > 0 && (
        <>
          <div className="flex flex-wrap items-center gap-2">
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setShowArchived(e.target.checked)} />
            <div className="ml-auto">{newTrip}</div>
          </div>
          <Table>
            <THead>
              <Th>Name</Th>
              <Th>Dates</Th>
              <Th numeric>Items</Th>
              <Th numeric>Base</Th>
            </THead>
            <TBody>
              {trips.map((trip) => (
                <Tr key={trip.id}>
                  <Td>
                    <div className="flex flex-wrap items-center gap-2">
                      <Link to={`/trips/${trip.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {trip.name}
                      </Link>
                      {!trip.isActive && <Badge tone="neutral">archived</Badge>}
                    </div>
                  </Td>
                  <Td>{formatDateRange(trip.dates.start, trip.dates.end)}</Td>
                  <Td numeric>{trip.weight?.itemCount ?? 0}</Td>
                  <Td numeric>{formatMaybeTypical(trip.weight?.baseG ?? 0, weightUnit, (trip.weight?.typicalCount ?? 0) > 0)}</Td>
                </Tr>
              ))}
            </TBody>
          </Table>
        </>
      )}
    </div>
  );
}
