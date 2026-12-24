import { saveAccount, useAccount } from '../auth/account.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import StartOverCard from '../components/account/StartOverCard.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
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
      {/* Setup again, on top of what they have (spec 2026-12-20, section 7). */}
      <Card>
        <section aria-label="Run setup again" className="space-y-3">
          <h2 className="font-display text-xl text-gray-900">Run setup again</h2>
          <p className="text-sm text-gray-700">
            Go through first-time setup again: your name and unit, then the ready-made kits. Everything you have stays, and the kits you pick
            are added to it.
          </p>
          <ButtonLink to="/setup/again">Run setup again</ButtonLink>
        </section>
      </Card>
      {account.isAdmin && <StartOverCard />}
    </div>
  );
}
