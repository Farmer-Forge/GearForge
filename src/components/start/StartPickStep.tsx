import { useAccount } from '../../auth/account.ts';
import { forgetKitDrafts } from '../../lib/kitDraft.ts';
import { templateTotals, type KitTemplate } from '../../lib/library.ts';
import { formatRoughWeight } from '../../lib/weight.ts';
import Button from '../ui/Button.tsx';
import ButtonLink from '../ui/ButtonLink.tsx';
import Card from '../ui/Card.tsx';
import Checkbox from '../ui/Checkbox.tsx';
import StartActions from './StartActions.tsx';
import StartHeading from './StartHeading.tsx';

type StartPickStepProps = {
  templates: KitTemplate[];
  picks: string[];
  onPick: (picks: string[]) => void;
  onNext: () => void;
};

function size(template: KitTemplate, things: number): string {
  const small = template.small.length;
  const inside = small === 0 ? '' : small === 1 ? ', 1 small kit inside' : `, ${small} small kits inside`;
  return `${things} things${inside}`;
}

// Step 1: the ready-made kits by use, each with its typical weight.
export default function StartPickStep({ templates, picks, onPick, onNext }: StartPickStepProps) {
  const { weightUnit } = useAccount();
  const groups = [...new Set(templates.map((t) => t.groupName))];
  return (
    <div className="space-y-4">
      <StartHeading step={1} title="Pick your kits" text="A kit is a bag or bin you actually grab. Pick as many as you like: you can change anything later." />
      <div className="grid gap-4 lg:grid-cols-2">
        {groups.map((group) => (
          <Card key={group}>
            <section aria-label={group} className="space-y-3">
              <h3 className="font-display text-lg text-gray-900">{group}</h3>
              {templates
                .filter((t) => t.groupName === group)
                .map((template) => {
                  const totals = templateTotals(template);
                  return (
                    <div key={template.key}>
                      <div className="flex items-center justify-between gap-3">
                        <Checkbox
                          label={template.name}
                          checked={picks.includes(template.key)}
                          onChange={(e) => onPick(e.target.checked ? [...picks, template.key] : picks.filter((p) => p !== template.key))}
                        />
                        <span className="shrink-0 text-sm font-bold text-gray-900 tabular-nums">
                          {formatRoughWeight(totals.weightG, weightUnit)}
                        </span>
                      </div>
                      <p className="pl-7 text-sm text-gray-500">
                        {template.description} {size(template, totals.things)}.
                      </p>
                    </div>
                  );
                })}
            </section>
          </Card>
        ))}
      </div>
      <StartActions>
        <Button variant="primary" disabled={picks.length === 0} onClick={onNext}>
          Next: check off your gear
        </Button>
        <ButtonLink to="/gear" variant="ghost" onClick={forgetKitDrafts}>
          Skip for now
        </ButtonLink>
      </StartActions>
    </div>
  );
}
