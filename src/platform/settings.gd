extends Node

## Settings - the one owner of `user://ghost.cfg` (autoload).
##
## One in-memory copy, one writer, and persistence a control gets by construction: [method bind] loads the
## stored value into a control, connects its change signal and writes on every change, so a setting cannot be
## added without being saved. Separate owners doing load -> set -> save on the same file would forget to save a
## new control, clobber each other (an export renders in a second ghost process that reads at boot and writes
## at exit) and lose changes on a kill.
##
## Read-only in a render: an export boots a second ghost against the same file; it reads the session's settings
## and never writes them back. See [member _read_only].
##
## EACH CHANGE IS ANNOUNCED ([signal changed]), whoever wrote it, and what is bound to the setting follows it: a control
## [method bind] made shows the value written under it and runs its effect (`then`), so a later touch never writes the old
## value back; anything else follows by [method watch]. A PERSON'S CHANGE IS MARKED by who writes it: a bound control, or a
## choice written with [method write_by_hand], records a step (section, key, before, after) that Ctrl+Z takes back ([method
## steps], [method put_step]; the [Shell] walks them with a note's changes, by time). A plain [method write] - what the app
## keeps for itself (a note's path, a window's state, what it measured) - records none. A person's changes to one setting
## closer together than [constant STEP_QUIET_MS] are one step (a slider dragged), and so are their changes in one frame (a
## row of defaults). The steps are in memory, the session's; a process that may not write records none ([method records]).

const PATH := "user://ghost.cfg"

## Quiet period after the last change before the disk is touched, in ms. A slider DRAG must
## not write once per frame.
const DEBOUNCE_MS := 400
## The longest a change may go unwritten however busy the control is, in ms. A continuous drag keeps pushing the
## quiet period out, and a killed process never reaches its exit flush, so this bounds what a hard stop costs.
const MAX_DIRTY_MS := 2500
## A person's changes to one setting closer together than this (ms) are one step.
const STEP_QUIET_MS := 1200
## The most steps kept, the oldest let go.
const STEPS_KEPT := 300

## [param section]/[param key] changed from [param before] to [param after] (null: never set, or taken away), whoever wrote
## it; what is bound to it has followed already.
signal changed(section: String, key: String, before: Variant, after: Variant)

var _cfg := ConfigFile.new()
var _dirty := false
var _edit_ms := 0
var _dirty_since := 0
## True in a process that must never write: an export render and the offline analyzer boot the whole app
## against this same file (see exporter.gd).
var _read_only := false
## The folder a fresh Ghost Notes speaks by to the one it takes over from ([Successor]), "" for any other launch. It is read-only
## until [method take_over].
var successor := ""
## A folder scripts/check.sh names for a test's run: each process lists in `<folder>/<pid>` every key it reads,
## once, so the test cache keeps a pass on those values rather than on the whole of ghost.cfg.
var _reads_dir := OS.get_environment("GHOST_SETTINGS_READS")
var _reads_log: FileAccess = null
var _reads_seen := {}
## A person's changes, oldest first: `{n, at (unix seconds), ms, frame, changes: [{section, key, before, after}]}`.
var _steps: Array[Dictionary] = []
var _step_n := 0
## Whether a person's next change may join the newest step (closed by [method settle] and by a step put back).
var _step_open := false
## Steps recorded in a test's read-only process all the same ([method record_for_test]).
var _record_test := false
## What follows each setting: "section<TAB>key" -> [[WeakRef of its owner, () -> void]] ([method watch]).
var _followers := {}


# Whether this process may write is decided as the node is made, from the command line alone: a test script's first moments run
# before any autoload is ready, and what they ask must already be answered.
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--successor") and args.find("--successor") + 1 < args.size():
		successor = args[args.find("--successor") + 1]
	var why := _read_only_why()
	_read_only = not why.is_empty()
	if _read_only:
		print("ghost: settings are READ-ONLY in this process (%s)" % why)


func _enter_tree() -> void:
	Files.know_settings(self)


func _ready() -> void:
	_cfg.load(PATH)              # missing file is fine - everything falls back to its default


