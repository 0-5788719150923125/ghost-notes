extends Node
class_name Successor

## Successor - Ghost Notes takes up new code without its window going: a fresh copy of the app starts out of sight, opens the note
## open here, builds its show and goes to the moment reached, and only then takes this one's place - its window where this one's
## is, playing on where this one stopped - and this one leaves. One that breaks or never gets ready is let go, and nothing here
## has changed.
##
## Asked for with F5, or in a checkout by touching [constant ASKED], as [NewCode] has done by itself once the code has changed.
## Where that file names a folder, the fresh one runs from there: scripts/steady.sh copies the checkout into one of a few that no
## app runs from and names it, so that an open app never runs from files being changed. THE FRESH ONE GETS READY WHILE ITS COPY IS
## CHECKED, and takes no place before that passed ([method checked]); one that does not pass is let go. One asked for again while
## one is getting ready begins over, with the code as it is now. The place is handed over only at a quiet moment ([method
## _held_by]): never under an export, an upload, an agent at work, or someone typing. NONE IS STARTED BESIDE AN EXPORT, which
## needs the machine's memory and its graphics card: one asked for then begins once that is over ([method _put_off]). ONE NOBODY
## PRESSED F5 FOR WAITS FOR MORE ([method _in_use]) - a show that plays, a window left open, a note being written; F5 then has it
## at once. F5 again while one is getting ready changes nothing: what is made so far is kept.
##
## IT IS SHOWN FROM ITS FIRST MOMENT TO ITS LAST ([method _tell], a [ProgressNotice]): for how long it has been at it, how long
## the last ones took, and what it waits for.
##
## THE TWO NEVER WRITE AT ONCE. The fresh one is read-only ([member Settings.successor]) until the one before has saved and gone,
## then reads the settings again and may write ([method Settings.take_over]); what main keeps for a writing session (the history,
## the docs, what ghost installs) begins there, in [member taken].
##
## Nobody meets its window until then ([OutOfSight]), nor what it costs: until it is handed the place it gives way to everything
## else on the machine ([Background]) and draws seldom. The app open is never slower for it; it is the later for that. TWO
## SHOWS STAND AT ONCE MEANWHILE, so one is begun only where there is memory for a second as large as this ([method _short]), is
## held to what is free ([method Background.within]), and is let go where the machine comes short all the same: it begins once
## there is room.
##
## They speak by small files in a folder of their own: `state` (what is open, written by the one before as it starts the other),
## `ready` or `failed` (the fresh one's), `go` (the last state: the place is yours), `up` (its window shows), `agents` (the
## Assistant's runs, which go on: [method Assistant.hand_on]), `gone` (the one before has saved everything).
##
## THE SHOW COMES ALONG: where it runs in a process of its own ([StageFront]), the fresh window has started one too, and the one
## before ends its own as it leaves, so both the panels and the show are the new code.
##
## Test: tests/app/successor_check.gd; two real ones, tests/app/out_of_sight_probe.sh; scripts/steady.sh for a copy to go to.

## Touched to ask for a fresh one (a checkout's).
const ASKED := "res://dist/fresh"
## How long of each frame a fresh one spends answering what builds its show (ms).
const ANSWERS := 60
## The most frames a second its window is drawn, until it is handed the place.
const HIDDEN_FPS := 20
## Whether changed code is taken up with nobody pressing F5.
const BY_ITSELF := true
## The flag a fresh one is started with: the folder they speak by.
const FLAG := "--successor"
## How much more than the show open here a fresh one holds while it is made, and the least that is ever free beside it (GB).
const LARGER := 1.5
const LEAST_GB := 1.5
## Out of sight until its time.
const AWAY := Vector2i(-20000, -20000)
## The longest a fresh one may take to get ready, giving way to all else, and to show once told to (seconds).
const LONGEST := 600.0
const SHOW_LONGEST := 25.0
## How long its show must stand with nothing being made before it is ready (seconds): longer than a stage held up in one frame
## goes unnoticed ([constant LinkedProcess.QUIET_S]), which looks as if nothing were being made.
const SETTLED := 2.5
## ...and how long an open note is given to bring a show, where none was up as the fresh one was asked for.
const SHOWLESS := 20.0
## Nobody has typed for this long (msec).
const TYPING_MS := 4000
## ...and nobody has pressed a mouse button, for one that comes by itself.
const CLICKED_MS := 3000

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
var _clicked_ms := - CLICKED_MS
var _pressed := false                 # the fresh one was asked for by F5
var _later := Callable()              # what was asked for under an export, done once that is over
## Whether an export is being made here.
var exporting := func() -> bool:
	var shell := Shell.of(self)
	return shell != null and shell.exporter != null and bool(shell.exporter.call(&"making"))
