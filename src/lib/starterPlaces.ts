import { addLocation, type Location, type Locations } from './locations.ts';

// Common places to keep gear (spec 2026-12-25, starter choices), offered on
// the Locations page. They are only a list to tick from: a place becomes the
// person's own location when they add it, and nothing ties it to this list.
export type StarterPlace = { name: string; inside: readonly string[] };

export const STARTER_PLACES: readonly StarterPlace[] = [
  { name: 'Garage', inside: ['Shelves', 'Overhead rack', 'Wall hooks', 'Gear bin'] },
  { name: 'Basement', inside: ['Shelves', 'Gear bin'] },
  { name: 'Gear closet', inside: ['Top shelf', 'Hanging rod', 'Floor'] },
  { name: 'Shed', inside: ['Shelves', 'Boat rack'] },
  { name: 'Vehicle', inside: ['Trunk', 'Roof box'] },
  { name: 'Camper or RV', inside: ['Cabinets', 'Outside storage'] },
  { name: 'Attic', inside: [] },
  { name: 'Storage unit', inside: [] },
];

const same = (a: string, b: string) => a.trim().toLowerCase() === b.trim().toLowerCase();

// The person's location of that name directly inside the parent (null: the top
// level), if they have one.
export function findPlace(locations: Locations, name: string, parentId: number | null): Location | null {
  return locations.list.find((l) => l.parentId === parentId && same(l.name, name)) ?? null;
}

// One place to tick: a top-level one, or one inside it.
export type PlacePick = { top: string; inside: string | null };
export const pickKey = (p: PlacePick) => `${p.top}/${p.inside ?? ''}`;

export function hasPlace(locations: Locations, pick: PlacePick): boolean {
  const top = findPlace(locations, pick.top, null);
  if (top === null || pick.inside === null) return top !== null;
  return findPlace(locations, pick.inside, top.id) !== null;
}

export function allPicks(): PlacePick[] {
  return STARTER_PLACES.flatMap((p) => [{ top: p.name, inside: null }, ...p.inside.map((inside) => ({ top: p.name, inside }))]);
}

// Adds the ticked places the person doesn't have yet, each top-level one
// before those inside it. One save per place: if one fails, those before it
// stay, and trying again adds only the rest.
export async function addPlaces(locations: Locations, picks: PlacePick[]): Promise<void> {
  for (const place of STARTER_PLACES) {
    const wanted = picks.filter((p) => p.top === place.name);
    if (wanted.length === 0) continue;
    const topId = findPlace(locations, place.name, null)?.id ?? (await addLocation(place.name, null));
    for (const { inside } of wanted) {
      if (inside !== null && findPlace(locations, inside, topId) === null) await addLocation(inside, topId);
    }
  }
}
