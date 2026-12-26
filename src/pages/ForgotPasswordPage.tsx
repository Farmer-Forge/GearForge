import { useState } from 'react';
import { useSearchParams } from 'react-router';
import { inviteCode, withInvite } from '../auth/invite.ts';
import { sendResetLink } from '../auth/session.tsx';
import Alert from '../components/ui/Alert.tsx';
import Button from '../components/ui/Button.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Input from '../components/ui/Input.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';

// Asks for a link to set a new password. The answer is the same whether or
// not the email has an account. An invite in the address goes along.
export default function ForgotPasswordPage() {
  const [params] = useSearchParams();
  const invite = inviteCode(params);
  const [email, setEmail] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [isSent, setIsSent] = useState(false);
  const [busy, setBusy] = useState(false);

  async function submit() {
    setBusy(true);
    setError(null);
    const message = await sendResetLink(email, withInvite('/reset-password', invite));
    setBusy(false);
    if (message) setError(message);
    else setIsSent(true);
  }

  return (
    <div className="max-w-md space-y-4">
      <PageHeader
        title="Forgot your password?"
        back={
          <ButtonLink to={withInvite('/sign-in', invite)} variant="ghost">
            ← Back to sign in
          </ButtonLink>
        }
      />
      <Card>
        {isSent ? (
          <Alert tone="info">
            If that email has a Forge Outdoors account, a link to set a new password is on its way. Check your spam folder too.
          </Alert>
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
            <Button type="submit" variant="primary" disabled={busy}>
              Send reset link
            </Button>
          </form>
        )}
      </Card>
    </div>
  );
}
