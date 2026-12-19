extends Node

## settings_undo_check - Ctrl+Z and Ctrl+Y on the app's settings ([Settings]' steps, walked by the [Shell]): through the real
## main scene on the notes list, its own Graphics menu ([GraphicsPanel]) chosen in as a hand chooses, each key a key event
## pushed through the window. The stage is a viewport of the probe's own, bound as the app binds its stage, so what is applied
## is read off it.
##
##   tests/run_boot_probe.sh tests/ui/settings_undo_check.gd 300
##
## Holds: two rows chosen are two steps; Ctrl+Z puts the second back - its cell shows the value before, ghost.cfg's copy holds
## it and the stage is drawn at it - and says what it undid; Ctrl+Z again the first; once more says there is nothing to undo;
## Ctrl+Y and Ctrl+Shift+Z redo both, shown and applied. A row chosen again and again within the quiet period is one step (a
## slider dragged). What the app writes for itself records nothing, and Ctrl+Z passes it by. "defaults" is one step. In a
## process that records nothing, Ctrl+Z does nothing and says why. The control: a cell no longer following its setting
## (`Settings.unwatch`) shows the stale value when Ctrl+Z puts the setting back, and its effect is not applied.
##
## A probe's Settings never reach the disk ([method Settings.is_read_only]); the steps are recorded in memory by the test's
## seam ([method Settings.record_for_test]), and the Graphics section is put back in memory at the end.

const PROBE_WAIT_MS := 120000     # a backstop for the Setup panel's first probe
const BOOKKEEPING := "settings_undo_check"

const App := preload("res://tests/app_reach.gd")

var _fails: Array = []
var _main: App.Main


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var kept := _kept()
	_main = App.made()
	add_child(_main)
	await _frames(20)
	await _settle_probe()
	_ok(Settings.is_read_only(), "a probe's settings never reach the disk")
	await _undo()
	Settings.record_for_test(false)
	if Settings._cfg.has_section(BOOKKEEPING):
		Settings._cfg.erase_section(BOOKKEEPING)
	_restore(kept)
	Graphics.apply()
	_report()


func _undo() -> void:
	var ch: Chrome = _main._chrome
	var p: GraphicsPanel = ch.graphics
	var stage := SubViewport.new()
	stage.size = Vector2i(640, 360)
	add_child(stage)
	Graphics.bind_stage(stage)
	get_tree().root.gui_release_focus()
	var aniso := p.choice("anisotropy", "live")
	var ss := p.choice("supersample", "live")
	# where the rows begin, chosen before any step is recorded
	_pick(aniso, 0)
	_pick(ss, 0)
	await _frames(2)
	Settings.record_for_test()
	var base := Settings.steps().size()
	var aniso_was := _applied_aniso(stage)

	print("-- two rows chosen")
	_pick(aniso, 3)
	await _frames(2)
	Settings.settle()
	_pick(ss, Graphics.values_of("supersample").find(1.5))
	await _frames(2)
	_ok(Settings.steps().size() == base + 2, "two rows chosen are two steps (%d)" % (Settings.steps().size() - base))
	_ok(_applied_aniso(stage) == 4 and is_equal_approx(stage.scaling_3d_scale, Graphics.supersample_for(stage.size, 1.5)),
		"both are applied to the stage (filtering %d, scale %.2f)" % [_applied_aniso(stage), stage.scaling_3d_scale])

	print("-- Ctrl+Z")
	await _key(KEY_Z)
	_ok(ss.selected == 0 and _kept_value("live_supersample") == 1.0 and is_equal_approx(stage.scaling_3d_scale, 1.0),
		"Ctrl+Z puts the second back: shown (%d), kept (%s) and applied (%.2f)"
		% [ss.selected, str(_kept_value("live_supersample")), stage.scaling_3d_scale])
	_ok(_said().begins_with("Undid: graphics.live_supersample 1.5 → 1"), "...and says so: %s" % _said())
	await _key(KEY_Z)
	_ok(aniso.selected == 0 and _kept_value("live_anisotropy") == 1 and _applied_aniso(stage) == aniso_was,
		"Ctrl+Z again, the first: shown (%d), kept (%s) and applied (%d)"
		% [aniso.selected, str(_kept_value("live_anisotropy")), _applied_aniso(stage)])
	await _key(KEY_Z)
	_ok(_said() == "Nothing to undo." and aniso.selected == 0, "once more: nothing to undo, said (%s)" % _said())

	print("-- Ctrl+Y and Ctrl+Shift+Z")
	await _key(KEY_Y)
	_ok(aniso.selected == 3 and _applied_aniso(stage) == 4 and _said().begins_with("Redid: graphics.live_anisotropy"),
		"Ctrl+Y redoes the first, shown and applied: %s" % _said())
	await _key(KEY_Z, true)
	_ok(ss.selected == Graphics.values_of("supersample").find(1.5)
		and is_equal_approx(stage.scaling_3d_scale, Graphics.supersample_for(stage.size, 1.5)),
		"Ctrl+Shift+Z the second (%d, %.2f)" % [ss.selected, stage.scaling_3d_scale])

	print("-- one step a drag, none for what the app keeps")
	var n := Settings.steps().size()
	for i: int in [2, 0, 1, 2]:
		_pick(ss, i)
		await _frames(1)
	_ok(Settings.steps().size() == n + 1, "a row chosen again and again within the quiet period is one step (%d)"
		% (Settings.steps().size() - n))
	Settings.write(BOOKKEEPING, "kept", 7)
	_ok(Settings.steps().size() == n + 1, "what the app writes for itself records nothing")
	await _key(KEY_Z)
	_ok(ss.selected == Graphics.values_of("supersample").find(1.5) and Settings.read(BOOKKEEPING, "kept", 0) == 7,
		"Ctrl+Z passes it by: the drag is put back whole, to where it began (%d), and the app's own value stays" % ss.selected)
	await _key(KEY_Y)
	p.reset_all()
	await _frames(2)
	_ok(Settings.steps().size() == n + 2 and aniso.selected == 1 and ss.selected == 0, "\"defaults\" is one step, shown")
	await _key(KEY_Z)
	_ok(aniso.selected == 3 and ss.selected == 2, "...and Ctrl+Z puts every row back (%d, %d)" % [aniso.selected, ss.selected])

	print("-- the controls")
	Settings.record_for_test(false)
	_pick(aniso, 0)
	await _frames(2)
	_ok(Settings.steps().size() == n + 2, "a process that records nothing keeps no step")
	await _key(KEY_Z)
	_ok(_said().contains("read-only") and aniso.selected == 0, "...and Ctrl+Z there does nothing and says why: %s" % _said())
	Settings.record_for_test()
	_pick(aniso, 2)
	await _frames(2)
	Settings.unwatch(aniso)
	await _key(KEY_Z)
	_ok(_kept_value("live_anisotropy") == 1 and aniso.selected == 2 and _applied_aniso(stage) == 3,
		"the control: a cell no longer following its setting shows the stale value when Ctrl+Z puts it back (kept %s, shown %d,"
		% [str(_kept_value("live_anisotropy")), aniso.selected] + " applied %d)" % _applied_aniso(stage))
	stage.queue_free()


