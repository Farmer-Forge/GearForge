import { newUuid } from './ids.ts';
import type { GearItem } from './items.ts';
import type { KitTemplate, Library, LibraryItem } from './library.ts';

// The choices a person makes on the Ready-made kits pages (spec 2026-12-15,
// section 7), as plain data: nothing here reads or saves anything, and every
// function returns a new draft.
//
// A line is one entry of a kit. What it stands for is a piece: one thing the
// person has or still needs. Lines of different kits that call for the same
// library item share a piece, so one headlamp is ticked once and is in both
// kits; "This kit has its own" gives a line a piece of its own, and a first
// aid or repair kit's lines always have theirs.

// chosen: how the piece came to be gear the person already has: the app found
// it ('found'), they picked it ('picked'), or not at all (null: a new item).
export type Piece = {
  itemId: number | null;
  chosen: 'found' | 'picked' | null;
  isHad: boolean;
  // Whether that gear was still needed when the draft last looked at it.
  wasNeeded: boolean;
  name: string;
  brand: string;
  weightG: number | null;
};

export type DraftLine = { itemKey: string; quantity: number; isWorn: boolean; isOut: boolean; isOwn: boolean };

// parentRef: the kit this small kit goes into; null for a kit picked in step 1.
export type DraftKit = {
  ref: string;
  templateKey: string;
  parentRef: string | null;
  name: string;
  isOut: boolean;
  isAlwaysSeparate: boolean;
  lines: DraftLine[];
};

export type KitDraft = {
  version: 1;
  requestId: string;
  // Sent to be saved, and no answer came: it may be saved already, so nothing
  // in it changes until an answer does.
  isSent: boolean;
  step: 1 | 2 | 3;
  picks: string[];
  kits: DraftKit[];
  pieces: Record<string, Piece>;
};

// What the draft is worked out against: the library, the person's active gear
// in their own list, and the names their kits already have.
export type StartContext = { library: Library; items: GearItem[]; kitNames: string[] };

export function newDraft(): KitDraft {
  return { version: 1, requestId: newUuid(), isSent: false, step: 1, picks: [], kits: [], pieces: {} };
}

// The kits that will be made: a small kit left out is not one of them.
export function keptKits(draft: KitDraft): DraftKit[] {
  return draft.kits.filter((k) => !k.isOut);
}

export function pieceRef(kit: DraftKit, line: DraftLine): string {
  return line.isOwn ? `${kit.ref}/${line.itemKey}` : line.itemKey;
}

export function pieceOf(draft: KitDraft, kit: DraftKit, line: DraftLine): Piece {
  return draft.pieces[pieceRef(kit, line)] ?? newPiece();
}

function newPiece(): Piece {
  return { itemId: null, chosen: null, isHad: false, wasNeeded: false, name: '', brand: '', weightG: null };
}

// The person's own gear to offer for a library item: the one added first that
// came from it and doesn't belong to one kit only.
function findItem(items: GearItem[], itemKey: string): GearItem | null {
  const found = items.filter((i) => i.source?.key === itemKey && !i.source.isSeparate);
  return found.length === 0 ? null : found.reduce((a, b) => (b.id < a.id ? b : a));
}

function sharedPiece(items: GearItem[], itemKey: string): Piece {
  const found = findItem(items, itemKey);
  return found ? { ...newPiece(), itemId: found.id, chosen: 'found', isHad: !found.isNeeded, wasNeeded: found.isNeeded } : newPiece();
}

// "Car camping first aid kit", or with " 2" (then 3 …) when the name is taken.
function freeName(name: string, taken: Set<string>): string {
  let free = name;
  for (let n = 2; taken.has(free.toLowerCase()); n += 1) free = `${name} ${n}`;
  taken.add(free.toLowerCase());
  return free;
}

// Every line has its piece, and no kit holds one of the person's items twice:
// a later line that would gets a new piece of its own instead.
function settle(draft: KitDraft, items: GearItem[]): KitDraft {
  const pieces: Record<string, Piece> = {};
  const kits = draft.kits.map((kit) => {
    const used = new Set<number>();
    const lines = kit.lines.map((line) => {
      const ref = pieceRef(kit, line);
      const piece = draft.pieces[ref] ?? pieces[ref] ?? (line.isOwn ? newPiece() : sharedPiece(items, line.itemKey));
      const isTwice = !line.isOut && piece.itemId !== null && used.has(piece.itemId);
      if (!isTwice) {
        if (!line.isOut && piece.itemId !== null) used.add(piece.itemId);
        pieces[ref] = piece;
        return line;
      }
      const own = { ...line, isOwn: true };
      pieces[pieceRef(kit, own)] = { ...newPiece(), isHad: false };
      return own;
    });
    return { ...kit, lines };
  });
  return { ...draft, kits, pieces };
}

