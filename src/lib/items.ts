import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary, type TypeDef } from './vocabulary.ts';

// A piece of gear and its trait values, keyed by trait key (weight is grams).
export type TraitValue = string | number | boolean;
export type GearItem = {
  id: number;
  name: string;
  isActive: boolean;
  typeId: number | null;
  typeKey: string | null;
  typeName: string | null;
  values: Record<string, TraitValue>;
};

// What the add and edit form saves: the name, the type, a value for each of
// the type's traits (null or '' means none), and its location (null: none).
export type ItemDraft = {
  name: string;
  type: TypeDef;
  values: Record<string, TraitValue | null>;
  locationId: number | null;
};

const ITEM_COLUMNS =
  'id, name, is_active, item_type(is_primary, type(id, key, name)), item_trait(value_text, value_num, value_bool, value_date, trait(key))';

type ItemRow = {
  id: number;
  name: string;
  is_active: boolean;
  item_type: { is_primary: boolean; type: { id: number; key: string; name: string } | null }[];
  item_trait: {
    value_text: string | null;
    value_num: number | null;
    value_bool: boolean | null;
    value_date: string | null;
    trait: { key: string } | null;
  }[];
};

function toGearItem(row: ItemRow): GearItem {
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
    values,
  };
}

export function itemWeight(item: GearItem): number | null {
  return typeof item.values.weight === 'number' ? item.values.weight : null;
}

export function itemText(item: GearItem, key: string): string {
  const value = item.values[key];
  return typeof value === 'string' ? value : '';
}

export function isConsumable(item: GearItem): boolean {
  return item.values.consumable === true;
}

// Every item of the person's household, by name, then by id, so two items
// with the same name always come in the same order (paging relies on it).
export async function loadItems(): Promise<GearItem[]> {
  const { data, error } = await supabase.schema('forge').from('item').select(ITEM_COLUMNS).order('name').order('id');
  failOn(error);
  return ((data ?? []) as ItemRow[]).map(toGearItem);
}

export async function loadItem(id: number): Promise<GearItem | null> {
  const { data, error } = await supabase.schema('forge').from('item').select(ITEM_COLUMNS).eq('id', id).maybeSingle();
  failOn(error);
  return data ? toGearItem(data as ItemRow) : null;
}

// The draft's values for the traits its type offers, without empty ones.
function draftValues(draft: ItemDraft): Record<string, TraitValue> {
  const values: Record<string, TraitValue> = {};
  for (const trait of draft.type.traits) {
    const value = draft.values[trait.key];
    if (value !== null && value !== undefined && value !== '') values[trait.key] = value;
  }
  return values;
}

// p_location_id: null means no location. The generated types say number,
// because a Postgres argument can't be marked not null.
// One call, one transaction: gear.save_item_with_location writes the name,
// the primary type and every trait value together (through gear.save_item),
// then the item's one location, under the caller's row level security (a
// false boolean is stored as no row). A new item goes to the person's default
// household.
export async function createItem(draft: ItemDraft): Promise<number> {
  const { data, error } = await supabase.schema('gear').rpc('save_item_with_location', {
    p_name: draft.name.trim(),
    p_type_key: draft.type.key,
    p_values: draftValues(draft),
    p_location_id: draft.locationId as number,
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
  });
  failOn(error);
}

export async function setItemArchived(id: number, isArchived: boolean): Promise<void> {
  const { error } = await supabase.schema('forge').from('item').update({ is_active: !isArchived }).eq('id', id);
  failOn(error);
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
