import { useEffect, useState } from 'react';
import { Navigate, useNavigate, useSearchParams } from 'react-router';
import { inviteCode, rememberInvite, withInvite } from '../auth/invite.ts';
import { signUp, useSession } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import Button from '../components/ui/Button.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Input from '../components/ui/Input.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

export default function SignUpPage() {
  const session = useSession();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const invite = inviteCode(params);
  // Kept in this browser too, in case the address loses it (Task 10).
  useEffect(() => rememberInvite(invite), [invite]);
  const [email, setEmail] = useState('');
  const [secret, setSecret] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [confirm, setConfirm] = useState(false);
  const [busy, setBusy] = useState(false);

  if (session) return <Navigate to={invite ? withInvite('/setup', invite) : '/'} replace />;

  async function submit() {
    setBusy(true);
    setError(null);
    const result = await signUp(email, secret, withInvite('/setup', invite));
    setBusy(false);
    if (result.error) {
      setError(result.error);
      return;
    }
    if (result.needsConfirmation) {
      setConfirm(true);
      return;
    }
    navigate(withInvite('/setup', invite), { replace: true });
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader
        title="Create account"
        back={
          <ButtonLink to="/" variant="ghost">
            ← Back to home
          </ButtonLink>
        }
      />
      {invite && (
        <Alert tone="info">
          You have an invite to Gear. Create an account, or sign in if you already have one (from Campsites, for
          example).
        </Alert>
      )}
      <Card>
        {confirm ? (
          <div className="space-y-3">
            {/* The same for everyone: Supabase sends nothing to an email that already has an account, and doesn't say so. */}
            <Alert tone="info">
              If this email is new to Forge Outdoors, we've sent a link to confirm it. If you already have an account, from Campsites for
              example, no email will come: sign in with that password.
            </Alert>
            <div className="flex flex-wrap items-center gap-2">
              <ButtonLink to={withInvite('/sign-in', invite)} variant="secondary">
                Sign in
              </ButtonLink>
              <ButtonLink to={withInvite('/forgot-password', invite)} variant="ghost">
                Forgot your password?
              </ButtonLink>
            </div>
          </div>
        ) : (
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              void submit();
            }}
          >
            {error && <Alert tone="danger">{error}</Alert>}
            <Input label="Email" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
            <Input
              label="Password"
              type="password"
              autoComplete="new-password"
              required
              minLength={6}
              help="At least 6 characters."
              value={secret}
              onChange={(e) => setSecret(e.target.value)}
            />
            <div className="flex flex-wrap items-center gap-2">
              <Button type="submit" variant="primary" disabled={busy}>
                Create account
              </Button>
              <ButtonLink to={withInvite('/sign-in', invite)} variant="ghost">
                I already have an account
              </ButtonLink>
            </div>
          </form>
        )}
      </Card>
    </div>
  );
}
