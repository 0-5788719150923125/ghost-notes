extends "res://src/layers/solids.gd".Thing

## solid_shards - a flat sheet broken up, the kind `shards` of the layer `solids` (src/layers/solids.gd). A polygon or a rectangle
## is split into convex pieces about the place it was struck ([method Geo.fracture]); a beat bursts them off the sheet, each
## tumbling in space, and they gather again, home and flat, or, where it `ends`, drift until they rest and the sequence is over.
##
## It goes on cracking. The music strains the sheet, slowly in quiet and fast where it is busy, and past a strain drawn anew each
## time the sheet gives: a crack starts in a large piece that is sounding and runs from piece to piece along a line that kinks,
## splitting each it crosses and leaving a gap that never closes, until there are `grows` times the pieces there were.
##
## Each piece listens at its own band, the bass at the middle and the treble at the rim, and is the brighter and the more solid
## for it, and the brighter the more squarely it faces the lens.
##
## Test: tests/layers/solids_unit.gd

const ROWS := {
	"size": {"label": "Size", "type": "number", "min": 0.05, "max": 20.0, "default": 1.25,
		"blurb": "Half the sheet's size: the far corners of a polygon stand this far out."},
	"sides": {"label": "Sides", "type": "count", "max": 64, "default": 0,
		"blurb": "How many sides the sheet has; a dozen and more read as a disc, and 0 is a rectangle."},
	"turned": {"label": "Turned", "type": "fraction", "default": 0.0, "blurb": "How a polygon is turned, in whole turns."},
	"half": {"label": "Halves", "type": "vec2", "default": [1.0, 1.0],
		"blurb": "Half a rectangle's width and height, shares of the size."},
	"impact": {"label": "Struck", "type": "fraction", "default": 0.4,
		"blurb": "How far from the middle it may have been struck, a share of the size: cracks run through there."},
	"cuts": {"label": "Pieces", "type": "vec2", "default": [18, 34],
		"blurb": "How many pieces it is in as it opens, fewest and most."},
	"wander": {"label": "Wander", "type": "fraction", "default": 0.12,
		"blurb": "How far a crack strays from where it was struck, a share of the size."},
	"grows": {"label": "Grows", "type": "number", "min": 1.0, "max": 20.0, "default": 3.0,
		"blurb": "How many times as many pieces it may crack into."},
	"strain": {"label": "Strain", "type": "vec2", "default": [2.6, 5.5],
		"blurb": "How much strain it takes before it cracks again, least and most, drawn anew each time."},
	"seed": {"label": "Seed", "type": "number", "min": -1.0, "max": 4294967295.0, "default": -1.0,
		"blurb": "What its bursts and later cracks are drawn from; below 0, a seed of its own."},
	"ends": {"label": "Ends", "type": "toggle", "default": false,
		"blurb": "Whether it bursts once and the scene is over when the pieces rest, or bursts on every beat and gathers again."},
	"burst": {"label": "Burst", "type": "number", "min": 0.0, "max": 10.0, "default": 0.5,
		"blurb": "How hard a beat throws the pieces."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.55,
		"blurb": "The hue at the middle of the sheet, 0 to 1 around the wheel."},
	"hue_by": {"label": "Hue by", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "How far a piece's hue walks from the middle out to the size, and how far from the lowest band to the highest."},
	"hue_stray": {"label": "Hue stray", "type": "fraction", "default": 0.0,
		"blurb": "How far a piece broken from another strays from its hue."},
	"sat": {"label": "Saturation", "type": "fraction", "default": 0.4, "blurb": "How colored a piece is."},
	"val": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 1.0,
		"blurb": "The mood's brightness, which every piece scales."},
	"light_by": {"label": "Light by", "type": "vec3", "default": [0.30, 0.45, 0.28],
		"blurb": "How bright a piece is, a share of that: at rest, what its band adds, and what facing the lens adds."},
	"alpha_by": {"label": "Opacity by", "type": "vec3", "default": [0.24, 0.5, 0.16],
		"blurb": "How opaque a piece is, the same three: a clear sheet's quiet pieces show what is behind them."},
	"rim_sat": {"label": "Rim saturation", "type": "fraction", "default": 0.1,
		"blurb": "How colored the bright line round each piece is."},
	"rim_by": {"label": "Rim by", "type": "vec3", "default": [0.18, 0.4, 0.4],
		"blurb": "How bright that line is: at rest, what its band adds, and what being far from home adds."},
}

