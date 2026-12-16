import { useCallback, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { createList, loadKitChoices, renameList, saveKits, type KitChoice } from '../../lib/lists.ts';
import { loadTripDates, saveTripDates, type TripDates } from '../../lib/trips.ts';
import { useLoad } from '../../lib/useLoad.ts';

// How far a kit inside another is set in (three levels, then no further).
const INDENT = ['', 'pl-6', 'pl-12', 'pl-16'];

const NO_DATES: TripDates = { start: null, end: null };

// A new trip: its name, its dates, and the kits to take (spec 2026-12-15).
// The last page of Ready-made kits links here with its kits in the address
// (?kit=12&kit=15), already ticked.
export default function NewTripPage() {
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const { state, reload } = useLoad(useCallback(() => loadKitChoices(), []));
  const [picked, setPicked] = useState<Set<number>>(() => new Set(params.getAll('kit').map(Number)));
  // The trip an earlier try made, with the name it has, so trying again goes
  // on with it instead of making a second one.
  const [made, setMade] = useState<{ id: number; name: string } | null>(null);
  const [name, setName] = useState('');
  const [start, setStart] = useState('');
  const [end, setEnd] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const backwards = start !== '' && end !== '' && end < start;

  // A trip isn't made without the kits that were chosen for it.
  const isWaitingForKits = state.status === 'loading' || (state.status === 'error' && picked.size > 0);
  const kits: KitChoice[] = state.status === 'ready' ? state.data : [];

  function pick(id: number, isPicked: boolean) {
    const next = new Set(picked);
    if (isPicked) next.add(id);
    else next.delete(id);
    setPicked(next);
  }

  async function submit() {
    setBusy(true);
    setError(null);
    try {
      const id = made?.id ?? (await createList('trip', name));
      if (made && made.name !== name) await renameList(id, name);
      setMade({ id, name });
      // On another try, some of it may be saved: only the difference is written.
      const current = made ? (await loadTripDates([id])).get(id) : undefined;
      await saveTripDates(id, { start: start || null, end: end || null }, current ?? NO_DATES);
      // Only kits that are listed: one in the address may be gone.
      await saveKits(id, [...new Set(kits.map((k) => k.id))].filter((k) => picked.has(k)));
      navigate(`/trips/${id}`, { replace: true });
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader
        title="New trip"
        back={
          <ButtonLink to="/trips" variant="ghost">
            ← Back to trips
          </ButtonLink>
        }
      />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void submit();
            }}
          >
            {error && <Alert tone="danger">Couldn't create the trip: {error}</Alert>}
            <Input label="Name" required value={name} onChange={(e) => setName(e.target.value)} help="Such as Boundary Waters." />
            <Input label="Start date" type="date" value={start} onChange={(e) => setStart(e.target.value)} help="Optional." />
            <Input
              label="End date"
              type="date"
              value={end}
              onChange={(e) => setEnd(e.target.value)}
              error={backwards ? 'The end date is before the start date.' : null}
            />
            <fieldset className="space-y-2">
              <legend className="mb-1 text-sm font-semibold text-gray-900">Kits to take</legend>
              {state.status === 'loading' && <Spinner />}
              {state.status === 'error' && (
                <Alert tone="danger">
                  Your kits couldn't be loaded: {state.error}.{' '}
                  <Button variant="ghost" onClick={() => void reload()}>
                    Load them again
                  </Button>
                </Alert>
              )}
              {state.status === 'ready' && kits.length === 0 && (
                <p className="text-sm text-gray-500">
                  No kits yet.{' '}
                  <Link to="/kits/start" className="text-accent-600 hover:text-accent-700 hover:underline">
                    Start from ready-made kits
                  </Link>
                  , or add gear to the trip next.
                </p>
              )}
              {kits.map((kit, i) => (
                // A kit inside two kits is listed under both.
                <div key={`${i}-${kit.id}`} className={INDENT[Math.min(kit.depth, INDENT.length - 1)]}>
                  <Checkbox label={kit.name} checked={picked.has(kit.id)} onChange={(e) => pick(kit.id, e.target.checked)} />
                </div>
              ))}
              {kits.some((k) => k.depth > 0) && <p className="text-sm text-gray-500">A kit brings the small kits inside it.</p>}
            </fieldset>
            <Button type="submit" variant="primary" disabled={busy || isWaitingForKits || name.trim() === '' || backwards}>
              Create trip
            </Button>
          </form>
        </Card>
      </div>
    </div>
  );
}
