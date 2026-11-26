import { useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { setUpAccount, useAccount } from '../auth/account.ts';
import { forgetInvite, inviteCode, rememberedInvite } from '../auth/invite.ts';
import AccountForm from '../components/account/AccountForm.tsx';
import Alert from '../components/ui/Alert.tsx';
import Card from '../components/ui/Card.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';
import { errorCode } from '../lib/errors.ts';

// First-time setup, shown once: RequireAuth sends people here until their
// settings row exists (and has already run forge.ensure_profile()). During
// the beta it needs the invite code from the link (in the address, or kept
// in this browser when the link was opened), unless the person is an app
// admin (who never uses one up); gear.redeem_invite() checks it again on the
// server.
export default function SetupPage() {
  const account = useAccount();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const [remembered] = useState(rememberedInvite);
  const invite = inviteCode(params) ?? remembered;
  const [isRefused, setIsRefused] = useState(false);

  if (isRefused || (invite === null && !account.isAdmin)) {
    return (
      <div className="max-w-md space-y-4">
        <PageHeader title="Invite only" />
        <Alert tone="warning">
          GearForge is invite-only during the beta. Ask the person who invited you for a new link.
        </Alert>
        <p className="text-sm text-gray-500">If you have an invite link you haven't used yet, open it again.</p>
        <p className="text-sm text-gray-500">Signed in as {account.email}.</p>
      </div>
    );
  }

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
            try {
              await setUpAccount(account, account.isAdmin ? null : invite, name, unit);
            } catch (err) {
              // The invite was used, revoked or never existed.
              if (errorCode(err) === '42501') {
                forgetInvite();
                setIsRefused(true);
                return;
              }
              throw err;
            }
            forgetInvite();
            await account.refresh();
            navigate('/', { replace: true });
          }}
        />
      </Card>
    </div>
  );
}
