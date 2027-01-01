extends "res://src/app/main.gd"

## StageMain - the stage process: a whole Ghost Notes with no window in sight, which plays the note the front has open and sends
## it the picture ([StageFront] is the other end and lists the words; next/two_processes.md). It opens the note as the front does
## and hides the panels: what plays, what builds a world and what is heard are the same code as in one process.
##
## Started by [StageFront] with [constant StageFront.FLAG]. It reads the author's things and never writes them
## ([method Settings.is_read_only]). Everything it draws stands in a viewport of its own ([member _picture]), as large as the
## front shows it, whatever its window is; the window is a few pixels and out of the way.
##
## IT IS NEVER HANDED TO ITS OWN WINDOW, which nobody sees ([method RenderingServer.force_draw]): a hidden display has no card
## behind it, so each frame given to one is copied there by hand, and the next is not begun until the card is done with it.
##
## Test: tests/app/stage_process_check.gd.

## The most frames a second it draws: the front's own are to have the card as well.
const MOST_FPS := 60
## Seconds between two pictures drawn for a window nobody sees yet ([method StageFront.seldom]).
const SELDOM_S := 0.4
## ...and for a show that stands still, once nothing was asked of it for [constant RESTED_S].
const RESTS_S := 0.2
const RESTED_S := 1.5
## The words that take the note up now away.
const NOTES: Array[StringName] = [&"open", &"close"]

var _link: ProcessLink = null
var _picture: SubViewport = null
var _reader: PictureReader = null
var _steady := SteadyPace.new()   # the rate it is held to while it plays
var _screen_hz := 60.0            # its window's screen
var _pace := FramePace.new()      # how evenly it draws while the show plays
var _answered := 0            # the last thing asked that was done
var _opening := ""            # the note asked for whose scripts are not compiled yet ([method _put_up])
var _values := {}             # ...the show settings it is opened with
var _wanted: Array[String] = []  # ...those
var _waiting: Array[Array] = []  # what was said and is not done yet
var _resume := -1.0             # where the one before this had got to ([method _go_on])
var _resume_playing := false
var _bill_told := {}          # ...what a world costs to draw ([WorldBill])
var _told := {}               # what was last said of how it stands
var _seldom := false          # it is drawn once in SELDOM_S
var _undrawn := 0.0           # ...and this long since
var _rested := 0.0            # how long it has neither played nor been told anything
var _draws := true            # this frame draws it
var _measures := false        # what drawing it costs is asked for


## The stage process begun in [param tree], in place of the app.
static func begin(tree: SceneTree, with := "res://src/app/stage_main.gd") -> void:
	var picture := SubViewport.new()
	picture.name = "Picture"
	picture.size = Vector2i(960, 540)
	picture.size_2d_override = Vector2i(1920, 1080)
	picture.size_2d_override_stretch = true
	picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var stage: Node = (load(with) as GDScript).new()
	stage.name = "Ghost"
	picture.add_child(stage)
	tree.root.add_child.call_deferred(picture)


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	_picture = get_parent() as SubViewport
	_link = ProcessLink.joined()
	if _link == null:
		printerr("ghost stage: started by nobody")
		get_tree().quit(1)
		return
	_set_up()
	_make_ahead()
	_reader = PictureReader.new(_picture, _link.send_picture)
	# what lies past a vertical frame's sides, for the front's ghost of it ([GhostSides]), where it is watched so
	add_child(GhostEye.new(func(image: Image) -> void:
		if _link != null:
			_link.send(&"ghost", {"w": image.get_width(), "h": image.get_height(), "px": image.get_data(),
				"light": Director.picture_light}),
		func() -> bool: return Director.shown_view() == "ghosted"))
	RenderingServer.frame_post_draw.connect(func() -> void:
		if _draws and not Graphics.unseen:
			_reader.ask())
	StatusLog.heard = func(where: String, text: String) -> void:
		if where == "status" and _link != null:
			_link.send(&"status", {"text": text})
	_link.send(&"ready",
		{"pid": OS.get_process_id(), "display": DisplayServer.get_name(), "card": RenderingServer.get_video_adapter_name()})


