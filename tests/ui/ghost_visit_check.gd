extends "res://tests/check_case.gd"

## ghost_visit_check - the home screen's ghost dropping in on a show ([GhostVisit]), on no screen at all:
##
##   godot --headless --path . --script tests/ui/ghost_visit_check.gd
##
## - He does not come by himself while nothing plays, nor in a show's first minute.
## - Come, he fades in over the picture and is gone by the end, nothing of him left in the tree.
## - A panel open, he goes behind it: the pane in the panel lies under its cards, and he is a while where only that shows him
##   (control: with none open he never leaves the picture).
## - In the picture he is in its light, outside it in his own.

const SHOW := Rect2(600, 0, 450, 800)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var with_panel := await _watched(true)
	_ok(with_panel["first"] < 0.1 and with_panel["most"] > 0.99 and with_panel["last"] < 0.1,
		"he fades in and out (%.2f, %.2f, %.2f)"
		% [with_panel["first"], with_panel["most"], with_panel["last"]])
	_ok(with_panel["step"] < 0.08, "little by little (%.3f in a twentieth of a second)" % with_panel["step"])
	_ok(with_panel["behind"] > 3.0, "he goes behind an open panel (%.1f s)" % with_panel["behind"])
	_ok(with_panel["under"], "under its cards")
	_ok(with_panel["left"] == 0, "nothing of him is left after (%d)" % with_panel["left"])
	_ok(with_panel["lit"], "in the show he is in its light, and in the window in his own")
	var alone := await _watched(false)
	_ok(alone["out"] == 0.0 and alone["behind"] == 0.0, "CONTROL: with none open he stays in the picture (%.1f s out of it)"
		% alone["out"])
	var v := GhostVisit.new()
	v.playing = func() -> bool: return false
	for i in 2000:
		v._wait(1.0)
	_ok(v._played == 0.0, "nothing playing, he does not think of it")
	v.free()
	quit(0 if _fails == 0 else 1)


func _watched(open: bool) -> Dictionary:
	var hold := Control.new()
	hold.size = Vector2(1400, 800)
	root.size = Vector2i(1400, 800)
	root.add_child(hold)
	var v := GhostVisit.new()
	v._dice.seed = 4
	v.picture = func() -> Rect2: return SHOW
	v.light = func(_at: Vector2) -> Color: return Color(0.1, 0.1, 0.5)
	hold.add_child(v)
	var panel: SidePanel = null
	if open:
		panel = SidePanel.new(380.0)
		hold.add_child(panel)
		panel.custom_minimum_size.y = 600.0
	for i in 4:
		await process_frame
	v.come()
	for i in 600:
		await process_frame
		if v.him.ready_to_go():
			break
	v.set_process(false)
	v.him.set_process(false)
	var out := {"first": -1.0, "most": 0.0, "last": 0.0, "step": 0.0, "behind": 0.0, "out": 0.0, "under": false, "lit": true}
	for i in 4000:
		var had := v._seen
		v.go(0.05)
		if v.him == null:
			break
		out["first"] = v._seen if out["first"] < 0.0 else out["first"]
		out["most"] = maxf(out["most"], v._seen)
		out["last"] = v._seen
		out["step"] = maxf(out["step"], absf(v._seen - had))
		if not SHOW.has_point(v._at):
			out["out"] += 0.05
		for p in v._panes:
			if p["kind"] == "in":
				out["under"] = (p["node"] as Node).get_index() == 0
				out["behind"] += 0.05 if panel.get_global_rect().has_point(v._at) else 0.0
			var tint := (p["twin"] as Node2D).modulate
			if p["kind"] != "show":
				out["lit"] = out["lit"] and is_equal_approx(tint.r, 1.0)
			elif i > 200:
				out["lit"] = out["lit"] and tint.b > tint.r * 1.2
	await process_frame
	var left := 0
	if panel != null:
		left = 1 if panel.get_child(0) is Control and (panel.get_child(0) as Control).clip_contents else 0
	out["left"] = left + v.get_child_count()
	hold.queue_free()
	await process_frame
	return out
