import { todayLocal } from './dates.ts';
import { failOn } from './errors.ts';
import { allRows } from './paged.ts';
import { supabase } from './supabase.ts';

// Care tasks and what's due (spec 2026-11-30): what gear needs, for one item
// or for every item of a type in the household, and gear.care_due's dates.
// Plain inserts, updates and deletes on gear.care_task; doing a task is an
// event tied to it (gear.item_event), which moves its due date.
export type CareTask = {
  id: number;
  title: string;
  instructions: string | null;
  intervalDays: number | null; // null: as needed
  itemId: number | null; // an item's own task
  typeId: number | null; // a default for every item of the type
  householdId: number; // whose task it is: a default covers only this household's gear
};

export type CareDue = {
  careTaskId: number;
  itemId: number;
  itemName: string;
  title: string;
  lastDoneOn: string | null;
  nextDueOn: string | null; // null: as needed
};

export type CareDraft = { title: string; instructions: string; intervalDays: number | null };

// "Due soon" is the next 30 days (spec section 5).
export const DUE_SOON_DAYS = 30;

const TASK_COLUMNS = 'id, title, instructions, interval_days, item_id, type_id, household_id';

function toTask(r: { id: number; title: string; instructions: string | null; interval_days: number | null; item_id: number | null; type_id: number | null; household_id: number }): CareTask {
  return { id: r.id, title: r.title, instructions: r.instructions, intervalDays: r.interval_days, itemId: r.item_id, typeId: r.type_id, householdId: r.household_id };
}

type DueRow = {
  care_task_id: number | null;
  item_id: number | null;
  item_name: string | null;
  title: string | null;
  last_done_on: string | null;
  next_due_on: string | null;
};

function toDue(r: DueRow): CareDue {
  return {
    careTaskId: r.care_task_id ?? 0,
    itemId: r.item_id ?? 0,
    itemName: r.item_name ?? '',
    title: r.title ?? '',
    lastDoneOn: r.last_done_on,
    nextDueOn: r.next_due_on,
  };
}

// 'YYYY-MM-DD' plus n days, in plain dates (no time zones).
export function addDays(date: string, days: number): string {
  const [y, m, d] = date.split('-').map(Number);
  const t = new Date(Date.UTC(y ?? 0, (m ?? 1) - 1, d ?? 1) + days * 86400000);
  return t.toISOString().slice(0, 10);
}

export function isOverdue(due: CareDue, today = todayLocal()): boolean {
  return due.nextDueOn !== null && due.nextDueOn < today;
}

// The tasks that cover an item: its own, and its types' defaults in the
// item's household, by title. Someone in two households can read both
// households' defaults, so a type task is kept only when care_due (which
// applies the household rule) has a row for it on this item.
export async function loadItemCare(itemId: number, typeIds: number[]): Promise<{ tasks: CareTask[]; due: CareDue[] }> {
  const gear = supabase.schema('gear');
  const filter = typeIds.length === 0 ? `item_id.eq.${itemId}` : `item_id.eq.${itemId},type_id.in.(${typeIds.join(',')})`;
  const [tasks, due] = await Promise.all([
    gear.from('care_task').select(TASK_COLUMNS).or(filter).order('title').order('id'),
    gear.from('care_due').select('care_task_id, item_id, item_name, title, last_done_on, next_due_on').eq('item_id', itemId),
  ]);
  failOn(tasks.error);
  failOn(due.error);
  const dueRows = (due.data ?? []).map(toDue);
  const covering = new Set(dueRows.map((d) => d.careTaskId));
  const covers = (t: CareTask) => t.itemId === itemId || covering.has(t.id);
  return { tasks: (tasks.data ?? []).map(toTask).filter(covers), due: dueRows };
}

// Every care task the person can read, for telling which suggestions they
// have already.
export async function loadCareTasks(): Promise<CareTask[]> {
  const rows = await allRows((from, to) => supabase.schema('gear').from('care_task').select(TASK_COLUMNS).order('id').range(from, to));
  return rows.map(toTask);
}

