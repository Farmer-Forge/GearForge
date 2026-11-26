import { useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Badge from '../../components/ui/Badge.tsx';
import Button from '../../components/ui/Button.tsx';
import ButtonLink from '../../components/ui/ButtonLink.tsx';
import Card from '../../components/ui/Card.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import EmptyState from '../../components/ui/EmptyState.tsx';
import Input from '../../components/ui/Input.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { TBody, THead, Table, Td, Th, Tr } from '../../components/ui/Table.tsx';
import { createInvite, inviteLink, loadInvites, revokeInvite, type Invite } from '../../lib/admin.ts';
import { formatDay } from '../../lib/dates.ts';
import { errorMessage } from '../../lib/errors.ts';
import { useLoad } from '../../lib/useLoad.ts';

const BACK = (
  <ButtonLink to="/admin" variant="ghost">
    ← Back to admin
  </ButtonLink>
);

const STATUS_TONE = { pending: 'accent', used: 'neutral', revoked: 'warning' } as const;

// Invites (spec 2026-11-21, section 5): a one-time link the admin copies and
// sends by their own email or text. GearForge sends nothing.
export default function AdminInvitesPage() {
  const { state, reload } = useLoad(loadInvites);
  const [note, setNote] = useState('');
  const [link, setLink] = useState<string | null>(null);
  const [isCopied, setIsCopied] = useState(false);
  const [revoking, setRevoking] = useState<Invite | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  function create() {
    void run(async () => {
      const code = await createInvite(note);
      setLink(inviteLink(code));
      setIsCopied(false);
      setNote('');
    });
  }

  async function copy() {
    if (!link) return;
    try {
      await navigator.clipboard.writeText(link);
      setIsCopied(true);
    } catch {
      setError('The browser wouldn’t copy it. Select the link and copy it yourself.');
    }
  }

  return (
    <div className="space-y-4">
      <PageHeader title="Invites" back={BACK} />
      <div className="max-w-md">
        <Card>
          <form
            className="space-y-3"
            onSubmit={(e) => {
              e.preventDefault();
              create();
            }}
          >
            <Input
              label="Who it's for"
              value={note}
              maxLength={200}
              onChange={(e) => setNote(e.target.value)}
              help="Only you and other admins see this, for example “Dave, paddling club”."
            />
            <Button type="submit" variant="primary" disabled={busy}>
              New invite
            </Button>
            {link && (
              <div className="space-y-2">
                <Input label="Invite link" readOnly value={link} help="Send it yourself, by email or text. It works once." />
                <div className="flex flex-wrap items-center gap-2">
                  <Button onClick={() => void copy()}>Copy link</Button>
                  {isCopied && <span className="text-sm text-gray-500">Copied.</span>}
                </div>
              </div>
            )}
          </form>
        </Card>
      </div>
      {error && <Alert tone="danger">Couldn't do that: {error}</Alert>}
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The invites couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && state.data.length === 0 && (
        <EmptyState title="No invites yet." description="Create one above and send the link to someone." />
      )}
      {state.status === 'ready' && state.data.length > 0 && (
        <Table>
          <THead>
            <Th>For</Th>
            <Th>Status</Th>
            <Th>Created</Th>
            <Th>Used by</Th>
            <Th />
          </THead>
          <TBody>
            {state.data.map((i) => (
              <Tr key={i.id}>
                <Td>{i.note ?? '—'}</Td>
                <Td>
                  <Badge tone={STATUS_TONE[i.status]}>{i.status}</Badge>
                </Td>
                <Td>{formatDay(i.createdAt)}</Td>
                <Td>{i.usedByEmail ? `${i.usedByEmail}, ${formatDay(i.usedAt)}` : '—'}</Td>
                <Td>
                  {i.status === 'pending' && i.code && (
                    <div className="flex flex-wrap gap-2">
                      <Button
                        disabled={busy}
                        onClick={() => {
                          setLink(inviteLink(i.code!));
                          setIsCopied(false);
                        }}
                      >
                        Show link
                      </Button>
                      <Button variant="danger" disabled={busy} onClick={() => setRevoking(i)}>
                        Revoke
                      </Button>
                    </div>
                  )}
                </Td>
              </Tr>
            ))}
          </TBody>
        </Table>
      )}
      <ConfirmDialog
        open={revoking !== null}
        title="Revoke this invite?"
        confirmLabel="Revoke"
        busy={busy}
        onCancel={() => setRevoking(null)}
        onConfirm={() => {
          const invite = revoking;
          setRevoking(null);
          if (invite) {
            void run(async () => {
              await revokeInvite(invite.id);
              setLink(null);
            });
          }
        }}
      >
        {revoking?.note ? `The link for “${revoking.note}” will stop working.` : 'The link will stop working.'} This can’t be undone.
      </ConfirmDialog>
    </div>
  );
}
