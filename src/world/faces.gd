extends RefCounted
class_name Faces

## Faces - the picture on a screen's or a printed thing's face, written as rows and one hook: its `size` in pixels, its
## `layers` (each `words`, a `picture` or a `grid` of letters: what, where, in which type face; each drawn once into a picture of
## its own), the `states` it reads by name and `drawn`, the body of the `face` hook ([constant Ornaments.HOOKS]): the color at
## each point `uv` of the face at show time `t`, composing the layers through `layer(k, uv)` (`shaders/face.gdshader`). A face
## with no `drawn` shows its layers one over another.
##
## A face is data: `data/faces/` (the kind `faces`: its rows in NAME.json, its body in NAME.hook beside them), or rows wherever
## a thing's description holds one.
##
## Use: [method why_not] says why a face is refused; [method shown] draws one under a node on [method Glass.canvas] and gives a
## [Faces.Shown], whose texture goes on a glass ([method Glass.material]) and whose show time and states its owner sets each
## frame ([method Faces.Shown.at], [method Faces.Shown.state]). Show time is handed, never the renderer's clock, so a render and a
## scrub agree. A body the renderer will not compile is told back line by line ([method compile_errors]), as an ornament's is.
## Its body may call the shapes of [constant Ornaments.HELPERS] (`shaders/hook_shapes.gdshaderinc`), not their noise.
##
## Test: tests/world/faces_unit.gd (rows and source), tests/world/faces_check.gd (pixels, a real renderer).

const SHADER := "res://shaders/face.gdshader"
## The most layers and states a face has (the shader's samplers and its `st`).
const LAYERS_MOST := 4
const STATES_MOST := 8
## Where the states are declared in the shader, and the names a state may not take: what the hook is handed already.
const STATES_MARK := "// STATES"
const TAKEN := ["uv", "s", "t", "st", "seed", "layers", "layer", "over", "layered", "own_face"]
## A layer's kinds.
const KINDS := ["words", "picture", "grid"]
## How many face shaders are kept at once, by their source.
const KEPT := 32

## A face as rows.
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "blurb": "What the face is called."},
	"blurb": {"type": "text", "blurb": "What it shows, in a sentence."},
	"size": {"type": "vec2", "required": true, "blurb": "Its picture's width and height, pixels."},
	"layers": {"type": "list", "blurb": "Its layers, the first undermost: each drawn once into a picture of its own.",
		"of": {"type": "record", "fields": {
			"kind": {"type": "choice", "options": KINDS, "required": true,
				"blurb": "Words set in a type face, a picture from a file, or a grid of letters, one a cell."},
			"text": {"type": "text", "blurb": "The words (lines apart by a new line), or the grid's rows of letters."},
			"image": {"type": "text", "blurb": "A picture's file (res:// or user://)."},
			"at": {"type": "vec2", "default": [0.0, 0.0], "blurb": "Its top left corner, a share of the face across and down."},
			"span": {"type": "vec2", "default": [1.0, 1.0], "blurb": "How much of the face it covers, a share across and down."},
			"font": {"type": "ref", "to": "fonts", "default": "typed", "blurb": "The type face its words or letters are set in."},
			"size": {"type": "number", "default": 0.0,
				"blurb": "Its letters' size, pixels: 0 for as large as its span (or a grid's cell) holds them."},
			"color": {"type": "color", "default": "#ffffff", "blurb": "Its letters' color."},
			"align": {"type": "choice", "options": ["left", "center", "right"], "default": "left",
				"blurb": "Where its words lie across its span."},
			"cells": {"type": "vec2", "default": [10.0, 1.0], "blurb": "A grid's columns and rows."}}}},
	"states": {"type": "list", "of": {"type": "key"},
		"blurb": "The thing's states its hook reads, each by its name (at most eight)."},
	"drawn": {"type": "text", "default": "", "beside": "hook",
		"blurb": "The body of its hook, `vec4 own_face(vec2 uv, float s)`: in a file, the `.hook` file beside its rows ([Data])."}}}

static var _shaders := {}
static var _lock := Mutex.new()