# What plays a note with nobody at it, whoever it is for ([StillTaker] too).
func _set_up() -> void:
	AgentsHere.register()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.render_loop_enabled = false      # (each frame is drawn by [method _run], and given to no window)
	CardShare.most = MOST_FPS
	_shaders_ahead = ShadersAhead.new()
	add_child(_shaders_ahead)
	# a shell with no furniture: what a panel asks of it has an answer, and nothing of it is drawn
	_chrome = Shell.new()
	add_child(_chrome)
	_chrome.row.visible = false
	Spectrum.song_finished.connect(_on_song_finished)


func _process(delta: float) -> void:
	if _link == null:
		return
	LinkedProcess.beat(_link)
	_draw_when_due(delta)
	if _link.has_ended():
		_link.close()
		_link = null
		get_tree().quit()
		return
	_take()
	_run(delta)
	_go_on()
	_tell()


# One frame of the show: the note asked for put up once it can be, what waits done, and the frame drawn ([method _draw_show]).
func _run(delta: float) -> void:
	var began := Time.get_ticks_usec()
	if not _opening.is_empty() and ScriptsAhead.are_done(_wanted):
		_put_up()
	# (what is said of a note waits until it is up)
	while not _waiting.is_empty() and (_opening.is_empty() or _waiting[0][0] in NOTES):
		var e: Array = _waiting.pop_front()
		var what: Dictionary = e[1]
		_do(e[0], what)
	super._process(delta)
	# drawn once every node has run and the tree has handed on where each now is, which a timer of this frame comes after: drawn
	# from here, the eye and all that moves would be a frame behind their own lights and colors
	get_tree().create_timer(0.0).timeout.connect(_draw_show.bind(delta, began), CONNECT_ONE_SHOT)


func _draw_show(delta: float, began: int) -> void:
	if _link == null:
		return
	RenderingServer.force_draw(false, delta)
	var played := CardShare.plays
	CardShare.plays = Spectrum.transport_playing()
	if CardShare.plays != played:
		_steady.begin(_screen_hz, MOST_FPS)
		CardShare.most = _steady.rate_now if CardShare.plays else MOST_FPS
	if CardShare.plays:
		_pace.came()
		# (what a frame takes: this thread with what it waits for, or the card within its share)
		if _steady.step(maxf(float(Time.get_ticks_usec() - began) * 0.001, CardShare.cost / CardShare.part), delta):
			CardShare.most = _steady.rate_now
			print("ghost: the show is drawn %d times a second" % _steady.rate_now)
	else:
		var said := _pace.end()
		if not said.is_empty():
			print("ghost: the show was drawn %s (the graphics card %.0f ms a picture, held to %d a second)"
				% [said, CardShare.cost,
				Engine.max_fps])


# The show drawn every frame while it plays or is being handled, and else seldom: one that stands still looks the same each time,
# and the card is others' meanwhile. The process goes on at its own pace either way: what is being made is made as fast.
func _draw_when_due(delta: float) -> void:
	_rested = 0.0 if Spectrum.transport_playing() else _rested + delta
	var every := SELDOM_S if _seldom else RESTS_S if _rested >= RESTED_S else 0.0
	_undrawn += delta
	_draws = _undrawn >= every
	if _draws:
		_undrawn = 0.0
	var to := SubViewport.UPDATE_ALWAYS if every == 0.0 else SubViewport.UPDATE_ONCE if _draws else SubViewport.UPDATE_DISABLED
	# (one drawn once is done with: it is asked for again each time)
	if to == SubViewport.UPDATE_ONCE or _picture.render_target_update_mode != to:
		_picture.render_target_update_mode = to