// Everything due by the end of the next 30 days, overdue included, soonest
// first, on active gear (archived gear is never due on this list).
export async function loadDue(): Promise<CareDue[]> {
  const until = addDays(todayLocal(), DUE_SOON_DAYS);
  const { data, error } = await supabase
    .schema('gear')
    .from('care_due')
    .select('care_task_id, item_id, item_name, title, last_done_on, next_due_on')
    .eq('item_is_active', true)
    .lte('next_due_on', until)
    .order('next_due_on')
    .order('item_name')
    .order('care_task_id');
  failOn(error);
  return (data ?? []).map(toDue);
}

// The active items with an overdue task (My gear's "due" badge).
export async function loadOverdueItemIds(): Promise<Set<number>> {
  const { data, error } = await supabase
    .schema('gear')
    .from('care_due')
    .select('item_id')
    .eq('item_is_active', true)
    .lt('next_due_on', todayLocal());
  failOn(error);
  return new Set((data ?? []).map((r) => r.item_id ?? 0));
}

function blankToNull(text: string): string | null {
  const trimmed = text.trim();
  return trimmed === '' ? null : trimmed;
}

// What a task is for: this item, or (a default) every item of a type. Without
// a household it goes to the person's default one.
export type CareTarget = ({ itemId: number } | { typeId: number }) & { householdId?: number };

export async function addCareTask(draft: CareDraft, target: CareTarget): Promise<void> {
  await addCareTasks([{ draft, target }]);
}

// Adds tasks in one save: all of them, or none. Each starts today in the
// person's own calendar (the first interval counts from it).
export async function addCareTasks(tasks: { draft: CareDraft; target: CareTarget }[]): Promise<void> {
  const { error } = await supabase
    .schema('gear')
    .from('care_task')
    .insert(
      tasks.map(({ draft, target }) => ({
        item_id: 'itemId' in target ? target.itemId : null,
        type_id: 'typeId' in target ? target.typeId : null,
        ...(target.householdId === undefined ? {} : { household_id: target.householdId }),
        title: draft.title.trim(),
        instructions: blankToNull(draft.instructions),
        interval_days: draft.intervalDays,
        starts_on: todayLocal(),
      })),
      // A row without a household takes the column's default, not null.
      { defaultToNull: false },
    );
  failOn(error);
}

export async function updateCareTask(id: number, draft: CareDraft): Promise<void> {
  const { error } = await supabase
    .schema('gear')
    .from('care_task')
    .update({ title: draft.title.trim(), instructions: blankToNull(draft.instructions), interval_days: draft.intervalDays })
    .eq('id', id);
  failOn(error);
}

export async function deleteCareTask(id: number): Promise<void> {
  const { error } = await supabase.schema('gear').from('care_task').delete().eq('id', id);
  failOn(error);
}

// "Log it": a maintenance event, titled with the task, tied to it.
export async function logCareDone(task: { careTaskId: number; title: string }, itemId: number, occurredOn: string, notes: string): Promise<void> {
  const { error } = await supabase.schema('gear').from('item_event').insert({
    item_id: itemId,
    care_task_id: task.careTaskId,
    kind: 'maintenance',
    occurred_on: occurredOn,
    title: task.title,
    notes: blankToNull(notes),
  });
  failOn(error);
}

// "every 365 days", "every day", or "as needed".
export function intervalLabel(days: number | null): string {
  if (days === null) return 'as needed';
  return days === 1 ? 'every day' : `every ${days} days`;
}

// Typed days to a whole number from 1 to 3,650: null for empty, 'invalid' otherwise.
export function inputToDays(text: string): number | null | 'invalid' {
  const trimmed = text.trim();
  if (trimmed === '') return null;
  const value = Number(trimmed);
  if (!Number.isInteger(value) || value < 1 || value > 3650) return 'invalid';
  return value;
}
