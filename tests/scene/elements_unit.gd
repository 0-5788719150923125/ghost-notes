extends "res://tests/unit_ok_case.gd"

## The `elements` layer (src/scene/elements.gd) and the field it builds (src/scene/iso_field.gd):
##   a unit of tests/scene/scene_units_check.gd (`-- --only=elements_unit`)
##
## - layouts: a ring has an element to each band, its radii from the middle, and told to run twice goes back through them; a row
##   stands from end to end; a grid fills its box; a scatter keeps inside its own. Control: a row told another end leaves the
##   first one's.
## - level: a gate scales the band, what is added is held to the value's `max`, the harmony lights the elements of its note, a
##   flare comes up faster than it goes down. Control: told nothing to add, the level is the band.
## - dice: what is told after the making draws nothing, what is told at it does.
## - ground: a field grows from its seeds while driven, one that opens grown stands, and only a beat sends out a front. Control:
##   undriven, it only creeps.
## - a field's picture: standing blocks cast shadows and have floors and windows, and take the hue of what stands. Control: the
##   same field in silence is bare blocks of its ground's hue.
## - drawn as it is told: a layout and a shape no shipped scene puts together are told as rows alone and played.

const Elements := preload("res://src/scene/elements.gd")
const DT := 1.0 / 30.0
const HALF := Vector2(0.9, 0.5)

## Things no scene ships: a ring of towers with windows, a scatter of balls, an iso field of blocks on bare ground.
const OTHERS := {
	"towers in a ring": {"layout": "ring", "shape": "bar", "form": "block", "count": 12, "height": 0.2, "size": [0.4, 0.7],
		"panes": [[2, 3], [4, 6]], "grow": [0.3, 0.7], "level": {"signal": "band", "at": "place"}},
	"balls in a box": {"layout": "scatter", "shape": "ball", "count": 7, "size": [0.02, 0.06], "spread": "own", "sway": 0.1,
		"level": {"signal": "band", "at": "place"}},
	"lamps in a grid": {"layout": "grid", "shape": "glow", "cols": 5, "rows": 3, "hotspots": 2, "grow": [0.5, 0.5]},
	"blocks on flat ground": {"layout": "iso", "shape": "block", "grid": 6, "over": 1.2, "spread": "across",
		"level": {"signal": "band", "at": "place"}},
}


