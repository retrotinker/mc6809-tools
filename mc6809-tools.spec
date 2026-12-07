Name:           mc6809-tools
Version:        1.1.0
Release:        1%{?dist}
Summary:        Assembler, linker, librarian and binary utilities for the Motorola 6809

# dev86's tools are GPL-2.0-or-later (ar09 GPL-1.0-or-later, the a.out
# header LGPL-2.0-or-later); objcopy09 is GPL-2.0-only
License:        GPL-2.0-or-later AND GPL-1.0-or-later AND LGPL-2.0-or-later AND GPL-2.0-only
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
(ar09) and binary utilities (objdump09, nm09, size09, and objcopy09,
which writes binary, S-record, Intel hex, cassette, Disk BASIC,
DragonDOS, OS-9 module and FLEX files) for the Motorola MC6809, as the
bcc09 C compiler and the plm09 PL/M compiler use them. They are derived
from the 6809 tools of Bruce Evans' C compiler, as dev86 has them.

%package doc
Summary:        The user's manual for mc6809-tools
BuildArch:      noarch

%description doc
The mc6809-tools User's Manual, as a PDF: the assembler, modules and
libraries, linking, the direct page, converting programs for the Color
Computer, Dragon, OS-9 and FLEX, and linker scripts, with worked
examples (a program in ROM among them), and the manual pages.

%prep
%autosetup

%build
%set_build_flags
%make_build PREFIX=%{_prefix}

%install
%make_install PREFIX=%{_prefix} MANDIR=%{_mandir}

%check
%make_build PREFIX=%{_prefix} check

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

%files doc
%license COPYING
%doc doc/mc6809-tools-manual.pdf

%changelog
* Mon Dec 07 2026 John W. Linville <linville@tuxdriver.com> - 1.1.0-1
- The mc6809-tools User's Manual (PDF), in the new noarch subpackage
  mc6809-tools-doc, which mc6809-tools Recommends
- as09: a comment line starting with * in the first column is quiet (it
  was printed, as if it were a warning); SETDP takes effect from its
  line on (each pass began with the direct page the last one ended with)

* Mon Dec 07 2026 John W. Linville <linville@tuxdriver.com> - 1.0.0-1
- First release: the assembler, linker, librarian and binary utilities
  of bcc09 1.0.1, as a project of their own
