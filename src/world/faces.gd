extends RefCounted
class_name Faces

## Faces - the picture on a screen's or a printed thing's face, written as rows and one hook: its `size` in pixels, its `layers`
## (each `words`, a `picture`, a `grid` of letters, `shapes` drawn from rows of their own ([FaceShapes]), or a `print`, a card's
## face ([PrintedCard]): what, where, in which type face; each drawn into a picture of its own), the `states` it reads by name and
## `drawn`, the body of the `face` hook ([constant Ornaments.HOOKS]): the color at each point `uv` of the face at show time `t`,
## composing the layers through `layer(k, uv)` (`shaders/face.gdshader`). A face with no `drawn` shows its layers one over
## another; one layer alone is the picture itself.
##
## A face is data: `data/faces/` (the kind `faces`: its rows in NAME.json, its body in NAME.hook beside them), or rows wherever
## a thing's description holds one.
##
## Use: [method why_not] says why a face is refused; [method shown] draws one under a node on [method Glass.canvas] and gives a
## [Faces.Shown], whose texture goes on a glass ([method Glass.material]) and whose show time and states its owner sets each frame
## ([method Faces.Shown.at], [method Faces.Shown.state]), and what its shapes take ([method Faces.Shown.fill]). Show time is
## handed, never the renderer's clock, so a render and a scrub agree. A body the renderer will not compile is told back line by
## line ([method compile_errors]), as an ornament's is. Its body may call the shapes of [constant Ornaments.HELPERS]
## (`shaders/hook_shapes.gdshaderinc`), not their noise.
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
const KINDS := ["words", "picture", "grid", "shapes", "print"]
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
				"blurb": "Words set in a type face, a picture from a file, a grid of letters, one a cell, shapes drawn from rows, or a card's printed face."},
			"of": {"type": "key", "default": "card", "blurb": "A print: how it is printed (data/prints/)..."},
			"look": {"type": "data", "blurb": "...in which look: its `frame`, `palette`, `lettering`..."},
			"says": {"type": "data", "blurb": "...and what is printed on it: a name, a numeral, a `booklet`."},
			"back": {"type": "toggle", "default": false, "blurb": "It is the card's back."},
			"details": {"type": "toggle", "default": false, "blurb": "Its facts are printed on its front."},
			"text": {"type": "text", "blurb": "The words (lines apart by a new line), or the grid's rows of letters."},
			"image": {"type": "text", "blurb": "A picture's file (res:// or user://): a picture's own, or a print's."},
			"at": {"type": "vec2", "default": [0.0, 0.0], "blurb": "Its top left corner, a share of the face across and down."},
			"span": {"type": "vec2", "default": [1.0, 1.0], "blurb": "How much of the face it covers, a share across and down."},
			"font": {"type": "ref", "to": "fonts", "default": "typed", "blurb": "The type face its words or letters are set in."},
			"size": {"type": "number", "default": 0.0,
				"blurb": "Its letters' size, pixels: 0 for as large as its span (or a grid's cell) holds them."},
			"color": {"type": "color", "default": "#ffffff", "blurb": "Its letters' color."},
			"align": {"type": "choice", "options": ["left", "center", "right"], "default": "left",
				"blurb": "Where its words lie across its span."},
			"cells": {"type": "vec2", "default": [10.0, 1.0], "blurb": "A grid's columns and rows."},
			"crisp": {"type": "toggle", "default": false, "blurb": "Whether a picture its shapes take keeps its pixels square."},
			"unit": {"type": "number", "default": 1.0, "blurb": "How many pixels one unit of its shapes' numbers is."},
			"takes": {"type": "map", "of": {"blurb": "What it holds until filled."},
				"blurb": "What its shapes are filled with by the face's owner: a number, a text, or a list, by name."},
			"terms": {"type": "list", "of": {"type": "list", "of": {"type": "text"}},
				"blurb": "Terms all its shapes may read, `[name, formula]` in order."},
			"shapes": {"type": "list", "of": FaceShapes.ROW, "blurb": "Its shapes, the first undermost."}}}},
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
	## Its hook's (null for one layer alone, which is its own picture).
	var material: ShaderMaterial = null
	var _layers: Array[_Layer] = []
	var _canvases: Array[SubViewport] = []
	## The states it reads, by name, and their values now.
	var states := PackedStringArray()
	var values := PackedFloat32Array()

	## The card's face a `print` draws (its first), null where none does.
	var printed: PrintedCard.Face = null

	## Its print shows [param art], drawn again where that is another picture: whether it is.
	func shows(art: Texture2D) -> bool:
		if art == null or printed == null or printed.art == art:
			return false
		printed.art = art
		printed.queue_redraw()
		again()
		return true

	## The face's picture.
	func texture() -> Texture2D:
		return canvas.get_texture()

	## The face at show time [param t]: drawn again on the next frame.
	func at(t: float) -> void:
		if material == null:
			return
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

	## What its shapes take now, by name ([FaceShapes]): drawn again only where that changed.
	func fill(what: Dictionary) -> void:
		for k in _layers.size():
			if _layers[k].shapes != null and _layers[k].shapes.fill(what):
				_layers[k].queue_redraw()
				_canvases[k].render_target_update_mode = SubViewport.UPDATE_ONCE
				canvas.render_target_update_mode = SubViewport.UPDATE_ONCE

	## What its shapes take by [param name] now (null for a name none of them takes).
	func holds(name: String) -> Variant:
		for l in _layers:
			if l.shapes != null and l.shapes.has(name):
				return l.shapes.held(name)
		return null

	## Its pictures drawn again: for a picture its shapes take whose pixels changed.
	func again() -> void:
		for vp: SubViewport in _canvases + [canvas]:
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Why face [param face] is refused ("" where it is not): its rows against [constant SCHEMA], more layers or states than it may
## have, a state named as what the hook is handed or named twice, or a body [method Ornaments.check] refuses.
static func why_not(face: Dictionary) -> String:
	var said := Schema.problems(face, SCHEMA, "face", Data.catalogs())
	if not said.is_empty():
		return said[0]
	var layers: Array = face.get("layers", [])
	if layers.size() > LAYERS_MOST:
		return "it has %d layers; a face has at most %d" % [layers.size(), LAYERS_MOST]
	for k in layers.size():
		if String((layers[k] as Dictionary)["kind"]) == "shapes":
			var of_it := FaceShapes.why_not(layers[k])
			if not of_it.is_empty():
				return "its layer %d, %s" % [k + 1, of_it]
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
	var layers: Array = face.get("layers", [])
	var n := mini(layers.size(), LAYERS_MOST)
	for k in n:
		var layer := _Layer.new(layers[k] as Dictionary, Vector2(size), seed)
		var vp := Glass.canvas(owner, size, layer)
		vp.transparent_bg = true
		out._layers.append(layer)
		if out.printed == null:
			out.printed = layer.printed
		out._canvases.append(vp)
	if n == 1 and String(face.get("drawn", "")).strip_edges().is_empty():
		out.canvas = out._canvases[0]
		return out
	out.material = ShaderMaterial.new()
	out.material.shader = shader_of(face)
	for k in n:
		out.material.set_shader_parameter("layer%d" % k, out._canvases[k].get_texture())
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


