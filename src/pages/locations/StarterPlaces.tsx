import { useState } from 'react';
import Button from '../../components/ui/Button.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import type { Locations } from '../../lib/locations.ts';
import { STARTER_PLACES, hasPlace, pickKey, type PlacePick } from '../../lib/starterPlaces.ts';

type StarterPlacesProps = {
  locations: Locations;
  busy: boolean;
  onAdd: (picks: PlacePick[]) => void;
  onCancel?: () => void;
};

// Common places to tick (Design.md: Starter choices). A place inside another
// brings its outer place along; a place the person has is ticked and fixed.
export default function StarterPlaces({ locations, busy, onAdd, onCancel }: StarterPlacesProps) {
  const [picks, setPicks] = useState<PlacePick[]>([]);
  const picked = (p: PlacePick) => picks.some((x) => pickKey(x) === pickKey(p));
  const wanted = picks.filter((p) => !hasPlace(locations, p));

  function toggle(pick: PlacePick, on: boolean) {
    if (!on) {
      // Without the outer place there is nothing for the inner ones to be in.
      setPicks(picks.filter((p) => (pick.inside === null ? p.top !== pick.top : pickKey(p) !== pickKey(pick))));
      return;
    }
    const top: PlacePick = { top: pick.top, inside: null };
    const next = [...picks, pick];
    setPicks(pick.inside !== null && !picked(top) ? [...next, top] : next);
  }

  function box(pick: PlacePick) {
    const has = hasPlace(locations, pick);
    const name = pick.inside ?? pick.top;
    return (
      <Checkbox
        label={has ? `${name} (you have it)` : name}
        aria-label={pick.inside === null ? pick.top : `${pick.inside} in ${pick.top}`}
        checked={has || picked(pick)}
        disabled={has || busy}
        onChange={(e) => toggle(pick, e.target.checked)}
      />
    );
  }

  return (
    <Card>
      <section aria-labelledby="starter-places-title" className="space-y-3">
        <h2 id="starter-places-title" className="font-display text-xl text-gray-900">
          Common places
        </h2>
        <p className="text-sm text-gray-500">Tick where you keep gear. You can rename, move or delete them later.</p>
        <div className="grid gap-x-6 gap-y-4 sm:grid-cols-2 lg:grid-cols-4">
          {STARTER_PLACES.map((place) => (
            <div key={place.name} className="space-y-1">
              {box({ top: place.name, inside: null })}
              {place.inside.length > 0 && (
                <ul className="space-y-1 pl-7">
                  {place.inside.map((inside) => (
                    <li key={inside}>{box({ top: place.name, inside })}</li>
                  ))}
                </ul>
              )}
            </div>
          ))}
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <Button variant="primary" disabled={busy || wanted.length === 0} onClick={() => onAdd(wanted)}>
            {wanted.length === 0 ? 'Add places' : wanted.length === 1 ? 'Add 1 place' : `Add ${wanted.length} places`}
          </Button>
          {onCancel && (
            <Button variant="ghost" onClick={onCancel}>
              Cancel
            </Button>
          )}
        </div>
      </section>
    </Card>
  );
}