# Why this process must not write the author's settings; "" where it may.
static func _read_only_why() -> String:
	var args := OS.get_cmdline_user_args()
	# The two subprocesses an export spawns: the Movie Maker render (--export, which also carries --bake-file) and
	# the offline analyzer (--bake-song / --bake-out, see bake_runner.gd), plus the README recording (--showcase,
	# see showcase.gd). All boot the whole app against the user's own settings file.
	var why := ""
	if args.has("--apply-update") or args.has("--update-smoke-hold") or args.has("--export") \
			or args.has("--bake-file") or args.has("--bake-song") \
			or args.has("--showcase") or args.has("--export-smoke"):
		why = "a render"
	# A test probe must not edit the user's settings: run_boot_probe.sh boots the real app at a scene under tests/,
	# so a test that pokes a setter, or reads a default and hands it back, would persist it.
	elif is_probe_launch(OS.get_cmdline_args()):
		why = "a test"
	# ...and the tools that write the defaults' file or rewrite notes (main.gd), a second ghost beside the author's
	elif args.has("--write-defaults") or args.has("--rewrite-notes") or args.has("--rewrite-props") or args.has("--world"):
		why = "a tool"
	# ...and a fresh Ghost Notes while the one before it still has the place (Successor)
	elif args.has("--successor"):
		why = "until it takes over"
	# ...and the stage process ([StageMain]): the front is the one that writes
	elif args.has("--stage") or args.has("--still"):
		why = "the stage"
	# ...and the bricks' record ([AssemblyBake]) and a heap's pour ([PouredBake]), a second ghost with nothing to say to anyone's
	# settings
	elif OS.get_cmdline_args().has("res://src/world/assembly_bake.gd"):
		why = "the bricks' record"
	elif OS.get_cmdline_args().has("res://src/world/poured_bake.gd"):
		why = "a heap's pour"
	return why


## Is this process a test ([method Files.is_probe_launch]): a SceneTree gate has every autoload and would otherwise flush what it
## wrote into ghost.cfg.
static func is_probe_launch(args: PackedStringArray) -> bool:
	return Files.is_probe_launch(args)


## True in a process that must not write the user's things: an export render, the offline analyzer, a test
## probe. Public because [DocSource] also asks it before saving the voice into a document.
func is_read_only() -> bool:
	return _read_only


## True in a process that may keep what it makes out of the user's things ([method Files.made_writable]): one that may write
## them, the stage process - unless a test started it (`--keeps-nothing`) - and one that takes a paper's picture ([StillTaker]).
func keeps_made() -> bool:
	var args := OS.get_cmdline_user_args()
	return not _read_only or args.has("--still") or (args.has("--stage") and not args.has("--keeps-nothing"))


## The Ghost Notes before this one has saved and gone ([Successor]): the settings read again as it left them, what is bound to one
## that changed meanwhile following it, and this process may write them from now on.
func take_over() -> void:
	if successor.is_empty():
		return
	var before := _cfg
	_cfg = ConfigFile.new()
	_cfg.load(PATH)
	_read_only = is_probe_launch(OS.get_cmdline_args())
	_dirty = false
	for section in _cfg.get_sections():
		for key in _cfg.get_section_keys(section):
			# (a default of null is no default to it, and an error)
			var was: Variant = before.get_value(section, key) if before.has_section_key(section, key) else null
			var now: Variant = _cfg.get_value(section, key)
			if typeof(was) != typeof(now) or was != now:
				_follow(section, key)
				changed.emit(section, key, was, now)


## Let a test that is testing persistence write after all. Nothing else may call this.
func allow_writes_for_test() -> void:
	_read_only = false


## The config's copy is never shared, in either direction, which is why [method read] and [method write]
## duplicate containers. A Dictionary or Array is a reference type and `ConfigFile.set_value` keeps the reference
## it is handed, so sharing would (1) defeat the no-op guard in [method write] (a dictionary compared with itself
## is always equal, so nothing is marked dirty or flushed) and (2) let a caller that mutates what [method read]
## returned write into the config through a side door. Scalars pass through untouched.
##
## The stored value for [param section]/[param key], or [param dflt] when never set. Reads come from the
## in-memory copy.
func read(section: String, key: String, dflt: Variant) -> Variant:
	if not _reads_dir.is_empty():
		_note_read(section, key)
	return DataPath.copy(_cfg.get_value(section, key, dflt))


## [param values] as section [param section] of a file of their own at [param path], written at once: an export render's show
## settings ([method Director.write_show_settings]), handed to it rather than read from this file.
static func save_apart(path: String, section: String, values: Dictionary) -> Error:
	var cfg := ConfigFile.new()
	for key: Variant in values:
		var v: Variant = values[key]
		cfg.set_value(section, key, (v as Dictionary).duplicate(true) if v is Dictionary
			else ((v as Array).duplicate(true) if v is Array else v))
	return OK if Files.save_config(cfg, path).is_empty() else ERR_FILE_CANT_WRITE


## ...and back: the file at [param path], or null (said) where it cannot be read.
static func load_apart(path: String) -> ConfigFile:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		push_error("ghost: the settings at %s could not be read (error %d)" % [path, err])
		return null
	return cfg


## Whether this key has ever been stored. An empty string is still a user's stored choice.
func has(section: String, key: String) -> bool:
	if not _reads_dir.is_empty():
		_note_read(section, key)
	return _cfg.has_section_key(section, key)


