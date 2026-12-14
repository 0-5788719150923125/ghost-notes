extends "res://tests/unit_case.gd"

## layer_members_unit - what a layer says for the declared scene it is in, and asks of it ([Layer.Base], [ScenePlay]), on a small
## declaration over a kind in a file of its own (tests/scene/sequence_layer.gd, stood up by its path). No renderer, no tree.
##
##   a unit of tests/scene/scene_units_check.gd (`-- --only=layer_members_unit`)
##
## - A kind reached by its path is built, told its settings and held to its rows as a class of layer.gd is.
## - A declared scene morphs by its layers' shapes, hands on what they hand, and begins from what a coded or a declared scene
##   hands it. Control: a layer that names no shape hands on nothing and is told nothing.
## - It is a oneshot where a layer is, finished when every such layer is, its sequence spread over the hold. Control: halfway it
##   has not finished, and a loop never does.
## - A layer hears the twelve bins, its elements' drift, how much has arrived, leans the view, and its builder is kicked at the
##   scene it draws on. Control: on a rigid behavior the drift is 0, and a layer no scene holds has a neutral answer to each.
## - Its canvas item repeats textures where a layer asks. Control: not where none does.
## - A `bed` told `flat` keeps its hue and has no pools, its tint and brightness set live. Control: one not told drifts.
## - Two layers of different shapes are an error that names both.

const KIND := "res://tests/scene/sequence_layer.gd"
const DT := 0.1

var _fails := 0


## A show whose harmony is one bin.
class OneNote:
	extends ShowFeed

	func show_time() -> float:
		return 0.0

	func signature() -> PackedFloat32Array:
		var sig := PackedFloat32Array()
		sig.resize(12)
		sig[3] = 1.0
		return sig


