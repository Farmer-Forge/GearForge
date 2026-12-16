import type { GearItem } from '../../lib/items.ts';
import { forgetKitDrafts } from '../../lib/kitDraft.ts';
import { changeKit, haveAll, keptKits, neededCount, type DraftKit, type KitDraft, type StartContext } from '../../lib/kitStart.ts';
import Button from '../ui/Button.tsx';
import ButtonLink from '../ui/ButtonLink.tsx';
import Card from '../ui/Card.tsx';
import Input from '../ui/Input.tsx';
import StartActions from './StartActions.tsx';
import StartHeading from './StartHeading.tsx';
import StartLine from './StartLine.tsx';

type StartCheckStepProps = {
  draft: KitDraft;
  context: StartContext;
  onChange: (draft: KitDraft) => void;
  onBack: () => void;
  onNext: () => void;
};

// Step 2: every kit picked, with its small kits inside it, and a tick for each
// thing the person has.
export default function StartCheckStep({ draft, context, onChange, onBack, onNext }: StartCheckStepProps) {
  const itemById = new Map(context.items.map((i) => [i.id, i]));
  const hasBlankName = keptKits(draft).some((k) => k.name.trim() === '');
  const needed = neededCount(draft);
  const section = (kit: DraftKit) => (
    <KitSection key={kit.ref} kit={kit} draft={draft} context={context} itemById={itemById} onChange={onChange} />
  );
  return (
    <div className="space-y-4">
      <StartHeading step={2} title="What do you have?" text="Tick what you own. The rest goes on your Still need list, and never counts as packed weight." />
      {draft.kits
        .filter((k) => k.parentRef === null)
        .map((kit) => (
          <Card key={kit.ref}>
            <div className="space-y-6">
              {section(kit)}
              {draft.kits.filter((k) => k.parentRef === kit.ref).map(section)}
            </div>
          </Card>
        ))}
      <p className="text-sm text-gray-700">
        {needed === 0 ? 'You have all of it.' : needed === 1 ? '1 thing goes on your Still need list.' : `${needed} things go on your Still need list.`}
      </p>
      <StartActions>
        <Button variant="secondary" onClick={onBack}>
          Back
        </Button>
        <Button variant="primary" disabled={hasBlankName} onClick={onNext}>
          Next: make it yours
        </Button>
        <ButtonLink to="/gear" variant="ghost" onClick={forgetKitDrafts}>
          Skip for now
        </ButtonLink>
        {hasBlankName && <span className="text-sm text-danger-700">Every kit needs a name.</span>}
      </StartActions>
    </div>
  );
}

type KitSectionProps = {
  kit: DraftKit;
  draft: KitDraft;
  context: StartContext;
  itemById: Map<number, GearItem>;
  onChange: (draft: KitDraft) => void;
};

function KitSection({ kit, draft, context, itemById, onChange }: KitSectionProps) {
  const isSmall = kit.parentRef !== null;
  if (kit.isOut) {
    return (
      <section aria-label={kit.name} className="flex flex-wrap items-center justify-between gap-2 border-t-2 border-dashed border-gray-900 pt-4">
        <span className="text-sm text-gray-500">{kit.name}: left out</span>
        <Button variant="ghost" aria-label={`Put back: ${kit.name}`} onClick={() => onChange(changeKit(draft, kit.ref, { isOut: false }))}>
          Put back
        </Button>
      </section>
    );
  }
  return (
    <section aria-label={kit.name} className={isSmall ? 'space-y-3 border-t-2 border-dashed border-gray-900 pt-4' : 'space-y-3'}>
      <div className="flex flex-wrap items-end gap-3">
        <div className="w-full sm:w-72">
          <Input
            label={isSmall ? 'Small kit inside' : 'Kit name'}
            value={kit.name}
            error={kit.name.trim() === '' ? 'Give the kit a name.' : null}
            onChange={(e) => onChange(changeKit(draft, kit.ref, { name: e.target.value }))}
          />
        </div>
        <Button variant="secondary" onClick={() => onChange(haveAll(draft, kit.ref))}>
          I have all of these
        </Button>
        {isSmall && (
          <Button variant="ghost" aria-label={`Leave out: ${kit.name}`} onClick={() => onChange(changeKit(draft, kit.ref, { isOut: true }))}>
            Leave out
          </Button>
        )}
      </div>
      <div className="divide-y divide-dashed divide-gray-300">
        {kit.lines.map((line) => (
          <StartLine key={line.itemKey} kit={kit} line={line} draft={draft} context={context} itemById={itemById} onChange={onChange} />
        ))}
      </div>
    </section>
  );
}
