extends "res://tests/unit_ok_case.gd"

## The `escape_field` layer (src/scene/escape_field.gd): a unit of tests/scene/scene_units_check.gd (`--
## --only=escape_field_unit`)
##
## - a push only ever closes and a pull only ever draws away, each comes to rest at the end of its range, and takes about its
##   journey. Control: told no journey, the view holds.
## - loud music quickens it.
## - the plain squared set goes deeper than any other.
## - the ramp closes on itself.
## - telling it after its making draws nothing and leaves the point where it is.
## - a thing of another kind, told as rows alone and played as a scene: a still woodcut, one ink on paper.

const DT := 1.0 / 30.0
const EscapeField := preload("res://src/scene/escape_field.gd")

const WOODCUT := {"family": "tricorn", "power": 4, "journey": 0.0, "widest": 1.6, "color": "stripe", "stripes": 3, "cycle": 0.01,
	"flow": 0.0, "hue": 0.08, "walk": 0.0, "stops": 2, "vals": [0.12, 0.93], "sats": [0.12, 0.3], "inner_val": 0.1,
		"vignette": 0.0}


func _init() -> void:
	_one_way()
	_deeper()
	_ramp()
	_told_after()
	_woodcut()
	print("escape_field_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _made(told: Dictionary) -> EscapeField:
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	return Layer.make("escape_field", dice, told) as EscapeField


func _music(loud: float) -> AudioFeatures:
	var f := AudioFeatures.new()
	f.energy = loud
	return f


## How far the view moved over [param seconds], and whether it ever went the other way.
func _run(l: EscapeField, seconds: float, loud := 0.5) -> Array:
	var from := l._depth
	var turned := false
	var was := from
	for i in int(seconds / DT):
		l.update(_music(loud), DT, Vector2(0.9, 0.5))
		turned = turned or (l._depth - was) * l._way < 0.0
		was = l._depth
	return [l._depth - from, turned]


func _one_way() -> void:
	var push := _made({"family": "tricorn", "journey": 20.0})
	var went := _run(push, 10.0)
	_ok(float(went[0]) < -2.0 and not bool(went[1]), "a push closes, and never turns round (%.2f)" % went[0])
	went = _run(push, 60.0)
	_ok(absf(push._depth - push._deep) < 0.1 and not bool(went[1]), "...and comes to rest at the end of its range (%.3f from it)"
		% (push._depth - push._deep))
	var pull := _made({"family": "tricorn", "journey": 20.0, "direction": "pull", "start": 1.0})
	_ok(absf(pull._depth - pull._deep - 1.0) < 1e-6, "a pull sets out from deep in")
	went = _run(pull, 10.0)
	_ok(float(went[0]) > 2.0 and not bool(went[1]), "...and only draws away (%.2f)" % went[0])
	_ok(float(_run(_made({"family": "tricorn", "journey": 0.0}), 10.0)[0]) == 0.0, "control: told no journey, it holds")
	var quiet: float = _run(_made({"family": "tricorn", "journey": 60.0}), 5.0, 0.0)[0]
	var loud: float = _run(_made({"family": "tricorn", "journey": 60.0}), 5.0, 1.0)[0]
	_ok(loud < quiet * 1.5, "loud music quickens it (%.2f, %.2f)" % [quiet, loud])


func _deeper() -> void:
	_ok(_made({})._deep < _made({"power": 3})._deep - 5.0, "the plain squared set goes deeper than another")


func _ramp() -> void:
	var ramp := EscapeField.ramp_of(PackedColorArray([Color.RED, Color.BLUE, Color.GREEN]))
	var ends := ramp.get_pixel(0, 0)
	var last := ramp.get_pixel(ramp.get_width() - 1, 0)
	_ok(absf(ends.r - last.r) + absf(ends.g - last.g) + absf(ends.b - last.b) < 0.02 and ramp.has_mipmaps(),
		"the ramp closes on itself and carries its smaller sizes")
	_ok(ramp.get_pixel(85, 0).b > 0.9, "control: it is not one color")


func _told_after() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var l := Layer.make("escape_field", dice, {"family": "buffalo"}) as EscapeField
	var state := dice.state
	var at := l._at.duplicate()
	l.tell({"color": "distance", "spin": 0.4, "journey": 30.0})
	_ok(dice.state == state and l._at == at and l._spin == 0.4 and int(l._mat.get_shader_parameter("u_color")) == 5,
		"what is told after its making is heard, and draws nothing")


func _woodcut() -> void:
	var scene := GhostScene.new()
	scene.scene_name = "other"
	scene.declaration = {"label": "A woodcut", "framing": "field", "view": false,
		"steps": [{"layer": "escape_field", "set": WOODCUT}]}
	scene.init_with_seed(3)
	var l := scene.layers[0] as EscapeField
	var from := [l._depth, l._turn, l._phase]
	for i in 30:
		scene.update(_music(0.8), DT)
	_ok(from == [l._depth, l._turn, l._phase] and (scene.get("_play") as ScenePlay).error.is_empty(),
		"a woodcut, told as rows alone, stands still through loud music")
	scene.free()
