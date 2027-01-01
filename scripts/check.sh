#!/usr/bin/env bash
# Is this tree green? Every test, from one command.
#
#   scripts/check.sh                 # parse and every headless test
#   scripts/check.sh --gpu           # ...and the tests that need a real renderer (xvfb + GPU)
#   scripts/check.sh --scenario      # ...and the tests that sweep whole scenarios (`## Tier: scenario`; --for runs one whose folder changed)
#   scripts/check.sh --only a,b      # just these (test names without .gd; parse/scene_smoke too, and docs: run by no other way)
#   scripts/check.sh --skip a,b      # everything but these
#   scripts/check.sh --fail-fast     # stop at the first failing test (CI: no compute spent on a red run)
#   scripts/check.sh --jobs 4        # run four tests at once (`auto` = one per core); the default is 1
#   scripts/check.sh --part 2/4      # the second of four shares of them, for four machines (`parse` on each)
#   scripts/check.sh --list          # what would run, how, and (with --jobs) in what order
#   scripts/check.sh --for           # the tests that cover what changed since the last commit
#   scripts/check.sh --for src/world # ...or what is under these paths
#   scripts/check.sh --full          # run every test picked, even one nothing it read has changed for
#
# Logs go to dist/check/<test>.log; a passing test's log is removed unless --keep. Two runs in one
# working tree (two sessions at once) each name a folder of their own - GHOST_CHECK_OUT=dist/check_b -
# or the second overwrites the first's logs and its record of how long each test took.
#
# WHICH TESTS. Every tests/<folder>/*_check.gd on disk (and the few cross-cutting ones at the top
# of tests/) - a new test needs no edit here. The folders mirror src/: a test lives in the folder of
# what it holds, which is what `--for` reads (below). A test's name is unique. How each runs
# is read off the test: `extends SceneTree` (or tests/check_case.gd) runs under `godot --script`, anything else is a
# boot probe (tests/run_boot_probe.sh: the real app with its autoloads, in a scene of its
# own, read-only; tests/probe_case.gd gives one its `_ok`). A test that needs a REAL RENDERER is named in GPU below - a pixel read
# back under --headless is null - and runs only with --gpu, under xvfb, never in a window.
# Four more: `parse` (the editor's own load of every script, first, because a parse error
# fails every test after it in a less readable way), `scene_smoke` (tests/run_scene_smoke.sh,
# every scene in the roster), `docs` (python docs.py --check, run only when --only names it: the docs are written by a
# development launch, and a stale or warned page fails nothing) and `test_cache` (below).
#
# THE VERDICT. Exit 0 is a pass. Several tests print their verdict and then the ENGINE dies
# in its own teardown - an abort, a segfault, or a hang until the timeout - the fault
# tests/run_scene_smoke.sh documents. A test that printed its own passing verdict
# (`<name>: ALL OK` or `<name>: PASS`) and no FAIL line is counted as a pass and marked
# `ok*`; one that died before saying anything is a failure, and so is one that printed a
# `SCRIPT ERROR` its header does not declare (`## script errors: N`) or a `SHADER ERROR` past what it compiles broken on
# purpose (`## shader errors: N`). Exit codes are never trusted
# alone, and neither is silence.
#
# THE TIMEOUT is the one in the test's own run line (`run_boot_probe.sh tests/<folder>/<name>.gd 120`,
# or for a SceneTree test `timeout 600 godot --headless --path . --script res://tests/<folder>/<name>.gd`),
# else 300 s; anything after it on a probe's line is handed to the probe as its args.
#
# The longest tests start first (--jobs above 1), by how long each took the last time it passed
# (dist/check/.times, written by every run; CI carries it from run to run in a cache). Left in
# the order they are found, the two longest tests started near the end and ran by themselves for
# almost half the run, three of four cores idle - measured on a runner: 1040 s of
# tests, 260 s at best four at a time, 372 s taken. A test with no time yet starts before the
# timed ones, the longest timeout first: a new test is the one most worth an early answer. The
# last lines of a run say what the tests added up to and what that is at best over the cores,
# so a run that is not using them shows it.
#
# WHAT `--for` RUNS. src/ is a stack of folders, and a change can reach only the folders above the
# one it is in (docs/structure.md). So the tests for a change are those in the folder it touched
# and in every folder above it, with parse, docs and compile_check: a change in src/world/ runs
# the table's, the cards', Masking's and the shell's tests, and none of the voice's. A test that
# changed runs itself. A path outside src/ and tests/ (a shader, a host, the rules) gives no
# folder, so `--for` says so and runs everything - it never guesses smaller. The order of the
# stack is docs.py's (`python3 docs.py --folders`), never a copy here.
#
# A TEST IS SKIPPED WHILE NOTHING IT READ HAS CHANGED since it passed. Every test
# runs under strace, and a pass keeps a record in dist/test_cache/ of what its processes read in the
# repo and in user:// (scripts/test_cache.py: the files' hashes, the folders it listed, what it looked
# for and did not find, the keys of ghost.cfg its Settings read), with Godot's version, the test's run
# line and this script's own hash. A run checks every record first and leaves out each test whose
# record still holds; a failure deletes its record. `--full` runs them anyway (and records again);
# without strace on the machine every test runs, and so on CI ($CI), which keeps no records and traces nothing. A
# test whose strace died under it (a process killed as it was traced) is run once more without. strace is
# OUTSIDE the timeout: with `-o` it holds fatal signals, so a timeout signalling it would never end the
# test. `test_cache` is the cache's own control (`test_cache.py --selftest`).

