extends StagePuppet
class_name KeyPuppet

## KeyPuppet - a rigged drawing posed from keys (next/animation_study.md): the [PuppetRig]'s drawings as nodes ([PuppetCel]),
## set each frame to the pose [CartoonKeys] reads for it - where its feet are and how tall it is drawn, which way it faces,
## which drawing, its lean and bob about its feet, how far its eyes are shut and its mouth open, each bone's turn - and nothing
## of its own: no springs and no clock, so what it shows at a moment is the same however that moment was reached.
##
## A bone is keyed by its name, or by its role where no bone has that name (`bone.head` turns the first bone whose role is
## head): each drawing is rigged on its own, its bones named as its rigger named them.
##
## A POSE is one any rig has ([constant PuppetBody.POSES]) or its rig's own, worked out for each drawing once ([method
## PuppetBody.pose_of]) and blended in as far as its mix says, the keyed bones' turns laid over it.
##
## A mouth is its sheet's drawing where it has them (the view's `_open` past [constant OPEN], `_wide` past [constant WIDE],
## [method PuppetSheet.pick]); otherwise its jaw opens on its hinge, as far as the rig's `mouth` says. Eyes are its lids.
##
## Drawn as a node: `node` (its feet where the stage puts them) -> its turn about its feet (facing, lean, bob, size) -> a rig
## per drawing (only the one shown visible, each built the first time it is shown).
##
## Test: tests/stage/key_puppet_check.gd.

## How far a mouth opens before its open drawing shows, and its wide one.
const OPEN := 0.28
const WIDE := 0.68
## How far a jaw opens where the rig does not say (degrees).
const JAW := 16.0

var rig: PuppetRig = null
## The drawing shown now.
var shown := ""

var _turn: Node2D = null
var _cels := {}                  # drawing key -> PuppetCel
var _cel: PuppetCel = null
var _alias := {}                 # bone -> the role it is keyed by where no bone has that role's name, in the drawing shown
var _jaw := ""                   # ...its jaw's bone, and how far it opens (degrees) and drops (pixels) wide open
var _open := JAW
var _drop := 0.0
var _posed := {}                 # "drawing|pose" -> its bone angles, worked out once

static var _bodies := {}         # "folder|stamp|poses" -> [method body_of]'s answer
static var _bodies_lock := Mutex.new()


func _init(r: PuppetRig) -> void:
	rig = r
	var drawn: Dictionary = rig.drawings if not rig.drawings.is_empty() else {"front": rig}
	for key: Variant in drawn:
		_cels[String(key)] = PuppetCel.of(String(key), drawn[key])


## Its node, made the first time it is asked for.
func build() -> Node2D:
	if node != null and is_instance_valid(node):
		return node
	node = Node2D.new()
	node.name = "KeyPuppet"
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_turn = Node2D.new()
	_turn.name = "Turn"
	node.add_child(_turn)
	for c: PuppetCel in _cels.values():
		c.root = null
	return node


## [param p] (one of the cast at a moment, [method CartoonKeys.up]) put on it: its feet at [param feet] and [param tall] high,
## in the pixels of whatever it is drawn under.
func pose(p: CartoonKeys.Pose, feet: Vector2, tall: float) -> void:
	build()
	var mouth := clampf(p.mouth, 0.0, 1.0)
	var view := PuppetSheet.view_of(p.drawing)
	var key := PuppetSheet.pick(_cels, view, "wide" if mouth >= WIDE else ("open" if mouth >= OPEN else "closed"),
		"" if p.drawing == view else p.drawing)
	if key.is_empty():
		return
	_show(key)
	var s := tall / _cel.rig.height()
	var flip := -1.0 if p.facing == "left" else 1.0
	node.position = feet
	_turn.transform = Transform2D(deg_to_rad(p.lean), Vector2(s * flip, s), 0.0, Vector2(0.0, -p.bob * tall))
	var jaw := mouth if not _cel.talks else 0.0
	var posed := _posed_as(p.pose) if p.pose_mix > 0.0 and p.pose != "rest" else {}
	for n: String in _cel.order:
		var bone: Bone2D = _cel.bones[n]
		var turn := float(p.bones.get(n, p.bones.get(_alias.get(n, ""), 0.0))) + float(posed.get(n, 0.0)) * p.pose_mix
		var off: Vector2 = _cel.rest[n]
		if n == _jaw:
			turn += jaw * _open
			off.y += _drop * jaw
		bone.transform = Transform2D(deg_to_rad(turn), off)
	var shut := clampf(p.eyes, 0.0, 1.0)
	for lid: PuppetLid in _cel.lids:
		lid.set_close(shut)


