import { Navigate } from 'react-router';
import { useSession } from '../auth/session.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import PageHeader from '../components/ui/PageHeader.tsx';
import Spinner from '../components/ui/Spinner.tsx';

export default function HomePage() {
  const session = useSession();
  if (session === undefined) return <Spinner />;
  // Signed in: the profile until the gear list exists (Task 5 points this at /gear).
  if (session) return <Navigate to="/profile" replace />;
  return (
    <div className="space-y-4">
      <PageHeader title="GearForge" />
      <p className="text-sm text-gray-700">
        A private, text-first gear list and trip packing planner. Keep your gear, group it into kits, and plan trips from
        those kits, with weights you can trust.
      </p>
      <div className="flex flex-wrap gap-2">
        <ButtonLink to="/sign-in" variant="primary">
          Sign in
        </ButtonLink>
        <ButtonLink to="/sign-up" variant="secondary">
          Create account
        </ButtonLink>
      </div>
    </div>
  );
}