## What was said since, after what waits. One that opens another note or leaves this one makes the rest said of it before that
## needless, but for a setting.
func _take() -> void:
	for e: Array in _link.take():
		_rested = 0.0
		if e[0] in NOTES:
			var left: Array[Array] = []
			for was in _waiting:
				if was[0] == &"setting":
					left.append(was)
			_waiting = left
		_waiting.append(e)


## The note asked for, its scripts compiled meanwhile with the frames going on.
func _put_up() -> void:
	var path := _opening
	_opening = ""
	for key: String in _values:
		Director.take_value(key, _values[key])
	open_note(path)
	_hide_panels()


func _do(word: StringName, what: Dictionary) -> void:
	_answered = int(what.get("n", _answered))
	match word:
		&"open":
			_leave()
			_opening = String(what["note"])
			_values = what["values"]
			_wanted = _scripts_of(_opening)
			ScriptsAhead.first(_wanted)
		&"close":
			_opening = ""
			_leave()
		&"size":
			var px: Vector2i = what["px"]
			_picture.size = px.max(Vector2i.ONE * 16)
			_picture.size_2d_override = Vector2i((what["canvas"] as Vector2).round()).max(Vector2i.ONE * 16)
			get_window().content_scale_factor = float(what["scale"])
			var canvas := (what["canvas"] as Vector2).y * float(what["scale"])
			Graphics.shown_scale = float(px.y) / canvas if canvas > 0.0 else 0.0
			_screen_hz = float(what.get("hz", _screen_hz))
			_reader.again = true
			_follow_room()
		&"written":
			_reread()
		&"moved":
			_note = String(what["note"])
			for p: Variant in [_generative, _note_panel]:
				if p != null and is_instance_valid(p):
					(p as Node).set(&"note_path" if p == _generative else &"path", _note)
					((p as Node).call(&"doc_source") as DocSource).follow_to(_note)
		&"live":
			if _panel_has(&"publish_laid"):
				_generative.call(&"publish_laid", what["key"], what["part"], what["how"])
		&"value":
			Director.take_value(String(what["key"]), what["value"])
		&"setting":
			Settings.write(String(what["section"]), String(what["key"]), what["value"])
			if what["section"] == Graphics.SECTION:
				Graphics.apply()
				_sync_stage_size()
		&"stale":
			if _panel_has(&"mark_stale"):
				_generative.call(&"mark_stale")
		&"play":
			Spectrum.transport_play()
		&"pause":
			Spectrum.transport_pause()
		&"stop":
			Spectrum.transport_stop()
		&"seek":
			Spectrum.seek(float(what["t"]))
		&"step":
			Spectrum.step_frames(int(what["frames"]))
		&"next":
			Director.next()
		&"hold":
			Director.hold(bool(what["on"]))
		&"entry":
			Director.goto_entry(int(what["i"]), float(what["into"]))
		&"board":
			_take_board(what["board"])
		&"look":
			Director.look_by(float(what["yaw"]), float(what["pitch"]), float(what["reach"]), float(what["rise"]))
		&"pick":
			_answer(what, Director.pick(Director.frame_rect.position + (what["at"] as Vector2) * Director.frame_rect.size))
		&"seldom":
			_seldom = bool(what["on"])
			if not _seldom:
				CardShare.become("used")
		&"measure":
			_measures = bool(what["on"])
			Graphics.measure(_measures)
		&"ask":
			_answer(what, await ShowAsked.answer(String(what["what"]), what["args"]))
		&"report":
			_answer(what, _report())
		&"resume":
			_resume = float(what["t"])
			_resume_playing = bool(what["playing"])


# Question [param asked] answered.
func _answer(asked: Dictionary, answer: Dictionary) -> void:
	_link.send(&"answer", {"n": asked["n"], "answer": _plain(answer)})


## What the format showing the note says of itself, for a report of what is on screen ([FeedbackConsole]).
func _report() -> Dictionary:
	var out := {}
	var shown := Director.shown_format()
	for named: String in ["work", "episode"]:
		if shown != null and shown.answerer(named + "_report") != null:
			out["table" if named == "work" else named] = shown.asked(named + "_report")
	return out