## The memory free, and what the app open holds with its show (GB); a test's own.
var room := Background.room
var holds := func() -> float:
	var front := main.get(&"_front") as StageFront
	return Background.held(PackedInt32Array([OS.get_process_id(), front.pid() if front != null else 0]))
var _took := 1.0                      # how many times as much as thought one came to need
var _new_code: NewCode = null
var _notice: ProgressNotice = null
var _began := 0                       # when what is shown began (msec), 0 for nothing
var _usual := 0.0                     # ...and how long such have taken (seconds)
var _said := ""
var _askings := 0
var _asked := 0                      # when the last asking was touched
var _state := {}
var _draws_all := 0                   # the most frames a second, shown
var _told := 0.0                      # when it last said what its show is held for


func _ready() -> void:
	_fresh = not Settings.successor.is_empty()
	if _fresh:
		_dir = Settings.successor
		_state = _read("state")
		_enter("opening")
		AudioServer.set_bus_mute(0, true)
		_draws_all = CardShare.most
		CardShare.most = HIDDEN_FPS
		return
	_lead_now()
	_listen()


# New code is heard of from here on: asked for by whoever changed it, or noticed.
func _listen() -> void:
	if not OS.has_feature("editor") or Settings.is_read_only():
		return
	FileWatch.watch(ASKED, self, _touched)
	if NewCode.wanted():
		_new_code = NewCode.new()
		_new_code.held = func() -> String:
			if not BY_ITSELF:
				return "F5"
			if not _step.is_empty():
				return "a fresh one getting ready"
			# (two shows made at once take more than twice as long)
			if Spectrum.being_built():
				return "the show being made"
			if not _short().is_empty():
				return "memory"
			return _held_by()
		add_child(_new_code)


# The one before looks at how the fresh one stands a few times a second, never in a frame's work.
func _lead_now() -> void:
	var every := Timer.new()
	every.wait_time = 0.1
	every.autostart = true
	every.timeout.connect(func() -> void:
		if _fresh:
			return
		if not _step.is_empty():
			_lead()
		_take_up_later()
		_tell())
	add_child(every)


## Whether [param what] waits, an export being made or too little memory free: it is done once it can be, the last one asked for
## alone.
func _put_off(what: Callable) -> bool:
	var short := "" if exporting.call() else _short()
	if not exporting.call() and short.is_empty():
		return false
	if not _later.is_valid():
		_say("An export is being made: Ghost Notes updates once it is over." if short.is_empty()
			else "Ghost Notes updates once there is memory for it: %s." % short)
	_later = what
	return true


## What is missing for a second show beside this one, "" where there is room for it.
func _short() -> String:
	var wants := float(holds.call()) * LARGER * _took + Background.SPARE_GB
	var free := float(room.call())
	return "" if free >= wants else "%.0f GB free, about %.0f needed" % [floorf(free), ceilf(wants)]


func _take_up_later() -> void:
	if not _later.is_valid() or exporting.call() or not _short().is_empty():
		return
	var what := _later
	_later = Callable()
	what.call()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_clicked_ms = Time.get_ticks_msec()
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
		press()


## A fresh one wanted now: the checkout as it is, or from a copy the newest whole one - made first where the code has changed.
func press() -> void:
	_pressed = true
	if not _step.is_empty() or (_new_code != null and _new_code.copying()) or _put_off(press):
		return
	if Boot.checkout().simplify_path() == Boot.project_dir().simplify_path():
		ask()
	elif _new_code == null or not await _new_code.take_up():
		ask(named())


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
	if _new_code != null and _new_code.began > 0:
		Settings.write("update", "copy", float(Time.get_ticks_msec() - _new_code.began) * 0.001)
	# (one getting ready goes on: what it lacks is noticed by itself once it is here)
	if _step.is_empty():
		ask(named())


## The project folder [constant ASKED] names, "" where it names none there is.
static func named() -> String:
	var at := FileAccess.get_file_as_string(ASKED).strip_edges() if FileAccess.file_exists(ASKED) else ""
	return at if not at.is_empty() and FileAccess.file_exists(at.path_join("project.godot")) else ""


# --- the one before ---------------------------------------------------------------------------------------------------------

