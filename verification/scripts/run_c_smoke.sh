#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/verilator_env.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/riscv_c_toolchain_env.sh"
cd "$(dirname "$0")/../.."
BUILD_ROOT="${BUILD_ROOT:-$(mktemp -d "${TMPDIR:-/tmp}/rv64-c-smoke.XXXXXX")}"; mkdir -p "$BUILD_ROOT"; BUILD_ROOT="$(cd "$BUILD_ROOT" && pwd)"
"$RISCV_GCC" -B "$RISCV_GCC_TOOL_PREFIX" -march=rv64i -mabi=lp64 -mcmodel=medany -mno-relax -msmall-data-limit=0 -O0 -ffreestanding -fno-builtin -fno-pic -fno-stack-protector -fno-asynchronous-unwind-tables -fno-unwind-tables -c software/baremetal/cf05-c-smoke/main.c -o "$BUILD_ROOT/main.o"
"$RISCV_AS" -march=rv64i -mabi=lp64 -mno-relax -o "$BUILD_ROOT/start.o" software/baremetal/cf05-c-smoke/start.S
"$RISCV_LD" --no-relax -T software/baremetal/cf05-c-smoke/link.ld -o "$BUILD_ROOT/program.elf" "$BUILD_ROOT/start.o" "$BUILD_ROOT/main.o"
python3 -B scripts/elf_to_hex.py "$BUILD_ROOT/program.elf" "$BUILD_ROOT/program.hex"
"$RISCV_OBJDUMP" -d -M no-aliases "$BUILD_ROOT/program.elf" > "$BUILD_ROOT/disassembly.txt"
RTL=(rtl/core/core_pkg.sv)
while IFS= read -r file; do [[ "$file" == rtl/core/core_pkg.sv ]] || RTL+=("$file"); done < <(find rtl/core -name '*.sv' -type f | sort)
"$VERILATOR" --cc --exe --build --sv --top-module rv64_pipeline "-GIMEM_FILE=\"$BUILD_ROOT/program.hex\"" --Mdir "$BUILD_ROOT/pipeline" "${RTL[@]}" "$PWD/verification/integration/tb_c_smoke.cpp" > "$BUILD_ROOT/pipeline-build.log" 2>&1
"$BUILD_ROOT/pipeline/Vrv64_pipeline"
echo "PASS C smoke suite; evidence: $BUILD_ROOT"
