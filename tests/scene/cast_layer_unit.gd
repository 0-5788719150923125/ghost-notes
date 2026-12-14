extends "res://tests/unit_case.gd"

## cast_layer_unit - a stage as a layer ([CastLayer]), on small boards made here. No renderer, no tree, no Director.
##
##   a unit of tests/scene/scene_units_check.gd (`-- --only=cast_layer_unit`)
##
## - A board's `{"use": name}` is the value it is given, in an actor, a place and a verb alike, a place turned about the middle
##   as it is told. Control: a name it is not given is found.
## - It stands among other layers of a declared scene, its camera its own. Control: without it the scene has no cast.
## - Told `once` it is a oneshot, finished when its track is. Control: halfway it is not, and untold it is a loop.
## - A stage hands on what its board says and the next takes it: the live body itself, a place on the screen through another
##   camera, a number by its mapping, a color off the body handed. Control: a key not handed leaves what stood there.
## - A body of data/bodies/ is an actor by its file alone (tests/fixtures/bodies/: a beacon, a cube): it is cast, looks, strains
##   and divides by the verbs an eye and a prism do. Control: a kind with no file is no actor.
## - Its arrival plays only where it grew out of something, from its start, beside its track. Control: not on a plain start.

const DT := 1.0 / 30.0

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fails += 1


