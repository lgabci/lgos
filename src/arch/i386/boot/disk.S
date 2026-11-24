/* LGOS boot loader disk asm file */
.code16
.arch i8086,nojumps

/**
* \file disk.S
* LGOS x86 boot disk asm
*/

#define INTDISK         0x13    /**< Disk BIOS interupt */

#define RESET           0x00    /**< Reset disk system */
#define GETSTAT         0x01    /**< Get status of last operation */
#define READSEC         0x02    /**< Read sector(s) into memory */
#define GETPRM          0x08    /**< Get drive parameters */

#define RETRIES         5       /* this many times retry on error */

.section .text

/** \brief initialize disk system
*
* \details query CHS geometry by <tt>INT 13, 8</tt> \n
* sets words \ref ncyls, \ref nheads, \ref nsecs
*
* \param[in] DL BIOS disk ID
*
* \par Modified registers
* \modregs{AX, BL, \a BH, CL, DX, \a SI, DI, flags, memory}
*
* \todo fixed chs values on floppy
#void initdisk(byte DL) { }
*/
.globl initdisk
initdisk:
        movb    %dl, drive
        testb   $0x80, %dl      /* HDD? */
        jz      1f              /* no, using fixed CHS values */
        movb    $GETPRM, %ah
        pushw   %ds             /* BIOS bug */
        pushw   %es
        int     $INTDISK
        sti                     /* BIOS bug */
        popw    %es
        popw    %ds             /* BIOS bug */
        jc      diskerr

        movb    drive, %dl      /* BIOS bug */
        movb    $GETSTAT, %ah
        int     $INTDISK
        jc      diskerr

        movb    %cl, %al
        andw    $0x3f, %ax
        movw    %ax, nsecs

        movw    %cx, %ax
        movb    $6, %cl
        shrb    %cl, %al
        xchgb   %ah, %al
        incw    %ax
        movw    %ax, ncyls

        xorw    %ax, %ax
        movb    %dh, %al
        incw    %ax
        movw    %ax, nheads

1:      ret

/** \brief disk error
*
* \details prints an error message and halts computer with \ref die
*
* \par Modified registers
* \modregs{\a AX, \a BH, \a SI, \a flags, \a memory}
*
#void diskerr() { }
*/
diskerr:
        movw    $dskerr, %si
        jmp     die

/** \brief geom error
*
* \details prints an error message and halts computer with \ref die
*
* \par Modified registers
* \modregs{\a AX, \a BH, \a SI, \a flags, \a memory}
*
#void geomerr() { }
*/
geomerr:
        movw    $geoerr, %si
        jmp     die

/** \brief read sectors
*
* \details reads the given \a lba sector from disk to \a addr memory address
*
* \param[in] AX LBA low 16 bits
* \param[in] DX LBA hight 16 bits
* \param[in] BX segment address of memory to read
*
* \par Modified registers
* \modregs{AX, BX, CX, DX, SI, DI, flags, memory}
todo modified registers
*
#void readsec(lba_h DX, lba_l AX, seg BX) { }
*/
.globl readsec
readsec:
        movw    %bx, %di        /* save segment address */

        movw    nsecs, %bx
        call    div32_16
        incw    %bx
        pushw   %bx             /* save sector number */

        movw    nheads, %bx
        call    div32_16
        cmpw    %dx, %dx        /* hi word = 0 ? */
        jnz     geomerr
        cmpw    ncyls, %ax      /* cyl number */
        jae     geomerr

        movb    %bl, %dh        /* head number */
        movb    drive, %dl      /* BIOS disk ID */

        popw    %bx             /* sector number */
        xchgb   %ah, %al
        movb    $6, %cl
        shlb    %cl, %al
        orb     %bl, %al
        xchgw   %ax, %cx

        movw    $READSEC << 8 | 1, %ax
        xorw    %bx, %bx

        movw    $RETRIES + 1, %si  /* error counter */
1:      pushw   %ax
        pushw   %es
        movw    %di, %es
        stc                     /* BIOS bug */
        int     $INTDISK
        sti                     /* BIOS bug */
        popw    %es
        popw    %ax

        jnc     2f


        testb   $0x80, %dl      /* retry only on FDD */
        jnz     diskerr

        decw    %si             /* error counter */
        jz      diskerr

        pushw   %ax
        movb    $RESET, %ah     /* disk reset */
        int     $INTDISK
        popw    %ax
        jc      diskerr

        jmp     1b

2:      ret

.section .data
dskerr: .asciz "Disk error.\r\n"        /**< Disk error message text */
geoerr: .asciz "Geom error.\r\n"        /**< Disk geom error message text */

ncyls:  .word 0         /**< number of cylinders */
nheads: .word 0         /**< number of heads */
nsecs:  .word 0         /**< number of sectors */

.section .bss
drive:  .byte 0         /**< BIOS disk ID \n
        value | drive
        ----- | -----
        0x00 | floppy A:
        0x01 | floppy B:
        ... | ...
        0x80 | hard disk C:
        0x81 | hard disk D:
        ... | ... */
