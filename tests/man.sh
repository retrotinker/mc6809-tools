#!/bin/sh
#
# Checks of the man pages in doc/man (make check runs it after run.sh):
# each must format with no warnings from "groff -man -ww" (skipped
# without groff), and must name every option its program takes (skipped
# without python3): the programs have no --help to list them, so the
# lists are here, from their sources (as/as.c, ld/ld.c, ar/ar.c,
# ld/objdump86.c, ld/objcopy.c): add an option to one of those, and it
# must be added here and to the page.  An option counts
# if the page has it as a whole word, written \- in roff; ar09's keys
# (letters) if a line of the page starts with .B or .BR and has the
# letter as a word.

top=$(cd "$(dirname "$0")/.." && pwd)
man=$top/doc/man

opts_as09="-o -b -l -m -s -n -g -u -w -k -t -v"
opts_ld09="-o -T -D -H -i -S -A -P -Z -l -L -C -O -s -y -d -m -M -t -r -v"
keys_ar09="r q d x t p m a b i c u o s v l"
opts_objdump09="-n -s -o -d"
opts_objcopy09="-O -n -T -D -p -v -d -r -e"

failed=0
for p in as09 ld09 ar09 objdump09 objcopy09 nm09 size09; do
	page=$man/$p.1
	if [ ! -f "$page" ]; then
		echo "FAIL man/$p: no doc/man/$p.1"
		failed=$((failed + 1))
		continue
	fi
	case $p in
	nm09|size09)		# (.so links to objdump09.1)
		if [ "$(cat "$page")" != ".so man1/objdump09.1" ]; then
			echo "FAIL man/$p: not a link to objdump09.1"
			failed=$((failed + 1))
		else
			echo "ok   man/$p"
		fi
		continue ;;
	esac
	if command -v groff > /dev/null 2>&1; then
		warn=$(groff -man -ww -z "$page" 2>&1)
		if [ -n "$warn" ]; then
			echo "FAIL man/$p: groff warnings"
			echo "$warn"
			failed=$((failed + 1))
			continue
		fi
	fi
	if command -v python3 > /dev/null 2>&1; then
		v=$(echo "$p" | tr - _)
		eval "opts=\$opts_$v; keys=\$keys_$v"
		missing=$(python3 -I - "$page" "$opts" "$keys" <<'PY'
import re, sys
page = open(sys.argv[1]).read()
for o in sys.argv[2].split():
    roff = re.escape(o.replace("-", "\\-"))
    if not re.search(r"(^|[^-A-Za-z0-9\\])" + roff + r"($|[^-A-Za-z0-9\\])",
                     page, re.M):
        print(o, end=" ")
for k in sys.argv[3].split():
    if not re.search(r'^\.BR? (.*[ "])?' + k + r'([ ",]|$)', page, re.M):
        print(k, end=" ")
PY
)
		if [ -n "$missing" ]; then
			echo "FAIL man/$p: not in the page: $missing"
			failed=$((failed + 1))
			continue
		fi
	fi
	echo "ok   man/$p"
done
# and each page's header names the version the Makefile builds
version=$(sed -n 's/^VERSION=//p' "$top/Makefile")
for page in "$man"/*.1 "$top"/sim6809/docs/man/*.1; do
	case $(head -1 "$page") in
	".so "*) ;;
	*"\"mc6809-tools $version\""*) ;;
	*)	echo "FAIL man/$(basename "$page" .1): not version $version"
		failed=$((failed + 1)) ;;
	esac
done
command -v groff > /dev/null 2>&1 ||
	echo "(groff isn't here: the pages weren't formatted)"
command -v python3 > /dev/null 2>&1 ||
	echo "(python3 isn't here: the options weren't looked for)"
exit $failed
