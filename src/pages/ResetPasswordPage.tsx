import { useEffect, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { inviteCode, withInvite } from '../auth/invite.ts';
import { setNewPassword, useSession } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import Button from '../components/ui/Button.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Input from '../components/ui/Input.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';
import Spinner from '../components/ui/Spinner.tsx';
import { openedFromBadLink } from '../lib/supabase.ts';

// Where the emailed reset link lands. The link signs the person in, so the
// form is for whoever is signed in. A link that no longer works comes first:
// it must never show the form for another account signed in here.
export default function ResetPasswordPage() {
  const session = useSession();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const invite = inviteCode(params);
  const [secret, setSecret] = useState('');
  const [again, setAgain] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  // null until the client has tried the link.
  const [isBadLink, setIsBadLink] = useState<boolean | null>(null);

  useEffect(() => {
    let active = true;
    void openedFromBadLink.then((isBad) => {
      if (active) setIsBadLink(isBad);
    });
    return () => {
      active = false;
    };
  }, []);

  if (session === undefined || isBadLink === null) return <Spinner />;

  if (isBadLink || session === null) {
    return (
      <div className="max-w-md space-y-4">
        <PageHeader title="Set a new password" />
        <Alert tone="warning">This link has expired or was already used.</Alert>
        <ButtonLink to={withInvite('/forgot-password', invite)} variant="primary">
          Send a new link
        </ButtonLink>
      </div>
    );
  }

  async function submit() {
    if (secret !== again) {
      setError("The two passwords don't match.");
      return;
    }
    setBusy(true);
    setError(null);
    const message = await setNewPassword(secret);
    setBusy(false);
    if (message) {
      setError(message);
      return;
    }
    // Still signed in. With an invite, setup comes next (RequireAuth moves on if it's done).
    navigate(invite ? withInvite('/setup', invite) : '/', { replace: true });
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader title="Set a new password" />
      <p className="text-sm text-gray-500">For {session.user.email}.</p>
      <Card>
        <form
          className="space-y-3"
          onSubmit={(e) => {
            e.preventDefault();
            void submit();
          }}
        >
          {error && <Alert tone="danger">{error}</Alert>}
          <p className="text-sm text-gray-700">This is your Forge Outdoors password. It changes for Campsites too.</p>
          <Input
            label="New password"
            type="password"
            autoComplete="new-password"
            required
            minLength={6}
            help="At least 6 characters."
            value={secret}
            onChange={(e) => setSecret(e.target.value)}
          />
          <Input
            label="New password again"
            type="password"
            autoComplete="new-password"
            required
            minLength={6}
            value={again}
            onChange={(e) => setAgain(e.target.value)}
          />
          <Button type="submit" variant="primary" disabled={busy}>
            Save new password
          </Button>
        </form>
      </Card>
    </div>
  );
}
