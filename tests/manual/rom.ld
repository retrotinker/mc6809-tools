/* rom.ld - a program in ROM from $E000 (its vectors at $FFF0), with 32K
   of RAM at $0000 for its direct-page variables, its initialized data
   (stored in the ROM after the code, and copied by reset.s) and the
   stack, at the top */
ENTRY(reset)
OUTPUT_FORMAT(srec)
MEMORY
{
    ROM (rx) : ORIGIN = 0xE000, LENGTH = 0x1F00
    VEC (r)  : ORIGIN = 0xFFF0, LENGTH = 16
    RAM (rw) : ORIGIN = 0x0000, LENGTH = 0x8000
}
SECTIONS
{
    .text : { *(LOC0 LOC1) } > ROM
    .direct (NOLOAD) : { ONEPAGE { *(LOC2) *(COMMON2) } } > RAM
    .data : { __data_start = .; *(LOC3) __data_end = .; } > RAM AT> ROM
    .bss (NOLOAD) : { *(COMMON) } > RAM
    .vectors : { KEEP(vectors.o(LOC4)) } > VEC
    __stack_top = ORIGIN(RAM) + LENGTH(RAM);
    __data_load = LOADADDR(.data);
}
