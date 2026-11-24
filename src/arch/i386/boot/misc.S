/* LGOS boot loader misc asm file */
.code16
.arch i8086,nojumps

/**
* \file misc.S
* LGOS x86 boot misc asm
*/

.section .text

/** \brief die
*
* \details prints an error message and halts computer
*
* \param[in] str error message
*
* \par Modified registers
* \modregs{AX, BH, SI, BP (BIOS bug), flags, memory}
*
#void die(char* str) { }
*/
.globl die
die:    call    print
1:      hlt
        jmp     1b

/** \brief 32/16 bit division
*
* \details divide 32 bit value in DX:AX by 16 bit divisor in BX
*
* \param[in] DX dividend high word
* \param[in] AX dividend low word
* \param[in] BX divisor
*
* \retval DX result high word
* \retval AX result low word
* \retval BX remainder
*
* \par Modified registers
* \modregs{AX, BX, CX, DX, flags}
*
#int div32_16(word DX, word AX, word BX) { }
*/
.globl div32_16
div32_16:
        xchgw   %ax, %cx        /* save low word into CX */
        xorw    %ax, %ax
        xchgw   %ax, %dx        /* DX = 0, AX = high word */
        divw    %bx             /* DX = high remainder, AX = high result */
        pushw   %ax
        xchgw   %ax, %cx        /* DX = high remainder, AX = low word */
        divw    %bx             /* DX = remainder, AX = low result */
        movw    %dx, %bx        /* BX = remainder */
        popw    %dx             /* DX = high result, AX = low result */
        ret
