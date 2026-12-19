#!/usr/bin/env bash
# steady.sh - the checkout as it is now, copied where nothing changes it, for an app that stays open while the code is worked on.
#
#   scripts/steady.sh           copy, check it whole, and have the open app take it up (Successor, src/app/successor.gd)
#   scripts/steady.sh --quiet   the same, and leave the open app to F5
#
# Open the app from it once: godot --path dist/steady
#
# dist/steady is a link to the newest whole copy, one of dist/steady_a, _b and _c. A copy is written only while no process runs
# from it, so what an app or an export is using stays as it was. feedback/, masks/, build/ and dist/ are the checkout's own
# (links), and .copy_of says which checkout that is (Boot.checkout). A copy that does not compile, or whose shaders or cities do
# not read, is told of and never named: the open app stays where it is.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT" || exit 1
export PATH="$ROOT/scripts/no_dialogs:$PATH"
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
rsync -a --delete --exclude=/dist --exclude=/.git --exclude=/feedback --exclude=/masks --exclude=/build --exclude=/.claude \
	--exclude=/.copy_of --exclude=/override.cfg --exclude='*.part' "$ROOT/" "$to/" || { echo "steady: the copy failed"; exit 1; }
for d in feedback masks build dist; do mkdir -p "$ROOT/$d"; ln -sfn "$ROOT/$d" "$to/$d"; done
printf '%s' "$ROOT" > "$to/.copy_of"

log="$ROOT/dist/steady_check"
mkdir -p "$log"
( cd "$to" && nice -n 10 timeout 200 godot --headless --path . --log-file "$log/compile.log" --script tests/compile_check.gd ) \
	> "$log/compile.txt" 2>&1 &
compile=$!
( cd "$to" && GHOST_PROBE_GPU=1 nice -n 10 timeout 200 xvfb-run -a godot --audio-driver Dummy --path . --log-file "$log/whole.log" \
	--script tests/app/whole_probe.gd ) > "$log/whole.txt" 2>&1 &
whole=$!
bad=0
wait $compile
# (a test half written keeps nobody from the app)
if grep -aqE "FAIL - res://(src|scenes)/" "$log/compile.txt" || ! grep -aq "compile_check:" "$log/compile.txt"; then
	bad=1; echo "steady: it does not compile"; grep -aE "FAIL - " "$log/compile.txt" | head -8
fi
wait $whole || { bad=1; echo "steady: it is not whole"; }
if grep -qE "SHADER ERROR|SCRIPT ERROR" "$log/whole.txt"; then bad=1; fi
grep -E "^whole:|SHADER ERROR|SCRIPT ERROR" "$log/whole.txt" | head -8
[ $bad = 0 ] || { echo "steady: kept as it was ($log)"; exit 1; }

ln -sfn "$to" dist/steady.next && mv -T dist/steady.next dist/steady
printf '%s' "$to" > dist/fresh.next
if [ "${1:-}" = "--quiet" ]; then
	touch -r dist/fresh dist/fresh.next 2>/dev/null || true
fi
mv dist/fresh.next dist/fresh
echo "steady: $(basename "$to") is the newest whole copy"
