extends "res://tests/check_case.gd"

## home_ghost_check - the ghost on the home screen ([HomeGhost]), on no screen at all:
##
##   godot --headless --path . --script tests/ui/home_ghost_check.gd
##
## - He is this machine's ghost: his design is the window icon's.
## - Whatever he does he stays over the screen, and when he hangs near by he is beside the notes, never over them (control: told
##   of no notes, he is where they would be sooner or later).
## - He is not there as the home screen comes up and fades in after a while, and he never appears, goes or jumps at once: what is
##   seen of him changes little by little, and he is in another place only while none of him is (control: he does go elsewhere).
## - What floats beside him follows late, on a leash, and catches up once he is still.
## - Everything he can do is done in its turn, and he takes no click.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var beside := await _watched(Rect2(400, 0, 600, 800))
	_ok(beside["same"], "he is the ghost of the window's icon")
	_ok(beside["clicks"], "he takes no click")
	_ok(beside["out"] == 0, "he stays on the screen (%d frames off it)" % beside["out"])
	_ok(beside["over"] == 0, "he hangs beside the notes (%d times over them)" % beside["over"])
	_ok(beside["first"] == 0.0 and beside["came"] > 3.0 and beside["came"] < 9.0,
		"he is not there at first, and all there after %.1f s" % beside["came"])
	_ok(beside["step"] < 0.1 and beside["jump"] < 0.5,
		"he never appears or jumps (%.3f of him, %.2f of his size in a twentieth of a second)"
		% [beside["step"], beside["jump"]])
	_ok(beside["unseen"] > 2.0, "CONTROL: he does come back somewhere else, unseen on the way (%.1f of his size)"
		% beside["unseen"])
	var did: Dictionary = beside["did"]
	_ok(did.size() == HomeGhost.DOES.size(), "he does all he can (%s)" % ", ".join(did.keys()))
	var free := await _watched(Rect2())
	_ok(free["over"] > 0, "CONTROL: with no notes told of he is where they were (%d times)" % free["over"])
	quit(0 if _fails == 0 else 1)


## What floats beside him, he gone two of his sizes aside in a second and then still.
func _leashed(g: HomeGhost) -> void:
	if g._prop == null:
		g._prop = Node3D.new()
		g._view.add_child(g._prop)
		g._perch = Vector3(0.26, 0.26, 0.04)
	var big := g.tall() / 100.0
	var from := Vector2(700, 400)
	var most := 0.0
	var early := 0.0
	var near_at := INF
	g._prop_at = Vector2.INF
	for i in 400:
		var t := i * 0.02
		g._follow(0.02, from + Vector2(200.0 * big * smoothstep(0.0, 1.0, t), 0.0), 0.0, big)
		var behind := Vector2(g._prop.position.x, g._prop.position.y).distance_to(
			Vector2((g._figure.basis * g._perch).x, (g._figure.basis * g._perch).y))
		most = maxf(most, behind)
		early = behind if i == 15 else early
		if t > 1.0 and behind < 0.1 and near_at == INF:
			near_at = t - 1.0
	_ok(early > 0.3 and most > 0.7 and most <= HomeGhost.STRAY + 0.001,
		"what floats beside him is slow to set off and lags to its leash's end, no farther (%.2f, %.2f)" % [early, most])
	_ok(near_at > 0.8 and near_at < 4.0, "...and ambles up to him once he is still (%.1f s)" % near_at)
	g._prop_at = Vector2.INF
	g._prop_goes = Vector2.ZERO


func _watched(notes: Rect2) -> Dictionary:
	var hold := Control.new()
	hold.size = Vector2(1400, 800)
	root.add_child(hold)
	var g := HomeGhost.new()
	hold.add_child(g)
	if notes.has_area():
		g.keep_clear = func() -> Rect2: return notes
	for i in 600:
		await process_frame
		if g._placed:
			break
	g.set_process(false)
	if notes.has_area():
		_leashed(g)
	g._dice.seed = 7
	var screen := Rect2(Vector2.ZERO, hold.size)
	var did := {}
	var out := 0
	var over := 0
	var first := -1.0
	var came := INF
	var step := 0.0
	var jump := 0.0
	var unseen := 0.0
	for i in 40000:
		var was := g.doing
		var had := g.seen
		var stood := g.at
		g.go(0.05)
		if first < 0.0:
			first = g.seen
		came = minf(came, i * 0.05) if g.seen > 0.99 else came
		step = maxf(step, absf(g.seen - had))
		var went := g.at.distance_to(stood) / g.tall()
		if had > 0.05 or g.seen > 0.05:
			jump = maxf(jump, went)
		else:
			unseen = maxf(unseen, went)
		did[g.doing] = true
		out += 0 if screen.has_point(g._root.position) else 1
		# (as what he did ends, where he has come to)
		if g.doing != was and was in ["drift", "hover"] and g._from_near > 0.99 and Rect2(400, 0, 600, 800).has_point(g._from):
			over += 1
	var told := {"same": g._design == AppIcon.design_of(AppIcon.machine_seed()), "out": out, "over": over, "did": did,
		"first": first, "came": came, "step": step, "jump": jump, "unseen": unseen,
		"clicks": g.mouse_filter == Control.MOUSE_FILTER_IGNORE}
	hold.queue_free()
	return told
