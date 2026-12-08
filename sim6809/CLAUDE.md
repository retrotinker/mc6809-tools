# CLAUDE.md (sim6809/)

Notes for the simulator's part of mc6809-tools; the top-level CLAUDE.md
covers the project, its releases and packaging.

## Project

sim6809 is a headless Motorola MC6809 simulator in C11, with OS-9 and FLEX
program environments and board devices, plus `srec2flex` (S-records → FLEX
`.CMD`). It was split out of plm09 at plm09 0.4.6, was the project
`retrotinker/sim6809` until mc6809-tools 2.0.0 (its last version 1.3.0), and
came into mc6809-tools with its history (a subtree merge into `sim6809/`).
It is MIT, unlike the rest of mc6809-tools: keep `LICENSE` and the notice
with it. bcc09's and plm09's test suites run their programs in it, so keep
its behavior compatible (options, MMIO, exit statuses, OS-9/FLEX
emulation), or change them in step.

Its version is mc6809-tools' (`VERSION` in the top-level Makefile, which
`sim6809/Makefile` reads); `--version` prints it. The spec packages it as
the subpackage `sim6809` (its PDF manual goes in `mc6809-tools-doc`).

## Commands

- The top-level `make` builds `build/sim6809` and `build/srec2flex` here,
  with `-std=c11 -Wall -Wextra -Werror` (`WERROR ?= -Werror`; `CFLAGS`/
  `LDFLAGS` default to `-O2 -g`/empty so rpmbuild's flags can replace them).
- The top-level `make check` ends with `make -C sim6809 check`: `make
  sim-test` and `make man-test`, through `tests/run_tests.sh sim|man`. On a
  mismatch it prints a diff and leaves every intermediate in `build/tests/`.
- `make install` (top level) installs both programs and `docs/man/*.1`.
- `make docs` rebuilds `docs/sim6809.pdf` from `docs/sim6809.md` with
  pandoc + xelatex (`docs/tex/footnotehyper.sty` stands in for a missing
  package).

## Tests

- **sim:** `tests/X.asm` + `X.out`: as09 sources, assembled, linked and
  converted with this tree's `as09`, `ld09` and `objcopy09` (`AS09=`,
  `LD09=`, `OBJCOPY09=` name others). The expected output is stdout
  followed by a last line `rc=N`. An optional first line `; SIMARGS: -n
  1000` passes extra simulator options.
  - A harness test is linked at $1000 (`ld09 -T1000`, where `H_START`, its
    `ENTRY`, is) and made S-records; `flex_*.asm` are linked at $0100 and
    written as `.CMD` by `objcopy09 -O flex`; `os9_*.asm` are linked with
    `ld09 -i` and made modules by `objcopy09 -O os9` with their `; OS9ARGS:`
    line (name, data size, `-r -v 1`), their data area's offsets `EQU`s.
  - No test uses `ORG` but the generated one: interrupt vectors are stored
    at $FFF2-$FFFC by the test at start (sim6809's memory is all RAM).
  - `gen_len_ops.py` generates every opcode × addressing mode, assembled at
    $1000 (`ORG`: `$B100,PCR` needs an absolute module); the runner checks
    each traced (address, bytes) pair between `LEN_BEGIN` and `LEN_END`
    against as09's listing, and each instruction's cycles (consecutive
    `CYC=` differences), in order, against `len_ops.cyc`. `mkcycles.sh`
    makes that from lwasm's listing (`PRAGMA c`, the data sheet's counts),
    after checking lwasm and as09 encode every instruction alike; it needs
    lwasm, and only after changing the generator (commit the table). Its
    `?`s are the long conditional branches, which `cycles.asm` checks by
    hand with the MMIO counter (`MARK`/`ELAPSED` macros, 17 cycles of
    overhead).
- **man:** `docs/man/{sim6809,srec2flex}.1` must format with no output from
  `groff -man -ww -z`, and every option `--help` lists must appear in the
  page as a whole word, written with `\-`. Their `.TH` names mc6809-tools'
  version (the top-level `tests/man.sh` checks it).

