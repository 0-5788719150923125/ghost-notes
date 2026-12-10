extends StagePuppet
class_name CelPuppet

## CelPuppet - a character held in key poses ([PoseBank]), as a TV cartoon holds a drawing: the painting of the pose its keys name
## (`NAME.pose`, [member CartoonKeys.Pose.pose]: a paper doll's motion names the pose each hold shows) shown whole and cut to the
## next where the pose changes, its mouth and eyes stickers laid on that painting's own head as it talks and blinks: the mouth its
## view was painted with for the sound said ([member CartoonKeys.Pose.shape], [constant PoseBank.MOUTHS]) where the bank has them,
## else one drawn open or wide by how far the jaw is; under it the expression its face is in ([member CartoonKeys.Pose.face],
## [constant PoseBank.FACES]) and where its eyes look ([member CartoonKeys.Pose.look]), where its view was painted with them.
## Painted facing right, it is mirrored to face left. It keeps nothing of its own: what it shows at a moment is the same however
## that moment was reached.
##
## Drawn as a node: `node` (its feet where the stage puts them) -> its turn about its feet (facing, lean, bob, size) -> the
## painting (its feet at the turn's origin) and its face -> the stickers. Each sticker lies where the bank laid it on that
## painting's own features; a bank that says only where the head is puts the face there (its anchor where the painting's head is,
## as big and turned) and each sticker at its corner on the head. One [member shadowed] is drawn overtaken by something dark: a
## black aura boiling round its painting's outline ([method PoseBank.outline]) as [member shade_t] goes, a band of shadow across
## its eyes, its eyes narrowed to white (its eyes-shut sticker, lit), the rest of it a little shaded, light enough that an inked
## picture keeps its whites.
##
## WHAT BLOWS ([member wind]): a painting whose bank has its wind mask ([PoseBank], `sway`) is drawn through
## shaders/cel_sway.gdshader, its hair and cloth sampled from upwind by the mask and a small travelling wave, the quad grown by
## the reach so a tip passes the painting's edge; its face stickers never are. It is handed numbers - the wind, show time, the
## reach - and mirrored to face left it blows the same way on screen. A painting with no mask has no material.
##
## Test: tests/stage/cel_puppet_check.gd.

## How far a mouth opens before it is drawn open, and wide (open where it has no wide sticker); how far eyes shut before they are
## drawn shut.
const OPEN := 0.15
const WIDE := 0.6
const SHUT := 0.8
## A shadowed one: how its painting is shaded, the veil over its face, its mouth, how its narrowed eyes are lit (past white, so
## every color in them is white); its aura's puffs (a share of the painting's height), how fast they boil (cycles a second), and
## how many wisps rise off its top.
const SHADED := Color(0.72, 0.72, 0.8)
const VEIL := Color(0.0, 0.0, 0.0, 0.85)
const MOUTH_DARK := Color(0.1, 0.1, 0.1)
const EYES_LIT := Color(8, 8, 8)
const AURA := 0.045
const AURA_RATE := 0.35
const WISPS := 7
## The wind's wave across a painting: its length (a share of the painting's height) and how fast it travels (cycles a second).
const SWAY_WAVE := 0.3
const SWAY_RATE := 0.6
const SWAY_SHADER := "res://shaders/cel_sway.gdshader"

