Name:           mc6809-tools
Version:        2.1.1
Release:        1%{?dist}
Summary:        Assembler, linker, librarian and binary utilities for the Motorola 6809

# dev86's tools are GPL-2.0-or-later (ar09 GPL-1.0-or-later, the a.out
# header LGPL-2.0-or-later); objcopy09 is GPL-2.0-only
%global tools_license GPL-2.0-or-later AND GPL-1.0-or-later AND LGPL-2.0-or-later AND GPL-2.0-only
# (objdump09's disassembler is sim6809's, MIT)
License:        %{tools_license} AND MIT
URL:            https://github.com/retrotinker/mc6809-tools
Source0:        %{url}/archive/v%{version}/%{name}-%{version}.tar.gz
Source1:        %{name}.rpmlintrc

BuildRequires:  gcc
BuildRequires:  make
# for %%check: the man pages' checks
BuildRequires:  python3
BuildRequires:  groff-base
# the tools were part of bcc09 until bcc09 2.0.0
Conflicts:      bcc09 < 2.0.0
# the PDF manual (installed with it unless left out)
Recommends:     %{name}-doc = %{version}-%{release}

%description
The assembler (as09), linker (ld09, with linker scripts), librarian
(ar09) and binary utilities (objdump09, which also disassembles, nm09,
size09, and objcopy09, which writes binary, S-record, Intel hex,
cassette, Disk BASIC, DragonDOS, OS-9 module and FLEX files) for the
Motorola MC6809, as the bcc09 C compiler and the plm09 PL/M compiler
use them. They are derived from the 6809 tools of Bruce Evans' C
compiler, as dev86 has them.

%package doc
Summary:        The user's manuals for mc6809-tools and sim6809
# (sim6809's manual is MIT, as sim6809 is)
License:        %{tools_license} AND MIT
BuildArch:      noarch

%description doc
The mc6809-tools User's Manual, as a PDF: the assembler, modules and
libraries, linking, the direct page, converting programs for the Color
Computer, Dragon, OS-9 and FLEX, and linker scripts, with worked
examples (a program in ROM among them), and the manual pages; and the
sim6809 manual.

%package -n sim6809
Summary:        Headless Motorola 6809 simulator with OS-9 and FLEX environments
# (sim6809 is MIT, as it was as a project of its own, until mc6809-tools
# 2.0.0, its last version 1.3.0)
License:        MIT
# sim6809 and srec2flex were part of plm09 before 0.5.0
Conflicts:      plm09 < 0.5.0

%description -n sim6809
sim6809 is a command-line simulator for the Motorola MC6809. It loads
S-records, Intel HEX or FLEX binary files, runs them with no display, and
reports the result through standard output and its exit status, which
makes it a good fit for automated tests.

It emulates the complete MC6809 instruction set and interrupts, a small
memory-mapped I/O block with a timer, an MC6850 ACIA and an FT245RL FIFO,
and OS-9 and FLEX program environments on host files. It also includes
srec2flex, which converts S-records to FLEX binary (.CMD) files.

%prep
%autosetup

%build
%set_build_flags
%make_build PREFIX=%{_prefix} WERROR=

%install
%make_install PREFIX=%{_prefix} MANDIR=%{_mandir} WERROR=

%check
%make_build PREFIX=%{_prefix} WERROR= check

%files
%license COPYING
%doc README.md TODO
%{_bindir}/as09
%{_bindir}/ld09
%{_bindir}/ar09
%{_bindir}/objdump09
%{_bindir}/nm09
%{_bindir}/size09
%{_bindir}/objcopy09
%{_mandir}/man1/as09.1*
%{_mandir}/man1/ld09.1*
%{_mandir}/man1/ar09.1*
%{_mandir}/man1/objdump09.1*
%{_mandir}/man1/nm09.1*
%{_mandir}/man1/size09.1*
%{_mandir}/man1/objcopy09.1*

%files -n sim6809
%license sim6809/LICENSE
%doc sim6809/README.md
%{_bindir}/sim6809
%{_bindir}/srec2flex
%{_mandir}/man1/sim6809.1*
%{_mandir}/man1/srec2flex.1*

%files doc
%license COPYING sim6809/LICENSE
%doc doc/mc6809-tools-manual.pdf sim6809/docs/sim6809.pdf

%changelog
* Tue Dec 08 2026 John W. Linville <linville@tuxdriver.com> - 2.1.1-1
- ld09 doesn't link a module (a library member, or an object file) for
  a symbol the linker script or -A assigns, which then failed as
  "defined by both the script and" the module; the script's value
  satisfies the import

* Tue Dec 08 2026 John W. Linville <linville@tuxdriver.com> - 2.1.0-1
- objdump09 -d disassembles the code: an executable's text segment and
  each object module's location counters 0 and 1, with relocated
  operands, addresses and branch targets by name, on sim6809's decoder
  (whose MIT license the main package's License now names)

* Mon Dec 07 2026 John W. Linville <linville@tuxdriver.com> - 2.0.0-1
- sim6809, the 6809 simulator (a project of its own until now, its last
  version 1.3.0), is part of mc6809-tools, with its history, in the new
  subpackage sim6809 (MIT), which updates the standalone package; its
  PDF manual is in mc6809-tools-doc
- sim6809's tests are built with as09, ld09 and objcopy09 (no lwtools);
  make check runs them, and the manual's examples on the simulator

* Mon Dec 07 2026 John W. Linville <linville@tuxdriver.com> - 1.1.0-1
- The mc6809-tools User's Manual (PDF), in the new noarch subpackage
  mc6809-tools-doc, which mc6809-tools Recommends
- as09: a comment line starting with * in the first column is quiet (it
  was printed, as if it were a warning); SETDP takes effect from its
  line on (each pass began with the direct page the last one ended with)

* Mon Dec 07 2026 John W. Linville <linville@tuxdriver.com> - 1.0.0-1
- First release: the assembler, linker, librarian and binary utilities
  of bcc09 1.0.1, as a project of their own
