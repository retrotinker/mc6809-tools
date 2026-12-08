#!/bin/sh
#
# Regression tests for mc6809-tools.
#
# Assembles, archives, links, dumps and converts the sources in src/
# and scripts/, and compares every result (object files, listings,
# executables, link maps, dumps, converted images, messages and exit
# statuses) with the reference copies in ref/.
#
# main.s, control.s, ptr.s, long.s, directuse.s and directdef.s are
# bcc09's compiler output (bcc09 -S) for the C test programs it links
# with these tools; as09 -u (as bcc09 runs it) makes the same objects
# bcc09 does.
#
# usage: run.sh [-u]
#   -u  update the reference copies from this build instead of comparing

top=$(cd "$(dirname "$0")/.." && pwd)
tests=$top/tests
out=$tests/out
ref=$tests/ref

update=0
if [ "${1:-}" = "-u" ]; then
	update=1
fi

export LC_ALL=C

rm -rf "$out"
mkdir -p "$out"
cd "$out" || exit 1

# the tools are run by name from a directory of links to this build, so
# that messages that include the program's name don't depend on where
# the source tree is
prefix=$tests/prefix.tmp
rm -rf "$prefix"
mkdir -p "$prefix/bin"
ln -s "$top/as/as09" "$top/ld/ld09" "$top/ar/ar09" \
	"$top/ld/objdump09" "$top/ld/objcopy09" "$prefix/bin/"
PATH=$prefix/bin:$PATH

AS=as09
LD=ld09
AR=ar09
OD=objdump09
OC=objcopy09
# the simulator, for running the manual's examples: this tree's
SIM=$top/sim6809/build/sim6809

# the sources are copied here so that file names in the results have no
# directory
cp "$tests"/src/* .

# run NAME COMMAND...: messages and exit status
run() {
	name=$1
	shift
	"$@" > "$name.err" 2>&1
	echo $? > "$name.rc"
}

# link NAME OPTION...: executable, -m/-M map, messages and exit status
# (the map's last line, the linker's own memory use, isn't compared)
link() {
	name=$1
	shift
	"$LD" "$@" -o "$name.out" > "$name.map.tmp" 2> "$name.err"
	echo $? > "$name.rc"
	sed '/^Total memory used: /d' "$name.map.tmp" > "$name.map"
	rm -f "$name.map.tmp"
}

# the assembler: object file, listing and symbol file
for f in crt0 modes regtest simcrt0 os9op; do
	run $f.as "$AS" -o $f.o -l $f.lst -s $f.sym $f.s
done
# * comments, in the first column: quiet (the run's messages are
# empty); and SETDP from its line on, every pass
run starcomm.as "$AS" -o starcomm.o -l starcomm.lst starcomm.s
rm -f starcomm.o
run setdp.as "$AS" -b setdp.bin -l setdp.lst setdp.s
# OS9's errors
run os9err.as "$AS" -o os9err.o os9err.s
rm -f os9err.o
# an unknown operation: an error, not a label and a comment
run opexp.as "$AS" -o opexp.o opexp.s
rm -f opexp.o
# bcc09's output, assembled as bcc09 runs as09 (-u: undefined symbols
# are imports), with a listing for main.s
run main.as "$AS" -u -o main.o -l main.lst main.s
for f in control ptr long directuse directdef; do
	run $f.as "$AS" -u -o $f.o $f.s
done

# the librarian: the member list only, since the member headers hold
# file dates; and objdump09 on the archive, which shows each member
run libtest.ar "$AR" rc libtest.a control.o ptr.o
"$AR" t libtest.a > libtest.t
"$OD" libtest.a > libtest.a.dump 2>&1
# ar09's operations: the member list after each (adding at a position,
# appending, deleting, and moving: before the first, after another, to
# the end, one already last, several, and in a one-member archive, which
# once looped without end), and extraction, which must give back the
# objects; each with a time and size limit, in case of such a loop
(
	ulimit -f 4096
	ar() { timeout 10 "$AR" "$@" 2>&1; }
	list() { echo "$1: $(ar t arops.a | tr '\n' ' ')"; }
	rm -f arops.a arone.a
	ar rc arops.a main.o ptr.o;		list "rc main ptr"
	ar ra main.o arops.a control.o;		list "ra main control"
	ar rb main.o arops.a crt0.o;		list "rb main crt0"
	ar d arops.a crt0.o;			list "d crt0"
	ar q arops.a crt0.o;			list "q crt0"
	ar mb main.o arops.a crt0.o;		list "mb main crt0"
	ar ma control.o arops.a crt0.o;		list "ma control crt0"
	ar m arops.a main.o;			list "m main"
	ar m arops.a main.o;			list "m main (already last)"
	ar mb ptr.o arops.a main.o crt0.o;	list "mb ptr main crt0"
	ar rc arone.a main.o
	ar m arone.a main.o
	echo "one member, m: $(ar t arone.a | tr '\n' ' ')"
	# s: accepted (no symbol table: ld09 needs none); alone, only that
	# the archive is there
	ar rcs arone.a ptr.o
	echo "rcs ptr: $(ar t arone.a | tr '\n' ' ')"
	ar s arone.a; echo "s arone.a: status $?"
	ar s nosuch.a > /dev/null; echo "s nosuch.a: status $?"
	mkdir arx && cd arx && ar x ../arops.a
	for f in main.o control.o ptr.o crt0.o; do
		cmp -s $f ../$f && echo "x $f: the same" || echo "x $f: DIFFERS"
	done
	cd .. && rm -rf arx arops.a arone.a
	# a name longer than a member's 15 characters, from a directory:
	# truncated, keeping its ".o" (the check read the path's characters
	# at the base name's length)
	mkdir arsub && cp main.o arsub/averyveryverylongname.o
	ar rc arlong.a arsub/averyveryverylongname.o | sed 's|^.*/ar09: |ar09: |'
	echo "long name: $(ar t arlong.a | tr '\n' ' ')"
	rm -rf arsub arlong.a
) > arops.result 2>&1

