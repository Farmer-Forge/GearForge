import { failOn } from './errors.ts';
import { loadItems } from './items.ts';
import { kitRequest, type KitDraft, type StartContext } from './kitStart.ts';
import { loadLibrary } from './library.ts';
import { loadListRefs } from './lists.ts';
import { supabase } from './supabase.ts';

// What the Ready-made kits pages start from: the library, the person's own
// active gear (never gear they only see through someone else), and the names
// their kits already have.
export async function loadStartContext(): Promise<StartContext> {
  const [library, items, kits, setting] = await Promise.all([
    loadLibrary(),
    loadItems(),
    loadListRefs('kit'),
    supabase.schema('forge').from('profile_setting').select('default_household_id').maybeSingle(),
  ]);
  failOn(setting.error);
  const ownId = setting.data?.default_household_id ?? null;
  return {
    library,
    items: items.filter((i) => i.isActive && i.householdId === ownId),
    kitNames: kits.map((k) => k.name),
  };
}

export type CreatedKits = { idByRef: Map<string, number>; wasAlreadyDone: boolean };

// One call, all or nothing. The draft's request id makes it safe to send
// again: if the first try was saved, it answers with the same kits.
export async function createKits(draft: KitDraft): Promise<CreatedKits> {
  const { items, kits } = kitRequest(draft);
  const { data, error } = await supabase
    .schema('gear')
    .rpc('create_kits_from_templates', { p_request_id: draft.requestId, p_items: items, p_kits: kits });
  failOn(error);
  const rows = data ?? [];
  return { idByRef: new Map(rows.map((r) => [r.kit_ref, r.collection_id])), wasAlreadyDone: rows.some((r) => r.was_already_done) };
}

// For the last page: the new kits' names as saved, and how much is still needed.
export async function loadStartSummary(): Promise<{ nameById: Map<number, string>; neededCount: number }> {
  const [kits, items] = await Promise.all([loadListRefs('kit'), loadItems()]);
  return { nameById: new Map(kits.map((k) => [k.id, k.name])), neededCount: items.filter((i) => i.isActive && i.isNeeded).length };
}