## Every section there is.
func sections() -> PackedStringArray:
	return _cfg.get_sections()


## One line a key, `section<TAB>key`, the first time this process reads it (see [member _reads_dir]).
func _note_read(section: String, key: String) -> void:
	var line := section + "\t" + key
	if _reads_seen.has(line):
		return
	_reads_seen[line] = true
	if _reads_log == null:
		_reads_log = Files.stream(_reads_dir.path_join(str(OS.get_process_id())))
		if _reads_log == null:
			_reads_dir = ""
			return
	_reads_log.store_line(line)
	_reads_log.flush()


## Remember [param value] (null takes the key away), as the app keeps it for itself: no step recorded. Writing an unchanged
## value is a no-op, so this is safe to call from a signal that fires every frame of a drag.
func write(section: String, key: String, value: Variant) -> void:
	_put(section, key, value, false)


## A person's choice of [param value] for [param section]/[param key]: written as [method write] writes, and recorded as a
## step Ctrl+Z takes back.
func write_by_hand(section: String, key: String, value: Variant) -> void:
	_put(section, key, value, true)


func _put(section: String, key: String, value: Variant, by_hand: bool) -> void:
	# Compared before the copy is taken, so it is a real content comparison against an independent stored copy.
	var had := _cfg.has_section_key(section, key)
	if (had and _cfg.get_value(section, key) == value) or (not had and value == null):
		return
	var before: Variant = DataPath.copy(_cfg.get_value(section, key)) if had else null
	_cfg.set_value(section, key, DataPath.copy(value))
	_edit_ms = Time.get_ticks_msec()
	if not _dirty:
		_dirty_since = _edit_ms
	_dirty = true
	if by_hand:
		_record(section, key, before, DataPath.copy(value))
	_follow(section, key)
	changed.emit(section, key, before, DataPath.copy(value))


# --- a person's steps -----------------------------------------------------------------------------

## Whether this process records a person's steps and puts them back: one that may write, or a test that asked.
func records() -> bool:
	return _record_test or not _read_only


## Let a test's read-only process record and put back steps, still never writing the file ([param on] false stops). Nothing
## but a test may call this.
func record_for_test(on := true) -> void:
	_record_test = on


func _record(section: String, key: String, before: Variant, after: Variant) -> void:
	if not records():
		return
	var now := Time.get_ticks_msec()
	var frame := Engine.get_process_frames()
	if _step_open and not _steps.is_empty():
		var last: Dictionary = _steps.back()
		var changes: Array = last["changes"]
		var same := -1
		for i in changes.size():
			if String((changes[i] as Dictionary)["section"]) == section and String((changes[i] as Dictionary)["key"]) == key:
				same = i
		if int(last["frame"]) == frame or (same >= 0 and changes.size() == 1 and now - int(last["ms"]) < STEP_QUIET_MS):
			if same >= 0:
				(changes[same] as Dictionary)["after"] = after
			else:
				changes.append({"section": section, "key": key, "before": before, "after": after})
			last["ms"] = now
			last["frame"] = frame
			return
	_step_n += 1
	_steps.append({"n": _step_n, "at": Time.get_unix_time_from_system(), "ms": now, "frame": frame,
		"changes": [{"section": section, "key": key, "before": before, "after": after}]})
	if _steps.size() > STEPS_KEPT:
		_steps.remove_at(0)
	_step_open = true


## A person's next change begins a step of its own (before an undo, so the step it takes back is whole).
func settle() -> void:
	_step_open = false


## A person's steps, newest first: `[{n, at, changes: [{section, key, before, after}]}]`, copies.
func steps() -> Array:
	var out: Array = []
	for i in range(_steps.size() - 1, -1, -1):
		var st: Dictionary = _steps[i]
		out.append({"n": st["n"], "at": st["at"], "changes": (st["changes"] as Array).duplicate(true)})
	return out


## Step [param n] ([method steps]) put back: each setting it changed to its value before ([param back]) or after, written as
## the app writes (no step of its own) and followed by what is bound to it. "" done, else why not.
func put_step(n: int, back: bool) -> String:
	var at := -1
	for i in _steps.size():
		if int(_steps[i]["n"]) == n:
			at = i
	if at < 0:
		return "that change is no longer kept"
	_step_open = false
	var changes: Array = (_steps[at]["changes"] as Array).duplicate(true)
	if back:
		changes.reverse()
	for d: Dictionary in changes:
		_put(String(d["section"]), String(d["key"]), d["before"] if back else d["after"], false)
	return ""


# --- what follows a setting -----------------------------------------------------------------------

