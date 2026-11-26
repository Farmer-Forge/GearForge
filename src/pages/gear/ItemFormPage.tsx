import { useCallback, useState, type ReactNode } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { useAccount, type WeightUnit } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Pager from '../../components/ui/Pager.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightInput from '../../components/ui/WeightInput.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { filterQuery, pageOf, readFilter } from '../../lib/gearFilter.ts';
import {
  countItemEntries,
  createItem,
  deleteItem,
  loadItem,
  loadItems,
  setItemArchived,
  updateItem,
  type GearItem,
  type TraitValue,
} from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { CONSUMABLE_TYPE_KEYS, loadVocabulary, type TraitDef, type Vocabulary } from '../../lib/vocabulary.ts';

// One-line hints at the point of use, by trait key.
const HINTS: Record<string, string> = {
  weight: 'Leave it empty if you haven’t weighed it yet.',
  consumable: 'Used up on a trip, like food or fuel. It counts toward consumable weight, not base weight.',
};

function Back({ listPath }: { listPath: string }) {
  return (
    <ButtonLink to={listPath} variant="ghost">
      ← Back to gear
    </ButtonLink>
  );
}

export default function ItemFormPage() {
  const { itemId } = useParams();
  const id = itemId === undefined ? null : Number(itemId);
  // The gear list's filter comes along in the address: Previous and Next
  // page through exactly that list, and every way back returns to it.
  const [params] = useSearchParams();
  const filter = readFilter(params);
  const query = filterQuery(filter);
  const listPath = `/gear${query}`;
  const load = useCallback(async () => {
    const vocabulary = await loadVocabulary();
    const isExisting = id !== null && Number.isInteger(id);
    const [item, items] = isExisting ? await Promise.all([loadItem(id), loadItems()]) : [null, []];
    return { vocabulary, item, items };
  }, [id]);
  const { state } = useLoad(load);

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">This item couldn't be loaded: {state.error}</Alert>;
  if (id !== null && !state.data.item) {
    return (
      <div className="space-y-4">
        <PageHeader title="Item not found" back={<Back listPath={listPath} />} />
        <EmptyState title="There's no such item in your gear." description="Go back to your gear list and pick one from there." />
      </div>
    );
  }
  const page = state.data.item ? pageOf(state.data.items, filter, state.data.item.id) : null;
  const pager = page && (
    <Pager
      position={page.position}
      total={page.total}
      previousTo={page.previousId === null ? null : `/gear/${page.previousId}${query}`}
      nextTo={page.nextId === null ? null : `/gear/${page.nextId}${query}`}
    />
  );
  return <ItemForm key={id ?? 'new'} vocabulary={state.data.vocabulary} item={state.data.item} listPath={listPath} pager={pager} />;
}

type FieldProps = {
  trait: TraitDef;
  value: TraitValue | null;
  unit: WeightUnit;
  onChange: (value: TraitValue | null, isValid?: boolean) => void;
};

// One trait's field, chosen by its data type (spec: the type's fields appear
// once it is chosen).
function TraitField({ trait, value, unit, onChange }: FieldProps) {
  const hint = HINTS[trait.key];
  if (trait.dataType === 'number' && trait.key === 'weight') {
    return (
      <WeightInput
        label={trait.label}
        unit={unit}
        initialGrams={typeof value === 'number' ? value : null}
        help={hint}
        onChange={({ grams, isValid }) => onChange(grams, isValid)}
      />
    );
  }
  if (trait.dataType === 'boolean') {
    return (
      <div>
        <Checkbox label={trait.label} checked={value === true} onChange={(e) => onChange(e.target.checked)} />
        {hint && <p className="mt-1 text-sm text-gray-500">{hint}</p>}
      </div>
    );
  }
  return (
    <Input
      label={trait.label}
      type={trait.dataType === 'number' ? 'number' : trait.dataType === 'date' ? 'date' : 'text'}
      value={value === null || typeof value === 'boolean' ? '' : String(value)}
      help={hint}
      onChange={(e) => {
        const text = e.target.value;
        if (trait.dataType !== 'number') onChange(text);
        else onChange(text.trim() === '' ? null : Number(text), text.trim() === '' || Number.isFinite(Number(text)));
      }}
    />
  );
}

type ItemFormProps = { vocabulary: Vocabulary; item: GearItem | null; listPath: string; pager: ReactNode };