## A face drawn under a node: the picture to show, and what its owner sets each frame.
class Shown:
	## Its picture, the texture a glass shows.
	var canvas: SubViewport
	var material: ShaderMaterial
	## The states it reads, by name, and their values now.
	var states := PackedStringArray()
	var values := PackedFloat32Array()

	## The face's picture.
	func texture() -> Texture2D:
		return canvas.get_texture()

	## The face at show time [param t]: drawn again on the next frame.
	func at(t: float) -> void:
		material.set_shader_parameter("t", t)
		canvas.render_target_update_mode = SubViewport.UPDATE_ONCE

	## State [param name] set to [param value]; a name the face does not read is nothing.
	func state(name: String, value: float) -> void:
		var k := states.find(name)
		if k < 0 or values[k] == value:
			return
		values[k] = value
		material.set_shader_parameter("st", values)
		canvas.render_target_update_mode = SubViewport.UPDATE_ONCE


## Why face [param face] is refused ("" where it is not): its rows against [constant SCHEMA], more layers or states than it may
## have, a state named as what the hook is handed or named twice, or a body [method Ornaments.check] refuses.
static func why_not(face: Dictionary) -> String:
	var said := Schema.problems(face, SCHEMA, "face", Data.catalogs())
	if not said.is_empty():
		return said[0]
	var layers: Array = face.get("layers", [])
	if layers.size() > LAYERS_MOST:
		return "it has %d layers; a face has at most %d" % [layers.size(), LAYERS_MOST]
	var states: Array = face.get("states", [])
	if states.size() > STATES_MOST:
		return "it reads %d states; a face reads at most %d" % [states.size(), STATES_MOST]
	var seen := {}
	for st: Variant in states:
		var nm := String(st)
		if not RegEx.create_from_string("^[a-z][a-z0-9_]*$").search(nm):
			return "the state \"%s\" is no name a hook can read: small letters, digits and _" % nm
		if nm in TAKEN or seen.has(nm):
			return "the state \"%s\" is %s" % [nm, "named twice" if seen.has(nm) else "a name the hook is handed already"]
		seen[nm] = true
	var drawn := String(face.get("drawn", ""))
	if not drawn.strip_edges().is_empty():
		var why := Ornaments.check(drawn, Ornaments.FACE)
		if not why.is_empty():
			return "its hook: " + why
	return ""


## The face shader's source for face [param face]: its states declared by name, its `drawn` as the hook's body (the plain one
## where it has none).
static func source(face: Dictionary) -> String:
	var code := (load(SHADER) as Shader).code
	var decl := PackedStringArray()
	var states: Array = face.get("states", [])
	for k in mini(states.size(), STATES_MOST):
		decl.append("float %s = st[%d];" % [String(states[k]), k])
	code = code.replace(STATES_MARK, "\n\t".join(decl) if not decl.is_empty() else "")
	var drawn := String(face.get("drawn", "")).strip_edges()
	if not drawn.is_empty():
		code = code.replace(String(Ornaments.HOOKS[Ornaments.FACE]["mark"]), "\n" + drawn + "\n")
	return code


## What is wrong with face [param face] as the renderer compiles it: [method why_not]'s answer first, then each error at its line
## in the body; "" for nothing wrong (or nothing the renderer can say, in a headless process).
static func compile_errors(face: Dictionary) -> String:
	var why := why_not(face)
	if not why.is_empty():
		return why
	var drawn := String(face.get("drawn", ""))
	return Ornaments.errors_in(source(face), drawn) if not drawn.strip_edges().is_empty() else ""


## Face [param face]'s shader, compiled once a process by its source; the plain face (its layers one over another) for a face
## [method why_not] refuses.
static func shader_of(face: Dictionary) -> Shader:
	var src := source(face) if why_not(face).is_empty() else source({"states": face.get("states", [])})
	var key := src.sha256_text()
	_lock.lock()
	var sh: Shader = _shaders.get(key)
	if sh == null:
		if _shaders.size() >= KEPT:
			_shaders.clear()
		sh = Shader.new()
		sh.code = src
		_shaders[key] = sh
	_lock.unlock()
	return sh


