extends Node
class_name Successor

## Successor - Ghost Notes takes up new code without its window going: a fresh copy of the app starts out of sight, opens the note
## open here, builds its show and goes to the moment reached, and only then takes this one's place - its window where this one's
## is, playing on where this one stopped - and this one leaves. One that breaks or never gets ready is let go, and nothing here
## has changed.
##
## Asked for with F5, or in a checkout by touching [constant ASKED] (whoever changes the code does, once it compiles). Where that
## file names a folder, the fresh one runs from there: scripts/steady.sh copies the checkout into one of a few that no app runs
## from, checks it whole and names it, so that an open app never runs from files being changed. One asked for again while one is
## getting ready begins over, with the code as it is now. The place is handed over only at a quiet moment ([method _held_by]):
## never under an export, an upload, an agent at work, or someone typing.
##
## THE TWO NEVER WRITE AT ONCE. The fresh one is read-only ([member Settings.successor]) until the one before has saved and gone,
## then reads the settings again and may write ([method Settings.take_over]); what main keeps for a writing session (the history,
## the docs, what ghost installs) begins there, in [member taken].
##
## Nobody meets its window until then ([OutOfSight]).
##
## They speak by small files in a folder of their own: `state` (what is open, written by the one before as it starts the other),
## `ready` or `failed` (the fresh one's), `go` (the last state: the place is yours), `up` (its window shows), `gone` (the one
## before has saved everything).
##
## THE SHOW COMES ALONG: where it runs in a process of its own ([StageFront]), the fresh window has started one too, and the one
## before ends its own as it leaves, so both the panels and the show are the new code.
##
## Test: tests/app/successor_check.gd; two real ones, tests/app/out_of_sight_probe.sh; scripts/steady.sh for a copy to go to.

## Touched to ask for a fresh one (a checkout's).
const ASKED := "res://dist/fresh"
## How long of each frame a fresh one spends answering what builds its show (ms).
const ANSWERS := 60
## The flag a fresh one is started with: the folder they speak by.
const FLAG := "--successor"
## Out of sight until its time.
const AWAY := Vector2i(-20000, -20000)
## The longest a fresh one may take to get ready, and to show once told to (seconds).
const LONGEST := 240.0
const SHOW_LONGEST := 25.0
## How long its show must stand with nothing being made before it is ready (seconds).
const SETTLED := 0.6
## Nobody has typed for this long (msec).
const TYPING_MS := 4000

## The app's main node: what is open, and what opens it.
var main: Node
## A fresh one that may write now: what a writing session begins ([method main._begin_writing]).
var taken := Callable()

static var _leaving := ""            # the folder to say `gone` in, for the one going

var _dir := ""
var _fresh := false
var _pid := -1
var _from := ""                       # the project the fresh one runs from, "" this one's own
var _step := ""                      # the one before: getting, waiting, showing; the fresh one: opening, seeking, ready, placing
var _since := 0
var _still := 0.0
var _typed_ms := - TYPING_MS
var _said := ""
var _asked := 0                      # when the last asking was touched
var _state := {}
var _told := 0.0                      # when it last said what its show is held for


func _ready() -> void:
	_fresh = not Settings.successor.is_empty()
	if _fresh:
		_dir = Settings.successor
		_state = _read("state")
		_enter("opening")
		AudioServer.set_bus_mute(0, true)
		return
	_lead_now()
	if OS.has_feature("editor") and not Settings.is_read_only():
		FileWatch.watch(ASKED, self, _touched)


# The one before looks at how the fresh one stands a few times a second, never in a frame's work.
func _lead_now() -> void:
	var every := Timer.new()
	every.wait_time = 0.1
	every.autostart = true
	every.timeout.connect(func() -> void:
		if not _fresh and not _step.is_empty():
			_lead())
	add_child(every)


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	_typed_ms = Time.get_ticks_msec()


