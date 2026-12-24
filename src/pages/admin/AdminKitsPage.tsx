import { useState } from 'react';
import { Link } from 'react-router';
import KitForm from '../../components/admin/KitForm.tsx';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { addKit, isKitOffered, loadAdminKits } from '../../lib/libraryAdmin.ts';
import { useLoad } from '../../lib/useLoad.ts';

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

// Ready-made kits (spec 2026-12-20, section 6): every kit, by group in the
// wizard's order, active and retired. An admin adds one here and changes it
// on its own page. Small kits inside kits are shown, and come from migrations.
export default function AdminKitsPage() {
  const { state, reload } = useLoad(loadAdminKits);
  const [added, setAdded] = useState<{ key: string; name: string } | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [formKey, setFormKey] = useState(0);

  const kits = state.status === 'ready' ? state.data : [];
  const groups = [...new Set(kits.map((k) => k.groupName))];

  return (
    <div className="space-y-4">
      <PageHeader title="Ready-made kits" back={BACK} />
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The ready-made kits couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && (
        <>
          <div className="max-w-md">
            <Card>
              <div className="space-y-3">
                <h2 className="font-display text-xl text-gray-900">New kit</h2>
                <KitForm
                  key={formKey}
                  groups={groups}
                  initial={null}
                  submitLabel="Add kit"
                  busy={busy}
                  onSave={(input) => {
                    setBusy(true);
                    setError(null);
                    setAdded(null);
                    addKit(input)
                      .then(async (key) => {
                        setAdded({ key, name: input.name.trim() });
                        setFormKey((n) => n + 1);
                        await reload();
                      })
                      .catch((err: unknown) => setError(errorMessage(err)))
                      .finally(() => setBusy(false));
                  }}
                />
              </div>
            </Card>
          </div>
          {added && (
            <Alert tone="success">
              Added {added.name}. It isn't offered until it holds something:{' '}
              <Link to={`/admin/kits/${added.key}`} className="font-semibold underline">
                add its gear
              </Link>
              .
            </Alert>
          )}
          {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
          {groups.map((group) => (
            <section key={group} aria-label={group} className="space-y-2">
              <h2 className="font-display text-xl text-gray-900">{group}</h2>
              <Table>
                <THead>
                  <Th>Kit</Th>
                  <Th numeric>Items</Th>
                  <Th>Small kits inside</Th>
                </THead>
                <TBody>
                  {kits
                    .filter((k) => k.groupName === group)
                    .map((k) => (
                      <Tr key={k.key}>
                        <Td>
                          <span className="flex flex-wrap items-center gap-2">
                            <Link to={`/admin/kits/${k.key}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                              {k.name}
                            </Link>
                            {!k.isActive && <Badge>Retired</Badge>}
                            {k.isActive && !isKitOffered(k, kits) && <Badge tone="warning">Not offered: holds nothing</Badge>}
                          </span>
                        </Td>
                        <Td numeric>{k.entries.length}</Td>
                        <Td>{k.small.map((s) => s.name).join(', ')}</Td>
                      </Tr>
                    ))}
                </TBody>
              </Table>
            </section>
          ))}
          {groups.length > 0 && <p className="text-sm text-gray-500">Small kits inside kits are set up by migration for now.</p>}
        </>
      )}
    </div>
  );
}
