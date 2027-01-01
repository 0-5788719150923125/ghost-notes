extends RefCounted
class_name Background

## Background - a program of this app's that gives way to everything else on the machine until it is to be what the person uses:
## [method lower] starts it so, with all it starts in turn, and [method raise] makes it an ordinary one.
##
## Linux alone, and only where the system lets a person raise again what they lowered (the limit `Max nice priority`, 20 or more):
## elsewhere it runs as any other, for one that could not be raised would be slow for as long as it is open. A thread has a
## priority of its own there, so every thread of every process below it is raised; those that lowered themselves further stay as
## they are. While it is lowered a crash of it writes no core: the memory of a whole show is seconds of a full disk.
##
## A PROGRAM THAT BUILDS WORLDS HAS A MEMORY OF ITS OWN SIZE ([method within]): past [constant MEMORY] of the machine's, or
## [constant SWAP_GB] put out to disk, the system ends it and it alone. Without that a runaway takes the whole machine with it,
## every window on the screen waiting for a full disk. Each has such a group of its own, whoever started it, so their limits do not
## add up to the machine's: one started BESIDE another as large is held to what is free then, less [constant SPARE_GB], until
## [method lift] gives it the rest. What it frees goes back to the system at once ([constant _WITHIN]): a world is built by many
## threads from large pieces soon let go, and the C library would otherwise keep as much again as is in use.
##
## The graphics card knows no priorities: what draws there holds itself to a share ([CardShare]).
##
## Test: tests/platform/background_check.gd.

## Its niceness while it gives way; nothing else here uses the number, which tells its threads from those lowered for good.
const GIVES := 15

const _LOWER := '''w=$(cut -d" " -f19 /proc/$$/stat 2>/dev/null); l=$(sed -n "s/^Max nice priority *\\([0-9a-z]*\\).*/\\1/p" /proc/$$/limits 2>/dev/null)
if [ "${w:-99}" -lt %d ] && { [ "$l" = unlimited ] || [ "${l:-0}" -ge $((20 - w)) ]; }; then
	renice -n %d -p $$ >/dev/null 2>&1 && export GHOST_WAS_NICE="$w"; ulimit -S -c 0
fi
exec "$@"
'''
# $1 the process, $2 its niceness before. Twice: a thread begun meanwhile has the priority of the one that began it.
const _RAISE := '''for i in 1 2; do
	ps -eLo pid=,ppid=,tid=,ni= | awk -v me="$1" '{ up[$1] = $2; of[NR] = $1; t[NR] = $3; n[NR] = $4 }
		END { for (i = 1; i <= NR; i++) if (n[i] == %d) { p = of[i]; while (p > 1 && p != me) p = up[p]; if (p == me) print t[i] } }' \\
		| xargs -r renice -n "$2" -p >/dev/null 2>&1
	sleep 0.2
done
prlimit --pid "$1" --core="$(prlimit --pid "$1" --core --output HARD --noheadings | tr -d ' '):" >/dev/null 2>&1
'''


## The program and arguments [param argv] as they are started to give way; the number it is started under is its own.
static func lower(argv: PackedStringArray) -> PackedStringArray:
	if OS.get_name() != "Linux":
		return argv
	return PackedStringArray(["sh", "-c", _LOWER % [GIVES, GIVES], "sh"]) + argv


## How much of the machine's memory one program may hold, and how much of it on disk (GB).
const MEMORY := 0.6
const SWAP_GB := 2
## ...and what is left to everything else on the machine by one started beside another (GB).
const SPARE_GB := 3.0

# A group of its own for what follows, where the person's systemd makes them; else the program as it is. The number stays its own.
# Its words are passed as they are: systemd-run would otherwise read `$$` and `$NAME` in them as its own. The C library gives
# back at once each piece of this size or more.
const _WITHIN := '''export MALLOC_MMAP_THRESHOLD_=262144
if systemd-run --user --scope -q --collect --expand-environment=no true 2>/dev/null; then
	exec systemd-run --user --scope -q --collect --expand-environment=no -p MemoryMax=%s -p MemorySwapMax=%dG -- "$@"
fi
exec "$@"
'''


## The program and arguments [param argv] as they are started to be held to their own memory, with all they start in turn; the
## number it is started under is its own. [param beside] another as large, they have no more than is free now.
static func within(argv: PackedStringArray, beside := false) -> PackedStringArray:
	if OS.get_name() != "Linux":
		return argv
	return PackedStringArray(["sh", "-c", _WITHIN % [most(beside), SWAP_GB], "sh"]) + argv


## The memory a program may hold, as systemd reads it.
static func most(beside: bool) -> String:
	var share := "%d%%" % int(MEMORY * 100.0)
	if not beside:
		return share
	var all := gigabytes("/proc/meminfo", "MemTotal:", 99.0) * MEMORY
	var free := maxf(room() - SPARE_GB, 1.0)
	return share if free >= all else "%dM" % int(free * 1024.0)


const _LIFT := '''for p in "$@"; do
	u=$(grep -o 'run-[^/]*[.]scope$' /proc/$p/cgroup 2>/dev/null | tail -1)
	[ -n "$u" ] && systemctl --user set-property --runtime "$u" MemoryMax=%d%% >/dev/null 2>&1
done
'''


## Processes [param pids], started [method within] what was free beside another, held from here on as any is.
static func lift(pids: PackedInt32Array) -> void:
	if OS.get_name() == "Linux":
		var to := PackedStringArray(["-c", _LIFT % int(MEMORY * 100.0), "sh"])
		for pid in pids:
			if pid > 0:
				to.append(str(pid))
		Subprocess.start_detached("sh", to)


## This process and all it started are ordinary ones from here on; nothing where it was not lowered.
static func raise() -> void:
	var was := OS.get_environment("GHOST_WAS_NICE")
	if was.is_empty():
		return
	OS.unset_environment("GHOST_WAS_NICE")
	Subprocess.start_detached("sh", PackedStringArray(["-c", _RAISE % GIVES, "sh", str(OS.get_process_id()), was]))


## The lines of the system's own file [param path], which says it holds nothing until it is read.
static func told(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var f := FileAccess.open(path, FileAccess.READ)
	while f != null and not f.eof_reached():
		out.append(f.get_line())
	return out


## The memory free for a program more, in GB; 99 where that is not told.
static func room() -> float:
	return gigabytes("/proc/meminfo", "MemAvailable:", 99.0)


## The memory processes [param pids] hold that is theirs alone, in GB; 0 where that is not told.
static func held(pids: PackedInt32Array) -> float:
	var out := 0.0
	for pid in pids:
		if pid > 0:
			out += gigabytes("/proc/%d/status" % pid, "RssAnon:", 0.0)
	return out


## What the system's own file [param path] says of [param word], told there in kB; [param none] where it does not.
static func gigabytes(path: String, word: String, none: float) -> float:
	for line in told(path):
		if line.begins_with(word):
			return line.get_slice(":", 1).to_float() / 1048576.0
	return none
