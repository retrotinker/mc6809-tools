#!/bin/sh
# mkmanual.sh - make doc/mc6809-tools-manual.pdf from doc/manual.md, with
# the manual pages (made Markdown by pandoc) as its appendix: pandoc and
# LaTeX (pdflatex)
doc=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT

# (the pages' sections aren't numbered, as the appendix isn't)
cat > "$work/unnumbered.lua" <<'LUA'
function Header(h)
  h.classes:insert('unnumbered')
  return h
end
LUA
cp "$doc/manual.md" "$work/manual.md"
for p in as09 ld09 ar09 objdump09 objcopy09; do
	printf '\n## %s(1) {.unnumbered}\n\n' "$p" >> "$work/manual.md"
	pandoc -f man -t markdown --shift-heading-level-by=2 \
		--lua-filter="$work/unnumbered.lua" \
		"$doc/man/$p.1" >> "$work/manual.md" || exit 1
done

cd "$work" &&
	pandoc manual.md -o manual.pdf --pdf-engine=pdflatex --tab-stop=8 \
		--top-level-division=chapter &&
	cp manual.pdf "$doc/mc6809-tools-manual.pdf"
