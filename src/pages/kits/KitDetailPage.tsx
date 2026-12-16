import { Fragment, useCallback, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import AddItemPanel from '../../components/lists/AddItemPanel.tsx';
import AddKitPanel from '../../components/lists/AddKitPanel.tsx';
import EntryBadges from '../../components/lists/EntryBadges.tsx';
import EntryEditor from '../../components/lists/EntryEditor.tsx';
import RenameKitForm from '../../components/lists/RenameKitForm.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import GroupHeader from '../../components/ui/GroupHeader.tsx';
import ListRow from '../../components/ui/ListRow.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightSummary from '../../components/ui/WeightSummary.tsx';
import { errorCode, errorMessage } from '../../lib/errors.ts';
import { loadItems } from '../../lib/items.ts';
import {
  addEntry,
  addKit,
  countKitUses,
  deleteList,
  groupRows,
  loadKitNames,
  loadList,
  loadListRefs,
  removeEntry,
  removeKit,
  renameList,
  setListArchived,
  updateEntry,
} from '../../lib/lists.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

const BACK = (
  <ButtonLink to="/kits" variant="ghost">
    ← Back to kits
  </ButtonLink>
);

// A kit: the same layout as a trip (the weight panel beside the list), without
// ticking. Its own entries can be edited here; a nested kit's entries are
// edited on that kit's page.
export default function KitDetailPage() {
  const { kitId } = useParams();
  const id = Number(kitId);
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const load = useCallback(async () => {
    if (!Number.isInteger(id)) return null;
    const [detail, items, kits, kitNames] = await Promise.all([
      loadList(id, 'kit'),
      loadItems(),
      loadListRefs('kit'),
      loadKitNames(),
    ]);
    return detail ? { detail, items, kits, kitNames } : null;
  }, [id]);
  const { state, reload } = useLoad(load);
  const [panel, setPanel] = useState<'item' | 'kit' | 'name' | null>(null);
  const [editing, setEditing] = useState<number | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [confirming, setConfirming] = useState<number | null>(null);

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">This kit couldn't be loaded: {state.error}</Alert>;
  if (!state.data) {
    return (
      <div className="space-y-4">
        <PageHeader title="Kit not found" back={BACK} />
        <EmptyState title="There's no such kit in your lists." description="Go back to your kits and pick one from there." />
      </div>
    );
  }

  const { detail, items, kits, kitNames } = state.data;
  const ownIds = new Set(detail.rows.filter((r) => r.viaId === detail.id).map((r) => r.itemId));
  const childIds = new Set(detail.childKits.map((k) => k.id));
  const addableItems = items.filter((i) => i.isActive && !ownIds.has(i.id));
  const addableKits = kits.filter((k) => k.isActive && k.id !== detail.id && !childIds.has(k.id));
  const groups = groupRows(detail, detail.name, true);

  async function run(action: () => Promise<void>, kitError?: string) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(kitError && errorCode(err) === '23514' ? kitError : errorMessage(err));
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
            <Button variant="ghost" onClick={() => setPanel(panel === 'name' ? null : 'name')}>
              Rename
            </Button>
            <Button variant="secondary" onClick={() => setPanel(panel === 'kit' ? null : 'kit')}>
              + Kit
            </Button>
            <Button variant="primary" onClick={() => setPanel(panel === 'item' ? null : 'item')}>
              + Item
            </Button>
          </>
        }
      />
      {!detail.isActive && <Alert tone="info">This kit is archived: it is hidden, and drops out of every trip that uses it.</Alert>}
      {error && <Alert tone="danger">{error}</Alert>}
      <div className="space-y-4 lg:flex lg:items-start lg:gap-6 lg:space-y-0">
        <div className="lg:order-last lg:w-80 lg:shrink-0">
          <WeightSummary weight={detail.weight} unit={weightUnit} />
        </div>
        <div className="min-w-0 flex-1 space-y-4">
          {panel === 'name' && (
            <RenameKitForm
              initialName={detail.name}
              busy={busy}
              onCancel={() => setPanel(null)}
              onSave={(name) =>
                void run(async () => {
                  await renameList(detail.id, name);
                  setPanel(null);
                })
              }
            />
          )}
          {panel === 'item' && (
            <AddItemPanel
              items={addableItems}
              kitNames={kitNames}
              busy={busy}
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
              onAdd={(kitIdToAdd) =>
                void run(async () => {
                  await addKit(detail.id, kitIdToAdd);
                  setPanel(null);
                }, 'That kit already holds this one, so it can’t also go inside it.')
              }
            />
          )}
          {groups.length === 0 ? (
            <EmptyState title="This kit is empty." description="Add an item or another kit with the buttons above." />
          ) : (
            <Card flush>
              {groups.map((group) => (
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
                    actions={
                      group.isDirectKit && (
                        <Button variant="ghost" disabled={busy} onClick={() => void run(() => removeKit(detail.id, group.viaId))}>
                          Remove
                        </Button>
                      )
                    }
                  />
                  {group.rows.length === 0 && <p className="px-4 py-2 text-sm text-gray-500">No gear in this kit yet.</p>}
                  <div className="divide-y divide-dashed divide-gray-300">
                    {group.rows.map((row) => (
                      <Fragment key={row.itemId}>
                        <ListRow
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
              ))}
            </Card>
          )}
        </div>
      </div>
      <Card>
        <div className="space-y-3">
          <p className="text-sm text-gray-500">
            {detail.isActive
              ? 'Archiving keeps the kit but hides it, and it drops out of every trip, past trips included.'
              : 'Unarchive the kit to bring it back on every trip that uses it.'}
          </p>
          <div className="flex flex-wrap gap-2">
            <Button variant="secondary" disabled={busy} onClick={() => void run(() => setListArchived(detail.id, detail.isActive))}>
              {detail.isActive ? 'Archive kit' : 'Unarchive kit'}
            </Button>
            <Button
              variant="danger"
              disabled={busy}
              onClick={() => void countKitUses(detail.id).then(setConfirming, (err: unknown) => setError(errorMessage(err)))}
            >
              Delete kit
            </Button>
          </div>
        </div>
      </Card>
      <ConfirmDialog
        open={confirming !== null}
        title={`Delete ${detail.name}?`}
        confirmLabel="Delete kit"
        busy={busy}
        onCancel={() => setConfirming(null)}
        onConfirm={() => {
          setBusy(true);
          deleteList(detail.id).then(
            () => navigate('/kits', { replace: true }),
            (err: unknown) => {
              setConfirming(null);
              setBusy(false);
              setError(errorMessage(err));
            },
          );
        }}
      >
        {confirming === 0
          ? 'No trip or kit uses it.'
          : `It is used by ${confirming} ${confirming === 1 ? 'trip or kit' : 'trips and kits'}, and will be removed from ${
              confirming === 1 ? 'it' : 'them'
            }.`}{' '}
        Its gear is kept. This can’t be undone.
      </ConfirmDialog>
    </div>
  );
}
