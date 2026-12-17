import { failOn } from './errors.ts';
import { allRows } from './paged.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary, traitId, type ListKind } from './vocabulary.ts';

// Kits and trips are ForgeDB collections of the kit and trip types. What a
// list holds, and its weights, come from gear.list_contents and
// gear.list_weight, so the totals always match the rows shown.

// Every figure but the last two is over the gear the person has (spec
// 2026-12-15): neededCount and neededG are what they still need, and
// typicalCount is how many of the weights counted are the library's.
export type ListWeight = {
  totalG: number;
  baseG: number;
  wornG: number;
  consumableG: number;
  itemCount: number;
  checkedCount: number;
  unweighedCount: number;
  typicalCount: number;
  neededCount: number;
  neededG: number;
};

export type ContentRow = {
  itemId: number;
  itemName: string;
  typeKey: string | null;
  viaId: number;
  path: string;
  quantity: number;
  weightG: number | null;
  lineWeightG: number | null;
  isWorn: boolean;
  isConsumable: boolean;
  checkedAt: string | null;
  isTypicalWeight: boolean;
  isNeeded: boolean;
};

export type ListRef = { id: number; name: string; isActive: boolean };
export type ListSummary = ListRef & { weight: ListWeight | null };

export type ListDetail = ListRef & {
  kind: ListKind;
  rows: ContentRow[];
  weight: ListWeight;
  childKits: ListRef[];
};

// The rows under one heading: the list's own entries, or one kit's.
export type ContentGroup = {
  viaId: number;
  title: string;
  isOwn: boolean;
  isDirectKit: boolean;
  rows: ContentRow[];
};

const ZERO: ListWeight = {
  totalG: 0,
  baseG: 0,
  wornG: 0,
  consumableG: 0,
  itemCount: 0,
  checkedCount: 0,
  unweighedCount: 0,
  typicalCount: 0,
  neededCount: 0,
  neededG: 0,
};

async function loadWeight(id: number): Promise<ListWeight | null> {
  const { data, error } = await supabase.schema('gear').rpc('list_weight', { p_collection_id: id });
  failOn(error);
  const row = data?.[0];
  if (!row) return null;
  return {
    totalG: Number(row.total_g),
    baseG: Number(row.base_g),
    wornG: Number(row.worn_g),
    consumableG: Number(row.consumable_g),
    itemCount: row.item_count,
    checkedCount: row.checked_count,
    unweighedCount: row.unweighed_count,
    typicalCount: row.typical_count,
    neededCount: row.needed_count,
    neededG: Number(row.needed_g),
  };
}

async function loadRows(id: number): Promise<ContentRow[]> {
  const { data, error } = await supabase.schema('gear').rpc('list_contents', { p_collection_id: id });
  failOn(error);
  // The generated types can't see which columns may be null; these can.
  return (data ?? []).map((r) => ({
    itemId: r.item_id,
    itemName: r.item_name,
    typeKey: (r.type_key as string | null) ?? null,
    viaId: r.via_collection_id,
    path: r.path,
    quantity: r.quantity,
    weightG: (r.weight_g as number | null) === null ? null : Number(r.weight_g),
    lineWeightG: (r.line_weight_g as number | null) === null ? null : Number(r.line_weight_g),
    isWorn: r.is_worn,
    isConsumable: r.is_consumable,
    checkedAt: (r.checked_at as string | null) ?? null,
    isTypicalWeight: r.is_typical_weight,
    isNeeded: r.is_needed,
  }));
}

// The person's kits or trips by name (no weights): for pickers.
export async function loadListRefs(kind: ListKind): Promise<ListRef[]> {
  const vocabulary = await loadVocabulary();
  const { data, error } = await supabase
    .schema('forge')
    .from('collection')
    .select('id, name, is_active')
    .eq('collection_type_id', vocabulary.listTypeIds[kind])
    .order('name');
  failOn(error);
  return (data ?? []).map((c) => ({ id: c.id, name: c.name, isActive: c.is_active }));
}

// The person's active kits as a picker shows them: each one, then the kits
// inside it. A kit inside another isn't also listed at the top, but one inside
// two kits is listed under both.
export type KitChoice = { id: number; name: string; depth: number; parentId: number | null };

