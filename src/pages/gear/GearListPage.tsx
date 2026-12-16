import { useCallback, useState } from 'react';
import { Link, useSearchParams } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import Chip from '../../components/ui/Chip.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { SortTh, TBody, THead, Table, Td, Th, Tr, type SortDirection } from '../../components/ui/Table.tsx';
import {
  filterItems,
  filterParams,
  filterQuery,
  readFilter,
  shownItems,
  type GearFilter,
  type GearSort,
} from '../../lib/gearFilter.ts';
import { loadOverdueItemIds } from '../../lib/care.ts';
import { errorMessage } from '../../lib/errors.ts';
import { hasTypicalWeight, isConsumable, itemText, itemWeight, loadItems, setItemNeeded } from '../../lib/items.ts';
import { loadKitNames } from '../../lib/lists.ts';
import { itemLocationPath, loadLocations } from '../../lib/locations.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

export default function GearListPage() {
  const { weightUnit } = useAccount();
  // The gear, the locations for its Location column (spec 2026-11-28), the
  // gear with an overdue care task, for the due badge (spec 2026-11-30), and
  // the kits each item is in, under its name (spec 2026-12-15).
  const load = useCallback(async () => {
    const [items, locations, overdue, kitNames] = await Promise.all([
      loadItems(),
      loadLocations(),
      loadOverdueItemIds(),
      loadKitNames(),
    ]);
    return { items, locations, overdue, kitNames };
  }, []);
  const { state, reload } = useLoad(load);
  const [getting, setGetting] = useState<number | null>(null);
  const [error, setError] = useState<string | null>(null);
  // The filter and the sort are kept in the address too, so an item's page can page
  // through the same list (Previous and Next) and the back link returns to
  // it. The page reads it from state, so a chip or a keystroke shows at once
  // (the address catches up a moment later); whenever the address changes,
  // including some other way (the Gear link in the nav), the state follows it.
  const [params, setParams] = useSearchParams();
  const query = params.toString();
  const [seenQuery, setSeenQuery] = useState(query);
  const [filter, setFilterState] = useState<GearFilter>(() => readFilter(params));
  if (seenQuery !== query) {
    setSeenQuery(query);
    setFilterState(readFilter(params));
  }
  const { typeKey, search, showArchived, showNeeded, sort, desc } = filter;
  function setFilter(change: Partial<GearFilter>) {
    const next = { ...filter, ...change };
    setFilterState(next);
    setParams(filterParams(next), { replace: true });
  }
  // A header sorts by its column, ascending; the sorted column's header
  // reverses it. The filter stays as it is.
  function sortedBy(column: GearSort): SortDirection | null {
    if (sort !== column) return null;
    return desc ? 'descending' : 'ascending';
  }
  function sortBy(column: GearSort) {
    setFilter(sort === column ? { desc: !desc } : { sort: column, desc: false });
  }

  // Got it: the item moves from Still need to the gear the person has.
  async function gotIt(id: number) {
    setGetting(id);
    setError(null);
    try {
      await setItemNeeded(id, false);
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setGetting(null);
    }
  }

  const items = state.status === 'ready' ? state.data.items : [];
  const locations = state.status === 'ready' ? state.data.locations : null;
  const kitNames = state.status === 'ready' ? state.data.kitNames : new Map<number, string[]>();
  const neededCount = items.filter((i) => i.isNeeded && (i.isActive || showArchived)).length;
  const overdue = state.status === 'ready' ? state.data.overdue : new Set<number>();
  // One choice per type the shown gear uses, by name: chips, or on a phone,
  // where the chips would fill the first screen, one select.
  const byKey = new Map<string, string>();
  for (const i of shownItems(items, filter)) if (i.typeKey && i.typeName) byKey.set(i.typeKey, i.typeName);
  // The type chosen stays a choice when its last item leaves the list, so the
  // select never says All types while a type still filters.
  if (typeKey && !byKey.has(typeKey)) byKey.set(typeKey, items.find((i) => i.typeKey === typeKey)?.typeName ?? typeKey);
  const types = [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  const rows = filterItems(items, filter);
  const itemQuery = filterQuery(filter);

  const addItem = (
    <ButtonLink to="/gear/new" variant="primary">
      Add item
    </ButtonLink>
  );

  return (
    <div className="space-y-4">
      <PageHeader title="My gear" actions={addItem} />
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">Your gear couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && items.length === 0 && (
        <EmptyState
          title="No gear yet."
          description="Start from ready-made kits and tick off what you have, or add one item at a time."
          action={
            <ButtonLink to="/kits/start" variant="secondary">
              Ready-made kits
            </ButtonLink>
          }
        />
      )}
      {state.status === 'ready' && items.length > 0 && (
        <>
          <div className="flex flex-wrap items-end gap-2">
            <div className="w-full sm:w-64">
              <Input label="Search by name" type="search" value={search} onChange={(e) => setFilter({ search: e.target.value })} />
            </div>
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setFilter({ showArchived: e.target.checked })} />
            {(neededCount > 0 || showNeeded) && (
              <Checkbox
                label={`Still need (${neededCount})`}
                checked={showNeeded}
                onChange={(e) => setFilter({ showNeeded: e.target.checked, typeKey: null })}
              />
            )}
          </div>
          {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
          <div className="sm:hidden">
            <Select
              label="Type"
              placeholder="All types"
              options={types.map(([key, label]) => ({ value: key, label }))}
              value={typeKey ?? ''}
              onChange={(e) => setFilter({ typeKey: e.target.value === '' ? null : e.target.value })}
            />
          </div>
          <div className="hidden flex-wrap gap-2 sm:flex">
            <Chip selected={typeKey === null} onClick={() => setFilter({ typeKey: null })}>
              All
            </Chip>
            {types.map(([key, name]) => (
              <Chip key={key} selected={typeKey === key} onClick={() => setFilter({ typeKey: typeKey === key ? null : key })}>
                {name}
              </Chip>
            ))}
          </div>
          {rows.length === 0 ? (
            <NothingShown filter={filter} neededCount={neededCount} />
          ) : (
            <Table>
              <THead>
                <SortTh sorted={sortedBy('name')} onSort={() => sortBy('name')}>
                  Name
                </SortTh>
                <SortTh sorted={sortedBy('type')} onSort={() => sortBy('type')}>
                  Type
                </SortTh>
                <SortTh sorted={sortedBy('brand')} onSort={() => sortBy('brand')}>
                  Brand
                </SortTh>
                <Th>Location</Th>
                <SortTh numeric sorted={sortedBy('weight')} onSort={() => sortBy('weight')}>
                  Weight
                </SortTh>
                <Th />
              </THead>
              <TBody>
                {rows.map((item) => (
                  <Tr key={item.id}>
                    <Td>
                      <Link to={`/gear/${item.id}${itemQuery}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {item.name}
                      </Link>
                      {kitNames.has(item.id) && (
                        <div className="text-xs text-gray-500">in {kitNames.get(item.id)?.join(', ')}</div>
                      )}
                      {item.isNeeded && (
                        <Button
                          variant="ghost"
                          aria-label={`Got it: ${item.name}`}
                          disabled={getting !== null}
                          onClick={() => void gotIt(item.id)}
                        >
                          Got it
                        </Button>
                      )}
                    </Td>
                    <Td>{item.typeName ?? ''}</Td>
                    <Td>{itemText(item, 'brand')}</Td>
                    <Td>{(locations && itemLocationPath(locations, item.id)) ?? '—'}</Td>
                    <Td numeric>{formatMaybeTypical(itemWeight(item), weightUnit, hasTypicalWeight(item))}</Td>
                    <Td>
                      <div className="flex flex-wrap items-center gap-2">
                        {isConsumable(item) && <Badge tone="accent">consumable</Badge>}
                        {itemWeight(item) === null && <Badge tone="warning">no weight</Badge>}
                        {!item.isActive && <Badge tone="neutral">archived</Badge>}
                        {overdue.has(item.id) && <Badge tone="warning">due</Badge>}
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

// Why the list is empty, and what to do about it.
function NothingShown({ filter, neededCount }: { filter: GearFilter; neededCount: number }) {
  const isUnfiltered = filter.typeKey === null && filter.search.trim() === '';
  if (isUnfiltered && filter.showNeeded) {
    return <EmptyState title="Nothing left to get." description="You have everything your kits call for." />;
  }
  if (isUnfiltered && neededCount > 0) {
    return <EmptyState title="You don't have any of it yet." description="Switch on Still need to see what your kits call for." />;
  }
  return <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />;
}
