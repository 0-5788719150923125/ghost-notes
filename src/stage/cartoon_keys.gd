extends RefCounted
class_name CartoonKeys

## CartoonKeys - a cartoon as keys (next/animation_study.md): what is up at any moment of it - its set, where each of its cast
## stands and how, and the camera - read from channels ([Channel]), each one property's keys `{t, v, ease}` over the show's
## time, moving between them as the property's type says. A pure function of the time: a seek, a scrub and an export see the
## same, and an edit from a timeline and from an agent are the same edit, a key.
##
## A channel is named `thing.property`: the scene's `set` (which set is up), the camera's `camera.x` and `camera.y` (where the
## frame's middle is, in shares of the set's width and height) and `camera.zoom` (how much of the set's height the frame shows,
## 1 all of it); and each of the cast's `NAME.PROPERTY`, a [constant PROPERTIES] row, a bone's turn `NAME.bone.BONE` (a paper
## doll's joint's, [DollBody]), how much of its length a paper doll's piece shows as it comes toward the camera `NAME.near.JOINT`
## (1 all of it), the drawing a paper doll's piece shows `NAME.draw.PIECE` (a choice), and where a paper doll's hand is put,
## by intent, `NAME.at.HAND` (body.json `at`: side, front, behind - its arm layered for it, [method DollBody.layer_by]).
##
## LAYERS ADD: a channel named `BASE+LAYER` (`ann.bone.head+nod`) is added to its base where the property is a number, so a
## held pose, a look, an accent and a settle each write their own keys and are seen together. A choice is its base's alone.
##
## THE CAST MOVES ON TWOS: each one's channels are read at the drawing ([constant DRAWN] a second, as cel animation is shot)
## the moment falls in; the camera's at the moment itself.
##
## AN UNKNOWN PROPERTY IS AN ERROR, said in [member errors] and left out, as is a channel whose keys or type its [Channel]
## refuses.
##
## Test: tests/stage/cartoon_keys_unit.gd.

## How many drawings a second the cast moves at: on twos at twenty-four frames.
const DRAWN := 12.0
## What each of the cast can be keyed in: its [Types] name and its value where no channel says.
const PROPERTIES := {
	"x": {"type": "number", "default": 0.5, "blurb": "Where it stands across the set, a share of its width."},
	"ground": {"type": "number", "default": 0.9, "blurb": "Where its feet are down the set, a share of its height."},
	"depth": {"type": "number", "default": 0.0, "blurb": "How far back it stands: the farther is drawn under the nearer."},
	"height": {"type": "number", "default": 0.5, "blurb": "How tall it is drawn, a share of the set's height."},
	"facing": {"type": "choice", "default": "right", "blurb": "Which way it faces as drawn: right, or left (mirrored)."},
	"drawing": {"type": "choice", "default": "front", "blurb": "Which of its drawings: its view, and a mood or an action."},
	"lean": {"type": "angle", "default": 0.0, "blurb": "Degrees it leans about its feet, clockwise."},
	"bob": {"type": "number", "default": 0.0, "blurb": "How far up off its place it is, a share of its height."},
	"eyes": {"type": "fraction", "default": 0.0, "blurb": "How far its eyes are shut."},
	"mouth": {"type": "fraction", "default": 0.0, "blurb": "How far its mouth is open."},
	"pose": {"type": "choice", "default": "rest",
		"blurb": "The pose it moves toward ([constant PuppetBody.POSES], or its rig's own), changed while Pose mix is 0."},
	"pose_mix": {"type": "fraction", "default": 0.0, "blurb": "How far into its pose it is: 0 as drawn, 1 the pose."},
	"face": {"type": "choice", "default": "rest",
		"blurb": "The expression its face is drawn in ([constant PoseBank.FACES]): rest as its pose was painted."},
	"look": {"type": "choice", "default": "",
		"blurb": "Where its eyes look ([constant PoseBank.LOOKS]): nothing at whoever it faces, as its pose was painted."},
	"act": {"type": "choice", "default": "",
		"blurb": "A kept action a 3D figure plays ([FigureActions], a script's act mark): nothing, its keys alone."},
	"act_t": {"type": "number", "default": 0.0, "blurb": "How far into its action it is (s)."},
	"act_seed": {"type": "number", "default": 0.0, "blurb": "Which take of its action it plays: another is another take."},
}
## What the camera and the scene can be keyed in, and their values where no channel says.
const SCENE := {
	"set": {"type": "choice", "default": "", "blurb": "Which set is up."},
	"camera.x": {"type": "number", "default": 0.5, "blurb": "Where the frame's middle is across the set."},
	"camera.y": {"type": "number", "default": 0.5, "blurb": "Where the frame's middle is down the set."},
	"camera.zoom": {"type": "number", "default": 1.0, "blurb": "How much of the set's height the frame shows."},
}
## A bone's turn: degrees from its rest; how much of a piece shows, and what it is where no key says; and a piece's drawing.
const BONE_TYPE := "angle"
const NEAR_TYPE := "fraction"
const NEAR_REST := 1.0
const DRAW_TYPE := "choice"
## Where a hand is put, by intent, and where it is where no key says.
const AT_TYPE := "choice"
const AT_REST := "side"

