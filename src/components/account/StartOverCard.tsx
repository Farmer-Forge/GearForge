import { useState } from 'react';
import { useAccount } from '../../auth/account.ts';
import { errorMessage } from '../../lib/errors.ts';
import { loadStartOverCounts, startOver } from '../../lib/startOver.ts';
import { useLoad } from '../../lib/useLoad.ts';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Input from '../ui/Input.tsx';
import Spinner from '../ui/Spinner.tsx';

const CONFIRM = 'START OVER';

function counted(n: number, one: string, many: string): string {
  return `${n} ${n === 1 ? one : many}`;
}

// Start over, for admins only (spec 2026-12-20, section 7): says what goes
// and what stays, and does nothing until START OVER is typed. Afterwards the
// account reloads, and first-time setup starts, as for a new person.
export default function StartOverCard() {
  const account = useAccount();
  const { state } = useLoad(loadStartOverCounts);
  const [typed, setTyped] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function go() {
    setBusy(true);
    setError(null);
    try {
      await startOver();
      await account.refresh();
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  return (
    <Card>
      <section aria-label="Start over" className="space-y-3">
        <h2 className="font-display text-xl text-danger-700">Start over</h2>
        <p className="text-sm text-gray-700">
          For trying Gear the way a new person would. It deletes everything you have here, then takes you through first-time setup again.
          There is no undo.
        </p>
        {state.status === 'loading' && <Spinner />}
        {state.status === 'error' && <Alert tone="danger">What would be deleted couldn't be counted: {state.error}</Alert>}
        {state.status === 'ready' && (
          <p className="text-sm text-gray-700">
            Deleted: {counted(state.data.items, 'piece of gear', 'pieces of gear')}, {counted(state.data.kits, 'kit', 'kits')},{' '}
            {counted(state.data.trips, 'trip', 'trips')}, {counted(state.data.locations, 'location', 'locations')} and{' '}
            {counted(state.data.photos, 'photo', 'photos')}, with all their history and care tasks. Kept: your account, your admin rights
            and your name.
          </p>
        )}
        <Input label={`Type ${CONFIRM} to confirm`} autoComplete="off" value={typed} onChange={(e) => setTyped(e.target.value)} />
        {error && <Alert tone="danger">Couldn't start over: {error}</Alert>}
        <Button variant="danger" disabled={busy || typed !== CONFIRM || state.status !== 'ready'} onClick={() => void go()}>
          {busy ? 'Starting over…' : 'Start over'}
        </Button>
      </section>
    </Card>
  );
}
