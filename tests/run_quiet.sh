#!/usr/bin/env bash
# Run the tests that need a real renderer, with no window on screen.
#
#   tests/run_quiet.sh clown_drip_check clown_controls_check ...
#   tests/run_quiet.sh --all
#
# THE PROBLEM. `--headless` forces Godot's DUMMY rendering driver - `godot --help`
# spells it out: `"headless" ("dummy")` - and the dummy driver returns nothing
# from a viewport readback: `ERROR: Parameter "t" is null. at: texture_2d_get`.
# So every test that measures PIXELS needs a real GPU context, which on Linux
# means a real window on a real display. Two things that look like fixes are not:
#
#   --position -5000,-5000    ignored under WAYLAND, because a Wayland client
#                             cannot place its own window. This was the whole
#                             reason the windows kept appearing in front of the
#                             author despite the flag being passed.
#   no_focus + a 64x64 window stops it taking the keyboard, but the window still
#                             maps. A tiny window that steals nothing is still a
#                             window that pops up dozens of times an hour.
#
# THE FIX is a real X display that is not on screen. `xvfb-run` gives Godot a
# virtual one; the NVIDIA driver still renders on the actual GPU (verified: the
# adapter reports as the real card, and a SubViewport readback returns real
# pixels, where the dummy driver returns null). Nothing about what the tests
# measure changes - they render into SubViewports, so the main window was never
# part of the measurement.
#
# Needs `xorg-server-xvfb`. Without it this falls back to a visible window and
# says so, rather than silently doing the annoying thing.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
export PATH="$PWD/scripts/no_dialogs:$PATH"   # an engine alert printed, never a dialog waiting for a click (its header)
renice -n 19 -p $$ >/dev/null 2>&1 || true   # yields the processor to the app beside it (scripts/check.sh)

GODOT="${GODOT:-godot}"   # scripts/check.sh and build.sh pass theirs
RUNNER=("$GODOT")
# its own log, never the live session's user://logs/godot.log (see run_boot_probe.sh)
PROBE_LOG=$(mktemp)
trap 'rm -f "$PROBE_LOG"' EXIT
# The engine runs in a process group of its own, waited for where a signal reaches this script at once: a timeout's TERM (check.sh)
# ends xvfb-run, its server and the engine with it, even an engine hung in its own teardown. A trap waits for a foreground
# command to end, so one run in the foreground is never stopped.
child=""
stop_child() {
	[ -n "$child" ] || return 0
	kill -TERM -- "-$child" 2>/dev/null
	for _ in 1 2 3 4 5 6 7 8 9 10; do kill -0 -- "-$child" 2>/dev/null || return 0; sleep 0.5; done
	kill -KILL -- "-$child" 2>/dev/null
}
run_one() {
	setsid "${RUNNER[@]}" "$@" &
	child=$!
	wait "$child"
	local rc=$?
	child=""
	return "$rc"
}
trap 'stop_child; exit 130' INT
trap 'stop_child; exit 143' TERM
if command -v xvfb-run >/dev/null 2>&1; then
	# -s sets a screen big enough that a test requesting a window never has it clamped.
	# A display of its own. `xvfb-run -a` looks for a free display number and starts its server a
	# moment LATER, so two started in the same instant both take :99: they share one server, and the
	# first to finish kills it under the other ("X connection to :99 broken" - seen with two
	# GPU tests started together by `check.sh --gpu --jobs`). `-d` has the server choose its own
	# number, which cannot collide; an xvfb-run too old to have it starts looking from a number of
	# this process's own.
	if xvfb-run --help 2>&1 | grep -q -- '--auto-display'; then
		RUNNER=(xvfb-run -d -s "-screen 0 1280x1024x24")
	else
		RUNNER=(xvfb-run -a -n "$((100 + $$ % 20000))" -s "-screen 0 1280x1024x24")
	fi
	# ...and never on the author's screen. Inside the virtual display, Godot's X11 driver must start, or Godot falls back to WAYLAND - and
	# with the session's WAYLAND_DISPLAY it reaches, that is a window on the author's desktop (the author, 2026-11-23, on an Intel laptop
	# under Plasma: "every test you run - it's opening a render window, hijacking my screen"). It failed there because Mesa's Vulkan cannot
	# present to Xvfb, which has no DRI3 ("None of the devices supports both graphics and present queues"): MESA_VK_WSI_DEBUG=sw has
	# Mesa present by a copy instead, the rendering still on the real GPU (NVIDIA ignores it). WAYLAND_DISPLAY names a display that
	# does not exist, so one that fails anyway fails here, never on screen: unset is not enough, libwayland then tries wayland-0,
	# the usual name of the session's own (Exporter.virtual_display).
	RUNNER=(env -u WAYLAND_SOCKET WAYLAND_DISPLAY=ghost-xvfb-only MESA_VK_WSI_DEBUG=sw "${RUNNER[@]}")
	RUNNER+=("$GODOT")
else
	echo "run_quiet: xvfb-run not found - falling back to a VISIBLE window."
	echo "           install it with: sudo pacman -S xorg-server-xvfb"
fi
RUNNER+=(--log-file "$PROBE_LOG")
# silent, as a probe is (run_boot_probe.sh): the mixer runs, the sound goes nowhere; GHOST_PROBE_SOUND=1 lets one run be heard
if [[ "${GHOST_PROBE_SOUND:-0}" == "0" ]]; then
	RUNNER+=(--audio-driver Dummy)
fi

# Every test that needs a real renderer. Keep in step with CLAUDE.md's test list.
ALL=(clown_drip_check clown_anchor_check clown_controls_check clown_scale_check
	clown_coat_check clown_coverage_check repaint_check rain_check
	umbra_shader_check umbra_sim_check intro_blur_check)

if [ "${1:-}" = "--all" ]; then
	set -- "${ALL[@]}"
fi
if [ "$#" -eq 0 ]; then
	echo "usage: tests/run_quiet.sh <test> [test ...]   |   tests/run_quiet.sh --all"
	echo "       tests/run_quiet.sh -- <script.gd> [args...]   for a one-off probe"
	exit 2
fi

# `-- <script>` runs one script with the rest passed through to it, which is how
# clown_look_probe.gd (a probe, not a test - it takes --frame/--track/--out) gets
# the same quiet treatment.
if [ "$1" = "--" ]; then
	shift
	script="$1"
	shift
	run_one --path . --script "$script" -- "$@"
	exit $?
fi

fails=0
for t in "$@"; do
	# a test by its name or its path: tests/<folder>/<name>.gd, or tests/<name>.gd at the top
	name=$(basename "${t%.gd}")
	file="${t%.gd}.gd"
	[ -f "$file" ] || file=$(ls tests/"${name}".gd tests/*/"${name}".gd 2>/dev/null | head -1)
	if [ -z "$file" ] || [ ! -f "$file" ]; then
		echo "run_quiet: no such test: ${name}"
		fails=$((fails + 1))
		continue
	fi
	echo "=== ${name} ==="
	run_one --path . --script "res://${file}"
	rc=$?
	[ "$rc" -ne 0 ] && fails=$((fails + 1))
	echo "exit=${rc}"
done

if [ "$fails" -eq 0 ]; then
	echo "run_quiet: every test passed."
else
	echo "run_quiet: ${fails} test(s) FAILED."
fi
exit "$fails"
