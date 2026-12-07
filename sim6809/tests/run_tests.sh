#!/usr/bin/env bash
# sim6809 test runner.
#   run_tests.sh sim    the simulator's self-tests (tests/*.asm)
#   run_tests.sh man    the man pages in docs/man
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
TOP=$(cd "$ROOT/.." && pwd)
BUILD=$ROOT/build
# the tests are assembled, linked and converted with mc6809-tools' own
# programs: this tree's, unless AS09=, LD09= and OBJCOPY09= name others
AS09=${AS09:-$TOP/as/as09}
LD09=${LD09:-$TOP/ld/ld09}
OBJCOPY09=${OBJCOPY09:-$TOP/ld/objcopy09}
SIM=$BUILD/sim6809
OUT=$BUILD/tests

pass=0
fail=0
mkdir -p "$OUT"

ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL $1: $2"; }

# build ASM ($1) as $2 (a path without extension), of kind $3: plain (an
# S-record file, linked at $1000, where the harness is), flex (a .CMD,
# linked at $0100) or os9 (a module: data at 0, -i, and objcopy09's
# options from the "; OS9ARGS:" line); the listing is $2.lst.  as09 runs
# in the source's directory, where INCLUDE finds harness.inc.
build() {
    local src=$1 out=$2 kind=$3
    (cd "$(dirname "$src")" && "$AS09" -o "$out.o" -l "$out.lst" \
        "$(basename "$src")") >"$out.err" 2>&1 || return 1
    case $kind in
    plain)
        # (len_ops.asm is absolute, at $1000 already: no -T)
        if grep -q '^	ORG	' "$src"; then
            "$LD09" -o "$out.out" "$out.o" >>"$out.err" 2>&1
        else
            "$LD09" -T1000 -o "$out.out" "$out.o" >>"$out.err" 2>&1
        fi && "$OBJCOPY09" -O srec "$out.out" "$out.s19" >>"$out.err" 2>&1 ;;
    flex)
        "$LD09" -T100 -o "$out.out" "$out.o" >>"$out.err" 2>&1 &&
            "$OBJCOPY09" -O flex "$out.out" "$out.cmd" >>"$out.err" 2>&1 ;;
    os9)
        # shellcheck disable=SC2046
        "$LD09" -i -o "$out.out" "$out.o" >>"$out.err" 2>&1 &&
            "$OBJCOPY09" -O os9 $(sed -n 's/^; OS9ARGS: *//p' "$src") \
                "$out.out" "$out.mod" >>"$out.err" 2>&1 ;;
    esac
}

# compare actual file $2 with expected $3; name $1
check_diff() {
    if diff -u "$3" "$2" >"$2.diff" 2>&1; then
        return 0
    fi
    bad "$1" "output differs (see $2.diff)"
    head -20 "$2.diff"
    return 1
}

# (address, bytes) of each instruction from LEN_BEGIN up to LEN_END, from
# a sim6809 -t trace ($1 = trace), or from an as09 listing (as_pairs: the
# line number, the address, then the bytes, in fields, before the tab)
len_pairs() {
    awk -v b="$2" -v e="$3" '$1 ~ /^[0-9A-F][0-9A-F][0-9A-F][0-9A-F]$/ &&
        $2 ~ /^[0-9A-F]+$/ && $1 >= b && $1 < e { print $1, $2 }' "$1"
}
as_pairs() {
    awk -v b="$2" -v e="$3" '{
        split($0, part, "\t"); n = split(part[1], f, " ")
        if (n < 3 || f[2] !~ /^[0-9A-F][0-9A-F][0-9A-F][0-9A-F]$/) next
        bytes = ""
        for (i = 3; i <= n; i++) { t = f[i]; gsub(/>/, "", t); bytes = bytes t }
        if (bytes ~ /^[0-9A-F]+$/ && f[2] >= b && f[2] < e) print f[2], bytes
    }' "$1"
}

# (address, cycles) of each instruction from LEN_BEGIN up to LEN_END, from
# a sim6809 -t trace ($1 = trace; the difference between one line's CYC=
# and the next one's)
cyc_trace() {
    awk -v b="$2" -v e="$3" '$1 ~ /^[0-9A-F][0-9A-F][0-9A-F][0-9A-F]$/ &&
        match($0, /CYC=[0-9]+$/) {
            c = substr($0, RSTART + 4) + 0
            if (have && a >= b && a < e) print a, c - prev
            a = $1; prev = c; have = 1
        }' "$1"
}

