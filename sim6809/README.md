# sim6809

`sim6809` is a headless simulator for the Motorola MC6809 8-bit
microprocessor. It loads a program in Motorola S-record, Intel HEX or FLEX
binary format, runs it with no display, and reports the result through
standard output and its exit status. That makes it a good fit for automated
tests, scripts and continuous integration.

It is part of [mc6809-tools](https://github.com/retrotinker/mc6809-tools)
(a project of its own until mc6809-tools 2.0.0), whose `as09`, `ld09` and
`objcopy09` make programs for it, and it runs the test programs of the
[bcc09](https://github.com/retrotinker/bcc09) C compiler and the
[plm09](https://github.com/retrotinker/plm09) PL/M compiler; nothing in it
depends on them.

Features:

- the complete documented MC6809 instruction set, IRQ/FIRQ/NMI, `CWAI` and
  `SYNC`
- a 16-byte memory-mapped I/O block (character I/O, decimal output, exit
  status, interrupt lines and a timer)
- an optional per-instruction trace with disassembly and registers, and an
  instruction limit
- cycle counts as the datasheet gives them (agreeing with lwasm's listing of them):
  in the trace, as a total (`--cycles`), and as a counter and a cycle timer
  in the I/O block
- an OS-9 mode that runs a program module with the basic I/O system calls
  on the terminal and host files, directories as RBF has them (made, read,
  deleted, and renamed in by writing an entry, as RBF's `rename` does),
  and memory protection
- a FLEX mode that runs a `.CMD` file with FLEX's DOS entry points and File
  Management System on host files
- board devices: an MC6850 ACIA, an FT245RL USB FIFO, working `SWI`, ROM
  regions and reset-vector start, enough to run small boards' monitor ROMs
- `srec2flex`, which converts S-records to a FLEX binary (`.CMD`) file

## Building

`sim6809` is plain C11 with no dependencies beyond the C library. It is
built, tested and installed with the rest of mc6809-tools, from the top of
the source tree:

```
make                  # sim6809/build/sim6809 and srec2flex, with the tools
make check            # the tools' tests, then sim6809's (built with as09,
                      # ld09 and objcopy09; python3 and groff)
make install          # PREFIX=/usr/local, MANDIR, DESTDIR
make rpm              # Fedora RPMs: sim6809 is one
make docs             # docs/sim6809.pdf from docs/sim6809.md (pandoc, xelatex)
```

Fedora RPMs are attached to each
[mc6809-tools release](https://github.com/retrotinker/mc6809-tools/releases).

## Usage

```
sim6809 [options] program.s19
as09 -o hello.o hello.asm && ld09 -T1000 -o hello hello.o &&
    objcopy09 -O srec hello hello.s19 && sim6809 hello.s19; echo $?
objcopy09 -O os9 -n prog prog.out prog && sim6809 --os9 --param "file.txt" prog
objcopy09 -O flex prog.out PROG.CMD && sim6809 --flex PROG.CMD
```

The exit status is the byte the program wrote to the exit port, 124 if the
instruction limit was reached, 125 on an illegal opcode, and 2 on a usage or
load error.

The full manual is [docs/sim6809.md](docs/sim6809.md) (also as
[PDF](docs/sim6809.pdf)), and the man pages are `sim6809(1)` and
`srec2flex(1)`.

## License

MIT; see [LICENSE](LICENSE).
