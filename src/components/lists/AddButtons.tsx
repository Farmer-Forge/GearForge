import Button from '../ui/Button.tsx';

type AddButtonsProps = { onKit: () => void; onItem: () => void };

// "+ Kit" and "+ Item" under a kit's or trip's weight panel, sharing its
// width (Design.md: Layout). Each opens its form above the list.
export default function AddButtons({ onKit, onItem }: AddButtonsProps) {
  return (
    <div className="grid grid-cols-2 gap-2">
      <Button variant="secondary" onClick={onKit}>
        + Kit
      </Button>
      <Button variant="primary" onClick={onItem}>
        + Item
      </Button>
    </div>
  );
}
