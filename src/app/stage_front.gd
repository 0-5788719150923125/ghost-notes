extends TextureRect
class_name StageFront

## StageFront - the front's side of the stage process: it starts a Ghost Notes of its own out of sight ([StageMain], through
## [LinkedProcess]), has it open the note open here, shows the picture it sends, and conducts the transport from what it last
## heard (next/two_processes.md). NOTHING HERE WAITS FOR IT: a press is shown as done at once ([member _meant]) and the stage
## follows; a stage that hangs is said to, let go of and started again, at the moment it had reached.
##
##   var front := StageFront.new()         # under the window's own UI; main keeps it for as long as it lives
##   front.open(note)                      # ...put up, or closed with front.close()
##   front.conduct()                       # the transport and the [Director] answer for it, until close
##   front.place(rect)                     # where its picture is shown
##   front.send(&"live", {...})            # a panel's own word to it
##
## WHAT GOES TO THE STAGE: `open {note, values}`, `close`, `size {px, canvas, scale}`, `moved {note}`, `written` (the note's file
## was), `live {key, part, how}` (a card's part for the playing show), `value {key, value}` ([method Director.show_values]),
## `setting {section, key, value}`, `stale`, `resume {t, playing}` (where one that fell had got to), `play`, `pause`, `stop`,
## `seek {t}`, `step {frames}`, `next`, `hold {on}`, `entry {i, into}`, `board {board}`, `look {yaw, pitch, reach, rise}`, `pick
## {at}`, `ask {what, args}` ([ShowAsked]), `measure {on}` (what drawing it costs) and `report`. Each has its number `n`. WHAT
## COMES: `ready {pid, display, card}`, `state` (how it all stands and the number of the last word it did), `status {text}`,
## `ghost {w, h, px, light}` (what lies past a portrait frame, [GhostEye]), `answer {n, answer}`, and the pictures.
##
## WHILE AN EXPORT RENDERS ([member gives_way]) AND THE GRAPHICS CARD CANNOT HOLD BOTH ([method tight]), THE STAGE IS PUT AWAY: a
## card with no memory left takes the render down with it. Its last picture stays, and it is put up again at its moment after.
##
## Test: tests/app/stage_front_check.gd, tests/app/stage_process_check.gd (the two, for real).

# (named by their paths: the window compiles none of the world before a note is open)
const PICTURES := "res://src/world/prop_pictures.gd"
const ASKED := "res://src/world/show_asked.gd"
const SIDES := "res://src/show/ghost_sides.gd"
## A launch with this is the stage process.
const FLAG := "--stage"
const LOG := "user://logs/stage.log"
const ENGINE_LOG := "user://logs/stage_engine.log"
## How often the show's settings are looked at for a change to send (seconds).
const LOOK_EVERY := 0.05
## The most a picture's side is asked for (pixels).
const MOST_SIDE := 4096
## A press not yet answered is shown as done for this long at most (seconds).
const MEANT_S := 20.0
## How long its room is to be still before the picture is asked for at its size (seconds).
const STILL_S := 0.12

## How often an export under way is looked for (seconds).
const GIVES_EVERY := 1.0
## What a render takes of the card beside what its show takes on the stage - as many times as much, and this much more (GB) - for
## it is drawn several times larger.
const RENDER_TIMES := 2.0
const RENDER_MORE := 1.0

## What it says of itself, for the panel's status line.
signal said(text: String)
## It is over and starts no more ([param why]): the note is to be shown in this process.
signal gave_up(why: String)

## A test's: the argument a stage is started with beside the app's own.
static var more_args := PackedStringArray()
## ...and whether it wants one at all: any other test has the one process.
static var for_test := false

## Whether an export is rendering now ([method Exporter.rendering]).
var gives_way := Callable()
## It is put away for one.
var resting := false
var note := ""
## The note's document, as its panel holds it: written before the stage is to read it, and the stage told of each write.
var document: DocSource = null:
	set(v):
		document = v
		if v != null:
			v.written.connect(func() -> void: send(&"written"))
var state := {}
## The stage's own process (the one started may be what keeps it out of sight).
var stage_pid := -1
var _process_of: LinkedProcess = null
var _seldom := not Settings.successor.is_empty()  # ([method seldom])
var _away := ShowAway.new()
var _n := 0
var _meant := {}              # what a press will make so: state's key -> [value, the number of the word, when]
var _values := {}             # the show settings as last sent
var _look_in := 0.0
var _gives_in := 0.0
var _asked_away := false      # an export is rendering, as last looked
var _texture: ImageTexture = null
var _came: Image = null       # a picture not shown yet
var _played := false         # the show played, as last seen
var _pace := FramePace.new()      # how evenly its pictures are shown while it does
var _due := false             # the first picture of the note has not come
var _rect := Rect2()
var _sized := []
var _hung := false
var _still_in := -1.0         # until the size shown is asked for, -1 for nothing to ask
var _sides: Control = null     # the ghost beside a portrait picture ([GhostSides]), made with the first view of [GhostEye]'s


