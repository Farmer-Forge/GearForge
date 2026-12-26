import { Navigate } from 'react-router';
import { useSession } from '../auth/session.tsx';
import ButtonLink from '../components/ui/ButtonLink.tsx';
import Card from '../components/ui/Card.tsx';
import Spinner from '../components/ui/Spinner.tsx';

// What Gear does, for someone who has never seen it.
const FEATURES = [
  {
    title: 'Start with ready-made kits',
    text: 'Backpacking, paddling, camping, vehicle and more. Tick off what you already have, and Gear lists what you still need.',
  },
  {
    title: 'Know what it weighs',
    text: 'Every kit and trip adds itself up: base weight, what you wear, and the food and fuel you use up.',
  },
  {
    title: 'Pack without guessing',
    text: 'Build a trip from your kits, add the extras, and check things off as they go in the bag.',
  },
  {
    title: 'Take care of it',
    text: "Know which shelf it's on, when it's due for care, and what it's been through.",
  },
];

// The front page, signed out. The invite line goes when the beta ends.
export default function HomePage() {
  const session = useSession();
  if (session === undefined) return <Spinner />;
  // Signed in: My gear is the starting page.
  if (session) return <Navigate to="/gear" replace />;
  return (
    <div className="space-y-8 sm:space-y-10">
      <div className="max-w-2xl space-y-4">
        <h1 className="font-display text-4xl sm:text-5xl leading-tight text-accent-600">Know your gear. Pack it right. Get out there.</h1>
        <p className="text-gray-700">
          Gear keeps everything you own for the outdoors in one list, sorts it into kits you can grab, and turns those kits into a packing
          list for your next trip. Less digging through bins, more time outside.
        </p>
        <div className="flex flex-wrap gap-2">
          <ButtonLink to="/sign-up" variant="primary">
            Create account
          </ButtonLink>
          <ButtonLink to="/sign-in" variant="secondary">
            Sign in
          </ButtonLink>
        </div>
        <p className="text-sm text-gray-600">Gear is in an invite-only beta. To finish setting up, you need an invite link.</p>
      </div>
      <div className="grid gap-4 sm:grid-cols-2">
        {FEATURES.map((f) => (
          <Card key={f.title}>
            <h2 className="font-display text-lg text-gray-900">{f.title}</h2>
            <p className="mt-1 text-sm text-gray-700">{f.text}</p>
          </Card>
        ))}
      </div>
      <div className="space-y-3">
        <h2 className="font-display text-2xl text-gray-900">Your next trip starts with what's in the garage.</h2>
        <ButtonLink to="/sign-up" variant="primary">
          Create your account
        </ButtonLink>
      </div>
    </div>
  );
}
