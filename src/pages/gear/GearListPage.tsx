import { Fragment, useCallback, useId, useState, type ReactNode } from 'react';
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
import MenuTitle from '../../components/ui/MenuTitle.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { SortTh, TBody, THead, Table, Td, Th, Tr, type SortDirection } from '../../components/ui/Table.tsx';
import {
  filterItems,
  filterParams,
  filterQuery,
  groupSameName,
  readFilter,
  shownItems,
  toggleType,
  type GearFilter,
  type GearGroup,
  type GearSort,
} from '../../lib/gearFilter.ts';
import { loadOverdueItemIds } from '../../lib/care.ts';
import { errorMessage } from '../../lib/errors.ts';
import { hasTypicalWeight, isConsumable, itemText, itemTypes, itemWeight, loadItems, setItemNeeded, type GearItem } from '../../lib/items.ts';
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
  // The folded lines the person has opened, by group key. They stay open while
  // the person stays on the page, through any change to the filter.
  const [open, setOpen] = useState<ReadonlySet<string>>(new Set());
  function toggle(key: string) {
    const next = new Set(open);
    if (next.has(key)) next.delete(key);
    else next.add(key);
    setOpen(next);
  }
  // The filter and the sort are kept in the address too, so an item's page can page
  // through the same list (Previous and Next) and the back link returns to
  // it. The page reads it from state, so a chip or a keystroke shows at once
  // (the address catches up a moment later); whenever the address changes,
  // including some other way (the Gear link in the nav), the state follows it.
  const [params, setParams] = useSearchParams();
  // On a phone the type chips stay behind a button until they are asked for.
  const [typesOpen, setTypesOpen] = useState(false);
  const chipsId = useId();
  const query = params.toString();
  const [seenQuery, setSeenQuery] = useState(query);
  const [filter, setFilterState] = useState<GearFilter>(() => readFilter(params));
  if (seenQuery !== query) {
    setSeenQuery(query);
    setFilterState(readFilter(params));
  }
  const { typeKeys, search, showArchived, showNeeded, sort, desc } = filter;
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
  // One chip per type the shown gear is of, by name. Any number can be on.
  const byKey = new Map<string, string>();
  for (const i of shownItems(items, filter)) for (const t of itemTypes(i)) byKey.set(t.key, t.name);
  // A type that is on keeps its chip when its last item leaves the list, so a
  // filter that is on always shows.
  const allTypes = items.flatMap(itemTypes);
  for (const key of typeKeys) if (!byKey.has(key)) byKey.set(key, allTypes.find((t) => t.key === key)?.name ?? key);
  const types = [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  const typesLabel = typeKeys.length === 0 ? 'all' : typeKeys.length === 1 ? byKey.get(typeKeys[0]) : `${typeKeys.length} chosen`;
  const rows = filterItems(items, filter);
  const itemQuery = filterQuery(filter);

  // The main type, and under it the others, so a row a chip let through says why.
  function typeCell(item: GearItem): ReactNode {
    return (
      <>
        {item.typeName ?? ''}
        {item.otherTypes.length > 0 && <div className="text-xs text-gray-500">also {item.otherTypes.map((t) => t.name).join(', ')}</div>}
      </>
    );
  }

  // One piece of gear's row: today's row, indented under its folded line when
  // it is one of several.
  function itemRow(item: GearItem, indented: boolean): ReactNode {
    const name = (
      <>
        <Link to={`/gear/${item.id}${itemQuery}`} className="text-accent-600 hover:text-accent-700 hover:underline">
          {item.name}
        </Link>
        {kitNames.has(item.id) && <div className="text-xs text-gray-500">in {kitNames.get(item.id)?.join(', ')}</div>}
        {item.isNeeded && item.isMember && (
          <Button variant="ghost" aria-label={`Got it: ${item.name}`} disabled={getting !== null} onClick={() => void gotIt(item.id)}>
            Got it
          </Button>
        )}
      </>
    );
    return (
      <Tr key={item.id}>
        <Td>{indented ? <div className="pl-6">{name}</div> : name}</Td>
        <Td>{typeCell(item)}</Td>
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
    );
  }

  // The folded line for two or more rows that are the same thing: the name and
  // how many, the kits they are in, a brand or location only when all agree,
  // and the weight of them all.
  function groupRow(group: GearGroup): ReactNode {
    const { items: members } = group;
    const isOpen = open.has(group.key);
    const kits: string[] = [];
    for (const item of members) for (const kit of kitNames.get(item.id) ?? []) if (!kits.includes(kit)) kits.push(kit);
    const shared = (values: string[]) => (values.every((v) => v === values[0]) ? values[0] : 'Varies');
    const weights = members.filter((i) => itemWeight(i) !== null);
    const total = weights.length === 0 ? null : weights.reduce((sum, i) => sum + (itemWeight(i) ?? 0), 0);
    const archived = members.filter((i) => !i.isActive).length;
    return (
      <Tr key={group.key}>
        <Td>
          <Button variant="ghost" aria-expanded={isOpen} onClick={() => toggle(group.key)}>
            <span aria-hidden="true">{isOpen ? '▾ ' : '▸ '}</span>
            {members[0].name} ×{members.length}
          </Button>
          {kits.length > 0 && <div className="text-xs text-gray-500">in {kits.join(', ')}</div>}
        </Td>
        <Td>{typeCell(members[0])}</Td>
        <Td>{shared(members.map((i) => itemText(i, 'brand')))}</Td>
        <Td>{shared(members.map((i) => (locations && itemLocationPath(locations, i.id)) ?? '—'))}</Td>
        <Td numeric>{formatMaybeTypical(total, weightUnit, weights.some((i) => hasTypicalWeight(i)))}</Td>
        <Td>
          <div className="flex flex-wrap items-center gap-2">
            {members.every((i) => isConsumable(i)) && <Badge tone="accent">consumable</Badge>}
            {weights.length < members.length && <Badge tone="warning">no weight</Badge>}
            {archived > 0 && <Badge tone="neutral">{archived === members.length ? 'archived' : `${archived} archived`}</Badge>}
            {members.some((i) => overdue.has(i.id)) && <Badge tone="warning">due</Badge>}
          </div>
        </Td>
      </Tr>
    );
  }

  const addItem = (
    <ButtonLink to="/gear/new" variant="primary">
      Add item
    </ButtonLink>
  );

  return (
    <div className="space-y-4">
      <MenuTitle>My gear</MenuTitle>
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">Your gear couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && items.length === 0 && (
        <EmptyState
          title="No gear yet."
          description="Start from ready-made kits and tick off what you have, or add one item at a time."
          action={
            <div className="flex flex-wrap justify-center gap-2">
              <ButtonLink to="/kits/start" variant="secondary">
                Ready-made kits
              </ButtonLink>
              {addItem}
            </div>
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
                onChange={(e) => setFilter({ showNeeded: e.target.checked, typeKeys: [] })}
              />
            )}
            <div className="ml-auto">{addItem}</div>
          </div>
          {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
          <div className="sm:hidden">
            <Button aria-expanded={typesOpen} aria-controls={chipsId} onClick={() => setTypesOpen(!typesOpen)}>
              Type: {typesLabel}
            </Button>
          </div>
          <div id={chipsId} className={`${typesOpen ? 'flex' : 'hidden'} flex-wrap gap-2 sm:flex`}>
            <Chip selected={typeKeys.length === 0} onClick={() => setFilter({ typeKeys: [] })}>
              All
            </Chip>
            {types.map(([key, name]) => (
              <Chip key={key} selected={typeKeys.includes(key)} onClick={() => setFilter({ typeKeys: toggleType(typeKeys, key) })}>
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
                {groupSameName(rows).map((group) =>
                  group.items.length === 1 ? (
                    itemRow(group.items[0], false)
                  ) : (
                    <Fragment key={group.key}>
                      {groupRow(group)}
                      {open.has(group.key) && group.items.map((item) => itemRow(item, true))}
                    </Fragment>
                  ),
                )}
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
  const isUnfiltered = filter.typeKeys.length === 0 && filter.search.trim() === '';
  if (isUnfiltered && filter.showNeeded) {
    return <EmptyState title="Nothing left to get." description="You have everything your kits call for." />;
  }
  if (isUnfiltered && neededCount > 0) {
    return <EmptyState title="You don't have any of it yet." description="Switch on Still need to see what your kits call for." />;
  }
  return <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />;
}
