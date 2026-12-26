import { useCallback, useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import Chip from '../../components/ui/Chip.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import GroupHeader from '../../components/ui/GroupHeader.tsx';
import Input from '../../components/ui/Input.tsx';
import MenuTitle from '../../components/ui/MenuTitle.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { formatDate, todayLocal } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { EVENT_KINDS, KIND_LABELS, formatCost } from '../../lib/events.ts';
import {
  loadAllEntries,
  loadLogbookPage,
  logbookCsv,
  logbookFileName,
  logbookParams,
  readLogbookFilter,
  type LogbookEntry,
  type LogbookFilter,
} from '../../lib/logbook.ts';
import { useLoad } from '../../lib/useLoad.ts';

// The search waits for a pause in typing before it reads the logbook.
const SEARCH_PAUSE_MS = 300;

function byYear(entries: LogbookEntry[]): [string, LogbookEntry[]][] {
  const years: [string, LogbookEntry[]][] = [];
  for (const entry of entries) {
    const year = entry.occurredOn.slice(0, 4);
    const last = years[years.length - 1];
    if (last && last[0] === year) last[1].push(entry);
    else years.push([year, [entry]]);
  }
  return years;
}

function saveFile(name: string, text: string) {
  const url = URL.createObjectURL(new Blob([text], { type: 'text/csv;charset=utf-8' }));
  const link = document.createElement('a');
  link.href = url;
  link.download = name;
  link.click();
  window.setTimeout(() => URL.revokeObjectURL(url), 10000);
}

// The logbook (spec 2026-12-12, section 5): every event on the person's
// gear, newest first, under year headings, with the kind and the search in
// the address (?kind=repair&q=zip), and a CSV of everything that matches.
export default function LogbookPage() {
  const [params, setParams] = useSearchParams();
  const { kind, query } = readLogbookFilter(params);
  const setFilter = useCallback(
    (change: Partial<LogbookFilter>) => setParams(logbookParams({ kind, query, ...change }), { replace: true }),
    [kind, query, setParams],
  );

  // The search box shows what is typed at once; the address (and the list)
  // follows after a pause. If the address changes some other way (the
  // Logbook link in the nav), the box follows it.
  const [typed, setTyped] = useState(query);
  const [seenQuery, setSeenQuery] = useState(query);
  if (seenQuery !== query) {
    setSeenQuery(query);
    setTyped(query);
  }
  useEffect(() => {
    if (typed === query) return;
    const timer = window.setTimeout(() => setFilter({ query: typed }), SEARCH_PAUSE_MS);
    return () => window.clearTimeout(timer);
  }, [typed, query, setFilter]);

  const load = useCallback(() => loadLogbookPage({ kind, query }, 0), [kind, query]);
  const { state } = useLoad(load);
  // Older entries loaded with Show older entries, for this filter only.
  const [older, setOlder] = useState<{ load: typeof load; entries: LogbookEntry[]; total: number } | null>(null);
  const [loadingOlder, setLoadingOlder] = useState(false);
  const [olderError, setOlderError] = useState<string | null>(null);
  const [exporting, setExporting] = useState(false);
  const [exportError, setExportError] = useState<string | null>(null);

  const more = older && older.load === load ? older : null;
  const first = state.status === 'ready' ? state.data : null;
  const entries: LogbookEntry[] = [];
  if (first) {
    const seen = new Set<number>();
    for (const e of [...first.entries, ...(more?.entries ?? [])]) {
      if (!seen.has(e.id)) {
        seen.add(e.id);
        entries.push(e);
      }
    }
  }
  const total = more ? more.total : (first?.total ?? 0);
  const filtered = kind !== null || query !== '';

  async function showOlder() {
    setLoadingOlder(true);
    setOlderError(null);
    try {
      const page = await loadLogbookPage({ kind, query }, entries.length);
      setOlder({ load, entries: [...(more?.entries ?? []), ...page.entries], total: page.total });
    } catch (err) {
      setOlderError(errorMessage(err));
    } finally {
      setLoadingOlder(false);
    }
  }

  async function download() {
    setExporting(true);
    setExportError(null);
    try {
      saveFile(logbookFileName(todayLocal()), logbookCsv(await loadAllEntries({ kind, query })));
    } catch (err) {
      setExportError(errorMessage(err));
    } finally {
      setExporting(false);
    }
  }

  const actions = (
    <div className="ml-auto flex flex-wrap items-center gap-2">
      {first && (
        <span className="text-sm text-gray-500 tabular-nums">
          {total === 1 ? '1 entry' : `${total.toLocaleString('en-US')} entries`}
        </span>
      )}
      <Button disabled={exporting || !first || total === 0} onClick={() => void download()}>
        {exporting ? 'Preparing…' : 'Download CSV'}
      </Button>
    </div>
  );

  return (
    <div className="space-y-4">
      <MenuTitle>Logbook</MenuTitle>
      {exportError && <Alert tone="danger">{exportError}</Alert>}
      <div className="flex flex-wrap items-end gap-2">
        <div className="w-full sm:w-64">
          <Input label="Search gear, titles and notes" type="search" value={typed} onChange={(e) => setTyped(e.target.value)} />
        </div>
        {actions}
      </div>
      <div className="flex flex-wrap gap-2">
        <Chip selected={kind === null} onClick={() => setFilter({ kind: null })}>
          All
        </Chip>
        {EVENT_KINDS.map((k) => (
          <Chip key={k} selected={kind === k} onClick={() => setFilter({ kind: kind === k ? null : k })}>
            {KIND_LABELS[k]}
          </Chip>
        ))}
      </div>
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The logbook couldn't be loaded: {state.error}</Alert>}
      {first && total === 0 && !filtered && (
        <EmptyState title="Nothing logged yet." description="Log events from a piece of gear's page." />
      )}
      {first && total === 0 && filtered && <EmptyState title="No entries match." />}
      {first && entries.length > 0 && (
        <div className="space-y-4">
          {byYear(entries).map(([year, inYear]) => (
            <section key={year} aria-label={year}>
              <GroupHeader title={year} />
              <ul className="divide-y divide-gray-200" aria-label={`Entries in ${year}`}>
                {inYear.map((e) => (
                  <li key={e.id} className="space-y-0.5 px-2 py-2" aria-label={`${formatDate(e.occurredOn)} ${e.title}`}>
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-sm text-gray-500 tabular-nums">{formatDate(e.occurredOn)}</span>
                      <Badge tone="neutral">{KIND_LABELS[e.kind].toLowerCase()}</Badge>
                      <span className="text-sm font-medium text-gray-900">{e.title}</span>
                      <Link to={`/gear/${e.itemId}`} className="text-sm text-accent-600 hover:text-accent-700 hover:underline">
                        {e.itemName}
                      </Link>
                      {!e.itemIsActive && <Badge tone="neutral">archived</Badge>}
                      {e.typeName && <span className="text-sm text-gray-500">{e.typeName}</span>}
                      {e.cost !== null && <span className="text-sm text-gray-700 tabular-nums">{formatCost(e.cost)}</span>}
                      {e.performedBy && <span className="text-sm text-gray-500">by {e.performedBy}</span>}
                    </div>
                    {e.notes && <p className="whitespace-pre-line text-sm text-gray-700">{e.notes}</p>}
                  </li>
                ))}
              </ul>
            </section>
          ))}
          {olderError && <Alert tone="danger">Older entries couldn't be loaded: {olderError}</Alert>}
          {entries.length < total && (
            <Button disabled={loadingOlder} onClick={() => void showOlder()}>
              {loadingOlder ? 'Loading…' : 'Show older entries'}
            </Button>
          )}
        </div>
      )}
    </div>
  );
}
