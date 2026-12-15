# Plan adversary: ralphloop/task.md (v1.8, Tasks 21 and 22), round 1, 2026-12-14

**Verdict:** 0 High, 3 Med, 4 Low. Architect can fix: 6. Decision for the gate: 1.

Scope: `git diff 1f6b08e..plan/v1.8-look` at `a882a12` (the header's v1.8 lines, Global Constraints 7, 8 and 11, Review Focus 28, Task 1 Step 7, Tasks 21 and 22, the v1.8 Self-Review Notes, the three Fontsource packages, the spec copy and D111 to D124). The planner's coming ListRow change (the name wraps below `sm`, a 26th look-check case, 112 utilities) was announced mid-review and is **not** reviewed here.

What was run:
- Every Task 21 and Task 22 file was extracted from `a882a12` and compared with the files on the loop server's replay branches: all 32 are byte-identical. The badge SVG is byte-identical to Campsites' copy.
- **Task 22's whole Verify, from `a882a12`'s text**, in the worker image against the throwaway stack (Task 21 merged into its scratch `main`, Task 22 applied). 18 of 19 commands gave exactly their `# expect:`. The two exceptions: the earlier-checks rerun (the setup check, F1), and the private-details grep, which read the scratch CLI's `supabase/.temp/` (a worker's worktree has none, as the notes say). The look check gave 25 PASS. `utility proof: 105 checked, 0 missing`, `12 MATCH`, 753 tests, and `0,0,0,0,0` all matched.
- The final style self-test command (the version with `sed 's/ $//'`, which the replay predates), the eight-grep self-check and the name check, run with GNU grep on the finished `src/` and `index.html`: each gives its expected line.
- The utility proof loop against a built CSS file, with three rules renamed: it reports `MISSING 2xl:inline` and `MISSING h-2.5`. `bg-gray-900/60` is written twice (once inside `@supports`), so renaming one copy doesn't hide it. The digit escape (`\32 xl\:inline`) and the lookahead anchor work.
- A Chromium probe in the worker image for `document.fonts.check` (F2).
- Not run: the auth and admin checks on `main`. Partway through, the planner asked for read-only use of the stack only.

## Findings

### F1. The setup check leaves its invites and users behind even when it passes, so neither task's Verify can run twice on one database
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 21 Step 3 and Task 22 Step 3 (the earlier-checks rerun, and the `0,0,0,0,0` leftover check); D118
- **Failure:** The setup check inserts invites `checkSetupInvite00000{1,2,3}` and signs up `check-invite-{1,2,3}@gearforge.test`, and its `finally` only unsuspends Sam. A second run on the same database fails at the first insert, with `setup-check exit 1 0 1` and `FAIL the check ran`. So a worker that re-runs the Verify block (after a flaky case, or a fix, before the next gate reset) gets a mismatch and logs BLOCKED. The leftover check counts neither invites nor users, so it can't see this. D118 excludes the auth and admin checks because they "leave rows behind when they fail", yet it keeps a check that always does.
- **Fix:** Before the twelve reruns, add one standalone line that deletes the setup check's rows: the three `CHECK one/two/three` invites, and the three `check-invite-*` users with whatever their setup created. The planner settles the delete order on the stack. Add both counts to the leftover check, so it reads `0,0,0,0,0,0,0`. Correct D118's wording too. Note that the throwaway stack still holds the replay's three invites and three users: the planner should clean them up there before rerunning the earlier checks.
- **Evidence:** confirmed. The Task 22 Verify rerun on the stack failed the setup check at the `insert into gear.invite`. A read-only query shows invites 11 to 13 (`CHECK one/two/three`, used) and the three `check-invite-*` users, all from the replay's run before mine.

