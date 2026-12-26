import { useCallback, useState } from 'react';
import { Link } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import Card from '../../components/ui/Card.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import MenuTitle from '../../components/ui/MenuTitle.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { errorCode, errorMessage } from '../../lib/errors.ts';
import { loadItems, type GearItem } from '../../lib/items.ts';
import {
  addLocation,
  deleteLocation,
  locationAndInside,
  locationOptions,
  loadLocations,
  saveLocation,
  type Location,
  type Locations,
} from '../../lib/locations.ts';
import { addPlaces, allPicks, hasPlace, type PlacePick } from '../../lib/starterPlaces.ts';
import { useLoad } from '../../lib/useLoad.ts';
import StarterPlaces from './StarterPlaces.tsx';

// The Locations page (spec 2026-11-28, section 5): every location, nested,
// each with the gear directly in it; add, rename, move and delete. Gear is
// given a location on its own page. Common places to tick (spec 2026-12-25,
// starter choices) show while there are none, and wait behind a button after.
type Editing = { id: number; mode: 'rename' | 'move' } | null;

function plainError(err: unknown): string {
  return errorCode(err) === '23514' ? 'A location can’t go inside itself or a location inside it.' : errorMessage(err);
}

function itemsLabel(n: number): string {
  return n === 1 ? '1 item' : `${n} items`;
}

export default function LocationsPage() {
  const load = useCallback(async () => {
    const [locations, items] = await Promise.all([loadLocations(), loadItems()]);
    return { locations, items };
  }, []);
  const { state, reload } = useLoad(load);
  const [name, setName] = useState('');
  const [parentId, setParentId] = useState('');
  const [editing, setEditing] = useState<Editing>(null);
  const [draft, setDraft] = useState('');
  const [deleting, setDeleting] = useState<Location | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [choosing, setChoosing] = useState(false);

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(plainError(err));
    } finally {
      setBusy(false);
    }
  }

  // A place that failed leaves the ones before it saved, so the list is read
  // again either way, and the panel stays open with the rest still ticked.
  async function addCommon(current: Locations, picks: PlacePick[]) {
    setBusy(true);
    setChoosing(true);
    setError(null);
    try {
      await addPlaces(current, picks);
      setChoosing(false);
    } catch (err) {
      setError(plainError(err));
    }
    await reload();
    setBusy(false);
  }

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">Your locations couldn't be loaded: {state.error}</Alert>;
  const { locations, items } = state.data;
  const active = new Map(items.filter((i) => i.isActive).map((i) => [i.id, i]));
  const options = locationOptions(locations);
  // A chosen parent that is gone (deleted since) reads as the top level.
  const parentValue = locations.byId.has(Number(parentId)) ? parentId : '';

  return (
    <div className="space-y-4">
      <MenuTitle>Locations</MenuTitle>
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void run(async () => {
                await addLocation(name, parentValue === '' ? null : Number(parentValue));
                setName('');
              });
            }}
          >
            <Input label="Name" required maxLength={60} value={name} onChange={(e) => setName(e.target.value)} />
            <Select
              label="Inside"
              placeholder="Top level"
              options={options}
              value={parentValue}
              onChange={(e) => setParentId(e.target.value)}
            />
            <Button type="submit" variant="primary" disabled={busy || name.trim() === ''}>
              Add location
            </Button>
          </form>
        </Card>
      </div>
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {locations.list.length === 0 ? (
        <EmptyState title="No locations yet." description="Tick some common places below, or add your own above, like Garage, then Shelf 2 inside it." />
      ) : (
        <Tree
          parentId={null}
          locations={locations}
          active={active}
          editing={editing}
          draft={draft}
          busy={busy}
          onDraft={setDraft}
          onEdit={(location, mode) => {
            setEditing({ id: location.id, mode });
            setDraft(mode === 'rename' ? location.name : location.parentId === null ? '' : String(location.parentId));
          }}
          onCancel={() => setEditing(null)}
          onSave={(location) =>
            void run(async () => {
              if (editing?.mode === 'rename') await saveLocation(location, draft, location.parentId);
              else await saveLocation(location, location.name, draft === '' ? null : Number(draft));
              setEditing(null);
            })
          }
          onDelete={setDeleting}
        />
      )}
      {locations.list.length > 0 && !choosing && allPicks().some((p) => !hasPlace(locations, p)) && (
        <Button onClick={() => setChoosing(true)}>Common places</Button>
      )}
      {(locations.list.length === 0 || choosing) && (
        <StarterPlaces
          locations={locations}
          busy={busy}
          onAdd={(picks) => void addCommon(locations, picks)}
          onCancel={locations.list.length > 0 ? () => setChoosing(false) : undefined}
        />
      )}
      <ConfirmDialog
        open={deleting !== null}
        title={`Delete ${deleting?.name ?? ''}?`}
        confirmLabel="Delete"
        isDestructive
        busy={busy}
        onCancel={() => setDeleting(null)}
        onConfirm={() =>
          void run(async () => {
            if (deleting) await deleteLocation(deleting.id);
            setDeleting(null);
          })
        }
      >
        {deleting && deleteText(deleting, locations)}
      </ConfirmDialog>
    </div>
  );
}

