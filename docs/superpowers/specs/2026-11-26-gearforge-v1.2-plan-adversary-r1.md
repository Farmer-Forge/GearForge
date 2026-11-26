# Plan adversary: ralphloop/task.md (Task 14), round 1, 2026-11-26

**Verdict:** 0 High, 2 Med, 1 Low. Architect can fix: 2. Decision for Shawn: 1.

## Findings

### F1. Name descending breaks the spec's tie rule for items with the same name
- **Severity:** Med
- **For:** decision for Shawn
- **Where:** Task 14, Step 1 (`gearFilter.ts` `sortRows`), and Review Focus 22
- **Failure:** `sortRows` does Name descending as `[...rows].reverse()`, so two items with the same name come out by id descending. Spec section 4 says both "Name: … Descending is that order reversed" and "Ties: rows equal on the sort column keep the load order (name, then id), in both directions", and Review Focus 22 repeats the second rule. Those two sentences disagree for Name, and the code follows the first. Ratify is told to break each criterion against the spec. If it plants two same-named items, sorts by Name descending and reads the tie rule literally, it can REJECT the task and stall the loop. Nothing in the plan records which sentence wins.
- **Fix:** Shawn, pick one. (a) Keep the full reverse, and the architect adds a sentence to the plan (Review Focus 22 and the Task 14 intro) and to the spec copy saying the tie rule doesn't apply to Name, where descending reverses ties too. (b) Keep same-named items in id order in both directions: Name descending reverses the name groups but keeps id order inside each group. The architect changes `sortRows` and adds a same-name case to the sort check.
- **Evidence:** reasoning only (from the code as given; the same-name pair is the fixture Task 12's paging check already plants)

### F2. The sort check can't fail for three of the spec's comparison rules, though Review Focus 22 says they're covered
- **Severity:** Med
- **For:** architect can fix
- **Where:** Task 14, Step 3 (`sort-check.mjs`), and Review Focus 22
- **Failure:** I changed `gearFilter.ts` three ways at once. Type now sorts by `typeKey` instead of `typeName`, which the spec rules out ("not its key"). The brand `.trim()` is gone (D34). `localeCompare(b, 'en', { sensitivity: 'base' })` became a bare `localeCompare(b)`. The sort check still passed all 20 cases. The seed's type keys sort in the same order as their names, no seeded brand is blank-but-spaces or differs from another only in case, and headless Chromium already defaults to an English locale. Plan-match pins Task 14's own code, so today's build is correct. But Review Focus 22 tells ratify and Shawn that the check guards "case-insensitive in a fixed locale", and a later task that edits `gearFilter.ts` could break any of these three rules with the check still passing.
- **Fix:** Add cases that tell these apart. The simplest is a small Node check in the Verify that bundles `src/lib/gearFilter.ts` with the esbuild that comes with Vite and calls `filterItems` on made-up `GearItem`s: a type whose key order differs from its name order, a brand of only spaces (must go last), brands `MSR` and `msr` sorted descending (with `sensitivity: 'base'` they tie and keep name order), and a run under a non-English default locale. Or plant extra `CHECK …` items in the browser check for the brand cases. Either way, say in Review Focus 22 which case covers which rule.
- **Evidence:** confirmed (on the loop server's throwaway stack: applied the three changes to the checkout of Steps 1 and 2, `npm run build`, ran the plan's `sort-check.mjs` extracted from the plan on `main`: 20 PASS, exit 0; restored the file and rebuilt)

### F3. The v1.1 Self-Review Notes now sit inside Task 14's section, so ratify gets them as part of the task
- **Severity:** Low
- **For:** architect can fix
- **Where:** Task 14 placement (`## Task 14` was inserted above `## Self-Review Notes (v1.1)`)
- **Failure:** `task_section_range` runs from `## Task 14:` to the end of the file (lines 12845 to 13830), so `task-section.md` for ratify now holds v1.1's notes as well: admin break-tests, invite coverage and parse notes. Ratify is told to cover what its task section says. That spends its wall-clock budget on v1.1 claims, and invites a rejection over something Task 14 doesn't touch. Before this commit those notes sat inside Task 13's finished section, after the last task of their own iteration (as v1's notes do after Task 8).
- **Fix:** Put `## Task 14` after the v1.1 notes (and the `---` before them), so v1.1's notes go back into Task 13's section. Leave the v1.2 notes after Task 14. Plan-match is unaffected, because neither notes section has a "Create … with exactly this content" line.
- **Evidence:** confirmed (`task_section_range ralphloop/task.md 14` from `ralphloop/loop-lib.sh` prints `12845 13830`; `check-task-md.sh` shows Task 14 with 4 open steps and 16 `# expect:` lines)

