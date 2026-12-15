extends Layer.Base

## solids - things in space under one lens: the layer kind `solids` ([constant Layer.REGISTRY] names it by path). `things` is
## what is there, in order, each a list of [name, value] with a `kind` ([constant THINGS]) and the settings of that kind (its
## `ROWS`):
##
##   bodies   faceted solids ([Carved]), each turning, lit, seen through or bare to its wires in patches; they may rest against
##            each other, come apart or fly open on a beat
##   panels   flat panels standing in a ring the spectrum slides, the whole ring tumbling, a twist traveling round it
##   shards   a flat sheet in pieces, which bursts on a beat, gathers again and goes on cracking as the music strains it
##
## Any of them are there together: one sort puts every piece of every thing far to near, so a panel passes behind a body and in
## front of it. A kind is a [Thing]; a piece is one body, one panel, one shard.
##
## The lens ([Lens3D]) stands `distance` from the middle and looks at it, round it by `yaw` and `orbit`, over it by `pitch` and
## `rise`. Each of yaw, pitch and rise is [where it rests, how far it sways either way, how fast, in radians a second].
##
## Things are drawn from the scene's own dice as they are told, and the layer draws nothing else. A declaration whose other
## draws come between tells the rest after (`tell`): `things` adds things, `more` is more settings for the last of them, drawn
## then.
##
## Test: tests/layers/solids_unit.gd

## What may be there, each a script of its own.
const THINGS := {
	"bodies": "res://src/layers/solid_bodies.gd",
	"panels": "res://src/layers/solid_panels.gd",
	"shards": "res://src/layers/solid_shards.gd",
}

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"fov": {"label": "Field of view", "type": "number", "min": 5.0, "max": 120.0, "default": 55.0,
		"blurb": "How wide the lens sees, in degrees: wide and near, what is close looms."},
	"distance": {"label": "Distance", "type": "number", "min": 0.2, "max": 60.0, "default": 4.0,
		"blurb": "How far from the middle the lens stands."},
	"narrow": {"label": "Narrow", "type": "number", "min": 0.05, "max": 4.0, "default": 1.0,
		"blurb": "How far it stands at the sides for each step in front: under 1 its way round is a narrow oval."},
	"yaw": {"label": "Yaw", "type": "list", "default": [0.0, 0.0, 0.0],
		"blurb": "How far round the middle it stands, in radians: [at rest, how far it sways, how fast]."},
	"pitch": {"label": "Pitch", "type": "list", "default": [0.0, 0.0, 0.0],
		"blurb": "How far over the middle it stands, in radians: [at rest, how far it sways, how fast]."},
	"rise": {"label": "Rise", "type": "list", "default": [0.0, 0.0, 0.0],
		"blurb": "How far it is lifted besides, no nearer and no farther: [at rest, how far it sways, how fast]."},
	"orbit": {"label": "Orbit", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How far it has gone round besides, in radians: a value that moves (a sum is a flight round)."},
	"middle": {"label": "Middle", "type": "number", "min": -10.0, "max": 10.0, "default": 0.0,
		"blurb": "How high the middle it looks at stands."},
	"things": {"label": "Things", "type": "list", "moves": true, "default": [],
		"blurb": "What is there, in order, each a list of [name, value] with a `kind`: bodies, panels or shards."},
	"more": {"label": "More", "type": "list", "moves": true, "default": [],
		"blurb": "More settings for the last thing there, a list of [name, value]: what a declaration can only tell once the thing is drawn."},
}

const STEPS := 1048576.0       # how finely the sort tells depths apart: this many steps to a unit
const PIECES := 20             # the bits of a sort key that say which piece


## Something in space: told its settings by name, drawn from the dice as it is told them, stepped with the music, and drawn
## piece by piece where the sort puts it. Its settings are its `ROWS`.
class Thing:
	extends RefCounted

	## What it is told, by name, of its rows.
	var told := {}
	## Whether it plays one sequence and ends, and whether a texture of its repeats ([member Layer.Base.lifecycle]).
	var ends := false
	var repeats := false

	func rows() -> Dictionary:
		return {}

	## The setting [param k], its row's default where it is not told.
	func said(k: String) -> Variant:
		return told[k] if told.has(k) else (rows()[k] as Dictionary)["default"]

	func amount(k: String) -> float:
		return float(said(k))

	## A list of two numbers.
	func pair(k: String) -> Vector2:
		var r: Array = said(k)
		return Vector2(float(r[0]), float(r[1]))

	func moving(k: String) -> ShowValue:
		var s := ShowValue.of(said(k))
		if not s.error.is_empty():
			push_error("ghost: solids - %s: %s" % [k, s.error])
		return s

	## The settings [param more], by name, what they leave to chance drawn from [param dice]. [param first] as it is made: the
	## rows it is not told are then taken as they stand.
	func tell(_more: Dictionary, _dice: RandomNumberGenerator, _first: bool) -> void:
		pass

	func step(_now: ShowValue.Now, _dt: float, _life: float) -> void:
		pass

	## How many pieces it is drawn in, how far each is from the lens, and the drawing of one.
	func pieces() -> int:
		return 0

	func depth(_i: int, _lens: Lens3D) -> float:
		return 0.0

	func draw(_ci: CanvasItem, _i: int, _lens: Lens3D, _u: float) -> void:
		pass

	## What is drawn over everything.
	func over(_ci: CanvasItem, _lens: Lens3D, _u: float) -> void:
		pass

	func finished() -> bool:
		return false


	## [param v] as it is, or drawn between its two numbers where it is a range.
	static func drawn(v: Variant, dice: RandomNumberGenerator) -> float:
		if not v is Array:
			return float(v)
		var lo := float(v[0])
		var hi := float(v[1])
		return dice.randf_range(lo, hi) if hi != lo else lo


