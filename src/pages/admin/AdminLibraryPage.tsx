import { useCallback, useState } from 'react';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import WeightInput from '../../components/ui/WeightInput.tsx';
import { loadAdminTypes, type AdminType } from '../../lib/admin.ts';
import { errorMessage } from '../../lib/errors.ts';
import {
  addLibraryItem,
  loadAdminLibraryItems,
  setLibraryItemActive,
  updateLibraryItem,
  type AdminLibraryItem,
  type LibraryItemInput,
} from '../../lib/libraryAdmin.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

type FormProps = {
  types: AdminType[];
  item: AdminLibraryItem | null;
  busy: boolean;
  onSave: (input: LibraryItemInput) => void;
  onCancel?: () => void;
};

// Add item, or change one: name, type, typical weight in the admin's unit,
// and consumable. Changing a weight changes what the gear from it shows.
function LibraryItemForm({ types, item, busy, onSave, onCancel }: FormProps) {
  const { weightUnit } = useAccount();
  const [name, setName] = useState(item?.name ?? '');
  const [typeKey, setTypeKey] = useState(item?.typeKey ?? '');
  const [weight, setWeight] = useState<{ grams: number | null; isValid: boolean }>({ grams: item?.weightG ?? null, isValid: true });
  const [isConsumable, setIsConsumable] = useState(item?.isConsumable ?? false);
  const isWeightOk = weight.isValid && weight.grams !== null && weight.grams > 0;
  const gearHelp =
    item === null
      ? 'Typical: nobody weighed it. Gear from it shows this weight until its owner enters their own.'
      : item.gearCount === 0
        ? 'No gear came from this item yet.'
        : `${item.gearCount === 1 ? '1 piece of gear uses' : `${item.gearCount} pieces of gear use`} this typical weight: changing it changes what they show.`;
  return (
    <form
      className="space-y-3"
      onSubmit={(e) => {
        e.preventDefault();
        if (isWeightOk) onSave({ name, typeKey, weightG: weight.grams!, isConsumable });
      }}
    >
      <Input label="Name" required maxLength={60} value={name} onChange={(e) => setName(e.target.value)} />
      <Select
        label="Type"
        placeholder="Choose a type"
        required
        options={types.map((t) => ({ value: t.key, label: t.name }))}
        value={typeKey}
        onChange={(e) => setTypeKey(e.target.value)}
      />
      <WeightInput label="Typical weight" unit={weightUnit} initialGrams={item?.weightG ?? null} onChange={setWeight} help={gearHelp} />
      <Checkbox label="Consumable" checked={isConsumable} onChange={(e) => setIsConsumable(e.target.checked)} />
      <div className="flex flex-wrap gap-2">
        <Button type="submit" variant="primary" disabled={busy || name.trim() === '' || typeKey === '' || !isWeightOk}>
          {item === null ? 'Add item' : 'Save'}
        </Button>
        {onCancel && (
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
        )}
      </div>
    </form>
  );
}