# as09 can't write its listing (a full device): an error, not ignored
if [ -w /dev/full ]; then
	"$AS" -o aswrite.o -l /dev/full modes.s > aswrite.err 2>&1
	echo $? > aswrite.rc
	rm -f aswrite.o
fi

# as09 takes a source file name of any length (it stopped at 64
# characters): simcrt0.s in a directory with a name of 240 characters
# must give the object it does here
"$AS" -o simcrt0-path.o simcrt0.s > /dev/null 2>&1
long=$(printf 'd%.0s' $(seq 1 240))
mkdir $long
cp simcrt0.s $long/
if "$AS" -o $long/simcrt0.o $long/simcrt0.s > /dev/null 2>&1 &&
   cmp -s simcrt0-path.o $long/simcrt0.o; then
	echo "ok   as09 assembles a file of a 250-character name"
else
	echo "DIFF as09 with a file of a 250-character name"
fi > pathlen.result
rm -rf $long
rm -f simcrt0-path.o

# the linker: the test program, from objects and from the library, with
# maps; stripped; headerless; with separate data; at address 0 (for
# OS-9)
link prog	-m -M -T0x1000 crt0.o main.o control.o ptr.o
link prog-lib	-m -M -T0x1000 -L. crt0.o main.o -ltest
link prog-s	-s -T0x1000 crt0.o main.o control.o ptr.o
link prog-d	-d -T0x1000 crt0.o main.o control.o ptr.o
link prog-D	-m -M -T0x1000 -D0x4000 crt0.o main.o control.o ptr.o
link prog-L	-m -M -T0x4000 -D0x1000 crt0.o main.o control.o ptr.o
link prog-0	-T0 crt0.o main.o control.o ptr.o
# a module without main: ld09 only loads the modules that something
# refers to
link nomain	-T0x1000 control.o
# a symbol a library member defines again: no warning if the member
# isn't linked (a program's own version of a library function); a
# warning if something else needs the member
for f in redefmain redefboth redeflib; do
	"$AS" -o $f.o $f.s > /dev/null 2>&1
