Status: describes draft b858af7; round 2's findings are fixed in the commit that adds this file

Opus round: the extra round for a Tier L plan whose Codex round 1 had no findings.

# Plan adversary: `ralphloop/task.md`, round 2, 2026-12-28

**Verdict:** 0 High, 0 Med, 4 Low. Architect can fix: 4. Decision for the gate: 0.

Previous findings: none (round 1 reported none). Draft reviewed: `b858af7`.

## Findings

### F1. A waiting person whose display name is an empty string shows as a row with no name and no email
- **Severity:** Low (needs a hand-made API call or sign-up; Gear's own form saves a blank name as null)
- **For:** architect can fix
- **Where:** Task 38, Step 1 (`WaitingPeople.tsx`, `loadWaitingPeople` in `admin.ts`)
- **Failure:** Anyone signed in without an invite can set `public.profile.display_name` to `''` (they hold the update grant, and the column has no check). Then `p.displayName ?? p.email` renders `''` and `p.displayName && …` skips the email, so the admin sees three dates and can't tell who it is. The user list already has this flaw, but only invited people reach that list; this one is open to strangers.
- **Fix:** In `loadWaitingPeople`, map the name with `(p.display_name as string | null)?.trim() || null`, so a blank name falls back to the email. Add a blank-name case to the waiting check and update its PASS count (14) if it is a new line.
- **Evidence:** confirmed for the database (extra SQL run on a throwaway stack: as the waiting person, `update public.profile set display_name = ''` and then `'   '` each gave `UPDATE 1`, and the function returned `[   ]`); the rendering is reasoning only, from the component's source

### F2. Two carried-over rules point at `01800` test numbers that Task 37 moves
- **Severity:** Low
- **For:** architect can fix
- **Where:** Global Constraints 18; Review Focus 13 and 16
- **Failure:** The two new refusals push the result-column test from 22 to 24, the planted-name tests from 23-25 to 25-27, and the refusals from 2-21 to 2-23. Constraint 18 ("`01800` tests 1 and 22") is given to ratify as current, but test 22 is now "anon: admin_users". The new `01800` header already says 24.
- **Fix:** In the v1.16 sentence of constraint 18, add that `01800`'s test 22 is now 24 and its later tests move by two; put the same note in Review Focus 13 and 16, or in 37.
- **Evidence:** confirmed (extracted the plan's `01800` and numbered its assertions)

### F3. The only thing holding Task 38's PR is a note in the plan; the PR itself says to merge
- **Severity:** Low (assumes whoever merges works from the PR and the usual merge evidence)
- **For:** architect can fix
- **Where:** Task 38, the "For whoever merges" note
- **Failure:** `doloop.sh` opens a normal PR whose body says "Merge with Squash and merge" and doesn't mention the wait. If it is merged before the migration is live, the live Users page shows an error above the list until the push; the user list still works.
- **Fix:** In the note, tell the person running the loop to convert the PR to a draft, or comment "Hold: waits for `20261229000100` on the hosted project", as soon as it opens. Also name the check that lifts the hold: the hosted migration list contains `20261229000100`.
- **Evidence:** confirmed (read `doloop.sh` lines 791 and 816-821); the early merge is reasoning only

### F4. The migration's version can fall behind a Campsites migration that is pushed first
- **Severity:** Low (assumes Campsites pushes a migration stamped after `20261229000100` before this one goes live)
- **For:** architect can fix
- **Where:** Task 37, the migration's file name; Out of Scope (the hosted push)
- **Failure:** Both apps share one migration history. The deploy repo's README says the CLI refuses a version older than the latest applied, and forbids `--include-all` for routine pushes. Campsites stamps real times, so one made on 29 December and pushed first would block this file, which would then need a rename after merge.
- **Fix:** Add a line to Task 37's merge notes: this migration goes out before, or in the same push as, any Campsites migration with a later stamp. Check the hosted list just before the push.
- **Evidence:** confirmed that no conflict exists now (the latest in the deploy repo's current checkout is `20261228023021`); the future conflict is reasoning only

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | F1 (display only). Otherwise clean: both checks come first, `search_path` is empty, `anon` and `PUBLIC` are revoked, and there is no new table or write path. `authenticated` can't insert into `forge.profile_setting`. |
| 2 Interfaces | Clean. Column names and types match between Task 37 and Task 38. |
| 3 Dark code | Clean. Every file is given in full. |
| 4 Verification | Clean. `01000` and `01800`, diffed against `main`, only gain: one name, one signature, two refusals, new messages and notes. The 14 checks were counted. The "removed lines" grep can't see a deleted SQL comment (its diff line starts `---`), but plan-match covers that. The swapped old checks still assert exact values (`/kits/start`, `11`). |
| 5 Snippets | SQL: `== TESTS` Files=41, Tests=1155, PASS, and `== RUN-SQL extra.sql` exit 0, in `2026-12-28-gearforge-v1.16-sql-r2.txt`. Front end and curl lines: not run by me; I read the planner's replay logs on the loop server, where both Verify runs of Task 38 show every check passing, except the private-details grep the plan explains. I read Task 37's logs only by exit code (0, twice). |
| 6 Loop fit | F3. Otherwise clean: two tasks, tests beside their rule, no human step, `chain.sh` ruled out. |
| 7 Defaults and retro | N/A: no defaults or retro file was given, and none was found in the repo. |
| 8 Blast radius | F4. The function only reads `auth.users` and `public.profile`, and adds no trigger. The spec's signal holds: `forge.ensure_profile()` is the only insert into `forge.profile_setting` in the migrations, only Gear's `loadAccount` calls it in app code, and a search of Campsites' `main` (`src`, `supabase/functions`) found no use of it or of `forge`. |
| 9 Free pass | Clean beyond F1 to F4. Tier L is right. A demoted admin with no settings row would join the list, which is correct: they then need an invite. |

