extends "res://src/layers/solids.gd".Thing

## solid_panels - flat panels standing in a ring, the kind `panels` of the layer `solids` (src/layers/solids.gd). Each slides
## along its own axis with its band of the spectrum, which runs up round half the ring and back down the other, so the ring
## closes without a seam; a panel keeps its size, and what moves is where it stands.
##
## The whole ring tumbles about one axis, by `turn` and a slow sway. A twist travels round it: where it is, the panels' axis is
## rolled over from upright to outward, and past it, so there the band moves in and out of the ring and not up and down.
##
## Test: tests/layers/solids_unit.gd

const ROWS := {
	"count": {"label": "Panels", "type": "count", "min": 2, "max": 400, "default": 36,
		"blurb": "How many panels stand in the ring."},
	"radius": {"label": "Radius", "type": "number", "min": 0.05, "max": 20.0, "default": 2.0,
		"blurb": "How far from the middle they stand."},
	"wide": {"label": "Width", "type": "number", "min": 0.005, "max": 5.0, "default": 0.13, "blurb": "Half a panel's width."},
	"tall": {"label": "Height", "type": "number", "min": 0.005, "max": 5.0, "default": 0.4, "blurb": "Half a panel's height."},
	"stagger": {"label": "Stagger", "type": "number", "min": -1.0, "max": 1.0, "default": 0.0,
		"blurb": "How far every other panel steps out of the ring and the rest into it, a share of its radius."},
	"lift": {"label": "Lift", "type": "number", "min": -5.0, "max": 5.0, "default": 0.0,
		"blurb": "How far every other panel stands up and the rest down, in halves of its height."},
	"slide": {"label": "Slide", "type": "number", "min": 0.0, "max": 10.0, "default": 0.8,
		"blurb": "How far along its axis a panel goes as its level rises by 1."},
	"level": {"label": "Level", "type": "data", "moves": true, "default": 0.0,
		"blurb": "Where along its slide a panel is, 0 its place in the ring: a value that moves, its source the band at the panel's place where it says so (`at` the `place`)."},
	"adds": {"label": "Added level", "type": "data", "moves": true, "default": 0.0,
		"blurb": "What every panel's level gains, whatever its band: a value that moves."},
	"axis": {"label": "Tumble axis", "type": "vec3", "default": [0.0, 1.0, 0.0],
		"blurb": "The axis the whole ring turns about; upright, it only spins."},
	"turn": {"label": "Turn", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How far it has turned about that axis, in radians: a value that moves (a sum)."},
	"sway": {"label": "Sway", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "How far it swings about that axis besides, either way, and how fast, in radians and radians a second."},
	"twist": {"label": "Twist", "type": "vec2", "default": [0.0, 1.0],
		"blurb": "How far a panel's axis is rolled over where the twist is, in radians (a quarter turn points it straight out of the ring), and how far round the ring on either side it dies away."},
	"twist_way": {"label": "Twist's way", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "Where round the ring the twist begins, in radians, and how fast it travels."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
		"blurb": "The hue where the bass stands, 0 to 1 around the wheel."},
	"hue_by": {"label": "Hue by", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "How far the hue walks from the bass round to the treble, and how far with `glow`."},
	"sat": {"label": "Saturation", "type": "fraction", "default": 0.6, "blurb": "How colored the panels are."},
	"val": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 1.0,
		"blurb": "The mood's brightness, which every panel scales."},
	"dark": {"label": "Brightness at rest", "type": "fraction", "default": 0.3,
		"blurb": "How bright a panel is in silence, a share of that."},
	"light_by": {"label": "Light by", "type": "vec2", "default": [0.7, 0.45],
		"blurb": "How much its band adds to that, and how much `glow` adds."},
	"glow": {"label": "Glow", "type": "data", "moves": true, "default": 0.0,
		"blurb": "What lights every panel at once: a value that moves."},
	"alpha": {"label": "Opacity", "type": "fraction", "default": 0.9, "blurb": "How opaque a panel is."},
	"rim": {"label": "Rim", "type": "fraction", "default": 0.22,
		"blurb": "How bright a white line round each panel is; 0 for none."},
}

