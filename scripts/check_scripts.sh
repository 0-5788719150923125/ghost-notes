#!/usr/bin/env bash
# check_scripts.sh - whether the scripts given load with the typing rules, each on its own in well under a second: a call of a
# method that is not there, a wrong type, a parse error. Then those that name an autoload, and with --callers the scripts that
# name any of them, together in the running app's names (compile_check --listed): what an edit can break, in well under half the
# time all of them take.
#
#   scripts/check_scripts.sh [--callers] [PATH...]     no paths: every .gd under src and tests that git status lists, deleted ones left out
#
# Says `ok PATH`, or `FAIL PATH` with what its log says; exits 1 where one fails. Godot exits 0 either way, so the verdict is the
# log's. A script that names a class_name the editor scan has not registered yet fails until `check.sh --only parse` has run.
# Logs: ${GHOST_CHECK_OUT:-dist/check}/check_scripts/
cd "$(dirname "$0")/.." || exit 2
PATH="$PWD/scripts/no_dialogs:$PATH"
out="${GHOST_CHECK_OUT:-dist/check}/check_scripts"
mkdir -p "$out"
callers=0
[ "${1:-}" = --callers ] && { callers=1; shift; }
if [ $# -gt 0 ]; then paths=("$@"); else
	mapfile -t paths < <(git status --short --untracked-files=all -- src tests | sed 's/^...//; s/.* -> //' | grep '\.gd$' | sort -u)
fi
one() {
	p="$1"
	[ -f "$p" ] || exit 0
	log="$2/$(echo "$p" | tr '/' '_').log"
	res="res://$p"; [ "${p#/}" != "$p" ] && res="$p"
	nice -n 19 timeout 120 godot --headless --path . --log-file "$log.godot" --check-only --script "$res" > "$log" 2>&1
	# (an autoload is no name to a script checked alone: one whose only fault is naming one, or needing one that does, is left to
	# the pass that has them)
	autoloads=$(sed -n '/^\[autoload\]/,/^\[[^a]/s/^\([A-Za-z_]*\)="\*.*/\1/p' project.godot | paste -sd'|')
	if grep -qE 'SCRIPT ERROR' "$log" && ! grep 'SCRIPT ERROR' "$log" | grep -qvE "Identifier not found: ($autoloads)\$|Failed to compile depended scripts" \
		&& grep -qE "Identifier not found: ($autoloads)\$" "$log"; then
		echo "left $p (names an autoload: compile_check holds it)"
	elif grep -qE 'SCRIPT ERROR|Failed to load|Parse Error' "$log"; then
		echo "FAIL $p"; grep -A2 -E 'SCRIPT ERROR|Failed to load' "$log" | sed 's/^/    /' | head -40
	else echo "ok $p"; fi
}
export -f one
said=$(printf '%s\n' "${paths[@]}" | grep . | xargs -d '\n' -P 4 -I{} bash -c 'one "$1" "$2"' _ {} "$out")
echo "$said" | grep -v '^left '
failed=$(grep -c '^FAIL ' <<< "$said")
# (with the autoloads there: those naming one, and who names any of what was given)
{
	sed -n 's/^left \([^ ]*\) .*/\1/p' <<< "$said"
	if [ "$callers" = 1 ]; then
		names=$(sed -n 's/^class_name \([A-Za-z0-9_]*\).*/\1/p' "${paths[@]}" | paste -sd'|')
		[ -n "$names" ] && grep -rlwE --include='*.gd' "$names" src tests
	fi
} | sort -u > "$out/together"
many=$(grep -c . "$out/together")
if [ "$many" -gt 0 ]; then
	sed 's|^|script res://|' "$out/together" > "$out/listed"
	nice -n 19 timeout 300 godot --headless --path . --log-file "$out/together.godot" --script tests/compile_check.gd -- \
		"--listed=$PWD/$out/listed" > "$out/together.log" 2>&1
	if grep -q '^compile_check: ALL OK' "$out/together.log"; then
		echo "ok $many more, with the autoloads"
	else
		failed=$((failed + 1))
		echo "FAIL among $many with the autoloads:"
		grep -E 'compile_check:|SCRIPT ERROR|^   ' -A1 "$out/together.log" | head -40 | sed 's/^/    /'
	fi
fi
echo "check_scripts: $(( $(grep -cE '^(ok|FAIL) ' <<< "$said") + many )) scripts, $([ "$failed" = 0 ] && echo ALL OK || echo FAILED)"
[ "$failed" = 0 ]
