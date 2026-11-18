import { saveAccount, useAccount } from '../auth/account.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import Card from '../components/ui/Card.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

export default function ProfilePage() {
  const account = useAccount();

  return (
    <div className="max-w-md space-y-4">
      <PageHeader title="Profile" />
      <p className="text-sm text-gray-500">Signed in as {account.email}.</p>
      <Card>
        <AccountForm
          initialName={account.displayName ?? ''}
          initialUnit={account.weightUnit}
          submitLabel="Save"
          savedMessage="Saved."
          onSave={async (name, unit) => {
            await saveAccount(account, name, unit);
            await account.refresh();
          }}
        />
      </Card>
    </div>
  );
}