done
"$AR" rc libredef.a redeflib.o
link redef-quiet	-m -T1000 redefmain.o -L. -lredef
link redef-both	-m -T1000 redefboth.o -L. -lredef
rm -f redefmain.o redefboth.o redeflib.o libredef.a
# a common block that a library member has too: not a reason to link
# the member (it was, for bcc09's scanfp.o's __opreg, into FLEX programs
# with files); a member that is linked for something else, and its
# common block the same as the program's; and an import that only the
# member's common block satisfies, which links it
for f in commmain commneed commref commlib; do
	"$AS" -o $f.o $f.s > /dev/null 2>&1
done
"$AR" rc libcomm.a commlib.o
link comm-quiet	-m -M -T1000 commmain.o -L. -lcomm
link comm-need	-m -M -T1000 commneed.o -L. -lcomm
link comm-ref	-m -M -T1000 commref.o -L. -lcomm
# an import under another counter than the member's common block (a bare
# import's counter is only what its module assumed): the common block
# wins, with a warning naming both counters, read first or last (with
# the import first, the symbol was undefined)
"$AS" -o commseg.o commseg.s > /dev/null 2>&1
link comm-seg	-m -M -T1000 -L. -lcomm commseg.o
link comm-seg2	-m -M -T1000 commseg.o -L. -lcomm
rm -f commmain.o commneed.o commref.o commlib.o commseg.o libcomm.a
# an import under another counter than its definition (impuse.s,
# impdef.s), and of an EQU constant: the definitions win, either order,
# with a warning for the variable (ld01's rule; before, with the import
# first, the symbol was undefined)
for f in impuse impdef; do
	"$AS" -o $f.o $f.s > /dev/null 2>&1
done
link imp-ab	-m -M -T1000 impuse.o impdef.o
link imp-ba	-m -M -T1000 impdef.o impuse.o
rm -f impuse.o impdef.o
# a variable a module imports in the direct page (C's extern __direct),
# which another defines elsewhere: an error, whichever is read first
link direct-ud	-T1000 directuse.o directdef.o
link direct-du	-T1000 directdef.o directuse.o
rm -f directuse.o directdef.o direct-ud.out direct-du.out
if cmp -s prog.out prog-lib.out; then
	echo "ok   prog-lib.out is the same as prog.out"
else
	echo "DIFF prog-lib.out and prog.out"
fi > prog-lib.result
rm -f libtest.a