## A card's face drawn under [param owner], [param printing]'s, its picture its own size: what is on it is set on its [member
## Shown.printed] before its first frame.
static func printed_by(owner: Node, printing: PrintedCard, back := false, seed := 0) -> Shown:
	var out := Shown.new()
	out.printed = _print(printing, back, seed)
	out.canvas = PrintedCard.viewport(owner, out.printed, printing.px)
	return out


static func _print(printing: PrintedCard, back: bool, seed: int) -> PrintedCard.Face:
	var f := PrintedCard.Face.new()
	f.printing = printing
	f.back = back
	f.seed = seed
	return f


## Face [param face]'s picture size, pixels (at least one each way).
static func _size_of(face: Dictionary) -> Vector2i:
	var s: Variant = face.get("size", [256, 256])
	var v := Vector2i(256, 256)
	if s is Array and (s as Array).size() >= 2:
		v = Vector2i(int((s as Array)[0]), int((s as Array)[1]))
	return Vector2i(maxi(v.x, 1), maxi(v.y, 1))


## One layer, drawn into its own picture: words, a picture or a grid of letters over its span of the face, or its shapes.
class _Layer extends Control:
	var shapes: FaceShapes = null
	var printed: PrintedCard.Face = null
	var _row: Dictionary
	var _face: Vector2

	func _init(row: Dictionary, face: Vector2, seed: float) -> void:
		_row = row
		_face = face
		size = face
		if String(row.get("kind", "")) == "shapes":
			shapes = FaceShapes.of(row, face, roundi(seed * 65536.0))
			texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			if bool(row.get("crisp", false)):
				texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if String(row.get("kind", "")) == "print":
			var span := _vec(row.get("span"), Vector2.ONE) * face
			var look: Variant = row.get("look")
			printed = Faces._print(PrintedCard.new(PrintedCard.row_of(String(row.get("of", "card"))), look if look is Dictionary
				else {}, span),
				bool(row.get("back", false)), roundi(seed * 65536.0))
			printed.card = row["says"] if row.get("says") is Dictionary else {}
			printed.details = bool(row.get("details", false))
			printed.art = _picture(String(row.get("image", "")))
			printed.position = _vec(row.get("at"), Vector2.ZERO) * face
			printed.scale = span / Vector2(printed.printing.px)
			add_child(printed)

	func _draw() -> void:
		var at := _vec(_row.get("at"), Vector2.ZERO) * _face
		var span := _vec(_row.get("span"), Vector2.ONE) * _face
		var color := Color.from_string(String(_row.get("color", "#ffffff")), Color.WHITE)
		var font := Fonts.face(String(_row.get("font", "typed")))
		match String(_row.get("kind", "")):
			"shapes":
				shapes.draw(self)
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