## What a frame reads its values at: the player's, handed when it makes the layer, else the layer's own.
var now := ShowValue.Now.new():
	set(v):
		now = v
		_own_now = false

var _own_now := true
var _dice: RandomNumberGenerator            # the scene's own, which the things are drawn from
var _things: Array[Thing] = []
var _lens := Lens3D.new()
var _life := 0.0
var _distance := 4.0
var _narrow := 1.0
var _yaw := Vector3.ZERO
var _pitch := Vector3.ZERO
var _rise := Vector3.ZERO
var _orbit := ShowValue.constant(0.0)


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	var none := RandomNumberGenerator.new()
	none.seed = 0
	super(none, c)
	_dice = seed_rng
	_settle()
	_put(cfg.get("things", []))
	_add(cfg.get("more", []))


## More settings, after its making: `things` adds to what is there, `more` to the last of them.
func tell(told: Dictionary) -> void:
	cfg.merge(told, true)
	_settle()
	if told.has("things"):
		_put(told["things"])
	if told.has("more"):
		_add(told["more"])


func _settle() -> void:
	_lens.fov = num("fov", 55.0)
	_distance = num("distance", 4.0)
	_narrow = num("narrow", 1.0)
	_yaw = _sway(cfg.get("yaw", [0.0, 0.0, 0.0]))
	_pitch = _sway(cfg.get("pitch", [0.0, 0.0, 0.0]))
	_rise = _sway(cfg.get("rise", [0.0, 0.0, 0.0]))
	_lens.look = Vector3(0.0, num("middle", 0.0), 0.0)
	_orbit = ShowValue.of(cfg.get("orbit", 0.0))
	if not _orbit.error.is_empty():
		push_error("ghost: solids - %s" % _orbit.error)


## Put [param rows] there, each drawn now, in order.
func _put(rows: Array) -> void:
	for row: Array in rows:
		var told := _named(row)
		var kind := String(told.get("kind", ""))
		if not THINGS.has(kind):
			push_error("ghost: solids - nothing named '%s' to put there (%s)" % [kind, ", ".join(THINGS.keys())])
			continue
		told.erase("kind")
		var thing: Thing = (load(String(THINGS[kind])) as GDScript).new()
		_things.append(thing)
		_say(thing, told, true)


func _add(row: Array) -> void:
	if row.is_empty():
		return
	if _things.is_empty():
		push_error("ghost: solids - `more` is for the last thing there, and there is none")
		return
	_say(_things[_things.size() - 1], _named(row), false)


func _say(thing: Thing, told: Dictionary, first: bool) -> void:
	for k: String in told:
		if not thing.rows().has(k):
			push_error("ghost: solids - no setting '%s' (%s)" % [k, ", ".join(thing.rows().keys())])
	thing.told.merge(told, true)
	thing.tell(told, _dice, first)
	lifecycle = "oneshot" if _things.any(func(t: Thing) -> bool: return t.ends) else "loop"
	repeats = _things.any(func(t: Thing) -> bool: return t.repeats)


static func _named(row: Array) -> Dictionary:
	var out := {}
	for of: Array in row:
		out[String(of[0])] = of[1]
	return out


static func _sway(v: Variant) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	if _own_now:
		now.frame += 1
		now.dt = dt
		now.features = f
	_life += dt
	var yaw := _yaw.x + _yaw.y * sin(_life * _yaw.z) + float(_orbit.at(now))
	var pitch := _pitch.x + _pitch.y * sin(_life * _pitch.z)
	var out := cos(pitch) * _distance
	_lens.eye = _lens.look + Vector3(sin(yaw) * out * _narrow,
		sin(pitch) * _distance + _rise.x + _rise.y * sin(_life * _rise.z), cos(yaw) * out)
	for thing in _things:
		thing.step(now, dt, _life)


func draw(ci: CanvasItem, u: float) -> void:
	_lens.prepare()
	for piece in _far_to_near():
		_things[piece.x].draw(ci, piece.y, _lens, u)
	for thing in _things:
		thing.over(ci, _lens, u)


## Every piece of every thing, the farthest from the lens first: which thing, which piece of it.
func _far_to_near() -> Array[Vector2i]:
	var keys := PackedInt64Array()
	var pieces: Array[Vector2i] = []
	for k in _things.size():
		for i in _things[k].pieces():
			keys.append((int(-_things[k].depth(i, _lens) * STEPS) << PIECES) | pieces.size())
			pieces.append(Vector2i(k, i))
	keys.sort()
	var out: Array[Vector2i] = []
	for key in keys:
		out.append(pieces[key & ((1 << PIECES) - 1)])
	return out


## Whether every thing that ends has.
func finished() -> bool:
	return _things.all(func(t: Thing) -> bool: return not t.ends or t.finished())
