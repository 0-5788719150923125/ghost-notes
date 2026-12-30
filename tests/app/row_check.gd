extends Node

## row_check - the bottom-right row: one container, one panel at a time.
##
##   tests/run_boot_probe.sh tests/app/row_check.gd 90
##
## - Every button is the same ROW_BUTTON square, its mark seated in its bottom left corner ([method StatusLights.seat]).
##   Control: a button of words seated the same stands taller than the square.
## - The geometry, measured: the buttons stand in Shell.ROW_ORDER, left to right, with no hole where a hidden
##   one would be, nothing over anything else, one bottom edge, the right end ROW_MARGIN in and ROW_FLOOR up from the
##   corner; a claim on the bottom of the frame lifts the whole row as one.
## - The row stands in one place on every screen, clear of the transport's rail: its floor is above the rail's whole click
##   zone (`Transport.room()`), and a timed show does not move it. Control: a row on the side margin alone would be inside that
##   zone.
## - One panel above the row at a time: the Environment, Graphics, the console's log and the Assistant's panel,
##   each opened in turn by its own button, every other one closed by it.
## - The stage alone while it plays ([constant Shell.FADES]): a show playing with the side panel hidden and no
##   hand on the controls fades the row, the panel's corner and the transport after Shell.IDLE_AFTER, and the
##   shell hides the pointer, and nothing moves. Control: the same play with the panel
##   showing stays up. So do a pause, a show catching up, a panel above the row, and the pointer on the rail. A
##   move, key or click brings it back; a pointer drifting a pixel does not. Time is stepped by hand (`_watch`).
## - `[deps] open` read back after a restart: closing or opening the Environment is remembered and a fresh
##   Chrome reads it (in-memory, never the disk).