func _init() -> void:
	_layouts()
	_level()
	_dice()
	_ground()
	_picture()
	_others()
	print("elements_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _made(told: Dictionary, sv := 5) -> Elements:
	return Elements.new(_rng(sv), told)


## Every band at [param loud], the beat as told.
func _music(loud: float, beat := 0.0) -> AudioFeatures:
	var f := AudioFeatures.new()
	var bands := PackedFloat32Array()
	bands.resize(AudioFeatures.BAND_COUNT)
	bands.fill(loud)
	f.bands = bands
	f.energy = loud
	f.beat = beat
	return f


func _play(l: Elements, secs: float, f: AudioFeatures) -> Elements:
	for i in maxi(1, int(secs / DT)):
		l.update(f, DT, HALF)
	return l


func _layouts() -> void:
	var still := _music(0.0)
	var ring := _play(_made({"layout": "ring", "shape": "bar", "radii": [0.4, 0.2]}), 0.0, still)
	_ok(ring._at.size() == AudioFeatures.BAND_COUNT, "a ring told no count has an element to each band (%d)" % ring._at.size())
	_ok(ring._at[0].is_equal_approx(Vector2(0.4, 0.0)) and ring._at[16].is_equal_approx(Vector2(0.0, 0.2)),
		"...its radii from the middle (%s, %s)" % [ring._at[0], ring._at[16]])
	var twice := _play(_made({"layout": "ring", "shape": "bar", "count": 8, "mirror": 2}), 0.0, still)
	_ok(twice._at.size() == 16 and twice._of[7] == 7 and twice._of[8] == 7 and twice._of[15] == 0,
		"told to run twice, it goes back through them")
	var row := {"layout": "row", "shape": "glow", "count": 4, "across": [-0.4, 0.4], "down": [0.1, 0.3]}
	var ends := _ends(_play(_made(row), 0.0, still))
	_ok(ends[0].is_equal_approx(Vector2(-0.3, 0.125)) and ends[1].is_equal_approx(Vector2(0.3, 0.275)),
		"a row stands from one end of its line to the other (%s to %s)" % ends)
	var other := _ends(_play(_made(row.merged({"across": [-0.8, 0.8]}, true)), 0.0, still))
	_ok(not other[0].is_equal_approx(ends[0]), "control: told another line, it stands elsewhere")
	var grid := _play(_made({"layout": "grid", "shape": "polygon", "cols": 4, "rows": 3}), 0.0, still)
	_ok(grid._at.size() == 12 and grid._across[3] == 1.0 and grid._down[11] == 1.0, "a grid has its columns by its rows")
	var strewn := _play(_made({"layout": "scatter", "shape": "ball", "count": 40, "across": [0.1, 0.2], "down": [-0.3, 0.0]}),
		0.0,
		still)
	var out := 0
	for i in 40:
		out += 0 if Rect2(0.1, -0.3, 0.1001, 0.3001).has_point(_stands(strewn, i)) else 1
	_ok(out == 0, "a scatter keeps inside its box (%d of 40 outside)" % out)


func _stands(l: Elements, i: int) -> Vector2:
	return l._spot(i, l._box, HALF * 2.0, 1.0, 1.0)


func _ends(l: Elements) -> Array[Vector2]:
	return [_stands(l, 0), _stands(l, l._at.size() - 1)]


func _level() -> void:
	var told := {"layout": "row", "shape": "glow", "count": 12, "level": {"signal": "band", "at": "place", "times": 0.5}}
	var plain := _play(_made(told), 0.0, _music(0.6))
	_ok(is_equal_approx(plain._levels[3], 0.3), "control: told nothing more, the level is the band's (%.3f)" % plain._levels[3])
	var gated := told.duplicate(true)
	gated["level"]["gate"] = [0.25, 0.75]
	gated["gate"] = 0.6
	var g := _play(_made(gated), 0.0, _music(0.6))
	var right := 0
	for i in 12:
		right += 1 if is_equal_approx(g._levels[i], 0.3 * (0.25 + 0.75 * g._gate.level(i))) else 0
	_ok(right == 12, "a gate scales it by how open the element is (%d of 12)" % right)
	var more := told.merged({"adds": {"signal": "energy", "times": 2.0}}, true)
	_ok(is_equal_approx(_play(_made(more), 0.0, _music(0.6))._levels[0], 1.0), "what is added is held to 1")
	more = more.duplicate(true)
	more["level"]["max"] = 1.3
	_ok(is_equal_approx(_play(_made(more), 0.0, _music(0.6))._levels[0], 1.3), "...or to the value's own `max`")
	var flared := _play(_made({"shape": "ball", "level": {"signal": "energy"}, "flare": [8.0, 1.5]}), 0.2, _music(1.0))
	var up := flared._levels[0]
	_play(flared, 0.2, _music(0.0))
	_ok(up > 0.5 and flared._levels[0] > up * 0.5, "a flare comes up fast and goes down slowly (%.2f, then %.2f)"
		% [up, flared._levels[0]])


func _dice() -> void:
	var after := {"size": [0.1, 0.4], "hue_stray": 0.2, "spread": "own"}
	var dice := _rng(9)
	var l := Elements.new(dice, {"layout": "row", "shape": "glow", "count": 5})
	l.tell(after)
	_play(l, 0.0, _music(0.2))
	_ok(dice.state == _rng(9).state and l._sizes.is_empty(), "what is told after the making draws nothing")
	Elements.new(dice, after.merged({"layout": "row", "shape": "glow", "count": 5}))
	_ok(dice.state != _rng(9).state, "control: told at it, it does")


const LAND := {"layout": "iso", "shape": "block", "grid": 20, "over": 1.5, "spread": "ground", "hills": [2, 3],
	"zones": [2.0, 3.0], "seeds": [2, 2], "fronts": [2, 2], "gate_drive": {"signal": "energy"},
	"level": {"signal": "band", "at": "place", "times": 0.7, "max": 2.0}, "adds": 0.6, "hue": 0.1, "hue_up": [0.6, 0.24],
	"height": 0.2}


func _sum(of: PackedFloat32Array) -> float:
	var out := 0.0
	for v in of:
		out += v
	return out


func _ground() -> void:
	var l := _made(LAND)
	var first := _sum(l._growth.f)
	_play(l, 4.0, _music(0.8))
	_ok(_sum(l._growth.f) > first * 2.0, "a field grows from its seeds while driven (%.1f to %.1f)" % [first, _sum(l._growth.f)])
	var quiet := _play(_made(LAND), 4.0, _music(0.0))
	_ok(_sum(quiet._growth.f) < _sum(l._growth.f) * 0.25, "control: undriven, it only creeps (%.1f)" % _sum(quiet._growth.f))
	var built := _play(_made(LAND.merged({"grown": true})), 2.0, _music(0.0))
	_ok(_sum(built._growth.f) == 400.0, "one that opens grown stands (%.0f of 400)" % _sum(built._growth.f))
	_ok(_sum(built._fronts.f) == 0.0, "control: with no beat no front goes out")
	_play(built, 0.0, _music(0.5, 1.0))
	_ok(_sum(built._fronts.f) > 0.0, "a beat sends one out")


func _picture() -> void:
	var l := _play(_made(LAND.merged({"grown": true, "fronts": [], "zones": [], "hue_by": []}, true)), 0.0, _music(0.8))
	var loud := _filled(l, _music(0.8), 0.6)
	var bare := _filled(l, _music(0.0), 0.0)
	_ok(bare[0] == 400 * 3, "control: a field with nothing standing is three faces a block (%d quads)" % bare[0])
	_ok(loud[0] > bare[0] + 400, "what stands has shadows, floors and windows (%d quads)" % loud[0])
	_ok(absf(bare[1] - 0.1) < 0.01, "control: bare ground is the ground's own hue (%.2f)" % bare[1])
	_ok(absf(loud[1] - 0.6) < 0.01, "...and what stands takes the other (%.2f)" % loud[1])


## [param l]'s field with [param f] playing and [param added] added to its level: how many quads, and the last top's hue.
func _filled(l: Elements, f: AudioFeatures, added: float) -> Array:
	l._added = added
	var batch := TriBatch.new()
	l._iso_now(f, 900.0, 500.0).fill(batch)
	var quads := 0
	var cols := PackedColorArray()
	for chunk: Dictionary in batch.take_chunks():
		quads += (chunk["idx"] as PackedInt32Array).size() / 6
		cols = chunk["cols"]
	return [quads, cols[cols.size() - 1].h]


func _others() -> void:
	var said := []
	for name: String in OTHERS:
		var l := _play(_made(OTHERS[name]), 1.0, _music(0.5, 1.0))
		if l._levels.is_empty() or l._at.size() != l._levels.size():
			said.append(name)
	_ok(said.is_empty(), "what no scene ships is laid out and hears the music, told as rows alone (%d; not: %s)"
		% [OTHERS.size(), ", ".join(said)])
