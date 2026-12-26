import { useCallback, useState } from 'react';
import { Link } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import MenuTitle from '../../components/ui/MenuTitle.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { loadLists } from '../../lib/lists.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatMaybeTypical } from '../../lib/weight.ts';

export default function KitListPage() {
  const { weightUnit } = useAccount();
  const load = useCallback(() => loadLists('kit'), []);
  const { state } = useLoad(load);
  const [showArchived, setShowArchived] = useState(false);

  const newKit = (
    <ButtonLink to="/kits/new" variant="primary">
      New kit
    </ButtonLink>
  );
  const readyMade = (
    <ButtonLink to="/kits/start" variant="secondary">
      Ready-made kits
    </ButtonLink>
  );
  const kits = state.status === 'ready' ? state.data.filter((k) => showArchived || k.isActive) : [];

  return (
    <div className="space-y-4">
      <MenuTitle>Kits</MenuTitle>
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">Your kits couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && state.data.length === 0 && (
        <EmptyState
          title="No kits yet."
          description="Start from ready-made kits, such as a backpacking kit or a vehicle kit, or make your own and add gear to it."
          action={
            <div className="flex flex-wrap justify-center gap-2">
              {readyMade}
              {newKit}
            </div>
          }
        />
      )}
      {state.status === 'ready' && state.data.length > 0 && (
        <>
          <div className="flex flex-wrap items-center gap-2">
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setShowArchived(e.target.checked)} />
            <div className="ml-auto flex flex-wrap gap-2">
              {readyMade}
              {newKit}
            </div>
          </div>
          <Table>
            <THead>
              <Th>Name</Th>
              <Th numeric>Items</Th>
              <Th numeric>Total</Th>
              <Th numeric>Base</Th>
            </THead>
            <TBody>
              {kits.map((kit) => (
                <Tr key={kit.id}>
                  <Td>
                    <div className="flex flex-wrap items-center gap-2">
                      <Link to={`/kits/${kit.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {kit.name}
                      </Link>
                      {!kit.isActive && <Badge tone="neutral">archived</Badge>}
                    </div>
                  </Td>
                  <Td numeric>{kit.weight?.itemCount ?? 0}</Td>
                  <Td numeric>{formatMaybeTypical(kit.weight?.totalG ?? 0, weightUnit, (kit.weight?.typicalCount ?? 0) > 0)}</Td>
                  <Td numeric>{formatMaybeTypical(kit.weight?.baseG ?? 0, weightUnit, (kit.weight?.typicalCount ?? 0) > 0)}</Td>
                </Tr>
              ))}
            </TBody>
          </Table>
        </>
      )}
    </div>
  );
}
