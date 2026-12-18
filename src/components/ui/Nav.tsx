import { useEffect, useRef } from 'react';
import { Link, NavLink, useLocation } from 'react-router';

const LINKS = [
  { to: '/gear', label: 'Gear' },
  { to: '/kits', label: 'Kits' },
  { to: '/trips', label: 'Trips' },
  { to: '/locations', label: 'Locations' },
  { to: '/maintenance', label: 'Maintenance' },
  { to: '/logbook', label: 'Logbook' },
  { to: '/profile', label: 'Profile' },
];

// On the rust bar a focus ring is cream, offset by the bar's own colour.
const CREAM_RING =
  'focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-cream focus-visible:ring-offset-2 focus-visible:ring-offset-accent-600';
const PILL = `inline-flex items-center h-10 px-3 rounded-full border-2 border-gray-900 text-xs font-extrabold uppercase tracking-wider shrink-0 ${CREAM_RING}`;

function pillClass({ isActive }: { isActive: boolean }): string {
  return `${PILL} ${isActive ? 'bg-mustard text-gray-900' : 'bg-accent-700 text-cream hover:bg-gray-900'}`;
}

type NavProps = {
  isAdmin?: boolean;
  onSignOut?: () => void;
  brandOnly?: boolean;
};

// The Forge Outdoors header bar (Design.md: Nav). The signed-in layout renders
// it once for every signed-in page, with the pill links (app admins also get
// Admin) and Sign out; the public layout renders it brandOnly. From md the
// brand, pills and Sign out share the top row, as on Campsites: the pills fill
// the space between and wrap inside it, so only those that don't fit go to a
// second line. Below md the pills take a row of their own that scrolls
// sideways, and moves by itself to show the current page's pill, so on a phone
// the mustard pill is never out of sight.
export default function Nav({ isAdmin = false, onSignOut, brandOnly = false }: NavProps) {
  const links = isAdmin ? [...LINKS, { to: '/admin', label: 'Admin' }] : LINKS;
  const pills = useRef<HTMLDivElement>(null);
  const { pathname } = useLocation();
  useEffect(() => {
    let isStale = false;
    function showCurrent() {
      const row = pills.current;
      const current = row?.querySelector('[aria-current="page"]');
      if (isStale || !row || !current) return;
      const r = row.getBoundingClientRect();
      const c = current.getBoundingClientRect();
      // Only the row scrolls (scrollIntoView could move the page as well).
      row.scrollLeft += c.left + c.width / 2 - (r.left + r.width / 2);
    }
    showCurrent();
    // The app's font can arrive after that, and makes the pills wider.
    void document.fonts.ready.then(showCurrent);
    return () => {
      isStale = true;
    };
  }, [pathname, isAdmin]);
  return (
    <nav className="bg-accent-600 border-b-4 border-gray-900">
      <div className="flex flex-wrap md:flex-nowrap items-center gap-x-4 gap-y-3 px-4 py-3">
        <Link to="/" aria-label="Forge Outdoors · Gear home" className={`inline-flex shrink-0 items-center gap-3 rounded-full ${CREAM_RING}`}>
          <img src="/forge-outdoors-badge.svg" alt="" className="h-12 w-12 sm:h-14 sm:w-14" />
          <span className="font-script text-3xl sm:text-4xl text-cream text-shadow-block">Forge Outdoors</span>
        </Link>
        {!brandOnly && (
          <>
            <div ref={pills} className="order-last w-full -m-1 p-1 flex flex-nowrap gap-2 overflow-x-auto md:order-none md:w-auto md:min-w-0 md:flex-1 md:flex-wrap md:overflow-visible">
              {links.map((l) => (
                <NavLink key={l.to} to={l.to} className={pillClass}>
                  {l.label}
                </NavLink>
              ))}
            </div>
            {onSignOut && (
              <button
                type="button"
                onClick={onSignOut}
                className={`ml-auto inline-flex shrink-0 items-center rounded-full border-2 border-gray-900 bg-mustard px-4 py-2 text-sm font-bold text-gray-900 shadow-block-sm hover:bg-mustard-dark active:translate-x-px active:translate-y-px active:shadow-none ${CREAM_RING}`}
              >
                Sign out
              </button>
            )}
          </>
        )}
      </div>
    </nav>
  );
}