## [param o]'s item [param i] chosen as a hand chooses it.
func _pick(o: OptionButton, i: int) -> void:
	o.select(i)
	o.item_selected.emit(i)


## The stage's texture filtering, as [Graphics] applied it (the row's value: 1 is 2x, 4 is 16x).
func _applied_aniso(stage: SubViewport) -> int:
	return int(stage.anisotropic_filtering_level)


func _kept_value(key: String) -> Variant:
	return Settings.read(Graphics.SECTION, key, null)


## What the last undo or redo said, where the shell says it with no note open.
func _said() -> String:
	return String(StatusLog._last.get("undo", ""))


## A key pressed and let go through the window, Ctrl held, and the frame it is applied in.
func _key(code: Key, shift := false) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.ctrl_pressed = true
	k.shift_pressed = shift
	k.pressed = true
	get_tree().root.push_input(k)
	var up := k.duplicate() as InputEventKey
	up.pressed = false
	get_tree().root.push_input(up)
	await _frames(2)


func _kept() -> Dictionary:
	var out := {}
	if Settings._cfg.has_section(Graphics.SECTION):
		for k in Settings._cfg.get_section_keys(Graphics.SECTION):
			out[k] = Settings._cfg.get_value(Graphics.SECTION, k)
	return out


## The section as it was, in memory (a probe never writes the file).
func _restore(keep: Dictionary) -> void:
	if Settings._cfg.has_section(Graphics.SECTION):
		Settings._cfg.erase_section(Graphics.SECTION)
	for k: Variant in keep:
		Settings._cfg.set_value(Graphics.SECTION, k, keep[k])


## The Setup panel's first probe lands from a thread, its rows built as it does: waited on by the clock.
func _settle_probe() -> void:
	var env: DepsPanel = App.chrome(_main).environment
	var t0 := Time.get_ticks_msec()
	while (env._rows.is_empty() or env._thread != null) and Time.get_ticks_msec() - t0 < PROBE_WAIT_MS:
		await get_tree().process_frame
	await _frames(10)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _report() -> void:
	if _fails.is_empty():
		print("settings_undo_check: ALL OK")
		get_tree().quit(0)
		return
	print("settings_undo_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	get_tree().quit(1)