var _panels: Array[Plane3D] = []
var _place := PackedFloat64Array()        # each panel's: where along the spectrum it listens, where round the ring it stands
var _round := PackedFloat64Array()
var _home := PackedVector3Array()         # ...its place in the ring as it lies flat, the way out of it, half its width
var _out := PackedVector3Array()
var _side := PackedVector3Array()
var _tall := 0.4
var _slide := 0.8
var _level := ShowValue.constant(0.0)
var _level_place := false
var _adds := ShowValue.constant(0.0)
var _axis := Vector3.UP
var _turn := ShowValue.constant(0.0)
var _sway := Vector2.ZERO
var _twist := Vector2(0.0, 1.0)
var _twist_at := 0.0
var _twist_speed := 0.0
var _hue := 0.6
var _hue_by := Vector2.ZERO
var _sat := 0.6
var _val := 1.0
var _dark := 0.3
var _light_by := Vector2(0.7, 0.45)
var _glow := ShowValue.constant(0.0)
var _alpha := 0.9


func rows() -> Dictionary:
	return ROWS


func tell(_more: Dictionary, _dice: RandomNumberGenerator, _first: bool) -> void:
	_tall = amount("tall")
	_slide = amount("slide")
	_level = moving("level")
	var level: Variant = said("level")
	_level_place = level is Dictionary and String((level as Dictionary).get("at", "")) == "place"
	_adds = moving("adds")
	var axis: Array = said("axis")
	_axis = Vector3(float(axis[0]), float(axis[1]), float(axis[2])).normalized()
	if _axis == Vector3.ZERO:
		_axis = Vector3.UP
	_turn = moving("turn")
	_sway = pair("sway")
	_twist = pair("twist")
	_twist_at = pair("twist_way").x
	_twist_speed = pair("twist_way").y
	_hue = amount("hue")
	_hue_by = pair("hue_by")
	_sat = clampf(amount("sat"), 0.0, 1.0)
	_val = amount("val")
	_dark = amount("dark")
	_light_by = pair("light_by")
	_glow = moving("glow")
	_alpha = amount("alpha")
	_stand()


func _stand() -> void:
	var n := maxi(2, int(amount("count")))
	var rim := Color(1.0, 1.0, 1.0, amount("rim"))
	_panels.clear()
	_place.resize(n)
	_round.resize(n)
	_home.resize(n)
	_out.resize(n)
	_side.resize(n)
	for i in n:
		var a := TAU * float(i) / float(n)
		var odd := 1.0 if i % 2 == 0 else -1.0
		_place[i] = 1.0 - absf(2.0 * float(i) / float(n) - 1.0)
		_round[i] = a
		_out[i] = Vector3(cos(a), 0.0, sin(a))
		_home[i] = _out[i] * amount("radius") * (1.0 + amount("stagger") * odd) + Vector3.UP * amount("lift") * odd * _tall
		_side[i] = Vector3(-sin(a), 0.0, cos(a)) * amount("wide")
		var panel := Plane3D.new()
		panel.edge = rim
		_panels.append(panel)


func step(now: ShowValue.Now, dt: float, life: float) -> void:
	var f := now.features
	var ring := Basis(_axis, float(_turn.at(now)) + _sway.x * sin(life * _sway.y))
	_twist_at = wrapf(_twist_at + dt * _twist_speed, -PI, PI)
	var added := float(_adds.at(now))
	var glow := float(_glow.at(now))
	var all := 0.0 if _level_place else float(_level.at(now))
	for i in _panels.size():
		var band := f.sample(_place[i])
		var level := (float(_level.map(band)) if _level_place else all) + added
		var rolled := _twist.x * (1.0 - smoothstep(0.0, _twist.y, absf(wrapf(_round[i] - _twist_at, -PI, PI))))
		var up := Vector3.UP * cos(rolled) + _out[i] * sin(rolled)
		var panel := _panels[i]
		panel.center = ring * (_home[i] + up * (_slide * level))
		panel.u_axis = ring * _side[i]
		panel.v_axis = ring * (up * _tall)
		panel.color = Color.from_hsv(fposmod(_hue + _hue_by.x * _place[i] + _hue_by.y * glow, 1.0), _sat,
			clampf(clampf(_dark + _light_by.x * band + _light_by.y * glow, 0.0, 1.0) * _val, 0.0, 1.0), _alpha)


func pieces() -> int:
	return _panels.size()


func depth(i: int, lens: Lens3D) -> float:
	return lens.depth(_panels[i].center)


func draw(ci: CanvasItem, i: int, lens: Lens3D, u: float) -> void:
	_panels[i].draw_through(ci, lens, u)