### F2. The font case can't fail for Alfa Slab One or Yellowtail: `document.fonts.check` is true for a family with no font face
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 22 Step 3, the look check's cases "the fonts are Archivo, Alfa Slab One and Yellowtail, and loaded" and "no request leaves the app for fonts"; Review Focus 28 ("the three fonts loaded from the app's own files")
- **Failure:** In the worker image's Chromium, `document.fonts.check` returns `true` for `16px Yellowtail`, `16px "Alfa Slab One"` and `16px NoSuchFontAtAll` on a page with no `@font-face`. The computed `font-family` only proves the CSS token, not the font. So dropping either import from `main.tsx`, or a package shipping no Latin file, passes both cases. Only Archivo is proved, by the woff2 request regex. The break-test "no Archivo" fails 2 cases, but "no Yellowtail" would fail none.
- **Fix:** Require a request for each family's file: `alfa-slab-one-latin-400-normal-*.woff2` and `yellowtail-latin-400-normal-*.woff2`, as for Archivo. Or, after `document.fonts.ready`, require each family to have a `FontFace` with `status === 'loaded'` (`[...document.fonts].some(f => f.family === 'Yellowtail' && f.status === 'loaded')`). Break-test by dropping one import.
- **Evidence:** confirmed (a headless Chromium probe in `gearforge-claude-worker:latest` printed `true,true,true`).

### F3. Nothing checks the rewritten header's admin rule or Sign out any more
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 22 Step 1 (`Nav.tsx`, `RequireAuth.tsx`), Task 22 Step 3, D118
- **Failure:** Task 22 rewrites Nav: the Admin link becomes a pill, and Sign out becomes a hand-written `<button>` in place of `Button`. The only checks of either were in the two checks D118 drops: the admin check ("Pat has no Admin link", "the admin has an Admin link to the report") and the auth check ("Sign out lands on /sign-in"). The twelve reruns only wait for the Sign out button to appear. The look check covers Pat's pills (no Admin) but never signs in as the admin or clicks Sign out. The console check counts page loads without requiring `/admin`. So an Admin pill missing for admins, or a dead Sign out, passes the loop, and only the planner's screenshots might catch the first. D118's reasons for dropping the two checks look true on reading (the admin check expects 4 fields where v1.3 gives 11; the auth check signs up without an invite and asserts the display name in the bar, which v1.8 removes on purpose). Its claim that "the look check covers the bar" is only true for the parts above.
- **Fix:** Add three cases to the look check: the admin, at 1440, sees the pills end in `Admin`, and clicking it lands on `/admin`; clicking Sign out lands on `/sign-in`, with the brand-only bar. Update D118's sentence to match.
- **Evidence:** reasoning only (grep of all fourteen earlier checks, and of `console-check.mjs`; the two dropped checks were not run, because the stack was read-only by then).

### F4. The look check's `settle` is a fixed 300 ms wait, so the Packed cases can race the reload
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 22 Step 3, the look check (`settle`, then "ticking a row adds one to Packed" and "unticking takes it back")
- **Failure:** `settle` waits for `+ Item` to be enabled, but the trip page never disables `+ Item`, so it is a 300 ms sleep. If the tick plus `reload()` takes longer (for example with two loops running on the loop server), Packed still shows the old count and a correct build fails. The same pattern has been stable in the trip check since Task 7, so this depends on load.
- **Fix:** Wait on something the busy state changes: the row's checkbox becoming `:enabled` again (it is `disabled={busy}`), or poll `packedText` until it changes, with a timeout.
- **Evidence:** reasoning only (`TripDetailPage.tsx`'s `+ Item` has no `disabled`).

### F5. `first:border-t-0` also takes the top border off every Logbook year header
- **Severity:** Low
- **For:** decision for the gate
- **Where:** Task 21 Step 2 (`GroupHeader.tsx`), D121
- **Failure:** The spec's rule is "the first header in a Card `flush` has no top border". `first:` drops it wherever the header is its parent's first child, and on the Logbook each year's GroupHeader is the first child of its `<section>`, which isn't a Card. Every year band there gets only a bottom ink rule. The plan's notes mention only the kit and trip in-between state (D121).
- **Fix:** Gate question: is this acceptable on the Logbook? Options: (a) accept it and say so in Design.md's Group header entry (architect's default); (b) a parent selector on Card `flush` (for example `[&>div:first-child]:border-t-0`, but arbitrary variants are banned by the self-check); (c) a GroupHeader prop.
- **Evidence:** reasoning only (`LogbookPage.tsx` on `1f6b08e` renders `<GroupHeader title={year} />` first in each section).

