import { useState } from 'react';
import { Link } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { isOverdue, loadDue, logCareDone, type CareDue } from '../../lib/care.ts';
import { formatDate, todayLocal } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';
import LogCareForm from '../gear/LogCareForm.tsx';

// The Maintenance page (spec 2026-11-30, section 5): what is overdue, then
// what comes due in the next 30 days, across all of the person's gear, each
// with Log it under its name, where a phone shows it without scrolling.
const key = (d: CareDue) => `${d.careTaskId}-${d.itemId}`;

export default function MaintenancePage() {
  const { state, reload } = useLoad(loadDue);
  const [logging, setLogging] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function log(due: CareDue, occurredOn: string, notes: string) {
    setBusy(true);
    setError(null);
    try {
      await logCareDone(due, due.itemId, occurredOn, notes);
      setLogging(null);
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  if (state.status === 'loading') return <Spinner />;
  if (state.status === 'error') return <Alert tone="danger">What's due couldn't be loaded: {state.error}</Alert>;
  const today = todayLocal();
  const overdue = state.data.filter((d) => isOverdue(d, today));
  const soon = state.data.filter((d) => !isOverdue(d, today));

  function section(title: string, rows: CareDue[]) {
    if (rows.length === 0) return null;
    const id = `maintenance-${title.toLowerCase().replace(/[^a-z]+/g, '-')}`;
    return (
      <section aria-labelledby={id} className="space-y-2">
        <h2 id={id} className="font-display text-xl text-gray-900">
          {title}
        </h2>
        <Table>
          <THead>
            <Th>Gear</Th>
            <Th>Care task</Th>
            <Th>Due</Th>
            <Th>Last done</Th>
          </THead>
          <TBody>
            {rows.map((d) => (
              <Tr key={key(d)}>
                <Td>
                  <Link to={`/gear/${d.itemId}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                    {d.itemName}
                  </Link>
                  {logging === key(d) ? (
                    <div className="w-72 sm:w-md">
                      <LogCareForm title={d.title} busy={busy} onCancel={() => setLogging(null)} onLog={(on, notes) => void log(d, on, notes)} />
                    </div>
                  ) : (
                    <div>
                      <Button variant="ghost" aria-label={`Log it: ${d.title}, ${d.itemName}`} disabled={busy} onClick={() => setLogging(key(d))}>
                        Log it
                      </Button>
                    </div>
                  )}
                </Td>
                <Td>{d.title}</Td>
                <Td>
                  <span className={isOverdue(d, today) ? 'text-warning-700 font-medium tabular-nums' : 'tabular-nums'}>
                    {d.nextDueOn ? formatDate(d.nextDueOn) : '—'}
                  </span>
                </Td>
                <Td>{d.lastDoneOn ? formatDate(d.lastDoneOn) : 'Not done yet'}</Td>
              </Tr>
            ))}
          </TBody>
        </Table>
      </section>
    );
  }

  return (
    <div className="space-y-4">
      <PageHeader title="Maintenance" />
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {state.data.length === 0 ? (
        <EmptyState title="Nothing is due." description="Care tasks with an interval show here when they come due." />
      ) : (
        <>
          {section('Overdue', overdue)}
          {section('Due in the next 30 days', soon)}
        </>
      )}
    </div>
  );
}
