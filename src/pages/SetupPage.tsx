import { useNavigate } from 'react-router';
import { saveAccount, useAccount } from '../auth/account.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import Card from '../components/ui/Card.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

// First-time setup, shown once: RequireAuth sends people here until their
// settings row exists (and has already run forge.ensure_profile()).
export default function SetupPage() {
  const account = useAccount();
  const navigate = useNavigate();

  return (
    <div className="max-w-md space-y-4">
      <PageHeader title="Welcome to GearForge" />
      <p className="text-sm text-gray-500">Two things before you start. You can change both later on your profile.</p>
      <Card>
        <AccountForm
          initialName={account.displayName ?? ''}
          initialUnit={account.weightUnit}
          submitLabel="Continue"
          onSave={async (name, unit) => {
            await saveAccount(account, name, unit);
            await account.refresh();
            navigate('/', { replace: true });
          }}
        />
      </Card>
    </div>
  );
}