## (Masking has an F5 of its own, its reload)
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or k.keycode != KEY_F5 or _fresh or main.get(&"_mask_editor") != null:
		return
	if not (k.ctrl_pressed or k.alt_pressed or k.meta_pressed):
		get_viewport().set_input_as_handled()
		# (from a copy, the newest whole one there is; from the checkout, the checkout as it is now)
		ask(named() if Boot.checkout() != Boot.project_dir() else "")


func _exit_tree() -> void:
	if _pid > 0 and _step != "showing":
		OS.kill(_pid)
		Files.remove_tree(_dir)


## [constant ASKED] was touched: one touch asks once, however often it is told of.
func _touched(_path: String) -> void:
	var at := FileAccess.get_modified_time(ASKED)
	if at == _asked or at == 0:
		return
	_asked = at
	ask(named())


## The project folder [constant ASKED] names, "" where it names none there is.
static func named() -> String:
	var at := FileAccess.get_file_as_string(ASKED).strip_edges() if FileAccess.file_exists(ASKED) else ""
	return at if not at.is_empty() and FileAccess.file_exists(at.path_join("project.godot")) else ""


# --- the one before ---------------------------------------------------------------------------------------------------------

## A fresh one started behind this one, from the project in folder [param from] (this one's own where none is said); one getting
## ready already is let go first.
func ask(from := "") -> void:
	if _fresh or _step == "showing" or Settings.is_read_only() or Boot.handheld():
		return
	_let_go()
	_from = from
	_dir = OS.get_temp_dir().path_join("ghost_successor_%d_%d" % [OS.get_process_id(), Time.get_ticks_msec()])
	DirAccess.make_dir_recursive_absolute(_dir)
	_state = state()
	Files.write_json(_dir.path_join("state"), _state)
	var size: Array = _state["size"]
	var args := PackedStringArray(["--path", from]) if not from.is_empty() else Boot.project_args()
	args.append_array(PackedStringArray(["--position", "%d,%d" % [AWAY.x, AWAY.y], "--resolution", "%dx%d"
		% [int(size[0]), int(size[1])],
		"--", FLAG, _dir]))
	if not String(_state["note"]).is_empty():
		args.append_array(PackedStringArray(["--note", String(_state["note"])]))
	# It outlives this one by design; _exit_tree and its own watch on this one ([method _alone]) end it where it must not.
	_pid = Subprocess.start_detached(OS.get_executable_path(), args)
	if _pid <= 0:
		_let_go()
		_say("A fresh Ghost Notes could not be started.")
		return
	OutOfSight.hide(_pid, _dir)
	_enter("getting")
	_say("A fresh Ghost Notes is getting ready behind this one.")


## What is open here, for the one that takes over.
func state() -> Dictionary:
	var w := get_window()
	var timed := Spectrum.timed() and Spectrum.scrub_length() > 0.0
	var scroll := _scroll()
	return {"pid": OS.get_process_id(), "note": ProjectSettings.globalize_path(String(main.get(&"_note"))),
		"t": Spectrum.scrub_position() if timed else 0.0, "timed": timed, "playing": timed and Spectrum.transport_playing(),
		"at": [w.position.x, w.position.y], "size": [w.size.x, w.size.y], "mode": int(w.mode),
		"scroll": scroll.scroll_vertical if scroll != null else 0}


## Why the place is not handed over now, "" when it may be.
func _held_by() -> String:
	var why := String(main.call(&"leave_blocker"))
	if not why.is_empty():
		return "an export"
	var shell := Shell.of(self)
	if shell != null and shell.exporter != null and not String(shell.exporter.get(&"_state")) in ["idle", "done", "failed"]:
		return "an export"
	if AgentJobs.busy() > 0:
		return "an agent at work"
	var asked: Node = shell.get(&"assistant") if shell != null else null
	if asked != null and bool(asked.call(&"is_busy")):
		return "an agent at work"
	if shell != null and shell.feedback != null and bool(shell.feedback.call(&"is_open")):
		return "the feedback being written"
	if Time.get_ticks_msec() - _typed_ms < TYPING_MS:
		return "someone typing"
	return ""


