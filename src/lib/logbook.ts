import { failOn } from './errors.ts';
import { EVENT_KINDS, KIND_LABELS, type EventKind } from './events.ts';
import { supabase } from './supabase.ts';

// The logbook (spec 2026-12-12): every event on the household's gear, newest
// first. Every read goes through gear.logbook_entries (a literal search); the
// kind filter is applied to its result by entriesQuery, so the count, the
// pages and the export can't disagree.
export type LogbookFilter = { kind: EventKind | null; query: string };

export type LogbookEntry = {
  id: number;
  itemId: number;
  itemName: string;
  itemIsActive: boolean;
  typeName: string | null;
  kind: EventKind;
  occurredOn: string; // 'YYYY-MM-DD'
  title: string;
  notes: string | null;
  cost: number | null;
  performedBy: string | null;
};

// The page shows the newest 100, then 100 more at a time; the export reads
// 1,000 at a time (spec section 5).
export const LOGBOOK_PAGE_SIZE = 100;
export const EXPORT_BATCH_SIZE = 1000;

export const EXPORT_STOPPED = 'The export stopped early. Try again.';

const COLUMNS = 'id, item_id, item_name, item_is_active, type_name, kind, occurred_on, title, notes, cost, performed_by';

// The filter lives in the address: ?kind=repair&q=zip.
export function readLogbookFilter(params: URLSearchParams): LogbookFilter {
  const kind = params.get('kind');
  return { kind: EVENT_KINDS.find((k) => k === kind) ?? null, query: params.get('q') ?? '' };
}

export function logbookParams(filter: LogbookFilter): URLSearchParams {
  const params = new URLSearchParams();
  if (filter.kind !== null) params.set('kind', filter.kind);
  if (filter.query !== '') params.set('q', filter.query);
  return params;
}

function entriesQuery(filter: LogbookFilter) {
  const query = supabase
    .schema('gear')
    .rpc('logbook_entries', { p_query: filter.query }, { count: 'exact' })
    .select(COLUMNS);
  return filter.kind === null ? query : query.eq('kind', filter.kind);
}

type Row = {
  id: number | null;
  item_id: number | null;
  item_name: string | null;
  item_is_active: boolean | null;
  type_name: string | null;
  kind: string | null;
  occurred_on: string | null;
  title: string | null;
  notes: string | null;
  cost: number | null;
  performed_by: string | null;
};

function toEntry(r: Row): LogbookEntry {
  return {
    id: r.id ?? 0,
    itemId: r.item_id ?? 0,
    itemName: r.item_name ?? '',
    itemIsActive: r.item_is_active ?? true,
    typeName: r.type_name,
    kind: (r.kind ?? 'note') as EventKind,
    occurredOn: r.occurred_on ?? '',
    title: r.title ?? '',
    notes: r.notes,
    cost: r.cost,
    performedBy: r.performed_by,
  };
}

// One range of entries in the logbook's order (the date, newest first, then
// the newest entry), with the exact count of every entry matching the filter.
async function loadRange(filter: LogbookFilter, from: number, size: number): Promise<{ entries: LogbookEntry[]; total: number }> {
  const { data, error, count } = await entriesQuery(filter)
    .order('occurred_on', { ascending: false })
    .order('id', { ascending: false })
    .range(from, from + size - 1);
  failOn(error);
  return { entries: ((data ?? []) as Row[]).map(toEntry), total: count ?? 0 };
}

// The page: the newest 100 from offset, and how many match in all.
export function loadLogbookPage(filter: LogbookFilter, offset: number): Promise<{ entries: LogbookEntry[]; total: number }> {
  return loadRange(filter, offset, LOGBOOK_PAGE_SIZE);
}

// Every entry matching the filter, for the export (spec 2026-12-24). It reads
// batches by id, newest id first, each below the last one read: an id never
// changes, so an entry added, deleted or re-dated meanwhile can't make the
// next batch repeat or skip another. Each response counts what is left below
// its cursor, so a server that returns fewer rows per request only makes it
// slower. An empty batch when some are left, a missing count or a failed
// request stops it: it never returns part of the logbook. The entries come
// back in the page's order: the date, newest first, then the newest entry.
export async function loadAllEntries(filter: LogbookFilter): Promise<LogbookEntry[]> {
  const entries: LogbookEntry[] = [];
  let below: number | null = null;
  for (;;) {
    const query = entriesQuery(filter);
    const { data, error, count } = await (below === null ? query : query.lt('id', below))
      .order('id', { ascending: false })
      .limit(EXPORT_BATCH_SIZE);
    if (error || count === null) throw new Error(EXPORT_STOPPED);
    const batch: LogbookEntry[] = ((data ?? []) as Row[]).map(toEntry);
    entries.push(...batch);
    if (batch.length === count) break;
    if (batch.length === 0) throw new Error(EXPORT_STOPPED);
    below = batch[batch.length - 1].id;
  }
  return entries.sort((a, b) => (a.occurredOn === b.occurredOn ? b.id - a.id : a.occurredOn < b.occurredOn ? 1 : -1));
}

// CSV (spec section 5). A text cell that a spreadsheet could read as a
// formula gets a leading ' first; then RFC 4180 quoting. Numbers, dates and
// yes/no are written as they are.
const FORMULA_START = /^[=+\-@\t\r\n]/;

export function guardText(text: string): string {
  return FORMULA_START.test(text) ? `'${text}` : text;
}

export function csvField(text: string): string {
  return /[",\r\n]/.test(text) ? `"${text.replace(/"/g, '""')}"` : text;
}

export const CSV_HEADER = ['Date', 'Gear', 'Type', 'Kind', 'What happened', 'Notes', 'Cost', 'Done by', 'Archived'];

// UTF-8 with a byte-order mark (the Blob writes U+FEFF as EF BB BF), and
// \r\n after every line.
export function logbookCsv(entries: LogbookEntry[]): string {
  const text = (value: string | null) => csvField(guardText(value ?? ''));
  const lines = entries.map((e) =>
    [
      e.occurredOn,
      text(e.itemName),
      text(e.typeName),
      text(KIND_LABELS[e.kind]),
      text(e.title),
      text(e.notes),
      e.cost === null ? '' : e.cost.toFixed(2),
      text(e.performedBy),
      e.itemIsActive ? 'no' : 'yes',
    ].join(','),
  );
  return `\uFEFF${[CSV_HEADER.join(','), ...lines].map((line) => `${line}\r\n`).join('')}`;
}

export function logbookFileName(today: string): string {
  return `gearforge-logbook-${today}.csv`;
}
