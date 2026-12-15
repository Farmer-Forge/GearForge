# Loop instructions: styling and UI consistency

This keeps GearForge's UI consistent across many unattended loop passes, because "looks right" is something tests and type-checks don't catch. The worker prompt (rule 8) points every UI-touching step here.

## Before touching any UI code

1. Read `docs/superpowers/Design.md` if you haven't this session. It is the single source of truth for colours, spacing, type and component patterns.
2. Check `src/components/ui/` for a component that already does what you need (Button, ButtonLink, Input, Select, Textarea, WeightInput, Checkbox, Chip, Card, Table, ListRow, GroupHeader, WeightSummary, Figures, Badge, Alert, EmptyState, Spinner, ConfirmDialog, Pager, PageHeader, Nav). If it exists, import and use it. Never write a one-off version.
3. If the component you need is listed in `Design.md` but doesn't exist yet, create it in `src/components/ui/` exactly as `Design.md` describes, then use it.

## While building

- Use only the tokens, spacing scale and patterns in `Design.md`. No new hex value, no Tailwind colour outside the palette, no arbitrary value (`p-[13px]`), no shadow but the two block shadows, no font from outside the app, and no inline style but the weight panel's widths.
- If you genuinely need a pattern `Design.md` doesn't have, do both in the **same step**: add it to `Design.md` with the same level of detail as the existing entries, and implement it in `src/components/ui/`. Never improvise inline.
- Prefer composing existing components over new markup, even for a page that feels unique.

## Self-check before ticking a UI step

Run these from the worktree root. Each must print nothing:

```bash
grep -rnE '[a-z]-\[[^]]+\]' src/ --include='*.ts' --include='*.tsx'                     # arbitrary values (p-[13px], bg-[#fff]), in strings, templates or clsx()
grep -rnP '\b(?:bg|text|border(?:-[trblxy])?|ring(?:-offset)?|divide|outline|fill|stroke|shadow|from|to|via|decoration|placeholder|caret|accent)-(?!(?:gray|accent|success|warning|danger)-)[a-z]+-[0-9]{2,3}\b' src/ --include='*.ts' --include='*.tsx'   # colours outside the palette
grep -rnP '\bshadow(?:-(?:sm|md|lg|xl|2xl|inner))?(?![-\w])' src/ --include='*.ts' --include='*.tsx'   # soft shadows (only the block shadows are allowed)
grep -rnE '<button([ >]|$)' src/ --include='*.tsx' | grep -v 'src/components/ui/'   # hand-rolled buttons, including a multi-line <button
grep -rnE 'type="checkbox"' src/ --include='*.tsx' | grep -v 'src/components/ui/'  # hand-rolled checkboxes
grep -rnE 'window\.confirm' src/                                                    # native confirm
grep -rnE 'fonts\.(googleapis|gstatic)\.com' src/ index.html                          # fonts from Google (they are bundled with the app)
grep -rnF 'style={{' src/ --include='*.tsx' | grep -v '^src/components/ui/WeightSummary.tsx:'   # inline styles (only the weight panel's widths)
```

Then confirm by reading the step's own files:
- Weights, quantities and counts are right-aligned and `tabular-nums`, and are formatted only by `src/lib/weight.ts`.
- If a shared component was added, `Design.md` was updated in the same step.

If any check fails, fix it before ticking the step. Later steps tend to build on an inconsistency rather than fix it.

## Definition of done for a UI step

It renders and passes the gate, and also:
- it uses only `src/components/ui/` components and `Design.md` tokens;
- it doesn't duplicate an existing pattern with slightly different styling;
- it looks like it belongs on the same page as every other screen built so far.

## Escalation

If you keep wanting to deviate from `Design.md` for the same reason, the design system is missing something. Add it to `Design.md` properly; never deviate quietly.