## One of the cast at a moment ([method up]): each [constant PROPERTIES] row a field, its bones' turns by name (degrees), and
## a paper doll's pieces' drawings by name.
class Pose extends RefCounted:
	var x := 0.5
	var ground := 0.9
	var depth := 0.0
	var height := 0.5
	var facing := "right"
	var drawing := "front"
	var lean := 0.0
	var bob := 0.0
	var eyes := 0.0
	var mouth := 0.0
	var shape := ""
	var pose := "rest"
	var pose_mix := 0.0
	var face := "rest"
	var look := ""
	var act := ""
	var act_t := 0.0
	var act_seed := 0
	var bones := {}
	var nears := {}
	var draws := {}
	var ats := {}


## What is up at a moment ([method up]): the set, the camera (where the frame's middle is and how much of the set's height it
## shows) and each of the cast by name.
class Up extends RefCounted:
	var set_name := ""
	var x := 0.5
	var y := 0.5
	var zoom := 1.0
	var cast := {}


## What was wrong with the keys: one line each.
var errors := PackedStringArray()

var _scene := {}            # scene property -> {base: Channel or null, layers: [Channel]}
var _cast := {}             # name -> {property -> {base, layers}}, a bone's as "bone.NAME"


## The keys of [param channels] (`{name: [{t, v, ease}]}`), each read as its property's type says.
static func from(channels: Dictionary) -> CartoonKeys:
	var k := CartoonKeys.new()
	for n: Variant in channels:
		k._take(String(n), channels[n])
	return k


## [param authored] laid over [param made]: a channel the author keyed (by its whole name, layers too) replaces the one made.
static func merged(made: Dictionary, authored: Dictionary) -> Dictionary:
	var out := made.duplicate(true)
	for n: Variant in authored:
		out[n] = (authored[n] as Array).duplicate(true) if authored[n] is Array else authored[n]
	return out


## The names of the cast it has channels for, sorted.
func cast() -> PackedStringArray:
	var out := PackedStringArray(_cast.keys())
	out.sort()
	return out


## What is up at show time [param t], typed: what a stage draws from, each frame.
func up(t: float) -> Up:
	var u := Up.new()
	u.set_name = String(_value(_scene.get("set", {}), t, ""))
	u.x = float(_value(_scene.get("camera.x", {}), t, 0.5))
	u.y = float(_value(_scene.get("camera.y", {}), t, 0.5))
	u.zoom = float(_value(_scene.get("camera.zoom", {}), t, 1.0))
	var drawn := floorf(t * DRAWN + 1e-4) / DRAWN
	for name: String in _cast:
		var props: Dictionary = _cast[name]
		var p := Pose.new()
		p.x = float(_value(props.get("x", {}), drawn, p.x))
		p.ground = float(_value(props.get("ground", {}), drawn, p.ground))
		p.depth = float(_value(props.get("depth", {}), drawn, p.depth))
		p.height = float(_value(props.get("height", {}), drawn, p.height))
		p.facing = String(_value(props.get("facing", {}), drawn, p.facing))
		p.drawing = String(_value(props.get("drawing", {}), drawn, p.drawing))
		p.lean = float(_value(props.get("lean", {}), drawn, p.lean))
		p.bob = float(_value(props.get("bob", {}), drawn, p.bob))
		p.eyes = float(_value(props.get("eyes", {}), drawn, p.eyes))
		p.mouth = float(_value(props.get("mouth", {}), drawn, p.mouth))
		p.pose = String(_value(props.get("pose", {}), drawn, p.pose))
		p.pose_mix = float(_value(props.get("pose_mix", {}), drawn, p.pose_mix))
		p.face = String(_value(props.get("face", {}), drawn, p.face))
		p.look = String(_value(props.get("look", {}), drawn, p.look))
		p.act = String(_value(props.get("act", {}), drawn, p.act))
		p.act_t = float(_value(props.get("act_t", {}), drawn, p.act_t))
		p.act_seed = int(_value(props.get("act_seed", {}), drawn, p.act_seed))
		for k: String in props:
			if k.begins_with("bone."):
				p.bones[k.trim_prefix("bone.")] = float(_value(props[k], drawn, 0.0))
			elif k.begins_with("near."):
				p.nears[k.trim_prefix("near.")] = float(_value(props[k], drawn, NEAR_REST))
			elif k.begins_with("draw."):
				p.draws[k.trim_prefix("draw.")] = String(_value(props[k], drawn, ""))
			elif k.begins_with("at."):
				p.ats[k.trim_prefix("at.")] = String(_value(props[k], drawn, AT_REST))
		u.cast[name] = p
	return u


