#!/usr/bin/env bash
# ==============================================================================
# APP GATE — GearForge's app-specific parts of the loop's gate, sourced by
# doloop.sh after loop-lib.sh. Kept in its own file so doloop.sh, chain.sh and
# loop-lib.sh stay as close to ForgeDB's engine as possible (spec section 11),
# which makes a later loop template a mechanical extraction.
#
# The whole gate, after every step that ticks a box (run_full_gate):
#   1. database: supabase db reset + supabase test db (run_gate, loop-lib.sh);
#   2. dev seed: seed-dev.sh re-applies the worktree's supabase/seed.sql
#      (the reset already applied it; a second run proves it re-runnable);
#   3. types: supabase gen types (host side; workers have no Supabase CLI)
#      into src/lib/database.types.ts, only once the app exists;
#   4. app: app-check.sh in the worker image (lint, typecheck, vite build,
#      console check in headless Chromium).
# Stops at the first part that fails. The scripts come from this checkout,
# never the worktree, so a worker can't change the check that judges it.
#
# Needs from doloop.sh: CLAUDE_WORKER_IMAGE, SUPABASE_ENV, TASK_NUM, and
# run_gate from loop-lib.sh. Test-only overrides: RALPH_APP_CHECK_STUB, RALPH_SEED_SCRIPT,
# RALPH_TYPES_STUB.
# ==============================================================================

APP_GATE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # this checkout's ralphloop/
SEED_SCRIPT="${RALPH_SEED_SCRIPT:-${APP_GATE_DIR}/seed-dev.sh}"
TYPES_FILE="src/lib/database.types.ts"

# app_gate_preflight — the app check needs Playwright in the worker image. An
# image built without it would fail every step; stop up front with the fix.
app_gate_preflight() {
    [ -n "${RALPH_APP_CHECK_STUB:-}" ] && return 0
    if ! docker run --rm "$CLAUDE_WORKER_IMAGE" node -e "require('playwright')" >/dev/null 2>&1; then
        echo -e "\033[31m[Error] ${CLAUDE_WORKER_IMAGE} has no Playwright, which the gate's app check needs. Rebuild it from the repo root: docker build -t ${CLAUDE_WORKER_IMAGE} - < ralphloop/worker.Dockerfile\033[0m"
        exit 1
    fi
}

# app_gate_prepare_worktree <worktree> — node_modules is gitignored, so a fresh
# worktree has none. Install once, up front, when there is a package.json
# (there is none until the scaffold task writes it).
app_gate_prepare_worktree() {
    [ -n "${RALPH_APP_CHECK_STUB:-}" ] && return 0
    if [ -f "$1/package.json" ] && [ ! -d "$1/node_modules" ]; then
        echo "📦 Installing dependencies for this worktree..."
        docker run --rm --network host --user "$(id -u):$(id -g)" -e HOME=/tmp \
            -v "${1}:${1}" -w "${1}" "$CLAUDE_WORKER_IMAGE" \
            sh -c 'if [ -f package-lock.json ]; then npm ci --no-audit --no-fund; else npm install --no-audit --no-fund; fi'
    fi
}

# gen_types <worktree> <log> <secs> — host side: the database's types for the
# app, from the stack the reset just rebuilt. Skipped until the app exists.
gen_types() {
    [ -f "$1/package.json" ] || { printf '\n== gate: types skipped (no package.json yet)\n' >> "$2"; return 0; }
    printf '\n== gate: types (supabase gen types typescript --local)\n' >> "$2"
    mkdir -p "$1/$(dirname "$TYPES_FILE")"
    if [ -n "${RALPH_TYPES_STUB:-}" ]; then
        ( cd "$1" && timeout "$3" bash "$RALPH_TYPES_STUB" ) > "$1/$TYPES_FILE.tmp" 2>> "$2" < /dev/null || { rm -f "$1/$TYPES_FILE.tmp"; printf '\nGATE: type generation failed.\n' >> "$2"; return 1; }
    else
        ( cd "$1" && timeout "$3" supabase gen types typescript --local --schema public,forge,gear ) > "$1/$TYPES_FILE.tmp" 2>> "$2" < /dev/null || { rm -f "$1/$TYPES_FILE.tmp"; printf '\nGATE: type generation failed.\n' >> "$2"; return 1; }
    fi
    mv "$1/$TYPES_FILE.tmp" "$1/$TYPES_FILE"
}

# run_app_check <worktree> <log> <secs> — this checkout's app-check.sh in the
# worker image (mounted read-only at /ralph-loop), in the worktree. Named, so a
# timeout can remove the container.
run_app_check() {
    if [ -n "${RALPH_APP_CHECK_STUB:-}" ]; then
        ( cd "$1" && timeout "$3" bash "$RALPH_APP_CHECK_STUB" ) < /dev/null >> "$2" 2>&1
        return
    fi
    local name rc=0
    name="gearforge-appcheck-${TASK_NUM}-$(date -u '+%Y%m%d-%H%M%S')"
    timeout -k 5 "$3" docker run --rm --name "$name" \
        --network host --user "$(id -u):$(id -g)" -e HOME=/tmp \
        -v "${1}:${1}" -v "${APP_GATE_DIR}:/ralph-loop:ro" -w "$1" \
        --env-file "$SUPABASE_ENV" \
        "$CLAUDE_WORKER_IMAGE" \
        bash /ralph-loop/app-check.sh < /dev/null >> "$2" 2>&1 || rc=$?
    if [ "$rc" -eq 124 ] || [ "$rc" -eq 137 ]; then
        docker rm -f "$name" >/dev/null 2>&1 || true
        printf '\nGATE TIMEOUT: the app check did not finish within %s seconds.\n' "$3" >> "$2"
    fi
    return "$rc"
}

# run_full_gate <worktree> <log> <secs> — the whole gate (see the header).
run_full_gate() {
    local rc=0
    run_gate "$1" "$2" "$3" || return $?
    printf '\n== gate: dev seed (seed-dev.sh)\n' >> "$2"
    ( cd "$1" && RALPH_SUPABASE_ENV="$SUPABASE_ENV" timeout "$3" bash "$SEED_SCRIPT" ) < /dev/null >> "$2" 2>&1 || rc=$?
    if [ "$rc" -ne 0 ]; then
        printf '\nGATE: the dev seed failed (exit %s).\n' "$rc" >> "$2"
        return "$rc"
    fi
    gen_types "$1" "$2" "$3" || return $?
    printf '\n== gate: app check (lint, typecheck, production build, console check)\n' >> "$2"
    run_app_check "$1" "$2" "$3"
}
