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

export default function NewKitPage() {
  const navigate = useNavigate();
  const [name, setName] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function submit() {
    setBusy(true);
    setError(null);
    try {
      const id = await createList('kit', name);
      navigate(`/kits/${id}`, { replace: true });
    } catch (err) {
      setError(errorMessage(err));
      setBusy(false);
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader
        title="New kit"
        back={
          <ButtonLink to="/kits" variant="ghost">
            ← Back to kits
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
            {error && <Alert tone="danger">Couldn't create the kit: {error}</Alert>}
            <Input
              label="Name"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              help="Such as Day hike kit or Cook kit. You add gear and other kits to it next."
            />
            <Button type="submit" variant="primary" disabled={busy || name.trim() === ''}>
              Create kit
            </Button>
          </form>
        </Card>
      </div>
    </div>
  );
}
