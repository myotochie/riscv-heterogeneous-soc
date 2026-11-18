.option norvc
.option norelax
.section .text.start,"ax",@progbits
.global _start
.type _start,@function
_start:
    lui sp, 1                 /* RAM top 0x1000, 16-byte aligned */
    call main
    sd a0, 0(zero)           /* C result is the test signature */
    ld a1, 0(zero)
.global done
done:
    j done
.size _start, .-_start
