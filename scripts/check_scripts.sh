#!/usr/bin/env bash
# check_scripts.sh - whether the scripts given load with the typing rules, each on its own in well under a second: a call of a
# method that is not there, a wrong type, a parse error. It says nothing of their callers (compile_check does).
#
#   scripts/check_scripts.sh [PATH...]     no paths: every .gd under src and tests that git status lists, deleted ones left out
#
# Says `ok PATH`, `left PATH` for one that names an autoload, or `FAIL PATH` with what its log says; exits 1 where one fails. Godot exits 0 either way, so the verdict is the
# log's. A script that names a class_name the editor scan has not registered yet fails until `check.sh --only parse` has run.
# Logs: ${GHOST_CHECK_OUT:-dist/check}/check_scripts/
cd "$(dirname "$0")/.." || exit 2
PATH="$PWD/scripts/no_dialogs:$PATH"
out="${GHOST_CHECK_OUT:-dist/check}/check_scripts"
mkdir -p "$out"
if [ $# -gt 0 ]; then paths=("$@"); else
	mapfile -t paths < <(git status --short --untracked-files=all -- src tests | sed 's/^...//; s/.* -> //' | grep '\.gd$' | sort -u)
fi
one() {
	p="$1"
	[ -f "$p" ] || exit 0
	log="$2/$(echo "$p" | tr '/' '_').log"
	res="res://$p"; [ "${p#/}" != "$p" ] && res="$p"
	nice -n 19 timeout 120 godot --headless --path . --log-file "$log.godot" --check-only --script "$res" > "$log" 2>&1
	# (an autoload is no name to a script checked alone: one whose only fault is naming one is left to compile_check)
	autoloads=$(sed -n '/^\[autoload\]/,/^\[[^a]/s/^\([A-Za-z_]*\)="\*.*/\1/p' project.godot | paste -sd'|')
	if grep -qE 'SCRIPT ERROR' "$log" && ! grep 'SCRIPT ERROR' "$log" | grep -qvE "Identifier not found: ($autoloads)\$"; then
		echo "left $p (names an autoload: compile_check holds it)"
	elif grep -qE 'SCRIPT ERROR|Failed to load|Parse Error' "$log"; then
		echo "FAIL $p"; grep -A2 -E 'SCRIPT ERROR|Failed to load' "$log" | sed 's/^/    /' | head -40
	else echo "ok $p"; fi
}
export -f one
said=$(printf '%s\n' "${paths[@]}" | grep . | xargs -d '\n' -P 4 -I{} bash -c 'one "$1" "$2"' _ {} "$out")
echo "$said"
failed=$(grep -c '^FAIL ' <<< "$said")
echo "check_scripts: $(grep -cE '^(ok|FAIL) ' <<< "$said") scripts, $failed failed$(n=$(grep -c "^left " <<< "$said"); [ "$n" = 0 ] || echo ", $n left to compile_check")"
[ "$failed" = 0 ]