const MOST := 110              # the most pieces there are, whatever they grow to
const SLIVER := 0.008          # the least area a piece is split down to, and the least a crack begins in
const SEEDABLE := 0.025
const FLASH := 0.6             # how long a fresh crack shines
const RESTS := 0.04            # how slow a piece is at rest
const STRUCK_BY := 1.2         # with no beat by now, a sheet that ends bursts by itself


## One piece: its outline about its own middle, where it rests in the sheet, and where it is.
class Shard:
	extends RefCounted
	var poly := PackedVector2Array()
	var home := Vector3.ZERO
	var at := Vector3.ZERO
	var basis := Basis.IDENTITY
	var speed := Vector3.ZERO
	var spin := Vector3.ZERO
	var way := Vector3.ZERO             # its own stray from where it is thrown
	var hue := 0.0
	var band := 0.0
	var answers := 1.0                  # how strongly it answers its band
	var level := 0.0


## A fresh crack's shine.
class Flash:
	extends RefCounted
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var left := 1.0


var _shards: Array[Shard] = []
var _flashes: Array[Flash] = []
var _rng := RandomNumberGenerator.new()
var _burst := 0.5
var _struck := false
var _moved := false
var _beat := 0.0
var _strain := 0.0
var _gives := 4.0
var _most := 60
var _hue_stray := 0.0
var _sat := 0.4
var _val := 1.0
var _rim_sat := 0.1
var _light_by := Vector3.ZERO
var _alpha_by := Vector3.ZERO
var _rim_by := Vector3.ZERO


func rows() -> Dictionary:
	return ROWS


func tell(_more: Dictionary, dice: RandomNumberGenerator, first: bool) -> void:
	ends = bool(said("ends"))
	_burst = amount("burst")
	_hue_stray = amount("hue_stray")
	_sat = clampf(amount("sat"), 0.0, 1.0)
	_val = amount("val")
	_rim_sat = clampf(amount("rim_sat"), 0.0, 1.0)
	_light_by = _three("light_by")
	_alpha_by = _three("alpha_by")
	_rim_by = _three("rim_by")
	if not first:
		return
	_rng.seed = int(amount("seed")) if amount("seed") >= 0.0 else dice.randi()
	_split_sheet(dice)
	_gives = drawn(said("strain"), dice)
	_most = mini(MOST, int(_shards.size() * amount("grows")))


func _three(k: String) -> Vector3:
	var v: Array = said(k)
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


func _split_sheet(dice: RandomNumberGenerator) -> void:
	var size := amount("size")
	var sheet := _sheet(size)
	var x := dice.randf_range(-1.0, 1.0)
	var struck := Vector2(x, dice.randf_range(-1.0, 1.0)) * size * amount("impact")
	var cuts := pair("cuts")
	var hue_by := pair("hue_by")
	for poly: PackedVector2Array in Geo.fracture(sheet, dice.randi_range(int(cuts.x), int(cuts.y)), struck,
			size * amount("wander"), dice):
		var middle := Geo.centroid(poly)
		var s := Shard.new()
		for v in poly:
			s.poly.append(v - middle)
		s.home = Vector3(middle.x, middle.y, 0.0)
		s.at = s.home
		s.band = clampf(middle.length() / (size * 1.05) + dice.randf_range(-0.1, 0.1), 0.0, 1.0)
		s.hue = fposmod(amount("hue") + hue_by.x * middle.length() / size + hue_by.y * s.band, 1.0)
		s.way = _any_way(dice)
		s.answers = dice.randf_range(0.6, 1.0)
		_shards.append(s)


func _sheet(size: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := int(amount("sides"))
	if n < 3:
		var h := pair("half") * size
		return PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])
	for i in n:
		var a := TAU * float(i) / float(n) + amount("turned") * TAU
		out.append(Vector2(cos(a), sin(a)) * size)
	return out


