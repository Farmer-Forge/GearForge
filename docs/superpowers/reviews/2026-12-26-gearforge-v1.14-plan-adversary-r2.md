Status: describes draft 4e58622; every finding fixed in the commit that adds this file. Reviewer: Opus.

# Plan adversary: ralphloop/task.md (v1.14, Task 34), round 2 (Opus), 2026-12-26

**Verdict:** 1 High, 1 Med, 2 Low. Architect can fix: 4. Decision for the gate: 0.

Codex's round 1 found nothing, so there are no earlier findings to track.

*(If you save this under `docs/`: I kept it free of the words F1's grep catches, so it won't add to that problem. Check any header you add.)*

## Findings

### F1. The private-details grep in Step 3 can't give its expected result: two docs already on `main` trip it
- **Severity:** High
- **For:** architect can fix
- **Where:** Task 34, Step 3, the `private-details grep` line (also Global Constraints 11)
- **Failure:** On this branch the command prints 5 lines and then "private-details grep exit 0". The plan expects only "private-details grep exit 1". The worker may not edit `docs/` and must follow Global Constraints 3, so it logs `BLOCKED:` and the loop stops at Step 3. If it ticks anyway, ratify meets the same mismatch.
- **Fix:** Reword the 5 lines on the plan branch, so the merge base is clean when the loop starts. They are lines 3 and 18 of `docs/superpowers/specs/2026-12-25-gearforge-walkthrough-1-design.md`, and lines 3 and 26 (plus the builder's name on line 3) of `docs/superpowers/specs/2026-12-25-gearforge-starter-choices-design.md`. They hold a home-folder path to the workbench thread, the coordinator's name, and the loop server's name without "loop" after it. Don't loosen the grep. Re-run it last, after the review reports and decisions are committed under `docs/`, because those files are scanned too.
- **Evidence:** confirmed. I ran the exact command in the worktree at `4e58622`. `git grep` at HEAD shows both files are tracked, and the starter-choices spec came in with #66. The new spec and the v1.14 decisions file are clean.
  - Correction to the Fix's line list: the grep printed 4 matching lines (2 per file), then the exit line.

### F2. A recovery link whose tokens are dead still shows the form for another account signed in on that browser
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 34, Step 1, `src/lib/supabase.ts` (`openedFromBadLink`) and `ResetPasswordPage.tsx`; Review Focus 34
- **Failure:** `openedFromBadLink` only sees an `error_code` or `error_description` in the address. If the address carries `#access_token=…&type=recovery` but supabase-js can't use it, auth-js 2.119 returns an error and deliberately keeps the existing session. This happens when the landing address is reopened from history after the token expires, or when the connection drops during its `/user` call. The page then shows "For pat@gearforge.test." with a working form, and saving changes Pat's password. Review Focus 34 says "A link that no longer works shows no form, even with someone else signed in", so that claim is false for this case. The form does name the account, which is why this is Med and not High.
- **Fix:** Also treat the link as bad when the client failed to use it.
  - `supabase.auth.initialize()` returns the cached start-up result, and its `error` is set in both cases and null for a good link. For example, export a promise from `src/lib/supabase.ts` built on it, and have the page keep the spinner until it settles.
  - Keep the synchronous address read as well.
  - Add a case to the reset check: Pat signed in, open `/reset-password#access_token=<junk JWT>&expires_in=3600&refresh_token=x&token_type=bearer&type=recovery`, and expect the "expired" text and no form.
  - Then update the counts: "26 PASS", the `wc -l` figures and the break-test list.
- **Evidence:** confirmed. I built the plan's seven files and ran them in Chromium against a fake Auth server, with Pat's session stored and another user's recovery tokens in the address.

| `/user` answer | What the page showed | `initialize()` error |
|---|---|---|
| 200 | the link's own account | none |
| 403 `bad_jwt` (expired token) | **Pat's form; `PUT /user` was sent as Pat** | `AuthApiError` |
| connection dropped | **Pat's form; `PUT /user` was sent as Pat** | `AuthRetryableFetchError` |
| 403 `session_not_found` | "expired", no form | not recorded |

### F3. A second unfilled placeholder, `@@REPLAY@@`, sits where the replay evidence belongs
- **Severity:** Low
- **For:** architect can fix
- **Where:** Self-Review Notes, "How the code was checked"
- **Failure:** Only `@@REVIEWS@@` was declared as known. As it stands, the plan doesn't say whether Step 3's commands were replayed from the plan text in a fresh worktree. F1 suggests the grep block wasn't, or that its output wasn't read.
- **Fix:** Replay all of Step 3 after fixing F1 and F2, compare every line with its `# expect:`, and write the result there. Grep for `@@` before the gate.
- **Evidence:** confirmed (`grep -n '@@' ralphloop/task.md` gives lines 917 and 925).

### F4. One reset-check assertion can read the spinner instead of the message
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 34, Step 3, `reset-check.mjs`, "so does the page with nobody signed in"
- **Failure:** `Spinner` also has `role="status"`. This case calls `status(stranger)` straight after `goto`, without waiting for the heading as the other dead-link cases do. On a slow machine it could read "Loading…" and fail correct code.
- **Fix:** Put `(await heading(stranger, 'Set a new password')) &&` in front, as in the case above it.
- **Evidence:** reasoning only. It never happened in 180 completed runs, including 40 at 6x and 40 at 15x CPU slowdown. A further run with all cores loaded timed out before giving a result.

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | F2. Otherwise clean: same answer for known and unknown emails; `redirectTo` always sent; an address carrying an auth error hides the form. No tables or functions change. |
| 2 Interfaces | Clean. Consumed names and signatures match `invite.ts`, `errors.ts` and `session.tsx`. |
| 3 Dark code | Clean. Every file is given in full. |
| 4 Verification | F1, F4, and the missing case in F2. The check has 26 result lines, as expected. Not run here: every line needing the database or stack (reset check, pgTAP, app check, the 19 earlier browser checks). |
| 5 Snippets | The seven files extract at the stated line counts (23, 70, 64, 98, 74, 81, 109). Lint, typecheck and `vite build` pass with the pinned packages. `reset-check.mjs` parses. No SQL migration in the plan. |
| 6 Loop fit | F1 stops the loop. Otherwise clean: one PR, no human step inside the task, nothing hosted touched. |
| 7 Defaults and retro | Not run: I wasn't given `create-new-project.md` or `retro-findings.md`. |
| 8 Blast radius | Clean. The password is shared with Campsites, and the page says so. No trigger, config or schema change. |
| 9 Free pass | F3. The `Tier: L` line is present and right for an auth change. |

## Checked and found sound
- **Dead link and an existing session:** auth-js 2.119 doesn't remove the session or clear the hash on an error, so the "someone else signed in" case and the about:blank case that follows it behave as the plan expects.
- **Email limit on reruns:** `email_sent = 2` in `config.toml` doesn't apply locally. CLI 2.117 sets the limit to 360000 unless SMTP is configured. That is the CLI on this machine; I didn't check the loop server's version.
- **Other static expects:** the source, UI-words, name, service-role and style greps give their expected lines with the seven files in place. The `public` grep does too. There are 38 test files and their plans sum to 1107. `v113.sed` is 15 lines.
- **Spec section 4:** every statement has code, and the ones a user can see are covered by the reset check, apart from F2's gap.

Nothing was run on the loop server, and the worktree is unchanged. The experiment for F2 is the planner's scratch folder. The scratch `src/lib/supabase.ts` beside it has one extra debug line of mine, so don't copy from it.