## [param then] (`() -> void`) runs each time [param section]/[param key] changes, whoever wrote it, while [param owner]
## lives.
func watch(owner: Object, section: String, key: String, then: Callable) -> void:
	var k := section + "\t" + key
	var list: Array = _followers.get(k, [])
	list.append([weakref(owner), then])
	_followers[k] = list


## Everything [param owner] follows let go of.
func unwatch(owner: Object) -> void:
	for k: Variant in _followers.keys():
		var kept := (_followers[k] as Array).filter(func(f: Array) -> bool: return (f[0] as WeakRef).get_ref() != owner)
		if kept.is_empty():
			_followers.erase(k)
		else:
			_followers[k] = kept


func _follow(section: String, key: String) -> void:
	var k := section + "\t" + key
	if not _followers.has(k):
		return
	var live := (_followers[k] as Array).filter(func(f: Array) -> bool: return (f[0] as WeakRef).get_ref() != null)
	if live.is_empty():
		_followers.erase(k)
		return
	_followers[k] = live
	for f: Variant in live:
		((f as Array)[1] as Callable).call()


## Write now, whatever the debounce thinks. Called at every exit path; safe to call when
## nothing is pending.
func flush() -> void:
	if not _dirty or _read_only:
		_dirty = false
		return
	_dirty = false
	var err := Files.save_config(_cfg, PATH)
	if not err.is_empty():
		push_warning("ghost: could not save settings: " + err)


func _process(_delta: float) -> void:
	if not _dirty:
		return
	var now := Time.get_ticks_msec()
	if now - _edit_ms >= DEBOUNCE_MS or now - _dirty_since >= MAX_DIRTY_MS:
		flush()


func _exit_tree() -> void:
	flush()


func _notification(what: int) -> void:
	# The window's close button, the app being backgrounded on a platform that can kill it, and a plain quit.
	if what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_PREDELETE:
		flush()


## Bind a control to a setting: loads the stored value into [param control], connects its change signal and
## writes on every change, a person's ([method write_by_hand]); and the control follows the setting, showing a value written
## under it ([method watch]).
##
## [param keys] is for an [OptionButton] whose choice must survive the list being reordered or added to: give it
## the stable keys behind the items (a registry's keys) and the setting stores the key rather than the index
## (right only for a list that can never change). [param then] (`(value) -> void`) is the setting's effect, run each time it
## changes, from the control or written under it. Returns the control, so a builder can bind inline.
func bind(control: Control, section: String, key: String, dflt: Variant,
		keys: Array = [], then := Callable()) -> Control:
	_show(control, read(section, key, dflt), keys)
	if control is Range:                       # HSlider, VSlider, SpinBox, ProgressBar
		(control as Range).value_changed.connect(func(v: float) -> void: write_by_hand(section, key, v))
	elif control is OptionButton:
		var o := control as OptionButton
		if keys.is_empty():
			o.item_selected.connect(func(i: int) -> void: write_by_hand(section, key, i))
		else:
			o.item_selected.connect(func(i: int) -> void:
				write_by_hand(section, key, keys[i] if i < keys.size() else dflt))
	elif control is BaseButton:                 # CheckBox, CheckButton, a toggle Button
		(control as BaseButton).toggled.connect(func(on: bool) -> void: write_by_hand(section, key, on))
	elif control is LineEdit:
		(control as LineEdit).text_changed.connect(func(t: String) -> void: write_by_hand(section, key, t))
	elif control is TextEdit:
		var te := control as TextEdit
		te.text_changed.connect(func() -> void: write_by_hand(section, key, te.text))
	else:
		push_warning("ghost: Settings.bind cannot persist a %s" % control.get_class())
		return control
	watch(control, section, key, func() -> void:
		var v: Variant = read(section, key, dflt)
		_show(control, v, keys)
		if then.is_valid():
			then.call(v))
	return control


## [param v] shown on [param control] without its change signal ([param keys] as [method bind] has them).
func _show(control: Control, v: Variant, keys: Array) -> void:
	if control is Range:
		var r := control as Range
		r.set_value_no_signal(clampf(float(v), r.min_value, r.max_value) if v != null else r.min_value)
	elif control is OptionButton:
		var o := control as OptionButton
		o.select(clampi(int(v), 0, maxi(0, o.item_count - 1)) if keys.is_empty() and v != null else maxi(0, keys.find(v)))
	elif control is BaseButton:
		(control as BaseButton).set_pressed_no_signal(bool(v) if v != null else false)
	elif control is LineEdit:
		if (control as LineEdit).text != str(v if v != null else ""):
			(control as LineEdit).text = str(v if v != null else "")
	elif control is TextEdit:
		if (control as TextEdit).text != str(v if v != null else ""):
			(control as TextEdit).text = str(v if v != null else "")
