# Tests for seed-dev.sh — sourced by run-tests.sh. The fake `docker`
# (tests/docker-stub/docker) records the call instead of running psql.

seed_sandbox() {
    sandbox "$ONE_TASK_PLAN"
    printf 'DATABASE_URL=postgresql://u:p@127.0.0.1:54341/postgres\n' > "$SB/supabase.env"
}

# run_seed [DIR] — run seed-dev.sh from DIR (default: the sandbox clone). Sets OUT, RC.
run_seed() {
    RC=0
    OUT=$(cd "${1:-$SB/GearForge}" && env \
        PATH="$HERE/docker-stub:$PATH" \
        RALPH_DOCKER_LOG="$SB/docker.log" \
        RALPH_SUPABASE_ENV="$SB/supabase.env" \
        bash "$LOOP_DIR/seed-dev.sh" 2>&1) || RC=$?
}

test_seed_runs_seed_sql_in_the_worker_image() {
    seed_sandbox; mkdir -p "$SB/GearForge/supabase"; : > "$SB/GearForge/supabase/seed.sql"; run_seed
    assert_eq "exits 0" "$RC" 0
    assert_contains "runs the worker image's psql on supabase/seed.sql" "$(cat "$SB/docker.log" 2>/dev/null)" \
        "gearforge-claude-worker:latest psql postgresql://u:p@127.0.0.1:54341/postgres -v ON_ERROR_STOP=1 -f supabase/seed.sql"
}

test_seed_without_a_seed_file_does_nothing() {
    seed_sandbox; run_seed
    assert_eq "exits 0" "$RC" 0
    assert_contains "says there is nothing to seed" "$OUT" "nothing to seed"
    assert_eq "no docker call" "$(cat "$SB/docker.log" 2>/dev/null)" ""
}

test_seed_needs_the_env_file() {
    seed_sandbox; rm "$SB/supabase.env"; run_seed
    assert_eq "stops" "$RC" 1
    assert_contains "says what's missing" "$OUT" "not found"
}

test_seed_needs_the_repo_root() {
    seed_sandbox; run_seed "$SB"
    assert_eq "stops" "$RC" 1
    assert_contains "says where to run it" "$OUT" "Run this from the repo root"
}
