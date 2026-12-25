import { Fragment, useCallback, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import AddItemPanel from '../../components/lists/AddItemPanel.tsx';
import AddKitPanel from '../../components/lists/AddKitPanel.tsx';
import EntryBadges from '../../components/lists/EntryBadges.tsx';
import EntryEditor from '../../components/lists/EntryEditor.tsx';
import TripDatesForm from '../../components/lists/TripDatesForm.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import GroupHeader from '../../components/ui/GroupHeader.tsx';
import ListRow from '../../components/ui/ListRow.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightSummary from '../../components/ui/WeightSummary.tsx';
import { formatDateRange } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { loadItems, setItemNeeded } from '../../lib/items.ts';
import {
  addEntry,
  addKit,
  deleteList,
  groupRows,
  loadKitNames,
  loadList,
  loadListRefs,
  removeEntry,
  removeKit,
  setListArchived,
  updateEntry,
} from '../../lib/lists.ts';
import { loadTripDates, saveTripDates, setTicked, tickRows } from '../../lib/trips.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

const BACK = (
  <ButtonLink to="/trips" variant="ghost">
    ← Back to trips
  </ButtonLink>
);

// A trip: its kits (linked) and trip-only items, ticked off one at a time or a
// kit's heading at once (gear still needed has Got it instead of a tick), with
// the weight panel beside the list (above it on a phone).
export default function TripDetailPage() {
  const { tripId } = useParams();
  const id = Number(tripId);
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const load = useCallback(async () => {
    if (!Number.isInteger(id)) return null;
    const [detail, items, kits, dates, kitNames] = await Promise.all([
      loadList(id, 'trip'),
      loadItems(),
      loadListRefs('kit'),
      loadTripDates([id]),
      loadKitNames(),
    ]);
    return detail ? { detail, items, kits, dates: dates.get(id) ?? { start: null, end: null }, kitNames } : null;
  }, [id]);
  const { state, reload } = useLoad(load);
  const [panel, setPanel] = useState<'item' | 'kit' | 'dates' | null>(null);
  const [editing, setEditing] = useState<number | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [confirming, setConfirming] = useState(false);

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">This trip couldn't be loaded: {state.error}</Alert>;
  if (!state.data) {
    return (
      <div className="space-y-4">
        <PageHeader title="Trip not found" back={BACK} />
        <EmptyState title="There's no such trip in your lists." description="Go back to your trips and pick one from there." />
      </div>
    );
  }

  const { detail, items, kits, dates, kitNames } = state.data;
  const ownIds = new Set(detail.rows.filter((r) => r.viaId === detail.id).map((r) => r.itemId));
  // Gear shared with the person, not their own: only its own people can say Got it.
  const theirs = new Set(items.filter((i) => !i.isMember).map((i) => i.id));
  const childIds = new Set(detail.childKits.map((k) => k.id));
  const addableItems = items.filter((i) => i.isActive && !ownIds.has(i.id));
  // "+ Kit" offers only kits: a trip never sits inside another list.
  const addableKits = kits.filter((k) => k.isActive && !childIds.has(k.id));
  const groups = groupRows(detail, 'Trip only', false);
  // Only gear the person has can be packed.
  const ownedRows = groups.flatMap((g) => g.rows).filter((r) => !r.isNeeded);
  const packed = { ticked: ownedRows.filter((r) => r.checkedAt !== null).length, total: ownedRows.length };

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader
        title={detail.name}
        back={BACK}
        actions={
          <>
            <Button variant="secondary" onClick={() => setPanel(panel === 'kit' ? null : 'kit')}>
              + Kit
            </Button>
            <Button variant="primary" onClick={() => setPanel(panel === 'item' ? null : 'item')}>
              + Item
            </Button>
          </>
        }
      />
      <div className="flex flex-wrap items-center gap-2">
        <span className="text-sm text-gray-500">{formatDateRange(dates.start, dates.end)}</span>
        <Button variant="ghost" onClick={() => setPanel(panel === 'dates' ? null : 'dates')}>
          {dates.start || dates.end ? 'Edit dates' : 'Set dates'}
        </Button>
      </div>
      {!detail.isActive && <Alert tone="info">This trip is archived: it is hidden from your trips list.</Alert>}
      {error && <Alert tone="danger">{error}</Alert>}
      {panel === 'dates' && (
        <Card>
          <TripDatesForm
            initial={dates}
            submitLabel="Save dates"
            busy={busy}
            onCancel={() => setPanel(null)}
            onSave={(next) =>
              void run(async () => {
                await saveTripDates(detail.id, next, dates);
                setPanel(null);
              })
            }
          />
        </Card>
      )}
      <div className="space-y-4 lg:flex lg:items-start lg:gap-6 lg:space-y-0">
        <div className="lg:order-last lg:w-80 lg:shrink-0">
          <WeightSummary weight={detail.weight} unit={weightUnit} packed={packed} />
        </div>
        <div className="min-w-0 flex-1 space-y-4">
          {panel === 'item' && (
            <AddItemPanel
              items={addableItems}
              kitNames={kitNames}
              busy={busy}
              help="If the item is also in one of this trip's kits, this entry replaces the kit's on this trip only."
              onCancel={() => setPanel(null)}
              onAdd={(itemId, quantity, isWorn) =>
                void run(async () => {
                  await addEntry(detail.id, itemId, quantity, isWorn);
                  setPanel(null);
                })
              }
            />
          )}
          {panel === 'kit' && (
            <AddKitPanel
              kits={addableKits}
              busy={busy}
              onCancel={() => setPanel(null)}
              onAdd={(kitId) =>
                void run(async () => {
                  await addKit(detail.id, kitId);
                  setPanel(null);
                })
              }
            />
          )}
          {groups.length === 0 ? (
            <EmptyState title="Nothing on this trip yet." description="Add a kit, or a trip-only item, with the buttons above." />
          ) : (
            <Card flush>
              {groups.map((group) => {
                const owned = group.rows.filter((r) => !r.isNeeded);
                const unticked = owned.filter((r) => r.checkedAt === null).map((r) => r.itemId);
                const ticked = owned.length - unticked.length;
                return (
                  <Fragment key={group.viaId}>
                    <GroupHeader
                      title={
                        group.isOwn ? (
                          group.title
                        ) : (
                          <span className="inline-flex flex-wrap items-center gap-2">
                            <Link to={`/kits/${group.viaId}`} className="text-accent-700 hover:text-gray-900 hover:underline">
                              {group.title}
                            </Link>
                            {detail.childKits.some((k) => k.id === group.viaId && !k.isActive) && <Badge tone="neutral">archived</Badge>}
                          </span>
                        )
                      }
                      count={`${ticked}/${owned.length}`}
                      actions={
                        <>
                          {owned.length > 0 && (
                            <Button variant="ghost" disabled={busy || unticked.length === 0} onClick={() => void run(() => tickRows(detail.id, unticked))}>
                              Tick all
                            </Button>
                          )}
                          {group.isDirectKit && (
                            <Button variant="ghost" disabled={busy} onClick={() => void run(() => removeKit(detail.id, group.viaId))}>
                              Remove
                            </Button>
                          )}
                        </>
                      }
                    />
                    {group.rows.length === 0 && <p className="px-4 py-2 text-sm text-gray-500">No gear in this kit yet.</p>}
                    <div className="divide-y divide-dashed divide-gray-300">
                      {group.rows.map((row) => (
                        <Fragment key={row.itemId}>
                          <ListRow
                            checkbox={
                              row.isNeeded ? (
                                !theirs.has(row.itemId) && (
                                  <Button
                                    variant="ghost"
                                    aria-label={`Got it: ${row.itemName}`}
                                    disabled={busy}
                                    onClick={() => void run(() => setItemNeeded(row.itemId, false))}
                                  >
                                    Got it
                                  </Button>
                                )
                              ) : (
                                <Checkbox
                                  label=""
                                  aria-label={`Ticked: ${row.itemName}`}
                                  checked={row.checkedAt !== null}
                                  disabled={busy}
                                  onChange={(e) => void run(() => setTicked(detail.id, row.itemId, e.target.checked))}
                                />
                              )
                            }
                            name={row.itemName}
                            quantity={row.quantity}
                            weight={formatMaybeTypical(row.lineWeightG, weightUnit, row.isTypicalWeight)}
                            badges={<EntryBadges row={row} />}
                            action={
                              group.isOwn && (
                                <Button variant="ghost" onClick={() => setEditing(editing === row.itemId ? null : row.itemId)}>
                                  Edit
                                </Button>
                              )
                            }
                          />
                          {group.isOwn && editing === row.itemId && (
                            <EntryEditor
                              initialQuantity={row.quantity}
                              initialWorn={row.isWorn}
                              busy={busy}
                              onCancel={() => setEditing(null)}
                              onSave={(quantity, isWorn) =>
                                void run(async () => {
                                  await updateEntry(detail.id, row, quantity, isWorn);
                                  setEditing(null);
                                })
                              }
                              onRemove={() =>
                                void run(async () => {
                                  await removeEntry(detail.id, row.itemId);
                                  setEditing(null);
                                })
                              }
                            />
                          )}
                        </Fragment>
                      ))}
                    </div>
                  </Fragment>
                );
              })}
            </Card>
          )}
        </div>
      </div>
      <Card>
        <div className="space-y-3">
          <p className="text-sm text-gray-500">
            {detail.isActive
              ? 'Archiving hides the trip from your trips list. Its kits, gear and ticks are kept.'
              : 'Unarchive the trip to show it in your trips list again.'}
          </p>
          <div className="flex flex-wrap gap-2">
            <Button variant="secondary" disabled={busy} onClick={() => void run(() => setListArchived(detail.id, detail.isActive))}>
              {detail.isActive ? 'Archive trip' : 'Unarchive trip'}
            </Button>
            <Button variant="danger" disabled={busy} onClick={() => setConfirming(true)}>
              Delete trip
            </Button>
          </div>
        </div>
      </Card>
      <ConfirmDialog
        open={confirming}
        title={`Delete ${detail.name}?`}
        confirmLabel="Delete trip"
        busy={busy}
        onCancel={() => setConfirming(false)}
        onConfirm={() => {
          setBusy(true);
          deleteList(detail.id).then(
            () => navigate('/trips', { replace: true }),
            (err: unknown) => {
              setConfirming(false);
              setBusy(false);
              setError(errorMessage(err));
            },
          );
        }}
      >
        Its ticks and trip-only entries go with it. Its kits and gear are kept. This can’t be undone.
      </ConfirmDialog>
    </div>
  );
}
