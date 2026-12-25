import { useCallback, useEffect, useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import Input from '../../components/ui/Input.tsx';
import Select from '../../components/ui/Select.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import Textarea from '../../components/ui/Textarea.tsx';
import {
  addCareTask,
  deleteCareTask,
  inputToDays,
  intervalLabel,
  isOverdue,
  loadItemCare,
  logCareDone,
  updateCareTask,
  type CareTask,
} from '../../lib/care.ts';
import { formatDate } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import type { ItemType } from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import LogCareForm from './LogCareForm.tsx';

type ItemCareProps = {
  itemId: number;
  types: ItemType[]; // the item's saved types, the main one first
  refresh: number; // bumped when the history changes: the dates are read again
  onLogged: () => void; // a task was logged: the history shows a new event
};

type Draft = { title: string; instructions: string; days: string; forTypeId: number | null }; // forTypeId null: only this item
const EMPTY: Draft = { title: '', instructions: '', days: '', forTypeId: null };

// An item's care tasks (spec 2026-11-30, section 5): its own and its types'
// defaults, each with its interval, when it was last done and when it is next
// due; Log it, Edit, Delete; and the form that adds or changes one
// (Design.md: Care tasks). When the history changes, the item page bumps
// refresh and the dates are read again, keeping whatever is being typed.
export default function ItemCare({ itemId, types, refresh, onLogged }: ItemCareProps) {
  // As text, so a new array of the same types doesn't load the tasks again.
  const typeIds = types.map((t) => t.id).join(',');
  const load = useCallback(() => loadItemCare(itemId, typeIds === '' ? [] : typeIds.split(',').map(Number)), [itemId, typeIds]);
  // A type's task is named by its own type, which needn't be the main one.
  const typeNameOf = (task: CareTask | null) => types.find((t) => t.id === task?.typeId)?.name ?? null;
  const { state, reload } = useLoad(load);
  useEffect(() => {
    if (refresh > 0) void reload();
  }, [refresh, reload]);
  const [draft, setDraft] = useState<Draft>(EMPTY);
  const [editing, setEditing] = useState<CareTask | null>(null);
  const [logging, setLogging] = useState<number | null>(null);
  const [deleting, setDeleting] = useState<CareTask | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  const days = inputToDays(draft.days);
  const canSave = draft.title.trim() !== '' && days !== 'invalid' && !busy;
  const set = (change: Partial<Draft>) => setDraft((d) => ({ ...d, ...change }));
  const startOver = () => {
    setDraft(EMPTY);
    setEditing(null);
  };

  return (
    <Card>
      <section aria-labelledby="item-care-title" className="space-y-3">
        <h2 id="item-care-title" className="font-display text-xl text-gray-900">
          Care
        </h2>
        {state.status === 'loading' && <Spinner />}
        {state.status === 'error' && <Alert tone="danger">The care tasks couldn't be loaded: {state.error}</Alert>}
        {state.status === 'ready' && state.data.tasks.length === 0 && <p className="text-sm text-gray-500">No care tasks yet.</p>}
        {state.status === 'ready' && state.data.tasks.length > 0 && (
          <ul className="divide-y divide-gray-200" aria-label="Care tasks">
            {state.data.tasks.map((task) => {
              const due = state.data.due.find((d) => d.careTaskId === task.id) ?? null;
              const overdue = due !== null && isOverdue(due);
              return (
                <li key={task.id} className="space-y-0.5 py-2" aria-label={task.title}>
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="text-sm font-medium text-gray-900">{task.title}</span>
                    {task.typeId !== null && <Badge tone="neutral">all {typeNameOf(task) ?? 'gear of this type'}</Badge>}
                    <span className="text-sm text-gray-500">{intervalLabel(task.intervalDays)}</span>
                  </div>
                  <p className="text-sm text-gray-700">
                    {due?.lastDoneOn ? `Last done ${formatDate(due.lastDoneOn)}` : 'Not done yet'}
                    {due?.nextDueOn && (
                      <span className={overdue ? 'text-warning-700 font-medium' : undefined}>
                        {` · ${overdue ? 'Overdue since' : 'Next due'} ${formatDate(due.nextDueOn)}`}
                      </span>
                    )}
                  </p>
                  {task.instructions && <p className="whitespace-pre-line text-sm text-gray-500">{task.instructions}</p>}
                  {logging === task.id ? (
                    <LogCareForm
                      title={task.title}
                      busy={busy}
                      onCancel={() => setLogging(null)}
                      onLog={(occurredOn, notes) =>
                        void run(async () => {
                          await logCareDone({ careTaskId: task.id, title: task.title }, itemId, occurredOn, notes);
                          setLogging(null);
                          onLogged();
                        })
                      }
                    />
                  ) : (
                    <div className="flex flex-wrap gap-2">
                      <Button variant="ghost" aria-label={`Log it: ${task.title}`} disabled={busy} onClick={() => setLogging(task.id)}>
                        Log it
                      </Button>
                      <Button
                        variant="ghost"
                        aria-label={`Edit care task: ${task.title}`}
                        disabled={busy}
                        onClick={() => {
                          setEditing(task);
                          setDraft({
                            title: task.title,
                            instructions: task.instructions ?? '',
                            days: task.intervalDays === null ? '' : String(task.intervalDays),
                            forTypeId: task.typeId,
                          });
                        }}
                      >
                        Edit
                      </Button>
                      <Button variant="ghost" aria-label={`Delete care task: ${task.title}`} disabled={busy} onClick={() => setDeleting(task)}>
                        Delete
                      </Button>
                    </div>
                  )}
                </li>
              );
            })}
          </ul>
        )}
        {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
        <h3 className="border-t border-gray-200 pt-3 text-sm font-semibold text-gray-900">
          {editing === null ? 'Add a care task' : 'Edit the care task'}
        </h3>
        <form
          className="space-y-3"
          aria-label={editing === null ? 'Add a care task' : 'Edit the care task'}
          onSubmit={(e) => {
            e.preventDefault();
            if (days === 'invalid') return;
            const values = { title: draft.title, instructions: draft.instructions, intervalDays: days };
            void run(async () => {
              if (editing !== null) await updateCareTask(editing.id, values);
              else if (draft.forTypeId !== null) await addCareTask(values, { typeId: draft.forTypeId });
              else await addCareTask(values, { itemId });
              startOver();
            });
          }}
        >
          <fieldset disabled={busy} className="min-w-0 space-y-3">
            <Input label="Task" required maxLength={120} value={draft.title} onChange={(e) => set({ title: e.target.value })} />
            <Textarea
              label="Instructions"
              maxLength={4000}
              value={draft.instructions}
              onChange={(e) => set({ instructions: e.target.value })}
            />
            <Input
              label="Every (days)"
              inputMode="numeric"
              value={draft.days}
              error={days === 'invalid' ? 'Enter a whole number of days from 1 to 3,650, or leave it empty.' : null}
              help="Leave it empty for a task done as needed, which is never due."
              onChange={(e) => set({ days: e.target.value })}
            />
            {editing === null && types.length === 1 && (
              <Checkbox
                label={`For every ${types[0].name} item`}
                checked={draft.forTypeId !== null}
                onChange={(e) => set({ forTypeId: e.target.checked ? types[0].id : null })}
              />
            )}
            {editing === null && types.length > 1 && (
              <Select
                label="For"
                placeholder="Only this item"
                options={types.map((t) => ({ value: String(t.id), label: `Every ${t.name} item` }))}
                value={draft.forTypeId === null ? '' : String(draft.forTypeId)}
                onChange={(e) => set({ forTypeId: e.target.value === '' ? null : Number(e.target.value) })}
              />
            )}
          </fieldset>
          <div className="flex flex-wrap items-center gap-2">
            <Button type="submit" variant="primary" disabled={!canSave}>
              {editing === null ? 'Add care task' : 'Save task'}
            </Button>
            {editing !== null && (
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
            if (deleting) await deleteCareTask(deleting.id);
            if (deleting && editing?.id === deleting.id) startOver();
            setDeleting(null);
          })
        }
      >
        {deleting?.typeId !== null && deleting?.typeId !== undefined
          ? `It is removed from ${typeNameOf(deleting) ? `every ${typeNameOf(deleting)} item` : 'every item of this type'}. What was logged stays in the history.`
          : 'What was logged stays in the history.'}
      </ConfirmDialog>
    </Card>
  );
}