export async function loadKitChoices(): Promise<KitChoice[]> {
  const kits = (await loadListRefs('kit')).filter((k) => k.isActive);
  const links = await allRows((from, to) =>
    supabase
      .schema('forge')
      .from('collection_member')
      .select('parent_collection_id, child_collection_id')
      .order('parent_collection_id')
      .order('child_collection_id')
      .range(from, to),
  );
  const ids = new Set(kits.map((k) => k.id));
  const inside = links.filter((l) => ids.has(l.parent_collection_id) && ids.has(l.child_collection_id));
  const nested = new Set(inside.map((l) => l.child_collection_id));
  const choices: KitChoice[] = [];
  function add(kit: ListRef, depth: number, parentId: number | null) {
    choices.push({ id: kit.id, name: kit.name, depth, parentId });
    const children = new Set(inside.filter((l) => l.parent_collection_id === kit.id).map((l) => l.child_collection_id));
    for (const child of kits) if (children.has(child.id)) add(child, depth + 1, kit.id);
  }
  // ForgeDB refuses a kit inside itself, so this always ends.
  for (const kit of kits) if (!nested.has(kit.id)) add(kit, 0, null);
  return choices;
}

// The active kits each item is in directly, by name: for gear that is told
// apart by its kit, such as three sets of bandages.
export async function loadKitNames(): Promise<Map<number, string[]>> {
  const vocabulary = await loadVocabulary();
  const rows = await allRows((from, to) =>
    supabase
      .schema('forge')
      .from('item_collection')
      .select('item_id, collection_id, collection!inner(name, is_active, collection_type_id)')
      .eq('collection.collection_type_id', vocabulary.listTypeIds.kit)
      .eq('collection.is_active', true)
      .order('item_id')
      .order('collection_id')
      .range(from, to),
  );
  const names = new Map<number, string[]>();
  for (const row of rows) names.set(row.item_id, [...(names.get(row.item_id) ?? []), row.collection.name]);
  for (const list of names.values()) list.sort((a, b) => a.localeCompare(b));
  return names;
}

// The person's kits or trips, each with its weights.
export async function loadLists(kind: ListKind): Promise<ListSummary[]> {
  const refs = await loadListRefs(kind);
  const weights = await Promise.all(refs.map((r) => loadWeight(r.id)));
  return refs.map((r, i) => ({ ...r, weight: weights[i] ?? null }));
}

// One kit or trip, or null when there is no such list of that kind (or it
// belongs to someone else: row level security hides it).
export async function loadList(id: number, kind: ListKind): Promise<ListDetail | null> {
  const vocabulary = await loadVocabulary();
  const forge = supabase.schema('forge');
  const found = await forge
    .from('collection')
    .select('id, name, is_active')
    .eq('id', id)
    .eq('collection_type_id', vocabulary.listTypeIds[kind])
    .maybeSingle();
  failOn(found.error);
  if (!found.data) return null;

  const [rows, weight, members] = await Promise.all([
    loadRows(id),
    loadWeight(id),
    forge.from('collection_member').select('child_collection_id').eq('parent_collection_id', id),
  ]);
  failOn(members.error);
  const childIds = (members.data ?? []).map((m) => m.child_collection_id);
  let childKits: ListRef[] = [];
  if (childIds.length > 0) {
    const kids = await forge.from('collection').select('id, name, is_active').in('id', childIds).order('name');
    failOn(kids.error);
    childKits = (kids.data ?? []).map((c) => ({ id: c.id, name: c.name, isActive: c.is_active }));
  }
  return {
    id: found.data.id,
    name: found.data.name,
    isActive: found.data.is_active,
    kind,
    rows,
    weight: weight ?? ZERO,
    childKits,
  };
}

// Rows grouped under the list they sit in directly (spec section 7): the
// list's own entries, then each kit's, by name. A kit placed straight on this
// list gets a heading even while it is empty, so it can be removed.
export function groupRows(detail: ListDetail, ownTitle: string, ownFirst: boolean): ContentGroup[] {
  const byVia = new Map<number, ContentRow[]>();
  for (const row of detail.rows) byVia.set(row.viaId, [...(byVia.get(row.viaId) ?? []), row]);
  const direct = new Set(detail.childKits.map((k) => k.id));
  const kitGroups: ContentGroup[] = [];
  for (const [viaId, rows] of byVia) {
    if (viaId === detail.id) continue;
    kitGroups.push({ viaId, title: rows[0]?.path ?? '', isOwn: false, isDirectKit: direct.has(viaId), rows });
  }
  for (const kit of detail.childKits) {
    if (!byVia.has(kit.id)) kitGroups.push({ viaId: kit.id, title: kit.name, isOwn: false, isDirectKit: true, rows: [] });
  }
  kitGroups.sort((a, b) => a.title.localeCompare(b.title));
  for (const g of kitGroups) g.rows.sort((a, b) => a.itemName.localeCompare(b.itemName));
  const own: ContentGroup = {
    viaId: detail.id,
    title: ownTitle,
    isOwn: true,
    isDirectKit: false,
    rows: [...(byVia.get(detail.id) ?? [])].sort((a, b) => a.itemName.localeCompare(b.itemName)),
  };
  const groups = own.rows.length > 0 ? [own] : [];
  return ownFirst ? [...groups, ...kitGroups] : [...kitGroups, ...groups];
}

