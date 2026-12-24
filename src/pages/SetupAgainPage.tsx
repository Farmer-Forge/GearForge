import { useNavigate } from 'react-router';
import { saveAccount, useAccount } from '../auth/account.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

// First-time setup again, for someone already set up (spec 2026-12-20,
// section 7): the same Welcome screen with their answers filled in, then
// the ready-made kits, which add to what they have. Nothing is deleted, and
// no invite is needed. /setup itself sends a set-up person away.
export default function SetupAgainPage() {
  const account = useAccount();
  const navigate = useNavigate();

  return (
    <div className="max-w-md space-y-4">
      <PageHeader
        title="Welcome to Gear"
        back={
          <ButtonLink to="/profile" variant="ghost">
            ← Back to profile
          </ButtonLink>
        }
      />
      <p className="text-sm text-gray-500">Setting up again. Everything you have stays, and the ready-made kits you pick next are added to it.</p>
      <Card>
        <AccountForm
          initialName={account.displayName ?? ''}
          initialUnit={account.weightUnit}
          submitLabel="Continue"
          onSave={async (name, unit) => {
            await saveAccount(account, name, unit);
            await account.refresh();
            navigate('/kits/start');
          }}
        />
      </Card>
    </div>
  );
}