set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
export PATH="$PWD/scripts/no_dialogs:$PATH"   # an engine alert printed, never a dialog waiting for a click (its header)
# The tests yield the processor to the app running beside them: at nice 19 a core both want goes almost wholly to
# the app, and an idle one to the tests as before. Everything this starts inherits it. A test's work clock
# (tests/work_clock.gd, the thread's own time) does not change with it; its wall time can.
renice -n 19 -p $$ >/dev/null 2>&1 || true
declare -A running=()   # pid -> test, while --jobs runs several at once
## A test runs in a process group of its own under --jobs (set -m), so a stop reaches its Godot and
## everything below it. Exact groups, by the pid this script started; never a pattern.
stop_running() {
	local p
	for p in "${!running[@]}"; do kill -TERM -- "-$p" 2>/dev/null; done
}
trap stop_running EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

GODOT="${GODOT:-godot}"
OUT="${GHOST_CHECK_OUT:-dist/check}"

## Tests that need a real renderer (pixels, shader compiles). Boot probes among them run
## with GHOST_PROBE_GPU=1; SceneTree tests run through tests/run_quiet.sh.
GPU=(stage_process_check ghost_sides_check film_over_check clown_anchor_check clown_coat_check clown_controls_check clown_coverage_check
	clown_drip_check clown_scale_check clown_shader_check paint_sim_check repaint_check
	rain_check umbra_shader_check umbra_sim_check intro_blur_check stage_filter_check
	ambience_severity_check feedback_ask_check film_clock_check fractal_depth_check
	strata_band_check tunnel_face_check tunnel_smooth_check vapor_check portrait_render_check
	light_screen_check table_thread_check card_veil_check warp_check likeness_determinism_check
	splat_head_check table_shadow_check table_lens_check ribbon_check puppeteer_tools_check sheet_light_check
	dispatch_redact_check ornament_compile_check studio_screen_check sheet_shade_check popup_light_check
	prop_viewer_shadow_check faces_check sheet_check surface_still_check shaders_ahead_check
	instanced_props_check undergrowth_check ranges_check cumulus_band_check small_life_check world_polish_check
	world_look_check ink_hand_over_check frame_blend_check shot_begins_check)

gpu=0
keep=0
fail_fast=0
jobs=1
list=0
full=0
scenario=0
only=""
skip=""
part=""
for_set=0
for_paths=()
while [ "$#" -gt 0 ]; do
	case "$1" in
		--gpu) gpu=1 ;;
		--scenario) scenario=1 ;;
		--keep) keep=1 ;;
		--fail-fast) fail_fast=1 ;;
		--jobs|-j) jobs="${2:-1}"; shift ;;
		--jobs=*) jobs="${1#--jobs=}" ;;
		--part) part="${2:-}"; shift ;;
		--part=*) part="${1#--part=}" ;;
		--list) list=1 ;;
		--full) full=1 ;;
		--only) only="${2:-}"; shift ;;
		--only=*) only="${1#--only=}" ;;
		--skip) skip="${2:-}"; shift ;;
		--skip=*) skip="${1#--skip=}" ;;
		--for)
			for_set=1
			while [ "$#" -gt 1 ] && [[ "$2" != --* ]]; do for_paths+=("$2"); shift; done ;;
		-h|--help) sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "check.sh: unknown option '$1'. Try --help." >&2; exit 2 ;;
	esac
	shift
done

say() { printf '\033[1m==>\033[0m %s\n' "$*"; }
bad() { printf '\033[1;31mcheck.sh:\033[0m %s\n' "$*" >&2; }

if ! command -v "$GODOT" >/dev/null 2>&1; then
	bad "no '$GODOT' on PATH. Set GODOT=/path/to/godot."
	exit 2
fi

