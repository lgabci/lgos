/* LGOS loader init asm file */
.code16
.arch i8086,nojumps

.globl start
start:
        nop

///////////////////////////////////////
1:      hlt
        jmp     1b
///////////////////////////////////////
