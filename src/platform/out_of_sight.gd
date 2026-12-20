extends RefCounted
class_name OutOfSight

## OutOfSight - another process's window kept where nobody meets it, and shown when its time comes: off the screens, clear, on no
## taskbar or switcher, the keyboard left with whoever had it. It goes on drawing at its full rate, as a minimized one does not.
##
## KWin puts a window that asks for a place off the screens at their corner, with the keyboard and a taskbar entry, so there it is
## KWin itself that is told, by a script of its own. A program started through [method behind] has KWin told before it begins, so
## no window of it is ever seen; [method hide] tells it of one running already. Elsewhere the window's own asking ([Boot]) is all
## there is.
##
## THE SCRIPTS ARE RUN BY `start`, WHICH RUNS WHATEVER IS LOADED AND NOT YET RUNNING, never by number: KWin gives a number again
## once a script is unloaded, and the wrong one answers.
##
## Test: tests/platform/out_of_sight_unit.gd; seen in a KWin with no screen by tests/app/out_of_sight_probe.sh.

const HIDE := """const pid = %d;
let last = workspace.activeWindow;
function away(w) {
	if (w.pid !== pid) return;
	w.opacity = 0; w.skipTaskbar = true; w.skipSwitcher = true; w.skipPager = true; w.keepBelow = true;
	off(w);
	// (it may move or size itself while it opens)
	w.frameGeometryChanged.connect(() => off(w));
}
function off(w) {
	const g = w.frameGeometry;
	if (g.x > -19000) w.frameGeometry = {x: -20000, y: -20000, width: g.width, height: g.height};
}
function kept(w) {
	if (w && w.pid === pid) { if (last) workspace.activeWindow = last; }
	else if (w) last = w;
}
workspace.windowList().forEach(away);
workspace.windowAdded.connect(away);
workspace.windowActivated.connect(kept);
workspace.windowRemoved.connect(w => { if (w === last) last = null; });
kept(workspace.activeWindow);
"""
const SHOW := """for (const w of workspace.windowList()) if (w.pid === %d) {
	const g = w.frameGeometry, of = workspace.windowList().find(o => o.pid === %d && o.normalWindow);
	w.frameGeometry = of ? of.frameGeometry : {x: %d, y: %d, width: g.width, height: g.height};
	w.keepBelow = false; w.skipTaskbar = false; w.skipSwitcher = false; w.skipPager = false; w.opacity = 1;
	workspace.activeWindow = w;
}
"""
const CALL := "busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting "


## A shell that has its own number put in the script ($1 its folder), KWin told, and then becomes the program: the number is the
## program's, whose window KWin knows before there is one.
const BEHIND := """d="$1"; shift; sed "s/@PID@/$$/g" "$d/hide.js" > "$d/hide_$$.js"
for c in "loadScript ss $d/hide_$$.js ghost_hide_$$" start; do
	busctl --user --timeout=3 call org.kde.KWin /Scripting org.kde.kwin.Scripting $c >/dev/null 2>&1
done
exec "$@"
"""


## Whether the windows here are KWin's to place.
static func here() -> bool:
	return OS.get_name() == "Linux" and OS.get_environment("XDG_CURRENT_DESKTOP").contains("KDE")


## The program and arguments [param argv] as they are started for its windows to be out of sight from before the first is up; the
## number it is started under is its own. [param dir] (no space in its name) holds the script.
static func behind(argv: PackedStringArray, dir: String) -> PackedStringArray:
	if not here() or dir.contains(" "):
		return argv
	Files.write_text(dir.path_join("hide.js"), HIDE.replace("%d", "@PID@"))
	return PackedStringArray(["sh", "-c", BEHIND, "sh", dir]) + argv


## The windows of process [param pid] are out of sight from now on, one not up yet as it comes up. [param dir] holds the script.
static func hide(pid: int, dir: String) -> void:
	_run(dir.path_join("hide.js"), HIDE % pid, "ghost_hide_%d" % pid, "")


## ...and shown, where process [param before]'s window is (its top left at [param at] where it has none), with the keyboard.
static func show(pid: int, before: int, at: Vector2i, dir: String) -> void:
	_run(dir.path_join("show.js"), SHOW % [pid, before, at.x, at.y], "ghost_show_%d" % pid, "ghost_hide_%d" % pid)


## Script [param text] written to [param path] and run as [param name], script [param ends] unloaded first.
static func _run(path: String, text: String, name: String, ends: String) -> void:
	if not here():
		return
	Files.write_text(path, text)
	Subprocess.start_detached("sh", PackedStringArray(["-c", commands(path, name, ends)]))


## The shell's line for it, which ends by itself.
static func commands(path: String, name: String, ends: String) -> String:
	var out := PackedStringArray()
	if not ends.is_empty():
		out.append(CALL + "unloadScript s " + ends)
	out.append(CALL + "loadScript ss '%s' %s" % [path.replace("'", "'\\''"), name])
	out.append(CALL + "start")
	return "{ " + "; ".join(out) + "; } >/dev/null 2>&1"