## The pose [param name] is held in at show time [param t], on the frames drawn as [method up] reads it: "rest" where it has none.
## Only that channel is read: a stage that shows key poses asks no more of it.
func pose_of(name: String, t: float) -> String:
	return choice_of(name, "pose", t)


## The value of [param name]'s choice [param prop] (a [constant PROPERTIES] row: `pose`, `face`, `look`, `facing`, `drawing`) at
## show time [param t], on the frames drawn as [method up] reads it: the row's default where it has no channel.
func choice_of(name: String, prop: String, t: float) -> String:
	var props: Dictionary = _cast.get(name, {})
	return String(_value(props.get(prop, {}), floorf(t * DRAWN + 1e-4) / DRAWN,
		(PROPERTIES.get(prop, {}) as Dictionary).get("default", "")))


## What is up at show time [param t] as data, as an agent or a test reads it: `{set, camera: {x, y, zoom}, cast: {NAME: {x,
## ground, depth, height, facing, drawing, lean, bob, eyes, mouth, pose, pose_mix, face, look, bones: {BONE: degrees}, nears:
## {JOINT: share}, draws: {PIECE: drawing}, ats: {HAND: intent}}}}`.
func at(t: float) -> Dictionary:
	var u := up(t)
	var cast := {}
	for name: String in u.cast:
		var p: Pose = u.cast[name]
		var pose := {}
		for k: String in PROPERTIES:
			pose[k] = p.get(k)
		pose["bones"] = p.bones.duplicate()
		pose["nears"] = p.nears.duplicate()
		pose["draws"] = p.draws.duplicate()
		pose["ats"] = p.ats.duplicate()
		cast[name] = pose
	return {"set": u.set_name, "camera": {"x": u.x, "y": u.y, "zoom": u.zoom}, "cast": cast}


# A channel named [param n] taken in, its base or one of its layers.
func _take(n: String, keys: Variant) -> void:
	if not keys is Array:
		errors.append("%s: its keys are not a list" % n)
		return
	var base := n.get_slice("+", 0)
	var layer := n.contains("+")
	var type := ""
	var into: Dictionary = {}
	if SCENE.has(base):
		type = String((SCENE[base] as Dictionary)["type"])
		into = _scene
	else:
		var name := base.get_slice(".", 0)
		var prop := base.substr(name.length() + 1)
		if name.is_empty() or prop.is_empty():
			errors.append("%s: not a property of the camera, the scene or one of the cast" % n)
			return
		if prop.begins_with("bone.") and prop.length() > 5:
			type = BONE_TYPE
		elif prop.begins_with("near.") and prop.length() > 5:
			type = NEAR_TYPE
		elif prop.begins_with("draw.") and prop.length() > 5:
			type = DRAW_TYPE
		elif prop.begins_with("at.") and prop.length() > 3:
			type = AT_TYPE
		elif PROPERTIES.has(prop):
			type = String((PROPERTIES[prop] as Dictionary)["type"])
		else:
			errors.append("%s: no property %s" % [n, prop])
			return
		if not _cast.has(name):
			_cast[name] = {}
		into = _cast[name]
		base = prop
	if layer and String(Types.of(type).get("between", "step")) == "step":
		errors.append("%s: a %s is not added in layers" % [n, type])
		return
	var c := Channel.from_keys(keys, type)
	if not c.error.is_empty():
		errors.append("%s: %s" % [n, c.error])
		return
	if not into.has(base):
		into[base] = {"base": null, "layers": []}
	if layer:
		((into[base] as Dictionary)["layers"] as Array).append(c)
	else:
		(into[base] as Dictionary)["base"] = c


# The value of a property's channels ([param chs]: {base, layers}) at [param t]: its base's, or [param dflt] where it has none,
# with its layers added where it is a number.
static func _value(chs: Dictionary, t: float, dflt: Variant) -> Variant:
	if chs.is_empty():
		return dflt
	var v: Variant = dflt
	if chs["base"] != null:
		var b: Variant = (chs["base"] as Channel).at(t)
		if b != null:
			v = b
	if not (v is float or v is int):
		return v
	var sum := float(v)
	for c: Channel in chs["layers"]:
		var add: Variant = c.at(t)
		if add is float or add is int:
			sum += float(add)
	return sum
