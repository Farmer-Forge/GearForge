import { useMemo, useState } from 'react';
import { Link } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Checkbox from '../../components/ui/Checkbox.tsx';
import Chip from '../../components/ui/Chip.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { isConsumable, itemText, itemWeight, loadItems } from '../../lib/items.ts';
import { useLoad } from '../../lib/useLoad.ts';
import { formatWeight } from '../../lib/weight.ts';

export default function GearListPage() {
  const { weightUnit } = useAccount();
  const { state } = useLoad(loadItems);
  const [typeKey, setTypeKey] = useState<string | null>(null);
  const [search, setSearch] = useState('');
  const [showArchived, setShowArchived] = useState(false);

  const items = useMemo(() => (state.status === 'ready' ? state.data : []), [state]);
  const shown = useMemo(() => items.filter((i) => showArchived || i.isActive), [items, showArchived]);
  // One chip per type the shown gear uses, by name.
  const types = useMemo(() => {
    const byKey = new Map<string, string>();
    for (const i of shown) if (i.typeKey && i.typeName) byKey.set(i.typeKey, i.typeName);
    return [...byKey].sort((a, b) => a[1].localeCompare(b[1]));
  }, [shown]);
  const needle = search.trim().toLowerCase();
  const rows = shown.filter((i) => (typeKey === null || i.typeKey === typeKey) && i.name.toLowerCase().includes(needle));

  const addItem = (
    <ButtonLink to="/gear/new" variant="primary">
      Add item
    </ButtonLink>
  );

  return (
    <div className="space-y-4">
      <PageHeader title="My gear" actions={addItem} />
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">Your gear couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && items.length === 0 && (
        <EmptyState title="No gear yet." description="Add your first item." action={addItem} />
      )}
      {state.status === 'ready' && items.length > 0 && (
        <>
          <div className="flex flex-wrap items-end gap-2">
            <div className="w-full sm:w-64">
              <Input label="Search by name" type="search" value={search} onChange={(e) => setSearch(e.target.value)} />
            </div>
            <Checkbox label="Show archived" checked={showArchived} onChange={(e) => setShowArchived(e.target.checked)} />
          </div>
          <div className="flex flex-wrap gap-2">
            <Chip selected={typeKey === null} onClick={() => setTypeKey(null)}>
              All
            </Chip>
            {types.map(([key, name]) => (
              <Chip key={key} selected={typeKey === key} onClick={() => setTypeKey(typeKey === key ? null : key)}>
                {name}
              </Chip>
            ))}
          </div>
          {rows.length === 0 ? (
            <EmptyState title="Nothing matches." description="Clear the search, or pick another type." />
          ) : (
            <Table>
              <THead>
                <Th>Name</Th>
                <Th>Type</Th>
                <Th>Brand</Th>
                <Th numeric>Weight</Th>
                <Th />
              </THead>
              <TBody>
                {rows.map((item) => (
                  <Tr key={item.id}>
                    <Td>
                      <Link to={`/gear/${item.id}`} className="text-accent-600 hover:text-accent-700 hover:underline">
                        {item.name}
                      </Link>
                    </Td>
                    <Td>{item.typeName ?? ''}</Td>
                    <Td>{itemText(item, 'brand')}</Td>
                    <Td numeric>{formatWeight(itemWeight(item), weightUnit)}</Td>
                    <Td>
                      <div className="flex flex-wrap gap-2">
                        {isConsumable(item) && <Badge tone="accent">consumable</Badge>}
                        {itemWeight(item) === null && <Badge tone="warning">no weight</Badge>}
                        {!item.isActive && <Badge tone="neutral">archived</Badge>}
                      </div>
                    </Td>
                  </Tr>
                ))}
              </TBody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}
