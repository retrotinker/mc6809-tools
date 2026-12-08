# mc6809-tools: project notes

**Keep this file current.** Whenever a change alters anything below
(version, layout, commands, test counts, behavior, decisions, open
items), update this file in the same branch. History belongs in git and
the spec's `%changelog`, not here.

Assembler (`as09`), linker (`ld09`), librarian (`ar09`) and binary
utilities (`objdump09`, also `nm09` and `size09`; `objcopy09`) for the
Motorola MC6809, from dev86 by way of bcc09, and the simulator `sim6809`
(with `srec2flex`) in `sim6809/`. GitHub: `retrotinker/mc6809-tools`. The
tools were part of bcc09 until bcc09 2.0.0, and sim6809 the project
`retrotinker/sim6809` until mc6809-tools 2.0.0; this repository keeps both
histories (bcc09's from the dev86 import of 2009; sim6809's through a
subtree merge). `sim6809/CLAUDE.md` has the simulator's notes: its tests,
architecture, MMIO and exit statuses.

## Users and related projects

- **bcc09** (`retrotinker/bcc09`), the C compiler, runs `as09` and `ld09`
  and builds its libc with `as09`/`ar09`; its RPM requires this one.
  Its tests that need the compiler (C programs linked with scripts, the
  `-Mi`/`-Mo` round trips) stay there.
- **plm09** (`retrotinker/plm09`) assembles, links and converts with these
  tools, and runs its tests on sim6809; CI's `plm09 tests` job runs its
  suites with this tree's tools and simulator, so a change that breaks
  plm09 shows up here.
- bcc09's and plm09's specs `BuildRequires` sim6809 (bcc09 >= 1.3.0), which
  the `sim6809` subpackage provides; its version is mc6809-tools', which
  must stay above the standalone sim6809's last, 1.3.0 (hence 2.0.0).
- **mc6801-tools** (`retrotinker/mc6801-tools`) is the MC6801 counterpart:
  `ld/script.c` and the script-driven layout in `writex86.c` are ld01's,
  `linksyms.c`'s `linkrefs()` matches ld01's, and `objcopy01` derives from
  `objcopy09`. A fix to either side should go to the other, with the
  other's tests rebuilt for its CPU to see whether the bug is there too.

## Version, releases and packaging

- Version 2.1.0 (`VERSION` in the Makefile and `mc6809-tools.spec`).
  Open work is in `TODO`.
- A release bumps `VERSION`, the spec (with a `%changelog` entry) and every
  man page's `.TH`, sim6809's two included (`tests/man.sh` checks they name
  `mc6809-tools VERSION`), runs `make docs`; tags `vX.Y.Z` (`-m
  "mc6809-tools X.Y.Z"`); and gets a GitHub release with the
  `mc6809-tools`, `sim6809`, `-doc` and source RPMs.
