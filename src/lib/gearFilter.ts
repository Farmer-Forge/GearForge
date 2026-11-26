import type { GearItem } from './items.ts';

// The gear list's filter (spec 2026-11-21, section 3): a type chip, the name
// search and "Show archived". It lives in the address (?type=tent&q=pad&
// archived=1), so an item's page can page through exactly the list the
// person came from, in the same order. No filter means all active gear.
export type GearFilter = { typeKey: string | null; search: string; showArchived: boolean };

export function readFilter(params: URLSearchParams): GearFilter {
  const typeKey = params.get('type');
  return {
    typeKey: typeKey === null || typeKey === '' ? null : typeKey,
    search: params.get('q') ?? '',
    showArchived: params.get('archived') === '1',
  };
}

export function filterParams(filter: GearFilter): URLSearchParams {
  const params = new URLSearchParams();
  if (filter.typeKey !== null) params.set('type', filter.typeKey);
  if (filter.search !== '') params.set('q', filter.search);
  if (filter.showArchived) params.set('archived', '1');
  return params;
}

// '' for no filter, otherwise '?…', to add to /gear or /gear/<id>.
export function filterQuery(filter: GearFilter): string {
  const query = filterParams(filter).toString();
  return query === '' ? '' : `?${query}`;
}

// The gear "Show archived" lets through; the type chips are made from these.
export function shownItems(items: GearItem[], filter: GearFilter): GearItem[] {
  return items.filter((i) => filter.showArchived || i.isActive);
}

// The rows the list shows, in the order loadItems() gives (by name, then id).
export function filterItems(items: GearItem[], filter: GearFilter): GearItem[] {
  const needle = filter.search.trim().toLowerCase();
  return shownItems(items, filter).filter(
    (i) => (filter.typeKey === null || i.typeKey === filter.typeKey) && i.name.toLowerCase().includes(needle),
  );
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
