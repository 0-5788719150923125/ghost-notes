extends StagePuppet
class_name DollPuppet

## DollPuppet - a paper doll posed from keys (next/animation_study.md): its [Doll]'s pieces as sprites, set each frame to the pose
## [CartoonKeys] reads for it - where its feet are and how tall it is drawn, which way it faces, its lean and bob about its feet,
## each joint's turn (held inside its limits, [method DollBody.held_in]), how much of its length each piece shows as it comes
## toward the camera ([method DollBody.squash]), each piece's drawing, where each hand is put - and
## nothing of its own: what it shows at a moment is the same however that moment was reached.
##
## A piece's drawing is its key (`draw.NAME`, [member CartoonKeys.Pose.draws]) where the doll has it, else what the body says
## stands in for it (body.json `drawings`), else the one it shows at rest; its mouth is drawn by how far open it is, its eyes by
## how far shut. Pieces are drawn in their joints' layers (body.json `layer`, a piece's own where it says it), an arm's raised
## or lowered for where its hand is put and whether the doll's clothes drape over its arms ([method DollBody.layer_by]): the
## order is made again only when where a hand is put changes.
##
## Drawn as a node: `node` (its feet where the stage puts them) -> its turn about its feet (facing, lean, bob, size) -> its body
## (its feet at the turn's origin) -> a sprite per piece, in the order they are drawn.
##
## Test: tests/stage/doll_puppet_check.gd.

## How far a mouth opens before it is drawn open, and wide; how far eyes shut before they are drawn half shut, and shut.
const OPEN := 0.15
const WIDE := 0.6
const HALF := 0.35
const SHUT := 0.8

var doll: Doll = null

var _turn: Node2D = null
var _body: Node2D = null
var _sprites := {}               # piece -> Sprite2D
var _ats := "-"                  # where its hands are put as the sprites are ordered now
var _joints := PackedStringArray()   # the body's joints the doll has a place for, parents first
var _parent := PackedInt32Array()    # ...each one's parent's index there (-1 for none)
var _direct := PackedByteArray()     # ...whether that is its own parent (the body's), whose squash moves it
var _at := PackedVector2Array()      # ...and where each is at rest
var _frames: Array[Transform2D] = []
var _squash: Array[Transform2D] = []
var _index := {}                 # joint -> its index
var _kinds := {}                 # piece -> the kind of its drawings (hand, mouth, eyes; "" for none)


func _init(d: Doll) -> void:
	doll = d
	var at: Dictionary = d.shape.get("at", {})
	for j: String in DollBody.ORDER:
		if not at.has(j):
			continue
		var up := String(DollBody.joint(j, "parent", ""))
		while not up.is_empty() and not _index.has(up):
			up = String(DollBody.joint(up, "parent", ""))
		_index[j] = _joints.size()
		_joints.append(j)
		_parent.append(int(_index.get(up, -1)))
		_direct.append(1 if up == String(DollBody.joint(j, "parent", "")) else 0)
		_at.append(at[j])
	_frames.resize(_joints.size())
	_squash.resize(_joints.size())
	for n: Variant in d.pieces:
		var j := String((d.pieces[n] as Dictionary)["joint"])
		_kinds[n] = "hand" if j.begins_with("hand") and n == j else (String(n) if String(n) in ["mouth", "eyes"] else "")


## Its node, made the first time.
func build() -> Node2D:
	if node != null and is_instance_valid(node):
		return node
	node = Node2D.new()
	node.name = "DollPuppet"
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_turn = Node2D.new()
	_turn.name = "Turn"
	node.add_child(_turn)
	_body = Node2D.new()
	_body.name = "Body"
	_turn.add_child(_body)
	_sprites = {}
	for n: Variant in doll.pieces:
		var s := Sprite2D.new()
		s.name = String(n)
		s.centered = false
		_sprites[n] = s
		_body.add_child(s)
	_ats = "-"
	return node