function draftLines(template: KitTemplate): DraftLine[] {
  return template.entries.map((e) => ({
    itemKey: e.item.key,
    quantity: e.quantity,
    isWorn: e.isWorn,
    isOut: false,
    isOwn: template.isAlwaysSeparate,
  }));
}

// Step 1 to step 2: the picked kits, each followed by its small kits, in the
// library's order. A kit picked before keeps everything chosen in it.
export function buildKits(draft: KitDraft, context: StartContext): KitDraft {
  const kept = new Map(draft.kits.map((k) => [k.ref, k]));
  const picked = context.library.templates.filter((t) => draft.picks.includes(t.key));
  const wanted = picked.flatMap((t) => [
    { ref: t.key, template: t, parentRef: null as string | null, name: t.name },
    ...t.small.map((s) => ({ ref: `${t.key}/${s.template.key}`, template: s.template, parentRef: t.key as string | null, name: s.copyName })),
  ]);
  const taken = new Set([...context.kitNames, ...wanted.flatMap((w) => kept.get(w.ref)?.name ?? [])].map((n) => n.trim().toLowerCase()));
  const kits = wanted.map(
    (w): DraftKit =>
      kept.get(w.ref) ?? {
        ref: w.ref,
        templateKey: w.template.key,
        parentRef: w.parentRef,
        name: freeName(w.name, taken),
        isOut: false,
        isAlwaysSeparate: w.template.isAlwaysSeparate,
        lines: draftLines(w.template),
      },
  );
  return settle({ ...draft, kits, step: 2 }, context.items);
}

// The first kept kit that uses a shared piece shows its tick; the others say
// "Same one as in …".
export function leaderOf(draft: KitDraft, itemKey: string): DraftKit | null {
  return keptKits(draft).find((k) => k.lines.some((l) => l.itemKey === itemKey && !l.isOwn && !l.isOut)) ?? null;
}

export function changeKit(draft: KitDraft, ref: string, change: Partial<Pick<DraftKit, 'name' | 'isOut'>>): KitDraft {
  return { ...draft, kits: draft.kits.map((k) => (k.ref === ref ? { ...k, ...change } : k)) };
}

export function changeLine(
  draft: KitDraft,
  items: GearItem[],
  kitRef: string,
  itemKey: string,
  change: Partial<Pick<DraftLine, 'isOut' | 'isOwn'>>,
): KitDraft {
  const withLine = (d: KitDraft, lineChange: Partial<DraftLine>): KitDraft => ({
    ...d,
    kits: d.kits.map((k) => (k.ref === kitRef ? { ...k, lines: k.lines.map((l) => (l.itemKey === itemKey ? { ...l, ...lineChange } : l)) } : k)),
  });
  const next = withLine(draft, change);
  const kit = next.kits.find((k) => k.ref === kitRef);
  const line = kit?.lines.find((l) => l.itemKey === itemKey);
  if (!kit || !line || line.isOut) return settle(next, items);
  // The line that changed gives way: gear another line of this kit uses by now
  // stays there, and this one starts with a new piece of its own.
  const { itemId } = next.pieces[pieceRef(kit, line)] ?? (line.isOwn ? newPiece() : sharedPiece(items, itemKey));
  const isUsed = itemId !== null && kit.lines.some((l) => l !== line && !l.isOut && pieceOf(next, kit, l).itemId === itemId);
  if (!isUsed) return settle(next, items);
  const pieces = { ...next.pieces, [pieceRef(kit, { ...line, isOwn: true })]: newPiece() };
  return settle({ ...withLine(next, { isOwn: true }), pieces }, items);
}

export function changePiece(draft: KitDraft, items: GearItem[], ref: string, change: Partial<Piece>): KitDraft {
  const piece = draft.pieces[ref];
  if (!piece) return draft;
  const next = { ...piece, ...change };
  if (next.itemId !== piece.itemId) next.wasNeeded = items.find((i) => i.id === next.itemId)?.isNeeded ?? false;
  return settle({ ...draft, pieces: { ...draft.pieces, [ref]: next } }, items);
}

// "I have all of these": every line still in this kit.
export function haveAll(draft: KitDraft, kitRef: string): KitDraft {
  const kit = draft.kits.find((k) => k.ref === kitRef);
  if (!kit) return draft;
  const pieces = { ...draft.pieces };
  for (const line of kit.lines) {
    const ref = pieceRef(kit, line);
    if (!line.isOut && pieces[ref]) pieces[ref] = { ...pieces[ref], isHad: true };
  }
  return { ...draft, pieces };
}

const isOf = (item: GearItem, typeId: number) => item.typeId === typeId || item.otherTypes.some((t) => t.id === typeId);