## A fresh one started behind this one, from the project in folder [param from] (this one's own where none is said); one getting
## ready already is let go first.
func ask(from := "") -> void:
	if _fresh or _step == "showing" or Settings.is_read_only() or Boot.handheld() or _put_off(ask.bind(from)):
		return
	_let_go()
	_askings += 1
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
	var run := Background.within(Background.lower(OutOfSight.behind(PackedStringArray([OS.get_executable_path()]) + args, _dir)),
		true)
	OS.set_environment(CardShare.ROLE, "waiting")
	_pid = Subprocess.start_detached(run[0], run.slice(1))
	OS.set_environment(CardShare.ROLE, CardShare.role)
	if _pid <= 0:
		_let_go()
		_say("A fresh Ghost Notes could not be started.")
		return
	_enter("getting")
	if _began == 0:
		_begin(_launch())


## How the copy in [param from] stands with its check (scripts/steady.sh): 1 passed, -1 not fit, 0 still being checked. What is no
## copy has none to pass.
static func checked(from: String) -> int:
	if from.is_empty() or not FileAccess.file_exists(from.path_join(".copy_of")):
		return 1
	return 1 if FileAccess.file_exists(from.path_join(".whole")) else -1 if FileAccess.file_exists(from.path_join(".unfit")) \
		else 0


## What is open here, for the one that takes over.
func state() -> Dictionary:
	var w := get_window()
	var timed := Spectrum.timed() and Spectrum.scrub_length() > 0.0
	var scroll := _scroll()
	return {"pid": OS.get_process_id(), "note": ProjectSettings.globalize_path(String(main.get(&"_note"))),
		"t": Spectrum.scrub_position() if timed else 0.0, "timed": timed, "playing": timed and Spectrum.transport_playing(),
		"at": [w.position.x, w.position.y], "size": [w.size.x, w.size.y], "mode": int(w.mode),
		"scroll": scroll.scroll_vertical if scroll != null else 0, "pressed": _pressed}


## Why the place is not handed over now, "" when it may be.
func _held_by() -> String:
	var why := String(main.call(&"leave_blocker"))
	if not why.is_empty():
		return "an export"
	var shell := Shell.of(self)
	if shell != null and shell.exporter != null and bool(shell.exporter.call(&"at_work")):
		return "an export"
	if AgentJobs.busy() > 0:
		return "an agent at work"
	var asked: Node = shell.get(&"assistant") if shell != null else null
	if asked != null and bool(asked.call(&"is_busy")) and not bool(asked.call(&"can_hand")):
		return "an agent at work"
	if shell != null and shell.feedback != null and bool(shell.feedback.call(&"is_open")):
		return "the feedback being written"
	if Time.get_ticks_msec() - _typed_ms < TYPING_MS:
		return "someone typing"
	return "" if _pressed else _in_use()


## What somebody is in the middle of that the fresh one would not bring back, "" for nothing.
func _in_use() -> String:
	# (each may have been freed since: asked before it is held as a Node, which a freed one cannot be)
	if is_instance_valid(main.get(&"_mask_editor")):
		return "the mask editor"
	var list: Variant = main.get(&"_list")
	if is_instance_valid(list) and bool((list as Node).call(&"in_use")):
		return "a note being written"
	if Spectrum.timed() and Spectrum.transport_playing():
		return "the show to pause"
	var shell := Shell.of(self)
	if shell != null and shell.exporter != null and bool(shell.exporter.call(&"sending")):
		return "an upload"
	if shell != null and shell.get(&"browser") != null and (shell.get(&"browser") as BrowserPanel).has_page():
		return "the browser"
	if DisplayServer.get_window_list().size() > 1 or not get_viewport().get_embedded_subwindows().is_empty():
		return "the open window"
	if Time.get_ticks_msec() - _clicked_ms < CLICKED_MS or Input.get_mouse_button_mask() != 0:
		return "a click"
	return ""


func _lead() -> void:
	# (an export begun since has the machine: this one is let go, and begun over after it)
	if _step in ["getting", "waiting"] and exporting.call() and _put_off(ask.bind(_from)):
		_let_go()
		return
	# (...and so is one the machine has no memory for, before every window on it waits for a full disk)
	if _step in ["getting", "waiting"] and float(room.call()) < LEAST_GB:
		_took *= 1.5
		_put_off(ask.bind(_from))
		_let_go()
		return
	match _step:
		"getting":
			if checked(_from) < 0:
				_give_up("the new code does not pass its check")
			elif _has("failed"):
				_give_up(String(_read("failed").get("why", "")))
			elif not OS.is_process_running(_pid):
				_give_up("it closed before it was ready")
			elif _has("ready"):
				Settings.write("update", _kind(), _for())
				_enter("waiting")
			elif _for() > LONGEST:
				_give_up("it was not ready in %d s" % int(LONGEST))
		"waiting":
			var why := _held_by()
			if not OS.is_process_running(_pid):
				_give_up("it stopped while it waited")
			elif checked(_from) < 0:
				_give_up("the new code does not pass its check")
			elif checked(_from) == 0:
				_said = ""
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
		"showing":
			if _has("up"):
				_leaving = _dir
				_step = ""
				var shell := Shell.of(self)
				if shell != null and shell.get(&"assistant") != null:
					Files.write_json(_dir.path_join("agents"), (shell.get(&"assistant") as Node).call(&"hand_on", _pid))
				# (its own from here: what is let go as this one leaves is never it)
				_pid = -1
				main.call(&"_shutdown")
			elif not OS.is_process_running(_pid) or _for() > SHOW_LONGEST:
				OS.kill(_pid)
				if bool(_state["playing"]):
					Spectrum.transport_play()
				_give_up("it did not show")


