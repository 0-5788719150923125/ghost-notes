extends Layer.Base
class_name CastLayer

## CastLayer - a stage as one layer among others: actors and the track that moves them ([StageActs], [Cast], [Track]), written
## as a storyboard's stage entry writes them, through a camera of the layer's own. The layer kind `cast`.
##
## Its [code]board[/code] is a row of the scene's own tables:
##
##   camera, cast, track   as a storyboard's stage entry says them ([Storyboard]): {eye, look, fov}; the actors; the spans
##   arrival               a track played beside it, and only when the scene grew out of another
##   takes                 what becomes of each thing that one handed on, in order: `key` the thing, `to` the actor that takes it,
##                         `as` what it takes it as ([method Cast.Actor.take]), a number by `times` and `plus`. An actor handed
##                         and taken as a parameter gives its own (the color of the body that came)
##   hands                 what this one hands on: `key` its name there, `from` the actor, `as` what of it ([method Cast.Actor.hand])
##
## `{"use": name}` anywhere in the board is the value [code]given[/code] under that name, so what the scene draws or is told
## reaches an actor, a place or a verb. The board's own ranges are drawn as a storyboard's are, once, by the actor or the verb.
##
## Its track runs only once the scene is on screen (a scene is warmed before it is, and a span spent then is never seen), or
## where no scene holds the layer; the actors' own life runs always. Grown out of another scene it begins from what that one
## handed, its track not yet begun.
##
## Test: tests/scene/cast_layer_unit.gd; through the Director, tests/scene/cast_morph_check.gd.

const FIELDS := {
	"board": {"label": "Board", "type": "data", "default": {},
		"blurb": "The stage: its camera, its cast, the track that moves them, and what it takes from the scene before and hands to the next."},
	"given": {"label": "Given", "type": "list", "default": [],
		"blurb": "Values the board uses by name, each [name, value]; a third item turns a place that many radians about the middle of the frame, clockwise as it is seen."},
	"morph_in": {"label": "Grows out of", "type": "text", "default": "",
		"blurb": "The shape it can grow out of: a scene that leaves the same shape becomes this one with no cut. Empty for none."},
	"morph_out": {"label": "Leaves", "type": "text", "default": "", "blurb": "The shape it leaves for the next scene to grow out of. Empty for none."},
	"once": {"label": "Once", "type": "toggle", "default": false,
		"blurb": "Plays its track once and is over, the scene with it. Off, it stays on as long as the scene does."},
}


## One thing handed on or taken: its [member key] between the two scenes, the actor it is, what of that actor it is, and the
## mapping of a number taken.
class Share extends RefCounted:
	var key := ""
	var who := ""
	var what := ""
	var times := 1.0
	var plus := 0.0


## The stage as it is played: its cast by name, its lens.
var acts := StageActs.new()

var _track: Track                        # null: nothing moves them
var _arrival: Track                      # ...the one beside it, once the scene has grown out of another
var _arrived := false
var _takes: Array[Share] = []
var _hands: Array[Share] = []
var _played := 0.0                       # seconds its track has run


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	super(seed_rng, c)
	morph_in = txt("morph_in", "")
	morph_out = txt("morph_out", "")
	if flag("once", false):
		lifecycle = "oneshot"
	var board := _filled(cfg.get("board", {}), cfg.get("given", []))
	acts.lens = Lens3D.new()
	acts.place_lens(board.get("camera"), rng)
	acts.enter(board.get("cast", []), rng)
	if board.get("track") is Dictionary:
		_track = Track.new(board["track"], rng)
	if board.get("arrival") is Dictionary:
		_arrival = Track.new(board["arrival"], rng)
	_takes = _shares(board.get("takes", []), "to")
	_hands = _shares(board.get("hands", []), "from")


## [param board] with each `{"use": name}` in it the value [param given] names.
static func _filled(board: Dictionary, given: Array) -> Dictionary:
	var named := {}
	for g: Array in given:
		named[g[0]] = g[1] if g.size() < 3 else _turned(g[1], float(g[2]))
	var out: Variant = Storyboard.expanded({"board": board}, named)
	for name: String in _unfilled(out):
		push_error("ghost: CastLayer - its board uses '%s', and it is given %s" % [name, ", ".join(named.keys())])
	return (out as Dictionary)["board"]


## The names [param v] still uses.
static func _unfilled(v: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if v is Dictionary and (v as Dictionary).has("use"):
		out.append(String((v as Dictionary)["use"]))
	for x: Variant in ((v as Dictionary).values() if v is Dictionary else v if v is Array else []):
		out.append_array(_unfilled(x))
	return out


## The place [param at] ([x, y, z]) turned [param by] radians about the middle of the frame.
static func _turned(at: Array, by: float) -> Array:
	var p := Vector3(float(at[0]), float(at[1]), float(at[2])).rotated(Vector3.BACK, -by)
	return [p.x, p.y, p.z]


static func _shares(rows: Array, who: String) -> Array[Share]:
	var out: Array[Share] = []
	for row: Dictionary in rows:
		var s := Share.new()
		s.key = String(row["key"])
		s.who = String(row[who])
		s.what = String(row["as"])
		s.times = float(row.get("times", 1.0))
		s.plus = float(row.get("plus", 0.0))
		out.append(s)
	return out


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	acts.scene = scene
	acts.half = h
	if scene == null or scene.is_inside_tree():
		_played += dt
		if _arrived and _arrival != null:
			_arrival.advance(_played, phase_span(_arrival.nominal), acts, f, dt)
		if _track != null:
			_track.advance(_played, phase_span(_track.nominal), acts, f, dt)
	acts.step(f, dt)


func draw(ci: CanvasItem, u: float) -> void:
	acts.draw(ci, u)


func finished() -> bool:
	return (_track == null or _track.finished()) and (not _arrived or _arrival == null or _arrival.finished())


func morph_payload() -> Dictionary:
	var out := {}
	acts.lens.prepare()
	for s in _hands:
		var a := acts.actor(s.who)
		if a != null:
			out[s.key] = a.hand(s.what, acts.lens)
	return out


func begin_morph(handed: Dictionary) -> void:
	acts.lens.prepare()
	for s in _takes:
		var a := acts.actor(s.who)
		if a == null or not handed.has(s.key):
			continue
		var v: Variant = handed[s.key]
		if v is Cast.Actor and s.what != "body":
			v = (v as Cast.Actor).hand(s.what, acts.lens)
		a.take(s.what, float(v) * s.times + s.plus if v is float or v is int else v, acts.lens)
	_arrived = true
	_played = 0.0
