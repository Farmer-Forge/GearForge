import { failOn } from './errors.ts';
import { allRows } from './paged.ts';
import { supabase } from './supabase.ts';

// The library and the ready-made kits, as an admin changes them (spec
// 2026-12-20, sections 5 and 6). Every change is one gear.admin_* call; the
// kits themselves are read from the library tables, which anyone signed in
// may read, retired rows included. Small kits inside kits are shown, never
// changed: they come from migrations.

const gear = () => supabase.schema('gear');

export type AdminLibraryItem = {
  key: string;
  name: string;
  typeKey: string;
  weightG: number;
  isConsumable: boolean;
  isActive: boolean;
  // How many ready-made kits hold it, and how much gear (everyone's) came from it.
  kitCount: number;
  gearCount: number;
};

export type LibraryItemInput = { name: string; typeKey: string; weightG: number; isConsumable: boolean };

export async function loadAdminLibraryItems(): Promise<AdminLibraryItem[]> {
  const { data, error } = await gear().rpc('admin_list_library_items');
  failOn(error);
  return (data ?? []).map((r) => ({
    key: r.key,
    name: r.name,
    typeKey: r.type_key,
    weightG: Number(r.weight_g),
    isConsumable: r.is_consumable,
    isActive: r.is_active,
    kitCount: r.kit_count,
    gearCount: r.gear_count,
  }));
}

// Returns the new item's key.
export async function addLibraryItem(input: LibraryItemInput): Promise<string> {
  const { data, error } = await gear().rpc('admin_add_library_item', {
    p_name: input.name.trim(),
    p_type_key: input.typeKey,
    p_weight_g: input.weightG,
    p_is_consumable: input.isConsumable,
  });
  failOn(error);
  return data!;
}

export async function updateLibraryItem(key: string, input: LibraryItemInput): Promise<void> {
  const { error } = await gear().rpc('admin_update_library_item', {
    p_key: key,
    p_name: input.name.trim(),
    p_type_key: input.typeKey,
    p_weight_g: input.weightG,
    p_is_consumable: input.isConsumable,
  });
  failOn(error);
}

export async function setLibraryItemActive(key: string, isActive: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_set_library_item_active', { p_key: key, p_is_active: isActive });
  failOn(error);
}

export type AdminKitEntry = { itemKey: string; itemName: string; weightG: number; quantity: number; isWorn: boolean; isItemActive: boolean };

// A ready-made kit with everything an admin sees: its entries in the
// wizard's order, the small kits inside it, and the kits it is inside.
export type AdminKit = {
  key: string;
  name: string;
  description: string;
  groupName: string;
  isAlwaysSeparate: boolean;
  isActive: boolean;
  entries: AdminKitEntry[];
  small: { key: string; name: string; copyName: string; isActive: boolean }[];
  insideOf: { key: string; name: string }[];
};

export type KitInput = { name: string; description: string; groupName: string; isAlwaysSeparate: boolean };

// Whether the wizard offers a kit: it, or one of its active small kits,
// holds an active library item (the same rule as isOffered in library.ts).
export function isKitOffered(kit: AdminKit, all: AdminKit[]): boolean {
  if (!kit.isActive) return false;
  const holds = (k: AdminKit) => k.entries.some((e) => e.isItemActive);
  return holds(kit) || kit.small.some((s) => s.isActive && holds(all.find((k) => k.key === s.key)!));
}

// Every ready-made kit, active and retired, in the wizard's order.
export async function loadAdminKits(): Promise<AdminKit[]> {
  const [kits, entries, members, items] = await Promise.all([
    gear().from('kit_template').select('id, key, name, description, group_name, is_always_separate, is_active').order('sort_order').order('id'),
    allRows((from, to) =>
      gear()
        .from('kit_template_entry')
        .select('kit_template_id, library_item_id, quantity, is_worn')
        .order('kit_template_id')
        .order('sort_order')
        .order('library_item_id')
        .range(from, to),
    ),
    gear()
      .from('kit_template_member')
      .select('parent_kit_template_id, child_kit_template_id, copy_name')
      .order('parent_kit_template_id')
      .order('sort_order')
      .order('child_kit_template_id'),
    allRows((from, to) => gear().from('library_item').select('id, key, name, weight_g, is_active').order('id').range(from, to)),
  ]);
  failOn(kits.error);
  failOn(members.error);
  const itemById = new Map(items.map((i) => [i.id, i]));
  const byId = new Map<number, AdminKit>();
  for (const k of kits.data ?? []) {
    byId.set(k.id, {
      key: k.key,
      name: k.name,
      description: k.description,
      groupName: k.group_name,
      isAlwaysSeparate: k.is_always_separate,
      isActive: k.is_active,
      entries: [],
      small: [],
      insideOf: [],
    });
  }
  for (const e of entries) {
    const item = itemById.get(e.library_item_id);
    if (item)
      byId.get(e.kit_template_id)?.entries.push({
        itemKey: item.key,
        itemName: item.name,
        weightG: Number(item.weight_g),
        quantity: e.quantity,
        isWorn: e.is_worn,
        isItemActive: item.is_active,
      });
  }
  for (const m of members.data ?? []) {
    const parent = byId.get(m.parent_kit_template_id);
    const child = byId.get(m.child_kit_template_id);
    if (!parent || !child) continue;
    parent.small.push({ key: child.key, name: child.name, copyName: m.copy_name, isActive: child.isActive });
    child.insideOf.push({ key: parent.key, name: parent.name });
  }
  return [...byId.values()];
}

// Returns the new kit's key.
export async function addKit(input: KitInput): Promise<string> {
  const { data, error } = await gear().rpc('admin_add_kit_template', {
    p_name: input.name.trim(),
    p_description: input.description.trim(),
    p_group_name: input.groupName.trim(),
    p_is_always_separate: input.isAlwaysSeparate,
  });
  failOn(error);
  return data!;
}

export async function updateKit(key: string, input: KitInput): Promise<void> {
  const { error } = await gear().rpc('admin_update_kit_template', {
    p_key: key,
    p_name: input.name.trim(),
    p_description: input.description.trim(),
    p_group_name: input.groupName.trim(),
    p_is_always_separate: input.isAlwaysSeparate,
  });
  failOn(error);
}

export async function setKitActive(key: string, isActive: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_set_kit_template_active', { p_key: key, p_is_active: isActive });
  failOn(error);
}

export async function addKitEntry(kitKey: string, itemKey: string, quantity: number, isWorn: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_add_kit_entry', { p_kit_key: kitKey, p_item_key: itemKey, p_quantity: quantity, p_is_worn: isWorn });
  failOn(error);
}

export async function updateKitEntry(kitKey: string, itemKey: string, quantity: number, isWorn: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_update_kit_entry', { p_kit_key: kitKey, p_item_key: itemKey, p_quantity: quantity, p_is_worn: isWorn });
  failOn(error);
}

export async function removeKitEntry(kitKey: string, itemKey: string): Promise<void> {
  const { error } = await gear().rpc('admin_remove_kit_entry', { p_kit_key: kitKey, p_item_key: itemKey });
  failOn(error);
}

export async function moveKitEntry(kitKey: string, itemKey: string, isUp: boolean): Promise<void> {
  const { error } = await gear().rpc('admin_move_kit_entry', { p_kit_key: kitKey, p_item_key: itemKey, p_is_up: isUp });
  failOn(error);
}