## A coded scene that hands on a size.
class Coded:
	extends GhostScene

	func morph_payload() -> Dictionary:
		return {"size": 7.0}


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	var was := [FrameForge._sync_known, FrameForge._sync]
	FrameForge._sync_known = true          # a build on this thread, as an export's is
	FrameForge._sync = true
	Layer.extra["sequence"] = KIND
	_reached()
	_morphs()
	_finishes()
	_asks()
	_flat()
	_differ()
	Layer.extra.erase("sequence")
	FrameForge._sync_known = was[0]
	FrameForge._sync = was[1]
	print("layer_members_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A scene playing [param steps], on [param behavior], from seed 5.
func _scene(steps: Array, behavior := "fluid", feed: ShowFeed = null) -> GhostScene:
	var s := GhostScene.new()
	s.scene_name = "layer_members"
	s.declaration = {"label": "Members", "blurb": "A unit's scene.", "framing": "plane", "view": false, "steps": steps}
	s.feed = feed
	s.init_with_seed(5, behavior)
	return s


func _sequence(set := {}) -> Array:
	return [{"layer": "bed", "set": {"pools": 1}}, {"layer": "sequence", "set": set}]


func _play(s: GhostScene, seconds: float) -> void:
	for i in roundi(seconds / DT):
		s.update(AudioFeatures.new(), DT)


func _at(s: GhostScene, i: int) -> Layer.Base:
	return s.layers[i]


func _error(s: GhostScene) -> String:
	return (s.get("_play") as ScenePlay).error


func _reached() -> void:
	var s := _scene(_sequence({"nominal": 2.5}))
	var made: Layer.Base = s.layers[1]
	_ok(_error(s).is_empty() and (made.get_script() as Script).resource_path == KIND and made.num("nominal", 0.0) == 2.5,
		"a kind in a file of its own is built by its path and told its settings")
	_ok(Layer.fields_of("sequence").keys() == ["z", "nominal", "once", "shapes"], "its rows follow the shared ones")
	s.free()
	var bad := _scene(_sequence({"glow": 1.0}))
	_ok(_error(bad).contains("has no setting 'glow'"), "control: a setting it has no row for is an error")
	bad.free()
	_ok(not Layer.known("sequences") and Layer.script_of("sequences") == null, "control: a key with no row is no kind")


func _morphs() -> void:
	var a := _scene(_sequence())
	var b := _scene(_sequence())
	_ok(a.morph_in == "ring" and a.morph_out == "knot", "a declared scene morphs by its layer's shapes")
	_at(a, 1).set("size", 3.5)
	_play(b, 1.0)
	b.begin_morph(a)
	_ok(a.morph_payload() == {"size": 3.5} and float(_at(b, 1).get("size")) == 3.5 and float(_at(b, 1).get("played")) == 0.0,
		"what it hands on begins the next, from the start of its sequence")
	var coded := Coded.new()
	b.begin_morph(coded)
	_ok(float(_at(b, 1).get("size")) == 7.0, "a coded scene hands on to a declared one")
	var plain := _scene(_sequence({"shapes": false}))
	var size := float(_at(plain, 1).get("size"))
	plain.begin_morph(a)
	_ok(plain.morph_in.is_empty() and plain.morph_out.is_empty() and plain.morph_payload().is_empty()
		and float(_at(plain, 1).get("size")) == size, "control: a layer of no shape hands on nothing and is told nothing")
	for s: GhostScene in [a, b, coded, plain]:
		s.free()


func _finishes() -> void:
	for hold: float in [0.0, 1.0]:
		var s := _scene(_sequence())
		if hold > 0.0:
			s.exit_spec = {"hold": hold}
		var span := hold if hold > 0.0 else 4.0
		_play(s, span * 0.5)
		var early := s.finished()
		_play(s, span * 0.5 + DT)
		_ok(s.lifecycle == "oneshot" and not early and s.finished(),
			"a oneshot is finished after its hold (%.0f s), and not halfway" % span)
		s.free()
	var two := _scene(_sequence() + [{"layer": "sequence", "set": {"nominal": 8.0}}])
	_play(two, 5.0)
	var first := two.finished()
	_play(two, 4.0)
	_ok(not first and two.finished(), "a scene of two sequences is finished with the longer")
	two.free()
	var loop := _scene(_sequence({"once": false}))
	_play(loop, 6.0)
	_ok(loop.lifecycle == "loop" and not loop.finished(), "control: a loop never finishes")
	loop.free()


func _asks() -> void:
	var feed := OneNote.new()
	var s := _scene(_sequence(), "fluid", feed)
	s.view.reveal = 0.25
	_play(s, 1.0)
	var l: Layer.Base = s.layers[1]
	var forge: FrameForge = l.get("forge")
	forge.flush()
	_ok(l.scene == s and (l.get("heard") as PackedFloat32Array) == feed.signature(), "a layer hears the twelve bins")
	_ok(float(l.get("drift")) != 0.0 and float(l.get("drift")) == s.wobble("arm", 2), "its elements drift on their own")
	_ok(float(l.get("arrived")) == 0.25 and s.view.skew == 0.2, "it knows how much has arrived, and leans the view")
	_ok(forge._packet.size() == 1 and (forge._packet[0]["pts"] as PackedVector2Array).size() == 3,
		"its builder is kicked at the scene it draws on")
	_ok(s.texture_repeat == CanvasItem.TEXTURE_REPEAT_ENABLED, "its scene repeats textures")
	s.free()
	var rigid := _scene(_sequence({"shapes": false}), "static", feed)
	_play(rigid, 1.0)
	_ok(float(_at(rigid, 1).get("drift")) == 0.0, "control: on a rigid behavior nothing drifts")
	_ok(rigid.texture_repeat == CanvasItem.TEXTURE_REPEAT_PARENT_NODE, "control: a scene nobody asks repeats nothing")
	rigid.free()
	feed.free()
	var rng := RandomNumberGenerator.new()
	var alone := Layer.make("sequence", rng)
	alone.update(AudioFeatures.new(), DT, Vector2.ONE)
	_ok(alone.scene == null and alone.phase_span(3.0) == 3.0 and alone.signature().is_empty() and alone.wobble("arm", 2) == 0.0
		and alone.reveal() == 1.0, "control: a layer no scene holds has a neutral answer to each")


func _flat() -> void:
	var feed := OneNote.new()
	var set := {"hue": 0.1, "sat": 0.06, "val": 0.9, "pools": 3}
	var flat := set.merged({"flat": true, "tint": 0.5})
	var live := {"tonal": {"signal": "key"}, "lift": {"signal": "time", "plus": 0.05}}
	var s := _scene([{"layer": "bed", "set": flat, "live": live}, {"layer": "bed", "set": set}], "drift", feed)
	_play(s, 2.0)
	var ground: Layer.Bed = s.layers[0]
	var wash: Layer.Bed = s.layers[1]
	_ok(_error(s).is_empty() and ground._hue == 0.1 and ground._pools.is_empty(), "a flat ground holds its hue, with no pools")
	_ok(ground.tonal.y > 0.9 and absf(ground.tonal.x - 0.25) < 0.001 and is_equal_approx(ground.lift, 0.05),
		"its tint and its brightness are set live")
	_ok(wash._hue > 0.1 and wash._pools.size() == 3 and wash.tonal == Vector2.ZERO,
		"control: a bed not told it drifts and has its pools")
	s.free()
	feed.free()


func _differ() -> void:
	var s := _scene([{"layer": "sequence"}, {"layer": "bed"}])
	var play: ScenePlay = s.get("_play")
	_ok(play.error.is_empty(), "control: one layer's shapes are no error")
	(s.layers[1] as Layer.Base).morph_in = "cube"
	play._told_by_layers(s)
	_ok(play.error.contains("'ring' and 'cube'"), "two layers of different shapes are an error that names both")
	s.free()
