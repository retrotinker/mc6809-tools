---
title: "mc6809-tools User's Manual"
subtitle: "Assembler, linker, librarian and utilities for the Motorola 6809"
date: "December 2026"
documentclass: report
geometry: margin=1in
fontsize: 11pt
toc: true
toc-depth: 2
numbersections: true
colorlinks: true
header-includes: |
  \usepackage{fancyvrb}
  \fvset{fontsize=\small}
  \usepackage{longtable}
---

# Introduction

mc6809-tools is a set of Unix-style development tools for the Motorola
6809, and for the machines built around it: the Tandy Color Computer and
the Dragon, OS-9 and FLEX systems, the Vectrex, and boards of one's own.
They run on Linux and other Unix-like systems.

| Tool | Purpose |
|:-----|:--------|
| `as09` | Assembles a source file into a relocatable object module, or an absolute binary image |
| `ld09` | Links object modules and libraries into a program, laid out by default or by a linker script |
| `ar09` | Builds and maintains libraries of object modules |
| `objdump09` | Shows what is in object files, libraries and programs, and disassembles them; also installed as `nm09` and `size09` |
| `objcopy09` | Writes a program as a machine loads it: a raw binary, S-records, Intel hex, a Disk BASIC (`LOADM`) file, a DragonDOS binary, a cassette image (`.cas` or `.wav`), an OS-9 module or a FLEX command |
| `sim6809` | Runs 6809 programs with no display, for automated tests, with OS-9 and FLEX environments (see [Running programs](#running-programs)) |

They are the tools that the [bcc09](https://github.com/retrotinker/bcc09)
C compiler runs, and that the
[plm09](https://github.com/retrotinker/plm09) PL/M compiler assembles and
links with, and they work as well on their own for programs written in
assembly language. This manual is about using them directly.

## Why a linker?

Many 6809 assemblers are *absolute* assemblers: a program is one source
file (perhaps with included files), assembled at a fixed address
straight into a loadable file. That works for small programs, but every
change reassembles everything, and code can only be shared by copying
it.

These tools work the way C compilers' tools do. Each source file is
assembled separately into an *object module*, which names the symbols
it defines for others (*exports*) and the ones it uses from others
(*imports*), and doesn't yet know its address. The linker combines the
modules, decides where everything goes, and fills in the addresses.
Routines used by several programs go into *libraries*, from which the
linker takes only what a program needs. A *linker script* can say where
each part goes: code in ROM, data in RAM, variables in one page for the
6809's direct addressing.

`as09` can still assemble a single file straight to a binary image (see
[Absolute programs](#absolute-programs)).

## Heritage

The tools come from Bruce Evans' C compiler, as the dev86 project
maintains it (the assembler `as86`, the linker `ld86`, the librarian),
by way of bcc09, whose 6809 configuration of that compiler kept them
until bcc09 2.0.0 made them a project of their own. The assembler's
syntax resembles that of the Introl-C 6809 assembler, and the object
modules are in Introl's linkable format. The linker scripts are those of
`ld01`, the linker of [mc6801-tools](https://github.com/retrotinker/mc6801-tools),
mc6809-tools' counterpart for the MC6801, which is a subset of GNU ld's.

# Building and Installing

## Requirements

A C compiler and `make`. The tests also need `python3` and `groff`, and
this manual is made with `pandoc` and LaTeX.

## Building

```
make
make check
make install
```

`make` builds the programs in place: `as/as09`, `ar/ar09`, `ld/ld09`,
`ld/objdump09`, `ld/objcopy09`, and `sim6809/build/sim6809` with
`srec2flex`. `make check` runs the regression tests, which compare
everything the tools write (objects, listings, programs, maps, converted
files, messages) with reference copies, run this manual's examples on the
simulator, and check the manual pages; then the simulator's own tests,
whose programs are built with these tools.

`make install` puts the programs in *PREFIX*`/bin` (`objdump09` also as
`nm09` and `size09`) and the manual pages in *PREFIX*`/share/man`.
*PREFIX* is `/usr/local`; give another with `make PREFIX=/opt/m09
install`. `DESTDIR` installs into a staging directory, for making
packages.

On Fedora, `make rpm` builds the packages: `mc6809-tools`, `sim6809`, and
`mc6809-tools-doc` with this manual and the simulator's. RPMs for each release are attached
to its GitHub release.

## Building the manual

`make docs` makes `doc/mc6809-tools-manual.pdf` from `doc/manual.md`,
with the manual pages as its appendix.

# Getting Started

This program prints a line on a Color Computer or a Dragon, through
Color BASIC's character output routine, whose address is at `$A002`:

```
* hello.s - print a line on a Color Computer or Dragon, through Color
* BASIC's character output routine, and return to BASIC
CHROUT	EQU	$A002		; holds the address of BASIC's output routine
	.TEXT
	ENTRY	start
start	LEAX	msg,PCR		; X walks the message
loop	LDA	,X+
	BEQ	done		; a 0 ends it
	JSR	[CHROUT]
	BRA	loop
done	RTS			; back to BASIC
	.DATA
msg	FCC	"HELLO FROM AS09"
	FCB	13,0
```

Assemble it, link it at `$3000`, and make a cassette image of it:

```
as09 -o hello.o hello.s
ld09 -T3000 -o hello hello.o
objcopy09 -O cas -n HELLO hello hello.cas
```

Load the cassette image (in XRoar, say, with `-load-tape hello.cas`)
and type `CLOADM:EXEC`. For a disk, `objcopy09 -O decb hello HELLO.BIN`
makes a file for `LOADM`.

Three things to see here. The code says `.TEXT` and the message
`.DATA`: the linker puts the data after the code. `LEAX msg,PCR` finds
the message relative to the code, so the program would run anywhere.
And `ENTRY start` marks where the program starts, which `objcopy09`
writes in the cassette file for `EXEC`.

# The Assembler

## Invoking as09

```
as09 [-guwk] [-o object] [-b binary] [-l [listing]] [-m [listing]]
     [-s symbols] [-n name] [-t seg] [source]
```

The usual command is `as09 -o file.o file.s`, adding `-l file.lst` for a
listing. The options are:

| Option | Effect |
|:-------|:-------|
| `-o` *object* | Write an object module, for the linker |
| `-b` *binary* | Write an absolute binary image instead (see [Absolute programs](#absolute-programs)) |
| `-l` [*listing*] | Write a listing (to the standard output if no file is named) |
| `-m` [*listing*] | A listing with the lines macros expand to |
| `-s` *symbols* | Write the symbol table to a file |
| `-n` *name* | The module's name in the object file, in place of the source file's |
| `-g` | Put only the exported and imported symbols in the object file |
| `-u` | Take an undefined symbol as imported, rather than as an error |
| `-w` | Don't print warnings |
| `-k` | Keep the output files even when there are errors |
| `-t` *seg* | `.TEXT` selects segment *seg*+3 rather than 0 |
| `-v` | Print the version and exit |

## Source lines

A line has up to four fields: a label, an operation, its operands, and
a comment.

```
loop	LDA	,X+		; the next character
```

- A **label** starts in the first column. It may end with a colon. A
  name that isn't an operation is taken as a label only in the first
  column or with a colon: an indented name, or a name followed by
  something that isn't an operation, is an error, "opcode expected"
  (another assembler's directive, such as `ZMB`, is reported this way
  rather than taken for a label).
- The **operation** and its **operands** are separated by blanks or
  tabs.
- A **comment** after the operands starts with `;`. Without it, the
  text is an error, "junk after operands". A line that starts with `;`,
  or with `*` in the first column, is all comment.

Upper and lower case are the same in operations and register names, but
not in symbols.

## Symbols and constants

A symbol is letters, digits, `_` and `.`, and `$` after the first
character, as in OS-9's names (`I$WritLn`). A label's value is the
address of its line; `EQU` gives a symbol any value, and `SET` a value
that can be set again.

Numbers are decimal, hexadecimal with `$` or `0x`, binary with `%`, or
octal with a leading `0`. A character's code is `'c`, with no closing
quote: `LDA #'H`.

## Expressions

Expressions have `+`, `-`, `*`, `/`, `&`, `|`, `<<`, `>>`, unary `-`
and `~`, and parentheses. `*` alone is the current location:

```
msg	FCC	"Hello from OS-9"
	FCB	13
msglen	EQU	*-msg
```

An expression can mix numbers with addresses in this module, and with
one imported symbol plus or minus a number; the linker works out what
the assembler can't.

## Addressing modes

| Form | Mode |
|:-----|:-----|
| `#value` | Immediate |
| `address` | Direct or extended, as the assembler chooses (below) |
| `<address` | Direct: a one-byte address in the direct page |
| `>address` | Extended: a two-byte address |
| `,X` `5,Y` `A,U` `D,S` | Indexed, with no offset, a constant one or an accumulator's |
| `,X+` `,X++` `,-X` `,--X` | Indexed with increment or decrement |
| `label,PCR` | Relative to the program counter: the code can run at any address |
| `[...]` | Indirect, for any of the indexed forms, or `[address]` |

For an operand with no `<` or `>`, `as09` uses direct addressing when the
address is known when it assembles the line and is in the page that DP
holds, as `SETDP` tells it (page 0 until the first `SETDP`), and
extended addressing otherwise. An address that isn't known yet (one
imported, or one in a module's own segments, which the linker places)
is extended unless `<` forces it to direct; for variables in the direct
page, see [The direct page](#the-direct-page).

## Branches

The short branches (`BRA`, `BEQ`, `BSR` and the rest) reach 128 bytes
back and 127 forward. `as09` doesn't lengthen one that doesn't reach:
it is an error, "address out of bounds". Use the long forms (`LBRA`,
`LBEQ`, `LBSR`...) where the target is farther.

## Location counters and segments

Each module has 16 *segments* (location counters), numbered 0 to 15,
each assembled in its own address space starting at 0. `LOC` *n*
switches to segment *n*; `.TEXT` is segment 0, and `.DATA` and `.BSS`
are segment 3 (the BSS after the data). The linker puts the segments
together: in the default layout, 0 and 1 are the code, and 2 to 15 the
data; a linker script can put any segment anywhere.

Space reserved with `RMB` takes no room in the object file. In the
default layout, though, the BSS is part of segment 3's data, so a
program holds it as zeros: only common blocks (`COMM`), after the last
initialized data, are left out of the program file.

## Directives

| Directive | Effect |
|:----------|:-------|
| `.TEXT`, `.DATA`, `.BSS`, `LOC` *n* | Assemble into the code, the data, the BSS, or segment *n* |
| `FCB`, `.BYTE`, `DB` *value*,... | Bytes |
| `FDB`, `.WORD`, `DW` *value*,... | 16-bit words, high byte first |
| `FCC`, `.ASCII` `"text"` | The characters of a string, in `"` or `'` |
| `.ASCIZ` `"text"` | A string, then a 0 byte |
| `RMB`, `.BLKB`, `.SPACE` *n* | Reserve *n* bytes; `.BLKW` *n* reserves words |
| *symbol* `EQU` *value* | Define a symbol |
| *symbol* `SET` *value* | Define a symbol that can be set again |
| `EXPORT`, `PUBLIC`, `GLOBAL` *symbol*,... | Make this module's symbols visible to others |
| `IMPORT`, `EXTERN` *symbol*,... | Use symbols that other modules define |
| `ENTRY` *symbol* | An entry point: see [Exporting and importing](#exporting-and-importing) |
| *symbol* `COMM` *size* | A common block, in the BSS, shared by every module that names it |
| `ORG` *address* | The address to assemble at, for `-b` |
| `SETDP` *page* | Tell the assembler what DP holds, from this line on |
| `IF`, `ELSE`, `ELSEIF`, `ENDIF` | Conditional assembly; `IFC` and `ELSEIFC` compare strings |
| `MACRO` *name* ... `MEND` | Define a macro |
| `INCLUDE`, `GET` *file* | Assemble another file here |
| `.ALIGN` *n*, `.EVEN` | Align the location |
| `FAIL`, `.WARN` | An error, or a warning |
| `END` | The end of the source |

## Macros

A macro is defined with `MACRO` and its name as the operand, and ends
at `MEND`. In its lines, `?1`, `?2` and so on are its arguments:

```
	MACRO	putc
	LDA	#?1
	JSR	[$A002]
	MEND

	putc	'H
	putc	13
```

`-m` lists the lines each use expands to.

## Listings and symbol files

`-l` writes a listing: each line's number, address and bytes, then the
source line. A `>` after the bytes marks one the linker will complete.
The symbol table follows, with each symbol's segment, value and kind
(`A` absolute, `R` relocatable, then `E` exported, `I` imported, `N` an
entry):

```
00006 0000   308D 0000> start	LEAX	msg,PCR		; X walks the message
00007 0004   A6     80  loop	LDA	,X+
00008 0006   27     06  	BEQ	done		; a 0 ends it
...
Symbols:
CHROUT                      0 A002 A   done                        0 000E R   
loop                        0 0004 R   msg                         3 0000 R   
start                       0 0000 R N 
```

## Absolute programs {#absolute-programs}

With `-b` *file*, `as09` writes the assembled bytes as a binary image,
with no object module and no linking: the bytes go at the addresses
`ORG` gives them. Without `-s`, the image starts at address 0, filled
with zeros up to the first byte; with `-s` *symbols*, it starts at the
first byte, and the symbol file begins with the image's start and end.
Use it for small programs and for tables generated to be included
elsewhere; for anything of several files, use modules and the linker.

## OS-9 system calls

`OS9` *code* is an OS-9 system call, as OS-9's own assembler has it:
`SWI2` followed by the call's code. With the codes defined by `EQU`,
`OS9 I$WritLn` reads as OS-9's documentation does (see
[OS-9](#os-9)).

## Error messages

An error prints the line, with a mark under the place and the message,
and the assembler exits with status 1 (deleting its output files unless
`-k`). Warnings print the same way, and don't change the status.

# Modules and Linking

## Exporting and importing {#exporting-and-importing}

A module makes a symbol available to others with `EXPORT`, and uses one
from another with `IMPORT`. This main program uses `print` from another
module:

```
* main.s - the main program: print two lines with print, from libio.a
	.TEXT
	ENTRY	start
	IMPORT	print
start	LEAX	line1,PCR
	JSR	print
	LEAX	line2,PCR
	JSR	print
	RTS
	.DATA
line1	FCC	"MODULES"
	FCB	13,0
line2	FCC	"AND A LIBRARY"
	FCB	13,0
```

```
* print.s - print the string at X, up to a 0, through Color BASIC's
* character output routine
CHROUT	EQU	$A002
	.TEXT
	EXPORT	print
print	PSHS	A,X		; keep the caller's A and X
next	LDA	,X+
	BEQ	done
	JSR	[CHROUT]
	BRA	next
done	PULS	A,X,PC		; and return
```

`ENTRY` marks an entry point. The linker loads only the modules that the
entry points need, directly or through other modules, and the first
entry point it reads is where the program starts. A module that nothing
needs is left out, even an object file named on the command line.

With `-u`, the assembler takes any undefined symbol as imported, as if
`IMPORT` named it; bcc09 assembles its compiler's output that way.

## Invoking ld09

```
ld09 [options] file...
```

The files are object modules and libraries, in order: a library is
searched only for what is undefined when it is read, so it comes after
the files that use it. The main options:

| Option | Effect |
|:-------|:-------|
| `-o` *file* | The program (`a.out` by default) |
| `-T`*address* | The code's address, in hexadecimal (`-T3000`) |
| `-D`*address* | The data's address, rather than straight after the code |
| `-H`*size* | Room after the BSS, for a heap (or OS-9's stack) |
| `-i` | Separate code and data: the data at 0 (OS-9's way) |
| `-l`*name*, `-L`*dir* | Link library `libname.a`, searching *dir* too |
| `-C`*name* | Link the start-up file `crtname.o` first, from the library directories |
| `-S` *script* | Lay the program out by a linker script |
| `-m`, `-M` | List the modules linked; list the layout and symbols |
| `-s`, `-d` | Leave out the symbols; leave out the header (code and data alone) |

`ld09(1)` has them all.

## The default layout

Without a script, the code (segments 0 and 1) starts at the `-T`
address, and the data follows it: segment 2, kept within one 256-byte
page for the direct page, then segments 3 to 15. Each segment's common
blocks follow it. `ld09 -P` prints this layout as a linker script, for
the options given, as a start for one's own (see
[Linker Scripts](#linker-scripts)).

## The program file

`ld09` writes a program in dev86's a.out format: a header, the code, the
data, and the symbols. `objcopy09` turns it into what a machine loads
(see [Converting Programs](#converting-programs)).

## Linker symbols

`ld09` defines symbols that programs, start-up code and `objcopy09` use:
`__btext` and `__etext`, the code's start and end; `__bdata` and
`__edata`, the data's; `__end`, the end of everything (the BSS
included); and, when a module imports them, `__seg`*n*`DL` and
`__seg`*n*`DH`, the start and end of where segment *n* went.

## Link maps

`-m` lists the modules, with `+` before those linked and `-` before
those left out. For the program above, linked with the library of the
next chapter:

```
main            +main.o
print           +libio.a(print.o)
newline         -libio.a(newline.o)
```

`-M` lists the layout: each output section, its address and size, and
the input sections in it, then every symbol.

## The direct page {#the-direct-page}

The 6809's direct addressing reaches the 256 bytes of the page that DP
holds with a one-byte address: a byte and a cycle saved on each access.
For a module's own variables, whose addresses the linker decides, put
them in segment 2 and reach them with `<`:

```
	LOC	2
count	RMB	1
	.TEXT
	DEC	<count
```

The default layout keeps segment 2 within one page (moving it to the
start of the next page if it would cross one), so a program sets DP to
that page once, at start-up, and every `<` reference is right. A
linker script does the same with `ONEPAGE` (see
[A program in ROM](#a-program-in-rom)).

# Libraries

A library is an archive of object modules, which `ar09` makes:

```
as09 -o print.o print.s
as09 -o newline.o newline.s
ar09 rc libio.a print.o newline.o
```

```
* newline.s - start a new line on the screen
CHROUT	EQU	$A002
	.TEXT
	EXPORT	newline
newline	PSHS	A
	LDA	#13
	JSR	[CHROUT]
	PULS	A,PC
```

Link with the library after the modules that use it:

```
ld09 -T3000 -m -o prog main.o -L. -lio
```

`ld09` takes from it only the modules the program needs: here `print`,
not `newline`.

| Command | Effect |
|:--------|:-------|
| `ar09 rc` *lib* *files* | Add or replace modules (`c`: create without a message) |
| `ar09 t` *lib* | List the modules (`tv` with sizes and dates) |
| `ar09 x` *lib* [*files*] | Extract modules |
| `ar09 d` *lib* *files* | Delete modules |
| `ar09 q` *lib* *files* | Append, without looking for existing ones |
| `ar09 m` *lib* *files* | Move modules to the end (`ma`/`mb` *pos*: after or before *pos*) |

A library has no symbol table: `ld09` reads every member, so `ar09 s`
(and `ranlib`) aren't needed, and the order of the members doesn't
matter, even when one member needs another.

# Inspecting Files {#inspecting-files}

`nm09` lists a program's or a module's symbols, with a letter for each
kind (`T` code, `D` data, `a` absolute; lower case for a symbol that
isn't exported):

```
0000a002 a CHROUT
0000300e t done
00003004 t loop
00003010 d msg
00003000 T start
00003000 T __btext
00003010 T __etext
00003010 D __bdata
00003024 D __edata
00003024 D __end
```

`size09` gives the sizes of the code, the data and the BSS:

```
text	data	bss	dec	hex	filename
16	20	0	36	24	hello
```

`objdump09` shows everything: an object module's segments, symbols and
relocations, and its bytes; a program's header and symbols. With a
library, it shows each member.

`objdump09 -d` also disassembles the code: a program's text segment,
from its `__btext`, or an object module's location counters 0 and 1.
Each line is an address, the bytes, a label and the instruction, as
as09 would take it back. `objdump09 -d hello` ends with:

```
DISASSEMBLY
3000  30 8d 00 0c     start    leax   msg,pcr
3004  a6 80           loop     lda    ,x+
3006  27 06                    beq    done
3008  ad 9f a0 02              jsr    [CHROUT]
300c  20 f6                    bra    loop
300e  39              done     rts
300f  00                       fcb    $00
```

In a program, an address, a branch's target or a `,PCR` operand is
shown by name where a symbol has that value (the last byte is ld09's
padding). In an object module, an operand that ld09 fills in is shown
as what it refers to: an import, or the module's nearest label before
the address (`msg`, `ext+$3`, `<dpvar`, `lbsr sub`). Bytes that aren't
an instruction, or that would run into a label, are shown with `fcb`; a
relocated word that isn't an operand with `fdb`; a skipped area with
`rmb`. The decoding is sim6809's (its `-t` trace's), which the tests
check against as09 for every instruction in every addressing mode.

# Converting Programs {#converting-programs}

```
objcopy09 -O format [-n name] [-T address] [-D address] [-p] program output
```

| Format | For |
|:-------|:----|
| `binary` | The bytes alone, from the code's address |
| `srec`, `ihex` | Motorola S-records, Intel hex: EPROM programmers, monitors, simulators |
| `decb` | Disk Extended Color BASIC's `LOADM` |
| `cas`, `wav` | Color BASIC's `CLOADM`, as a cassette image or its sound |
| `ddos` | DragonDOS |
| `os9` | An OS-9 program module |
| `flex` | A FLEX command (`.CMD`) |

`-n` gives the name (a cassette file's, an OS-9 module's, or the
S-records' header); by default, the output file's name in upper case.
The load addresses come from the symbols `ld09` writes in the program,
`__btext` and `__bdata`: `-T` and `-D` change them.

A program's data needn't follow its code: `ld09 -D`, or a linker script,
can put it elsewhere, above the code or below it. `srec`, `ihex`, `decb`
and `flex` write the two parts where they go. `binary`, `cas`, `wav` and
`ddos` hold one block, so they need `-p`, which writes one image from
the lower address to the end of the higher, zeros between.

For OS-9 modules, `-d` gives the stack and data area's size beyond the
program's own data (1K by default), `-v`, `-r` and `-e` the revision, the
reentrant attribute and the edition: see [OS-9](#os-9).

# Linker Scripts {#linker-scripts}

A linker script says where each part of a program goes. It is a subset
of GNU ld's: memory regions, output sections made of input sections,
load addresses apart from run addresses, symbols, fill, assertions, and
S-record or Intel hex output. `ld09(1)` describes the language; this
chapter shows it at work.

## Input and output sections

Each module brings two *input sections* for each segment *n*: `LOC`*n*,
its code or data, and `COMMON`*n*, its common blocks. A script's
`SECTIONS` makes *output sections* of them, in order:

```
SECTIONS
{
    .text 0x3000 : { *(LOC0 LOC1) }
    .data : { *(LOC2 LOC3) *(COMMON) }
}
```

`*` matches every module (a pattern can name files, and library members
as `library:member`). Each input section goes to the first statement
that matches it. One that no statement matches is an *orphan*: it is
added, with a warning, after the last section that takes the same kind
of input (`-Z` makes it an error).

## Starting from the default layout

`ld09 -P` prints the default layout as a script, with the symbols it
defines and room for every segment; edit it, and link with `-S`:

```
ld09 -P -T3000 > prog.ld
ld09 -S prog.ld -o prog main.o print.o
```

## A program in ROM {#a-program-in-rom}

A program for a 6809 board of one's own runs from ROM: its code, and the
initial values of its variables, are in the ROM, the variables run in
RAM, and the 6809's vectors are at the top of memory. This script is for
a board with ROM from `$E000` (and an output port at `$FF00`) and RAM
from `$0000`:

```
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
```

- `MEMORY` names the regions. `> ROM` places a section in one, after
  what is already there; `AT> ROM` stores it there while it runs
  elsewhere.
- `.direct` holds segment 2, the direct-page variables, within one page
  (`ONEPAGE`), at the start of the RAM. It is `NOLOAD`: it takes
  addresses, but nothing is written for it, as it holds only `RMB`
  space.
- `.data` runs in RAM, after `.direct`, but is stored in the ROM after
  the code. `__data_start` and `__data_end` are its run addresses, and
  `__data_load` (from `LOADADDR`) its place in the ROM.
- `.vectors` is `vectors.o`'s segment 4, at `$FFF0`. `KEEP` links it
  though nothing refers to it.
- `OUTPUT_FORMAT(srec)` makes `ld09` write S-records, for an EPROM
  programmer, with the data at its load address.

The start-up code sets the stack and DP, and copies the data:

```
* reset.s - start-up code for a program in ROM: set the stack and the
* direct page, copy the initialized data to RAM, and run main
	.TEXT
	EXPORT	reset
	IMPORT	main,__stack_top,__data_start,__data_end,__data_load
reset	LDS	#__stack_top
	CLRA
	TFR	A,DP		; page 0, where rom.ld puts .direct
	LDX	#__data_load	; the data's image, in the ROM
	LDU	#__data_start	; and its place in RAM
copy	CMPU	#__data_end
	BHS	run
	LDA	,X+
	STA	,U+
	BRA	copy
run	JSR	main
stop	BRA	stop		; main doesn't return
```

```
* vectors.s - the 6809's vectors, $FFF0 to $FFFF: reset, and an RTI
* for each interrupt
	IMPORT	reset
	LOC	4
	FDB	0		; $FFF0 (reserved)
	FDB	ignore,ignore	; SWI3, SWI2
	FDB	ignore,ignore	; FIRQ, IRQ
	FDB	ignore,ignore	; SWI, NMI
	FDB	reset		; reset
	.TEXT
ignore	RTI
```

And the program, with its counter in the direct page and its message in
the data:

```
* romprog.s - print a message three times, counting in a direct-page
* variable; the message is initialized data, which reset.s copies to RAM
OUT	EQU	$FF00		; the board's output port (sim6809's)
EXIT	EQU	$FF02		; and the simulator's exit-status port
	.TEXT
	EXPORT	main
main	LDA	#3
	STA	<count
again	LDX	#msg
next	LDA	,X+
	BEQ	done
	STA	OUT
	BRA	next
done	DEC	<count
	BNE	again
	CLRA
	STA	EXIT		; exit status 0
	LOC	2
count	RMB	1
	.DATA
msg	FCC	"HELLO FROM ROM"
	FCB	10,0
```

```
as09 -o reset.o reset.s
as09 -o vectors.o vectors.s
as09 -o romprog.o romprog.s
ld09 -S rom.ld -M -o rom.s19 reset.o romprog.o vectors.o
```

The map shows where everything went:

```
Memory region   Origin   Length   Used
ROM             0000e000 00001f00 00000047
VEC             0000fff0 00000010 00000010
RAM             00000000 00008000 00000011

Section         Address  Size     Load
.text           0000e000 00000037
    0000e000 0000001e reset.o(LOC0)
    0000e01e 00000018 romprog.o(LOC0)
    0000e036 00000001 vectors.o(LOC0)
.direct         00000000 00000001 (NOLOAD)
    00000000 00000001 romprog.o(LOC2)
.data           00000001 00000010 0000e037
    00000001 00000010 romprog.o(LOC3)
.bss            00000011 00000000 (NOLOAD)
.vectors        0000fff0 00000010
    0000fff0 00000010 vectors.o(LOC4)
```

The port at `$FF00` is that of sim6809, the simulator that comes with the
tools (see [Running programs](#running-programs)), so the program runs
there from its reset vector, as on a board:

```
$ sim6809 --rom 0xE000 --reset rom.s19
HELLO FROM ROM
HELLO FROM ROM
HELLO FROM ROM
```

## Defining symbols

`symbol = expression;` defines a symbol, at the top level or inside a
section (where `.` is the current address). `PROVIDE` defines one only
if a module needs it and none defines it; `-A symbol=value` defines one
from the command line. A symbol the script defines satisfies the
modules that import it, so a module (a library member, or an object
file) that defines it too isn't linked for it; if it is linked for
something else, the two definitions are an error. Where a script doesn't define them, `ld09` still
provides `__btext`, `__etext`, `__bdata`, `__edata` and `__end`, and the
`__seg`*n* symbols, so start-up code works with any script.

## Output formats

`OUTPUT_FORMAT(srec)` and `OUTPUT_FORMAT(ihex)` write each section with
contents at its load address, and the entry point in the end record;
`binary` writes the bytes from the lowest load address to the highest.
The default, `aout`, is a program for `objcopy09`.

## Things to watch for

- A segment's input goes to the first statement that matches it, so a
  general pattern before a specific one takes everything.
- A section stored apart from where it runs (`AT>`) is copied by the
  program's start-up code: nothing else does it.
- `NOLOAD` sections may hold only reserved space and common blocks: an
  initialized byte in one is an error, since it would be lost.
- A script's `ASSERT` checks the finished layout: the vector table's
  size, a section that must fit below an address.

# Programs for OS-9 and FLEX

## OS-9 {#os-9}

An OS-9 program is a *module*: a header with its name, type and sizes,
the code, and a CRC. OS-9 loads the module where it can and runs it
with U pointing at a data area of its own, so the code is written
position-independent (`,PCR`), and the data, if any, is reached through
U. This command writes a line to its standard output:

```
* os9hello.s - an OS-9 command: write a line to the standard output
I$WritLn EQU	$8C
F$Exit	EQU	$06
	.TEXT
	ENTRY	start
start	LEAX	msg,PCR		; the line
	LDY	#msglen		; its length
	LDA	#1		; the standard output path
	OS9	I$WritLn
	BCS	exit		; (an error: its code is in B)
	CLRB			; exit status 0
exit	OS9	F$Exit
msg	FCC	"Hello from OS-9"
	FCB	13
msglen	EQU	*-msg
```

```
as09 -o os9hello.o os9hello.s
ld09 -i -o os9hello os9hello.o
objcopy09 -O os9 -n hello os9hello hello
```

`ld09 -i` puts the data, if any, at 0, the start of the data area. For
the module, `-n` gives its name, `-d` the size of the data area beyond
the program's own data (its stack: 1K by default), and `-e` its edition.
sim6809 runs it with `--os9`; on OS-9 itself, copy it to the execution
directory (with toolshed's `os9 copy` and `os9 attr -e`, for a disk
image) and type `hello`.

## FLEX

A FLEX command is loaded at its address and run there: link it at the
utility area, `$C100`, or anywhere in free memory. It ends by jumping to
FLEX's warm start:

```
* flexhello.s - a FLEX command: print a line, then return to FLEX
PSTRNG	EQU	$CD1E		; FLEX's print string (to an EOT)
WARMS	EQU	$CD03		; FLEX's warm start
	.TEXT
	ENTRY	start
start	LDX	#msg
	JSR	PSTRNG
	JMP	WARMS
msg	FCC	"HELLO FROM FLEX"
	FCB	4
```

```
as09 -o flexhello.o flexhello.s
ld09 -TC100 -o flexhello flexhello.o
objcopy09 -O flex flexhello HELLO.CMD
```

# Running programs {#running-programs}

`sim6809` runs a 6809 program with no display: it loads S-records (or
Intel hex, or a FLEX command, or an OS-9 module), runs them, and reports
through its standard output and its exit status. Programs do their I/O
through an I/O block at `$FF00` (write a character to `$FF00`, end with a
status written to `$FF02`), so a test is a program, its expected output,
and a comparison:

```
as09 -o test.o test.s
ld09 -T1000 -o test test.o
objcopy09 -O srec test test.s19
sim6809 test.s19
```

`-t` traces each instruction, with the registers and the cycles run;
`--os9` runs an OS-9 module with OS-9's system calls emulated on host
files, and `--flex` a FLEX command with FLEX's entry points; `--reset`
starts from the reset vector, as the ROM example in
[A program in ROM](#a-program-in-rom) does. The sim6809 manual
(`sim6809.pdf`) describes it in full.

# Limitations

- `as09` doesn't lengthen a short branch that doesn't reach; use the long
  form.
- The a.out programs `ld09` writes are 16-bit: code and data must fit
  below `$10000`.

# Manual Pages {.unnumbered}

The manual pages of each tool follow.