## Whether the stage is to run in a process of its own: chosen (as it is until somebody says otherwise), and possible here.
static func wanted() -> bool:
	if DisplayServer.get_name() == "headless" or not LinkedProcess.possible() or Settings.is_probe_launch(OS.get_cmdline_args()):
		return for_test and LinkedProcess.possible()
	return bool(Settings.read(Graphics.SECTION, Graphics.APART, true))


## Whether this launch is one.
static func is_stage() -> bool:
	return OS.get_cmdline_user_args().has(FLAG)


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_away.send = send


func _ready() -> void:
	Settings.changed.connect(_setting)
	_process_of = LinkedProcess.new()
	_process_of.called = "the stage"
	_process_of.log_path = log_of(LOG)
	_process_of.started.connect(_started)
	_process_of.said.connect(_heard)
	_process_of.quiet.connect(func(on: bool) -> void:
		_hung = on
		said.emit("The show is busy and answers when it can." if on else ""))
	_process_of.fell.connect(func(why: String) -> void:
		push_warning("ghost: the stage is started again: " + why)
		said.emit("The show stopped (%s) and is being put up again." % why))
	_process_of.lost.connect(func(why: String) -> void:
		close()
		gave_up.emit(why))
	add_child(_process_of)


## Where a stage writes its log [param path]: a test's in a file of its own, for the open app's stage is writing to that one.
static func log_of(path: String) -> String:
	return path.replace(".log", "_probe.log") if Settings.is_probe_launch(OS.get_cmdline_args()) else path


## The stage is started, ahead of a note. "" on its way, else why not.
func warm() -> String:
	if resting or _process_of.running():
		return ""
	var argv := Boot.project_args()
	argv.append_array(PackedStringArray(["--position", "-20000,-20000", "--resolution", "64x64", "--log-file",
		ProjectSettings.globalize_path(log_of(ENGINE_LOG))]))
	# (nothing is heard of a session nobody hears)
	if AudioServer.get_driver_name() == "Dummy" or (AudioServer.is_bus_mute(0) and Settings.successor.is_empty()):
		argv.append_array(PackedStringArray(["--audio-driver", "Dummy"]))
	argv.append_array(PackedStringArray(["--", FLAG]))
	if Settings.is_probe_launch(OS.get_cmdline_args()):
		argv.append("--keeps-nothing")
	argv.append_array(more_args)
	# (one nobody sees yet is put up beside another app's, as large)
	var hidden := Background.within(StageWindow.argv(OS.get_executable_path(), argv), _seldom)
	_process_of.program = hidden[0]
	_process_of.args = hidden.slice(1)
	# (it reads the settings as they are in the file)
	Settings.flush()
	return _process_of.start()


## The stage's process, 0 for none.
func pid() -> int:
	return _process_of.pid() if _process_of != null and _process_of.running() else 0


## Whether a card with [param free] GB left cannot hold a render of a show that takes [param stage] GB on the stage beside it.
static func tight(free: float, stage: float) -> bool:
	return free < stage * RENDER_TIMES + RENDER_MORE


# An export begun or over: the stage put away for it where the card is too small for both, and put up again after.
func _look_for_export() -> void:
	var on := gives_way.is_valid() and bool(gives_way.call())
	if on == _asked_away:
		return
	_asked_away = on
	if not on:
		rest(false)
		return
	var free: float = await Workers.away(CardShare.room, "the card's free memory", 99.0)
	if _asked_away and is_inside_tree() and tight(free, float(state.get("card", 0.0))):
		print("ghost: the stage is put away while the export renders: %.1f GB of the graphics card are free, and it has %.1f"
			% [free, float(state.get("card", 0.0))])
		rest(true)


## The stage put away ([param on]), its last picture left, or put up again at the moment it had reached.
func rest(on: bool) -> void:
	if on == resting:
		return
	resting = on
	if on:
		_process_of.stop()
		_away.lost()
		_meant = {}
		state["playing"] = false
		state["can_play"] = false
		Mixer.heard_away = Vector2.ONE * -80.0
		said.emit("The show is put away while the export renders, and comes back after.")
		return
	said.emit("")
	var why := warm()
	if not why.is_empty():
		gave_up.emit(why)


## Whether the show is drawn seldom there, as for a window nobody sees yet: it is made as fast, and the graphics card left to
## others.
func seldom(on: bool) -> void:
	_seldom = on
	if _process_of.running():
		send(&"seldom", {"on": on})


