import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';
import { loadVocabulary, traitId } from './vocabulary.ts';

// A trip's dates are trip_start and trip_end collection traits.
export type TripDates = { start: string | null; end: string | null };

export async function loadTripDates(tripIds: number[]): Promise<Map<number, TripDates>> {
  const dates = new Map<number, TripDates>(tripIds.map((id) => [id, { start: null, end: null }]));
  if (tripIds.length === 0) return dates;
  const vocabulary = await loadVocabulary();
  const startId = traitId(vocabulary, 'trip_start');
  const endId = traitId(vocabulary, 'trip_end');
  const { data, error } = await supabase
    .schema('forge')
    .from('collection_trait')
    .select('collection_id, trait_id, value_date')
    .in('collection_id', tripIds)
    .in('trait_id', [startId, endId]);
  failOn(error);
  for (const row of data ?? []) {
    const d = dates.get(row.collection_id);
    if (!d) continue;
    if (row.trait_id === startId) d.start = row.value_date;
    if (row.trait_id === endId) d.end = row.value_date;
  }
  return dates;
}

// Insert, update or delete each date as needed (no API upsert: the key
// columns have no update grant).
export async function saveTripDates(tripId: number, next: TripDates, current: TripDates): Promise<void> {
  const vocabulary = await loadVocabulary();
  const table = supabase.schema('forge').from('collection_trait');
  const pairs: [string, string | null, string | null][] = [
    ['trip_start', next.start, current.start],
    ['trip_end', next.end, current.end],
  ];
  for (const [key, value, old] of pairs) {
    if (value === old) continue;
    const id = traitId(vocabulary, key);
    const { error } =
      value === null
        ? await table.delete().eq('collection_id', tripId).eq('trait_id', id)
        : old === null
          ? await table.insert({ collection_id: tripId, trait_id: id, value_date: value })
          : await table.update({ value_date: value }).eq('collection_id', tripId).eq('trait_id', id);
    failOn(error);
  }
}

// Ticks are per trip (ForgeDB's collection_check), written only through
// forge.set_item_checked.
export async function setTicked(tripId: number, itemId: number, isTicked: boolean): Promise<void> {
  const { error } = await supabase
    .schema('forge')
    .rpc('set_item_checked', { p_collection_id: tripId, p_item_id: itemId, p_is_checked: isTicked });
  failOn(error);
}

// Tick all: exactly the rows shown under one heading, one call per row, so the
// heading's count and the button always agree (spec section 7). Never
// ForgeDB's whole-kit tick function, which would also reach rows shown elsewhere.
export async function tickRows(tripId: number, itemIds: number[]): Promise<void> {
  for (const itemId of itemIds) await setTicked(tripId, itemId, true);
}