## How far down it its face ends, a share of its height from its top: its mouth's hinge and drop where its rig marks a mouth,
## else as far below its eyes as they are below its top, else its neck; what a close shot of it must hold.
static func chin_of(r: PuppetRig) -> float:
	var d: Dictionary = r.data
	var top := float(d.get("top", 0.0))
	var tall := r.height()
	var m: Variant = d.get("mouth")
	if m is Dictionary and (m as Dictionary).get("hinge") is Array:
		var hinge := PuppetCel.v2((m as Dictionary)["hinge"])
		return clampf((hinge.y + float((m as Dictionary).get("drop", 0.0)) * 1.5 - top) / tall, 0.05, 1.0)
	var eyes: Array = d.get("eyes", []) if d.get("eyes") is Array else []
	if not eyes.is_empty():
		var y := 0.0
		for e: Variant in eyes:
			y += PuppetCel.v2((e as Dictionary).get("center")).y / float(eyes.size())
		return clampf((y - top) * 1.6 / tall, 0.05, 1.0)
	var head := r.bones_of("head")
	if not head.is_empty():
		return clampf((PuppetCel.v2(r.bone(head[0])["head"]).y - top) / tall, 0.05, 1.0)
	return 0.35


## What keys are made from of rig [param r]'s body: `{chin, holds, reach: {pose: mix}}` - how far down its face ends ([method
## chin_of]), the hand that holds something ([method holds_of]), and how far into each of [param poses] its skin lets it go
## ([method PuppetBody.reach_of]). Worked out once for each rig, on the thread that asks (a worker's: it reads every point).
static func body_of(r: PuppetRig, poses: Array) -> Dictionary:
	var k := "%s|%d|%s" % [r.folder, r.stamp, ",".join(PackedStringArray(poses))]
	_bodies_lock.lock()
	var had: Variant = _bodies.get(k)
	_bodies_lock.unlock()
	if had is Dictionary:
		return had
	var reach := {}
	for p: Variant in poses:
		reach[String(p)] = PuppetBody.reach_of(r, String(p))
	var body := {"chin": snappedf(chin_of(r), 0.01), "holds": holds_of(r), "reach": reach}
	_bodies_lock.lock()
	_bodies[k] = body
	_bodies_lock.unlock()
	return body


## Which of its hands holds something as drawn ("left", "right"; "" for none): the side of the hand or arm a bone of role `prop`
## hangs from; what a gesture is not made with.
static func holds_of(r: PuppetRig) -> String:
	var by_name := {}
	for b: Variant in r.data.get("bones", []):
		by_name[String((b as Dictionary)["name"])] = b
	for b: Variant in r.data.get("bones", []):
		var d: Dictionary = b
		if String(d.get("role", "")) != "prop":
			continue
		var up := String(d.get("parent", ""))
		while by_name.has(up):
			var pd: Dictionary = by_name[up]
			if String(pd.get("role", "")) in ["hand", "arm"] and not String(pd.get("side", "")).is_empty():
				return String(pd["side"])
			up = String(pd.get("parent", ""))
	return ""


# Pose [param name]'s bone angles for the drawing shown, worked out the first time.
func _posed_as(name: String) -> Dictionary:
	var k := _cel.key + "|" + name
	if not _posed.has(k):
		var own: Dictionary = _cel.rig.data.get("poses", {}) if _cel.rig.data.get("poses") is Dictionary else {}
		_posed[k] = PuppetBody.pose_of(PuppetBody.limbs_of(_cel.rig), own, name)
	return _posed[k]


## What it is read from and when that was written.
func whose() -> String:
	return "%s:%d" % [rig.folder, rig.stamp]


## Its body as the keys are made from it, every pose of [param poses] measured ([method body_of]).
func body(poses: Array) -> Dictionary:
	return body_of(rig, poses)


# Drawing [param key] shown, built the first time, the one before hidden.
func _show(key: String) -> void:
	if _cel != null and _cel.key == key:
		return
	if _cel != null and _cel.root != null:
		_cel.root.visible = false
	_cel = _cels[key]
	_cel.talks = _cels.has(_cel.view + "_open")
	_alias = {}
	_jaw = ""
	for b: Variant in _cel.rig.data.get("bones", []):
		var n := String((b as Dictionary)["name"])
		var role := String((b as Dictionary).get("role", ""))
		if role == "jaw" and _jaw.is_empty():
			_jaw = n
		if not role.is_empty() and not _alias.values().has(role) and _cel.rig.bone(role).is_empty():
			_alias[n] = role
	var m: Dictionary = _cel.rig.data.get("mouth", {}) if _cel.rig.data.get("mouth") is Dictionary else {}
	_open = float(m.get("open", JAW))
	_drop = float(m.get("drop", 0.0))
	if _cel.root == null:
		_cel.build()
		_turn.add_child(_cel.root)
	_cel.root.visible = true
	shown = key
