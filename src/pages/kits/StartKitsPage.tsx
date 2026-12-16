import { useCallback, useEffect, useState } from 'react';
import { useAccount } from '../../auth/account.ts';
import StartCheckStep from '../../components/start/StartCheckStep.tsx';
import StartDetailStep from '../../components/start/StartDetailStep.tsx';
import StartDone, { type DoneKit } from '../../components/start/StartDone.tsx';
import StartPickStep from '../../components/start/StartPickStep.tsx';
import Alert from '../../components/ui/Alert.tsx';
import PageHeader from '../../components/ui/PageHeader.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { errorCode, errorMessage } from '../../lib/errors.ts';
import { forgetKitDrafts, savedKitDraft, saveKitDraft } from '../../lib/kitDraft.ts';
import { buildKits, keptKits, neededCount, newDraft, refreshDraft, type KitDraft, type StartContext } from '../../lib/kitStart.ts';
import { createKits, loadStartContext, loadStartSummary } from '../../lib/startKits.ts';
import { useLoad } from '../../lib/useLoad.ts';

type Done = { kits: DoneKit[]; neededCount: number; wasAlreadyDone: boolean };

// Ready-made kits (spec 2026-12-15, section 7): pick kits, tick what you have,
// add details if you like, and one call makes them all. First-time setup ends
// here, and the Kits page links here.
export default function StartKitsPage() {
  const { state } = useLoad(useCallback(() => loadStartContext(), []));
  return (
    <div className="space-y-4">
      <PageHeader title="Ready-made kits" />
      {state.status === 'loading' && <Spinner />}
      {state.status === 'error' && <Alert tone="danger">The ready-made kits couldn't be loaded: {state.error}</Alert>}
      {state.status === 'ready' && <StartFlow initialContext={state.data} />}
    </div>
  );
}

function droppedText(count: number): string | null {
  if (count === 0) return null;
  return count === 1 ? '1 thing was left out, because it changed since you chose it.' : `${count} things were left out, because they changed since you chose them.`;
}

function StartFlow({ initialContext }: { initialContext: StartContext }) {
  const { userId } = useAccount();
  const [context, setContext] = useState(initialContext);
  const [restored] = useState(() => {
    const saved = savedKitDraft(userId);
    return saved ? refreshDraft(saved, initialContext) : { draft: newDraft(), dropped: 0 };
  });
  const [draft, setDraft] = useState<KitDraft>(restored.draft);
  const [notice, setNotice] = useState<string | null>(droppedText(restored.dropped));
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState<Done | null>(null);

  useEffect(() => {
    if (done === null) saveKitDraft(userId, draft);
  }, [userId, draft, done]);

  function goTo(next: KitDraft) {
    setDraft(next);
    setError(null);
    window.scrollTo(0, 0);
  }

  async function create() {
    setBusy(true);
    setError(null);
    // Kept as sent before it goes, so even a reload now can't change it.
    setDraft({ ...draft, isSent: true });
    try {
      const created = await createKits(draft);
      forgetKitDrafts();
      // The kits are saved: if reading them back fails, say what was asked for.
      const summary = await loadStartSummary().catch(() => null);
      const named = new Map(keptKits(draft).map((k) => [k.ref, k.name.trim()]));
      const kits = [...created.idByRef].map(([ref, id]) => ({
        id,
        name: summary?.nameById.get(id) ?? named.get(ref) ?? 'Kit',
        isInside: ref.includes('/'),
      }));
      setDone({ kits, neededCount: summary?.neededCount ?? neededCount(draft), wasAlreadyDone: created.wasAlreadyDone });
      window.scrollTo(0, 0);
    } catch (err) {
      setError(errorMessage(err));
      // No code: no answer came, so the kits may be saved. The choices stay as
      // they were sent, and Try again finds out. After that, only 22023 says
      // they weren't: the function raises it once it has looked for them, and
      // anything else (signed out, paused) can come before.
      if (!errorCode(err) || (draft.isSent && errorCode(err) !== '22023')) return;
      const refused = { ...draft, isSent: false };
      setDraft(refused);
      // Something chosen isn't there any more: bring the choices up to date.
      if (errorCode(err) === '22023') {
        const fresh = await loadStartContext().catch(() => null);
        if (fresh) {
          const next = refreshDraft(refused, fresh);
          setContext(fresh);
          setDraft(next.draft);
          setNotice(droppedText(next.dropped));
        }
      }
    } finally {
      setBusy(false);
    }
  }

  if (done) return <StartDone {...done} />;
  return (
    <div className="space-y-4">
      {notice && <Alert tone="warning">{notice}</Alert>}
      {draft.step === 1 && (
        <StartPickStep
          templates={context.library.templates}
          picks={draft.picks}
          onPick={(picks) => setDraft({ ...draft, picks })}
          onNext={() => goTo(buildKits(draft, context))}
        />
      )}
      {draft.step === 2 && (
        <StartCheckStep
          draft={draft}
          context={context}
          onChange={setDraft}
          onBack={() => goTo({ ...draft, step: 1 })}
          onNext={() => goTo({ ...draft, step: 3 })}
        />
      )}
      {draft.step === 3 && (
        <StartDetailStep
          draft={draft}
          context={context}
          busy={busy}
          error={error}
          onChange={setDraft}
          onBack={() => goTo({ ...draft, step: 2 })}
          onCreate={() => void create()}
        />
      )}
    </div>
  );
}