## Sweeps

| Sweep | Result |
|---|---|
| 1 Security | N/A: front end only, with no table, policy, grant or function. The address parameters are read through a whitelist (`readSort`), or used only in comparisons and in React-escaped text. Nothing new reaches the API. `SUPABASE UNCHANGED` and the service-role grep are in the Verify. Clean. |
| 2 Interfaces | Clean. `itemText`, `itemWeight`, `GearItem.typeName` / `typeKey`, `loadItems()` (by name, then id), `pageOf` / `filterQuery` in `ItemFormPage`, and the Pager group "Previous and next" all exist on `main` as Task 14 consumes them. The only other user of `GearFilter` (`ItemFormPage`) never builds one by hand, so typecheck holds after Step 1. |
| 3 Dark code | F1 (which spec sentence wins for Name ties). Everything else is given in full, and nothing is left for the worker to invent. |
| 4 Verification | F2. Each other rule has a wrong version that the check catches: the eight break-tests in the Self-Review Notes, blanks in a fixed name order in both directions (two blank weights), and paging from both ends. |
| 5 Snippets | On the throwaway stack's checkout of Steps 1 and 2: the Verify's plan-match line prints `4 MATCH`; `npm run lint`, `npm run typecheck` and `npm run build` exit 0 in the worker image; the sort check gives 20 PASS, exit 0, and leaves 0 `CHECK %` rows. Not run myself: the full `app-check.sh` crawl and the gear and paging reruns, because another project's loop was running on the server and I kept the load light. The architect reports them passing. There is no SQL. |
| 6 Loop fit | Clean apart from F3. One task, one PR, run with `doloop.sh`. Every check is headless and finishes on its own under `timeout`. Shawn's browser QC is outside the loop. Step titles are unique in the plan, and nothing touches real infrastructure. |
| 7 Defaults and retro | The project defaults are followed: spec first, a decisions file, a de-identified spec copy in the repo, unique step titles, one PR per task. GearForge has no `retro-findings.md`. Note: the defaults file says adversary findings go outside the repository because they name machines. This file is written where the caller asked, and it has no machine names or addresses. |
| 8 Blast radius | `Table.tsx` is used by the kit, trip and admin pages. `Th`, `Td` and the rest are unchanged, and only `SortTh` is added. `gearFilter.ts` is also used by `ItemFormPage`, where links now carry `sort` / `desc`. `Design.md` is binding for every UI step and gains one entry. GearForge's local loop stack is shared with the review app on 5173: while the Verify runs, Pat's gear shows a `CHECK blank` item, and the check deletes `CHECK blank` by name across all households. That is safe on dev data, but QC during a Verify sees 28 items. The loop server: another project's `doloop.sh` is running now, so Task 14 would be the second loop at once (within the stated two-loop capacity). No shared schema, `auth.users` trigger or ForgeDB vocabulary is touched. |
| 9 Free pass | As Pat: crafted addresses (`?sort=…&desc=…&type=…`) can only re-order Pat's own rows, and an unknown value falls back to the default. As the worker: Steps 1 and 2 are full files, Step 1's gate state builds, and the Verify's lines stand alone. Nothing beyond F1 to F3. |
