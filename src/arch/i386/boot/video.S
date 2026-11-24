/* LGOS boot loader video asm file */
.code16
.arch i8086,nojumps

/**
* \file video.S
* LGOS x86 boot video asm
*/

#define INTVIDEO        0x10    /**< Video BIOS interrupt */

#define TTYOUT          0x0e    /**< Teletype output */
#define GETCURVIDMODE   0x0f    /**< Get current video mode */

.section .text

/** \brief Initialize text mode video.
*
* \details Gets current video page and stores it in \ref vpage
*
* \par Modified registers
* \modregs{AX, BH, memory}
*
#void initvideo() { }
*/
.globl initvideo
initvideo:
        movb    $GETCURVIDMODE, %ah
        int     $INTVIDEO
        movb    %bh, vpage
        ret

/** \brief Print text
*
* \details Prints zero terminated string with BIOS video TTY output.
*
* \param[in] str zero terminated string to print
*
* \par Modified registers
* \modregs{AX, BH, SI, BP - BIOS bug, flags, memory}
*
#void print(byte* str) { }
*/
.globl print
print:
        movb    $TTYOUT, %ah
        movb    vpage, %bh

1:      lodsb
        test    %al, %al
        jz      2f
        int     $INTVIDEO
        jmp     1b
2:      ret

.section .bss
vpage:  .byte 0         /**< Current video page. */
