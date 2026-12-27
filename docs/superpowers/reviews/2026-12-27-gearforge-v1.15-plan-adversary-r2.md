Status: describes commit e0982c2 (Codex, round 2). F3 rebutted: the household already holds `<id>/1/sam.jpg`, inserted with the first files, which sorts before `<id>/2/0001.jpg`; so the first 1,000 names are that one and `0001` to `0999`. The test passes against the migration on a real database, and fails with the sort or the limit removed (Self-Review Notes). F4: D201, for the gate. F2: the SQL check was run after the replay ended; its output goes to the gate.

# Plan adversary: `ralphloop/task.md`, round 2, 2026-12-26

**Verdict:** 1 High, 1 Med, 1 Low. Architect can fix: 2. Decision for the gate: 1.

| Previous finding | Status |
|---|---|
| F1 | fixed |
| F2 | still open |

## Findings

### F3. The 1,000-file ordering test expects the wrong boundary name
- **Severity:** High
- **For:** architect can fix
- **Where:** Task 35, Step 2
- **Failure:** The test inserts names `0001.jpg` through `1004.jpg` and expects the maximum of the first 1,000 names to be `0999.jpg`. In `"C"` order, the first 1,000 include `1000.jpg`, so the test rejects the function’s correct output and stalls the task.
- **Fix:** Change the expected boundary to `1000.jpg`, or alter the inserted range and expected boundary together so exactly 1,000 names precede it.
- **Evidence:** reasoning only

### F4. A concurrent departure from a shared household can leave its files behind
- **Severity:** Med
- **For:** decision for the gate
- **Where:** Task 35, Step 1; Task 36’s account deletion dependency
- **Failure:** If the function sees a second household member, it returns no files for that household. If that member is deleted before the target account, the target’s later deletion can cascade the now-empty household while its Storage files remain. The stated upload race does not cover this membership-change race.
- **Fix:** Gate: decide whether concurrent membership changes must also be covered, and whether to serialize account deletion with household membership removal or accept this race. The architect’s default should be to preserve the “nothing of theirs is left behind” guarantee for concurrent departures.
- **Evidence:** reasoning only

### F2. SQL and shell snippets remain unchecked by the adversary checker
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 35, Steps 1–3; Task 36, Step 2
- **Failure:** The supplied SQL check output says `NOT RUN` (it took the server for busy with a loop), so the plan’s SQL and shell snippets have not received the requested snippet checks.
- **Fix:** Next round, provide `adversary-sql-check.sh --run-sql` and `--run-sh` output covering the plan’s SQL and shell snippets.
- **Evidence:** confirmed (`2026-12-27-gearforge-v1.15-sql-r2.txt` says `NOT RUN`)

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | clean |
| 2 Interfaces | clean |
| 3 Dark code | F4 |
| 4 Verification | F1 fixed; F3 |
| 5 Snippets | F2; not run: supplied SQL check output says the server was busy with a loop |
| 6 Loop fit | clean |
| 7 Defaults and retro | N/A: no project-default or retro files were supplied |
| 8 Blast radius | F4; account deletion affects shared `auth.users` and Gear household cascades as specified |
| 9 Free pass | F3 fixed-boundary issue; Tier L matches the migration and account-deletion scope |