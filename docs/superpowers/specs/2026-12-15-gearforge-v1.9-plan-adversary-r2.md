# Plan adversary: ralphloop/task.md (GearForge v1.9, Tasks 23 to 27), round 2, 2026-12-15

> **Status:** this report describes the second draft (`61001c4`). Every finding in it has been fixed since; the v1.9 Self-Review Notes in `ralphloop/task.md` say how.

**Verdict:** 0 High, 1 Med, 2 Low. Architect can fix: 3. Decision for the gate: 0.

| Round 1 finding | Round 2 |
|---|---|
| F1 choices changed after a lost answer | fixed for the reported case (one narrower path is left: F12) |
| F2 pounds on a phone | fixed |
| F3 Task 27's text and QC against its code | fixed |
| F4 no Review Focus item for the iteration | still open (item 29 reaches Task 24 only) |
| F5 a kept draft's old "have it" | fixed for gear the page found (gear the person picked is left in a disabled box: F13) |
| F6 New trip's "try again" | fixed |
| F7 a second library choice keeps the first name | fixed |
| F8 no check for gone gear or a refused save | fixed |
| F9 "Mark as still needed" erases ticks without a warning | fixed |
| F10 "The connection was lost" not on every page | fixed |
| F11 New trip created without its kits | fixed |

## Findings

### F4. Review Focus item 29 reaches ratify for Task 24 only, not for Tasks 25, 26 and 27
- **Severity:** Med
- **For:** architect can fix
- **Where:** Review Focus, item 29 (line 116)
- **Failure:** The item says "(Tasks 24 to 27)", but the loop picks items by the text "Task <n>", so the plural range matches nothing. It is found for Task 24 only because it also says "Task 24's two-session check". Ratify for Tasks 25, 26 and 27 gets "(No Review Focus item names Task N.)", so the attacks on kits made twice, needed gear counted as packed and typical weights aren't on its list when those pages are built.
- **Fix:** Name each task in the item: "(Task 24, Task 25, Task 26, Task 27)". Then run `review_focus_for_task` for all four and check that each prints item 29.
- **Evidence:** confirmed (ran `review_focus_for_task` from `ralphloop/loop-lib.sh` on the draft for Tasks 23 to 27; only 24 returned the item)

### F12. After a lost answer, a retry refused before the request id is looked up opens the choices again, and later changes can still be dropped
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 26, Step 2 (`StartKitsPage.tsx`, `create()`); D143
- **Failure:** `create()` clears `isSent` for any error that has a code, but an expired sign-in (PGRST303), a paused account (42501) or a statement timeout while waiting for the lock (57014) comes before the function looks up the request id, so it doesn't say whether the first call was saved. If it was, the person changes a choice, saves with the same id, gets the first kits back and loses the change, as in round 1's F1. This is Low because it assumes a lost answer followed by one of those refusals.
- **Fix:** When the draft was already sent before this press, clear `isSent` only for 22023, which the function raises for a well-formed request only after the look-up; keep the lock for every other code. Change D143's "An answer, yes or no, opens them again" to match, and add a retry answered with 42501 to the start check.
- **Evidence:** reasoning only (read `create()` and the order of checks in `20261215000400_create_kits_from_templates.sql`, lines 71 to 81)

### F13. Gear chosen with "Use something I have" that is marked as still needed meanwhile comes back unticked in a disabled box, with no reason given
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 26, Step 2 (`StartLine.tsx`, `isFixed` and the line under the name)
- **Failure:** `refreshDraft` unticks the piece correctly, but `isFixed` is true for every picked piece, so the person can't tick it again if they do have it, and "It's on your Still need list." shows only for gear the page found itself. They must give up their choice or leave it as needed without being told why. This is Low because it assumes the gear's need changed while a draft was kept.
- **Fix:** Make a picked piece fixed only while its item isn't needed, and show the "Still need list" line for picked pieces too. Add the case to the start check.
- **Evidence:** confirmed for the draft (ran the plan's `refreshDraft` in Node: `chosen: 'picked'`, `isHad: false`, `wasNeeded: true`); the disabled box and missing line were read in `StartLine.tsx`, not seen in a browser

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | clean (read only: RLS, grants, linked rows, the definer trigger function, search paths, `anon`) |
| 2 Interfaces | clean (the app type-checks after each of Tasks 23, 25, 26 and 27, in order; the database types were the ones in the GearForge-v19 worktree, not generated here) |
| 3 Dark code | clean |
| 4 Verification | F4; F12 and F13 each name a missing case. Assertion counts match every `# expect:` (pgTAP total 920; browser checks 10, 30, 45, 18), counted in the text, not run |
| 5 Snippets | TypeScript, ESLint, `vite build` and `node --check` pass; the Verify greps that need no database print what they should; the seed's numbers were recomputed and agree. SQL, pgTAP and the browser checks: not run: the caller ruled out the loop server and any database for this round |
| 6 Loop fit | F4 |
| 7 Defaults and retro | N/A: no `create-new-project.md` or `retro-findings.md` was given |
| 8 Blast radius | clean (read only: the dropped and recreated functions, the `care_due` and list views, the shared seed and existing tests) |
| 9 Free pass | F12, F13 |
