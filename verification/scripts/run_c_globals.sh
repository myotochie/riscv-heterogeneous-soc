#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/verilator_env.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/riscv_c_toolchain_env.sh"
cd "$(dirname "$0")/../.."
BUILD_ROOT="${BUILD_ROOT:-$(mktemp -d "${TMPDIR:-/tmp}/rv64-c-globals.XXXXXX")}"; mkdir -p "$BUILD_ROOT"; BUILD_ROOT="$(cd "$BUILD_ROOT" && pwd)"
"$RISCV_GCC" -B "$RISCV_GCC_TOOL_PREFIX" -march=rv64i -mabi=lp64 -mcmodel=medany -mno-relax -msmall-data-limit=0 -O0 -ffreestanding -fno-builtin -fno-pic -fno-stack-protector -fno-asynchronous-unwind-tables -fno-unwind-tables -c software/baremetal/cf05-c-globals/main.c -o "$BUILD_ROOT/main.o"
"$RISCV_AS" -march=rv64i -mabi=lp64 -mno-relax -o "$BUILD_ROOT/start.o" software/baremetal/cf05-c-globals/start.S
"$RISCV_LD" --no-relax -T software/baremetal/cf05-c-globals/link.ld -o "$BUILD_ROOT/program.elf" "$BUILD_ROOT/start.o" "$BUILD_ROOT/main.o"
GLOBALS_ELF="$BUILD_ROOT/program.elf" python3 -B verification/unit/c_globals/tb_split_image.py
python3 -B scripts/elf_to_split_hex.py "$BUILD_ROOT/program.elf" "$BUILD_ROOT/program.hex" "$BUILD_ROOT/data.hex"
"$RISCV_OBJDUMP" -d -M no-aliases "$BUILD_ROOT/program.elf" > "$BUILD_ROOT/disassembly.txt"
RTL=(rtl/core/core_pkg.sv)
while IFS= read -r file; do [[ "$file" == rtl/core/core_pkg.sv ]] || RTL+=("$file"); done < <(find rtl/core -name '*.sv' -type f | sort)
"$VERILATOR" --cc --exe --build --sv --top-module rv64_pipeline "-GIMEM_FILE=\"$BUILD_ROOT/program.hex\"" "-GMEM_INIT_FILE=\"$BUILD_ROOT/data.hex\"" --Mdir "$BUILD_ROOT/pipeline" "${RTL[@]}" "$PWD/verification/integration/tb_c_globals.cpp" > "$BUILD_ROOT/pipeline-build.log" 2>&1
cp "$BUILD_ROOT/program.hex" "$BUILD_ROOT/original.hex"
cp "$BUILD_ROOT/data.hex" "$BUILD_ROOT/original-data.hex"
"$BUILD_ROOT/pipeline/Vrv64_pipeline" 42
# Negative control: disable the startup BSS store while retaining the poisoned RAM.
python3 - "$BUILD_ROOT/program.hex" <<'PYCODE'
import pathlib,sys
p=pathlib.Path(sys.argv[1]);words=p.read_text().splitlines()
assert words[6]=='00028023', 'unexpected BSS-clear instruction'
words[6]='00000013';p.write_text('\n'.join(words)+'\n')
PYCODE
"$BUILD_ROOT/pipeline/Vrv64_pipeline" 1
cp "$BUILD_ROOT/original.hex" "$BUILD_ROOT/program.hex"
# Negative control: corrupt the first initialized .data byte.
python3 - "$BUILD_ROOT/program.elf" "$BUILD_ROOT/data.hex" <<'PYCODE'
import pathlib,struct,sys
b=pathlib.Path(sys.argv[1]).read_bytes();shoff=struct.unpack_from('<Q',b,40)[0];n=struct.unpack_from('<H',b,60)[0];si=struct.unpack_from('<H',b,62)[0]
sections=[struct.unpack_from('<IIQQQQIIQQ',b,shoff+i*64) for i in range(n)]
s=sections[si];names=b[s[4]:s[4]+s[5]]
data=[x for x in sections if names[x[0]:names.index(b'\0',x[0])]==b'.data'];assert len(data)==1 and data[0][5]>0
p=pathlib.Path(sys.argv[2]);image=p.read_text().splitlines();image[data[0][3]]='00';p.write_text('\n'.join(image)+'\n')
PYCODE
"$BUILD_ROOT/pipeline/Vrv64_pipeline" 1
cp "$BUILD_ROOT/original-data.hex" "$BUILD_ROOT/data.hex"
echo "PASS C globals suite; evidence: $BUILD_ROOT"
