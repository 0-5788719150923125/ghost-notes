extends "res://src/layers/solids.gd".Thing

## solid_bodies - faceted solids in space, the kind `bodies` of the layer `solids` (src/layers/solids.gd): each worked from a plain
## one ([Carved], `make`) with a place, a size, a turn and a spin of its own. One body stands at `at`; several are strewn round it
## (`spread`, `stray`) and, where told, pushed apart until they only lean on each other (`apart`), each dented where another
## presses it (`dent`), the dent staying where they touch as the body turns through it.
##
## A setting that may be a range, [lowest, highest], is drawn for each body, in the order of the rows; a single number draws
## nothing. What is told later (`more`) is drawn then.
##
## The music: `level` (every body's) or a gate of its own for each ([Activation], `gate`) says how far a body is stirred, which
## speeds its spin (`spin_by`) and, gated, scales its glow and its burst. What it does is light (`glow`), its faces lighting one
## by one (`flicker`), its faces thrown out on a beat and falling back (`burst`), or the whole coming apart once and ending the
## scene (`crumble`).
##
## `flat`, each is seen from straight in front at its place in the frame, as if the lens stood a few of its own sizes away, so
## none is bent by standing at the side; they are drawn in the order they were made, behind all the lens sees. Only a flat body
## may be bare: its coat is eaten through in patches that creep, and the wires of its faces show ([method Mesh3D.draw_revealed]).
##
## Test: tests/layers/solids_unit.gd

const EDGES := ["none", "dark", "bright"]