func _initialize() -> void:
	_given()
	_among()
	_once()
	_handed()
	_arrives()
	_bodies()
	print("cast_layer_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _layer(board: Dictionary, given: Array = [], more := {}) -> CastLayer:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cfg := {"board": board, "given": given}
	cfg.merge(more)
	return Layer.make("cast", rng, cfg) as CastLayer


func _play(l: CastLayer, seconds: float) -> void:
	for i in roundi(seconds / DT):
		l.update(AudioFeatures.new(), DT, Vector2(0.9, 0.5))


## Four prisms that gather into a ring.
static func _ring() -> Dictionary:
	var cast: Array = []
	for i in 4:
		cast.append({"id": "p%d" % i, "kind": "prism", "at": [0.3 * i - 0.45, 0, 0], "scale": {"use": "size"}})
	return {"camera": {"eye": [0, 0, 5], "fov": 40}, "cast": cast, "track": {"nominal": 2, "spans": [
		{"from": 0, "to": 1.5, "action": "form", "args": {"shape": "ring", "size": {"use": "across"}, "fit": false}}]}}


func _given() -> void:
	var l := _layer({"cast": [{"id": "a", "kind": "prism", "at": {"use": "spot"}, "scale": {"use": "size"}}],
		"track": {"nominal": 1, "spans": [{"at": 0, "action": "set", "args": {"param": "hue", "value": {"use": "hue"}}}]}},
		[["spot", [0.5, 0, 0], PI / 2.0], ["size", 0.2], ["hue", 0.33]])
	_play(l, 0.2)
	var a := l.acts.actor("a")
	_ok(is_equal_approx(a.scale, 0.2) and is_equal_approx(a.hue, 0.33), "a value given reaches an actor and a verb")
	_ok(a.pos.distance_to(Vector3(0, -0.5, 0)) < 1e-5, "a place turned a quarter clockwise from the right is below (%s)" % a.pos)
	_ok(CastLayer._unfilled({"cast": [{"hue": {"use": "nope"}}]}) == PackedStringArray(["nope"]),
		"control: a name not given is found")


func _among() -> void:
	var steps := [{"layer": "bed", "set": {"pools": 1}}, {"layer": "cast", "set": {"board": {"pick": "boards"},
		"given": [["size", 0.2], ["across", 1.4]]}}, {"layer": "dust", "set": {"count": 6}}]
	for with: bool in [true, false]:
		var s := GhostScene.new()
		s.scene_name = "cast_layer"
		s.declaration = {"label": "Among", "blurb": "A unit's scene.", "framing": "plane", "view": false,
			"tables": {"boards": {"blurb": "A ring of four.", "rows": [_ring()]}}, "steps": steps if with
				else [steps[0], steps[2]]}
		s.init_with_seed(5, "drift")
		for i in 8:
			s.update(AudioFeatures.new(), DT)
		var found := 0
		for l: Layer.Base in s.layers:
			if l is CastLayer:
				found = (l as CastLayer).acts.cast.size()
				_ok((l as CastLayer).acts.lens.eye == Vector3(0, 0, 5) and (l as CastLayer).acts.scene == s,
					"its camera is its own, its cast drawn on the scene")
		_ok((s.get("_play") as ScenePlay).error.is_empty() and found == (4 if with else 0),
			"among a bed and dust it brings its cast on" if with else "control: without it there is none")
		s.free()


func _once() -> void:
	var given := [["size", 0.2], ["across", 1.4]]
	var l := _layer(_ring(), given, {"once": true})
	_play(l, 0.7)
	_ok(l.lifecycle == "oneshot" and not l.finished(), "told once it is a oneshot, not finished halfway")
	_play(l, 1.2)
	var far := 0.0
	for a: Cast.Actor in l.acts.actors():
		far = maxf(far, absf(a.pos.length() - (l.acts.actors()[0] as Cast.Actor).pos.length()))
	_ok(l.finished() and far < 0.2, "...and finished when its track is, its four in a ring")
	_ok(_layer(_ring(), given).lifecycle == "loop", "control: untold it is a loop")


func _handed() -> void:
	var one := _layer({"cast": [{"id": "a", "kind": "prism", "at": [0.6, 0.2, 0], "scale": 0.3, "hue": 0.1}],
		"hands": [{"key": "it", "from": "a", "as": "body"}, {"key": "where", "from": "a", "as": "spot"},
			{"key": "size", "from": "a", "as": "scale"}]}, [], {"morph_out": "star"})
	var two := _layer({"camera": {"eye": [0, 0, 7], "fov": 50}, "cast": [{"id": "b", "kind": "prism", "hue": 0.8},
		{"id": "c", "kind": "prism", "hue": 0.8, "scale": 0.25}],
		"takes": [{"key": "it", "to": "b", "as": "body"}, {"key": "it", "to": "c", "as": "hue", "plus": 0.5},
			{"key": "where", "to": "b", "as": "spot"}, {"key": "size", "to": "b", "as": "scale", "times": 2},
			{"key": "other", "to": "c", "as": "scale"}]}, [], {"morph_in": "star"})
	_play(one, 0.3)
	_play(two, 0.3)
	_ok(one.morph_out == "star" and two.morph_in == "star", "the two name one shape")
	var handed := one.morph_payload()
	two.begin_morph(handed)
	var a := one.acts.actor("a")
	var b := two.acts.actor("b")
	var c := two.acts.actor("c")
	_ok(b.body == a.body and is_equal_approx(b.hue, 0.1), "the body handed lives on, in its color")
	var seen: Variant = b.hand("spot", two.acts.lens)
	_ok((seen as Vector2).distance_to(handed["where"]) < 1e-4 and b.pos.distance_to(a.pos) > 0.05,
		"...at the same place on the screen, through another camera (%s)" % seen)
	_ok(is_equal_approx(b.scale, 0.6) and is_equal_approx(c.hue, 0.6), "a number by its mapping, a color off the body handed")
	_ok(is_equal_approx(c.scale, 0.25) and c.body != a.body, "control: what is not handed is left as it stood")


func _arrives() -> void:
	var board := {"cast": [{"id": "a", "kind": "eye", "at": [0.5, 0, 0]}],
		"track": {"nominal": 2, "spans": [{"from": 1.0, "to": 1.2, "action": "ramp", "args": {"param": "scale", "to": 0.5}}]},
		"arrival": {"nominal": 2, "spans": [{"from": 0, "to": 1, "action": "move", "args": {"to": [-0.5, 0, 0]}}]},
		"takes": [{"key": "way", "to": "a", "as": "gaze"}]}
	var plain := _layer(board)
	_play(plain, 1.5)
	_ok(is_equal_approx(plain.acts.actor("a").pos.x, 0.5) and is_equal_approx(plain.acts.actor("a").scale, 0.5),
		"control: on a plain start its track plays and its arrival does not")
	var grown := _layer(board)
	_play(grown, 0.5)
	grown.begin_morph({"way": Vector2(0.2, -0.1)})
	var eye := grown.acts.actor("a")
	_ok((eye.body as DiscBall).aim == Vector2(0.2, -0.1) and eye.focus != null, "an eye takes a gaze and looks along it")
	_play(grown, 0.7)
	_ok(eye.pos.x < 0.4 and eye.pos.x > -0.5 and eye.scale < 0.45, "grown out of another, the arrival begins at its start")
	_play(grown, 0.8)
	_ok(is_equal_approx(eye.pos.x, -0.5) and is_equal_approx(eye.scale, 0.5), "...and its track plays beside it")


func _bodies() -> void:
	var l := _layer({"cast": [{"id": "lamp", "kind": "res://tests/fixtures/bodies/beacon.json", "at": [-0.8, 0, 0]},
		{"id": "box", "kind": "res://tests/fixtures/bodies/crate.json", "at": [0.5, 0, 0]},
		{"id": "twin", "kind": "res://tests/fixtures/bodies/crate.json", "at": [0.5, 0, 0], "hidden": true}],
		"track": {"nominal": 4, "spans": [
			{"from": 0, "to": 4, "action": "look", "target": "lamp",
				"args": {"tiers": [{"p": 1, "dist": 6, "dwell": 9}], "lateral": 0}},
			{"from": 0, "to": 3, "action": "split", "target": "box",
				"args": {"into": "twin", "slots": [[0.2, 0, 0], [0.9, 0, 0]]}}]}})
	var lamp := l.acts.actor("lamp")
	var box := l.acts.actor("box")
	var twin := l.acts.actor("twin")
	_ok(lamp is Cast.BallActor and box is Cast.SolidActor and lamp.scale == 0.5 and box.scale == 0.45,
		"a body's file is an actor of its form, in its size")
	_play(l, 1.0)
	var held := (twin.body as EdgedSolid).rot == (box.body as EdgedSolid).rot
	_play(l, 3.0)
	_ok((lamp.body as DiscBall).aim.x > 0.05, "...it looks where the verb says (%.2f)" % (lamp.body as DiscBall).aim.x)
	_ok(held and (twin.body as EdgedSolid).rot != (box.body as EdgedSolid).rot and twin.pos.x - box.pos.x > 0.6,
		"...and divides, held as one and then apart")
	var reaches := []
	for kind: String in ["res://tests/fixtures/bodies/beacon.json", "eye"]:
		var look := Actions.Look.new()
		look.args = {}
		look.rng = RandomNumberGenerator.new()
		look.begin(null, [Cast.make(kind, look.rng, {})])
		reaches.append(look._sampler.reach)
	_ok(reaches == [4.0, 0.5], "...told to look about, it does as its own row says; control: an eye as its own (%s)"
		% str(reaches))
	_ok(not FileAccess.file_exists(Data.path_of("bodies", "nothing_there")) and Cast.REGISTRY.keys().filter(func(k: String) -> bool:
		return String(Cast.REGISTRY[k]) == "body" and not k in Data.keys("bodies")).is_empty(),
		"control: a kind with no file is none, and each kind that is a body has its file")