# --- what is shown of it ------------------------------------------------------------------------------------------------------

## How long a launch takes is kept for one that opens a note and one that does not.
func _kind() -> String:
	return "home" if String(_state.get("note", "")).is_empty() else "note"


func _launch() -> float:
	return float(Settings.read("update", _kind(), 10.0 if _kind() == "home" else 40.0))


func _begin(usual: float) -> void:
	_began = Time.get_ticks_msec()
	_usual = usual


func _tell() -> void:
	var copying := _new_code != null and _new_code.copying()
	if copying and _began == 0:
		_state = {"note": String(main.get(&"_note"))}
		_begin(float(Settings.read("update", "copy", 60.0)) + _launch())
	# (a copy made is heard of a second or two after)
	if _step.is_empty() and not copying and (_began == 0 or _new_code == null or not _new_code.just_ended()):
		if _began > 0:
			_began = 0
			_pressed = false
			_notice.done()
		return
	if _notice == null:
		_notice = ProgressNotice.new()
		add_child(_notice)
	var took := float(Time.get_ticks_msec() - _began) * 0.001
	if _step == "waiting" and not _said.is_empty():
		_notice.say("Ghost Notes is updated, and waits for %s%s" % [_said, "" if _pressed else "  ·  F5 for it now"], 1.0)
	elif _step in ["waiting", "showing"]:
		_notice.say("Updating Ghost Notes", 1.0)
	else:
		_notice.say(line(took, _usual), ProgressNotice.share(took, _usual))


## How it stands [param took] seconds in, where it took [param usual] before.
static func line(took: float, usual: float) -> String:
	return "Updating Ghost Notes  ·  %d s, %s %d s" % [int(took), "of about" if took <= usual else "usually", ceili(usual)]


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
	if _pressed:
		_say("The fresh Ghost Notes was let go: %s. This one carries on." % why)


## The one before has saved everything and goes now (main._shutdown's last word).
static func left() -> void:
	if not _leaving.is_empty():
		Files.write_text(_leaving.path_join("gone"), "gone")


# --- the fresh one ----------------------------------------------------------------------------------------------------------

func _follow(delta: float) -> void:
	if _step != "taking" and _alone():
		# (nothing of it is to be kept, and the engine's own way out may fall over a show half made)
		_step = ""
		Subprocess.reap_all()
		OS.kill(OS.get_process_id())
		return
	if _step in ["opening", "seeking"] and Director.away == null and Spectrum.being_built():
		_answer()
	match _step:
		"opening":
			# (asked for before its show was up there, a note may have one all the same: it has none once nothing comes for long)
			if not bool(_state.get("timed", false)) and Spectrum.scrub_length() <= 0.0:
				_still = _still + minf(delta, 0.1) if not _stage_to_come() and not Spectrum.being_built() else 0.0
				if _still > (SETTLED if String(_state.get("note", "")).is_empty() else SHOWLESS):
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
				_come_forward()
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


## It is what the person uses from here: as quick as any, and drawing all it can.
func _come_forward() -> void:
	Background.raise()
	CardShare.most = _draws_all
	CardShare.become("used")
	var front := main.get(&"_front") as StageFront
	if front != null:
		front.seldom(false)
	Background.lift(PackedInt32Array([OS.get_process_id(), front.pid() if front != null else 0]))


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
	var shell := Shell.of(self)
	if shell != null and shell.get(&"assistant") != null:
		(shell.get(&"assistant") as Node).call(&"take_on", _read("agents"))
	Files.remove_tree(_dir)
	_dir = ""
	_step = ""
	_fresh = false
	_lead_now()
	_listen()
	if not bool(_state.get("pressed", true)):
		_say("Ghost Notes has new code.")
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
