import { useCallback, useEffect, useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import Card from '../../components/ui/Card.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import Input from '../../components/ui/Input.tsx';
import MeasureInput from '../../components/ui/MeasureInput.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import Textarea from '../../components/ui/Textarea.tsx';
import { formatDate, todayLocal } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import {
  EVENT_KINDS,
  KIND_LABELS,
  addEvent,
  deleteEvent,
  formatCost,
  loadEvents,
  updateEvent,
  type EventDraft,
  type EventKind,
  type ItemEvent,
} from '../../lib/events.ts';
import { amountToInput, inputToAmount } from '../../lib/measure.ts';
import { useLoad } from '../../lib/useLoad.ts';

// An item's history (spec 2026-11-30, section 5): its events, newest first,
// and the form that logs one or changes one (Design.md: Event history).
function emptyDraft(): EventDraft {
  return { kind: 'maintenance', occurredOn: todayLocal(), title: '', notes: '', cost: null, performedBy: '' };
}

function toDraft(event: ItemEvent): EventDraft {
  return {
    kind: event.kind,
    occurredOn: event.occurredOn,
    title: event.title,
    notes: event.notes ?? '',
    cost: event.cost,
    performedBy: event.performedBy ?? '',
  };
}

// refresh: bumped when a care task is logged, so the list is read again
// (keeping whatever is being typed). onChange: an event was logged, changed
// or deleted (the Care card's dates follow).
type ItemHistoryProps = { itemId: number; refresh?: number; onChange?: () => void };

export default function ItemHistory({ itemId, refresh = 0, onChange }: ItemHistoryProps) {
  const load = useCallback(() => loadEvents(itemId), [itemId]);
  const { state, reload } = useLoad(load);
  useEffect(() => {
    if (refresh > 0) void reload();
  }, [refresh, reload]);
  const [draft, setDraft] = useState<EventDraft>(emptyDraft);
  const [editingId, setEditingId] = useState<number | null>(null);
  // The form is drawn afresh (new key) after each save, so the cost field starts from the draft again.
  const [formKey, setFormKey] = useState(0);
  const [costValid, setCostValid] = useState(true);
  const [deleting, setDeleting] = useState<ItemEvent | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
      onChange?.();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  function startOver() {
    setDraft(emptyDraft());
    setEditingId(null);
    setCostValid(true);
    setFormKey((k) => k + 1);
  }

  const set = (change: Partial<EventDraft>) => setDraft((d) => ({ ...d, ...change }));
  const canSave = draft.title.trim() !== '' && draft.occurredOn !== '' && costValid && !busy;

  return (
    <Card>
      <section aria-labelledby="item-history-title" className="space-y-3">
        <h2 id="item-history-title" className="text-base font-semibold text-gray-900">
          History
        </h2>
        {state.status === 'loading' && <Spinner />}
        {state.status === 'error' && <Alert tone="danger">The history couldn't be loaded: {state.error}</Alert>}
        {state.status === 'ready' && state.data.length === 0 && <p className="text-sm text-gray-500">Nothing logged yet.</p>}
        {state.status === 'ready' && state.data.length > 0 && (
          <ul className="divide-y divide-gray-200" aria-label="Events">
            {state.data.map((event) => (
              <li key={event.id} className="space-y-0.5 py-2" aria-label={`${formatDate(event.occurredOn)} ${event.title}`}>
                <div className="flex flex-wrap items-center gap-2">
                  <span className="text-sm text-gray-500 tabular-nums">{formatDate(event.occurredOn)}</span>
                  <Badge tone="neutral">{KIND_LABELS[event.kind].toLowerCase()}</Badge>
                  <span className="text-sm font-medium text-gray-900">{event.title}</span>
                  {event.cost !== null && <span className="text-sm text-gray-700 tabular-nums">{formatCost(event.cost)}</span>}
                  {event.performedBy && <span className="text-sm text-gray-500">by {event.performedBy}</span>}
                </div>
                {event.notes && <p className="whitespace-pre-line text-sm text-gray-700">{event.notes}</p>}
                <div className="flex flex-wrap gap-2">
                  <Button
                    variant="ghost"
                    aria-label={`Edit ${event.title}`}
                    disabled={busy}
                    onClick={() => {
                      setDraft(toDraft(event));
                      setEditingId(event.id);
                      setCostValid(true);
                      setFormKey((k) => k + 1);
                    }}
                  >
                    Edit
                  </Button>
                  <Button variant="ghost" aria-label={`Delete ${event.title}`} disabled={busy} onClick={() => setDeleting(event)}>
                    Delete
                  </Button>
                </div>
              </li>
            ))}
          </ul>
        )}
        {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
        {/* The heading sits outside the form, so the gear form stays the page's only form with group headings. */}
        <h3 className="border-t border-gray-200 pt-3 text-sm font-semibold text-gray-900">
          {editingId === null ? 'Log an event' : 'Edit the event'}
        </h3>
        <form
          key={formKey}
          className="space-y-3"
          aria-label={editingId === null ? 'Log an event' : 'Edit the event'}
          onSubmit={(e) => {
            e.preventDefault();
            void run(async () => {
              if (editingId === null) await addEvent(itemId, draft);
              else await updateEvent(editingId, draft);
              startOver();
            });
          }}
        >
          {/* Disabled while saving, so nothing typed then is lost when the form starts over. */}
          <fieldset disabled={busy} className="min-w-0 space-y-3">
            <Input label="Date" type="date" required value={draft.occurredOn} onChange={(e) => set({ occurredOn: e.target.value })} />
            <Select
              label="Kind"
              options={EVENT_KINDS.map((k) => ({ value: k, label: KIND_LABELS[k] }))}
              value={draft.kind}
              onChange={(e) => set({ kind: e.target.value as EventKind })}
            />
            <Input label="What happened" required maxLength={120} value={draft.title} onChange={(e) => set({ title: e.target.value })} />
            <Textarea label="Notes" maxLength={4000} value={draft.notes} onChange={(e) => set({ notes: e.target.value })} />
            <MeasureInput
              label="Cost"
              suffix="USD"
              initialText={amountToInput(draft.cost)}
              parse={inputToAmount}
              onChange={({ value, isValid }) => {
                set({ cost: value });
                setCostValid(isValid);
              }}
            />
            <Input label="Done by" maxLength={120} value={draft.performedBy} onChange={(e) => set({ performedBy: e.target.value })} />
          </fieldset>
          <div className="flex flex-wrap items-center gap-2">
            <Button type="submit" variant="primary" disabled={!canSave}>
              {editingId === null ? 'Log event' : 'Save event'}
            </Button>
            {editingId !== null && (
              <Button variant="ghost" onClick={startOver}>
                Cancel
              </Button>
            )}
          </div>
        </form>
      </section>
      <ConfirmDialog
        open={deleting !== null}
        title={`Delete ${deleting?.title ?? ''}?`}
        confirmLabel="Delete"
        isDestructive
        busy={busy}
        onCancel={() => setDeleting(null)}
        onConfirm={() =>
          void run(async () => {
            if (deleting) await deleteEvent(deleting.id);
            if (deleting && deleting.id === editingId) startOver();
            setDeleting(null);
          })
        }
      >
        It is removed from this item’s history. This can’t be undone.
      </ConfirmDialog>
    </Card>
  );
}
