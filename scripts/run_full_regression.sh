#!/usr/bin/env bash
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/verilator_env.sh"
source "$(dirname "${BASH_SOURCE[0]}")/riscv_c_toolchain_env.sh" || exit 2
cd "$(dirname "$0")/.."
# Number of suites run at the same time. Sequential by default: each parallel
# suite compiles C++ and needs its own memory.
JOBS="${JOBS:-1}"
if [[ ! "$JOBS" =~ ^[1-9][0-9]*$ ]]; then
    echo "[ERROR] JOBS must be a positive integer; got: $JOBS" >&2
    exit 2
fi
# The timed SV bench and rootp observation benches require modern Verilator.
version="$($VERILATOR --version)"
if [[ ! "$version" =~ ^Verilator\ ([5-9][0-9]*|[1-9][0-9]+)\. ]]; then
    echo "[ERROR] Full regression requires Verilator >=5; got: $version" >&2
    exit 2
fi
LOG_ROOT="${LOG_ROOT:-$(mktemp -d "${TMPDIR:-/tmp}/rv64-regression.XXXXXX")}"
mkdir -p "$LOG_ROOT/build"
LOG_ROOT="$(cd "$LOG_ROOT" && pwd)"
export LOG_ROOT
python3 -B - <<'PY'
import hashlib,json,os,pathlib,subprocess,datetime
root=pathlib.Path.cwd()
files=sorted(p for d in ['rtl','verification','scripts','.github','software'] for p in (root/d).rglob('*')
             if p.is_file() and p.suffix in ['.sv','.cpp','.h','.sh','.py','.yml','.md','.S','.s','.ld','.c'])
records={str(p.relative_to(root)):hashlib.sha256(p.read_bytes()).hexdigest() for p in files}
digest=hashlib.sha256(json.dumps(records,sort_keys=True).encode()).hexdigest()
def output(cmd):return subprocess.check_output(cmd,text=True).strip()
manifest={'utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),'source_sha256':digest,
          'source_files':records,'git_head':os.environ.get('SOURCE_GIT_HEAD','unrecorded'),
          'verilator':output([os.environ['VERILATOR'],'--version']),
          'cxx':output(['g++','--version']).splitlines()[0],
          'make':output(['make','--version']).splitlines()[0],
          'python':output(['python3','--version']),
          'riscv_gcc':output([os.environ['RISCV_GCC'],'--version']).splitlines()[0],
          'riscv_tools':{key:output([os.environ[key],'--version']).splitlines()[0]
                         for key in ['RISCV_AS','RISCV_LD','RISCV_OBJCOPY','RISCV_OBJDUMP','RISCV_READELF']}}
(pathlib.Path(os.environ['LOG_ROOT'])/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Source SHA256:',digest)
PY
if [[ $? != 0 ]]; then exit 2; fi
# Unit tests first, then the integration suites in alphabetical order.
suites=(scripts/run_unit_tests.sh verification/scripts/run_*.sh)

# One verdict file per suite, in a directory created for this run only: suites
# never write to a shared file, and an older run in LOG_ROOT cannot be reread.
VERDICT_DIR="$(mktemp -d "$LOG_ROOT/verdicts.XXXXXX")" || exit 2
export VERDICT_DIR

# Run one suite in its own build directory and record its verdict.
# Always return 0: xargs stops launching suites when a command returns 255.
run_suite() {
    local script="$1" name build result
    name="$(basename "$script" .sh)"
    build="$LOG_ROOT/build/$name"
    mkdir -p "$build"
    if BUILD_ROOT="$build" BUILD_DIR="$build" BASE_BUILD_DIR="$build" \
        bash "$script" > "$LOG_ROOT/$name.log" 2>&1; then
        result=PASS
    else
        result=FAIL
    fi
    echo "$result" > "$VERDICT_DIR/$name"
    echo "[$result] $script"
    return 0
}
export -f run_suite

echo "Running ${#suites[@]} suites, $JOBS at a time"
printf '%s\0' "${suites[@]}" |
    xargs -0 -n 1 -P "$JOBS" bash -c 'run_suite "$1"' run_suite
launcher_status=$?

# Build the summary in the fixed suite order, whatever the completion order.
# Only an explicit PASS counts: a missing verdict is a failure.
passed=0
failed=0
printf 'suite\tresult\n' > "$LOG_ROOT/summary.tsv"
for script in "${suites[@]}"; do
    name="$(basename "$script" .sh)"
    verdict="$(cat "$VERDICT_DIR/$name" 2>/dev/null)"
    if [[ "$verdict" == PASS ]]; then
        printf '%s\tPASS\n' "$script" >> "$LOG_ROOT/summary.tsv"
        ((passed+=1))
    else
        printf '%s\tFAIL\n' "$script" >> "$LOG_ROOT/summary.tsv"
        ((failed+=1))
        echo "--- $script: ${verdict:-no verdict recorded} (see $LOG_ROOT/$name.log)"
        tail -40 "$LOG_ROOT/$name.log"
    fi
done
echo "Suites passed: $passed; suites failed: $failed; logs: $LOG_ROOT"
((failed == 0 && launcher_status == 0))