func _lead() -> void:
	match _step:
		"getting":
			if _has("failed"):
				_give_up(String(_read("failed").get("why", "")))
			elif not OS.is_process_running(_pid):
				_give_up("it closed before it was ready")
			elif _has("ready"):
				_enter("waiting")
			elif _for() > LONGEST:
				_give_up("it was not ready in %d s" % int(LONGEST))
		"waiting":
			var why := _held_by()
			if not OS.is_process_running(_pid):
				_give_up("it stopped while it waited")
			elif String(main.get(&"_note")) != "" and ProjectSettings.globalize_path(String(main.get(&"_note"))) \
				!= String(_state["note"]) \
					or (String(main.get(&"_note")).is_empty() and not String(_state["note"]).is_empty()):
				ask.call_deferred(_from)  # (another note was opened meanwhile: begun over, on that)
			elif why.is_empty():
				_state = state()
				Spectrum.transport_pause()
				Files.write_json(_dir.path_join("go"), _state)
				_enter("showing")
			elif why != _said:
				_said = why
				_say("A fresh Ghost Notes is ready, and waits for %s." % why)
		"showing":
			if _has("up"):
				_leaving = _dir
				_step = ""
				# (its own from here: what is let go as this one leaves is never it)
				_pid = -1
				main.call(&"_shutdown")
			elif not OS.is_process_running(_pid) or _for() > SHOW_LONGEST:
				OS.kill(_pid)
				if bool(_state["playing"]):
					Spectrum.transport_play()
				_give_up("it did not show")


func _let_go() -> void:
	if _pid > 0:
		OS.kill(_pid)
	_pid = -1
	_step = ""
	_said = ""
	if not _dir.is_empty():
		Files.remove_tree(_dir)
	_dir = ""


func _give_up(why: String) -> void:
	push_warning("ghost: the fresh Ghost Notes was let go: " + why)
	_step = ""
	_let_go()
	_say("The fresh Ghost Notes was let go: %s. This one carries on." % why)


## The one before has saved everything and goes now (main._shutdown's last word).
static func left() -> void:
	if not _leaving.is_empty():
		Files.write_text(_leaving.path_join("gone"), "gone")


# --- the fresh one ----------------------------------------------------------------------------------------------------------

func _follow(delta: float) -> void:
	if _step != "taking" and _alone():
		get_tree().quit()
		return
	if _step in ["opening", "seeking"] and Director.away == null and Spectrum.being_built():
		_answer()
	match _step:
		"opening":
			if not bool(_state.get("timed", false)):
				if _for() > 1.5 and not _stage_to_come() and not Spectrum.being_built():
					_enter("ready")
			elif not _stands(delta):
				if _for() > _told + 10.0:
					_told = _for()
					print("ghost successor: not up yet (%d s) - timed %s, %.0f s long, held for %s"
						% [int(_told), Spectrum.timed(),
						Spectrum.scrub_length(), ", ".join(Spectrum.held_for())])
			else:
				_go_to(float(_state["t"]))
				_enter("seeking")
		"seeking":
			if _stands(delta):
				_enter("ready")
		"ready":
			if not _has("ready"):
				Files.write_text(_dir.path_join("ready"), "ready")
			if _has("go"):
				_state = _read("go")
				if bool(_state.get("timed", false)):
					_go_to(float(_state["t"]))
				_enter("placing")
		"placing":
			if not bool(_state.get("timed", false)) or _stands(delta, 0.15) or _for() > SHOW_LONGEST * 0.5:
				_place()
				_enter("placed")
		"placed":
			# (the one before stays until this one is over it: never a moment with neither)
			if _for() > 0.6:
				_enter("taking")
				Files.write_text(_dir.path_join("up"), "up")
		"taking":
			if _has("gone") or _alone() or _for() > 15.0:
				_take()