in_list() {  # in_list <word> <comma-or-space list>
	local w="$1" l=",${2// /,},"
	[[ "$l" == *",$w,"* ]]
}
is_gpu() { in_list "$1" "${GPU[*]}"; }
## A test that sweeps whole scenarios says so in its header (`## Tier: scenario`): run with --scenario, or by --for when
## its own folder changed.
is_scenario() { [ -n "${path_of[$1]:-}" ] && grep -qE '^## Tier: scenario' "${path_of[$1]}"; }
## The stack folder of a path under src/ or tests/: its second part, or `legacy/<folder>` under legacy/.
stack_folder() { case "$1" in */legacy/*/*) cut -d/ -f2-3 <<<"$1" ;; *) cut -d/ -f2 <<<"$1" ;; esac; }
## Where each test is: name -> tests/<folder>/<name>.gd (or tests/<name>.gd for a cross-cutting one).
declare -A path_of=()
for f in tests/*_check.gd tests/*/*_check.gd tests/legacy/*/*_check.gd; do
	[ -f "$f" ] || continue
	n=$(basename "$f" .gd)
	[ -z "${path_of[$n]:-}" ] || { bad "two tests are called $n: ${path_of[$n]} and $f"; exit 2; }
	path_of[$n]="$f"
done
kind_of() {  # script | probe
	if grep -qE '^extends (SceneTree|"res://tests/check_case.gd")' "${path_of[$1]}"; then echo script; else echo probe; fi
}
timeout_of() {
	local t p="${path_of[$1]:-}"
	[ -n "$p" ] && [ -f "$p" ] || { echo 300; return; }
	t=$(grep -m1 -oE "run_boot_probe\.sh ${p//./\\.} [0-9]+" "$p" | grep -oE '[0-9]+$')
	# a SceneTree test that needs longer says so the same way, in its own run line
	[ -n "$t" ] || t=$(grep -m1 -oE "timeout [0-9]+ godot .*--script (res://)?${p//./\\.}" "$p" \
		| grep -oE '^timeout [0-9]+' | grep -oE '[0-9]+')
	echo "${t:-300}"
}
## ...and the rest of that line is the probe's args (`... 400 --seed 2491232026`), so the
## documented command and the testing run the same show.
args_of() {
	local p="${path_of[$1]}"
	grep -m1 -oE "run_boot_probe\.sh ${p//./\\.} [0-9]+.*" "$p" | cut -d' ' -f4-
}

# -- what runs ------------------------------------------------------------------

## `docs` is run only by name (--only docs), and second then.
tests=(parse test_cache)
[ -n "$only" ] && in_list docs "$only" && tests=(parse docs test_cache)
left_out=()
for name in $(printf '%s\n' "${!path_of[@]}" | sort); do
	if is_gpu "$name" && [ "$gpu" -eq 0 ] && [ -z "$only" ]; then
		continue
	fi
	if is_scenario "$name" && [ "$scenario" -eq 0 ] && [ -z "$only" ] && [ "$for_set" -eq 0 ]; then
		left_out+=("$name")
		continue
	fi
	tests+=("$name")
done
tests+=(scene_smoke)

## --for: the folders a change touched, and every folder above them in the stack.
if [ "$for_set" -eq 1 ]; then
	if [ "${#for_paths[@]}" -eq 0 ]; then
		mapfile -t for_paths < <({ git diff --name-only HEAD; git ls-files --others --exclude-standard; } 2>/dev/null | sort -u)
	fi
	mapfile -t stack < <(python3 docs.py --folders)
	declare -A touched=() own=()
	everything=0
	for p in "${for_paths[@]}"; do
		p="${p#./}"
		case "$p" in
			src/*/*) touched[$(stack_folder "$p")]=1 ;;
			src/*) touched[$(cut -d/ -f2 <<<"$p")]=1 ;;
			tests/*/*_check.gd|tests/*_check.gd) own[$(basename "$p" .gd)]=1 ;;
			tests/*/*_unit.gd) f=$(sed -n 's/^## Group: //p' "$p" 2>/dev/null | head -n1)
				[ -n "$f" ] || f=$(stack_folder "$p"); own[${f//\//_}_units_check]=1 ;;
			tests/*|docs/*|next/*|*.md|docs.py|scripts/autodoc/*) ;;
			*) everything=1; say "--for: $p is outside src/ and tests/, so everything runs" ;;
		esac
	done
	if [ "$everything" -eq 0 ]; then
		declare -A reach=()
		low=-1
		for i in "${!stack[@]}"; do
			if [ -n "${touched[${stack[$i]}]:-}" ] && [ "$low" -lt 0 ]; then low=$i; fi
		done
		if [ "$low" -ge 0 ]; then
			for i in "${!stack[@]}"; do [ "$i" -ge "$low" ] && reach[${stack[$i]}]=1; done
		fi
		picked=()
		for g in "${tests[@]}"; do
			case "$g" in
				parse|docs|test_cache|compile_check) picked+=("$g"); continue ;;
				scene_smoke) [ -n "${reach[legacy/scenes]:-}" ] && picked+=("$g"); continue ;;
			esac
			folder=$(stack_folder "${path_of[$g]}")
			if is_scenario "$g" && [ "$scenario" -eq 0 ] && [ -z "${own[$g]:-}" ] && [ -z "${touched[$folder]:-}" ]; then
				left_out+=("$g"); continue
			fi
			if [ -n "${own[$g]:-}" ] || [ -n "${reach[$folder]:-}" ]; then picked+=("$g"); fi
		done
		tests=("${picked[@]}")
		tk="${!touched[*]}"
		ok_="${!own[*]}"
		say "--for: touched ${tk:-no folder}${ok_:+, and the tests $ok_} - so the folders from ${stack[$low]:-none} up"
	fi
fi
if [ -n "$only" ]; then
	picked=()
	for g in "${tests[@]}"; do in_list "$g" "$only" && picked+=("$g"); done
	for w in ${only//,/ }; do
		in_list "$w" "${tests[*]}" || { bad "no test called '$w'. Try --list."; exit 2; }
	done
	tests=("${picked[@]}")
fi
if [ -n "$skip" ]; then
	kept=()
	for g in "${tests[@]}"; do in_list "$g" "$skip" || kept+=("$g"); done
	tests=("${kept[@]}")
fi

how() {
	case "$1" in
		parse) echo "godot --headless --editor --quit (every script loads)" ;;
		scene_smoke) echo "tests/run_scene_smoke.sh" ;;
		docs) echo "python3 docs.py --check" ;;
		test_cache) echo "python3 scripts/test_cache.py --selftest" ;;
		*)
			local k t
			k=$(kind_of "$1"); t=$(timeout_of "$1")
			if [ "$k" = script ]; then
				if is_gpu "$1"; then echo "tests/run_quiet.sh (xvfb)"; else echo "godot --headless --script, ${t}s"; fi
			else
				local a
				a=$(args_of "$1")
				if is_gpu "$1"; then echo "boot probe on the GPU (xvfb), ${t}s${a:+, $a}"; else echo "boot probe, ${t}s${a:+, $a}"; fi
			fi ;;
	esac
}

## How long each test took the last time it passed: `<test> <seconds>` a line in $OUT/.times.
## Read here, kept current as tests finish, written back when the run ends - a run cut short
## still keeps what it measured. Only a pass is a time worth keeping: a test that failed fast,
## or ran into its timeout, says nothing about how long it takes.
declare -A took=()
if [ -f "$OUT/.times" ]; then
	while read -r tg ts; do
		[[ "$ts" =~ ^[0-9]+$ ]] && took[$tg]=$ts
	done <"$OUT/.times"
fi

## The order tests start in when several run at once: `parse` and `docs` first and alone, then
## The longest first, so none of them is left running alone at the end with the other cores idle -
## by the time each took when it last passed, and a test with no time yet before all of those, the
## longest timeout first (see the header). Prints one test a line.
start_order() {
	local g
	for g in "$@"; do [ "$g" = parse ] || [ "$g" = docs ] && echo "$g"; done
	for g in "$@"; do
		[ "$g" = parse ] || [ "$g" = docs ] && continue
		if [ -n "${took[$g]:-}" ]; then echo "${took[$g]} $g"; else echo "$((100000 + $(timeout_of "$g"))) $g"; fi
	done | sort -k1,1nr -k2,2 | cut -d' ' -f2
}

## Share [param $1] (`K/N`) of the tests: each goes where the least is waiting, the longest timeout first, so every machine of one
## commit works out the same shares and none needs another's times. `parse` is on all of them: it makes the class cache.
share_of() {
	local g
	for g in "${tests[@]}"; do [ "$g" = parse ] || echo "$(timeout_of "$g") $g"; done | sort -k1,1nr -k2,2 \
		| awk -v k="${1%/*}" -v n="${1#*/}" '{ at = 1; for (i = 2; i <= n; i++) if (load[i] + 0 < load[at] + 0) at = i
			load[at] += $1; if (at == k) print $2 }'
}
if [ -n "$part" ]; then
	if ! [[ "$part" =~ ^([1-9][0-9]*)/([1-9][0-9]*)$ ]] || [ "${BASH_REMATCH[1]}" -gt "${BASH_REMATCH[2]}" ]; then
		bad "--part wants K/N, as 2/4, not '$part'."
		exit 2
	fi
	in_list parse "${tests[*]}" && share=(parse) || share=()
	mapfile -t -O "${#share[@]}" share < <(share_of "$part")
	tests=("${share[@]}")