static func _any_way(dice: RandomNumberGenerator) -> Vector3:
	var x := dice.randf_range(-1.0, 1.0)
	var y := dice.randf_range(-1.0, 1.0)
	return Vector3(x, y, dice.randf_range(-1.0, 1.0))


# ---------------------------------------------------------------------------
# A frame
# ---------------------------------------------------------------------------

func step(now: ShowValue.Now, dt: float, life: float) -> void:
	var f := now.features
	var beat := f.beat > 0.55 and _beat <= 0.55
	_beat = f.beat
	if (beat or life > STRUCK_BY) and not _struck if ends else beat:
		_throw()
		_struck = true
	# Strain builds along a curve, so a quiet stretch hardly cracks it and silence still creeps.
	_strain += dt * (0.05 + pow(clampf(0.45 * f.energy + 3.0 * f.flux + 0.4 * f.beat, 0.0, 1.4), 1.7))
	if _strain >= _gives and _shards.size() < _most:
		_strain = 0.0
		_gives = drawn(said("strain"), _rng)
		_crack()
	for flash in _flashes:
		flash.left -= dt / FLASH
	_flashes = _flashes.filter(func(x: Flash) -> bool: return x.left > 0.0)
	for s in _shards:
		_move(s, f, dt)
	if not _settled():
		_moved = true


func _move(s: Shard, f: AudioFeatures, dt: float) -> void:
	var heard := f.sample(s.band) * s.answers
	s.level = lerpf(s.level, heard, 1.0 - exp(-(9.0 if heard > s.level else 3.5) * dt))
	s.at += s.speed * dt
	# Squared up each frame: turns added up drift, and a slerp takes only a rotation.
	s.basis = (s.basis * Basis.from_euler(s.spin * dt)).orthonormalized()
	s.speed *= maxf(0.0, 1.0 - 1.1 * dt)
	s.spin *= maxf(0.0, 1.0 - 0.4 * dt)
	# One that ends is gathered only gently, so its pieces come to rest in the frame and not off it.
	s.speed += (s.home - s.at) * (0.8 if ends else 2.6) * dt
	if not ends and s.at.distance_to(s.home) < 0.02:
		s.basis = s.basis.slerp(Basis.IDENTITY, 1.0 - exp(-3.0 * dt))


func _settled() -> bool:
	for s in _shards:
		if s.speed.length() > RESTS:
			return false
	return true


func finished() -> bool:
	return ends and _moved and _settled()


## Every piece off the sheet: outward in it, a little toward the lens (much would fling it past), each its own way, spinning.
func _throw() -> void:
	for s in _shards:
		var out := s.home.normalized() if s.home.length() > 0.01 else Vector3.BACK
		s.speed += (out + s.way * 0.6 + Vector3(0.0, 0.0, _rng.randf_range(0.1, 0.45))) * _burst
		s.spin += s.way * _rng.randf_range(2.5, 6.0)


## A crack from a strained piece on through those beyond it: mostly short, now and then across the whole sheet.
func _crack() -> void:
	var first := _most_strained()
	if first < 0:
		return
	var head := Vector2(_shards[first].home.x, _shards[first].home.y)
	var dir := Vector2.from_angle(_rng.randf() * TAU)
	for _i in 2 + int(pow(_rng.randf(), 1.4) * 4.0):
		if _shards.size() >= _most:
			break
		var i := _piece_at(head)
		if i < 0:
			break
		_split(i, head, dir)
		head += dir * _rng.randf_range(0.10, 0.26)
		var turn := _rng.randf_range(-0.35, 0.35)
		if _rng.randf() < 0.30:
			turn += _rng.randf_range(-1.0, 1.0)
		dir = dir.rotated(turn)


## A large piece, the likelier the more it is sounding; -1 for none large enough.
func _most_strained() -> int:
	var best := -1
	var most := 0.0
	for i in _shards.size():
		var area := Geo.area(_shards[i].poly)
		if area < SEEDABLE:
			continue
		var strained := area * (0.4 + _shards[i].level) * _rng.randf()
		if strained > most:
			most = strained
			best = i
	return best


## The piece whose place in the sheet holds [param p]; -1 for a gap, or off it.
func _piece_at(p: Vector2) -> int:
	for i in _shards.size():
		if Geo.has_point(_shards[i].poly, p - Vector2(_shards[i].home.x, _shards[i].home.y)):
			return i
	return -1