// Gear the person could use for a line: theirs, active, of the library item's
// type (as its main type or another), not one kit's only, not still needed, and not already in a kit that
// uses this piece.
export function usableItems(draft: KitDraft, items: GearItem[], ref: string, libraryItem: LibraryItem): GearItem[] {
  const taken = new Set<number>();
  for (const kit of keptKits(draft)) {
    const lines = kit.lines.filter((l) => !l.isOut);
    if (!lines.some((l) => pieceRef(kit, l) === ref)) continue;
    for (const line of lines) {
      const itemId = pieceOf(draft, kit, line).itemId;
      if (itemId !== null) taken.add(itemId);
    }
  }
  return items.filter((i) => isOf(i, libraryItem.typeId) && !i.source?.isSeparate && !i.isNeeded && !taken.has(i.id));
}

// The pieces the kept kits use, each once, in the order the pages show them.
export type UsedPiece = { ref: string; itemKey: string; piece: Piece; isSeparate: boolean; kitName: string };

export function usedPieces(draft: KitDraft): UsedPiece[] {
  const used = new Map<string, UsedPiece>();
  for (const kit of keptKits(draft)) {
    for (const line of kit.lines) {
      const ref = pieceRef(kit, line);
      if (line.isOut || used.has(ref)) continue;
      used.set(ref, { ref, itemKey: line.itemKey, piece: pieceOf(draft, kit, line), isSeparate: line.isOwn, kitName: kit.name });
    }
  }
  return [...used.values()];
}

export function neededCount(draft: KitDraft): number {
  return usedPieces(draft).filter((p) => !p.piece.isHad).length;
}

// The two lists gear.create_kits_from_templates takes.
export type KitRequestItem = {
  ref: string;
  library_item: string;
  item_id?: number;
  is_needed: boolean;
  is_separate?: boolean;
  name?: string;
  brand?: string;
  weight_g?: number;
};
export type KitRequestKit = {
  ref: string;
  name: string;
  entries: { item_ref: string; quantity: number; is_worn: boolean }[];
  children: string[];
};

export function kitRequest(draft: KitDraft): { items: KitRequestItem[]; kits: KitRequestKit[] } {
  const items = usedPieces(draft).map(({ ref, itemKey, piece, isSeparate }): KitRequestItem => {
    if (piece.itemId !== null) return { ref, library_item: itemKey, item_id: piece.itemId, is_needed: !piece.isHad };
    const name = piece.name.trim();
    const brand = piece.brand.trim();
    return {
      ref,
      library_item: itemKey,
      is_needed: !piece.isHad,
      is_separate: isSeparate,
      // What the last step collects is only about gear they have.
      ...(piece.isHad && name !== '' ? { name } : {}),
      ...(piece.isHad && brand !== '' ? { brand } : {}),
      ...(piece.isHad && piece.weightG !== null ? { weight_g: piece.weightG } : {}),
    };
  });
  const kept = keptKits(draft);
  const kits = kept.map((kit) => ({
    ref: kit.ref,
    name: kit.name.trim(),
    entries: kit.lines
      .filter((l) => !l.isOut)
      .map((l) => ({ item_ref: pieceRef(kit, l), quantity: l.quantity, is_worn: l.isWorn })),
    children: kept.filter((k) => k.parentRef === kit.ref).map((k) => k.ref),
  }));
  return { items, kits };
}

// A draft kept in the browser, against the library and the gear as they are
// now: a line whose library item was retired, or whose gear is gone, is
// dropped. dropped says how many, so the page can tell the person. Gear they
// got, or marked as needed, since the draft last looked changes its tick too.
export function refreshDraft(draft: KitDraft, context: StartContext): { draft: KitDraft; dropped: number } {
  if (draft.isSent) return { draft, dropped: 0 };
  const byId = new Map(context.items.map((i) => [i.id, i]));
  const pieces = Object.fromEntries(
    Object.entries(draft.pieces).map(([ref, piece]) => {
      const item = piece.itemId === null ? undefined : byId.get(piece.itemId);
      const isChanged = item !== undefined && item.isNeeded !== piece.wasNeeded;
      return [ref, isChanged ? { ...piece, isHad: !item.isNeeded, wasNeeded: item.isNeeded } : piece];
    }),
  );
  const templates = new Set(context.library.templates.map((t) => t.key));
  let dropped = 0;
  const kits = draft.kits.map((kit) => ({
    ...kit,
    lines: kit.lines.filter((line) => {
      const { itemId } = pieceOf(draft, kit, line);
      const isKept = context.library.byKey.has(line.itemKey) && (itemId === null || byId.has(itemId));
      if (!isKept && !line.isOut && !kit.isOut) dropped += 1;
      return isKept;
    }),
  }));
  return { draft: settle({ ...draft, kits, pieces, picks: draft.picks.filter((p) => templates.has(p)) }, context.items), dropped };
}
