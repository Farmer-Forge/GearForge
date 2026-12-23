import { failOn } from './errors.ts';
import { allRows } from './paged.ts';
import { supabase } from './supabase.ts';

// The gear library (spec 2026-12-15): generic gear with typical weights, and
// the ready-made kits people copy. The same for everyone; only active rows are
// read, because a retired one is never offered again.
export type LibraryItem = {
  id: number;
  key: string;
  name: string;
  typeId: number;
  weightG: number;
  isConsumable: boolean;
};

export type TemplateEntry = { item: LibraryItem; quantity: number; isWorn: boolean };

// A ready-made kit. small: the small kits inside it, each with the name its
// copy gets. isAlwaysSeparate: its copy never shares gear with another kit.
export type KitTemplate = {
  key: string;
  name: string;
  description: string;
  groupName: string;
  isAlwaysSeparate: boolean;
  entries: TemplateEntry[];
  small: { template: KitTemplate; copyName: string }[];
};

export type Library = { items: LibraryItem[]; byKey: Map<string, LibraryItem>; templates: KitTemplate[] };

export async function loadLibraryItems(): Promise<LibraryItem[]> {
  const rows = await allRows((from, to) =>
    supabase
      .schema('gear')
      .from('library_item')
      .select('id, key, name, type_id, weight_g, is_consumable')
      .eq('is_active', true)
      .order('name')
      .order('id')
      .range(from, to),
  );
  return rows.map((r) => ({
    id: r.id,
    key: r.key,
    name: r.name,
    typeId: r.type_id,
    weightG: Number(r.weight_g),
    isConsumable: r.is_consumable,
  }));
}

export async function loadLibrary(): Promise<Library> {
  const gear = supabase.schema('gear');
  const [items, kits, entries, members] = await Promise.all([
    loadLibraryItems(),
    gear.from('kit_template').select('id, key, name, description, group_name, is_always_separate').eq('is_active', true).order('sort_order').order('id'),
    allRows((from, to) =>
      gear
        .from('kit_template_entry')
        .select('kit_template_id, library_item_id, quantity, is_worn')
        .order('kit_template_id')
        .order('sort_order')
        .order('library_item_id')
        .range(from, to),
    ),
    gear
      .from('kit_template_member')
      .select('parent_kit_template_id, child_kit_template_id, copy_name')
      .order('parent_kit_template_id')
      .order('sort_order')
      .order('child_kit_template_id'),
  ]);
  failOn(kits.error);
  failOn(members.error);

  const itemById = new Map(items.map((i) => [i.id, i]));
  const templateById = new Map<number, KitTemplate>();
  for (const k of kits.data ?? []) {
    templateById.set(k.id, {
      key: k.key,
      name: k.name,
      description: k.description,
      groupName: k.group_name,
      isAlwaysSeparate: k.is_always_separate,
      entries: [],
      small: [],
    });
  }
  for (const e of entries) {
    const item = itemById.get(e.library_item_id);
    if (item) templateById.get(e.kit_template_id)?.entries.push({ item, quantity: e.quantity, isWorn: e.is_worn });
  }
  for (const m of members.data ?? []) {
    const template = templateById.get(m.child_kit_template_id);
    // A small kit with nothing active left isn't copied as an empty kit.
    if (template && template.entries.length > 0) templateById.get(m.parent_kit_template_id)?.small.push({ template, copyName: m.copy_name });
  }
  return { items, byKey: new Map(items.map((i) => [i.key, i])), templates: [...templateById.values()].filter(isOffered) };
}

// The wizard offers a kit only when it, or one of its active small kits,
// holds an active library item (spec 2026-12-20, section 6): an admin's new
// kit with nothing in it yet, or one whose only small kit was retired or
// emptied, isn't offered. Retired items and kits were never read, so an
// empty entries list here means nothing active.
export function isOffered(template: KitTemplate): boolean {
  return template.entries.length > 0 || template.small.some((s) => s.template.entries.length > 0);
}

// What a ready-made kit adds up to, its small kits included.
export function templateTotals(template: KitTemplate): { weightG: number; things: number } {
  const parts = [template, ...template.small.map((s) => s.template)];
  const entries = parts.flatMap((t) => t.entries);
  return { weightG: entries.reduce((sum, e) => sum + e.item.weightG * e.quantity, 0), things: entries.length };
}

// The library items whose name holds every word typed, for Add item.
export function searchLibrary(items: LibraryItem[], text: string): LibraryItem[] {
  const words = text.toLowerCase().split(/\s+/).filter((w) => w !== '');
  if (words.length === 0) return [];
  return items.filter((i) => words.every((w) => i.name.toLowerCase().includes(w)));
}
