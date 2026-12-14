#!/usr/bin/env bash
# legacy_left.sh - what is left in src/legacy/: each folder's scripts and lines, and under it each script with its lines and
# every script outside src/legacy/ that names it, by its class or its path. Information: nothing fails on it.
#
#   scripts/legacy_left.sh            every script and who names it
#   scripts/legacy_left.sh --short    the folders' counts alone
cd "$(dirname "$0")/.." || exit 2
[ -d src/legacy ] || { echo "src/legacy: gone"; exit 0; }
all=$(find src/legacy -name '*.gd')
[ -n "$all" ] || { echo "src/legacy: no script left"; exit 0; }
echo "src/legacy: $(wc -l <<< "$all") scripts, $(tr '\n' '\0' <<< "$all" | xargs -0 cat | wc -l) lines"
for d in src/legacy/*/; do
	files=$(find "$d" -name '*.gd')
	[ -n "$files" ] || continue
	echo "${d%/}: $(wc -l <<< "$files") scripts, $(tr '\n' '\0' <<< "$files" | xargs -0 cat | wc -l) lines"
	[ "$1" = "--short" ] && continue
	while read -r lines f; do
		name=$(sed -n 's/^class_name \([A-Za-z0-9_]*\).*/\1/p' "$f" | head -1)
		want="$f"; [ -n "$name" ] && want="\\b$name\\b|$f"
		by=$(grep -rlE --include='*.gd' --include='*.tscn' "$want" src --exclude-dir=legacy | sort | sed 's#^src/##' | paste -sd' ')
		printf '  %5d  %s%s\n' "$lines" "$(basename "$f")" "${by:+  <- $by}"
	done < <(tr '\n' '\0' <<< "$files" | xargs -0 wc -l | grep -v ' total$' | sort -rn)
done