// One sentence on what the delete does. It counts all the gear in it,
// archived too: archived gear keeps its location, so it loses it here as well.
function deleteText(location: Location, locations: Locations): string {
  const n = location.itemIds.length;
  const hasInside = locations.list.some((l) => l.parentId === location.id);
  const gear = n === 0 ? 'No gear is in it' : `The ${itemsLabel(n)} in it will have no location`;
  return hasInside ? `${gear}, and the locations inside it move up a level.` : `${gear}.`;
}

type TreeProps = {
  parentId: number | null;
  locations: Locations;
  active: Map<number, GearItem>;
  editing: Editing;
  draft: string;
  busy: boolean;
  onDraft: (value: string) => void;
  onEdit: (location: Location, mode: 'rename' | 'move') => void;
  onCancel: () => void;
  onSave: (location: Location) => void;
  onDelete: (location: Location) => void;
};

// One level of the tree: its locations by name, each with its gear, then the
// level inside it (Design.md: Location tree).
function Tree(props: TreeProps) {
  const { parentId, locations, active, editing, draft, busy, onDraft, onEdit, onCancel, onSave, onDelete } = props;
  const level = locations.list.filter((l) => l.parentId === parentId);
  if (level.length === 0) return null;
  return (
    <ul className={parentId === null ? 'space-y-2' : 'mt-1 space-y-2 border-l border-gray-200 pl-4'}>
      {level.map((location) => {
        const gear = location.itemIds
          .map((id) => active.get(id))
          .filter((i): i is GearItem => i !== undefined)
          .sort((a, b) => a.name.localeCompare(b.name, 'en', { sensitivity: 'base' }));
        const isEditing = editing?.id === location.id;
        const inside = locationAndInside(locations, location.id);
        return (
          <li key={location.id} aria-label={location.path}>
            <div className="flex flex-wrap items-center gap-2">
              <h3 className="text-sm font-semibold text-gray-900">{location.name}</h3>
              <span className="text-sm text-gray-500 tabular-nums">{itemsLabel(gear.length)}</span>
              {!isEditing && (
                <>
                  <Button variant="ghost" aria-label={`Rename ${location.path}`} disabled={busy} onClick={() => onEdit(location, 'rename')}>
                    Rename
                  </Button>
                  <Button variant="ghost" aria-label={`Move ${location.path}`} disabled={busy} onClick={() => onEdit(location, 'move')}>
                    Move
                  </Button>
                  <Button variant="ghost" aria-label={`Delete ${location.path}`} disabled={busy} onClick={() => onDelete(location)}>
                    Delete
                  </Button>
                </>
              )}
            </div>
            {isEditing && (
              <form
                className="mt-1 flex max-w-md flex-wrap items-end gap-2"
                onSubmit={(e) => {
                  e.preventDefault();
                  onSave(location);
                }}
              >
                <div className="flex-1">
                  {editing.mode === 'rename' ? (
                    <Input label={`New name for ${location.name}`} required maxLength={60} value={draft} onChange={(e) => onDraft(e.target.value)} />
                  ) : (
                    <Select
                      label={`Move ${location.name} into`}
                      placeholder="Top level"
                      options={locationOptions(locations).filter((o) => !inside.has(Number(o.value)))}
                      value={draft}
                      onChange={(e) => onDraft(e.target.value)}
                    />
                  )}
                </div>
                <Button type="submit" variant="primary" disabled={busy || (editing.mode === 'rename' && draft.trim() === '')}>
                  Save
                </Button>
                <Button variant="ghost" onClick={onCancel}>
                  Cancel
                </Button>
              </form>
            )}
            {gear.length > 0 && (
              <ul className="mt-1 space-y-0.5 pl-4">
                {gear.map((item) => (
                  <li key={item.id} className="text-sm text-gray-700">
                    <Link to={`/gear/${item.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                      {item.name}
                    </Link>
                    {item.typeName && <span className="text-gray-500"> · {item.typeName}</span>}
                  </li>
                ))}
              </ul>
            )}
            <Tree {...props} parentId={location.id} />
          </li>
        );
      })}
    </ul>
  );
}
