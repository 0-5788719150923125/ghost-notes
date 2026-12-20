extends Control
class_name GhostVisit

## GhostVisit - the home screen's ghost ([HomeGhost]) dropping in while a show plays: seldom, never asked for, and gone again in
## half a minute. He turns up far off in the picture, comes nearer, and where a panel is open he leaves the picture and goes
## behind its cards - out of the show's world into the window's - looks round the panel's edge, and goes back the way he came.
##
## ONE GHOST, A PANE TO EACH WORLD. He is drawn once ([HomeGhost] `led`) and each pane shows him only where its world is: the
## picture's, in the light of what is under him there ([member light]); the window's, all round the picture, in his own; and one
## inside each open panel, over its background and under its cards. So whatever edge he crosses, he changes as he crosses it.
##
## It costs nothing until he comes: he is made for a visit and let go after it. He takes no click; a pointer brought close hurries
## him on. An export, a test or a recording never has one (whoever adds it sees to that).
##
##   var visits := GhostVisit.new()
##   visits.picture = func() -> Rect2: ...     # where the show is in the window
##   visits.over = func() -> Node: ...         # what draws it, beside this in the tree: he is put just over it
##   visits.playing = func() -> bool: ...
##   add_child(visits)
##   visits.come()                             # now, whatever the odds
##
## On a phone he comes behind its cards ([PhoneGhost]).
##
## Test: tests/ui/ghost_visit_check.gd.

## How likely he is to come in any second of a show playing; how long it plays first, and how long after one visit before the next
## may be (s of playing).
const ODDS := 1.0 / 900.0
const SETTLES := 45.0
const APART := 600.0
## How long he takes to be seen as he comes and to be gone as he goes (s), and how much faster he goes with a pointer near him.
const FADES := 2.6
const HURRIED := 2.6
## How near that pointer is, and how far out from a panel's edge he looks round it (his own heights).
const SHY := 0.9
const PEEKS := 0.16
## How often the light under him is looked at (s), how fast his own follows it, and how much of his own color is left in it.
const LOOKS := 0.12
const FOLLOWS := 3.0
const OWN := 0.4

var picture := Callable()
var over := Callable()
var playing := Callable()
## The color of the show at a place of the window: `func(at: Vector2) -> Color`. Unset, an even gray.
var light := Callable()
## The ghost here now; null between visits.
var him: HomeGhost = null
## A launch's: he comes a few seconds after the first Play ([constant SOON]).
var soon := false
const SOON := 6.0

var _legs: Array[Dictionary] = []
var _leg := 0
var _since := 0.0
var _seen := 0.0
var _at := Vector2.ZERO
var _from := Vector2.ZERO
var _near := 0.0
var _from_near := 0.0
var _bow := Vector2.ZERO
var _panes: Array[Dictionary] = []       # {node, twin, kind, panel}
var _tint := Color(0.7, 0.7, 0.75)
var _look_in := 0.0
var _played := 0.0
var _last := -INF
var _second := 0.0
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dice.randomize()


func _exit_tree() -> void:
	leave()


func _process(delta: float) -> void:
	if him == null:
		_wait(delta)
	elif him.ready_to_go():
		go(minf(delta, 0.1))


# Whether he comes, asked once a second of a show playing.
func _wait(delta: float) -> void:
	if not playing.is_valid() or not bool(playing.call()):
		return
	_played += delta
	_second += delta
	if soon and _played > SOON:
		soon = false
		come()
	if _second < 1.0:
		return
	_second = 0.0
	if _played > SETTLES and _played - _last > APART and _dice.randf() < ODDS:
		come()


## He comes, now. Nothing where there is no picture to come into, or he is here already.
func come() -> void:
	var show := _picture()
	if him != null or show.size.x < 40.0 or not is_inside_tree():
		return
	_last = _played
	var under: Node = over.call() if over.is_valid() else null
	if under != null and under.get_parent() == get_parent():
		get_parent().move_child(self, under.get_index() + (1 if under.get_index() < get_index() else 0))
	him = HomeGhost.new()
	him.led = true
	add_child(him)
	_legs = _way(show, _panel())
	_leg = 0
	_since = 0.0
	_seen = 0.0
	_at = _legs[0]["to"]
	_near = float(_legs[0]["near"])
	_begin()


