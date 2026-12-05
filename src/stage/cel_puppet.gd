extends StagePuppet
class_name CelPuppet

## CelPuppet - a character held in key poses ([PoseBank]), as a TV cartoon holds a drawing: the painting of the pose its keys name
## (`NAME.pose`, [member CartoonKeys.Pose.pose]: a paper doll's motion names the pose each hold shows) shown whole and cut to the
## next where the pose changes, its mouth and eyes stickers laid on that painting's own head as it talks and blinks. Painted
## facing right, it is mirrored to face left. It keeps nothing of its own: what it shows at a moment is the same however that
## moment was reached.
##
## Drawn as a node: `node` (its feet where the stage puts them) -> its turn about its feet (facing, lean, bob, size) -> the
## painting (its feet at the turn's origin) and its face -> the stickers. Each sticker lies where the bank laid it on that
## painting's own features; a bank that says only where the head is puts the face there (its anchor where the painting's head
## is, as big and turned) and each sticker at its corner on the head.
##
## Test: tests/stage/cel_puppet_check.gd.

## How far a mouth opens before it is drawn open, and wide (open where it has no wide sticker); how far eyes shut before they are
## drawn shut.
const OPEN := 0.15
const WIDE := 0.6
const SHUT := 0.8

var bank: PoseBank = null
var _turn: Node2D = null
var _cel: Sprite2D = null
var _face: Node2D = null
var _mouth: Sprite2D = null
var _eyes: Sprite2D = null


func _init(b: PoseBank) -> void:
	bank = b


## Its node, made the first time.
func build() -> Node2D:
	if node != null and is_instance_valid(node):
		return node
	node = Node2D.new()
	node.name = "CelPuppet"
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_turn = Node2D.new()
	_turn.name = "Turn"
	node.add_child(_turn)
	_cel = Sprite2D.new()
	_cel.name = "Cel"
	_cel.centered = false
	_turn.add_child(_cel)
	_face = Node2D.new()
	_face.name = "Face"
	_turn.add_child(_face)
	_mouth = Sprite2D.new()
	_mouth.name = "Mouth"
	_mouth.centered = false
	_face.add_child(_mouth)
	_eyes = Sprite2D.new()
	_eyes.name = "Eyes"
	_eyes.centered = false
	_face.add_child(_eyes)
	return node


## [param p] (one of the cast at a moment, [method CartoonKeys.up]) put on it: its feet at [param feet] and [param tall] high,
## in the pixels of whatever it is drawn under.
func pose(p: CartoonKeys.Pose, feet: Vector2, tall: float) -> void:
	build()
	var s := tall / bank.tall
	var flip := -1.0 if p.facing == "left" else 1.0
	node.position = feet
	_turn.transform = Transform2D(deg_to_rad(p.lean), Vector2(s * flip, s), 0.0, Vector2(0.0, -p.bob * tall))
	var key := bank.shown(p.pose)
	if key.is_empty():
		return
	var c: Dictionary = bank.cels[key]
	var ground: Vector2 = c["ground"]
	_show(_cel, String(c["image"]))
	_cel.position = -ground
	var face: Dictionary = c["face"]
	_face.visible = bool(face["fits"])
	if not _face.visible:
		return
	var laid: Variant = face.get("laid")
	if laid is Dictionary:
		_face.transform = Transform2D(0.0, -ground)
	else:
		var k := float(face["scale"])
		_face.transform = Transform2D(float(face["turn"]), Vector2(k, k), 0.0, (face["at"] as Vector2) - ground)
	var said := "mouth_wide" if p.mouth >= WIDE and _has(laid, "mouth_wide") else ("mouth_open" if p.mouth >= OPEN else "")
	_sticker(_mouth, said, laid)
	_sticker(_eyes, "eyes_shut" if p.eyes >= SHUT else "", laid)


## What it is read from and when that was written.
func whose() -> String:
	return "%s:%d" % [bank.folder, bank.stamp]


## Its body as the keys are made from it: a paper doll's, so its motion names the pose each hold shows ([CartoonMotion]).
func body(_poses: Array) -> Dictionary:
	return {"doll": true, "chin": bank.chin, "shape": {}}


# Whether sticker [param name] can be laid: the bank has it, and the painting's own fits ([param laid], where it has them) do.
func _has(laid: Variant, name: String) -> bool:
	return bank.stickers.has(name) and (not (laid is Dictionary) or (laid as Dictionary).has(name))


# Sticker [param name] shown on [param sp] ("" for none): where [param laid] puts it on the painting, else at its corner on the
# head.
func _sticker(sp: Sprite2D, name: String, laid: Variant) -> void:
	var st: Dictionary = bank.stickers.get(name, {}) if not name.is_empty() and _has(laid, name) else {}
	_show(sp, String(st.get("image", "")))
	if st.is_empty():
		return
	if laid is Dictionary:
		sp.transform = (laid as Dictionary)[name]
	else:
		sp.transform = Transform2D(0.0, (st["at"] as Vector2) - bank.anchor)


# Picture [param key] of the bank on [param sp] ("" for none), its texture set only where it changed.
func _show(sp: Sprite2D, key: String) -> void:
	sp.visible = not key.is_empty()
	if sp.get_meta(&"key", "") != key:
		sp.texture = bank.texture(key) if sp.visible else null
		sp.set_meta(&"key", key)
