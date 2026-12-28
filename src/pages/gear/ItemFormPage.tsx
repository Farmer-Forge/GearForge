import { useCallback, useId, useState, type ReactNode } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { useAccount, type WeightUnit } from '../../auth/account.ts';
import LibrarySearch from '../../components/gear/LibrarySearch.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import MeasureInput from '../../components/ui/MeasureInput.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Pager from '../../components/ui/Pager.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import WeightInput from '../../components/ui/WeightInput.tsx';
import { buttonClasses } from '../../components/ui/buttonStyles.ts';
import { errorMessage } from '../../lib/errors.ts';
import { filterQuery, pageOf, readFilter } from '../../lib/gearFilter.ts';
import {
  countItemEntries,
  createItem,
  deleteItem,
  itemTypes,
  loadItem,
  loadItems,
  setItemArchived,
  setItemNeeded,
  updateItem,
  type GearItem,
  type TraitValue,
} from '../../lib/items.ts';
import { loadLibraryItems, type LibraryItem } from '../../lib/library.ts';
import { loadLocations, locationOptions, type Locations } from '../../lib/locations.ts';
import { amountToInput, cmToInput, inputToAmount, inputToCm, lengthInputUnit } from '../../lib/measure.ts';
import { removeItemPhotoFiles } from '../../lib/photos.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';
import {
  CONSUMABLE_TYPE_KEYS,
  FIELD_GROUPS,
  forgetVocabulary,
  loadVocabulary,
  traitsOf,
  type TraitDef,
  type TypeDef,
  type Vocabulary,
} from '../../lib/vocabulary.ts';
import ItemCare from './ItemCare.tsx';
import ItemHistory from './ItemHistory.tsx';
import ItemPhotos from './ItemPhotos.tsx';
import OtherTypes from './OtherTypes.tsx';

// One-line hints at the point of use, by trait key.
const HINTS: Record<string, string> = {
  weight: 'Leave it empty if you haven’t weighed it yet.',
  consumable: 'Used up on a trip, like food or fuel. It counts toward consumable weight, not base weight.',
  condition: 'How it is now. Archive it when it’s out of use for good.',
  expires_on: 'For food, fuel, first aid and batteries.',
  manual_url: 'A link to the manual or the maker’s product page.',
};

// The manual field's value as a link, only for a web address (http or https),
// never anything else a browser would follow, such as a javascript: link.
function webAddress(value: TraitValue | null): string | null {
  if (typeof value !== 'string' || value.trim() === '') return null;
  try {
    const url = new URL(value.trim());
    return url.protocol === 'http:' || url.protocol === 'https:' ? url.href : null;
  } catch {
    return null;
  }
}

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
    const [vocabulary, locations, library] = await Promise.all([
      loadVocabulary(),
      loadLocations(),
      // Only Add item searches the library.
      id === null ? loadLibraryItems() : [],
    ]);
    const isExisting = id !== null && Number.isInteger(id);
    const [item, items] = isExisting ? await Promise.all([loadItem(id), loadItems()]) : [null, []];
    // A type an admin added since this tab loaded the types: load them again, or saving would drop it from the item.
    if (item && itemTypes(item).some((t) => !vocabulary.types.some((v) => v.id === t.id))) {
      forgetVocabulary();
      return { vocabulary: await loadVocabulary(), locations, library, item, items };
    }
    return { vocabulary, locations, library, item, items };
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
  const pager = (label: string) => page && (
    <Pager
      label={label}
      position={page.position}
      total={page.total}
      previousTo={page.previousId === null ? null : `/gear/${page.previousId}${query}`}
      nextTo={page.nextId === null ? null : `/gear/${page.nextId}${query}`}
    />
  );
  return (
    <ItemForm
      key={id ?? 'new'}
      vocabulary={state.data.vocabulary}
      locations={state.data.locations}
      library={state.data.library}
      item={state.data.item}
      listPath={listPath}
      pager={pager}
    />
  );
}

type FieldProps = {
  trait: TraitDef;
  value: TraitValue | null;
  unit: WeightUnit;
  // The library item's weight in grams, for an item that has one.
  typicalWeight: number | null;
  onChange: (value: TraitValue | null, isValid?: boolean) => void;
};

