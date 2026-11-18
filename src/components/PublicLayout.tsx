import { Outlet } from 'react-router';

// Pages for people who aren't signed in: home, sign in, create account.
export default function PublicLayout() {
  return (
    <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">
      <Outlet />
    </main>
  );
}
