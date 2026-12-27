import { useState } from 'react';
import { useNavigate } from 'react-router';
import { useAccount } from '../../auth/account.ts';
import { forgetInvite } from '../../auth/invite.ts';
import { deleteAccount } from '../../lib/deleteAccount.ts';
import { forgetKitDrafts } from '../../lib/kitDraft.ts';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Card from '../ui/Card.tsx';
import Input from '../ui/Input.tsx';

const CONFIRM = 'DELETE';

// Delete account (spec 2026-12-26, section 5): does nothing until DELETE is
// typed. Afterwards the home page says it is done and ends the session.
export default function DeleteAccountCard() {
  const account = useAccount();
  const navigate = useNavigate();
  const [typed, setTyped] = useState('');
  const [hasFailed, setHasFailed] = useState(false);
  const [busy, setBusy] = useState(false);

  async function go() {
    setBusy(true);
    setHasFailed(false);
    if (await deleteAccount()) {
      forgetKitDrafts();
      forgetInvite();
      // The session is still here, so the home page is told whose it was:
      // ending it first would send this page to sign-in instead.
      navigate('/', { replace: true, state: { deletedUserId: account.userId } });
      return;
    }
    setHasFailed(true);
    setBusy(false);
  }

  return (
    <Card>
      <section aria-label="Delete account" className="space-y-3">
        <h2 className="font-display text-xl text-danger-700">Delete account</h2>
        <p className="text-sm text-gray-700">
          This deletes your Forge Outdoors account, for Gear, Campsites and every other Forge Outdoors app. Your gear, kits, trips,
          locations, history, care tasks and photos are deleted, and so is everything you saved in Campsites. There is no undo.
        </p>
        <Input label={`Type ${CONFIRM} to confirm`} autoComplete="off" value={typed} onChange={(e) => setTyped(e.target.value)} />
        {hasFailed && (
          <Alert tone="danger">Your account wasn't deleted. Some photos may already be gone. Try again to finish.</Alert>
        )}
        <Button variant="danger" disabled={busy || typed !== CONFIRM} onClick={() => void go()}>
          {busy ? 'Deleting your account…' : 'Delete account'}
        </Button>
      </section>
    </Card>
  );
}
