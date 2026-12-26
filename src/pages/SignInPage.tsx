import { useEffect, useState } from 'react';
import { Navigate, useNavigate, useSearchParams } from 'react-router';
import { inviteCode, rememberInvite, withInvite } from '../auth/invite.ts';
import { signIn, useSession } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import Button from '../components/ui/Button.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Input from '../components/ui/Input.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

export default function SignInPage() {
  const session = useSession();
  const navigate = useNavigate();
  const [params] = useSearchParams();
  const invite = inviteCode(params);
  useEffect(() => rememberInvite(invite), [invite]);
  const [email, setEmail] = useState('');
  const [secret, setSecret] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (session) return <Navigate to={invite ? withInvite('/setup', invite) : '/'} replace />;

  async function submit() {
    setBusy(true);
    setError(null);
    const message = await signIn(email, secret);
    setBusy(false);
    if (message) {
      setError(message);
      return;
    }
    // With an invite, setup comes next (RequireAuth moves on if it's done).
    navigate(invite ? withInvite('/setup', invite) : '/', { replace: true });
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader
        title="Sign in"
        back={
          <ButtonLink to="/" variant="ghost">
            ← Back to home
          </ButtonLink>
        }
      />
      <Card>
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
            autoComplete="current-password"
            required
            value={secret}
            onChange={(e) => setSecret(e.target.value)}
          />
          <div className="flex flex-wrap items-center gap-2">
            <Button type="submit" variant="primary" disabled={busy}>
              Sign in
            </Button>
            <ButtonLink to={withInvite('/sign-up', invite)} variant="ghost">
              Create an account instead
            </ButtonLink>
            <ButtonLink to={withInvite('/forgot-password', invite)} variant="ghost">
              Forgot your password?
            </ButtonLink>
          </div>
        </form>
      </Card>
    </div>
  );
}
