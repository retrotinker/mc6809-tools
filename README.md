# mc6809-tools

Unix-style development tools for the Motorola MC6809, and for machines
built around it such as the Tandy Color Computer, the Dragon, FLEX and
OS-9 systems, and the Vectrex: an assembler, a linker, a librarian, tools
to inspect and convert the results, and a simulator to run them in tests.

| Tool | Does |
|:-----|:-----|
| `as09` | Assembles a source file into a relocatable object module, or an absolute binary image |
| `ld09` | Links object modules and libraries into a program, laid out by default or by a linker script |
| `ar09` | Builds and maintains libraries of object modules |
| `objdump09` | Shows what's in object files, libraries and executables, and disassembles them (`-d`); also installed as `nm09` and `size09` |
| `objcopy09` | Converts a program to a raw binary, S-records, Intel hex, a Disk BASIC (`LOADM`) file, a DragonDOS binary, a cassette image (`.cas` or `.wav`), an OS-9 module, or a FLEX command (`.CMD`) |
| `sim6809` | Runs 6809 programs with no display, for automated tests: an I/O block, interrupts, a trace with cycle counts, and OS-9 and FLEX environments on host files (see [sim6809/README.md](sim6809/README.md)) |

They are the tools of the [bcc09](https://github.com/retrotinker/bcc09)
C compiler (which runs them for you) and of the
[plm09](https://github.com/retrotinker/plm09) PL/M compiler, and work as
well on their own for assembly programs. They are derived from the 6809
tools of Bruce Evans' C compiler, as the dev86 project has them;
[mc6801-tools](https://github.com/retrotinker/mc6801-tools) is their
MC6801 counterpart, and shares the linker-script and `objcopy` code.

## Features

* **Modules and libraries.** Split a program into modules that import
  and export symbols in up to 16 location counters, and collect
  reusable modules into libraries; `ld09` links only the modules
  something refers to.
* **Linker scripts**, a subset of GNU `ld`'s: place code and data in
  ROM and RAM, keep initialized data in ROM and copy it to RAM at
  start-up, keep a counter in one 256-byte page (for the direct page),
  define symbols, and write S-records or Intel hex directly. `ld09 -P`
  prints the default layout as a script to start from.
* **Loadable files for the common 6809 systems** from one executable,
  with `objcopy09`: Color BASIC and DragonDOS binaries and cassettes,
  OS-9 modules (header and CRC), FLEX commands, and ROM images.
* **OS-9 system calls** in the assembler: `OS9 code` assembles `SWI2`
  and its code byte, and symbols may hold a `$`, as `I$WritLn` does.

## Building and installing

The tools build on any Unix-like system with a C compiler and make
(the tests also need python3 and groff):

	make
	make check
	make install

`make install` puts the programs in `PREFIX/bin` and the man pages in
`PREFIX/share/man` (`PREFIX` is `/usr/local`; `make PREFIX=/opt/m09
install`, say, for another). Every install takes `DESTDIR`.

On Fedora, `make rpm` builds the RPM packages (`mc6809-tools.spec`,
installed in `/usr`) in `rpmbuild/`: `mc6809-tools`, `sim6809` (the
simulator, MIT), and `mc6809-tools-doc` with the user's manual and
sim6809's; `make srpm` builds the source package.
RPMs for each release are attached to its GitHub release.

## Getting started

An assembly program, linked at `$3000` and put on a Color Computer
cassette image for `CLOADM:EXEC`:

	as09 -o hello.o hello.s
	ld09 -T3000 -o hello hello.o
	objcopy09 -O cas -n HELLO hello hello.cas

[doc/mc6809-tools-manual.pdf](doc/mc6809-tools-manual.pdf), the user's
manual, explains the tools with worked examples: the assembler, modules
and libraries, the direct page, programs for the Color Computer, Dragon,
OS-9 and FLEX, and linker scripts (a program in ROM, with its data
copied to RAM). `make docs` makes it from `doc/manual.md`. The man pages
describe each tool: `as09(1)`, `ld09(1)` (with the linker scripts),
`ar09(1)`, `objdump09(1)` and `objcopy09(1)`.

## Object formats

The assembler's syntax seems to be inspired by (and may be compatible
with) that described in section C.5 of "INTROL-C COMPILER REFERENCE
MANUAL":

	https://deramp.com/swtpc.com/Introl/REF.pdf

The object format the assembler writes and the linker reads is the
"INTROL LINKABLE BINARY FILE FORMAT", described in "INTROL LINKER AND
LOADER REFERENCE MANUAL":

	https://deramp.com/swtpc.com/Introl/LOAD.pdf

Executables are dev86's a.out, big-endian, with the CPU `A_M6809`.

sim6809, the simulator, was a project of its own until mc6809-tools
2.0.0; its manual is [sim6809/docs/sim6809.pdf](sim6809/docs/sim6809.pdf).

## License

GNU General Public License (see COPYING): dev86's tools are under
version 2 or later, `ar09` version 1 or later, and `objcopy09` version 2;
the a.out header is under the GNU Library General Public License. sim6809
is under the MIT license (sim6809/LICENSE).
