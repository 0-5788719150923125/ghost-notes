extends "res://tests/check_case.gd"

## phone_ghost_check - the little ghost on a phone ([PhoneGhost]), on no screen at all:
##
##   godot --headless --path . --script tests/ui/phone_ghost_check.gd
##
## - He is seldom there: never in a screen's first seconds, some minutes apart, and not at all while nothing may have him
##   (control: the same wait with a screen in front brings him).
## - Drifting by, he is under the cards' words and dim through them, and over nothing.
## - Looking out over a card he is seen over it and never over what is under its top, rides with it as it is scrolled, and sinks
##   behind it again.
## - He fades in and out little by little, is gone within a second of writing or of another screen, and leaves nothing behind.
## - He takes no touch.

var _hold: Control
var _front: Control
var _cards: Array[Control] = []
var _may := true


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.size = Vector2i(1080, 1920)
	_seldom()
	await _drifts()
	await _looks_out()
	await _leaves()
	quit(0 if _fails == 0 else 1)


func _stood() -> PhoneGhost:
	_hold = Control.new()
	_hold.size = Vector2(1080, 1920)
	root.add_child(_hold)
	var g := PhoneGhost.new(1.8)
	_hold.add_child(g.under)
	_front = Control.new()
	_front.size = _hold.size
	_hold.add_child(_front)
	_cards.clear()
	for i in 6:
		var c := PanelContainer.new()
		c.position = Vector2(30 + 520 * (i % 2), 300 + 520 * (i / 2))
		c.size = Vector2(500, 500)
		c.add_child(Label.new())
		_front.add_child(c)
		_cards.append(c)
	g.sight = func() -> PhoneGhost.Sight:
		if not _may:
			return null
		var out := PhoneGhost.Sight.new()
		out.on = _front
		out.cards = _cards
		out.within = Rect2(0, 300, 1080, 1600)
		return out
	_hold.add_child(g)
	g._dice.seed = 5
	g.set_process(false)
	return g


func _seldom() -> void:
	var g := _stood()
	var came: Array[float] = []
	for may: bool in [false, true]:
		_may = may
		came.clear()
		for i in 7200:
			g._wait(1.0)
			if g.him != null:
				came.append(float(i))
				g.leave()
		if not may:
			_ok(came.is_empty() and g._played == 0.0, "he does not come where he may not be")
	var least := INF
	for i in range(1, came.size()):
		least = minf(least, came[i] - came[i - 1])
	_ok(came.size() > 5 and came.size() < 30 and came[0] >= PhoneGhost.LOOKED and least > PhoneGhost.BETWEEN,
		"CONTROL: with a screen in front he does, seldom (%d times in two hours, %d s apart at least)" % [came.size(), least])
	_hold.free()


func _come(g: PhoneGhost, out_over: bool) -> void:
	_may = true
	for i in 60:
		g.come()
		if (g._out_of != null) == out_over:
			break
		g.leave()
	for i in 600:
		await process_frame
		if g.him.ready_to_go():
			break
	g.him.set_process(false)


func _pane(g: PhoneGhost, kind: String) -> Array[Control]:
	var out: Array[Control] = []
	for p in g._panes:
		if p["kind"] == kind:
			out.append(p["node"])
	return out


func _drifts() -> void:
	var g := _stood()
	await _come(g, false)
	var step := 0.0
	var most := 0.0
	var under := true
	var over := 0
	var through := 0
	var s := 0.0
	while g.him != null and s < 60.0:
		var had := g._seen
		g.go(0.05)
		s += 0.05
		step = maxf(step, absf(g._seen - had))
		most = maxf(most, g._seen)
		over += _pane(g, "over").size()
		for c in _pane(g, "through"):
			through += 1
			under = under and c.get_parent().get_index() == 0 and c.modulate.a < 0.5
	_ok(g.him == null and s > 8.0 and s < 40.0, "he drifts by and is gone (%.0f s)" % s)
	_ok(most > 0.99 and step < 0.06, "little by little (%.3f of him in a twentieth of a second)" % step)
	_ok(through > 20 and under and over == 0, "behind the cards, dim, under their words (%d times)" % through)
	await process_frame
	_ok(_left(g) == 0, "nothing of him is left (%d)" % _left(g))
	_hold.free()


func _left(g: PhoneGhost) -> int:
	var out := g.get_child_count() + g.under.get_child_count()
	for c in _cards:
		out += c.get_child_count() - 1
	return out


func _looks_out() -> void:
	var g := _stood()
	await _come(g, true)
	_ok(_cards.slice(2).has(g._out_of), "he looks out over a card with room over it")
	var card := g._out_of
	var highest := INF
	var clear := true
	var rode := true
	var clicks := g.mouse_filter == Control.MOUSE_FILTER_IGNORE
	var s := 0.0
	while g.him != null and s < 60.0:
		# (scrolled while he is out)
		if s > 5.0 and s < 6.0:
			var stood := g._at.y - card.global_position.y
			for c in _cards:
				c.position.y -= 3.0
			g.go(0.0)
			rode = rode and g.him != null and absf(g._at.y - card.global_position.y - stood) < 0.5
		g.go(0.05)
		s += 0.05
		highest = minf(highest, g._at.y - card.global_position.y)
		for c in _pane(g, "over"):
			clear = clear and (not c.visible or c.get_global_rect().end.y <= card.global_position.y + 0.5 and c.clip_contents)
			clicks = clicks and c.mouse_filter == Control.MOUSE_FILTER_IGNORE
	_ok(highest < -30.0 and highest > -187.0, "he is most of himself over it (%.0f px)" % highest)
	_ok(clear, "never over what is under its top")
	_ok(rode, "he rides with it as it is scrolled")
	_ok(clicks, "he takes no touch")
	await process_frame
	_ok(_left(g) == 0, "nothing of him is left (%d)" % _left(g))
	_hold.free()


func _leaves() -> void:
	for how: String in ["writing", "another screen"]:
		var g := _stood()
		await _come(g, true)
		for i in 80:
			g.go(0.05)
		var here := g._seen
		if how == "writing":
			_may = false
		else:
			var was := _front
			_front = Control.new()
			was.add_sibling(_front)
		var s := 0.0
		while g.him != null and s < 10.0:
			g.go(0.05)
			s += 0.05
		_ok(here > 0.99 and s <= 1.0, "%s: he is gone in %.2f s" % [how, s])
		_hold.free()
