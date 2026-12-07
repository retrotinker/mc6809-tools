#!/bin/sh
# mkcycles.sh - make tests/len_ops.cyc, the cycles each instruction of
# gen_len_ops.py's program takes, in order, as lwasm (lwtools) lists them
# with PRAGMA c: the data sheet's counts, from an assembler that isn't
# this project's.  "?" where lwasm can't know the count (an indexed
# indirect's, or a taken long branch's, extra cycles).
#
# The sim suite checks sim6809's trace against this table, and the
# lengths against as09's listing; so this script first checks that lwasm
# and as09 encode every instruction alike (the same length and opcode
# bytes), without which the counts wouldn't apply.  Needs lwasm, python3
# and this tree's as09 (AS09= to name another); run it after changing
# gen_len_ops.py, and commit len_ops.cyc.
dir=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$dir/../.." && pwd)
AS09=${AS09:-$top/as/as09}
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT

python3 "$dir/gen_len_ops.py" > "$work/len_ops.asm" || exit 1
"$AS09" -o "$work/as09.o" -l "$work/as09.lst" "$work/len_ops.asm" \
	> "$work/as09.err" 2>&1 || { cat "$work/as09.err"; exit 1; }
# (lwasm: PRAGMA c for the cycles; no ENTRY, and END needs no operand)
sed -e 's/^\tENTRY\t.*/\tPRAGMA\t6809,c/' "$work/len_ops.asm" > "$work/lw.asm"
lwasm -9 -f srec --list="$work/lw.lst" -o "$work/lw.s19" "$work/lw.asm" \
	> "$work/lw.err" 2>&1 || { cat "$work/lw.err"; exit 1; }
python3 -I - "$work/as09.lst" "$work/lw.lst" > "$work/len_ops.cyc" <<'PY' &&
import re, sys
def instructions(path, pattern, hexes):
    out, on = [], False
    for line in open(path):
        line = line.rstrip("\n")
        if "LEN_BEGIN" in line:
            on = True
            continue
        if "LEN_END" in line:
            on = False
        m = re.match(pattern, line)
        if on and m:
            b = hexes(m)
            if b:
                out.append((b, " ".join(m.group("src").split()), m))
    return out
a = instructions(sys.argv[1],
                 r"^\d{5} [0-9A-F]{4} (?P<b>[ 0-9A-F>]*?)\s*\t(?P<src>.*)$",
                 lambda m: "".join(re.findall(r"[0-9A-F]+", m.group("b"))))
w = instructions(sys.argv[2],
                 r"^[0-9A-F]{4} (?P<b>[0-9A-F]+)\s+\(.*?\):\d+ (?P<c>\[[^\]]*\])?\s*(?P<src>.*)$",
                 lambda m: m.group("b"))
if len(a) != len(w):
    sys.exit("as09 and lwasm list %d and %d instructions" % (len(a), len(w)))
for (ab, asrc, _), (wb, wsrc, _) in zip(a, w):
    if len(ab) != len(wb) or ab[:4] != wb[:4] or asrc != wsrc:
        sys.exit("as09 and lwasm differ: %s %s, %s %s" % (ab, asrc, wb, wsrc))
print("# made by mkcycles.sh from lwasm's listing of gen_len_ops.py's program:")
print("# each instruction's cycles, in order (? where lwasm can't know them)")
for _, src, m in w:
    c = m.group("c")
    n = "?"
    if c and "?" not in c:
        n = str(sum(int(x) for x in c[1:-1].split("+")))
    print("%s\t%s" % (n, src))
PY
	cp "$work/len_ops.cyc" "$dir/len_ops.cyc" &&
	echo "len_ops.cyc: $(grep -vc '^#' "$dir/len_ops.cyc") instructions"
