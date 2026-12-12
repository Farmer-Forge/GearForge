import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// The event log (spec 2026-11-30): what happened to an item, on a date.
// Plain inserts, updates and deletes on gear.item_event; row level security
// keeps each household to its own items.
export const EVENT_KINDS = ['maintenance', 'inspection', 'repair', 'modification', 'purchase', 'loan', 'milestone', 'note'] as const;
export type EventKind = (typeof EVENT_KINDS)[number];

export const KIND_LABELS: Record<EventKind, string> = {
  maintenance: 'Maintenance',
  inspection: 'Inspection',
  repair: 'Repair',
  modification: 'Modification',
  purchase: 'Purchase',
  loan: 'Loan',
  milestone: 'Milestone',
  note: 'Note',
};

export type ItemEvent = {
  id: number;
  kind: EventKind;
  occurredOn: string; // 'YYYY-MM-DD'
  title: string;
  notes: string | null;
  cost: number | null;
  performedBy: string | null;
};

// What the event form saves. Empty notes and names are stored as none.
export type EventDraft = {
  kind: EventKind;
  occurredOn: string;
  title: string;
  notes: string;
  cost: number | null;
  performedBy: string;
};

const COLUMNS = 'id, kind, occurred_on, title, notes, cost, performed_by';

function blankToNull(text: string): string | null {
  const trimmed = text.trim();
  return trimmed === '' ? null : trimmed;
}

function columns(draft: EventDraft) {
  return {
    kind: draft.kind,
    occurred_on: draft.occurredOn,
    title: draft.title.trim(),
    notes: blankToNull(draft.notes),
    cost: draft.cost,
    performed_by: blankToNull(draft.performedBy),
  };
}

// An item's events, newest first: by date, then the newest entry.
export async function loadEvents(itemId: number): Promise<ItemEvent[]> {
  const { data, error } = await supabase
    .schema('gear')
    .from('item_event')
    .select(COLUMNS)
    .eq('item_id', itemId)
    .order('occurred_on', { ascending: false })
    .order('id', { ascending: false });
  failOn(error);
  return (data ?? []).map((r) => ({
    id: r.id,
    kind: r.kind as EventKind,
    occurredOn: r.occurred_on,
    title: r.title,
    notes: r.notes,
    cost: r.cost,
    performedBy: r.performed_by,
  }));
}

export async function addEvent(itemId: number, draft: EventDraft): Promise<void> {
  const { error } = await supabase.schema('gear').from('item_event').insert({ item_id: itemId, ...columns(draft) });
  failOn(error);
}

export async function updateEvent(id: number, draft: EventDraft): Promise<void> {
  const { error } = await supabase.schema('gear').from('item_event').update(columns(draft)).eq('id', id);
  failOn(error);
}

export async function deleteEvent(id: number): Promise<void> {
  const { error } = await supabase.schema('gear').from('item_event').delete().eq('id', id);
  failOn(error);
}

// A cost as "$12.50".
export function formatCost(cost: number): string {
  return `$${cost.toFixed(2)}`;
}
