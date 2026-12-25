import { errorCode, failOn } from './errors.ts';
import { allRows } from './paged.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary, traitsOf, type TypeDef } from './vocabulary.ts';

// A piece of gear and its trait values, keyed by trait key (weight is grams).
export type TraitValue = string | number | boolean;
export type ItemType = { id: number; key: string; name: string };
export type GearItem = {
  id: number;
  name: string;
  isActive: boolean;
  // Its main type, and the others it is also of, by name (spec 2026-12-25).
  typeId: number | null;
  typeKey: string | null;
  typeName: string | null;
  otherTypes: ItemType[];
  values: Record<string, TraitValue>;
  householdId: number;
  // True when the person belongs to the item's household. Gear that reaches them
  // through a shared kit is someone else's: they can look at it, not change it.
  isMember: boolean;
  // The library item it came from or stands in for (spec 2026-12-15); null for
  // gear typed in by hand.
  source: ItemSource | null;
  // True while the person still needs it: it is never ticked or in a total.
  isNeeded: boolean;
};

// isSeparate: it belongs to one kit, such as a first aid kit's bandages, so no
// other kit offers to share it.
export type ItemSource = { key: string; name: string; weightG: number; isSeparate: boolean };

// What the add and edit form saves: the name, the main type and the others, a
// value for each of their traits (null or '' means none), and its location
// (null: none).
export type ItemDraft = {
  name: string;
  type: TypeDef;
  otherTypes: TypeDef[];
  values: Record<string, TraitValue | null>;
  locationId: number | null;
  // The library item a new item comes from, if any; an existing one keeps its own.
  libraryKey?: string | null;
};

const ITEM_COLUMNS =
  'id, name, is_active, household_id, item_type(is_primary, type(id, key, name)), item_trait(value_text, value_num, value_bool, value_date, trait(key))';

type ItemRow = {
  id: number;
  name: string;
  is_active: boolean;
  household_id: number;
  item_type: { is_primary: boolean; type: ItemType | null }[];
  item_trait: {
    value_text: string | null;
    value_num: number | null;
    value_bool: boolean | null;
    value_date: string | null;
    trait: { key: string } | null;
  }[];
};

type SourceRow = { item_id: number; is_separate: boolean; library_item: { key: string; name: string; weight_g: number } | null };

const SOURCE_COLUMNS = 'item_id, is_separate, library_item(key, name, weight_g)';

function toGearItem(row: ItemRow, source: SourceRow | undefined, isNeeded: boolean, isMember: boolean): GearItem {
  const primary = row.item_type.find((t) => t.is_primary)?.type ?? null;
  const values: Record<string, TraitValue> = {};
  for (const v of row.item_trait) {
    const value = v.value_text ?? v.value_num ?? v.value_bool ?? v.value_date;
    if (v.trait && value !== null) values[v.trait.key] = value;
  }
  return {
    id: row.id,
    name: row.name,
    isActive: row.is_active,
    typeId: primary?.id ?? null,
    typeKey: primary?.key ?? null,
    typeName: primary?.name ?? null,
    otherTypes: row.item_type
      .flatMap((t) => (t.type && !t.is_primary ? [t.type] : []))
      .sort((a, b) => a.name.localeCompare(b.name) || a.id - b.id),
    values,
    householdId: row.household_id,
    isMember,
    source: source?.library_item
      ? {
          key: source.library_item.key,
          name: source.library_item.name,
          weightG: Number(source.library_item.weight_g),
          isSeparate: source.is_separate,
        }
      : null,
    isNeeded,
  };
}

// Every type the item is of, the main one first.
export function itemTypes(item: GearItem): ItemType[] {
  const main = item.typeId !== null && item.typeKey !== null && item.typeName !== null ? [{ id: item.typeId, key: item.typeKey, name: item.typeName }] : [];
  return [...main, ...item.otherTypes];
}

// The weight rule (spec 2026-12-15, section 6), the same as in
// gear.list_contents: the person's own weight, else the library item's typical
// weight, else none.
export function itemWeight(item: GearItem): number | null {
  return typeof item.values.weight === 'number' ? item.values.weight : (item.source?.weightG ?? null);
}

export function hasTypicalWeight(item: GearItem): boolean {
  return typeof item.values.weight !== 'number' && item.source !== null;
}

export function itemText(item: GearItem, key: string): string {
  const value = item.values[key];
  return typeof value === 'string' ? value : '';
}

export function isConsumable(item: GearItem): boolean {
  return item.values.consumable === true;
}

// The households the person belongs to: row level security returns only those
// households' membership rows.
async function loadMyHouseholds(): Promise<Set<number>> {
  const rows = await allRows((from, to) =>
    supabase.schema('forge').from('household_member').select('household_id, profile_id').order('household_id').order('profile_id').range(from, to),
  );
  return new Set(rows.map((r) => r.household_id));
}