// Library items (spec 2026-12-20, section 5): every item, active and retired,
// with how many ready-made kits hold it and how much gear came from it. An
// admin adds one, changes one (the key never changes), or retires and
// restores one. There is no delete.
export default function AdminLibraryPage() {
  const { weightUnit } = useAccount();
  const load = useCallback(async () => {
    const [items, types] = await Promise.all([loadAdminLibraryItems(), loadAdminTypes()]);
    return { items, types };
  }, []);
  const { state, reload } = useLoad(load);
  const [editing, setEditing] = useState<string | null>(null);
  const [added, setAdded] = useState(0);
  const [search, setSearch] = useState('');
  const [typeFilter, setTypeFilter] = useState('');
  const [showRetired, setShowRetired] = useState(false);
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<string>) {
    setBusy(true);
    setError(null);
    setMessage(null);
    try {
      setMessage(await action());
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  const words = search.toLowerCase().split(/\s+/).filter((w) => w !== '');
  const typeName = (key: string) => (state.status === 'ready' ? (state.data.types.find((t) => t.key === key)?.name ?? key) : key);
  const shown =
    state.status === 'ready'
      ? state.data.items.filter(
          (i) =>
            (showRetired || i.isActive) &&
            (typeFilter === '' || i.typeKey === typeFilter) &&
            words.every((w) => i.name.toLowerCase().includes(w)),
        )
      : [];
  const editingItem = state.status === 'ready' ? (state.data.items.find((i) => i.key === editing) ?? null) : null;

  return (
    <div className="space-y-4">
      <PageHeader title="Library items" back={BACK} />
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The library couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <>
          <div className="max-w-md">
            <Card>
              {editingItem ? (
                <div className="space-y-3">
                  <h2 className="font-display text-xl text-gray-900">Change {editingItem.name}</h2>
                  <LibraryItemForm
                    key={`edit-${editingItem.key}`}
                    types={state.data.types}
                    item={editingItem}
                    busy={busy}
                    onCancel={() => setEditing(null)}
                    onSave={(input) =>
                      void run(async () => {
                        await updateLibraryItem(editingItem.key, input);
                        setEditing(null);
                        return 'Saved. The key stays the same.';
                      })
                    }
                  />
                </div>
              ) : (
                <div className="space-y-3">
                  <h2 className="font-display text-xl text-gray-900">Add item</h2>
                  <LibraryItemForm
                    key={`add-${added}`}
                    types={state.data.types}
                    item={null}
                    busy={busy}
                    onSave={(input) =>
                      void run(async () => {
                        const key = await addLibraryItem(input);
                        setAdded((n) => n + 1);
                        return `Added, with the key ${key}. Put it in a ready-made kit for the wizard to offer it.`;
                      })
                    }
                  />
                </div>
              )}
            </Card>
          </div>
          {message && <Alert tone="success">{message}</Alert>}
          {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
          <div className="flex flex-wrap items-end gap-2">
            <div className="w-full sm:w-64">
              <Input label="Search by name" type="search" value={search} onChange={(e) => setSearch(e.target.value)} />
            </div>
            <div className="w-full sm:w-56">
              <Select
                label="Type"
                placeholder="All types"
                options={state.data.types.map((t) => ({ value: t.key, label: t.name }))}
                value={typeFilter}
                onChange={(e) => setTypeFilter(e.target.value)}
              />
            </div>
            <Checkbox label="Show retired" checked={showRetired} onChange={(e) => setShowRetired(e.target.checked)} />
          </div>
          {shown.length === 0 ? (
            <p className="text-sm text-gray-500">No library item matches.</p>
          ) : (
            <Table>
              <THead>
                <Th>Name</Th>
                <Th>Type</Th>
                <Th numeric>Typical weight</Th>
                <Th>Consumable</Th>
                <Th numeric>Kits</Th>
                <Th numeric>Gear</Th>
                <Th />
              </THead>
              <TBody>
                {shown.map((i) => (
                  <Tr key={i.key}>
                    <Td>
                      <span className="flex flex-wrap items-center gap-2">
                        {i.name}
                        {!i.isActive && <Badge>Retired</Badge>}
                      </span>
                    </Td>
                    <Td>{typeName(i.typeKey)}</Td>
                    <Td numeric>{formatMaybeTypical(i.weightG, weightUnit, true)}</Td>
                    <Td>{i.isConsumable ? 'Yes' : ''}</Td>
                    <Td numeric>{i.kitCount}</Td>
                    <Td numeric>{i.gearCount}</Td>
                    <Td>
                      <span className="flex flex-wrap justify-end gap-2">
                        <Button
                          disabled={busy}
                          aria-label={`Change ${i.name}`}
                          onClick={() => {
                            setEditing(i.key);
                            setMessage(null);
                            setError(null);
                            window.scrollTo(0, 0);
                          }}
                        >
                          Change
                        </Button>
                        <Button
                          variant="ghost"
                          disabled={busy}
                          aria-label={`${i.isActive ? 'Retire' : 'Restore'} ${i.name}`}
                          onClick={() =>
                            void run(async () => {
                              await setLibraryItemActive(i.key, !i.isActive);
                              return i.isActive ? `${i.name} is retired: no longer offered.` : `${i.name} is back in the library.`;
                            })
                          }
                        >
                          {i.isActive ? 'Retire' : 'Restore'}
                        </Button>
                      </span>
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
