import { Outlet } from 'react-router';
import Nav from './ui/Nav.tsx';

// Pages for people who aren't signed in: home, sign in, create account. The
// header bar shows the brand only.
export default function PublicLayout() {
  return (
    <>
      <Nav brandOnly />
      <main className="max-w-6xl mx-auto px-4 sm:px-8 py-6 sm:py-8">
        <Outlet />
      </main>
    </>
  );
}