fi

[ "$jobs" = auto ] && jobs=$(nproc 2>/dev/null || echo 1)
if ! [[ "$jobs" =~ ^[1-9][0-9]*$ ]]; then
	bad "--jobs wants a positive number or 'auto', not '$jobs'."
	exit 2
fi

## The test cache (the header's "A TEST IS SKIPPED"): every test is traced when strace is here; a test whose
## record still holds is left out unless --full. What a record must match besides what the test read is
## written to $OUT/.meta, one `key value` a line, `how:<test>` the test's own run line.
CACHE=dist/test_cache
read -ra STRACE <<<"$(python3 scripts/test_cache.py strace)"
tracing=0
[ -z "${CI:-}" ] && command -v strace >/dev/null 2>&1 && tracing=1
declare -A why_runs=()
cached=()
mkdir -p "$OUT"
META="$OUT/.meta.$$"
trap 'stop_running; rm -f "$META"' EXIT
if [ "$tracing" -eq 1 ]; then
	USER_DIR=$(python3 scripts/test_cache.py user-dir)
	driver=$(head -n1 /proc/driver/nvidia/version 2>/dev/null)
	{
		echo "godot $("$GODOT" --version 2>/dev/null | head -n1) $(stat -Lc '%s %Y' "$(command -v "$GODOT")")"
		echo "runner $(cat scripts/check.sh scripts/test_cache.py | sha1sum | cut -c1-40)"
		echo "locale ${LANG:-}:${LC_ALL:-}:${TZ:-}"
		for g in "${tests[@]}"; do
			echo "how:$g $(how "$g")$(is_gpu "$g" && echo " | ${driver:-no driver}")"
		done
	} >"$META"
	if [ "$full" -eq 0 ]; then
		while IFS=$'\t' read -r g w; do
			if [ "$w" = cached ]; then cached+=("$g"); else why_runs[$g]="$w"; fi
		done < <(python3 scripts/test_cache.py check --dir "$CACHE" --meta "$META" "${tests[@]}")
	fi