- `make rpm`/`make srpm` build Fedora packages in `rpmbuild/` from
  `git archive` of the tag `v$(VERSION)` (HEAD while it isn't tagged). The
  spec builds with `PREFIX=/usr`, runs `make check` in `%check`, and
  `Conflicts: bcc09 < 2.0.0` (which owned these files). The subpackage
  `sim6809` (MIT; `Conflicts: plm09 < 0.5.0`, as sim6809's own spec had)
  holds the simulator and srec2flex. The PDF manuals (the tools' and
  sim6809's) are in the noarch subpackage `mc6809-tools-doc`, which the
  main one Recommends. The build, check and install run with `WERROR=`
  (sim6809's `-Werror`).
- `PREFIX` is `/usr/local`; every install takes `DESTDIR`; every Makefile
  takes `CFLAGS`/`LDFLAGS` from the environment and adds its own in
  `ALL_CFLAGS`. The top-level Makefile passes `VERSION` down; `as09 -v`,
  `ld09 -v` and `sim6809 --version` print it. ld09's built-in library directory is dev86's
  `/usr/local/lib/m09/` (empty; bcc09 always passes `-L`).
- The code is K&R C; every Makefile builds with `-std=gnu89`. It builds
  without warnings under `-O -Wall`, `-O2 -Wall` and Fedora's flags; CI
  enforces it. A fix must leave the tools' output the same (the tests say
  so).

## as09

- A name that isn't an operation is a label only in column 1 or with a
  colon. A name followed by anything but an operation, `=` or a comment
  (`ZMB 3`), or an indented name alone, is "opcode expected" (`asline()`;
  `tests/src/opexp.s`).
- Comments: a line starting with `;`, or with `*` in the first column (an
  indented `*` is still flagged); after the operands, only after a `;`
  (else "junk after operands"). `SETDP` applies from its line on: `dirpag`
  is reset each pass (`initp1p2()`).
- `.BSS` is segment 3 after `.DATA`: `RMB` there takes no room in the
  object file, but the default layout writes it as zeros in the
  executable; only `COMM` blocks after the last data stay out.
- Short branches aren't lengthened: one out of range is an error ("address
  out of bounds"); write `LBRA` and the other long forms.
- `OS9 code` assembles `SWI2` and a byte; symbols may contain `$` after
  the first character (`I$WritLn`).
- `-u` makes undefined symbols imports (bcc09 runs it so).

## ld09

- Writes whole symbol names (8 characters per a.out entry, the rest in
  continuation entries with `n_sclass` 0): `-y`, the default; `-y-` for
  8-character names. `objdump09 -n` joins them.
- Loads only modules something refers to, even object files named on the
  command line. A redefinition is warned about only if both modules are
  linked (`redefinitions()` after `linksyms()`).
- Common blocks: a referring module that has its own common isn't sent to
  the module the symbol was given to (`comflags`); after linking, a common
  whose module isn't loaded goes to a loaded module that has it (largest
  size). bcc09's cc1 makes `__opreg` a common in many modules; without
  this, one reference pulled in 10K of unrelated code. A plain import that
  only a member's common satisfies still loads the member.
- An import of a symbol no module defines doesn't link the importer's
  module chain (`linkrefs()`). Segment 15 ("any segment") applies to
  imports only.
- A bare import under another segment than its definition (common block
  or absolute value) is satisfied by it, with a warning unless absolute
  (`import_counter()`). An import in segment 2 (direct page) meeting a
  definition or common elsewhere is an error (`direct_import()`, checked
  first).
- An 8-bit PC-relative offset out of range is an error (`pcr_range()`).
- `-T`/`-D`/`-H` are hexadecimal and reject trailing garbage
  (`hexarg()`); `-D0` counts as given.
- Linker scripts (`-S`, `-A`, `-P`, `-Z`) are ld01's. The default script
  (`ld09 -P`) gives ld09's own layout byte for byte: ld01 1.6's (counters
  0 and 1 in the text; 2 in one page, then 3 to 15, in the data; each
  module's part padded to 4, commons rounded to 4), not ld01 2.0's
  (as09's `.BSS` is counter 3). Left out of ld01: the page-zero check of
  one-byte relocations (DP makes any page right). A ONEPAGE that ends
  exactly at its page's end stays in it. Errors that only an early pass
  has (forward references) are reported only if the last pass has them
  (`layout_error()`). Empty sections don't bound the a.out's text.
  `KEEP(*(COMMON))` keeps only modules with a matching common
  (`hascommon()`).
- Where a script doesn't assign them, ld09 provides `__btext`, `__etext`,
  `__bdata`, `__edata` and `__end` (always in the symbol table, for
  objcopy09) and, if imported, `__segnDL`/`DH`/`CL`/`CH` from where segment
  n's input went (an error if it isn't in one place), so a script needs
  nothing for bcc09's start-up code but segment 5 in a statement of its
  own.
- A symbol a script (or `-A`) assigns plainly satisfies imports before
  modules are chosen: `linkrefs()` doesn't follow an import to a module
  that defines it (`script_assigns()`), and the symbol is then written
  with its first loaded importer (`ss->importer`); a definer linked for
  another symbol is "defined by both" (`asg-*`, `err-asg`). ld01 has
  the same.

## objdump09

- `-d` (objdump01's, ported) disassembles an executable's text from
  `__btext`, and counters 0 and 1 of each object module, collected in
  `read_databytes()` (`dbyte()`, `drel()`: a relocation's text and
  whether it is PC-relative). The decoding is sim6809's
  (`sim6809/src/disasm.c`, built by `ld/Makefile` as `disasm.o` with
  `-std=c11`): `dis6809_decode()` gives the operand as text before and
  after a field (position, size, value), so a relocated field is shown
  by name; a PC-relative one in a branch or `,PCR` without `-PC`.
  Bytes whose instruction would cross a relocation that isn't its field,
  an unloaded byte or a label are `fcb` (an improvement on objdump01).
  `od-allops.result` checks every instruction of sim6809's generated
  `len_ops` program against as09's listing, and that the disassembly
  assembles back to the same bytes.

## objcopy09

- Formats: binary, srec, ihex, cas, wav, decb, ddos, os9 (module; `-d`
  stack, 1K default; `-e` edition, the byte after the name, 1 by default,
  checked while parsing the options so a bad one leaves no file) and flex
  (.CMD).
- `main()` works out the layout once (`textsize`, the code less ld09's
  padding where the data was linked; `textaddr`/`dataaddr`, the data
  moving with `-T` when it follows the code; `oneblock`) and every format
  uses it. `-T 0`, `-D 0`, `-d 0` count as given (`*_set`).
- Data linked apart from the code (`-D`): srec, ihex, decb and flex write
  each part at its address; binary, cas, wav and ddos are one block, so
  `-p` (`flatten()`) makes one image from the lower address to the end of
  the higher, zeros between (overlap, or over 64K, an error); without `-p`
  they refuse. Code and data must fit below $10000.

## Tests

- `make check` runs `tests/run.sh`, which assembles, archives, links,
  dumps and converts the sources in `tests/src/` and `tests/scripts/` and
  compares every result with the 516 reference files in `tests/ref/`;
  `tests/man.sh`, which checks each man page formats without `groff -ww`
  warnings, names every option from its own lists (change a program's
  options, change both) and names the version (sim6809's pages too); and
  sim6809's suites (`make -C sim6809 check`: sim 24, man 2), whose test
  programs are built with this tree's as09, ld09 and objcopy09. `tests/run.sh -u`
  refreshes the references; read the changed files before committing.
- `main.s`, `control.s`, `ptr.s`, `long.s`, `directuse.s` and
  `directdef.s` in `tests/src` are bcc09's compiler output for its C test
  programs; `as09 -u` assembles them to the objects bcc09 makes. The tests
  need neither bcc09 nor lwtools; the manual's ROM, OS-9 and FLEX examples
  run on the in-tree sim6809 (`manual-*.run`).
- `tests/scripts/` has ld01's linker-script tests for the 6809;
  `example.ld` must stay the same as ld09(1)'s example; `roundtrip.result`
  checks that `-P`'s script gives the same output and map as no script.
- `arops.result` runs ar09's operations under `timeout` and `ulimit -f`
  (a broken move once looped writing without end).
- CI (`.github/workflows/ci.yml`, every push and PR): in a
  `fedora:latest` container, a build with `-O2 -Wall -Werror` then
  `make check`; `make rpm RPMTREE=HEAD` (it fails on any compiler
  warning in its log) with rpmlint `-r mc6809-tools.rpmlintrc`, which must
  report 0 errors and 0 warnings (`glibc-langpack-en`: rpmlint parses the
  spec in en_US.UTF-8); and `plm09 tests` (above).
- In scratch work, make a new `mktemp -d` directory rather than `rm` with
  a glob.

## Documentation

- `doc/man/`: each tool's page (`nm09.1`/`size09.1` are `.so` links to
  `objdump09.1`).
- `doc/manual.md` is the user's manual; `make docs` (`doc/mkmanual.sh`:
  pandoc with `--tab-stop=8`, pdflatex, the man pages as its appendix)
  makes `doc/mc6809-tools-manual.pdf`, which is committed. Its examples are
  the files in `tests/manual/`, quoted word for word: `run.sh` builds them
  as the manual shows (`manual-*`) and `manual-insync.result` checks the
  files, the ROM link's map and the library link's module list are in the
  manual, so change both together. Every example was also run: the Color
  Computer ones in XRoar (CoCo 2, Dragon 32), the ROM one on sim6809
  (`--rom 0xE000 --reset`, its port at $FF00 being sim6809's), the OS-9 and
  FLEX ones on `sim6809 --os9`/`--flex`; do that again when changing one.
- When a change alters what a tool does, update its man page and the
  manual (and `make docs`) in the same commit.

## Licensing

- GPL (COPYING): dev86's tools are GPL-2.0-or-later, `ar/ar.c`
  GPL-1.0-or-later, `ld/objcopy.c` and `ld/srec.c` GPL-2.0-only, and
  `ld/x86_aout.h` LGPL-2.0-or-later; the spec's `License` names all four,
  and MIT for objdump09's disassembler (sim6809's `disasm.c`).
