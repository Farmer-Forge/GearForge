import { useCallback, useState } from 'react';
import { Link, useParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import KitForm from '../../components/admin/KitForm.tsx';
import LibrarySearch from '../../components/gear/LibrarySearch.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { loadLibraryItems, type LibraryItem } from '../../lib/library.ts';
import {
  addKitEntry,
  isKitOffered,
  loadAdminKits,
  moveKitEntry,
  removeKitEntry,
  setKitActive,
  updateKit,
  updateKitEntry,
  type AdminKitEntry,
} from '../../lib/libraryAdmin.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

const BACK = (
  <ButtonLink to="/admin/kits" variant="ghost">
    ← Back to ready-made kits
  </ButtonLink>
);

// A quantity as typed: a whole number from 1 to 99, else null.
function quantityOf(text: string): number | null {
  const n = Number(text.trim());
  return /^\d+$/.test(text.trim()) && n >= 1 && n <= 99 ? n : null;
}

type EntryRowProps = {
  entry: AdminKitEntry;
  isFirst: boolean;
  isLast: boolean;
  busy: boolean;
  onSave: (quantity: number, isWorn: boolean) => void;
  onMove: (isUp: boolean) => void;
  onRemove: () => void;
};

// One line of the kit: change how many and worn, then Save; move it up or
// down; or take it out of the kit (the item stays in the library).
function EntryRow({ entry, isFirst, isLast, busy, onSave, onMove, onRemove }: EntryRowProps) {
  const { weightUnit } = useAccount();
  const [quantity, setQuantity] = useState(String(entry.quantity));
  const [isWorn, setIsWorn] = useState(entry.isWorn);
  const parsed = quantityOf(quantity);
  const isChanged = parsed !== entry.quantity || isWorn !== entry.isWorn;
  return (
    <Tr>
      <Td>
        <span className="flex flex-wrap items-center gap-2">
          {entry.itemName}
          {!entry.isItemActive && <Badge tone="warning">Retired: left out of copies</Badge>}
        </span>
      </Td>
      <Td numeric>{formatMaybeTypical(entry.weightG, weightUnit, true)}</Td>
      <Td>
        <div className="w-20">
          <Input
            label=""
            aria-label={`How many ${entry.itemName}`}
            inputMode="numeric"
            value={quantity}
            onChange={(e) => setQuantity(e.target.value)}
            error={parsed === null ? '1 to 99' : null}
          />
        </div>
      </Td>
      <Td>
        <Checkbox label="Worn" checked={isWorn} onChange={(e) => setIsWorn(e.target.checked)} />
      </Td>
      <Td>
        <span className="flex flex-wrap justify-end gap-2">
          <Button variant="primary" disabled={busy || !isChanged || parsed === null} aria-label={`Save ${entry.itemName}`} onClick={() => onSave(parsed!, isWorn)}>
            Save
          </Button>
          <Button variant="ghost" disabled={busy || isFirst} aria-label={`Move ${entry.itemName} up`} onClick={() => onMove(true)}>
            Up
          </Button>
          <Button variant="ghost" disabled={busy || isLast} aria-label={`Move ${entry.itemName} down`} onClick={() => onMove(false)}>
            Down
          </Button>
          <Button variant="ghost" disabled={busy} aria-label={`Remove ${entry.itemName}`} onClick={onRemove}>
            Remove
          </Button>
        </span>
      </Td>
    </Tr>
  );
}

// One ready-made kit (spec 2026-12-20, section 6): its details, retire or
// restore, and what it holds, in the order the wizard shows it.
export default function AdminKitPage() {
  const { kitKey } = useParams();
  const { weightUnit } = useAccount();
  const load = useCallback(async () => {
    const [kits, items] = await Promise.all([loadAdminKits(), loadLibraryItems()]);
    return { kits, items };
  }, []);
  const { state, reload } = useLoad(load);
  const [chosen, setChosen] = useState<LibraryItem | null>(null);
  const [quantity, setQuantity] = useState('1');
  const [isWorn, setIsWorn] = useState(false);
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [version, setVersion] = useState(0);

  async function run(action: () => Promise<string>) {
    setBusy(true);
    setError(null);
    setMessage(null);
    try {
      const done = await action();
      await reload();
      setVersion((n) => n + 1);
      setMessage(done);
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">The ready-made kit couldn't be loaded: {state.error}</Alert>;
  const kit = state.data.kits.find((k) => k.key === kitKey);
  if (!kit) {
    return (
      <div className="space-y-4">
        <PageHeader title="Kit not found" back={BACK} />
        <p className="text-sm text-gray-500">No ready-made kit has that key.</p>
      </div>
    );
  }
  const groups = [...new Set(state.data.kits.map((k) => k.groupName))];
  const inKit = new Set(kit.entries.map((e) => e.itemKey));
  const addable = state.data.items.filter((i) => !inKit.has(i.key));
  const addQuantity = quantityOf(quantity);
  const offered = isKitOffered(kit, state.data.kits);

  return (
    <div className="space-y-4">
      <PageHeader
        title={kit.name}
        back={BACK}
        actions={
          <Button
            variant={kit.isActive ? 'ghost' : 'primary'}
            disabled={busy}
            onClick={() =>
              void run(async () => {
                await setKitActive(kit.key, !kit.isActive);
                return kit.isActive ? 'Retired: no longer offered.' : 'Restored.';
              })
            }
          >
            {kit.isActive ? 'Retire kit' : 'Restore kit'}
          </Button>
        }
      />
      {!kit.isActive && (
        <Alert tone="warning">
          Retired: the wizard doesn't offer it{kit.insideOf.length > 0 ? ', and leaves it out of the kits it is inside' : ''}.
        </Alert>
      )}
      {kit.isActive && !offered && <Alert tone="warning">Not offered yet: it holds nothing active. Add its gear below.</Alert>}
      {message && <Alert tone="success">{message}</Alert>}
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {(kit.insideOf.length > 0 || kit.small.length > 0) && (
        <div className="space-y-1 text-sm text-gray-700">
          {kit.insideOf.length > 0 && (
            <p>
              Inside:{' '}
              {kit.insideOf.map((p, n) => (
                <span key={p.key}>
                  {n > 0 && ', '}
                  <Link to={`/admin/kits/${p.key}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                    {p.name}
                  </Link>
                </span>
              ))}
              {kit.isActive ? '' : ' (left out while retired)'}
            </p>
          )}
          {kit.small.length > 0 && (
            <p>
              Small kits inside:{' '}
              {kit.small.map((s, n) => (
                <span key={s.key}>
                  {n > 0 && ', '}
                  <Link to={`/admin/kits/${s.key}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                    {s.name}
                  </Link>
                  {s.copyName !== s.name ? ` (copied as ${s.copyName})` : ''}
                  {s.isActive ? '' : ' (retired)'}
                </span>
              ))}
            </p>
          )}
          <p className="text-gray-500">Small kits inside kits are set up by migration for now.</p>
        </div>
      )}
      <div className="grid gap-4 lg:grid-cols-2">
        <Card>
          <div className="space-y-3">
            <h2 className="font-display text-xl text-gray-900">Details</h2>
            <KitForm
              key={`details-${version}`}
              groups={groups}
              initial={kit}
              submitLabel="Save details"
              busy={busy}
              onSave={(input) =>
                void run(async () => {
                  await updateKit(kit.key, input);
                  return 'Saved. The key stays the same.';
                })
              }
            />
          </div>
        </Card>
        <Card>
          <div className="space-y-3">
            <h2 className="font-display text-xl text-gray-900">Add gear</h2>
            <LibrarySearch key={`search-${version}`} items={addable} chosen={chosen} unit={weightUnit} onChoose={setChosen} />
            {chosen && (
              <form
                className="flex flex-wrap items-end gap-3"
                onSubmit={(e) => {
                  e.preventDefault();
                  if (addQuantity === null) return;
                  void run(async () => {
                    await addKitEntry(kit.key, chosen.key, addQuantity, isWorn);
                    const name = chosen.name;
                    setChosen(null);
                    setQuantity('1');
                    setIsWorn(false);
                    return `Added ${name}.`;
                  });
                }}
              >
                <div className="w-24">
                  <Input
                    label="How many"
                    inputMode="numeric"
                    value={quantity}
                    onChange={(e) => setQuantity(e.target.value)}
                    error={addQuantity === null ? '1 to 99' : null}
                  />
                </div>
                <Checkbox label="Worn" checked={isWorn} onChange={(e) => setIsWorn(e.target.checked)} />
                <Button type="submit" variant="primary" disabled={busy || addQuantity === null}>
                  Add to kit
                </Button>
              </form>
            )}
          </div>
        </Card>
      </div>
      <h2 className="font-display text-xl text-gray-900">What it holds</h2>
      {kit.entries.length === 0 ? (
        <p className="text-sm text-gray-500">Nothing yet.</p>
      ) : (
        <Table>
          <THead>
            <Th>Item</Th>
            <Th numeric>Typical weight</Th>
            <Th>Quantity</Th>
            <Th>Worn</Th>
            <Th />
          </THead>
          <TBody>
            {kit.entries.map((e, n) => (
              <EntryRow
                key={`${e.itemKey}-${version}`}
                entry={e}
                isFirst={n === 0}
                isLast={n === kit.entries.length - 1}
                busy={busy}
                onSave={(q, worn) =>
                  void run(async () => {
                    await updateKitEntry(kit.key, e.itemKey, q, worn);
                    return `Saved ${e.itemName}.`;
                  })
                }
                onMove={(isUp) =>
                  void run(async () => {
                    await moveKitEntry(kit.key, e.itemKey, isUp);
                    return `Moved ${e.itemName} ${isUp ? 'up' : 'down'}.`;
                  })
                }
                onRemove={() =>
                  void run(async () => {
                    await removeKitEntry(kit.key, e.itemKey);
                    return `Took ${e.itemName} out of the kit. It stays in the library.`;
                  })
                }
              />
            ))}
          </TBody>
        </Table>
      )}
    </div>
  );
}