### F6. The spec says all three fonts are under the SIL Open Font License; Yellowtail is Apache-2.0
- **Severity:** Low
- **For:** architect can fix
- **Where:** spec section 4 (Fonts); `package-lock.json` (`@fontsource/yellowtail`, `"license": "Apache-2.0"`)
- **Failure:** A claim in the binding spec is wrong. The app bundles Yellowtail's font files, so the licence that governs them is Apache-2.0, not OFL. Nothing in the loop breaks.
- **Fix:** Correct the sentence: Archivo and Alfa Slab One are OFL-1.1, Yellowtail is Apache-2.0. The planner can say whether the beta needs a licences note.
- **Evidence:** confirmed (the lock file's `license` fields).

### F7. The v1.8 notes describe a replay that differs from the final text in two places
- **Severity:** Low
- **For:** architect can fix
- **Where:** Self-Review Notes (v1.8), "The whole plan, as the loop runs it"
- **Failure:** The replay's `main` carried an earlier style self-test (no `sed 's/ $//'`, with a trailing space in its `# expect:`), so "all 17 commands give their expected results" wasn't run on the committed command. "All 19 commands" for Task 22 holds only on a freshly reset database (F1). The final self-test does pass (rerun here), so this is about the notes' accuracy.
- **Fix:** Rerun both Verify blocks from the committed text after a reset (and after F1's cleanup line), and update the notes. Do the same after the coming ListRow change.
- **Evidence:** confirmed (the replay branch's `task.md` differs from `a882a12` in exactly those lines; the final self-test was rerun with GNU grep on the finished files).

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | Clean. No table, policy, grant or function changes; `supabase/`, `src/lib/`, `src/auth/` and `App.tsx` are untouched (checked by the Verify and the rerun). Suspension still gates every signed-in page (RequireAuth diff: only the container classes, the paused sentence and Nav's props change). The only new raw `<button>` is in `src/components/ui/`. |
| 2 Interfaces | Clean. `Card flush`, `Packed`, `brandOnly` and the removal of `displayName` match their callers; `RequireAuth` still passes `isAdmin` and `onSignOut`. `groupRows` and `checkedAt` are unchanged, and Packed matched `list_weight` (4 of 18). |
| 3 Dark code | Clean. Every file is given whole; the plan's own calls are D112 to D124. F5 is a side effect, not an open choice. |
| 4 Verification | F1, F2, F3, F4. The utility proof and the self-test fail on real breaks (confirmed); the name check and the plan-match are sound. |
| 5 Snippets | Task 22 Verify rerun on the throwaway stack: 18 of 19 as expected (F1 is the 19th; the private-details grep's `.temp` hit is a scratch artefact). Lint, typecheck, build and console check pass (62 loads). 753 tests. The final self-test and the eight greps were rerun with GNU grep. Task 21's Verify and Step 1 were not rerun after the stack went read-only; the 32 files are byte-identical to the replayed ones. |
| 6 Loop fit | F1 (a Verify that can't run twice). One PR per task, no browser-only step in the loop (screenshots stay the planner's), nothing touches hosted infrastructure, no package install by a worker (D111; Step 1 blocks if packages are missing). The in-between state holds: Task 21's components and selector swap work with the old kit and trip pages (the replay's in-between run, and the files are identical). |
| 7 Defaults and retro | N/A: the repo has no `create-new-project.md` or `retro-findings.md`; `forge/db-conventions.md` doesn't apply (no SQL). |
| 8 Blast radius | The throwaway stack: the replay left setup-check rows (F1); no live stack was touched by this review. The loop server's review app installs the new packages on its next `npm install` (package files newer than its stamp). Fonts are bundled (no third-party request, checked). The plan PR changes `package.json` on `main`: if the repo is wired to a host, that is a build of unused packages, nothing more. |
| 9 Free pass | F5, F6, F7. Also checked: the `sed` swaps touch only the intended strings (the setup check's case name keeps "GearForge is invite-only" without "during the beta.", so it isn't rewritten); the weight and sort-rules checks are `src/lib` only (unchanged), so not rerunning them is fine; D117's grandparent text still reads `Total …Base …Worn …Consumables …`. |
