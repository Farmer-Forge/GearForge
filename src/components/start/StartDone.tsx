import { Link } from 'react-router';
import Alert from '../ui/Alert.tsx';
import ButtonLink from '../ui/ButtonLink.tsx';
import Card from '../ui/Card.tsx';

export type DoneKit = { id: number; name: string; isInside: boolean };

type StartDoneProps = { kits: DoneKit[]; neededCount: number; wasAlreadyDone: boolean };

// The last page: the kits that were made, and what to do next.
export default function StartDone({ kits, neededCount, wasAlreadyDone }: StartDoneProps) {
  const tripKits = kits.filter((k) => !k.isInside).map((k) => `kit=${k.id}`);
  return (
    <div className="max-w-md space-y-4">
      <h2 className="font-display text-2xl text-gray-900">Your kits are ready</h2>
      {wasAlreadyDone && <Alert tone="info">Your kits had already been saved. You can change them on their own pages.</Alert>}
      <Card>
        <ul className="space-y-1 text-sm">
          {kits.map((kit) => (
            <li key={kit.id} className={kit.isInside ? 'pl-6' : 'font-semibold'}>
              <Link to={`/kits/${kit.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                {kit.name}
              </Link>
            </li>
          ))}
        </ul>
      </Card>
      <p className="text-sm text-gray-700">
        {neededCount === 0 ? (
          'You have everything they call for.'
        ) : (
          <>
            You still need{' '}
            <Link to="/gear?need=1" className="text-accent-600 hover:text-accent-700 hover:underline">
              {neededCount === 1 ? '1 thing' : `${neededCount} things`}
            </Link>
            .
          </>
        )}
      </p>
      <div className="flex flex-wrap items-center gap-3">
        <ButtonLink to={`/trips/new?${tripKits.join('&')}`} variant="primary">
          Plan a trip with these
        </ButtonLink>
        <ButtonLink to="/gear" variant="ghost">
          Go to my gear
        </ButtonLink>
      </div>
    </div>
  );
}