## He is let go of, wherever he was.
func leave() -> void:
	for p in _panes:
		if is_instance_valid(p["node"]):
			(p["node"] as Node).queue_free()
	_panes.clear()
	if him != null:
		him.queue_free()
	him = null


func _picture() -> Rect2:
	return picture.call() if picture.is_valid() else Rect2()


# The panel he goes behind: the widest open.
func _panel() -> Rect2:
	var best := Rect2()
	for n in get_tree().get_nodes_in_group(SidePanel.GROUP):
		var c := n as Control
		if c != null and c.is_visible_in_tree() and c.get_viewport() == get_viewport() and c.size.x > best.size.x:
			best = c.get_global_rect()
	return best


# What he does here, a leg each: where to, how near by then, how long it takes (s) and what he is at meanwhile ([constant
# HomeGhost.DOES]). `behind` is the panel, none where nothing is open.
func _way(show: Rect2, behind: Rect2) -> Array[Dictionary]:
	var r := minf(size.y * HomeGhost.TALL, HomeGhost.TALLEST)
	var place := func(x0: float, x1: float, y0: float, y1: float) -> Vector2:
		return show.position + Vector2(_dice.randf_range(x0, x1), _dice.randf_range(y0, y1)) * show.size
	var out: Array[Dictionary] = []
	var leg := func(to: Vector2, near: float, takes: float, does: String) -> void:
		out.append({"to": to, "near": near, "takes": takes, "does": does})
	var acts := ["wave", "spin", "sing", "loop", "wave"]
	leg.call(place.call(0.3, 0.7, 0.16, 0.4), 0.0, 0.0, "far")
	leg.call(place.call(0.2, 0.8, 0.2, 0.45), 0.2, 5.0, "drift")
	leg.call(place.call(0.3, 0.7, 0.35, 0.65), 0.6, 4.0, "drift")
	leg.call(out[-1]["to"], 0.65, 2.6, acts[_dice.randi() % acts.size()])
	if behind.has_area():
		# through the picture's edge and in behind the cards, along behind them, round the edge to look back, and away
		var right := show.get_center().x > behind.get_center().x
		var edge := behind.end.x if right else behind.position.x
		var out_by := 1.0 if right else -1.0
		var low := behind.position.y + r
		var high := maxf(behind.end.y - r, low)
		leg.call(Vector2(edge - out_by * behind.size.x * 0.45, _dice.randf_range(low, high)), 1.0, 5.0, "drift")
		leg.call(Vector2(edge - out_by * r * 0.8, _dice.randf_range(low, high)), 1.0, 4.0, "drift")
		leg.call(Vector2(edge + out_by * r * PEEKS, out[-1]["to"].y), 1.0, 1.1, "drift")
		leg.call(out[-1]["to"], 1.0, 2.8, "wave")
		leg.call(Vector2(edge - out_by * r * 0.9, out[-1]["to"].y), 1.0, 0.8, "drift")
		leg.call(place.call(0.3, 0.7, 0.2, 0.5), 0.5, 5.0, "drift")
	leg.call(place.call(0.2, 0.8, 0.1, 0.3), 0.0, 5.0, "drift")
	return out


func _begin() -> void:
	_since = 0.0
	_from = _at
	_from_near = _near
	var leg := _legs[_leg]
	him.begin(String(leg["does"]))
	him.takes = maxf(float(leg["takes"]), 0.01)
	_bow = ((leg["to"] as Vector2) - _from).orthogonal() * _dice.randf_range(-0.22, 0.22)


