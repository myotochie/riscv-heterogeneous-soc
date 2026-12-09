#!/usr/bin/env bash
# Test run_full_regression.sh itself, with fake suites in a temporary tree.
# No RTL is compiled. This file is not a regression suite: the launcher only
# collects run_unit_tests.sh and verification/scripts/run_*.sh.
#
# Usage: VERILATOR=/path/to/verilator bash scripts/test_regression_launcher.sh
set -uo pipefail
SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPTS/verilator_env.sh" || exit 2
source "$SCRIPTS/riscv_c_toolchain_env.sh" || exit 2
WORK="$(mktemp -d "${TMPDIR:-/tmp}/rv64-launcher.XXXXXX")"
errors=0

check() { # check <description> <command...>
    local description="$1"
    shift
    if "$@"; then
        echo "[PASS] $description"
    else
        echo "[FAIL] $description"
        ((errors+=1))
    fi
}

# Build a tree holding the real launcher and four passing fake suites.
new_tree() { # new_tree <name>
    TREE="$WORK/$1"
    mkdir -p "$TREE/scripts" "$TREE/verification/scripts"
    cp "$SCRIPTS"/{run_full_regression,verilator_env,riscv_toolchain_env,riscv_c_toolchain_env}.sh \
        "$TREE/scripts/"
    local path
    for path in scripts/run_unit_tests verification/scripts/run_{a,b,c}; do
        echo 'echo fake suite' > "$TREE/$path.sh"
    done
}

launch() { # launch <jobs>; sets STATUS, writes console.log and results/
    JOBS="$1" LOG_ROOT="$TREE/results" timeout 60 \
        bash "$TREE/scripts/run_full_regression.sh" > "$TREE/console.log" 2>&1
    STATUS=$?
}

summary_is() { # summary_is <unit> <a> <b> <c>: also checks the order
    diff <(printf 'suite\tresult\n'
           printf '%s\t%s\n' scripts/run_unit_tests.sh "$1" \
               verification/scripts/run_a.sh "$2" \
               verification/scripts/run_b.sh "$3" \
               verification/scripts/run_c.sh "$4") \
         "$TREE/results/summary.tsv"
}

for jobs in 1 4; do
    new_tree "pass_$jobs"
    echo 'sleep 1' >> "$TREE/scripts/run_unit_tests.sh" # Finishes last.
    launch "$jobs"
    check "JOBS=$jobs: success returns 0" test "$STATUS" -eq 0
    check "JOBS=$jobs: summary complete and ordered" summary_is PASS PASS PASS PASS

    new_tree "fail_$jobs"
    echo 'echo broken-marker; exit 1' > "$TREE/verification/scripts/run_a.sh"
    launch "$jobs"
    check "JOBS=$jobs: one failure returns 1" test "$STATUS" -eq 1
    check "JOBS=$jobs: the other suites still run" summary_is PASS FAIL PASS PASS
    check "JOBS=$jobs: the failing log is shown" grep -q broken-marker "$TREE/console.log"
done

# Exit code 255 has a special meaning for xargs: it must stay an ordinary failure.
new_tree exit_255
echo 'exit 255' > "$TREE/verification/scripts/run_a.sh"
launch 1
check "exit 255: ordinary failure, others run" summary_is PASS FAIL PASS PASS

# A suite that kills the process recording its verdict must never look like a PASS.
new_tree lost_verdict
launch 4 # First run: leaves PASS results behind in the same LOG_ROOT.
echo 'kill -9 $PPID' > "$TREE/verification/scripts/run_b.sh"
launch 4
check "lost verdict: launcher fails" test "$STATUS" -ne 0
check "lost verdict: suite reported as FAIL" \
    grep -qP '^verification/scripts/run_b\.sh\tFAIL$' "$TREE/results/summary.tsv"

# Suites a and b each wait for the other: both pass only if they overlap.
new_tree overlap
for pair in "a b" "b a"; do
    read -r self other <<< "$pair"
    cat > "$TREE/verification/scripts/run_$self.sh" <<SUITE
touch "$TREE/$self.started"
for _ in {1..50}; do
    [[ -e "$TREE/$other.started" ]] && exit 0
    sleep 0.1
done
exit 1
SUITE
done
launch 4
check "JOBS=4: suites really overlap" test "$STATUS" -eq 0

new_tree invalid
for jobs in 0 -1 abc; do
    launch "$jobs"
    check "JOBS=$jobs is rejected" test "$STATUS" -eq 2
done

echo "Launcher test errors: $errors; files: $WORK"
((errors == 0))