## [param path] opened there, in place of what was.
func open(path: String) -> String:
	note = path
	state = {}
	_away.lost()
	_meant = {}
	_came = null
	_due = true
	if not _process_of.running():
		return warm()
	_say_open()
	return ""


## The note has another name.
func moved(to: String) -> void:
	note = to
	send(&"moved", {"note": ProjectSettings.globalize_path(to)})


func _say_open() -> void:
	_values = Director.show_values().duplicate(true)
	send(&"open", {"note": ProjectSettings.globalize_path(note), "values": _values})
	_say_size(true)


## Nothing is shown any more; the stage itself stays, ready for the next note.
func close() -> void:
	if not note.is_empty():
		send(&"close")
	note = ""
	document = null
	state = {}
	_meant = {}
	visible = false
	_away.lost()
	Mixer.heard_away = Vector2.ONE * -80.0
	_let_go()


## The transport drives the stage, and what is asked of the [Director] about the show on screen is asked there.
func conduct() -> void:
	Director.away = _away
	(load(PICTURES) as GDScript).set(&"taken_away", Callable(load(ASKED) as GDScript, &"picture"))
	Graphics.away = func(on: bool) -> void: send(&"measure", {"on": on})
	Spectrum.conduct(self, {
		"play": func() -> void: _press(&"play", {"playing": true}),
		"pause": func() -> void: _press(&"pause", {"playing": false}),
		"stop": func() -> void: _press(&"stop", {"playing": false, "position": 0.0}),
		"seek": func(t: float) -> void: _press(&"seek", {"position": t}, {"t": t}),
		"step": func(n: int) -> void: send(&"step", {"frames": n}),
		"playing": _now.bind("playing", false),
		"can_play": _now.bind("can_play", false),
		"can_stop": _now.bind("can_stop", false),
		"position": _now.bind("position", 0.0),
		"length": _now.bind("length", 0.0),
		"ahead": _now.bind("ahead", -1.0),
		"stale": _now.bind("stale", false),
		"stepping": _now.bind("stepping", false),
		"held": _held,
		"audio": _now.bind("audio", ""),
		"song": _now.bind("song", 0.0),
	})


func _exit_tree() -> void:
	_let_go()


func _let_go() -> void:
	if Director.away == _away:
		Director.away = null
		Graphics.away = Callable()
		(load(PICTURES) as GDScript).set(&"taken_away", Callable())
		Graphics.away_cost = {}
	Spectrum.release_conductor(self)


## [param word] on its way, with [param what]: its number.
func send(word: StringName, what: Dictionary = {}) -> int:
	_n += 1
	var d := what.duplicate()
	d["n"] = _n
	_process_of.send(word, d)
	return _n


# A press: shown as done until the stage has done it.
func _press(word: StringName, makes: Dictionary, what := {}) -> void:
	if resting:
		return
	if word == &"play" and document != null and is_instance_valid(document):
		document.write_now()
	var n := send(word, what)
	for key: String in makes:
		_meant[key] = [makes[key], n, Time.get_ticks_msec()]


# [param key] as it stands, or will once the last press is done.
func _now(key: String, none: Variant) -> Variant:
	var m: Variant = _meant.get(key)
	return (m as Array)[0] if m is Array else state.get(key, none)


func _held() -> PackedStringArray:
	if resting:
		return PackedStringArray(["the export"])
	if _process_of.running() and (state.is_empty() or _hung):
		return PackedStringArray(["the stage"])
	return state.get("held", PackedStringArray())


func _started(_again: int) -> void:
	StageWindow.hide(_process_of.pid())
	var at := float(state.get("position", 0.0))
	var playing := bool(state.get("playing", false))
	_sized = []
	if _seldom:
		send(&"seldom", {"on": true})
	if note.is_empty():
		return
	_due = true
	_say_open()
	if at > 0.5:
		send(&"resume", {"t": at, "playing": playing})


func _heard(word: StringName, what: Dictionary) -> void:
	match word:
		&"ready":
			stage_pid = int(what["pid"])
			if StageWindow.apart and what["card"] != RenderingServer.get_video_adapter_name():
				# (a display of its own that no card draws, or a slower one: a window of this desktop's then)
				print("ghost: the stage is started again in a window: %s would draw it" % what["card"])
				StageWindow.apart = false
				_process_of.stop()
				warm()
				return
			print("ghost: the stage is up, on %s, drawn by %s" % [what.get("display", "?"), what.get("card", "?")])
		&"state":
			_take(what)
		&"bill":
			WorldTiers.bill = what
		&"status":
			said.emit(String(what["text"]))
		&"ghost":
			var w := int(what.get("w", 0))
			var h := int(what.get("h", 0))
			var px: Variant = what.get("px")
			if px is PackedByteArray and w > 0 and h > 0 and (px as PackedByteArray).size() == w * h:
				_ghost().call(&"take", Image.create_from_data(w, h, false, Image.FORMAT_L8, px))
				_sides.set(&"light", float(what.get("light", 1.0)))
		&"answer":
			_away.answered(int(what["n"]), what["answer"])