## [param p] (one of the cast at a moment, [method CartoonKeys.up]) put on it: its feet at [param feet] and [param tall] high,
## in the pixels of whatever it is drawn under.
func pose(p: CartoonKeys.Pose, feet: Vector2, tall: float) -> void:
	build()
	var s := tall / doll.height()
	var flip := -1.0 if p.facing == "left" else 1.0
	node.position = feet
	_turn.transform = Transform2D(deg_to_rad(p.lean), Vector2(s * flip, s), 0.0, Vector2(0.0, -p.bob * tall))
	_body.position = Vector2(0.0, -doll.ground)
	var ats := str(p.ats)
	if ats != _ats:
		_ats = ats
		_order(p.ats)
	# each joint turned about its own place, parents first, set where its parent's piece, squashed, ends
	var at: Dictionary = doll.shape.get("at", {})
	for i in _joints.size():
		var j := _joints[i]
		var turn := deg_to_rad(DollBody.held_in(j, float(p.bones.get(j, 0.0))))
		_squash[i] = DollBody.squash(j, at, float(p.nears.get(j, 1.0)))
		var up := _parent[i]
		var from: Transform2D = _frames[up] if up >= 0 else Transform2D.IDENTITY
		var moved := _squash[up] * _at[i] - _at[i] if up >= 0 and _direct[i] == 1 else Vector2.ZERO
		_frames[i] = from * Transform2D(0.0, _at[i] + moved) * Transform2D(turn, Vector2.ZERO) * Transform2D(0.0, -_at[i])
	var mouth := "wide" if p.mouth >= WIDE else ("open" if p.mouth >= OPEN else "closed")
	var eyes := "shut" if p.eyes >= SHUT else ("half" if p.eyes >= HALF else "open")
	for n: Variant in doll.pieces:
		var pd: Dictionary = doll.pieces[n]
		var kind := String(_kinds[n])
		var want := String(p.draws.get(n, ""))
		if kind == "mouth":
			want = String(p.draws.get(n, mouth))
		elif kind == "eyes":
			want = eyes
		var dd: Dictionary = _drawing(pd, want, kind)
		var sp: Sprite2D = _sprites[n]
		var key := String(dd["image"])
		sp.visible = not key.is_empty()
		if sp.get_meta(&"key", "") != key:
			sp.texture = doll.texture(key) if sp.visible else null
			sp.set_meta(&"key", key)
		var i := int(_index.get(String(pd["joint"]), -1))
		sp.transform = (_frames[i] * _squash[i] if i >= 0 else Transform2D.IDENTITY) * (dd["rest"] as Transform2D)


## What it is read from and when that was written.
func whose() -> String:
	return "%s:%d" % [doll.folder, doll.stamp]


## Its body as the keys are made from it ([method Doll.body]): a doll goes into every pose wholly.
func body(_poses: Array) -> Dictionary:
	return doll.body()


# Piece [param pd]'s drawing [param want], else what stands in for it, else the one it shows at rest.
func _drawing(pd: Dictionary, want: String, kind: String) -> Dictionary:
	var ds: Dictionary = pd["drawings"]
	var k := want
	var instead: Dictionary = ((DollBody.BODY.get("drawings", {}) as Dictionary).get(kind, {}) as Dictionary).get("else", {})
	var tried := 0
	while not k.is_empty() and not ds.has(k) and tried < 6:
		k = String(instead.get(k, ""))
		tried += 1
	return ds[k] if ds.has(k) else ds[pd["shown"]]


# The sprites ordered as they are drawn with its hands put as [param ats] says (`{hand_l: "front"}`, a hand at its side not
# in it).
func _order(ats: Dictionary) -> void:
	var keyed: Array = []
	var k := 0
	for n: Variant in doll.pieces:
		var pd: Dictionary = doll.pieces[n]
		var j := String(pd["joint"])
		var hand := "hand_" + j.right(1) if j.ends_with("_l") or j.ends_with("_r") else ""
		var layer := int(pd["layer"]) + DollBody.layer_by(j, String(ats.get(hand, CartoonKeys.AT_REST)), doll.cloak)
		keyed.append([layer, k, n])
		k += 1
	keyed.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
	for i in keyed.size():
		_body.move_child(_sprites[(keyed[i] as Array)[2]], i)
