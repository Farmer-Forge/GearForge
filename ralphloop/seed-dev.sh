#!/bin/bash
# ==============================================================================
# DEV SEED: re-apply supabase/seed.sql to the local stack. Safe to run any time.
# ==============================================================================
# `supabase db reset` already applies supabase/seed.sql. This script re-applies
# it without a reset (chain.sh does so after every merge), through the worker
# image's psql, since ralph's host has no psql of its own. The seed is written
# to be re-runnable (spec section 9). Until the seed task writes
# supabase/seed.sql there is nothing to apply, and this says so and exits 0.
#
# Run ON ralph, as the claude account, from the repo root:
#   ./ralphloop/seed-dev.sh
#
# Test-only override: RALPH_SUPABASE_ENV.
# ==============================================================================

set -euo pipefail

IMAGE="gearforge-claude-worker:latest"
SUPABASE_ENV="${RALPH_SUPABASE_ENV:-$HOME/.secrets/gearforge-supabase.env}"

fail() { echo -e "\033[31m[Error] $*\033[0m" >&2; exit 1; }

[ -f ralphloop/task.md ] && [ -e .git ] || fail "Run this from the repo root, e.g. ./ralphloop/seed-dev.sh"
[ -f "$SUPABASE_ENV" ] || fail "$SUPABASE_ENV not found (Task 1's Supabase values)."

DATABASE_URL=$(set -a; . "$SUPABASE_ENV"; echo "${DATABASE_URL:-}")
[ -n "$DATABASE_URL" ] || fail "DATABASE_URL is not set in $SUPABASE_ENV."

if [ ! -f supabase/seed.sql ]; then
    echo "No supabase/seed.sql yet — nothing to seed."
    exit 0
fi

docker run --rm --network host --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:$PWD" -w "$PWD" "$IMAGE" \
    psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/seed.sql
