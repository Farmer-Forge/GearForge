import ButtonLink from '../components/ui/ButtonLink.tsx';
import EmptyState from '../components/ui/EmptyState.tsx';

export default function NotFoundPage() {
  return (
    <main className="max-w-6xl mx-auto px-3 sm:px-4 py-4">
      <EmptyState
        title="Page not found."
        description="The link may be old, or the page isn't built yet."
        action={
          <ButtonLink to="/" variant="secondary">
            Go to the home page
          </ButtonLink>
        }
      />
    </main>
  );
}
