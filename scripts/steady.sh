#!/usr/bin/env bash
# steady.sh - the checkout as it is now, copied where nothing changes it, for an app that stays open while the code is worked on.
#
#   scripts/steady.sh           copy, have the open app ready a fresh one on it, and check it (Successor, src/app/successor.gd)
#   scripts/steady.sh --quiet   the same, and leave the open app to F5
#
# Open the app from it once: godot --path dist/steady
#
# dist/steady is a link to the newest whole copy, one of dist/steady_a, _b and _c. A copy is written only while no process runs
# from it, so what an app or an export is using stays as it was. feedback/, masks/, build/ and dist/ are the checkout's own
# (links), and .copy_of says which checkout that is (Boot.checkout). A copy that does not compile, or whose shaders or cities do
# not read, is told of and never named: the open app stays where it is. What passed once is not checked over: only what differs
# from the newest whole copy, and what reads it (scripts/steady_changed.py).
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT" || exit 1
export PATH="$ROOT/scripts/no_dialogs:$PATH"
renice -n 15 -p $$ >/dev/null 2>&1; ionice -c3 -p $$ 2>/dev/null   # (it gives way to the app, as the fresh one does)
mkdir -p dist
exec 9>dist/steady.lock
flock -n 9 || { echo "steady: one is being made already"; exit 1; }

used() {  # does a process run from folder $1
	local p
	for p in /proc/[0-9]*; do [ "$(readlink "$p/cwd" 2>/dev/null)" = "$1" ] && return 0; done
	return 1
}

now="$(readlink -f dist/steady 2>/dev/null || true)"
to=""
for k in a b c; do
	d="$ROOT/dist/steady_$k"
	if [ "$d" != "$now" ] && ! used "$d"; then to="$d"; break; fi
done
[ -n "$to" ] || { echo "steady: an app runs from every copy"; exit 1; }

mkdir -p "$to"
rm -f "$to/.whole" "$to/.unfit"
rsync -a --delete --exclude=/dist --exclude=/.git --exclude=/feedback --exclude=/masks --exclude=/build --exclude=/.claude \
	--exclude=/.copy_of --exclude=/.whole --exclude=/.unfit --exclude=/override.cfg --exclude='*.part' "$ROOT/" "$to/" || { echo "steady: the copy failed"; exit 1; }
for d in feedback masks build dist; do mkdir -p "$ROOT/$d"; ln -sfn "$ROOT/$d" "$to/$d"; done
printf '%s' "$ROOT" > "$to/.copy_of"

log="$ROOT/dist/steady_check"
mkdir -p "$log"
python3 scripts/steady_changed.py "$to" "$now" > "$log/what.txt" || echo all > "$log/what.txt"
listed=(-- "--listed=$log/what.txt")
grep -qx all "$log/what.txt" && listed=()
asks() { [ ${#listed[@]} = 0 ] || grep -qE "$1" "$log/what.txt"; }
echo "steady: to check: $(grep -c ^script "$log/what.txt") scripts, $(grep -c ^shader "$log/what.txt") shaders$(grep -qx all "$log/what.txt" && echo ', all')"
# the fresh app begins on it while it is checked, and takes no place before .whole says so (Successor)
if [ "${1:-}" != "--quiet" ]; then
	printf '%s' "$to" > dist/fresh.next && mv dist/fresh.next dist/fresh
fi

bad=0
compile=""; whole=""
if asks '^script'; then
	( cd "$to" && nice -n 19 timeout 200 godot --headless --path . --log-file "$log/compile.log" --script tests/compile_check.gd "${listed[@]}" ) \
		> "$log/compile.txt" 2>&1 &
	compile=$!
fi
if asks '^(shader|cities)'; then
	( cd "$to" && GHOST_PROBE_GPU=1 nice -n 19 timeout 200 xvfb-run -a godot --audio-driver Dummy --path . --log-file "$log/whole.log" \
		--script tests/app/whole_probe.gd "${listed[@]}" ) > "$log/whole.txt" 2>&1 &
	whole=$!
fi
if [ -n "$compile" ]; then
	wait $compile
	# (a test half written keeps nobody from the app)
	if grep -aqE "FAIL - res://(src|scenes)/" "$log/compile.txt" || ! grep -aq "compile_check:" "$log/compile.txt"; then
		bad=1; echo "steady: it does not compile"; grep -aE "FAIL - " "$log/compile.txt" | head -8
	fi
fi
if [ -n "$whole" ]; then
	wait $whole || { bad=1; echo "steady: it is not whole"; }
	if grep -qE "SHADER ERROR|SCRIPT ERROR" "$log/whole.txt"; then bad=1; fi
	grep -E "^whole:|SHADER ERROR|SCRIPT ERROR" "$log/whole.txt" | head -8
fi
[ $bad = 0 ] || { echo no > "$to/.unfit"; echo "steady: kept as it was ($log)"; exit 1; }
echo yes > "$to/.whole"

ln -sfn "$to" dist/steady.next && mv -T dist/steady.next dist/steady
if [ "${1:-}" = "--quiet" ]; then
	printf '%s' "$to" > dist/fresh.next
	touch -r dist/fresh dist/fresh.next 2>/dev/null || true
	mv dist/fresh.next dist/fresh
fi
echo "steady: $(basename "$to") is the newest whole copy"
