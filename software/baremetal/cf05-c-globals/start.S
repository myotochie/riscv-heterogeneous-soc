.option norvc
.option norelax
.section .text.start,"ax",@progbits
.global _start
.type _start,@function
_start:
    lui sp, 1
    la t0, __bss_start
    la t1, __bss_end
1:  bgeu t0, t1, 2f
    sb zero, 0(t0)
    addi t0, t0, 1
    j 1b
2:  call main
    sd a0, 0(zero)
    ld a1, 0(zero)
.global done
done: j done
.size _start, .-_start
