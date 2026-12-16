import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react';
import { Navigate, Outlet, useLocation, useNavigate } from 'react-router';
import { AccountContext, loadAccount, type Account, type AccountContextValue } from '../../auth/account.ts';
import { signOut, useSession } from '../../auth/session.tsx';
import { errorMessage } from '../../lib/errors.ts';
import { forgetKitDrafts } from '../../lib/kitDraft.ts';
import Alert from '../ui/Alert.tsx';
import Button from '../ui/Button.tsx';
import Nav from '../ui/Nav.tsx';
import PageHeader from '../ui/PageHeader.tsx';
import Spinner from '../ui/Spinner.tsx';

// isRefreshed: loaded by a page's refresh(), not by a move to another page.
type Loaded = { userId: string; account: Account | null; error: string | null; isRefreshed?: boolean };

function Page({ children }: { children: ReactNode }) {
  return <main className="max-w-6xl mx-auto px-4 sm:px-8 py-6 sm:py-8">{children}</main>;
}

// The signed-in layout. Nothing below it renders until the session and the
// account are known. It owns Nav for every signed-in page (a MyGear lesson),
// and sends anyone who hasn't finished first-time setup to /setup, and from
// there, once they have, to the ready-made kits (spec 2026-12-15). A
// suspended person sees only the paused message, on every page. The account
// is loaded again on every move to another page (keeping the page shown
// meanwhile), so a suspension takes effect without a reload.
export default function RequireAuth() {
  const session = useSession();
  const location = useLocation();
  const navigate = useNavigate();
  const [loaded, setLoaded] = useState<Loaded | null>(null);
  const userId = session?.user.id ?? null;
  const email = session?.user.email ?? '';
  const pathname = location.pathname;

  useEffect(() => {
    if (!userId) return;
    let active = true;
    loadAccount(userId, email).then(
      (account) => {
        if (active) setLoaded({ userId, account, error: null });
      },
      (err: unknown) => {
        if (active) setLoaded({ userId, account: null, error: errorMessage(err) });
      },
    );
    return () => {
      active = false;
    };
  }, [userId, email, pathname]);

  const refresh = useCallback(async () => {
    if (!userId) return;
    const account = await loadAccount(userId, email);
    setLoaded({ userId, account, error: null, isRefreshed: true });
  }, [userId, email]);

  const value = useMemo<AccountContextValue | null>(
    () => (loaded?.account ? { ...loaded.account, refresh } : null),
    [loaded, refresh],
  );

  async function handleSignOut() {
    forgetKitDrafts();
    await signOut();
    navigate('/sign-in', { replace: true });
  }

  if (session === undefined) {
    return (
      <Page>
        <Spinner />
      </Page>
    );
  }
  if (session === null) return <Navigate to="/sign-in" replace />;
  if (!loaded || loaded.userId !== session.user.id) {
    return (
      <Page>
        <Spinner />
      </Page>
    );
  }
  if (loaded.error || !value) {
    return (
      <Page>
        <Alert tone="danger">Your account couldn't be loaded: {loaded.error}</Alert>
      </Page>
    );
  }

  if (value.isSuspended) {
    return (
      <Page>
        <div className="max-w-md space-y-4">
          <PageHeader title="Access paused" />
          <Alert tone="warning">Your access to Gear is paused. Your gear, kits and trips are kept.</Alert>
          <Button variant="secondary" onClick={() => void handleSignOut()}>
            Sign out
          </Button>
        </div>
      </Page>
    );
  }

  const onSetup = location.pathname === '/setup';
  if (!value.isSetUp && !onSetup) return <Navigate to="/setup" replace />;
  // Setup is the only page at /setup, and it refreshes only when it is done.
  if (value.isSetUp && onSetup) return <Navigate to={loaded.isRefreshed ? '/kits/start' : '/'} replace />;

  return (
    <AccountContext.Provider value={value}>
      <Nav isAdmin={value.isAdmin} onSignOut={handleSignOut} />
      <Page>
        <Outlet />
      </Page>
    </AccountContext.Provider>
  );
}