# linker scripts (ld09 -S), with the scripts and sources in
# tests/scripts (copied here, so messages name them without a path):
# ld01's tests, from mc6801-tools, for the 6809
for f in "$tests"/scripts/*; do
	cp "$f" .
done
for f in segs helper usesym page romcrt romvec romstart vectors noload \
	 mainent fullpage fullpage2; do
	"$AS" -o $f.o $f.s > /dev/null 2>&1 || echo "$f.s doesn't assemble"
done > scripts-as.result
link custom	-m -M -S custom.ld usesym.o segs.o helper.o
link custom-A	-m -M -S custom.ld -A __heap_top=0x6000 -A extra=7 \
		usesym.o segs.o helper.o
"$OD" -n custom.out > custom.nm	# __heap_top: a long script symbol
link orphan	-m -M -S orphan.ld segs.o helper.o
link orphan-Z	-Z -S orphan.ld segs.o helper.o
link orphan2	-m -M -S orphan2.ld segs.o helper.o
for f in syntax undef overlap range both settle entry unknown; do
	link err-$f -S err-$f.ld segs.o helper.o
done
link err-onepage -S err-onepage.ld page.o
# a ONEPAGE that its contents fill to the end of the page stays there
# ($1080 to $10FF); a byte more, and it moves to the next one
link fullpage	-M -S fullpage.ld fullpage.o
link fullpage2	-M -S fullpage.ld fullpage2.o
# a definition in counter 15 is where it is (dev86's "15 means any
# segment" made it the importer's), in either order; an 8-bit
# PC-relative offset out of range is an error; an empty section doesn't
# decide the a.out's text; fill at the end of the data is data; a symbol
# used before it is assigned settles; an ASSERT in a ONEPAGE that moves
# is checked where it ends up; -d -i writes the code, its padding, then
# the data; -D0 is an address; -T takes hexadecimal only; a library
# member that only imports __end (which ld09 provides) isn't linked; and
# KEEP(*(COMMON)) keeps only modules with common blocks
for f in l15def l15use pcr plain dpmain dpdata endimp1 endimp2 endmain; do
	"$AS" -o $f.o $f.s > /dev/null 2>&1 || echo "$f.s doesn't assemble"
done >> scripts-as.result
link l15		-M -T1000 l15use.o l15def.o
link l15r		-M -T1000 l15def.o l15use.o
"$OD" -n l15.out | grep -w last > l15.nm
"$OD" -n l15r.out | grep -w last > l15r.nm
link pcr-far	-T1000 -D8000 pcr.o
link pcr-near	-T1000 -D1040 pcr.o
link emptysec	-M -S emptysec.ld plain.o
link fillend	-M -S fillend.ld plain.o
link fwdref	-M -S fwdref.ld plain.o
link dpassert	-M -S dpassert.ld dpmain.o dpdata.o
link di		-d -i -T1000 plain.o
link d0		-M -T1000 -D0 plain.o
link tbad	-Tzz plain.o
rm -f endlib.a
"$AR" rc endlib.a endimp1.o endimp2.o > /dev/null 2>&1
link endimp	-m -M endmain.o endlib.a
link keepcom	-m -M -S keepcom.ld endmain.o endlib.a
rm -f endlib.a
# a symbol the script (or -A) assigns satisfies an import: the module
# that defines it too isn't linked for it, from a library or named on
# the command line; one linked for another symbol is an error
for f in asgmain asgmain2 asgdef; do
	"$AS" -o $f.o $f.s > /dev/null 2>&1 || echo "$f.s doesn't assemble"
done >> scripts-as.result
rm -f asglib.a
"$AR" rc asglib.a asgdef.o > /dev/null 2>&1
link asg-lib	-m -M -S asg.ld asgmain.o asglib.a
link asg-obj	-m -S asg.ld asgmain.o asgdef.o
link asg-A	-m -T1000 -A value=0x4000 asgmain.o asglib.a
"$OD" -n asg-lib.out | grep -w value > asg-lib.nm
link err-asg	-S asg.ld asgmain2.o asglib.a
rm -f asglib.a asgmain.o asgmain2.o asgdef.o

# a ROM: MEMORY, AT>, NOLOAD, KEEP, FILL, BYTE, WORD, ASSERT, INCLUDE,
# the __name_load symbols, and S-record and Intel hex output; and ld09(1)'s
# example
link rom	-m -M -S rom.ld romcrt.o romvec.o segs.o helper.o
link rom-srec	-S rom-srec.ld romcrt.o romvec.o segs.o helper.o
link rom-ihex	-S rom-ihex.ld romcrt.o romvec.o segs.o helper.o
link example	-m -M -S example.ld romstart.o vectors.o
sed -n '/^ENTRY(reset)/,/^}/p' example.ld > example.script
{ sed -n '/^ENTRY(reset)/,/^}/p' "$top/doc/man/ld09.1" | sed 's/\\-/-/g' |
	cmp -s - example.script &&
	echo "ok   example.ld is ld09(1)'s example" ||
	echo "DIFF example.ld and ld09(1)'s example"
} > example.result
rm -f example.script
link bss	-m -M -S bss.ld segs.o helper.o
link err-assert	-S rom-nokeep.ld romcrt.o romvec.o segs.o helper.o
for f in at-aout region noregion lmaoverlap; do
	link err-$f -S err-$f.ld segs.o helper.o
done

# initialized data in a NOLOAD section, which isn't written, is an
# error (once for each module and counter); reserved space isn't, and
# BYTE or WORD there is a script error
link err-noload	-S err-noload.ld noload.o
link noload-ok	-m -M -S noload-ok.ld noload.o
link err-noload-byte	-S err-noload-byte.ld noload.o

# EXCLUDE_FILE: the ROM with the vector table's section after .text,
# which excludes it, gives the same output as rom.ld; input that a
# section excludes and nothing else takes is an orphan, placed after a
# section that takes all files; and two syntax errors
link rom-excl	-m -M -S rom-excl.ld romcrt.o romvec.o segs.o helper.o
if cmp -s rom.out rom-excl.out; then
	echo "ok   rom-excl.out is the same as rom.out"
else
	echo "DIFF rom-excl.out and rom.out"
fi > excl.result
link excl-orphan	-m -M -S excl-orphan.ld segs.o helper.o
for f in excl1 excl2; do
	link err-$f -S err-$f.ld segs.o helper.o
done

# no ENTRY: _main
link mainent	-m -M mainent.o

# the default script, as -P prints it, and linking with it: the output
# must be the same as without a script, with or without the options it
# was printed for
"$LD" -P > default.ld 2> default.err
echo $? > default.rc
"$LD" -P -S custom.ld > p-and-s.out 2> p-and-s.err
echo $? > p-and-s.rc
roundtrip() {
	rt=rt-$1	# (link() uses $name)
	shift
	link "$rt" "$@" $objs
	"$LD" -P "$@" > "$rt-P.ld"
	link "$rt-P" -S "$rt-P.ld" "$@" $objs
	link "$rt-Ponly" -S "$rt-P.ld" $flags $objs
	for v in P Ponly; do
		if cmp -s "$rt.out" "$rt-$v.out" &&
		   cmp -s "$rt.map" "$rt-$v.map" &&
		   cmp -s "$rt.rc" "$rt-$v.rc"; then
			echo "ok   $rt-$v"
		else
			echo "DIFF $rt-$v"
		fi
		rm -f "$rt-$v.out" "$rt-$v.map" "$rt-$v.err" "$rt-$v.rc"
	done >> roundtrip.result
	rm -f "$rt.out" "$rt.map" "$rt.err" "$rt.rc" "$rt-P.ld"
}
rm -f roundtrip.result
objs="segs.o helper.o" flags="-m -M"
roundtrip segs -m -M -T0
roundtrip segs-TD -m -M -T1000 -D8000
flags="-m -M -i"
roundtrip segs-i -m -M -i -T1000
flags="-m -M"
roundtrip segs-H -m -M -Te000 -H100
flags="-d"
roundtrip segs-d -d -Te000
flags="-m -M"
roundtrip segs-odd -m -M -T1001 -D8003
objs="page.o"
roundtrip page -m -M -T0
objs="crt0.o main.o control.o ptr.o"
roundtrip prog -m -M -T1000

# objdump09 (and nm09 and size09, which are the same program) on
# object files and executables
for f in crt0 modes main long; do
	"$OD" $f.o > $f.o.dump 2>&1
done
for f in prog prog-s prog-D; do
	"$OD" $f.out > $f.dump 2>&1
done
"$OD" -n prog.out > prog.nm 2>&1
"$OD" -n main.o > main.o.nm 2>&1

# objdump09 -d: object modules (relocated operands by name, data in
# code) and an executable (labels, calls and branches by name)
run disasm.as "$AS" -o disasm.o -l disasm.lst disasm.s
"$AS" -u -o directuse.o directuse.s	# (__direct: "<name")
for f in disasm modes crt0 main long directuse; do
	"$OD" -d $f.o | sed -n '/^DISASSEMBLY/,$p' > $f.dis
done
rm -f directuse.o
"$OD" -d prog.out | sed -n '/^DISASSEMBLY/,$p' > prog.dis

# its decoding (sim6809's) must match as09's: every instruction in every
# addressing mode (sim6809's generated len_ops program), at the addresses
# and with the mnemonics in as09's listing; and the disassembly, assembled
# again, must give the same bytes
python3 -I "$top/sim6809/tests/gen_len_ops.py" > allops.s
"$AS" -o allops.o -l allops.lst allops.s > /dev/null 2>&1
awk '$NF == "LEN_BEGIN" { on = 1; next } $NF == "LEN_END" { on = 0 }
	on && /^[0-9][0-9][0-9][0-9][0-9] [0-9A-F][0-9A-F][0-9A-F][0-9A-F] / {
		n = split(substr($0, 25), s, "\t")
		if (n >= 2) print substr($0, 7, 4), toupper(s[2]) }' \
	allops.lst > allops.as
begin=$(awk '$NF == "LEN_BEGIN" { print tolower($2) }' allops.lst)
end=$(awk '$NF == "LEN_END" { print tolower($2) }' allops.lst)
"$OD" -d allops.o | sed -n '/^DISASSEMBLY/,$p' > allops.dis
awk -v b="$begin" -v e="$end" '/^[0-9a-f][0-9a-f][0-9a-f][0-9a-f]  / {
		a = substr($0, 1, 4)
		if (a == b) on = 1
		if (a == e) on = 0
		m = substr($0, 32, 6); sub(/ +$/, "", m)
		if (on) print toupper(a), toupper(m) }' allops.dis > allops.od
# (the program starts with ORG $1000: ,PCR to an address needs it)
awk 'BEGIN { print "\tORG\t$1000" }
	/^[0-9a-f][0-9a-f][0-9a-f][0-9a-f]  / && NR > 3 {
		print "\t" substr($0, 32, 6) "\t" substr($0, 39) }' \
	allops.dis > allops2.s
"$AS" -o allops2.o allops2.s > allops2.err 2>&1
"$OD" allops.o | sed -n '/^BYTECODE/,/^$/p' > allops.bc
"$OD" allops2.o | sed -n '/^BYTECODE/,/^$/p' > allops2.bc
{
	echo "$(wc -l < allops.as) instructions"
	diff allops.as allops.od
	cat allops2.err
	if cmp -s allops.bc allops2.bc; then
		echo "assembled again: the same bytes"
	else
		echo "assembled again: different bytes"
	fi
} > od-allops.result
rm -f allops.s allops.o allops.lst allops.as allops.od allops.dis \
	allops2.s allops2.o allops2.err allops.bc allops2.bc

# objcopy09: each output format, and separate data (-D), with the load
# addresses given
for f in binary srec ihex decb ddos cas wav flex; do
	run prog-$f.oc "$OC" -O $f -n PROG -T 0x1000 prog.out prog.$f
done
run prog-p.oc "$OC" -O binary -p -T 0x1000 -D 0x4000 prog-D.out \
	prog-p.binary
run prog-D.oc "$OC" -O decb -T 0x1000 -D 0x4000 prog-D.out prog-D.decb
run prog-Dsrec.oc "$OC" -O srec -n PROG -T 0x1000 -D 0x4000 prog-D.out \
	prog-D.srec
# without them, objcopy09 finds them from __btext and __bdata, which
# ld09 always writes: this must be the same as prog.srec
run prog-noT.oc "$OC" -O srec -n PROG prog.out prog-noT.srec
run prog-os9.oc "$OC" -O os9 -n Prog -d 0x200 -v 1 prog-0.out prog.os9
run prog-os9r.oc "$OC" -O os9 -n Prog -d 0x200 -r prog-0.out prog-r.os9
# the edition after the name: 1 unless -e gives another (0 to 255)
run prog-os9e.oc "$OC" -O os9 -n Prog -d 0x200 -e 5 prog-0.out prog-e.os9
run prog-os9e256.oc "$OC" -O os9 -n Prog -e 256 prog-0.out prog-e256.os9
# objcopy09: an OS-9 module without -d (1K of stack and heap; and
# prog-0.out's data isn't at 0, a warning); errors: a bad format name;
# an address that doesn't fit in 16 bits
run os9-nodata.oc "$OC" -O os9 -n Prog prog-0.out nodata.os9
run badformat.oc "$OC" -O nosuch prog.out bad.out
run badaddr.oc "$OC" -T 0x10000 prog.out bad.out
rm -f nodata.os9 bad.out
# objcopy09: the data below the code (prog-L.out, -T0x4000 -D0x1000):
# S-records and DECB, a block each; and with -p, the formats of one
# block (binary, cas, ddos) hold one image from the data's address, the
# gap zeros; without -p, cas refuses; and code and data that overlap
run prog-Lsrec.oc "$OC" -O srec -n PROG prog-L.out prog-L.srec
run prog-Ldecb.oc "$OC" -O decb prog-L.out prog-L.decb
run prog-Lp.oc "$OC" -O binary -p prog-L.out prog-Lp.binary
run prog-Lcas.oc "$OC" -O cas -p -n PROG prog-L.out prog-L.cas
run prog-Lddos.oc "$OC" -O ddos -p prog-L.out prog-L.ddos
run prog-Lnop.oc "$OC" -O cas -n PROG prog-L.out bad.out
run overlap.oc "$OC" -O binary -p -T 0x1000 -D 0x1004 prog-D.out bad.out
rm -f bad.out
# objcopy09, what a review found (fixed): data linked just after the
# code (-D at __etext, where ld09 pads the code to 16 bytes) is one block
# at its address, not after the padding (decb, flex, srec, binary -p);
# data that follows the code moves with it (-T); -T 0 is an address;
# code alone linked with -D is one block (cas, decb); an OS-9 module's
# entry is its offset in the code wherever it was linked; and errors: an
# empty module name, the code past $FFFF, and the directory left out of
# the default name
run ocdata.as "$AS" -o ocdata.o ocdata.s
run occode.as "$AS" -o occode.o occode.s
"$LD" -T3000 -D300C -o ocdata.out ocdata.o > /dev/null 2>&1
for f in decb flex srec; do
	run ocdata-$f.oc "$OC" -O $f -n D ocdata.out ocdata.$f
done
run ocdata-p.oc "$OC" -O binary -p ocdata.out ocdata.binary
run ocmove.oc "$OC" -O srec -n M -T 0x1000 ocdata.out ocmove.srec
run oczero.oc "$OC" -O srec -n Z -T 0 ocdata.out oczero.srec
"$LD" -T3000 -D6000 -o occode.out occode.o > /dev/null 2>&1
run occode-cas.oc "$OC" -O cas -n C occode.out occode.cas
run occode-decb.oc "$OC" -O decb occode.out occode.decb
"$LD" -T100 -i -o ocexec.out occode.o > /dev/null 2>&1
run ocexec.oc "$OC" -O os9 -n prog ocexec.out ocexec.os9
run ocnoname.oc "$OC" -O os9 -n "" ocexec.out bad.out
run ocwrap.oc "$OC" -O srec -T 0xFFF8 ocdata.out bad.out
mkdir -p ocsub
run ocdir.oc "$OC" -O srec ocdata.out ocsub/name.srec
mv ocsub/name.srec ocdir.srec
rm -rf ocsub bad.out ocdata.o occode.o ocdata.out occode.out ocexec.out

# the user's manual's examples (tests/manual), built as the manual shows;
# their results are named manual-*; and each example file must appear,
# word for word, in doc/manual.md
mkdir manual
(
	cd manual || exit 1
	cp "$tests"/manual/* .
	for f in hello main print newline reset vectors romprog os9hello \
		 flexhello; do
		"$AS" -o $f.o $f.s > $f.as.err 2>&1
		echo $? > $f.as.rc
	done
	"$LD" -T3000 -o hello hello.o > hello.ld.err 2>&1
	"$OC" -O cas -n HELLO hello hello.cas > hello.oc.err 2>&1
	"$OC" -O decb hello HELLO.BIN >> hello.oc.err 2>&1
	"$OD" -d hello | sed -n '/^DISASSEMBLY/,$p' > hello.dis
	"$AR" rc libio.a print.o newline.o > ar.err 2>&1
	"$LD" -T3000 -m -o prog main.o -L. -lio > prog.map 2>&1
	echo $? > prog.rc
	"$LD" -S rom.ld -M -o rom.s19 reset.o romprog.o vectors.o 2>&1 |
		sed '/^Total memory used: /d' > rom.map
	"$LD" -i -o os9hello os9hello.o > os9hello.ld.err 2>&1
	"$OC" -O os9 -n hello os9hello hello.mod > os9hello.oc.err 2>&1
	"$LD" -TC100 -o flexhello flexhello.o > flexhello.ld.err 2>&1
	"$OC" -O flex flexhello HELLO.CMD > flexhello.oc.err 2>&1
	# and run, on sim6809: the ROM program from its reset vector, the
	# OS-9 command as a module, the FLEX command (the Color Computer
	# ones need BASIC's ROM: they were run in XRoar)
	"$SIM" --rom 0xE000 --reset rom.s19 > rom.run 2>&1
	echo $? > rom.run.rc
	"$SIM" --os9 hello.mod > os9hello.run 2>&1
	echo $? > os9hello.run.rc
	"$SIM" --flex HELLO.CMD > flexhello.run 2>&1
	echo $? > flexhello.run.rc
	rm -f *.o libio.a
	for f in "$tests"/manual/*; do
		rm -f "$(basename "$f")"
	done
)
for f in manual/*; do
	mv "$f" "manual-$(basename "$f")"
done
rmdir manual
for f in "$tests"/manual/*; do
	if python3 -I - "$top/doc/manual.md" "$f" <<'PY'
import sys
sys.exit(0 if open(sys.argv[2]).read() in open(sys.argv[1]).read() else 1)
PY
	then
		echo "ok   $(basename "$f") is in doc/manual.md"
	else
		echo "DIFF $(basename "$f") isn't in doc/manual.md"
	fi
done > manual-insync.result
# and the link map and module list it quotes: the ROM's regions and
# sections, and the library link's modules; and hello's disassembly
python3 -I - "$top/doc/manual.md" manual-rom.map manual-prog.map manual-rom.run \
	manual-hello.dis >> manual-insync.result <<'PY'
import sys
m = open(sys.argv[1]).read()
rom = open(sys.argv[2]).read().split('\n\n               ')[0]
prog = open(sys.argv[3]).read().strip()
run = open(sys.argv[4]).read().strip()
dis = open(sys.argv[5]).read().strip()
for name, text in (("rom.map's layout", rom), ("prog.map", prog),
                   ("rom.run's output", run), ("hello.dis", dis)):
    print(("ok   %s is in doc/manual.md" if text in m
           else "DIFF %s isn't in doc/manual.md") % name)
PY

# the copied sources aren't results
for f in "$tests"/src/*; do
	rm -f "$(basename "$f")"
done
for f in "$tests"/scripts/*; do
	rm -f "$(basename "$f")"
done
for f in segs helper usesym page romcrt romvec romstart vectors noload \
	 mainent fullpage fullpage2; do
	rm -f $f.o
done
rm -rf "$prefix"

if [ $update = 1 ]; then
	rm -rf "$ref"
	mkdir -p "$ref"
	cp -p "$out"/* "$ref"/
	echo "updated $(ls "$ref" | wc -l) reference files"
	exit 0
fi

failed=0
for f in "$ref"/*; do
	name=$(basename "$f")
	if [ ! -f "$out/$name" ]; then
		echo "MISSING $name"
		failed=$((failed + 1))
	elif ! cmp -s "$f" "$out/$name"; then
		echo "FAIL    $name"
		failed=$((failed + 1))
	fi
done
for f in "$out"/*; do
	name=$(basename "$f")
	if [ ! -f "$ref/$name" ]; then
		echo "NEW     $name (not in ref/)"
		failed=$((failed + 1))
	fi
done

total=$(ls "$ref" | wc -l)
if [ $failed = 0 ]; then
	echo "all $total test files match"
	exit 0
fi
echo "$failed of $total test files differ (outputs are in $out)"
exit 1