fi

if [ "$list" -eq 1 ]; then
	# in the order they would start, each with how it runs, how long it took last time and whether it is cached
	listed=("${tests[@]}")
	[ "$jobs" -gt 1 ] && mapfile -t listed < <(start_order "${tests[@]}")
	for g in "${listed[@]}"; do
		if in_list "$g" "${cached[*]}"; then w="cached"; else w="${why_runs[$g]:-}"; fi
		printf '    %-28s %-46s %-10s %s\n' "$g" "$(how "$g")" "${took[$g]:+last ${took[$g]}s}" "$w"
	done
	[ "$gpu" -eq 0 ] && [ -z "$only" ] && printf '    (%d GPU tests need --gpu)\n' "${#GPU[@]}"
	[ "$tracing" -eq 0 ] && printf '    (nothing is traced here: nothing is cached, every test runs)\n'
	exit 0
fi

if [ "${#cached[@]}" -gt 0 ]; then
	left=()
	for g in "${tests[@]}"; do in_list "$g" "${cached[*]}" || left+=("$g"); done
	tests=("${left[@]}")
fi
# One run at a time: two runs would write the same logs. Probes themselves may overlap with
# anything (each boots its own scene), so this guards only this script's own output.
exec 9>"$OUT/.lock"
if command -v flock >/dev/null 2>&1 && ! flock -n 9; then
	bad "another scripts/check.sh is running (it holds $OUT/.lock)."
	exit 2
fi

save_times() {
	local g
	for g in "${!took[@]}"; do echo "$g ${took[$g]}"; done | sort >"$OUT/.times.new" \
		&& mv -f "$OUT/.times.new" "$OUT/.times"
}
trap 'stop_running; save_times; rm -f "$META"' EXIT
work=0          # this run's tests, added up, in seconds
longest=0
longest_g=""

# -- run ------------------------------------------------------------------------

