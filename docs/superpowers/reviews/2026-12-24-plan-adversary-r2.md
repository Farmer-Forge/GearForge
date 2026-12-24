Status: describes draft f6a6334; F1 sent to the gate as D168 (decisions file).

# Plan adversary: `ralphloop/task.md`, round 2, 2026-12-24

**Verdict:** 0 High, 1 Med, 0 Low. Architect can fix: 0. Decision for the gate: 1.

| Previous finding | Status |
|---|---|
| F1 | still open |

## Findings

### F1. Name-based cleanup can delete pre-existing gear and kits in Pat’s household
- **Severity:** Med
- **For:** decision for the gate
- **Where:** Task 31, Step 3
- **Failure:** The check deletes every gear row named “CHECK bottle” and every kit named “CHECK kit A” or “CHECK kit B” in Pat’s household, both before setup and in cleanup. A pre-existing matching row is deleted along with its dependent data; restricting cleanup to Pat’s household leaves that collision possible.
- **Fix:** Gate: decide whether the loop may delete pre-existing matching rows in Pat’s household. Options are to keep the name-based cleanup for recovery after an interrupted run, or use a unique run marker persisted outside the process so cleanup targets only this run’s fixtures; the architect’s default is name-based cleanup for interrupted-run recovery.
- **Evidence:** reasoning only

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | clean |
| 2 Interfaces | clean |
| 3 Dark code | clean |
| 4 Verification | F1: cleanup has no check for a pre-existing same-name row in Pat’s household |
| 5 Snippets | not run: no SQL-check output was provided; the plan has no migration or standalone SQL block, and browser/database checks are unavailable |
| 6 Loop fit | clean |
| 7 Defaults and retro | N/A: no project defaults or open retro items were provided |
| 8 Blast radius | F1: cleanup can affect other gear or kits in Pat’s household |
| 9 Free pass | F1 |