## What workers ask of the drawing is answered over and over for [constant ANSWERS] of this frame: a mesh read back waits for the
## app's thread, once a frame by itself, and a city reads back thousands. Only for a window nobody sees yet;
## a stage in a process of its own ([StageFront]) answers for itself.
func _answer() -> void:
	var until := Time.get_ticks_msec() + ANSWERS
	while Time.get_ticks_msec() < until:
		RenderingServer.force_sync()
		OS.delay_usec(100)


## Whether the note open is to be shown by a process of its own that does not conduct yet ([StageFront]).
func _stage_to_come() -> bool:
	return main.get(&"_front") != null and main.get(&"_mask_editor") == null and Director.away == null \
		and not String(main.get(&"_note")).is_empty()


## Whether its show is up with nothing being made, and has been for [param settled] seconds.
func _stands(delta: float, settled := SETTLED) -> bool:
	var up := Spectrum.timed() and Spectrum.scrub_length() > 0.0 and not Spectrum.being_built()
	_still = _still + minf(delta, 0.1) if up else 0.0
	return _still >= settled


func _go_to(t: float) -> void:
	_still = 0.0
	if absf(Spectrum.scrub_position() - t) > 0.05:
		Spectrum.seek(t)


## Its window where the one before has its own, over it.
func _place() -> void:
	var w := get_window()
	var at: Array = _state["at"]
	var size: Array = _state["size"]
	w.unfocusable = false
	w.size = Vector2i(int(size[0]), int(size[1]))
	w.position = Vector2i(int(at[0]), int(at[1]))
	if int(_state["mode"]) != Window.MODE_WINDOWED:
		w.mode = int(_state["mode"]) as Window.Mode
	w.grab_focus()
	OutOfSight.show(OS.get_process_id(), int(_state.get("pid", 0)), w.position, _dir)
	var scroll := _scroll()
	if scroll != null:
		scroll.scroll_vertical = int(_state.get("scroll", 0))
	AudioServer.set_bus_mute(0, Boot.hushed(OS.get_environment("XAUTHORITY"), AudioServer.get_driver_name(), false))
	if bool(_state["playing"]):
		Spectrum.transport_play()


## The one before is gone: this is Ghost Notes now.
func _take() -> void:
	Settings.take_over()
	Files.remove_tree(_dir)
	_dir = ""
	_step = ""
	_fresh = false
	_lead_now()
	if OS.has_feature("editor"):
		FileWatch.watch(ASKED, self, _touched)
	if taken.is_valid():
		taken.call()
	print("ghost: took over from the one before")


## Whether the one before is no longer there (told only where the system lists its processes as files).
func _alone() -> bool:
	return DirAccess.dir_exists_absolute("/proc/self") \
		and not DirAccess.dir_exists_absolute("/proc/%d" % int(_state.get("pid", 0)))


# --- both -------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _fresh and not _step.is_empty():
		_follow(delta)


func _enter(step: String) -> void:
	_step = step
	_since = Time.get_ticks_msec()
	_still = 0.0
	print("ghost successor: %s (%.1f s)" % [step, Time.get_ticks_msec() * 0.001])


func _for() -> float:
	return float(Time.get_ticks_msec() - _since) * 0.001


func _has(word: String) -> bool:
	return FileAccess.file_exists(_dir.path_join(word))


func _read(word: String) -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join(word)))
	return got if got is Dictionary else {}


func _say(text: String) -> void:
	print("ghost successor: " + text)
	main.call(&"_say_for_a_moment", text)


## The open panel's scroll, null where none is open.
func _scroll() -> ScrollContainer:
	for n in get_tree().get_nodes_in_group(SidePanel.GROUP):
		var p := n as SidePanel
		if p != null and p.is_visible_in_tree():
			return p._scroll
	return null