var bank: PoseBank = null
## Whether it is drawn overtaken by something dark, from the next [method pose] on.
var shadowed := false
## Show time, which a shadowed one's aura boils by.
var shade_t := 0.0
## The wind on screen from the next [method pose] on (signed, 0-1: + blowing right), and show time, which its wave travels by.
var wind := 0.0
var wind_t := 0.0
## How far a pixel of mask 1 is pushed by the strongest wind, a share of its painting's height.
var wind_reach := 0.0
var _sway: ShaderMaterial = null
var _sway_set := {}              # each of its material's uniforms -> the value it was last set to
var _aura: _Aura = null
var _veil: Polygon2D = null
var _turn: Node2D = null
var _cel: Sprite2D = null
var _face: Node2D = null
var _expr: Sprite2D = null
var _look: Sprite2D = null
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
	_aura = _Aura.new()
	_aura.name = "Aura"
	_turn.add_child(_aura)
	_cel = Sprite2D.new()
	_cel.name = "Cel"
	_cel.centered = false
	_turn.add_child(_cel)
	_veil = Polygon2D.new()
	_veil.name = "Veil"
	_veil.color = VEIL
	var ring := PackedVector2Array()
	for i in 24:
		ring.append(Vector2.from_angle(TAU * float(i) / 24.0))
	_veil.polygon = ring
	_turn.add_child(_veil)
	_face = Node2D.new()
	_face.name = "Face"
	_turn.add_child(_face)
	_expr = Sprite2D.new()
	_expr.name = "Expression"
	_expr.centered = false
	_face.add_child(_expr)
	_look = Sprite2D.new()
	_look.name = "Look"
	_look.centered = false
	_face.add_child(_look)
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
	var key := bank.shown(p.pose)
	var c: Dictionary = bank.cels.get(key, {})
	# ...a cel drawn smaller to fit its cell is drawn back up to the size the rest are
	var s := tall / bank.tall / float(c.get("scale", 1.0))
	var flip := -1.0 if p.facing == "left" else 1.0
	node.position = feet
	_turn.transform = Transform2D(deg_to_rad(p.lean), Vector2(s * flip, s), 0.0, Vector2(0.0, -p.bob * tall))
	_aura.visible = false
	_veil.visible = false
	if key.is_empty():
		return
	var ground: Vector2 = c["ground"]
	_show(_cel, String(c["image"]))
	_cel.position = -ground - _blow(c, flip)
	_cel.self_modulate = SHADED if shadowed else Color.WHITE
	_mouth.self_modulate = MOUTH_DARK if shadowed else Color.WHITE
	_expr.self_modulate = SHADED if shadowed else Color.WHITE
	_look.self_modulate = SHADED if shadowed else Color.WHITE
	_eyes.self_modulate = EYES_LIT if shadowed else Color.WHITE
	if shadowed:
		_shade(c, ground)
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
	# ...the mouth its view was painted with for the sound said, where it has them; else open or wide by how far the jaw is
	var mouths: Dictionary = face.get("mouths", {})
	var said := ""
	if not mouths.is_empty() and not p.shape.is_empty():
		said = String(mouths.get(p.shape, ""))
	else:
		said = "mouth_wide" if p.mouth >= WIDE and _has(laid, "mouth_wide") else ("mouth_open" if p.mouth >= OPEN else "")
	# ...its expression and where its eyes look, under the mouth it says the sound with: what its view's head was painted with
	_sticker(_expr, String((face.get("faces", {}) as Dictionary).get(p.face, "")) if p.face != "rest" else "", laid)
	_sticker(_look, String((face.get("looks", {}) as Dictionary).get(p.look, "")) if not p.look.is_empty() else "", laid)
	_sticker(_mouth, said, laid)
	_sticker(_eyes, String(face.get("eyes", PoseBank.EYES_SHUT)) if p.eyes >= SHUT or shadowed else "", laid)