// Every item of the person's household, and any shared with them, by name, then by id, so two items
// with the same name always come in the same order (paging relies on it).
// Its library items and needs are in the gear schema, which one request can't
// read together with forge, so they are fetched beside it.
export async function loadItems(): Promise<GearItem[]> {
  const gear = supabase.schema('gear');
  const [items, sources, needs, mine] = await Promise.all([
    allRows((from, to) => supabase.schema('forge').from('item').select(ITEM_COLUMNS).order('name').order('id').range(from, to)),
    allRows((from, to) => gear.from('item_source').select(SOURCE_COLUMNS).order('item_id').range(from, to)),
    allRows((from, to) => gear.from('item_need').select('item_id').order('item_id').range(from, to)),
    loadMyHouseholds(),
  ]);
  const sourceOf = new Map((sources as SourceRow[]).map((s) => [s.item_id, s]));
  const needed = new Set(needs.map((n) => n.item_id));
  return (items as ItemRow[]).map((row) => toGearItem(row, sourceOf.get(row.id), needed.has(row.id), mine.has(row.household_id)));
}

export async function loadItem(id: number): Promise<GearItem | null> {
  const gear = supabase.schema('gear');
  const [item, source, need, mine] = await Promise.all([
    supabase.schema('forge').from('item').select(ITEM_COLUMNS).eq('id', id).maybeSingle(),
    gear.from('item_source').select(SOURCE_COLUMNS).eq('item_id', id).maybeSingle(),
    gear.from('item_need').select('item_id').eq('item_id', id).maybeSingle(),
    loadMyHouseholds(),
  ]);
  failOn(item.error);
  failOn(source.error);
  failOn(need.error);
  if (!item.data) return null;
  const row = item.data as ItemRow;
  return toGearItem(row, (source.data as SourceRow | null) ?? undefined, need.data !== null, mine.has(row.household_id));
}

// The draft's values for the traits its types offer, without empty ones.
function draftValues(draft: ItemDraft): Record<string, TraitValue> {
  const values: Record<string, TraitValue> = {};
  for (const trait of traitsOf([draft.type, ...draft.otherTypes])) {
    const value = draft.values[trait.key];
    if (value !== null && value !== undefined && value !== '') values[trait.key] = value;
  }
  return values;
}

// p_location_id: null means no location. The generated types say number,
// because a Postgres argument can't be marked not null.
// One call, one transaction: gear.save_item_with_location writes the name,
// all its types and every trait value together (through gear.save_item),
// then the item's one location, under the caller's row level security (a
// false boolean is stored as no row). A new item goes to the person's default
// household.
export async function createItem(draft: ItemDraft): Promise<number> {
  const { data, error } = await supabase.schema('gear').rpc('save_item_with_location', {
    p_name: draft.name.trim(),
    p_type_key: draft.type.key,
    p_values: draftValues(draft),
    p_location_id: draft.locationId as number,
    p_library_item: draft.libraryKey ?? undefined,
    p_other_type_keys: draft.otherTypes.map((t) => t.key),
  });
  failOn(error);
  return data!;
}

export async function updateItem(item: GearItem, draft: ItemDraft): Promise<void> {
  const { error } = await supabase.schema('gear').rpc('save_item_with_location', {
    p_name: draft.name.trim(),
    p_type_key: draft.type.key,
    p_values: draftValues(draft),
    p_location_id: draft.locationId as number,
    p_item_id: item.id,
    p_other_type_keys: draft.otherTypes.map((t) => t.key),
  });
  failOn(error);
}

export async function setItemArchived(id: number, isArchived: boolean): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').update({ is_active: !isArchived }).eq('id', id);
  failOn(error);
}

// Got it (false), or Mark as still needed (true). Either way the database
// takes its ticks off every list, so it starts unticked. Doing it twice, from
// two tabs, is no error: it is already so.
export async function setItemNeeded(id: number, isNeeded: boolean): Promise<void> {
  const table = supabase.schema('gear').from('item_need');
  const { error } = isNeeded ? await table.insert({ item_id: id }) : await table.delete().eq('item_id', id);
  try {
    failOn(error);
  } catch (err) {
    if (!(isNeeded && errorCode(err) === '23505')) throw err;
  }
}

// How many kits and trips list the item directly (for the delete dialog).
// Only kits and trips: the item's location is an item_collection row too.
export async function countItemEntries(id: number): Promise<number> {
  const vocabulary = await loadVocabulary();
  const { count, error } = await supabase
    .schema('forge')
    .from('item_collection')
    .select('item_id, collection!inner(collection_type_id)', { count: 'exact', head: true })
    .eq('item_id', id)
    .in('collection.collection_type_id', [vocabulary.listTypeIds.kit, vocabulary.listTypeIds.trip]);
  failOn(error);
  return count ?? 0;
}

// Deleting an item removes it from every kit and trip; the lists survive.
export async function deleteItem(id: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').delete().eq('id', id);
  failOn(error);
}
