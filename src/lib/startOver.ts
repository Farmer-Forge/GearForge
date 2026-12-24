import { failOn } from './errors.ts';
import { forgetKitDrafts } from './kitDraft.ts';
import { supabase } from './supabase.ts';

// Start over, for admins (spec 2026-12-20, section 7): the person's gear,
// kits, trips, locations, history, care tasks and photos are deleted, and
// they go through first-time setup again. gear.admin_check_start_over()
// is asked first, so a start over the server would refuse (someone else
// shares the household, above all) never removes a file. Then the photo
// files go, while the person is still a member (the bucket's delete policy
// needs that), and gear.admin_start_over() deletes the rest in one
// transaction, refusing while any file of theirs is still in Storage.

const BUCKET = 'item-photos';
const LIST_ROWS = 1000;

export type StartOverCounts = { items: number; kits: number; trips: number; locations: number; photos: number };

async function defaultHouseholdId(): Promise<number> {
  const { data, error } = await supabase.schema('forge').from('profile_setting').select('default_household_id').maybeSingle();
  failOn(error);
  if (data?.default_household_id == null) throw new Error('There is nothing to start over from.');
  return data.default_household_id;
}

// What starting over deletes, so the page can say it.
export async function loadStartOverCounts(): Promise<StartOverCounts> {
  const householdId = await defaultHouseholdId();
  const forge = supabase.schema('forge');
  const [types, items, photos] = await Promise.all([
    forge.from('collection_type').select('id, key').in('key', ['kit', 'trip', 'location']),
    forge.from('item').select('id', { count: 'exact', head: true }).eq('household_id', householdId),
    supabase.schema('gear').from('item_photo').select('id', { count: 'exact', head: true }).like('storage_path', `${householdId}/%`),
  ]);
  failOn(types.error);
  failOn(items.error);
  failOn(photos.error);
  const typeId = (key: string) => (types.data ?? []).find((t) => t.key === key)?.id ?? -1;
  const lists = await Promise.all(
    ['kit', 'trip', 'location'].map((key) =>
      forge.from('collection').select('id', { count: 'exact', head: true }).eq('household_id', householdId).eq('collection_type_id', typeId(key)),
    ),
  );
  for (const l of lists) failOn(l.error);
  return {
    items: items.count ?? 0,
    kits: lists[0].count ?? 0,
    trips: lists[1].count ?? 0,
    locations: lists[2].count ?? 0,
    photos: photos.count ?? 0,
  };
}

// Every name in one Storage folder, a page at a time.
async function listFolder(path: string): Promise<{ name: string; isFolder: boolean }[]> {
  const found: { name: string; isFolder: boolean }[] = [];
  for (;;) {
    const { data, error } = await supabase.storage.from(BUCKET).list(path, { limit: LIST_ROWS, offset: found.length, sortBy: { column: 'name', order: 'asc' } });
    failOn(error);
    const page = data ?? [];
    found.push(...page.map((entry) => ({ name: entry.name, isFolder: entry.id === null })));
    if (page.length < LIST_ROWS) return found;
  }
}

// The household's files: <household>/<item>/<file>.jpg, every one, a file
// left without its row included.
async function householdFiles(householdId: number): Promise<string[]> {
  const files: string[] = [];
  for (const folder of await listFolder(String(householdId))) {
    if (!folder.isFolder) {
      files.push(`${householdId}/${folder.name}`);
      continue;
    }
    for (const file of await listFolder(`${householdId}/${folder.name}`)) files.push(`${householdId}/${folder.name}/${file.name}`);
  }
  return files;
}

export async function startOver(): Promise<void> {
  const check = await supabase.schema('gear').rpc('admin_check_start_over');
  failOn(check.error);
  const householdId = check.data as number;
  const files = await householdFiles(householdId);
  for (let n = 0; n < files.length; n += 100) {
    const removed = await supabase.storage.from(BUCKET).remove(files.slice(n, n + 100));
    if (removed.error) throw new Error(`The photos couldn't be removed, so nothing was deleted: ${removed.error.message}`);
  }
  const { error } = await supabase.schema('gear').rpc('admin_start_over');
  // The files are gone by now, and the gear is still there: trying again finishes (spec section 7).
  if (error) throw new Error(`${error.message}. The photos are gone already: start over again to finish.`);
  forgetKitDrafts();
}
