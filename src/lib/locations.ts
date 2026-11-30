import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary } from './vocabulary.ts';

// Storage locations (spec 2026-11-28): Garage, then Shelf 2 inside it, then
// Blue bin. A location is a collection of the location type; an item's
// location is its one link to a location. Writes go through
// gear.save_location (add, rename, move); a delete is a plain delete, after
// which ForgeDB moves the locations inside it up a level and its gear keeps
// no location.
export type Location = {
  id: number;
  name: string;
  parentId: number | null;
  path: string; // "Garage › Shelf 2 › Blue bin"
  depth: number; // 0 at the top level
  itemIds: number[];
};

export type Locations = {
  // Every location in tree order: each one, then the locations inside it, by name.
  list: Location[];
  byId: Map<number, Location>;
  // Each item's location (the lowest id, if a crafted call ever gave it two).
  ofItem: Map<number, number>;
};

export const PATH_SEPARATOR = ' › ';

const byName = (a: { name: string }, b: { name: string }) => a.name.localeCompare(b.name, 'en', { sensitivity: 'base' });

export async function loadLocations(): Promise<Locations> {
  const vocabulary = await loadVocabulary();
  const { data, error } = await supabase
    .schema('forge')
    .from('collection')
    .select('id, name, parent_collection_id, item_collection(item_id)')
    .eq('collection_type_id', vocabulary.locationTypeId)
    .order('id');
  failOn(error);
  const rows = data ?? [];
  const ids = new Set(rows.map((r) => r.id));
  const children = new Map<number | null, typeof rows>();
  for (const r of rows) {
    // A parent that isn't a visible location reads as the top level.
    const parent = r.parent_collection_id !== null && ids.has(r.parent_collection_id) ? r.parent_collection_id : null;
    children.set(parent, [...(children.get(parent) ?? []), r]);
  }
  const list: Location[] = [];
  const seen = new Set<number>();
  function walk(parentId: number | null, prefix: string, depth: number) {
    for (const r of [...(children.get(parentId) ?? [])].sort(byName)) {
      if (seen.has(r.id)) continue;
      seen.add(r.id);
      const path = prefix === '' ? r.name : `${prefix}${PATH_SEPARATOR}${r.name}`;
      list.push({ id: r.id, name: r.name, parentId, path, depth, itemIds: r.item_collection.map((ic) => ic.item_id) });
      walk(r.id, path, depth + 1);
    }
  }
  walk(null, '', 0);
  const ofItem = new Map<number, number>();
  for (const l of [...list].sort((a, b) => a.id - b.id)) {
    for (const itemId of l.itemIds) if (!ofItem.has(itemId)) ofItem.set(itemId, l.id);
  }
  return { list, byId: new Map(list.map((l) => [l.id, l])), ofItem };
}

// Every location by path, for a picker.
export function locationOptions(locations: Locations): { value: string; label: string }[] {
  return [...locations.list]
    .sort((a, b) => a.path.localeCompare(b.path, 'en', { sensitivity: 'base' }))
    .map((l) => ({ value: String(l.id), label: l.path }));
}

// The location and every location inside it (a location can't move into these).
export function locationAndInside(locations: Locations, id: number): Set<number> {
  const out = new Set<number>([id]);
  for (const l of locations.list) if (l.parentId !== null && out.has(l.parentId)) out.add(l.id);
  return out;
}

export function itemLocationPath(locations: Locations, itemId: number): string | null {
  const id = locations.ofItem.get(itemId);
  return id === undefined ? null : (locations.byId.get(id)?.path ?? null);
}

export async function addLocation(name: string, parentId: number | null): Promise<number> {
  const { data, error } = await supabase
    .schema('gear')
    .rpc('save_location', { p_name: name.trim(), p_parent_id: parentId ?? undefined });
  failOn(error);
  return data!;
}

// A rename or a move: gear.save_location takes the name and the parent together.
// No parent (top level) is sent as no argument, which the function reads as null.
export async function saveLocation(location: Location, name: string, parentId: number | null): Promise<void> {
  const { error } = await supabase
    .schema('gear')
    .rpc('save_location', { p_name: name.trim(), p_parent_id: parentId ?? undefined, p_location_id: location.id });
  failOn(error);
}

export async function deleteLocation(id: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection').delete().eq('id', id);
  failOn(error);
}