const ROWS := {
	"count": {"label": "Bodies", "type": "count", "min": 1, "max": 60, "default": 1, "blurb": "How many there are."},
	"make": {"label": "Make", "type": "map", "default": {},
		"blurb": "How each is worked, a row of Carved's: its base and what is done to it."},
	"spin": {"label": "Spin", "type": "list", "default": [0.0, 0.0, 0.0],
		"blurb": "How fast it turns about each axis, in radians a second, each a number or a range; with `spin_rate` only which way."},
	"at": {"label": "Place", "type": "vec3", "default": [0.0, 0.0, 0.0], "blurb": "Where the middle of them all is."},
	"spread": {"label": "Spread", "type": "data", "default": 0.0,
		"blurb": "How far from that middle a body stands, in any direction across the frame: a number or a range."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.6, "blurb": "The first body's hue, 0 to 1 around the wheel."},
	"hue_walk": {"label": "Hue walk", "type": "signed", "default": 0.0,
		"blurb": "How far the hue walks from the first body to the last."},
	"hue_stray": {"label": "Hue stray", "type": "fraction", "default": 0.0,
		"blurb": "How far each body's hue strays from that, either way."},
	"stray": {"label": "Stray", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "How far each is set from its place besides, across and up."},
	"size": {"label": "Size", "type": "data", "default": 0.5,
		"blurb": "How large it is, its middle to its surface: a number or a range."},
	"turned": {"label": "Turned", "type": "list", "default": [0.0, 0.0, 0.0],
		"blurb": "How it is turned about each axis as it begins, in whole turns, each a number or a range."},
	"spin_rate": {"label": "Spin rate", "type": "data", "default": 0.0,
		"blurb": "How fast it turns whichever way `spin` says, in radians a second: a number or a range. 0, as fast as `spin` itself."},
	"sat": {"label": "Saturation", "type": "data", "default": 0.5, "blurb": "How colored it is: a number or a range."},
	"gloss": {"label": "Gloss", "type": "data", "default": 0.0, "blurb": "How brightly it glints: a number or a range."},
	"rough": {"label": "Roughness", "type": "data", "default": 0.6,
		"blurb": "How broad and dull the glint is, 1 the dullest: a number or a range."},
	"react": {"label": "Response", "type": "data", "default": 1.0,
		"blurb": "How strongly a gated body answers: a number or a range."},
	"bare": {"label": "Bare", "type": "fraction", "default": 0.0,
		"blurb": "How many of them are eaten through to their wires in patches."},
	"bare_by": {"label": "How bare", "type": "data", "default": -0.2,
		"blurb": "How much of a bare one's coat is gone: -0.4 hardly any, 0 about half. A number or a range."},
	"bare_soft": {"label": "Bare edges", "type": "data", "default": 0.16,
		"blurb": "How soft the edges of the holes are: a number or a range."},
	"bare_grain": {"label": "Bare grain", "type": "data", "default": 0.05,
		"blurb": "How fine the holes are: a number or a range."},
	"wires": {"label": "Wires", "type": "list", "default": [0.0, 0.0, 1.0, 0.7],
		"blurb": "The color of the wires in the holes, [hue, saturation, brightness, opacity], each a number or a range."},
	"creep": {"label": "Creep", "type": "data", "default": 0.0,
		"blurb": "How fast the holes creep over it, either way: a number or a range."},
	"flicker_rate": {"label": "Flicker rate", "type": "data", "default": 0.0,
		"blurb": "How fast each face of it lights and dims by itself where `flicker` lights them, in radians a second: a number or a range."},
	"own_axes": {"label": "About its own axes", "type": "toggle", "default": true,
		"blurb": "Whether it turns about its axes as they stand now, a tumble; off, each of its three turns only runs on."},
	"spin_by": {"label": "Spin by level", "type": "vec2", "default": [1.0, 0.0],
		"blurb": "How much of its spin it has unstirred, and how much more fully stirred."},
	"level": {"label": "Level", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How far every body is stirred, where none has a gate: a value that moves."},
	"gate": {"label": "Stillness", "type": "number", "min": -1.0, "max": 1.0, "default": -1.0,
		"blurb": "How many of them stay rooted while the rest stir, each by a gate of its own drawn as it is told. Below 0, no gates."},
	"gate_drive": {"label": "Gate drive", "type": "data", "moves": true, "default": 0.0,
		"blurb": "What opens the gates: a value that moves."},
	"glow": {"label": "Glow", "type": "data", "moves": true, "default": 0.0, "blurb": "What lights a body: a value that moves."},
	"flicker": {"label": "Flicker", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How brightly its faces light, one by one: a value that moves."},
	"burst": {"label": "Burst", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How far its faces are thrown out, a share of its size: a value that moves, the farthest lately holding."},
	"burst_back": {"label": "Burst falls back", "type": "number", "min": 0.0, "max": 20.0, "default": 0.5,
		"blurb": "How fast thrown faces come back, shares of its size a second."},
	"crumble": {"label": "Crumble", "type": "list", "default": [],
		"blurb": "Coming apart once: [how fast its faces part, how far at most, the seconds until it is over]. Empty, it holds."},
	"apart": {"label": "Apart", "type": "fraction", "default": 0.0,
		"blurb": "How near two may stand, a share of their sizes together: nearer, they are pushed apart as they are made. 0 leaves them."},
	"dent": {"label": "Dent", "type": "fraction", "default": 0.0,
		"blurb": "How deeply a body gives where another presses into it."},
	"edge": {"label": "Edges", "type": "text", "default": "none",
		"blurb": "The line along each face's edges: none, dark or bright."},
	"alpha": {"label": "Opacity", "type": "fraction", "default": 1.0, "blurb": "How opaque its faces are."},
	"hue_shift": {"label": "Hue shift", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How far the hue moves as the show plays: a value that moves."},
	"flat": {"label": "Flat", "type": "toggle", "default": false,
		"blurb": "Whether each is seen from straight in front at its place in the frame, in units of the frame's shorter side, and not through the lens."},
}

const FLICKER_MOST := 0.85      # the brightest a face lights by itself
const PUSHES := 32              # how many times over bodies are pushed apart, at most
const FACING := 0.15            # how squarely a corner faces what presses it before it gives
const BEHIND := 1.0e5           # a flat body is as if this far off
## The settings that say where the bodies stand and how large they are.
const PLACED := ["at", "spread", "stray", "size", "apart", "dent", "count"]


## One body.
class Body:
	extends RefCounted
	var mesh: Mesh3D
	var rest := PackedVector3Array()        # its corners undented
	var at := Vector3.ZERO
	var spread := Vector3.ZERO
	var stray := Vector3.ZERO
	var size := 0.5
	var basis := Basis.IDENTITY
	var angles := Vector3.ZERO
	var way := Vector3.ZERO
	var spin := Vector3.ZERO
	var hue := 0.0
	var off := 0.0                          # how far its hue strays
	var sat := 0.5
	var gloss := 0.0
	var rough := 0.6
	var react := 1.0
	var coat: ImageTexture                  # null: whole
	var wires := Color.WHITE
	var creep := 0.0
	var creep_rate := 0.0
	var creep_turn := 0.0
	var phases := PackedFloat64Array()      # each face's place in its own flicker, and how fast it goes
	var rates := PackedFloat64Array()
	var open := 0.0                         # how far its faces are thrown out
	var glow := 0.0
	var pressed := PackedVector3Array()     # the way to each body that presses it, and how deeply it gives there
	var deep := PackedFloat64Array()


var _bodies: Array[Body] = []
var _gate: Activation                       # null: every body is stirred alike
var _gate_drive := ShowValue.constant(0.0)
var _level := ShowValue.constant(0.0)
var _spin_by := Vector2(1.0, 0.0)
var _own_axes := true
var _glow := ShowValue.constant(0.0)
var _flicker := ShowValue.constant(0.0)
var _flickers := false
var _burst := ShowValue.constant(0.0)
var _burst_back := 0.5
var _crumble := Vector3.ZERO                # no seconds: it holds
var _over := false
var _edge := 0
var _alpha := 1.0
var _hue_shift := ShowValue.constant(0.0)
var _shift := 0.0
var _flat := false


func rows() -> Dictionary:
	return ROWS


func tell(more: Dictionary, dice: RandomNumberGenerator, first: bool) -> void:
	if first:
		for i in maxi(1, int(amount("count"))):
			_bodies.append(Body.new())
	for i in _bodies.size():
		_draw_body(_bodies[i], more, dice, first)
		var walked := amount("hue") + amount("hue_walk") * float(i) / float(maxi(1, _bodies.size() - 1))
		_bodies[i].hue = fposmod(walked + _bodies[i].off, 1.0)
	_settle()
	if first or more.keys().any(func(k: String) -> bool: return PLACED.has(k)):
		_place(dice)
	if more.has("gate"):
		_gate = Activation.new(_bodies.size(), dice, amount("gate")) if amount("gate") >= 0.0 else null
	repeats = _bodies.any(func(b: Body) -> bool: return b.coat != null)
	ends = _crumble.z > 0.0


func _settle() -> void:
	_gate_drive = moving("gate_drive")
	_level = moving("level")
	_spin_by = pair("spin_by")
	_own_axes = bool(said("own_axes"))
	_glow = moving("glow")
	_flicker = moving("flicker")
	_flickers = said("flicker") is Dictionary or amount("flicker") > 0.0
	_burst = moving("burst")
	_burst_back = amount("burst_back")
	var crumble: Array = said("crumble")
	_crumble = Vector3(float(crumble[0]), float(crumble[1]), float(crumble[2])) if crumble.size() == 3 else Vector3.ZERO
	_edge = EDGES.find(String(said("edge")))
	if _edge < 0:
		push_error("ghost: solids - no edge '%s' (%s)" % [said("edge"), ", ".join(EDGES)])
		_edge = 0
	_alpha = amount("alpha")
	_hue_shift = moving("hue_shift")
	_flat = bool(said("flat"))


## What body [param b] is of its own, of the rows told now ([param more]), in the order of the rows.
func _draw_body(b: Body, more: Dictionary, dice: RandomNumberGenerator, first: bool) -> void:
	if first or more.has("make"):
		b.mesh = Carved.mesh(said("make"), dice)
		b.rest = b.mesh.verts.duplicate()
	if first or more.has("spin"):
		b.way = _three("spin", dice)
	if more.has("spread"):
		var out := drawn(said("spread"), dice)
		b.spread = Vector3.RIGHT.rotated(Vector3.BACK, dice.randf() * TAU) * out
	if more.has("hue_stray") and amount("hue_stray") > 0.0:
		b.off = dice.randf_range(-amount("hue_stray"), amount("hue_stray"))
	if more.has("stray"):
		var far := pair("stray")
		var x := dice.randf_range(-far.x, far.x)
		b.stray = Vector3(x, dice.randf_range(-far.y, far.y), 0.0)
	if first or more.has("size"):
		b.size = drawn(said("size"), dice)
	if first or more.has("turned"):
		b.angles = _three("turned", dice) * TAU
		b.basis = Basis.from_euler(b.angles)
	if first or more.has("spin") or more.has("spin_rate"):
		var rate := drawn(said("spin_rate"), dice)
		b.spin = b.way.normalized() * rate if rate > 0.0 else b.way
	if first or more.has("sat"):
		b.sat = clampf(drawn(said("sat"), dice), 0.0, 1.0)
	if first or more.has("gloss"):
		b.gloss = clampf(drawn(said("gloss"), dice), 0.0, 1.0)
	if first or more.has("rough"):
		b.rough = clampf(drawn(said("rough"), dice), 0.05, 1.0)
	if first or more.has("react"):
		b.react = drawn(said("react"), dice)
	if more.has("bare"):
		b.coat = null
		if dice.randf() < amount("bare"):
			_bare(b, dice)
	if more.has("flicker_rate"):
		b.phases.clear()
		b.rates.clear()
		for _i in b.mesh.faces.size():
			b.phases.append(dice.randf() * TAU)
			b.rates.append(drawn(said("flicker_rate"), dice))


## The holes in body [param b]'s coat and the wires under it.
func _bare(b: Body, dice: RandomNumberGenerator) -> void:
	var gone := drawn(said("bare_by"), dice)
	var soft := drawn(said("bare_soft"), dice)
	b.coat = Mesh3D.reveal_texture(dice, gone, soft, drawn(said("bare_grain"), dice))
	var wires: Array = said("wires")
	var c := PackedFloat64Array()
	for v: Variant in wires:
		c.append(drawn(v, dice))
	b.wires = Color.from_hsv(fposmod(c[0], 1.0), clampf(c[1], 0.0, 1.0), clampf(c[2], 0.0, 1.0), c[3])
	b.creep_rate = drawn(said("creep"), dice) * (1.0 if dice.randf() < 0.5 else -1.0)
	b.creep_turn = dice.randf_range(0.0, TAU)


func _three(k: String, dice: RandomNumberGenerator) -> Vector3:
	var v: Array = said(k)
	var x := drawn(v[0], dice)
	var y := drawn(v[1], dice)
	return Vector3(x, y, drawn(v[2], dice))


## Where every body stands, pushed apart where told, and what presses each.
func _place(dice: RandomNumberGenerator) -> void:
	var at: Array = said("at")
	for b in _bodies:
		b.at = Vector3(float(at[0]), float(at[1]), float(at[2])) + b.spread + b.stray
	var near := amount("apart")
	for _i in PUSHES if near > 0.0 else 0:
		if not _pushed(near, dice):
			break
	var give := amount("dent")
	for b in _bodies:
		b.pressed.clear()
		b.deep.clear()
		for other in _bodies if give > 0.0 else ([] as Array[Body]):
			var to := other.at - b.at
			var into := b.size + other.size - to.length()
			if other != b and into > 0.0 and to.length() > 1e-4:
				b.pressed.append(to.normalized())
				b.deep.append(clampf(into / b.size, 0.0, 0.7) * give)


## Each two that stand nearer than they may, each pushed half the way off; whether any were.
func _pushed(near: float, dice: RandomNumberGenerator) -> bool:
	var moved := false
	for i in _bodies.size():
		for j in range(i + 1, _bodies.size()):
			var a := _bodies[i]
			var b := _bodies[j]
			var to := b.at - a.at
			var gap := to.length()
			var least := (a.size + b.size) * near
			if gap < 1e-4:
				to = Vector3(dice.randf_range(-1.0, 1.0), dice.randf_range(-1.0, 1.0), 0.0).normalized() * 0.001
				gap = 0.001
			if gap < least:
				var push := to / gap * (least - gap) * 0.5
				a.at -= push
				b.at += push
				moved = true
	return moved


# ---------------------------------------------------------------------------
# A frame
# ---------------------------------------------------------------------------

func step(now: ShowValue.Now, dt: float, life: float) -> void:
	if _gate != null:
		_gate.update(float(_gate_drive.at(now)), dt)
	var level := float(_level.at(now))
	var glow := float(_glow.at(now))
	var burst := float(_burst.at(now))
	var lit := float(_flicker.at(now))
	_shift = float(_hue_shift.at(now))
	for i in _bodies.size():
		var b := _bodies[i]
		var stirred := _gate.level(i) if _gate != null else level
		var answer := stirred * b.react if _gate != null else 1.0
		var turn := b.spin * dt * (_spin_by.x + _spin_by.y * stirred)
		if _own_axes:
			b.basis = (b.basis * Basis.from_euler(turn)).orthonormalized()
		else:
			b.angles += turn
			b.basis = Basis.from_euler(b.angles)
		b.creep += dt * b.creep_rate * (1.0 + 0.6 * stirred)
		b.glow = glow * answer
		b.open = maxf(0.0, maxf(b.open, burst * answer) - dt * _burst_back) if _crumble.z <= 0.0 \
			else minf(_crumble.y, b.open + dt * _crumble.x)
		if _flickers:
			_light_faces(b, lit, life)
		if not b.pressed.is_empty():
			_press(b)
	_over = _crumble.z > 0.0 and life > _crumble.z


func _light_faces(b: Body, lit: float, life: float) -> void:
	var faces := b.mesh.face_glow
	faces.resize(b.phases.size())
	for i in b.phases.size():
		faces[i] = clampf((0.5 + 0.5 * sin(life * b.rates[i] + b.phases[i])) * lit, 0.0, FLICKER_MOST)
	b.mesh.face_glow = faces


## Body [param b]'s corners as they give to what presses it: those that face it now, pushed back along the way to it.
func _press(b: Body) -> void:
	var verts := b.rest.duplicate()
	var back := b.basis.inverse()
	for i in b.pressed.size():
		var to := (back * b.pressed[i]).normalized()
		var deep := b.deep[i]
		for k in verts.size():
			var v := verts[k]
			var far := v.length()
			if far < 1e-5:
				continue
			var facing := v.dot(to) / far
			if facing > FACING:
				verts[k] = v - to * ((facing - FACING) * deep * far)
	b.mesh.verts = verts


func finished() -> bool:
	return _over


func pieces() -> int:
	return _bodies.size()


func depth(i: int, lens: Lens3D) -> float:
	return BEHIND - float(i) if _flat else lens.depth(_bodies[i].at)


func draw(ci: CanvasItem, i: int, lens: Lens3D, u: float) -> void:
	var b := _bodies[i]
	var hue := fposmod(b.hue + _shift, 1.0)
	if not _flat:
		b.mesh.draw_through(ci, lens, u, b.basis, b.at, b.size, hue, b.sat, _edge, _alpha, b.glow, b.open, b.gloss, b.rough)
		return
	var at := Vector2(b.at.x, b.at.y) * u
	if b.coat != null:
		# Faces thrown out would tear the wires apart: a bare body only lights.
		b.mesh.draw_revealed(ci, b.basis, at, b.size * u, hue, b.sat, b.glow, b.wires, b.coat, b.creep, b.creep_turn)
	else:
		b.mesh.draw_shaded(ci, b.basis, at, b.size * u, hue, b.sat, b.open, _edge, _alpha, b.glow, b.gloss, b.rough)