# sim test: build, run, compare stdout+rc with .out.  Optional first-line
# "; SIMARGS: ..." passes extra simulator options.  os9_*.asm files are OS-9
# modules, run with --os9; flex_*.asm FLEX commands, run with --flex.  A
# file whose listing has LEN_BEGIN/LEN_END also gets the instruction checks:
# the trace's lengths against as09's listing, its cycles against
# len_ops.cyc (made by mkcycles.sh from lwasm's listing).
sim_one() {    # $1 = asm, $2 = expected .out
    local name base prog args kind b e
    name=sim/$(basename "$1" .asm)
    base=$OUT/$(basename "$1" .asm)
    args=$(sed -n '1s/^; SIMARGS: *//p' "$1")
    case $(basename "$1") in
    os9_*)  kind=os9; prog=$base.mod; args="--os9 $args" ;;
    flex_*) kind=flex; prog=$base.cmd; args="--flex $args" ;;
    *)      kind=plain; prog=$base.s19 ;;
    esac
    if ! build "$1" "$base" $kind; then
        bad "$name" "as09, ld09 or objcopy09 failed"; cat "$base.err"; return
    fi
    b=$(awk '$NF == "LEN_BEGIN" { print $2; exit }' "$base.lst")
    e=$(awk '$NF == "LEN_END" { print $2; exit }' "$base.lst")
    [ -n "$b" ] && args="$args -t"
    # shellcheck disable=SC2086
    "$SIM" $args "$prog" </dev/null >"$base.stdout" 2>"$base.stderr"
    echo "rc=$?" >>"$base.stdout"
    check_diff "$name" "$base.stdout" "$2" || return
    if [ -n "$b" ]; then
        as_pairs "$base.lst" "$b" "$e" >"$base.want"
        len_pairs "$base.stderr" "$b" "$e" >"$base.got"
        if [ ! -s "$base.want" ]; then bad "$name" "no instructions in listing range"; return; fi
        check_diff "$name (lengths)" "$base.got" "$base.want" || return
        echo "  $name: $(wc -l <"$base.want") instructions match the as09 listing"
        # the cycles, in order, against len_ops.cyc's (its "?"s left out)
        cyc_trace "$base.stderr" "$b" "$e" | awk '{ print $2 }' >"$base.cgot"
        grep -v '^#' "$ROOT/tests/len_ops.cyc" | cut -f1 >"$base.cwant"
        if [ "$(wc -l <"$base.cgot")" -ne "$(wc -l <"$base.cwant")" ]; then
            bad "$name (cycles)" "len_ops.cyc doesn't match the program: run mkcycles.sh"
            return
        fi
        paste "$base.cwant" "$base.cgot" | awk '$1 != "?" { print $1 }' >"$base.cw"
        paste "$base.cwant" "$base.cgot" | awk '$1 != "?" { print $2 }' >"$base.cg"
        check_diff "$name (cycles)" "$base.cg" "$base.cw" || return
        echo "  $name: $(wc -l <"$base.cw") instructions take the cycles in len_ops.cyc"
    fi
    ok
}

suite_sim() {
    local f
    for f in "$ROOT"/tests/*.asm; do
        [ -e "$f" ] || continue
        sim_one "$f" "${f%.asm}.out"
    done
    if python3 "$ROOT/tests/gen_len_ops.py" >"$OUT/len_ops.asm"; then
        sim_one "$OUT/len_ops.asm" "$ROOT/tests/len_ops.out"
    else
        bad sim/len_ops "generator failed"
    fi
}

# The man pages in docs/man: each must format without groff warnings, and
# must mention every option its program's --help lists.
suite_man() {
    local p warn missing
    for p in sim6809 srec2flex; do
        if [ ! -e "$ROOT/docs/man/$p.1" ]; then bad "man/$p" "no docs/man/$p.1"; continue; fi
        warn=$(groff -man -ww -z "$ROOT/docs/man/$p.1" 2>&1)
        [ -n "$warn" ] && { bad "man/$p" "groff warnings"; echo "$warn"; continue; }
        # each option, written \- in roff, as a whole word
        missing=$("$BUILD/$p" --help 2>&1 | python3 -I -c '
import re, sys
page = open(sys.argv[1]).read()
for o in re.findall(r"^ +(-[-a-z0-9]+)", sys.stdin.read(), re.M):
    roff = re.escape(o.replace("-", "\\-"))
    if not re.search(r"(^|[^-A-Za-z0-9\\])" + roff + r"($|[^-A-Za-z0-9\\])", page, re.M):
        print(o, end=" ")
' "$ROOT/docs/man/$p.1")
        [ -n "$missing" ] && { bad "man/$p" "options missing from the page:$missing"; continue; }
        ok
    done
}

case ${1:-} in
    sim)   suite_sim ;;
    man)   suite_man ;;
    *)     sed -n '2,4s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac

echo "${1}: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