Most tests `INCLUDE harness.inc`: `TBEGIN`/`TEND` print `OK name`; `JSR
CHKA` + `FCB expected`, `JSR CHKD` + `FDB expected`; table-driven
`RUN8`/`RUN16`. Expected values are worked out by hand from the datasheet,
so when a test fails, check the expected value as well as the simulator.
LD/ST set N, Z and V, while TFR, LEAS/LEAU and PSH/PUL (except PULS CC)
leave CC alone.

**as09 in the tests:** `FAIL`, `FCB` and `ENTRY` are directives, not
labels (the tests use `FAILED`, `FCBLK`, `NEXTENT`), as are the register
names (`S`, `X`...); macros are `MACRO name` ... `MEND` with `?1`; `INCLUDE`
is relative to the current directory (the runner runs as09 in `tests/`);
a comment after the operands needs a `;`.

## Documentation rule

Every changed or added feature updates, in the same commit: `docs/sim6809.md`
(and `make docs` for the PDF), `docs/man/sim6809.1` / `srec2flex.1` when
options, exit statuses or usage change, and `README.md` when anything users
see changes. Quote real output from actual runs.

## Architecture

| File | Contents |
|---|---|
| `src/cpu6809.c`, `cpu6809.h` | the CPU core: full MC6809 instruction set, IRQ/FIRQ/NMI (`cpu_interrupt()`, called by `main.c` before each step), CWAI/SYNC, MMIO, cycle counts |
| `src/os9.c`, `flex.c` | the `--os9` (system calls through `swi2_hook`) and `--flex` (DOS entry points through `pc_hook`, FLEX memory write-protected, FMS on host files) environments |
| `src/disasm.c`, `disasm.h` | table-driven disassembler: `dis6809_decode()` gives an instruction's parts, `disasm()` formats them for `-t`; `ld/objdump09 -d` is built with it too (`ld/Makefile`, C11) and names the field |
| `src/srec.c` | S1/S9 and Intel HEX loader |
| `src/main.c` | the driver: options, devices (ACIA, FT245), run loop, trace |
| `tools/srec2flex.c` | S-records → FLEX binary |

Instruction lengths are decoded separately in `cpu6809.c` and `disasm.c`;
the `len_ops` test keeps both in agreement with as09 (and the top-level
`od-allops.result` objdump09's use of `disasm.c`). The trace's text must
stay as it was: bcc09's and plm09's tests may read it.

**Cycles** (`Cpu.cycles`, `Cpu.instructions`): `cpu_step()` runs `execute()`,
which leaves the instruction's cycles in `Cpu.cyc` (`base_cycles(op)`, or
set by `page2`/`page3`; `ea_indexed` adds the indexed extras, PSH/PUL
`stack_bytes()`, RTI +9 with E, a taken LBcc other than LBRN +1), then
`add_cycles()` counts them, after the instruction, so a read of the MMIO
counter sees the count at its instruction's start. `take()` adds the
interrupt response (19, FIRQ 10, 7 out of CWAI); a waiting step is 1;
`pc_hook` routines are free. `add_cycles()` also runs a cycle-mode timer
(`timer_cycles`, `timer_left`); the instruction-mode timer still counts down
at the start of each step. CWAI 20 and SYNC 4 are the datasheet minimums
(lwasm lists 22+? and 2+?). `-t` lines end with `CYC=` (cycles before the
instruction); `--cycles` prints totals at exit.

MMIO at $FF00 by default (`--io`; `IO_*` in `cpu6809.h`):

| Address | Access | Meaning |
|---|---|---|
| +0 | write | put a character |
| +1 | read | get a character (0 at EOF) |
| +2 | write | exit with that status |
| +4/+5 | write | print the 16-bit value in decimal and a newline; the write to +5 triggers it |
| +6 | write/read | assert interrupt lines (1 IRQ, 2 FIRQ, 4 NMI) / read the asserted lines |
| +7 | write | release lines (IRQ and FIRQ are level-triggered) |
| +8/+9 | write | timer period in instructions (or cycles); the write to +9 starts it, 0 stops it |
| +10 | write | lines the timer asserts (default IRQ) |
| +11 | write | timer mode: 1 = the period counts cycles (it starts after the writing instruction) |
| +12..+15 | read | cycle counter, big-endian; reading +12 latches all four |

Exit status: the byte written to the exit port; 124 instruction limit; 125
illegal opcode, SWI without `--swi`, unsupported OS-9 call/FLEX entry, or
memory protection violation; 2 usage or load error.
