OUTPUT_ARCH(riscv)
ENTRY(_start)
MEMORY { IMEM (rx) : ORIGIN = 0x80000000, LENGTH = 4096
         RAM (rw) : ORIGIN = 0, LENGTH = 4096 }
PHDRS { instructions PT_LOAD FLAGS(5); data PT_LOAD FLAGS(6); }
SECTIONS {
 .text ORIGIN(IMEM) : ALIGN(4) { KEEP(*(.text.start)) *(.text .text.*) } > IMEM :instructions
 .rodata 0x100 : ALIGN(8) { *(.rodata .rodata.* .srodata .srodata.*) } > RAM :data
 .data : ALIGN(8) { *(.data .data.* .sdata .sdata.*) } > RAM :data
 .bss (NOLOAD) : ALIGN(8) { __bss_start = .; *(.bss .bss.* .sbss .sbss.*) *(COMMON) __bss_end = .; } > RAM :data
 .riscv.attributes 0 : { *(.riscv.attributes) }
 /DISCARD/ : { *(.comment .note.GNU-stack) }
 ASSERT(_start == ORIGIN(IMEM), "entry must match reset PC")
 ASSERT((SIZEOF(.text) % 4) == 0, "text must contain whole instructions")
 ASSERT(__bss_end <= 0xc00, "data overlaps reserved stack region")
}