# Cel [param c]'s painting drawn through its wind mask where its bank has one ([member wind]), facing [param flip] (-1 left):
# how far its quad is grown past the painting on each side (px), zero where it has no mask and no material.
func _blow(c: Dictionary, flip: float) -> Vector2:
	var mask := String(c.get("sway", ""))
	var img: Image = bank.images.get(String(c["image"]))
	if mask.is_empty() or img == null:
		_cel.material = null
		_cel.region_enabled = false
		return Vector2.ZERO
	if _sway == null:
		_sway = ShaderMaterial.new()
		_sway.shader = load(SWAY_SHADER)
		_sway_set.clear()
		_uniform("wave", SWAY_WAVE)
		_uniform("rate", SWAY_RATE)
	_cel.material = _sway
	var size := Vector2(img.get_size())
	var reach := wind_reach if wind != 0.0 else 0.0
	var pad := ceilf(reach * size.y) + 1.0
	_uniform("sway", bank.texture(mask))
	_uniform("size", size)
	# ...mirrored to face left, its own right is the screen's left
	_uniform("wind", wind * flip)
	_uniform("reach", reach)
	_uniform("now", wind_t)
	# ...grown only while it blows: still, it is exactly the painting
	_cel.region_enabled = reach > 0.0
	if reach <= 0.0:
		return Vector2.ZERO
	_cel.region_rect = Rect2(-pad, -pad, size.x + 2.0 * pad, size.y + 2.0 * pad)
	return Vector2(pad, pad)


# Its wind material's uniform [param key] set to [param v], only where it changed.
func _uniform(key: String, v: Variant) -> void:
	if _sway_set.has(key) and typeof(_sway_set[key]) == typeof(v) and _sway_set[key] == v:
		return
	_sway_set[key] = v
	_sway.set_shader_parameter(key, v)


# A shadowed one's aura round cel [param c]'s outline, and its veil over the head where the bank says where that is.
func _shade(c: Dictionary, ground: Vector2) -> void:
	var img: Image = bank.images.get(String(c["image"]))
	_aura.visible = img != null
	if img != null:
		_aura.position = -ground
		_aura.set_moment(bank.outline(String(c["image"])), float(img.get_height()), shade_t)
	var head: Dictionary = c.get("head", {})
	var at: Variant = head.get("at")
	var sz := float(head.get("size", 0.0))
	if not (at is Array) or (at as Array).size() < 2 or sz <= 0.0:
		return
	var up: Variant = head.get("up")
	var way := Vector2(float(up[0]), float(up[1])).normalized() if up is Array and (up as Array).size() >= 2 else Vector2.UP
	# ...across the eyes, brow to cheek, as a hard shadow falls: the mouth and chin left in the light
	_veil.transform = Transform2D(way.angle() + PI * 0.5, Vector2(sz * 0.47, sz * 0.2), 0.0,
		Vector2(float(at[0]), float(at[1])) - ground + way * sz * 0.08)
	_veil.visible = true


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


# A black aura round a painting's outline (its own pixels), each puff swelling and pushed out from its middle as show time goes,
# and wisps rising off its top.
class _Aura extends Node2D:
	var _pts := PackedVector2Array()
	var _h := 1.0
	var _t := 0.0

	func set_moment(pts: PackedVector2Array, h: float, t: float) -> void:
		_pts = pts
		_h = h
		_t = t
		queue_redraw()

	func _draw() -> void:
		if _pts.is_empty():
			return
		var mid := Vector2.ZERO
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p: Vector2 in _pts:
			mid += p
			lo = lo.min(p)
			hi = hi.max(p)
		mid /= float(_pts.size())
		var r0 := _h * CelPuppet.AURA
		var spin := _t * CelPuppet.AURA_RATE * TAU
		for i in _pts.size():
			var ph := float(i) * 2.39996
			var r := r0 * (0.75 + 0.4 * sin(spin + ph))
			var out := (_pts[i] - mid).normalized()
			draw_circle(_pts[i] + out * r * (0.45 + 0.25 * sin(spin * 0.7 + ph * 1.3)), r, Color.BLACK)
		for j in CelPuppet.WISPS:
			var ph := float(j) / float(CelPuppet.WISPS)
			var up := fposmod(_t * CelPuppet.AURA_RATE * 0.7 + ph * 1.618, 1.0)
			var x := lerpf(lo.x, hi.x, fposmod(ph * 1.7 + 0.13 * sin(spin * 0.3 + float(j)), 1.0))
			draw_circle(Vector2(x, lo.y - up * _h * 0.14), r0 * 0.8 * (1.0 - up), Color.BLACK)

