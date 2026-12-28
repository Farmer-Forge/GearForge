import Button from './Button.tsx';
import ButtonLink from './ButtonLink.tsx';

type PagerProps = {
  label: string;
  position: number;
  total: number;
  previousTo: string | null;
  nextTo: string | null;
};

// "← Previous · 3 of 27 · Next →" (Design.md: Pager). Previous and Next are
// links, so every page stays reachable by <a href>; at either end the button
// is shown disabled instead. No wrap-around.
export default function Pager({ label, position, total, previousTo, nextTo }: PagerProps) {
  return (
    <div role="group" aria-label={label} className="flex flex-wrap items-center gap-2 text-sm">
      {previousTo ? (
        <ButtonLink to={previousTo} variant="ghost">
          ← Previous
        </ButtonLink>
      ) : (
        <Button variant="ghost" disabled>
          ← Previous
        </Button>
      )}
      <span className="text-gray-500" aria-hidden="true">
        ·
      </span>
      <span className="text-gray-500 tabular-nums">
        {position} of {total}
      </span>
      <span className="text-gray-500" aria-hidden="true">
        ·
      </span>
      {nextTo ? (
        <ButtonLink to={nextTo} variant="ghost">
          Next →
        </ButtonLink>
      ) : (
        <Button variant="ghost" disabled>
          Next →
        </Button>
      )}
    </div>
  );
}