## `tr` is run_one's: the strace a traced test runs under (empty when nothing is traced), outermost.
run_test() {  # run_test <name> <log>; returns the raw exit code
	local g="$1" log="$2" t
	case "$g" in
		parse)
			# The editor's own scan: every script parsed, every class registered, every UID
			# resolved. It also refreshes the class cache, which a `--script` test needs for a
			# class_name added since the editor last ran.
			# Keep Godot in the terminal's process group so Ctrl+C reaches it.
			"${tr[@]}" timeout --foreground 600 "$GODOT" --headless --path . --editor --quit >"$log" 2>&1
			local rc=$?
			if grep -qiE 'Parse Error|Failed to load script|Failed loading resource|invalid UID|Unrecognized UID|SCRIPT ERROR|Compile Error' "$log"; then
				return 1
			fi
			return "$rc" ;;
		scene_smoke) "${tr[@]}" tests/run_scene_smoke.sh 900 >"$log" 2>&1 ;;
		docs) "${tr[@]}" python3 docs.py --check >"$log" 2>&1 ;;
		test_cache) "${tr[@]}" python3 scripts/test_cache.py --selftest >"$log" 2>&1 ;;
		*)
			t=$(timeout_of "$g")
			if [ "$(kind_of "$g")" = script ]; then
				if is_gpu "$g"; then
					"${tr[@]}" timeout --foreground "$t" tests/run_quiet.sh "${path_of[$g]}" >"$log" 2>&1
				else
					local plog
					plog=$(mktemp)
					"${tr[@]}" timeout --foreground "$t" "$GODOT" --headless --log-file "$plog" --path . --script "res://${path_of[$g]}" >"$log" 2>&1
					local rc=$?
					rm -f "$plog"
					return "$rc"
				fi
			else
				local -a pa=()
				read -ra pa <<<"$(args_of "$g")"
				if is_gpu "$g"; then
					GHOST_PROBE_GPU=1 "${tr[@]}" tests/run_boot_probe.sh "${path_of[$g]}" "$t" "${pa[@]}" >"$log" 2>&1
				else
					"${tr[@]}" tests/run_boot_probe.sh "${path_of[$g]}" "$t" "${pa[@]}" >"$log" 2>&1
				fi
			fi ;;
	esac
}

## The test's own words: did it print a passing verdict, and no failure? Only the test's own lines count: another part's
## (`ghost/voice: FAILED at deps` where a runner has no voice) is no verdict of the test's.
said_pass() {
	local g="$1" log="$2"
	grep -qE "^$g: (ALL OK|PASS)" "$log" && ! grep -qE "^$g: .*FAIL" "$log"
}

say "${#tests[@]} test(s)$([ "$gpu" -eq 1 ] && echo ', GPU included')"
if [ "${#cached[@]}" -gt 0 ]; then
	say "${#cached[@]} more cached: nothing they read has changed since they passed (--full runs them)"
elif [ "$tracing" -eq 0 ]; then
	say "nothing is traced here: nothing is cached, every test runs"
fi
failed=()
dirty=()
t_all=$(date +%s)

## Run one test; leave its exit code and seconds in $OUT/.res.<test> for settle. Traced, a test that
## passed leaves what its record would be in $CACHE/.<test>.new (made here, so --jobs makes them in
## parallel), or why it cannot be kept in $OUT/.nokeep.<test>; settle keeps it or throws it away.
run_one() {
	local g="$1" t0 rc dt start tdir="$OUT/.trace/$1"
	local -a tr=()
	rm -rf "$tdir" "$CACHE/.$g.new" "$OUT/.nokeep.$g"
	if [ "$tracing" -eq 1 ]; then
		mkdir -p "$tdir/settings"
		cp -p "$USER_DIR/ghost.cfg" "$tdir/ghost.cfg.start" 2>/dev/null
		tr=(strace "${STRACE[@]}" -o "$tdir/t")
		local -x GHOST_SETTINGS_READS="$tdir/settings"
	fi
	start=$(date +%s%N)
	t0=$(date +%s)
	run_test "$g" "$OUT/$g.log"
	rc=$?
	# strace gone is no verdict of the test's: it runs again untraced, and keeps no record
	local traced=$tracing
	if [ "$tracing" -eq 1 ] && [ "$rc" -ne 0 ] && grep -q '^strace: ptrace(' "$OUT/$g.log" && ! said_pass "$g" "$OUT/$g.log"; then
		tr=()
		traced=0
		run_test "$g" "$OUT/$g.log"
		rc=$?
		echo "its strace died: run again without, and not kept" >"$OUT/.nokeep.$g"
	fi
	dt=$(( $(date +%s) - t0 ))
	if [ "$tracing" -eq 1 ]; then
		if [ "$traced" -eq 0 ]; then
			:
		elif [ "$rc" -eq 0 ] || said_pass "$g" "$OUT/$g.log"; then
			python3 scripts/test_cache.py record --dir "$CACHE" --meta "$META" --test "$g" --trace "$tdir" \
				--start "$start" --settings-reads "$tdir/settings" --cfg-start "$tdir/ghost.cfg.start" \
				--out "$CACHE/.$g.new" >"$OUT/.nokeep.$g" 2>&1
		fi
		rm -rf "$tdir"
	fi
	echo "$rc $dt" >"$OUT/.res.$g"
}

