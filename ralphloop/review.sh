#!/bin/bash
# ==============================================================================
# REVIEW — start (or refresh) the app on this server for browser QC.
# ==============================================================================
# Serves the canonical clone's current main at http://<this server's LAN IP>:5173,
# so the app can be checked from a browser anywhere on the home network, with
# no SSH tunnels. GitHub stays the source of truth for the code; this is only
# for looking at it running. It also prints the Supabase Studio address.
#
# By default it serves the PRODUCTION build (vite build: the optimized bundle
# users get, pointed at the local stack) with ralphloop/serve-spa.mjs, so QC
# sees what users see. The production build does not follow main by itself:
# re-run this after merges (chain.sh does, as its last step).
#
#   ./ralphloop/review.sh         # production build (default)
#   ./ralphloop/review.sh --dev   # Vite's dev server, which rebuilds by
#                                 # itself as main moves
#
# Idempotent: it rewrites .env.local (the app's local settings, gitignored),
# re-applies the dev seed, installs packages only when package.json or
# package-lock.json changed, and (re)starts the review container, which
# restarts on its own after a reboot. Before the app exists (no package.json)
# it only prints the Studio address.
#
# Run ON the server, as the claude account, from the repo root:
#   ./ralphloop/review.sh
# Stop it when done: docker rm -f gearforge-dev
#
# Test-only overrides: RALPH_REVIEW_HOST, RALPH_REVIEW_WAIT_SECONDS,
# RALPH_SUPABASE_ENV, RALPH_SEED_SCRIPT.
# ==============================================================================

set -euo pipefail

CONTAINER="gearforge-dev"
IMAGE="gearforge-claude-worker:latest"
PORT=5173
SUPABASE_ENV="${RALPH_SUPABASE_ENV:-$HOME/.secrets/gearforge-supabase.env}"
WAIT_SECONDS="${RALPH_REVIEW_WAIT_SECONDS:-60}"

fail() { echo -e "\033[31m[Error] $*\033[0m" >&2; exit 1; }

MODE=production
case "${1:-}" in
    "") ;;
    --dev) MODE=dev ;;
    *) fail "Unknown option '$1'. Usage: ./ralphloop/review.sh [--dev]" ;;
esac
BUILD_DIR="dist"

[ -f ralphloop/task.md ] && [ -e .git ] || fail "Run this from the repo root, e.g. ./ralphloop/review.sh"
[ -f "$SUPABASE_ENV" ] || fail "$SUPABASE_ENV not found (Task 1's Supabase values)."

# This server's address on the home network: the source address it would use
# to reach the internet.
HOST="${RALPH_REVIEW_HOST:-$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "src") { print $(i + 1); exit } }')}"
[ -n "$HOST" ] || fail "Couldn't work out this server's LAN address. Set RALPH_REVIEW_HOST and re-run."

STUDIO_PORT=$(awk '/^\[studio\]/ { s = 1; next } /^\[/ { s = 0 } s && /^port *=/ { print $3; exit }' supabase/config.toml 2>/dev/null || true)
studio_line() {
    if [ -n "$STUDIO_PORT" ]; then echo "   Supabase Studio (database): http://${HOST}:${STUDIO_PORT}"; fi
}

# Make sure the dev logins and sample data exist.
SEED="${RALPH_SEED_SCRIPT:-$(dirname "${BASH_SOURCE[0]}")/seed-dev.sh}"
bash "$SEED" || echo "⚠️  Dev seed failed — run ./ralphloop/seed-dev.sh by hand to see why."

if [ ! -f package.json ]; then
    echo "Nothing to serve yet — there's no package.json on this branch (the app's scaffold task hasn't been merged)."
    studio_line
    exit 0
fi

# The app's settings — Task 1's values, but with Supabase's address changed
# from 127.0.0.1 (which only means "this server" from inside it) to the LAN
# address, so a browser on another machine can reach it too.
(
    set -a
    # shellcheck disable=SC1090
    . "$SUPABASE_ENV"
    set +a
    API_PORT="${SUPABASE_URL##*:}"
    API_PORT="${API_PORT%%/*}"
    umask 077
    printf 'VITE_SUPABASE_URL=http://%s:%s\nVITE_SUPABASE_ANON_KEY=%s\n' "$HOST" "$API_PORT" "$SUPABASE_ANON_KEY" > .env.local
)
chmod 600 .env.local

# Install packages only when they changed since the last install.
STAMP="node_modules/.review-installed"
if [ ! -f "$STAMP" ] || [ package.json -nt "$STAMP" ] \
    || { [ -f package-lock.json ] && [ package-lock.json -nt "$STAMP" ]; }; then
    echo "📦 Installing packages…"
    docker run --rm --network host --user "$(id -u):$(id -g)" -e HOME=/tmp \
        -v "$PWD:$PWD" -w "$PWD" "$IMAGE" npm install
    mkdir -p node_modules
    touch "$STAMP"
fi

if [ "$MODE" = production ]; then
    echo "🏗️  Building the production bundle (vite build)…"
    docker run --rm --network host --user "$(id -u):$(id -g)" -e HOME=/tmp \
        -v "$PWD:$PWD" -w "$PWD" "$IMAGE" npx vite build \
        || fail "The production build failed — see the output above. (./ralphloop/review.sh --dev serves the dev build instead.)"
    SERVE=(node ralphloop/serve-spa.mjs "$BUILD_DIR" "$PORT" 0.0.0.0)
else
    SERVE=(npx vite --host 0.0.0.0 --port "$PORT" --strictPort)
fi

# (Re)start the server. --restart unless-stopped brings it back after a reboot.
docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
docker run -d --name "$CONTAINER" --restart unless-stopped --network host \
    --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:$PWD" -w "$PWD" \
    "$IMAGE" "${SERVE[@]}" >/dev/null

if [ "$WAIT_SECONDS" -gt 0 ]; then
    READY=0
    for ((i = 0; i < WAIT_SECONDS; i++)); do
        if curl -s -o /dev/null "http://localhost:${PORT}/"; then READY=1; break; fi
        sleep 1
    done
    if [ "$READY" != "1" ]; then
        docker logs --tail 20 "$CONTAINER" 2>&1 || true
        fail "The app didn't come up on port ${PORT} within ${WAIT_SECONDS}s — see the container log above."
    fi
fi

echo -e "\033[32m✅ Review app running (${MODE} build): http://${HOST}:${PORT}\033[0m"
echo "   Dev logins: admin@gearforge.test / gearforge-admin, pat@gearforge.test / gearforge-pat, robin@gearforge.test / gearforge-robin, sam@gearforge.test / gearforge-sam"
studio_line
echo "   If a browser elsewhere on the network can't reach the app, open the port once — as yourself, not claude (it has no sudo):"
echo "   sudo ufw allow from ${HOST%.*}.0/24 to any port ${PORT} proto tcp"
