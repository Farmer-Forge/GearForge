import { itemText, itemTypes, itemWeight, type GearItem } from './items.ts';

// The gear list's filter (spec 2026-11-21, section 3): the type chips switched
// on (spec 2026-12-25: gear of any of them shows), the name search and "Show
// archived", and its sort (spec 2026-11-26): a column and a direction. It
// lives in the address (?type=tarp&type=tent&q=pad&archived=1&sort=weight
// &desc=1&need=1), so an item's page can page through exactly the list the person
// came from, in the same order. No filter means all the active gear the person
// has, by type and by name within a type; showNeeded ("Still need") shows what
// they still need instead.
export type GearSort = 'name' | 'type' | 'brand' | 'weight';
export type GearFilter = { typeKeys: readonly string[]; search: string; showArchived: boolean; showNeeded: boolean; sort: GearSort; desc: boolean };

const SORTS: readonly GearSort[] = ['name', 'type', 'brand', 'weight'];

function readSort(value: string | null): GearSort {
  return SORTS.find((s) => s === value) ?? 'type';
}

// Each type once, by key, so the same choice is always the same address.
function sortKeys(keys: readonly string[]): string[] {
  return [...new Set(keys)].filter((k) => k !== '').sort();
}

// The filter's types with one switched on, or off if it was on.
export function toggleType(typeKeys: readonly string[], key: string): string[] {
  return sortKeys(typeKeys.includes(key) ? typeKeys.filter((k) => k !== key) : [...typeKeys, key]);
}

export function readFilter(params: URLSearchParams): GearFilter {
  return {
    typeKeys: sortKeys(params.getAll('type')),
    search: params.get('q') ?? '',
    showArchived: params.get('archived') === '1',
    showNeeded: params.get('need') === '1',
    sort: readSort(params.get('sort')),
    desc: params.get('desc') === '1',
  };
}

export function filterParams(filter: GearFilter): URLSearchParams {
  const params = new URLSearchParams();
  for (const key of sortKeys(filter.typeKeys)) params.append('type', key);
  if (filter.search !== '') params.set('q', filter.search);
  if (filter.showArchived) params.set('archived', '1');
  if (filter.showNeeded) params.set('need', '1');
  if (filter.sort !== 'type') params.set('sort', filter.sort);
  if (filter.desc) params.set('desc', '1');
  return params;
}

// '' for no filter, otherwise '?…', to add to /gear or /gear/<id>.
export function filterQuery(filter: GearFilter): string {
  const query = filterParams(filter).toString();
  return query === '' ? '' : `?${query}`;
}

// The gear "Show archived" and "Still need" let through; the type choices are
// made from these.
export function shownItems(items: GearItem[], filter: GearFilter): GearItem[] {
  return items.filter((i) => (filter.showArchived || i.isActive) && i.isNeeded === filter.showNeeded);
}

// What a column sorts by: the main type's name, the brand, or the weight in grams.
// null is a blank (no type, no brand, no weight), which always goes last.
function sortValue(item: GearItem, sort: GearSort): string | number | null {
  if (sort === 'type') return item.typeName;
  if (sort === 'brand') {
    const brand = itemText(item, 'brand').trim();
    return brand === '' ? null : brand;
  }
  return itemWeight(item);
}

function compareValues(a: string | number, b: string | number): number {
  if (typeof a === 'number' && typeof b === 'number') return a - b;
  return String(a).localeCompare(String(b), 'en', { sensitivity: 'base' });
}

// Name descending: the names in reverse, but items with the same name keep
// their id order, like ties on any other column.
function reverseByName(rows: GearItem[]): GearItem[] {
  const groups: GearItem[][] = [];
  for (const item of rows) {
    const last = groups[groups.length - 1];
    if (last !== undefined && last[0].name === item.name) last.push(item);
    else groups.push([item]);
  }
  return groups.reverse().flat();
}

// The rows in the filter's sort. Rows come in the order loadItems() gives
// (by name, then id). Any other column sorts by its value, blanks last in both
// directions, and rows equal on it keep that order, in both directions, so the
// order is always fully decided.
function sortRows(rows: GearItem[], sort: GearSort, desc: boolean): GearItem[] {
  if (sort === 'name') return desc ? reverseByName(rows) : rows;
  const keyed = rows.map((item, index) => ({ item, index, value: sortValue(item, sort) }));
  keyed.sort((a, b) => {
    if (a.value === null || b.value === null) {
      if (a.value === null && b.value === null) return a.index - b.index;
      return a.value === null ? 1 : -1;
    }
    const c = compareValues(a.value, b.value);
    if (c !== 0) return desc ? -c : c;
    return a.index - b.index;
  });
  return keyed.map((k) => k.item);
}

// The rows the list shows: what the filter lets through, in its sort.
export function filterItems(items: GearItem[], filter: GearFilter): GearItem[] {
  const needle = filter.search.trim().toLowerCase();
  const rows = shownItems(items, filter).filter(
    (i) => (filter.typeKeys.length === 0 || itemTypes(i).some((t) => filter.typeKeys.includes(t.key))) && i.name.toLowerCase().includes(needle),
  );
  return sortRows(rows, filter.sort, filter.desc);
}

// Where one item sits in the filtered list: its position (from 1), the total,
// and its neighbours. null when the filter doesn't show it. No wrap-around.
export type GearPage = { position: number; total: number; previousId: number | null; nextId: number | null };

export function pageOf(items: GearItem[], filter: GearFilter, id: number): GearPage | null {
  const rows = filterItems(items, filter);
  const index = rows.findIndex((i) => i.id === id);
  if (index < 0) return null;
  return {
    position: index + 1,
    total: rows.length,
    previousId: index > 0 ? rows[index - 1].id : null,
    nextId: index < rows.length - 1 ? rows[index + 1].id : null,
  };
}

// Rows that are the same thing, folded into one line on My gear (spec
// 2026-12-23): the same name (case and spaces at the ends ignored), the same
// main type and other types (so the line's types are true of all of it), and
// the same needed state, so gear still needed never hides among gear
// the person has. Archived rows fold with active ones.
export type GearGroup = { key: string; items: GearItem[] };

function groupKey(item: GearItem): string {
  return [item.name.trim().toLowerCase(), item.typeKey ?? '', item.otherTypes.map((t) => t.key).sort().join(' '), item.isNeeded ? 'needed' : 'have'].join('\u0000');
}

// The rows filterItems() gives, in groups. Every row with the same key joins
// one group, wherever it sits in the sorted list; the group sits where its
// first row sits, and its rows keep their order. Paging (pageOf) still steps
// through the rows themselves.
export function groupSameName(rows: GearItem[]): GearGroup[] {
  const groups = new Map<string, GearGroup>();
  for (const item of rows) {
    const key = groupKey(item);
    const group = groups.get(key);
    if (group) group.items.push(item);
    else groups.set(key, { key, items: [item] });
  }
  return [...groups.values()];
}