## A pass keeps the record run_one made; a failure deletes the test's record, so it runs next time.
keep_record() {
	[ "$tracing" -eq 1 ] || return 0
	if [ -f "$CACHE/.$1.new" ]; then
		mv -f "$CACHE/.$1.new" "$CACHE/$1"
	else
		rm -f "$CACHE/$1"
		[ -s "$OUT/.nokeep.$1" ] && sed 's/^/           /' "$OUT/.nokeep.$1"
	fi
	rm -f "$OUT/.nokeep.$1"
}
drop_record() {
	[ "$tracing" -eq 1 ] || return 0
	rm -f "$CACHE/.$1.new" "$CACHE/$1" "$OUT/.nokeep.$1"
}

## Print one finished test's verdict. Returns 1 when it failed.
settle() {
	local g="$1" log="$OUT/$1.log" rc dt
	read -r rc dt <"$OUT/.res.$g"
	rm -f "$OUT/.res.$g"
	work=$((work + dt))
	if [ "$dt" -gt "$longest" ]; then longest=$dt; longest_g=$g; fi
	# a shader compile check reports through its output, not its exit code - beyond the broken shaders a test compiles on
	# purpose (a control), which its header counts: `## shader errors: N`
	if [ "$rc" -eq 0 ] && grep -q 'SHADER ERROR' "$log"; then
		local shaders_ok
		shaders_ok=$(grep -m1 -oE '^## shader errors: [0-9]+' "${path_of[$g]:-/dev/null}" 2>/dev/null | grep -oE '[0-9]+$')
		if [ "$(grep -c 'SHADER ERROR' "$log")" -gt "${shaders_ok:-0}" ]; then
			rc=98
		fi
	fi
	# A runtime error behind a pass is a failure. A GDScript error prints and carries on, so the
	# check that hit one ended early and the test went on to print its verdict over everything it
	# skipped - clown_face_check set two members that no longer existed and passed for a week with
	# its Steadiness check never reached. A test that makes runtime errors on purpose (a control)
	# says how many in its header, `## script errors: N`, and more than that fails it. COMPILE
	# errors are not counted here: a `--script` test is compiled once before the autoloads exist,
	# so every script it names that names one prints a compile error and is compiled again a moment
	# later (compile_check's note) - a harness artifact, and `parse` and `compile_check` hold the
	# real ones.
	local errs allowed
	errs=$(grep 'SCRIPT ERROR' "$log" 2>/dev/null | grep -vcE 'Compile Error|Parse Error')
	allowed=$(grep -m1 -oE '^## script errors: [0-9]+' "${path_of[$g]:-/dev/null}" 2>/dev/null | grep -oE '[0-9]+$')
	if [ "${errs:-0}" -gt "${allowed:-0}" ] && [ "$g" != parse ]; then
		echo "check.sh: $g printed ${errs} SCRIPT ERROR(s), its header allows ${allowed:-0}" >>"$log"
		rc=97
	fi
	if [ "$rc" -eq 0 ]; then
		printf '  ok     %-28s %4ds\n' "$g" "$dt"
		took[$g]=$dt
		keep_record "$g"
		[ "$keep" -eq 1 ] || rm -f "$log"
	elif [ "$rc" -eq 137 ] && said_pass "$g" "$log"; then
		# the probe ended itself with a SIGKILL after its verdict, to skip the engine's teardown
		printf '  ok     %-28s %4ds   (hard exit after its verdict)\n' "$g" "$dt"
		took[$g]=$dt
		keep_record "$g"
		[ "$keep" -eq 1 ] || rm -f "$log"
	elif { [ "$rc" -eq 124 ] || [ "$rc" -ge 128 ]; } && said_pass "$g" "$log"; then
		printf '  ok*    %-28s %4ds   passed, then the engine %s in teardown (exit %d)\n' "$g" "$dt" \
			"$([ "$rc" -eq 124 ] && echo 'hung' || echo 'crashed')" "$rc"
		dirty+=("$g")
		# (a hang's time is its timeout, not the test's: only a crash after the verdict is kept)
		[ "$rc" -eq 124 ] || took[$g]=$dt
		keep_record "$g"
		[ "$keep" -eq 1 ] || rm -f "$log"
	else
		printf '  FAIL   %-28s %4ds   exit %d - %s\n' "$g" "$dt" "$rc" "$log"
		# (what the test says failed first, then whatever else went wrong)
		{ grep -E '^\s*FAIL\b' "$log"; grep -E 'FAIL|ERROR|Error|TIMED OUT' "$log" | grep -vE '^\s*(at:|FAIL\b)'; } 2>/dev/null \
			| head -8 | cut -c1-400 | sed 's/^/           /' || true
		failed+=("$g")
		drop_record "$g"
		if [ "$fail_fast" -eq 1 ]; then
			echo "  --- $log (first 80 lines) ---"
			head -n 80 "$log" | sed 's/^/  | /'
		fi
		return 1
	fi
}

