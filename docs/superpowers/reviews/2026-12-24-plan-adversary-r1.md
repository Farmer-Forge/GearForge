Status: describes draft 95b3a7c; fixed in the next commit (F1).

# Plan adversary: `ralphloop/task.md`, round 1, 2026-12-24

**Verdict:** 0 High, 1 Med, 0 Low. Architect can fix: 1. Decision for the gate: 0.

## Findings

### F1. The group check’s cleanup can delete unrelated gear and kits
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 31, Step 3
- **Failure:** Before the check inserts its fixtures, `cleanup()` deletes every `forge.item` named “CHECK bottle” and every `forge.collection` named “CHECK kit A” or “CHECK kit B”, without limiting deletion to rows created by this check. If the local database already contains matching rows, the check deletes them and their dependent data.
- **Fix:** Track the IDs created by this run and clean up only those rows. Make setup failures clean up any fixtures already inserted.
- **Evidence:** reasoning only

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | F1 |
| 2 Interfaces | clean |
| 3 Dark code | clean |
| 4 Verification | F1 |
| 5 Snippets | not run: no SQL-check output was provided; the plan has no migration or standalone SQL block |
| 6 Loop fit | clean |
| 7 Defaults and retro | N/A: no project defaults or open retro items were provided |
| 8 Blast radius | F1: Step 3 cleanup can affect other rows in the local database |
| 9 Free pass | F1 |