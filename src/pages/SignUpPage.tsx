import { useState } from 'react';
import { Navigate, useNavigate } from 'react-router';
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
  const [email, setEmail] = useState('');
  const [secret, setSecret] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [confirm, setConfirm] = useState(false);
  const [busy, setBusy] = useState(false);

  if (session) return <Navigate to="/" replace />;

  async function submit() {
    setBusy(true);
    setError(null);
    const result = await signUp(email, secret);
    setBusy(false);
    if (result.error) {
      setError(result.error);
      return;
    }
    if (result.needsConfirmation) {
      setConfirm(true);
      return;
    }
    navigate('/setup', { replace: true });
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
      <Card>
        {confirm ? (
          <Alert tone="success">Check your email for a link to confirm your account, then sign in.</Alert>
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
              <ButtonLink to="/sign-in" variant="ghost">
                I already have an account
              </ButtonLink>
            </div>
          </form>
        )}
      </Card>
    </div>
  );
}