## A stage started again in place of one that fell: on to where that one was, once the show stands.
func _go_on() -> void:
	if _resume < 0.0 or not Spectrum.timed() or Spectrum.scrub_length() <= 0.0 or Spectrum.being_built():
		return
	Spectrum.seek(_resume)
	_resume = -1.0
	if _resume_playing:
		Spectrum.transport_play()


## The note open here, let go of; nothing is put up in its place.
func _leave() -> void:
	if not _note.is_empty():
		_end_session(false)
	_note = ""


func _show_list() -> void:
	_note = ""


func _panel_has(method: StringName) -> bool:
	return _generative != null and is_instance_valid(_generative) and _generative.has_method(method)


## The panels are there for what they run, never to be seen.
func _hide_panels() -> void:
	for n: Variant in [_generative, _note_panel, _mask_editor]:
		if n is CanvasLayer and is_instance_valid(n):
			(n as CanvasLayer).visible = false


## The front has written the note: read as the file is now, a playing show handed what its cards say, and words that changed read
## anew.
func _reread() -> void:
	for p: Variant in [_generative, _note_panel]:
		if p != null and is_instance_valid(p) and (p as Node).has_method(&"taken_up"):
			(p as Node).call(&"taken_up")


## A storyboard edited in the front: walked from here on.
func _take_board(board: Dictionary) -> void:
	if board.is_empty():
		Director.clear_storyboard()
	else:
		Director.load_board(Storyboard.from_data(board, Storyboard.IN_NOTE, "storyboard"))


## Everything the front shows of the show, said whenever any of it moved.
func _tell() -> void:
	var now := {"n": _answered, "note": _note, "timed": Spectrum.timed(), "playing": Spectrum.transport_playing(),
		"can_play": Spectrum.transport_can_play(), "can_stop": Spectrum.transport_can_stop(),
		"position": Spectrum.scrub_position(), "length": Spectrum.scrub_length(), "ahead": Spectrum.ready_ahead(),
		"seekable": Spectrum.seekable(), "stepping": Spectrum.stepping(), "stale": Spectrum.stale(),
		"held": Spectrum.held_for(), "time": Spectrum.current.time, "shown": _stage_view != null and _stage_view.visible,
		"attached": Director.is_attached(), "entry": Director.cursor_entry(), "elapsed": Director.cursor_elapsed(),
		"look": Director.can_look(), "audio": Spectrum.audio_path(), "song": Spectrum.song_length(),
		"level": Mixer.peak(Mixer.MASTER).max(Vector2.ONE * -80.0).snappedf(0.5), "episode": _episode_shown(),
		"seed": Director.session_seed(), "placed": _placed(), "scene": _plain(Director.current_descriptor())
			if Director.is_attached() else {}, "card": snappedf(RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1073741824.0, 0.25)}
	if _measures and Graphics.stage() != null:
		now["cost"] = {"px": Graphics.stage().size, "ms": snappedf(Graphics.stage_ms(), 0.1)}
	if now != _told:
		_told = now
		_link.send(&"state", now)
	if not is_same(WorldTiers.bill, _bill_told):
		_bill_told = WorldTiers.bill
		_link.send(&"bill", _bill_told)


# The folder of the episode the show is of, "" for none.
func _episode_shown() -> String:
	return String(_generative.call(&"episode_shown")) if _panel_has(&"episode_shown") else ""


# How many copies of its things the show has placed ([member Format.placed]).
func _placed() -> int:
	var format := Director.shown_format()
	return format.placed if format != null else 0


## [param d] with nothing in it but what can be sent: an object is left out.
static func _plain(d: Dictionary) -> Dictionary:
	var got: Variant = bytes_to_var(var_to_bytes(d))
	return got if got is Dictionary else {}


## The picture is all there is: the whole of it is the frame.
func _frame_rect() -> Rect2:
	return Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _exit_tree() -> void:
	if _link != null:
		_link.close()
	_link = null
