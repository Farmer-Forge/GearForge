import { useState } from 'react';
import { useNavigate } from 'react-router';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { createList } from '../../lib/lists.ts';
import { saveTripDates } from '../../lib/trips.ts';

export default function NewTripPage() {
  const navigate = useNavigate();
  const [name, setName] = useState('');
  const [start, setStart] = useState('');
  const [end, setEnd] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const backwards = start !== '' && end !== '' && end < start;

  async function submit() {
    setBusy(true);
    setError(null);
    try {
      const id = await createList('trip', name);
      await saveTripDates(id, { start: start || null, end: end || null }, { start: null, end: null });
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
            <Button type="submit" variant="primary" disabled={busy || name.trim() === '' || backwards}>
              Create trip
            </Button>
          </form>
        </Card>
      </div>
    </div>
  );
}