## `parse` first and alone in either mode: it registers the class names every other test loads, and
## rewrites the caches under .godot/ they read, so a test found cached before it ran is checked again.
parsed=0
if in_list parse "${tests[*]}"; then
	run_one parse
	settle parse
	parsed=1
	if [ "${#cached[@]}" -gt 0 ] && ! { [ "${#failed[@]}" -gt 0 ] && [ "$fail_fast" -eq 1 ]; }; then
		still=()
		again=()
		while IFS=$'\t' read -r g w; do
			if [ "$w" = cached ]; then still+=("$g"); else again+=("$g"); fi
		done < <(python3 scripts/test_cache.py check --dir "$CACHE" --meta "$META" "${cached[@]}")
		cached=("${still[@]}")
		if [ "${#again[@]}" -gt 0 ]; then
			say "after parse, ${#again[@]} cached test(s) run after all: ${again[*]}"
			tests+=("${again[@]}")
		fi
	fi
fi

if [ "$jobs" -le 1 ]; then
	for g in "${tests[@]}"; do
		[ "$g" = parse ] && [ "$parsed" -eq 1 ] && continue
		[ "${#failed[@]}" -gt 0 ] && [ "$fail_fast" -eq 1 ] && break
		run_one "$g"
		settle "$g" || [ "$fail_fast" -eq 0 ] || break
	done
else
	set -m
	## then `docs`, alone too.
	queue=()
	for g in "${tests[@]}"; do
		[ "$g" = parse ] && [ "$parsed" -eq 1 ] && continue
		if [ "$g" = docs ]; then
			[ "${#failed[@]}" -gt 0 ] && [ "$fail_fast" -eq 1 ] && continue
			run_one "$g"
			settle "$g"
		else
			queue+=("$g")
		fi
	done
	[ "${#failed[@]}" -gt 0 ] && [ "$fail_fast" -eq 1 ] && queue=()
	## the longest first (see start_order)
	timed=0
	for g in "${queue[@]}"; do [ -n "${took[$g]:-}" ] && timed=$((timed + 1)); done
	say "$jobs at a time, the longest first ($timed of ${#queue[@]} timed by an earlier run)"
	[ "${#queue[@]}" -gt 0 ] && mapfile -t queue < <(start_order "${queue[@]}")
	stop=0
	while [ "${#queue[@]}" -gt 0 ] || [ "${#running[@]}" -gt 0 ]; do
		while [ "$stop" -eq 0 ] && [ "${#queue[@]}" -gt 0 ] && [ "${#running[@]}" -lt "$jobs" ]; do
			g="${queue[0]}"
			queue=("${queue[@]:1}")
			run_one "$g" &
			running[$!]="$g"
		done
		[ "${#running[@]}" -gt 0 ] || break
		done_pid=""
		wait -n -p done_pid
		g="${running[$done_pid]:-}"
		[ -n "$g" ] || continue
		unset "running[$done_pid]"
		if ! settle "$g" && [ "$fail_fast" -eq 1 ] && [ "$stop" -eq 0 ]; then
			stop=1
			stop_running
			wait 2>/dev/null
			for g in "${running[@]}"; do rm -f "$OUT/.res.$g"; done
			running=()
		fi
	done
fi

echo
t_total=$(( $(date +%s) - t_all ))
## What the cores were given, so a run that is not using them shows it: the tests added up, what
## that is at best over this many at a time, and the one test no number of cores makes shorter.
clock() { printf '%dm%02ds' $(($1 / 60)) $(($1 % 60)); }
if [ "$jobs" -gt 1 ] && [ "$work" -gt 0 ]; then
	best=$(( (work + jobs - 1) / jobs ))
	[ "$longest" -gt "$best" ] && best=$longest
	say "$(clock "$work") of tests in $(clock "$t_total"), $jobs at a time: $(clock "$best") at best (the longest alone, $longest_g, is $(clock "$longest"))"
fi
if [ "${#dirty[@]}" -gt 0 ]; then
	say "ok* = passed, then the engine died in teardown: ${dirty[*]}"
fi
if [ "${#failed[@]}" -eq 0 ]; then
	say "all ${#tests[@]} test(s) passed$([ "${#cached[@]}" -gt 0 ] && echo " (${#cached[@]} cached)") in $((t_total / 60))m$((t_total % 60))s$([ "$gpu" -eq 0 ] && echo ' (GPU tests not run: --gpu)')$([ "${#left_out[@]}" -gt 0 ] && echo " (${#left_out[@]} scenario tests not run: --scenario)")"
	exit 0
fi
bad "${#failed[@]} of ${#tests[@]} test(s) FAILED: ${failed[*]}$([ "$fail_fast" -eq 1 ] && echo " (--fail-fast: the rest did not run)")"
exit 1
