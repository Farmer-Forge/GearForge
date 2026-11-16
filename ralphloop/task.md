# GearForge Implementation Plan (v1)

> For the loop: `doloop.sh` makes one worker call per unchecked step, in order, inside Task N's own worktree, and opens one PR per task after the gate has passed after every ticked step and ratify has written `RATIFIED: Task N`. Task 1 is manual infrastructure, checked off by hand; `doloop.sh` refuses it.
> Spec: `docs/superpowers/specs/2026-11-15-gearforge-design.md` (binding). Conventions: `forge/db-conventions.md` (binding). Tasks 2 to 8 are added by the plan's own PR (architect, then plan adversary, then Shawn).

## Task 1: Manual infrastructure (done by hand, before the loop)

- [x] **Step 1: The first commit on `main`: README, `.gitignore`, `CONTEXT.md`, ADRs 0001 to 0003 and the spec copy**
- [ ] **Step 2: The local stack: `config.toml` (`project_id = "GearForge"`, ports 54331 to 54338, `[api] schemas` with `forge` and `gear`), ForgeDB v0.1.0 migrations and tests byte for byte, the `gear` bootstrap migration, and the conventions note (PR #1)**
- [ ] **Step 3: The loop: ForgeDB's engine, `app-gate.sh`, `app-check.sh`, `console-check.mjs`, `serve-spa.mjs`, `review.sh` on 5173, the ratify prompt and proof doc, and the stub tests green on the loop server (PR #2)**
- [x] **Step 4: Worker image `gearforge-claude-worker:latest` built on the loop server from `ralphloop/worker.Dockerfile`**
- [ ] **Step 5: Secrets on the loop server: the Supabase env file (done) and the loop's env file with a repo-scoped PAT (Shawn)**
- [ ] **Step 6: The dense `docs/superpowers/Design.md` and `docs/superpowers/style-task.md`, approved by Shawn**