// One trait's field, chosen by its data type (spec: the type's fields appear
// once it is chosen).
function TraitField({ trait, value, unit, typicalWeight, onChange }: FieldProps) {
  const hint = HINTS[trait.key];
  if (trait.dataType === 'number' && trait.key === 'weight') {
    return (
      <WeightInput
        label={trait.label}
        unit={unit}
        initialGrams={typeof value === 'number' ? value : null}
        help={typicalWeight === null ? hint : `Typical: ${formatMaybeTypical(typicalWeight, unit, false)}. Leave it empty to use that.`}
        onChange={({ grams, isValid }) => onChange(grams, isValid)}
      />
    );
  }
  if (trait.dataType === 'number' && (trait.key === 'length' || trait.unit !== null)) {
    const isLength = trait.key === 'length';
    const stored = typeof value === 'number' ? value : null;
    return (
      <MeasureInput
        label={trait.label}
        suffix={isLength ? lengthInputUnit(unit) : (trait.unit ?? '')}
        initialText={isLength ? cmToInput(stored, unit) : amountToInput(stored)}
        parse={(text) => (isLength ? inputToCm(text, unit) : inputToAmount(text))}
        help={hint}
        onChange={(next) => onChange(next.value, next.isValid)}
      />
    );
  }
  if (trait.dataType === 'option') {
    return (
      <Select
        label={trait.label}
        placeholder="—"
        options={trait.options.map((o) => ({ value: o, label: o }))}
        value={typeof value === 'string' ? value : ''}
        help={hint}
        onChange={(e) => onChange(e.target.value)}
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
  const input = (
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
  const href = trait.key === 'manual_url' ? webAddress(value) : null;
  if (href === null) return input;
  return (
    <div className="space-y-1">
      {input}
      <a href={href} target="_blank" rel="noopener noreferrer" className={buttonClasses('ghost')}>
        Open link
      </a>
    </div>
  );
}

type GroupProps = { title: string; children: ReactNode };

// One group of fields under its heading (Design.md: Layout, field groups).
function FieldGroup({ title, children }: GroupProps) {
  const id = useId();
  return (
    <section aria-labelledby={id} className="space-y-3 pt-1">
      <h3 id={id} className="text-sm font-semibold text-gray-900">
        {title}
      </h3>
      {children}
    </section>
  );
}

type ItemFormProps = {
  vocabulary: Vocabulary;
  locations: Locations;
  library: LibraryItem[];
  item: GearItem | null;
  listPath: string;
  // Previous and Next, shown above the form and again at the end of the page.
  pager: (label: string) => ReactNode;
};

function ItemForm({ vocabulary, locations, library, item, listPath, pager }: ItemFormProps) {
  const { weightUnit } = useAccount();
  const navigate = useNavigate();
  const [typeId, setTypeId] = useState<number | null>(item?.typeId ?? null);
  const [others, setOthers] = useState<TypeDef[]>(() => vocabulary.types.filter((t) => item?.otherTypes.some((o) => o.id === t.id)));
  const [name, setName] = useState(item?.name ?? '');
  const [isNeeded, setIsNeeded] = useState(item?.isNeeded ?? false);
  // A new item's library item (spec 2026-12-15).
  const [chosen, setChosen] = useState<LibraryItem | null>(null);
  // The name the library filled in, to tell it from one the person typed.
  const [filledName, setFilledName] = useState<string | null>(null);
  const [values, setValues] = useState<Record<string, TraitValue | null>>(item?.values ?? {});
  // The item's one location (spec 2026-11-28); a new item starts with none.
  const [locationId, setLocationId] = useState<number | null>(item ? (locations.ofItem.get(item.id) ?? null) : null);
  const [invalid, setInvalid] = useState<Set<string>>(new Set());
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [confirming, setConfirming] = useState<number | null>(null);
  // The Care card and the History card read each other's changes: logging a
  // task adds an event, and changing an event can move a due date. Each
  // reloads its data when the other bumps its count; neither is redrawn.
  const [careRefresh, setCareRefresh] = useState(0);
  const [historyRefresh, setHistoryRefresh] = useState(0);

  const type = vocabulary.types.find((t) => t.id === typeId) ?? null;
  // The fields are those of all its types.
  const traits = type === null ? [] : traitsOf([type, ...others]);
  const grouped = new Set(FIELD_GROUPS.flatMap((g) => g.keys));
  const field = (trait: TraitDef) => (
    <TraitField
      key={trait.key}
      trait={trait}
      unit={weightUnit}
      typicalWeight={item?.source?.weightG ?? chosen?.weightG ?? null}
      value={values[trait.key] ?? null}
      onChange={(value, isValid) => setValue(trait.key, value, isValid)}
    />
  );
  // Only the chosen types' fields count: a field none of them offers isn't shown, so its mark can't hold Save back.
  const canSave = type !== null && name.trim() !== '' && traits.every((t) => !invalid.has(t.key)) && !busy;

  // The main type and the others change together, so a field is judged by the types the item ends up with.
  function setTypes(main: TypeDef | null, nextOthers: TypeDef[]) {
    setTypeId(main?.id ?? null);
    setOthers(nextOthers);
    // A field no type offers any more disappears, and so does its invalid mark: shown again later, it starts empty and valid.
    const offered = new Set(main === null ? [] : traitsOf([main, ...nextOthers]).map((t) => t.key));
    setInvalid((s) => new Set([...s].filter((key) => offered.has(key))));
  }

  // Choosing a type the item already has as another type swaps the two: the
  // old main type stays, as another type, and no field is lost.
  function chooseType(next: string) {
    const nextType = vocabulary.types.find((t) => String(t.id) === next) ?? null;
    const isSwap = others.some((t) => t.id === nextType?.id);
    const rest = others.filter((t) => t.id !== nextType?.id);
    setTypes(nextType, isSwap && type !== null ? [...rest, type] : rest);
    // Another type of gear isn't that library item any more.
    if (chosen && chosen.typeId !== nextType?.id) setChosen(null);
    // The add form pre-ticks consumable for food, fuel and water.
    if (!item && nextType) setValues((v) => ({ ...v, consumable: CONSUMABLE_TYPE_KEYS.has(nextType.key) }));
  }

  // A library item fills in the main type (replacing it, never a swap), the name (unless one was typed) and
  // consumable. Clearing it takes back the name it filled in, so the next
  // choice brings its own.
  function chooseLibraryItem(next: LibraryItem | null) {
    const isNameFilledIn = name.trim() === '' || name === filledName;
    setChosen(next);
    if (isNameFilledIn) {
      setName(next?.name ?? '');
      setFilledName(next?.name ?? null);
    }
    if (!next) return;
    setTypes(vocabulary.types.find((t) => t.id === next.typeId) ?? null, others.filter((t) => t.id !== next.typeId));
    setValue('consumable', next.isConsumable);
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

  // Got it, or Mark as still needed: the page stays, and what hangs on having
  // it (care, photos and history) comes or goes. Nothing is loaded again, so
  // what was typed and not saved stays.
  function setNeeded(target: GearItem, next: boolean) {
    void run(async () => {
      await setItemNeeded(target.id, next);
      setIsNeeded(next);
      setBusy(false);
    });
  }

  function save() {
    if (!type) return;
    void run(async () => {
      const draft = { name, type, otherTypes: others, values, locationId, libraryKey: chosen?.key ?? null };
      if (item) await updateItem(item, draft);
      else await createItem(draft);
      navigate(listPath);
    });
  }

  return (
    <div className="space-y-4">
      <PageHeader title={item ? item.name : 'Add item'} back={<Back listPath={listPath} />} />
      {pager('Previous and next')}
      <div className="max-w-md space-y-4">
        {item && isNeeded && (
          <Alert tone="warning">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="font-semibold">{item.isMember ? 'You still need this.' : 'Still needed.'}</span>
              {item.isMember && (
                <Button variant="secondary" disabled={busy} onClick={() => setNeeded(item, false)}>
                  Got it
                </Button>
              )}
            </div>
          </Alert>
        )}
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              save();
            }}
          >
            {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
            {!item && <LibrarySearch items={library} chosen={chosen} unit={weightUnit} onChoose={chooseLibraryItem} />}
            <Select
              label="Main type"
              placeholder="Choose a type first"
              options={vocabulary.types.map((t) => ({ value: String(t.id), label: t.name }))}
              value={typeId === null ? '' : String(typeId)}
              onChange={(e) => chooseType(e.target.value)}
              help={type ? undefined : 'The type decides which fields the item has.'}
            />
            {type && (
              <>
                <OtherTypes types={vocabulary.types} mainId={type.id} others={others} onChange={(next) => setTypes(type, next)} />
                <Input label="Name" required value={name} onChange={(e) => setName(e.target.value)} />
                <Select
                  label="Location"
                  placeholder="—"
                  options={locationOptions(locations)}
                  value={locationId === null ? '' : String(locationId)}
                  help="Where it’s kept. Add locations on the Locations page."
                  onChange={(e) => setLocationId(e.target.value === '' ? null : Number(e.target.value))}
                />
                {traits.filter((t) => !grouped.has(t.key)).map(field)}
                {FIELD_GROUPS.map((group) => {
                  const inGroup = traits.filter((t) => group.keys.includes(t.key));
                  return inGroup.length === 0 ? null : (
                    <FieldGroup key={group.title} title={group.title}>
                      {inGroup.map(field)}
                    </FieldGroup>
                  );
                })}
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
              {item.isActive && !isNeeded && item.isMember && (
                <p className="text-sm text-gray-500">Marking it as still needed takes its ticks off every trip, past trips included.</p>
              )}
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
                {item.isActive && !isNeeded && item.isMember && (
                  <Button variant="secondary" disabled={busy} onClick={() => setNeeded(item, true)}>
                    Mark as still needed
                  </Button>
                )}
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
        {/* Care, photos and history are for the gear's own people (D107). */}
        {item?.isMember && !isNeeded && (
          <ItemCare
            itemId={item.id}
            types={itemTypes(item)}
            refresh={careRefresh}
            onLogged={() => setHistoryRefresh((k) => k + 1)}
          />
        )}
        {item?.isMember && !isNeeded && <ItemPhotos itemId={item.id} />}
        {item?.isMember && !isNeeded && <ItemHistory itemId={item.id} refresh={historyRefresh} onChange={() => setCareRefresh((k) => k + 1)} />}
      </div>
      {pager('Previous and next, bottom of page')}
      {item && (
        <ConfirmDialog
          open={confirming !== null}
          title={`Delete ${item.name}?`}
          confirmLabel="Delete"
          busy={busy}
          onCancel={() => setConfirming(null)}
          onConfirm={() =>
            void run(async () => {
              // Its photos' files first: Storage won't remove them once the item is gone.
              await removeItemPhotoFiles(item.id);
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
