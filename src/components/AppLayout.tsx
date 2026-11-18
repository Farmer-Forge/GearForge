import { Outlet } from 'react-router';
import Nav from './ui/Nav.tsx';

// The scaffold's shell: Nav, then the page container. Task 3 replaces it with
// RequireAuth, which owns Nav for every signed-in page.
export default function AppLayout() {
  return (
    <>
      <Nav />
      <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">
        <Outlet />
      </main>
    </>
  );
}