## Piece [param i] split along [param dir] through [param p] of the sheet; not where either part would be a sliver.
func _split(i: int, p: Vector2, dir: Vector2) -> void:
	var s := _shards[i]
	var at := p - Vector2(s.home.x, s.home.y)
	var across := Vector2(-dir.y, dir.x).normalized()
	var parts := Geo.split(s.poly, at, across)
	var a: PackedVector2Array = parts[0]
	var b: PackedVector2Array = parts[1]
	if a.size() < 3 or b.size() < 3 or Geo.area(a) < SLIVER or Geo.area(b) < SLIVER:
		return
	_shards.remove_at(i)
	var off := Vector3(across.x, across.y, 0.0)
	var kick := s.basis * off * _rng.randf_range(0.015, 0.05)
	var gap := off * _rng.randf_range(0.008, 0.020)
	_shards.append(_part(s, a, kick, gap))
	_shards.append(_part(s, b, -kick, -gap))
	var flash := Flash.new()
	var along := s.basis * Vector3(dir.x, dir.y, 0.0) * sqrt(maxf(Geo.area(s.poly), 0.001)) * 0.7
	var middle := s.basis * Vector3(at.x, at.y, 0.0) + s.at
	flash.a = middle + along
	flash.b = middle - along
	_flashes.append(flash)


## Part [param poly] of piece [param s], where it was on it and moving as it was but for [param kick], at home [param gap] off.
func _part(s: Shard, poly: PackedVector2Array, kick: Vector3, gap: Vector3) -> Shard:
	var middle := Geo.centroid(poly)
	var out := Shard.new()
	for v in poly:
		out.poly.append(v - middle)
	var from := Vector3(middle.x, middle.y, 0.0)
	out.basis = s.basis
	out.at = s.basis * from + s.at
	out.home = s.home + from + gap
	out.speed = s.speed + kick
	out.spin = s.spin
	out.hue = fposmod(s.hue + _rng.randf_range(-1.0, 1.0) * _hue_stray, 1.0)
	out.way = _any_way(_rng)
	out.band = clampf(s.band + _rng.randf_range(-0.05, 0.05), 0.0, 1.0)
	out.answers = s.answers
	out.level = s.level
	return out


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func pieces() -> int:
	return _shards.size()


func depth(i: int, lens: Lens3D) -> float:
	return lens.depth(_shards[i].at)


func draw(ci: CanvasItem, i: int, lens: Lens3D, u: float) -> void:
	var s := _shards[i]
	var pts := PackedVector2Array()
	for v in s.poly:
		var p := lens.project(s.basis * Vector3(v.x, v.y, 0.0) + s.at)
		if p.z <= lens.near:
			return
		pts.append(Vector2(p.x, p.y) * u)
	if pts.size() < 3 or Geo.area(pts) < 1.0:          # on its edge: no canvas can fill it
		return
	var level := clampf(s.level, 0.0, 1.0)
	var faces := absf(s.basis.z.dot((s.at - lens.eye).normalized()))
	var far := clampf(s.at.distance_to(s.home) * 1.4, 0.0, 1.0)
	GhostScene.fill_aa_on(ci, pts, Color.from_hsv(s.hue, _sat,
		clampf(clampf(_light_by.x + _light_by.y * level + _light_by.z * faces, 0.1, 1.0) * _val, 0.0, 1.0),
		clampf(_alpha_by.x + _alpha_by.y * level + _alpha_by.z * faces, 0.2, 0.92)))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color.from_hsv(s.hue, _rim_sat, 1.0, clampf(_rim_by.x + _rim_by.y * level + _rim_by.z * far, 0.0, 1.0)),
		1.0, true)


## Each fresh crack's shine, fading.
func over(ci: CanvasItem, lens: Lens3D, u: float) -> void:
	for flash in _flashes:
		var a := lens.project(flash.a)
		var b := lens.project(flash.b)
		if a.z > lens.near and b.z > lens.near:
			ci.draw_line(Vector2(a.x, a.y) * u, Vector2(b.x, b.y) * u, Color(1.0, 1.0, 1.0, 0.85 * flash.left),
				maxf(1.0, 2.0 * flash.left), true)