## Face [param face] drawn under [param owner] (each layer once, then composed on every frame it is told of), [param seed] the
## thing's own number 0..1: its [Faces.Shown]. On the app's thread, as any node is made.
static func shown(owner: Node, face: Dictionary, seed := 0.0) -> Shown:
	var size := _size_of(face)
	var out := Shown.new()
	out.material = ShaderMaterial.new()
	out.material.shader = shader_of(face)
	var layers: Array = face.get("layers", [])
	var n := mini(layers.size(), LAYERS_MOST)
	for k in n:
		var vp := Glass.canvas(owner, size, _Layer.new(layers[k] as Dictionary, Vector2(size)))
		vp.transparent_bg = true
		out.material.set_shader_parameter("layer%d" % k, vp.get_texture())
	out.material.set_shader_parameter("layers", n)
	out.material.set_shader_parameter("seed", seed)
	for st: Variant in face.get("states", []):
		out.states.append(String(st))
	out.states.resize(mini(out.states.size(), STATES_MOST))
	out.values.resize(STATES_MOST)
	out.material.set_shader_parameter("st", out.values)
	var rect := ColorRect.new()
	rect.size = Vector2(size)
	rect.material = out.material
	out.canvas = Glass.canvas(owner, size, rect)
	return out


## Face [param face]'s picture size, pixels (at least one each way).
static func _size_of(face: Dictionary) -> Vector2i:
	var s: Variant = face.get("size", [256, 256])
	var v := Vector2i(256, 256)
	if s is Array and (s as Array).size() >= 2:
		v = Vector2i(int((s as Array)[0]), int((s as Array)[1]))
	return Vector2i(maxi(v.x, 1), maxi(v.y, 1))


## One layer, drawn once into its own picture: words, a picture or a grid of letters, over its span of the face.
class _Layer extends Control:
	var _row: Dictionary
	var _face: Vector2

	func _init(row: Dictionary, face: Vector2) -> void:
		_row = row
		_face = face
		size = face

	func _draw() -> void:
		var at := _vec(_row.get("at"), Vector2.ZERO) * _face
		var span := _vec(_row.get("span"), Vector2.ONE) * _face
		var color := Color.from_string(String(_row.get("color", "#ffffff")), Color.WHITE)
		var font := Fonts.face(String(_row.get("font", "typed")))
		match String(_row.get("kind", "")):
			"words":
				var lines := String(_row.get("text", "")).split("\n")
				var px := float(_row.get("size", 0.0))
				if px <= 0.0:
					px = span.y / float(maxi(lines.size(), 1)) * 0.8
				var al := HORIZONTAL_ALIGNMENT_LEFT
				match String(_row.get("align", "left")):
					"center":
						al = HORIZONTAL_ALIGNMENT_CENTER
					"right":
						al = HORIZONTAL_ALIGNMENT_RIGHT
				for i in lines.size():
					var base := at.y + float(i) * px * 1.25 + font.get_ascent(int(px))
					draw_string(font, Vector2(at.x, base), lines[i], al, span.x, int(px), color)
			"picture":
				var tex := _picture(String(_row.get("image", "")))
				if tex != null:
					draw_texture_rect(tex, Rect2(at, span), false)
			"grid":
				var cells := _vec(_row.get("cells"), Vector2(10, 1)).max(Vector2.ONE).floor()
				var cell := span / cells
				var px := float(_row.get("size", 0.0))
				if px <= 0.0:
					px = minf(cell.y * 0.8, cell.x * 1.4)
				var rows := String(_row.get("text", "")).split("\n")
				for r in mini(rows.size(), int(cells.y)):
					for c in mini(rows[r].length(), int(cells.x)):
						var ch := rows[r].substr(c, 1)
						var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
						var mid := at + cell * Vector2(float(c) + 0.5, float(r) + 0.5)
						var asc := font.get_ascent(int(px))
						var desc := font.get_descent(int(px))
						draw_string(font, Vector2(mid.x - w * 0.5, mid.y + (asc - desc) * 0.5), ch, HORIZONTAL_ALIGNMENT_LEFT, -1,
							int(px), color)

	static func _vec(v: Variant, or_else: Vector2) -> Vector2:
		if v is Array and (v as Array).size() >= 2:
			return Vector2(float((v as Array)[0]), float((v as Array)[1]))
		return or_else

	static func _picture(path: String) -> Texture2D:
		if path.begins_with("res://") and ResourceLoader.exists(path):
			return load(path) as Texture2D
		if path.begins_with("user://") and FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			return ImageTexture.create_from_image(img) if img != null else null
		return null