export async function createList(kind: ListKind, name: string): Promise<number> {
  const vocabulary = await loadVocabulary();
  const { data, error } = await supabase
    .schema('forge')
    .from('collection')
    .insert({ collection_type_id: vocabulary.listTypeIds[kind], name: name.trim() })
    .select('id')
    .single();
  failOn(error);
  return data!.id;
}

export async function renameList(id: number, name: string): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection').update({ name: name.trim() }).eq('id', id);
  failOn(error);
}

export async function setListArchived(id: number, isArchived: boolean): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection').update({ is_active: !isArchived }).eq('id', id);
  failOn(error);
}

// How many lists hold this kit directly (for the delete dialog).
export async function countKitUses(id: number): Promise<number> {
  const { count, error } = await supabase
    .schema('forge')
    .from('collection_member')
    .select('parent_collection_id', { count: 'exact', head: true })
    .eq('child_collection_id', id);
  failOn(error);
  return count ?? 0;
}

// Deleting a list removes its entries and links; the gear and kits survive.
export async function deleteList(id: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection').delete().eq('id', id);
  failOn(error);
}

// Put an item straight on a list. On a trip this overrides the same item's
// entry in any of the trip's kits (ForgeDB's shortest route).
export async function addEntry(listId: number, itemId: number, quantity: number, isWorn: boolean): Promise<void> {
  const forge = supabase.schema('forge');
  const added = await forge.from('item_collection').insert({ item_id: itemId, collection_id: listId, quantity });
  failOn(added.error);
  if (isWorn) await setWorn(listId, itemId, true);
}

// Worn is a list entry trait: a row means worn, no row means not worn. Insert
// or delete, never an upsert (the key columns have no update grant).
async function setWorn(listId: number, itemId: number, isWorn: boolean): Promise<void> {
  const vocabulary = await loadVocabulary();
  const worn = traitId(vocabulary, 'worn');
  const table = supabase.schema('forge').from('item_collection_trait');
  const { error } = isWorn
    ? await table.insert({ item_id: itemId, collection_id: listId, trait_id: worn, value_bool: true })
    : await table.delete().eq('item_id', itemId).eq('collection_id', listId).eq('trait_id', worn);
  failOn(error);
}

export async function updateEntry(listId: number, row: ContentRow, quantity: number, isWorn: boolean): Promise<void> {
  if (quantity !== row.quantity) {
    const { error } = await supabase
      .schema('forge')
      .from('item_collection')
      .update({ quantity })
      .eq('item_id', row.itemId)
      .eq('collection_id', listId);
    failOn(error);
  }
  if (isWorn !== row.isWorn) await setWorn(listId, row.itemId, isWorn);
}

// Removing an entry removes its worn setting with it (cascade); the item stays.
export async function removeEntry(listId: number, itemId: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('item_collection').delete().eq('item_id', itemId).eq('collection_id', listId);
  failOn(error);
}

// A kit inside this list. ForgeDB refuses a kit that would end up inside
// itself (23514).
export async function addKit(listId: number, kitId: number): Promise<void> {
  const { error } = await supabase.schema('forge').from('collection_member').insert({ parent_collection_id: listId, child_collection_id: kitId });
  failOn(error);
}

// Makes a new trip's kits exactly these. It looks at what is there first, so
// a try whose answer was lost can be made again.
export async function saveKits(listId: number, kitIds: number[]): Promise<void> {
  const members = () => supabase.schema('forge').from('collection_member');
  const current = await members().select('child_collection_id').eq('parent_collection_id', listId);
  failOn(current.error);
  const there = (current.data ?? []).map((r) => r.child_collection_id);
  const missing = kitIds.filter((id) => !there.includes(id));
  if (missing.length > 0) {
    const { error } = await members().insert(missing.map((kitId) => ({ parent_collection_id: listId, child_collection_id: kitId })));
    failOn(error);
  }
  const extra = there.filter((id) => !kitIds.includes(id));
  if (extra.length > 0) {
    const { error } = await members().delete().eq('parent_collection_id', listId).in('child_collection_id', extra);
    failOn(error);
  }
}

export async function removeKit(listId: number, kitId: number): Promise<void> {
  const { error } = await supabase
    .schema('forge')
    .from('collection_member')
    .delete()
    .eq('parent_collection_id', listId)
    .eq('child_collection_id', kitId);
  failOn(error);
}
