#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/verilator_env.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/riscv_c_toolchain_env.sh"
cd "$(dirname "$0")/../.."
BUILD_ROOT="${BUILD_ROOT:-$(mktemp -d "${TMPDIR:-/tmp}/rv64-trace.XXXXXX")}"; mkdir -p "$BUILD_ROOT"; BUILD_ROOT="$(cd "$BUILD_ROOT" && pwd)"
BUILD_ROOT="$BUILD_ROOT/firmware" bash verification/scripts/run_c_globals.sh
DONE="$("$RISCV_OBJDUMP" -t "$BUILD_ROOT/firmware/program.elf" | awk '$NF=="done" {print "0x"$1}')"
[[ -n "$DONE" ]]
RTL=(rtl/core/core_pkg.sv)
while IFS= read -r file; do [[ "$file" == rtl/core/core_pkg.sv ]] || RTL+=("$file"); done < <(find rtl/core -name '*.sv' -type f | sort)
"$VERILATOR" --cc --exe --build --sv --public-flat-rw --top-module rv64_pipeline "-GIMEM_FILE=\"$BUILD_ROOT/firmware/program.hex\"" "-GMEM_INIT_FILE=\"$BUILD_ROOT/firmware/data.hex\"" --Mdir "$BUILD_ROOT/trace" "${RTL[@]}" "$PWD/verification/integration/tb_retirement_trace.cpp" > "$BUILD_ROOT/trace-build.log" 2>&1
"$BUILD_ROOT/trace/Vrv64_pipeline" "$DONE" "$BUILD_ROOT/retirement.txt"
python3 -B verification/reference/compare_retirement.py "$BUILD_ROOT/firmware/program.hex" "$BUILD_ROOT/firmware/data.hex" "$BUILD_ROOT/retirement.txt" "$DONE"
TRACE_BUILD_ROOT="$BUILD_ROOT" TRACE_DONE="$DONE" python3 -B verification/unit/retirement_trace/test_compare.py
# Compare a second program assembled independently of the C compiler.
python3 -B verification/unit/word_memory/make_programs.py "$BUILD_ROOT/assembly"
ASM_DONE="$("$RISCV_OBJDUMP" -t "$BUILD_ROOT/assembly/data.elf" | awk '$NF=="done" {print "0x"$1}')"
[[ -n "$ASM_DONE" ]]
cp "$BUILD_ROOT/assembly/data.hex" "$BUILD_ROOT/firmware/program.hex"
python3 - "$BUILD_ROOT/firmware/data.hex" <<'PY'
import pathlib,sys
pathlib.Path(sys.argv[1]).write_text('00\n'*4096)
PY
"$BUILD_ROOT/trace/Vrv64_pipeline" "$ASM_DONE" "$BUILD_ROOT/assembly/retirement.txt"
python3 -B verification/reference/compare_retirement.py "$BUILD_ROOT/firmware/program.hex" "$BUILD_ROOT/firmware/data.hex" "$BUILD_ROOT/assembly/retirement.txt" "$ASM_DONE"