var _fails: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var had := Settings._cfg.has_section_key("deps", "open")
	var keep: Variant = Settings.read("deps", "open", true)
	var ch := await _chrome()
	await _geometry(ch)
	await _one_at_a_time(ch)
	await _alone(ch)
	await _remembered(ch)
	# put back what was there (in memory: a probe never writes the file)
	if not had:
		if Settings._cfg.has_section_key("deps", "open"):
			Settings._cfg.erase_section_key("deps", "open")
	else:
		Settings.write("deps", "open", keep)
	if _fails.is_empty():
		print("row_check: ALL OK")
		get_tree().quit(0)
		return
	print("row_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	get_tree().quit(1)


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _chrome() -> Chrome:
	var ch: Chrome = preload("res://src/app/chrome.gd").new()
	add_child(ch)
	await _frames(6)
	return ch


## The row's visible buttons, left to right, with their screen rects.
func _shown(ch: Chrome) -> Array:
	var out: Array = []
	for c in ch.row.get_children():
		var b := c as Control
		if b != null and b.visible:
			out.append(b)
	return out


func _geometry(ch: Chrome) -> void:
	print("-- the row")
	var vp := get_viewport().get_visible_rect().size
	# the order: each registered button's index follows ROW_ORDER
	var order_ok := true
	var last := -1
	for c in ch.row.get_children():
		var who: StringName = ch._row_buttons.find_key(c)
		var i := Shell.ROW_ORDER.find(who)
		if i < last:
			order_ok = false
		last = i
	_ok(order_ok and ch.row.get_child_count() >= 4,
		"the buttons stand in ROW_ORDER (%s)" % str(ch._row_buttons.keys()))
	var globe: Button = ch._row_buttons[&"browser"]
	globe.pressed.emit()
	_ok(globe.get_index() == 2 and ch.browser.visible and ch.panel_open(),
		"the globe is third, after home and the Dex, and opens the browser")
	globe.pressed.emit()
	_ok(not ch.browser.visible and not ch.panel_open(), "...and closes it")
	#A hidden button, on purpose: the ⤓ stays up (grayed) wherever an export is possible, and goes when a
	#surface suppresses it.
	ch.suppress_export(&"row_check")
	await _frames(3)
	_ok(not (ch.exporter as Exporter)._btn.visible, "a suppressed ⤓ is hidden")
	var shown := _shown(ch)
	var contiguous := true
	var bottoms := true
	for k in range(1, shown.size()):
		var a: Rect2 = (shown[k - 1] as Control).get_global_rect()
		var b: Rect2 = (shown[k] as Control).get_global_rect()
		if absf(b.position.x - a.end.x - Shell.ROW_GAP) > 0.5 or a.intersects(b):
			contiguous = false
			print("    %s ends at %.1f, %s starts at %.1f" % [shown[k - 1].text, a.end.x, shown[k].text, b.position.x])
		if absf(a.end.y - b.end.y) > 0.5:
			bottoms = false
	_ok(contiguous, "no hole where the hidden ⤓ is, and nothing over anything else (%d shown)" % shown.size())
	_ok(bottoms, "one bottom edge")
	var right: Rect2 = (shown[shown.size() - 1] as Control).get_global_rect()
	_ok(absf(right.end.x - (vp.x - Shell.ROW_MARGIN)) < 0.5 and absf(right.end.y - (vp.y - Shell.ROW_FLOOR)) < 0.5,
		"the row ends ROW_MARGIN in and ROW_FLOOR up from the corner (%.0f, %.0f in %.0fx%.0f)"
			% [right.end.x, right.end.y, vp.x, vp.y])
	# a claim lifts the whole row as one
	ch.claim_bottom(&"row_check", 120.0)
	await _frames(3)
	var lifted := true
	for b: Variant in _shown(ch):
		if absf((b as Control).get_global_rect().end.y - (vp.y - Shell.ROW_FLOOR - 120.0)) > 0.5:
			lifted = false
	_ok(lifted, "a claim on the bottom lifts every button together")
	# every button the same square, its mark in its bottom left corner, whatever it shows (control: a mark of words would stand
	# taller than the square)
	var squares := true
	for b: Node in ch.row.get_children():
		if b is Button and (b as Control).get_combined_minimum_size() != Vector2(Shell.ROW_BUTTON, Shell.ROW_BUTTON):
			squares = false
			print("  not square: %s %s" % [(b as Control).name, (b as Control).get_combined_minimum_size()])
	_ok(squares, "every button in the row, shown or not (home before a note is open), is the same %dpx square"
		% int(Shell.ROW_BUTTON))
	var worded := Button.new()
	worded.text = "⤓"
	ch.row.add_child(worded)
	StatusLights.seat(worded, Shell.ROW_BUTTON)
	await _frames(2)
	_ok(worded.size.y > Shell.ROW_BUTTON, "control: a button of words is taller than the square (%.0f)" % worded.size.y)
	worded.free()
	ch.release_bottom(&"row_check")
	ch.release_export(&"row_check")
	await _frames(3)
	await _over_the_row(ch, vp)
	await _clears_transport(ch, vp)
	# the Setup panel stands above the row
	ch.set_environment_open(true, false)
	await _frames(3)
	var env: Rect2 = ch.environment.get_global_rect()
	var over := false
	for b: Variant in _shown(ch):
		if (b as Control).get_global_rect().intersects(env):
			over = true
			print("  over the Setup panel: %s at %s" % [(b as Control).name, (b as Control).get_global_rect()])
	_ok(not over and env.end.y <= vp.y - Shell.ROW_TOP,
		"the Setup panel stands above the row, over nothing (%s, its foot %.0f, the row's top %.0f)"
		% [env, env.end.y, vp.y - Shell.ROW_TOP])


## What stands over the row is its own size, at its right end, and lifts what stands above; hidden or gone, it takes no room (the
## control). A shell that shows no row, as the stage's, shows nothing over it.
func _over_the_row(ch: Chrome, vp: Vector2) -> void:
	var b := Button.new()
	b.text = "Generate 7"
	ch.over_row(b)
	await _frames(3)
	var row := ch.row.get_global_rect()
	var at := b.get_global_rect()
	_ok(at.size.is_equal_approx(b.get_combined_minimum_size()) and absf(at.end.x - row.end.x) < 0.5
		and absf(at.end.y - (row.position.y - Shell.OVER_GAP)) < 0.5,
			"what stands over the row is its own size, at its right end (%s, %s)"
			% [at, row])
	ch.set_environment_open(true, false)
	await _frames(3)
	_ok(ch.environment.get_global_rect().end.y <= at.position.y, "a panel opens above it")
	b.visible = false
	await _frames(3)
	_ok(absf(ch.environment.get_global_rect().end.y - (vp.y - Shell.ROW_TOP - 8.0)) < 0.5, "control: hidden, it takes no room")
	ch.leave_row(b)
	_ok(b.get_parent() == null and ch.above_row() == 0.0, "let go, it is whoever's put it there")
	ch.row.visible = false
	ch.over_row(b)
	_ok(b.get_parent() == null, "with no row shown, nothing stands over it")
	ch.row.visible = true
	b.free()


func _clears_transport(ch: Chrome, vp: Vector2) -> void:
	print("-- the transport's rail")
	var zone_top := vp.y - Transport.PAD - Transport.HIT
	_ok(vp.y - Shell.ROW_MARGIN > zone_top,
		"control: a row on the side margin alone (%.0f) would be inside the rail's zone (%.0f)"
		% [vp.y - Shell.ROW_MARGIN, zone_top])
	var rest := (_shown(ch)[0] as Control).get_global_rect().end.y
	_ok(Transport.room() <= Shell.ROW_FLOOR + 0.5 and rest <= zone_top - Transport.CLEARANCE + 0.5,
		"the row's floor clears the rail's click zone with room to spare (%.0f px clear)" % (zone_top - rest))
	Spectrum.conduct(self, {"stale": Callable()})   # a hook that is not there: timed, and nothing plays
	await _frames(4)
	var still := true
	for b: Variant in _shown(ch):
		if absf((b as Control).get_global_rect().end.y - rest) > 0.5:
			still = false
	_ok(not Spectrum.conductor().is_empty() and (ch.transport as Transport)._root.visible, "a timed show shows the transport")
	_ok(still, "and the row stays where it stands on the notes list: one place on every screen")
	Spectrum.release_conductor(self)
	await _frames(4)


func _one_at_a_time(ch: Chrome) -> void:
	print("-- one panel at a time")
	# the machine's probe landed first: a problem it finds opens the Setup panel by itself, which on a slow machine would come
	# in the middle of what is pressed here
	var t0 := Time.get_ticks_msec()
	while (ch.environment.get("_rows") as Array).is_empty() and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	await _frames(2)
	var env_btn: Button = ch._row_buttons[&"environment"]
	var con_btn: Button = ch._row_buttons[&"console"]
	var ast_btn: Button = ch._row_buttons[&"assistant"]
	if not ch.environment.visible:
		env_btn.pressed.emit()
	await _frames(2)
	_ok(ch.environment.visible and _open(ch) == ["environment"], "⚙ opens the Environment (%s)" % str(_open(ch)))
	(ch._row_buttons[&"graphics"] as Button).pressed.emit()
	await _frames(2)
	_ok(_open(ch) == ["graphics"], "the picture opens the Graphics and closes the rest (%s)" % str(_open(ch)))
	con_btn.pressed.emit()
	await _frames(2)
	_ok(_open(ch) == ["console"], ">_ opens the log and closes the rest (%s)" % str(_open(ch)))
	ast_btn.pressed.emit()
	await _frames(3)
	_ok(_open(ch) == ["assistant"], "💬 opens the Assistant and closes the rest (%s)" % str(_open(ch)))
	await _says_why(ch.assistant as Assistant)
	env_btn.pressed.emit()
	await _frames(2)
	_ok(_open(ch) == ["environment"], "⚙ again closes the Assistant (%s)" % str(_open(ch)))
	ast_btn.pressed.emit()
	await _frames(2)
	ast_btn.pressed.emit()
	await _frames(2)
	_ok(_open(ch).is_empty(), "and a panel's own button closes it (%s)" % str(_open(ch)))


## With no agent on the machine the Assistant's panel says so where it is read, not on hover alone (control: with one chosen and
## there, it says nothing of it). Whatever this machine has, both are looked at.
func _says_why(a: Assistant) -> void:
	var keep := Deps._resolved.duplicate()
	var progs: Array = AssistantBackends.REGISTRY.values().map(func(r: Dictionary) -> String: return String(r["dep"]))
	var said := func() -> bool:
		var own := a._work.card("assistant")
		return a._backend_row.is_visible_in_tree() \
			or own.line_label.is_visible_in_tree() and own.line_label.text == a._backend_row.text
	for there: bool in [false, true]:
		for p: String in progs:
			Deps._resolved[p] = "/bin/true" if there else ""
		a._refresh_backend_pick()
		a._refresh_head()
		await _frames(3)
		_ok(AssistantBackends.installed().is_empty() == not there and said.call() == not AssistantBackends.gap().is_empty(),
			"the Assistant's panel says why none runs, where none does (%s)" % ["some installed" if there else "none installed"])
	Deps._resolved = keep
	a._refresh_backend_pick()
	a._refresh_head()


## What is open above the row, by what Chrome and the panels themselves say.
func _open(ch: Chrome) -> Array:
	var out: Array = []
	if ch.environment.visible:
		out.append("environment")
	if ch.graphics.visible:
		out.append("graphics")
	if (ch.console as ConsoleView)._panel.visible:
		out.append("console")
	if (ch.assistant as Assistant)._panel.visible:
		out.append("assistant")
	return out


## Step the shell's watch [param s] seconds by hand, in quarter seconds, with no frame between.
func _step(ch: Chrome, s: float) -> void:
	for _i in int(ceil(s / 0.25)):
		ch._watch(0.25)


## The alpha of every piece of fading furniture: the row, the panel's corner, the transport.
func _alphas(ch: Chrome, panel: SidePanel) -> Array:
	return [ch.row.modulate.a, panel._restore.modulate.a, (ch.transport as Transport)._root.modulate.a]


func _alone(ch: Chrome) -> void:
	print("-- the stage alone while it plays")
	_ok(get_window().window_input.is_connected(ch._on_window_input), "the shell hears the window's own input")
	var panel := SidePanel.new()
	add_child(panel)
	panel.pin_title_row(self)
	await _frames(3)
	var playing := [true]
	Spectrum.conduct(self, {"playing": func() -> bool: return playing[0]})
	await _frames(4)
	var rest := (_shown(ch)[0] as Control).get_global_rect().end.y
	# The control, the user's condition: the panel showing, the show playing, nobody touching anything
	_step(ch, Shell.IDLE_AFTER + 1.0)
	_ok(_alphas(ch, panel) == [1.0, 1.0, 1.0] and not ch._hid_pointer,
		"control: with the side panel showing, a show playing alone keeps everything up (%s)" % str(_alphas(ch, panel)))
	panel.visible = false
	await _frames(2)
	_step(ch, Shell.IDLE_AFTER - 0.5)
	_ok(ch.furniture_alpha() == 1.0, "the panel hidden, it is still up before IDLE_AFTER")
	_step(ch, 0.5 + Shell.FADE_OUT + 0.25)
	_ok(_alphas(ch, panel) == [0.0, 0.0, 0.0] and ch._hid_pointer,
		"after IDLE_AFTER the row, the corner and the transport fade out and the pointer is hidden (%s)"
			% str(_alphas(ch, panel)))
	var faded_rest := (_shown(ch)[0] as Control).get_global_rect().end.y
	_ok(absf(faded_rest - rest) < 0.5 and (ch.transport as Transport)._root.visible,
		"faded, nothing moves: the row keeps its place (%.0f, %.0f)" % [rest, faded_rest])
	# a move brings it back; a drift of a pixel from where it moved to does not
	var at := Vector2(400, 300)
	_ok(_woken(ch, _motion(at)), "a move brings it back and shows the pointer")
	_step(ch, Shell.FADE_IN + 0.25)
	_ok(_alphas(ch, panel) == [1.0, 1.0, 1.0], "up again within FADE_IN (%s)" % str(_alphas(ch, panel)))
	_step(ch, Shell.IDLE_AFTER + Shell.FADE_OUT + 0.25)
	ch._on_window_input(_motion(at + Vector2(1, 1)))
	_ok(ch._idle_t >= Shell.IDLE_AFTER and ch._hid_pointer, "a pointer drifting a pixel is resting: it stays down")
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.pressed = true
	_ok(_woken(ch, key), "a key brings it back (the transport takes the arrows; the window hears them first)")
	_step(ch, Shell.IDLE_AFTER + Shell.FADE_OUT + 0.25)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	_ok(_woken(ch, click), "a click brings it back")
	# what keeps it up, each against the same quiet play
	playing[0] = false
	_ok(_stays(ch), "a paused show stays up")
	playing[0] = true
	Spectrum.set_waiting("row_check", true)
	_ok(_stays(ch), "a show catching up stays up (its line says so)")
	Spectrum.set_waiting("row_check", false)
	ch.set_graphics_open(true)
	_ok(_stays(ch), "a panel open above the row stays up")
	ch.set_graphics_open(false)
	(ch.transport as Transport)._hover_x = 300.0
	await _frames(2)
	_ok(ch._holds.has(Transport.CLAIM) and _stays(ch), "the pointer on the transport's rail holds it up")
	(ch.transport as Transport)._hover_x = -1.0
	await _frames(2)
	_ok(not ch._holds.has(Transport.CLAIM) and not _stays(ch), "and lets go when it leaves the rail")
	# leaving the play brings the pointer back
	_step(ch, Shell.IDLE_AFTER + Shell.FADE_OUT + 0.25)
	Spectrum.release_conductor(self)
	_step(ch, Shell.FADE_IN + 0.25)
	_ok(ch.furniture_alpha() == 1.0 and not ch._hid_pointer, "the show stopped, it is up again with the pointer")
	panel.queue_free()
	await _frames(3)


func _motion(at: Vector2) -> InputEventMouseMotion:
	var m := InputEventMouseMotion.new()
	m.position = at
	return m


## Down first, then [param event] through the shell's window input: is it up again, pointer and all?
func _woken(ch: Chrome, event: InputEvent) -> bool:
	if ch._idle_t < Shell.IDLE_AFTER:
		_step(ch, Shell.IDLE_AFTER + Shell.FADE_OUT + 0.25)
	var was_down := ch._hid_pointer and ch.furniture_alpha() == 0.0
	ch._on_window_input(event)
	ch._watch(0.0)
	return was_down and ch._idle_t == 0.0 and not ch._hid_pointer


## Does a quiet play, stepped past IDLE_AFTER from up, stay up?
func _stays(ch: Chrome) -> bool:
	ch._on_window_input(_motion(Vector2(300, 200) if ch._rest_at.x == 200.0 else Vector2(200, 200)))
	_step(ch, Shell.IDLE_AFTER + 0.5)
	return ch._idle_t == 0.0 and ch.furniture_alpha() == 1.0


func _remembered(ch: Chrome) -> void:
	print("-- [deps] open, after a restart")
	var env_btn: Button = ch._row_buttons[&"environment"]
	if not ch.environment.visible:
		env_btn.pressed.emit()
		await _frames(2)
	env_btn.pressed.emit()          # the user closes it
	await _frames(2)
	_ok(Settings.read("deps", "open", true) == false, "closing it with ⚙ writes [deps] open = false")
	ch.queue_free()
	await _frames(3)
	var again := await _chrome()
	_ok(not again.environment.visible, "after a restart it comes up closed")
	(again._row_buttons[&"environment"] as Button).pressed.emit()
	await _frames(2)
	_ok(Settings.read("deps", "open", false) == true, "opening it writes [deps] open = true")
	again.queue_free()
	await _frames(3)
	var third := await _chrome()
	_ok(third.environment.visible, "and the next start has it open")
	# A problem opens it without writing: close it, then the probe reports a problem
	(third._row_buttons[&"environment"] as Button).pressed.emit()
	await _frames(2)
	third.environment.problem_found.emit()
	await _frames(2)
	_ok(third.environment.visible and Settings.read("deps", "open", true) == false,
		"a problem the probe finds opens it, and is not remembered as the user's choice")
	third.queue_free()
	await _frames(3)
