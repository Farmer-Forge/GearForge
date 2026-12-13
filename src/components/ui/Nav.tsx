import { Link, NavLink } from 'react-router';
import Button from './Button.tsx';

const LINKS = [
  { to: '/gear', label: 'Gear' },
  { to: '/kits', label: 'Kits' },
  { to: '/trips', label: 'Trips' },
  { to: '/locations', label: 'Locations' },
  { to: '/maintenance', label: 'Maintenance' },
  { to: '/logbook', label: 'Logbook' },
  { to: '/profile', label: 'Profile' },
];

function linkClass({ isActive }: { isActive: boolean }): string {
  return isActive ? 'text-sm text-gray-900 font-medium' : 'text-sm text-gray-600 hover:text-gray-900';
}

type NavProps = {
  displayName?: string | null;
  isAdmin?: boolean;
  onSignOut?: () => void;
};

// Rendered once by the signed-in layout for every signed-in page (Design.md:
// Nav). App admins also get an Admin link.
export default function Nav({ displayName, isAdmin = false, onSignOut }: NavProps) {
  const links = isAdmin ? [...LINKS, { to: '/admin', label: 'Admin' }] : LINKS;
  return (
    <nav className="bg-white border-b border-gray-200 h-11 flex items-center gap-4 px-3 sm:px-4">
      <Link to="/" className="text-sm font-semibold text-gray-900">
        GearForge
      </Link>
      {links.map((l) => (
        <NavLink key={l.to} to={l.to} className={linkClass}>
          {l.label}
        </NavLink>
      ))}
      <div className="ml-auto flex items-center gap-4">
        {displayName && <span className="hidden sm:inline text-sm text-gray-500">{displayName}</span>}
        {onSignOut && (
          <Button variant="ghost" onClick={onSignOut}>
            Sign out
          </Button>
        )}
      </div>
    </nav>
  );
}
