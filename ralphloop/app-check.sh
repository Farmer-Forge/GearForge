#!/usr/bin/env bash
# ==============================================================================
# APP CHECK — the app half of the loop's gate (app-gate.sh runs it after the
# database half and the types). Runs INSIDE the worker image, in a task's
# worktree, with the loop's env file (SUPABASE_URL, SUPABASE_ANON_KEY,
# DATABASE_URL). The loop runs the copy in its own checkout (mounted read-only
# at /ralph-loop), never the worktree's, so a worker can't change the check
# that judges it.
#
# 1. Writes the gitignored .env.local the app reads (VITE_SUPABASE_URL,
#    VITE_SUPABASE_ANON_KEY), pointed at the local stack.
# 2. npm ci, only if node_modules is missing.
# 3. npm run lint, then npm run typecheck (scripts the scaffold task defines).
# 4. vite build: the optimized bundle users get, into dist/.
# 5. console-check.mjs on that build: headless Chromium crawls it, signed out
#    and as each dev-seed user that exists, and fails on any console error.
#
# Workers can run it themselves before ticking a step:
#   bash ralphloop/app-check.sh
# Skips (exit 0) on a branch with no package.json yet.
# ==============================================================================
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="dist"

if [ ! -f package.json ]; then
    echo "app check: skipped (no package.json on this branch yet)."
    exit 0
fi
: "${SUPABASE_URL:?app check: SUPABASE_URL is not set (the loop passes its env file)}"
: "${SUPABASE_ANON_KEY:?app check: SUPABASE_ANON_KEY is not set (the loop passes its env file)}"

( umask 077; printf 'VITE_SUPABASE_URL=%s\nVITE_SUPABASE_ANON_KEY=%s\n' "$SUPABASE_URL" "$SUPABASE_ANON_KEY" > .env.local )

if [ ! -d node_modules ]; then
    echo "== app check: npm ci (no node_modules yet)"
    npm ci --no-audit --no-fund
fi

echo "== app check: lint"
npm run lint

echo "== app check: typecheck"
npm run typecheck

echo "== app check: production build (vite build)"
rm -rf "$BUILD_DIR"
npx vite build

# The dev seed's users that exist on this branch (none until the seed task).
USERS=""
if [ -n "${DATABASE_URL:-}" ]; then
    USERS=$(psql "$DATABASE_URL" -X -q -t -A -c \
        "select string_agg(email, ',' order by email collate \"C\") from auth.users where email in ('admin@gearforge.test', 'pat@gearforge.test', 'robin@gearforge.test', 'sam@gearforge.test')" 2>/dev/null || true)
fi

echo "== app check: console check"
CONSOLE_CHECK_USERS="$USERS" node "$HERE/console-check.mjs" "$BUILD_DIR"