func _take(now: Dictionary) -> void:
	# (said of the note before this one)
	if note.is_empty() or String(now.get("note", "")) != ProjectSettings.globalize_path(note):
		return
	state = now
	_away.state = now
	Mixer.heard_away = now.get("level", Vector2.ONE * -80.0)
	Graphics.away_cost = now.get("cost", {})
	var done := int(now["n"])
	for key: String in _meant.keys():
		if done >= int((_meant[key] as Array)[1]):
			_meant.erase(key)
	Spectrum.paused = bool(now["timed"]) and not bool(now["playing"])


func _process(delta: float) -> void:
	var late := Time.get_ticks_msec() - int(MEANT_S * 1000.0)
	for key: String in _meant.keys():
		if int((_meant[key] as Array)[2]) < late:
			_meant.erase(key)
	_gives_in -= delta
	if _gives_in <= 0.0:
		_gives_in = GIVES_EVERY
		_look_for_export()
	if _still_in >= 0.0:
		_still_in -= delta
		if _still_in < 0.0:
			_say_size(false)
	var plays := bool(state.get("playing", false))
	if plays != _played:
		var said := _pace.end()
		if _played and not said.is_empty():
			print("ghost: the show was shown %s" % said)
		_played = plays
	var picture := _process_of.picture()
	if not note.is_empty():
		# (held until it is said to be shown: a paused show sends one and no more)
		if picture != null:
			_came = picture
		if _came != null and bool(state.get("shown", false)):
			_show(_came)
			_came = null
		# (the stage's own say whether there is a picture: a voice alone has none)
		visible = not _due and bool(state.get("shown", false))
		_look_in -= delta
		if _look_in <= 0.0:
			_look_in = LOOK_EVERY
			_send_values()


func _show(image: Image) -> void:
	_due = false
	if _played:
		_pace.came()
	_away.picture = image
	if _texture == null or Vector2i(_texture.get_size()) != image.get_size():
		_texture = ImageTexture.create_from_image(image)
		texture = _texture
	else:
		_texture.update(image)


## The color of the picture at [param at] (the window's canvas), black where there is none.
func color_at(at: Vector2) -> Color:
	var image: Image = _away.picture
	if image == null or _rect.size.x < 1.0 or image.is_compressed():
		return Color.BLACK
	var px := Vector2i((at - _rect.position) / _rect.size * Vector2(image.get_size()))
	return image.get_pixelv(px.clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE))


# The ghost beside the picture, by its path: compiled once a portrait show has something past its sides.
func _ghost() -> Control:
	if _sides == null:
		_sides = (load(SIDES) as GDScript).new() as Control
		add_child(_sides)
		move_child(_sides, 0)
		_place_ghost()
	return _sides


func _place_ghost() -> void:
	_sides.call(&"place", Rect2(-_rect.position, get_viewport().get_visible_rect().size), Rect2(Vector2.ZERO, _rect.size))


## The picture shown at [param rect] of the window's canvas, and asked for as large.
func place(rect: Rect2) -> void:
	var first := _rect.size.x < 1.0
	_rect = rect
	position = rect.position
	size = rect.size
	if _sides != null:
		_place_ghost()
	# (its buffers are made anew at each size: asked for once what is dragged is still)
	_still_in = 0.0 if first else STILL_S


func _say_size(again: bool) -> void:
	if _rect.size.x < 1.0 or not is_inside_tree():
		return
	var px := (_rect.size * get_viewport().get_screen_transform().get_scale()).round()
	px *= minf(1.0, MOST_SIDE / maxf(px.x, px.y))
	var now := [Vector2i(px), _rect.size, get_window().content_scale_factor]
	if now == _sized and not again:
		return
	_sized = now
	var hz := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	send(&"size", {"px": now[0], "canvas": now[1], "scale": now[2], "hz": hz if hz > 0.0 else 60.0})


# The show's settings changed here, by whichever card or agent: each that did is sent.
func _send_values() -> void:
	var now := Director.show_values()
	for key: String in now:
		if now[key] != _values.get(key):
			_values[key] = DataPath.copy(now[key])
			send(&"value", {"key": key, "value": _values[key]})


func _setting(section: String, key: String, _before: Variant, after: Variant) -> void:
	# (a show's settings go as values, above)
	if section != "director" and _process_of.running():
		send(&"setting", {"section": section, "key": key, "value": after})