## He goes on by [param delta] seconds.
func go(delta: float) -> void:
	var show := _picture()
	if show.size.x < 40.0:
		leave()
		return
	var fast := HURRIED if _hurried() else 1.0
	_since += delta * fast
	var leg := _legs[_leg]
	var takes := float(leg["takes"])
	while _since >= takes:
		_at = leg["to"]
		_near = float(leg["near"])
		_leg += 1
		if _leg >= _legs.size():
			leave()
			return
		_begin()
		leg = _legs[_leg]
		takes = float(leg["takes"])
	var k := smoothstep(0.0, 1.0, _since / takes)
	_at = _from.lerp(leg["to"], k) + _bow * sin(PI * k)
	_near = lerpf(_from_near, float(leg["near"]), k)
	# (seen little by little, and gone by the end of his last way off)
	_seen = move_toward(_seen, 0.0 if _leg == _legs.size() - 1 and takes - _since < FADES else 1.0, delta * fast / FADES)
	him.lead(_at, _near, _seen, _since / takes, delta * fast)
	_lit(delta, show)
	_panes_for(show)
	_tell_panes()


# Whether something is too near him to stay for: the pointer.
func _hurried() -> bool:
	return _near > 0.4 and get_local_mouse_position().distance_to(_at) < him.tall() * SHY


func _tell_panes() -> void:
	for p in _panes:
		var pane: Control = p["node"]
		him.twin_told(p["twin"], pane.get_global_transform().affine_inverse() * him.get_global_transform(),
			_tint if p["kind"] == "show" else Color.WHITE, 0.35 if p["kind"] == "show" else 1.0)


# The light he is in where the picture is under him, followed slowly.
func _lit(delta: float, show: Rect2) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOKS
	var under := Color(0.6, 0.6, 0.64)
	if light.is_valid():
		var all := Vector3.ZERO
		var r := him.tall() * 0.5
		for j in 3:
			for i in 3:
				var at := (get_global_transform() * (_at + Vector2(i - 1, j - 1) * r)).clamp(show.position, show.end
					- Vector2.ONE)
				var c: Color = light.call(at)
				all += Vector3(c.r, c.g, c.b) / 9.0
		under = Color(all.x, all.y, all.z)
	var most := maxf(maxf(under.r, under.g), maxf(under.b, 0.02))
	var hue := Color(under.r / most, under.g / most, under.b / most).lerp(Color.WHITE, OWN)
	var bright := clampf(0.3 + under.get_luminance() * 1.3, 0.3, 1.0)
	_tint = _tint.lerp(Color(hue.r * bright, hue.g * bright, hue.b * bright), 1.0 - exp(-LOOKS * FOLLOWS))


# A pane to each world there is now, where it is now.
func _panes_for(show: Rect2) -> void:
	var here := get_global_rect()
	_pane("show", null, show)
	var open := _panel().has_area()
	# (nothing open, the window is the show's alone and he stays in it)
	var none := Rect2()
	_pane("left", null, Rect2(here.position, Vector2(show.position.x - here.position.x, here.size.y)) if open else none)
	_pane("right", null, Rect2(Vector2(show.end.x, here.position.y), Vector2(here.end.x - show.end.x, here.size.y)) if open
		else none)
	_pane("above", null, Rect2(Vector2(show.position.x, here.position.y), Vector2(show.size.x, show.position.y - here.position.y))
		if open else none)
	_pane("below", null, Rect2(Vector2(show.position.x, show.end.y), Vector2(show.size.x, here.end.y - show.end.y)) if open
		else none)
	for n in get_tree().get_nodes_in_group(SidePanel.GROUP):
		var c := n as Control
		if c != null and c.is_visible_in_tree() and c.get_viewport() == get_viewport():
			_pane("in", c, Rect2())


func _pane(kind: String, panel: Control, rect: Rect2) -> void:
	_panes = _panes.filter(func(q: Dictionary) -> bool: return is_instance_valid(q["node"]))
	var mine: Dictionary = {}
	for q in _panes:
		if q["kind"] == kind and q["panel"] == panel:
			mine = q
	if mine.is_empty():
		var node := Control.new()
		node.clip_contents = true
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var twin := him.twin()
		node.add_child(twin)
		if panel != null:
			# (first in it: over its background, under its cards; a container gives it all its room)
			panel.add_child(node)
			panel.move_child(node, 0)
		else:
			add_child(node)
		mine = {"node": node, "twin": twin, "kind": kind, "panel": panel}
		_panes.append(mine)
	if panel == null:
		var at: Control = mine["node"]
		at.visible = rect.size.x > 0.5 and rect.size.y > 0.5
		at.global_position = rect.position
		at.size = rect.size.max(Vector2.ZERO)