function ItemForm({ vocabulary, item, listPath, pager }: ItemFormProps) {
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const [typeId, setTypeId] = useState<number | null>(item?.typeId ?? null);
  const [name, setName] = useState(item?.name ?? '');
  const [values, setValues] = useState<Record<string, TraitValue | null>>(item?.values ?? {});
  const [invalid, setInvalid] = useState<Set<string>>(new Set());
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [confirming, setConfirming] = useState<number | null>(null);

  const type = vocabulary.types.find((t) => t.id === typeId) ?? null;
  const canSave = type !== null && name.trim() !== '' && invalid.size === 0 && !busy;

  function chooseType(next: string) {
    const nextType = vocabulary.types.find((t) => String(t.id) === next) ?? null;
    setTypeId(nextType?.id ?? null);
    // The add form pre-ticks consumable for food, fuel and water.
    if (!item && nextType) setValues((v) => ({ ...v, consumable: CONSUMABLE_TYPE_KEYS.has(nextType.key) }));
  }

  function setValue(key: string, value: TraitValue | null, isValid = true) {
    setValues((v) => ({ ...v, [key]: value }));
    setInvalid((s) => {
      const next = new Set(s);
      if (isValid) next.delete(key);
      else next.add(key);
      return next;
    });
  }

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  function save() {
    if (!type) return;
    void run(async () => {
      const draft = { name, type, values };
      if (item) await updateItem(item, draft);
      else await createItem(draft);
      navigate(listPath);
    });
  }

  return (
    <div className="space-y-4">
      <PageHeader title={item ? item.name : 'Add item'} back={<Back listPath={listPath} />} />
      {pager}
      <div className="max-w-md space-y-4">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              save();
            }}
          >
            {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
            <Select
              label="Type"
              placeholder="Choose a type first"
              options={vocabulary.types.map((t) => ({ value: String(t.id), label: t.name }))}
              value={typeId === null ? '' : String(typeId)}
              onChange={(e) => chooseType(e.target.value)}
              help={type ? undefined : 'The type decides which fields the item has.'}
            />
            {type && (
              <>
                <Input label="Name" required value={name} onChange={(e) => setName(e.target.value)} />
                {type.traits.map((trait) => (
                  <TraitField
                    key={trait.key}
                    trait={trait}
                    unit={weightUnit}
                    value={values[trait.key] ?? null}
                    onChange={(value, isValid) => setValue(trait.key, value, isValid)}
                  />
                ))}
              </>
            )}
            <div className="flex flex-wrap items-center gap-2">
              <Button type="submit" variant="primary" disabled={!canSave}>
                {item ? 'Save' : 'Add item'}
              </Button>
              <ButtonLink to={listPath} variant="ghost">
                Cancel
              </ButtonLink>
            </div>
          </form>
        </Card>
        {item && (
          <Card>
            <div className="space-y-3">
              <p className="text-sm text-gray-500">
                {item.isActive
                  ? 'Archived gear is kept but hidden, and drops out of every kit and trip, past trips included.'
                  : 'This item is archived: it is hidden and is on no kit or trip.'}
              </p>
              <div className="flex flex-wrap gap-2">
                <Button
                  variant="secondary"
                  disabled={busy}
                  onClick={() =>
                    void run(async () => {
                      await setItemArchived(item.id, item.isActive);
                      navigate(listPath);
                    })
                  }
                >
                  {item.isActive ? 'Archive' : 'Unarchive'}
                </Button>
                <Button
                  variant="danger"
                  disabled={busy}
                  onClick={() =>
                    void countItemEntries(item.id).then(setConfirming, (err: unknown) => setError(errorMessage(err)))
                  }
                >
                  Delete
                </Button>
              </div>
            </div>
          </Card>
        )}
      </div>
      {item && (
        <ConfirmDialog
          open={confirming !== null}
          title={`Delete ${item.name}?`}
          confirmLabel="Delete"
          busy={busy}
          onCancel={() => setConfirming(null)}
          onConfirm={() =>
            void run(async () => {
              await deleteItem(item.id);
              navigate(listPath);
            })
          }
        >
          {confirming === 0
            ? 'It isn’t on any kit or trip. This can’t be undone.'
            : `It is on ${confirming} ${confirming === 1 ? 'kit or trip' : 'kits and trips'}, and will be removed from ${
                confirming === 1 ? 'it' : 'them'
              }. This can’t be undone.`}
        </ConfirmDialog>
      )}
    </div>
  );
}
