import { useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { addType, loadAdminTypes, renameType, type AdminType } from '../../lib/admin.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { forgetVocabulary } from '../../lib/vocabulary.ts';

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

// Gear types (spec 2026-11-21, section 5): add one, or rename one. A new
// type gets the standard fields (weight, brand, model, consumable) and the
// purchase and condition fields (spec 2026-11-27, section 6). The key
// is made from the name once and never changes. There is no delete.
export default function AdminTypesPage() {
  const { state, reload } = useLoad(loadAdminTypes);
  const [name, setName] = useState('');
  const [editing, setEditing] = useState<AdminType | null>(null);
  const [newName, setNewName] = useState('');
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<string>) {
    setBusy(true);
    setError(null);
    setMessage(null);
    try {
      setMessage(await action());
      forgetVocabulary();
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader title="Gear types" back={BACK} />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void run(async () => {
                const key = await addType(name);
                setName('');
                return `Added, with the key ${key}.`;
              });
            }}
          >
            <Input
              label="New type"
              required
              maxLength={60}
              value={name}
              onChange={(e) => setName(e.target.value)}
              help="It gets the standard fields (weight, brand, model and consumable) and the purchase and condition fields. Gear types are shared by every app on this project built on ForgeDB."
            />
            <Button type="submit" variant="primary" disabled={busy || name.trim() === ''}>
              Add type
            </Button>
          </form>
        </Card>
      </div>
      {message && <Alert tone="success">{message}</Alert>}
      {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The types couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <Table>
          <THead>
            <Th>Name</Th>
            <Th>Key</Th>
            <Th numeric>Items</Th>
            <Th />
          </THead>
          <TBody>
            {state.data.map((t) => (
              <Tr key={t.key}>
                <Td>
                  {editing?.key === t.key ? (
                    <form
                      className="flex flex-wrap items-end gap-2"
                      onSubmit={(e) => {
                        e.preventDefault();
                        void run(async () => {
                          await renameType(t.key, newName);
                          setEditing(null);
                          return 'Renamed. The key stays the same.';
                        });
                      }}
                    >
                      <Input label={`New name for ${t.name}`} required maxLength={60} value={newName} onChange={(e) => setNewName(e.target.value)} />
                      <Button type="submit" variant="primary" disabled={busy || newName.trim() === ''}>
                        Save
                      </Button>
                      <Button variant="ghost" onClick={() => setEditing(null)}>
                        Cancel
                      </Button>
                    </form>
                  ) : (
                    t.name
                  )}
                </Td>
                <Td>{t.key}</Td>
                <Td numeric>{t.itemCount}</Td>
                <Td>
                  {editing?.key !== t.key && (
                    <Button
                      disabled={busy}
                      onClick={() => {
                        setEditing(t);
                        setNewName(t.name);
                      }}
                    >
                      Rename
                    </Button>
                  )}
                </Td>
              </Tr>
            ))}
          </TBody>
        </Table>
      )}
    </div>
  );
}
