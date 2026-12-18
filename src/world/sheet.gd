extends RefCounted
class_name Sheet

## Sheet - one sheet of anything thin that bends: its size, its two sides' pictures, how light falls on it ([PaperLight]: thin,
## some light through to the side turned from it) and the bend it names, turned from 0 (as it lies) to 1.
##
## A BEND IS A LAW (`data/bends/`, the kind `bends`, its shape [constant SCHEMA]): named [Formula] terms in order, as a law's
## ([Terms]), and a line of `arcs` the engine walks. Each point of the sheet lies on its line at its own distance along the
## sheet (`along` its length from its top edge, or its width from its left), so paper keeps its length whatever the terms say:
## each arc runs to the distance its `to` term says, bending as tightly as its `curl` term says (1 over its radius; above 0
## toward the face), and past the last the line runs straight on. Every term is handed `turn` (0 to 1), `across` (0 to 1 the
## other way), `wide` and `long` (the sheet's width and length, meters), `s` (the sheet's own number) and each number it
## `takes`; a term that reads `run` or `rise` (the walked point, meters from the line's start: along it as it lies, and off
## its face) is worked after the walk. The point is read back from the terms `at` and `off` (left out, `run` and `rise`):
## `((across - 0.5) * wide, off, at)` along the length, `(at, off, (across - 0.5) * long)` along the width. A bend may take up
## to eight numbers by name (each a default and a range), set by its caller on each sheet ([method state]).
##
## The renderer works the terms ([method Terms.glsl] writes them into the sheet's shader, the walk unrolled, nothing an
## author wrote reaching the compiler as text) and [method at] works the same on the processor. The sheet's facing is worked
## from the bend itself.
##
## Its face's picture lies where the caller places it ([method placed]: past its edges, its edge's color), drawn through a small
## box filter (a picture with no mipmaps keeps its thin lines in a wide shot) and tinted ([method dressed]); its back is plain
## paper unless given a picture of its own, and the writing on its face shows through it where light comes from the face's side.
##
## A PAGE of a book (made so) is a sheet whose sides' pictures may be clear at their margins (what hangs off a page shows, and the
## rest of the margin is cut away), whose two sides pass light alike ([PaperLight]'s `seen_back`), and whose letters said now are
## lit: a picture of them alone for each side ([method side]), keeping their hue whatever color the light is and shining of
## their own. A sheet may lie the other way round ([method mirrored]: its line runs from its right edge, as a book's left leaf
## does), and be cut finer where it bends most ([method cut]).
##
## Use: [method made] gives the sheet's mesh, its material bending it; [method turned] sets how far over it is each frame (show
## time is the caller's: never the renderer's clock). [method plain] is the same paper on any mesh, unbent. [method why_not] says
## why a bend is refused; [method at] where a point of a sheet is.
##
## Test: tests/world/sheet_unit.gd (rows, the walk, refusals), tests/world/sheet_check.gd (pixels, a real renderer).

## A bend as data.
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the bend is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What it does to a sheet as it turns, in a sentence."},
	"takes": {"type": "map",
		"blurb": "The numbers its terms read by name, each set on a sheet by whoever bends it (eight at most).",
		"of": {"type": "record", "fields": {
			"label": {"type": "text", "required": true, "blurb": "What the number is called on a card."},
			"blurb": {"type": "text", "blurb": "What it measures on the sheet."},
			"type": {"type": "key", "required": true, "blurb": "Its type, of data/types.json."},
			"default": {"type": "number", "required": true, "blurb": "Its value on a sheet nobody sets it on."},
			"range": {"type": "vec2", "required": true, "blurb": "The least and most it is held to."}}}},
	"along": {"type": "choice", "options": ["length", "width"], "required": true,
		"blurb": "Which way its line runs: from its top edge down its length, or from its left edge across its width."},
	"terms": {"type": "list", "required": true, "blurb": "The terms, in order, as a law's.",
		"of": {"type": "record", "fields": {
			"name": {"type": "key", "required": true, "blurb": "The term's name."},
			"formula": {"type": "text", "required": true, "blurb": "Its formula ([Formula])."}}}},
	"arcs": {"type": "list", "blurb": "The line's stretches from its start, in order; past the last it runs straight on.",
		"of": {"type": "record", "fields": {
			"to": {"type": "key",
				"blurb": "The term saying how far along the sheet it ends (meters); left out, the sheet's end."},
			"curl": {"type": "key",
				"blurb": "The term saying how tightly it bends (1 over its radius, a meter; above 0 toward its face); left out, straight."}}}}}}
## The most numbers a bend takes, and the most arcs its line has.
const TAKES_MOST := 8
const ARCS_MOST := 8
## What every term is handed, what the walk hands, and what is read back.
const HANDED := ["turn", "across", "wide", "long", "s"]
const WALKED := ["run", "rise"]
const READ := ["at", "off"]
## How finely a sheet is cut to be bent (cells each way); its facing is worked from points a 256th of it apart.
const CELLS := 64
## How much light on one side comes through to the other: paper's, and a card's.
const THROUGH := 0.45
## How many sheet shaders are kept at once, by their source.
const KEPT := 32

const _MARK := "return vec3((uv.x - 0.5) * size.x, 0.0, (uv.y - 0.5) * size.y); // OWN BEND"
const _KIND := "shader_type spatial;"
const _VERTEX_FROM := "void vertex() {"
const _VERTEX_TO := "void fragment() {"
const _SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D front : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D back : source_color, filter_linear_mipmap, repeat_disable;
uniform float has_front = 0.0;
uniform float has_back = 0.0;
uniform vec3 paper : source_color = vec3(0.93, 0.92, 0.88);
// what the face's picture is multiplied by, and where it lies: across (x, the sheet's width over the picture's), along (y), and
// how far down the sheet it begins (w, a share of the picture's length)
uniform vec3 tint : source_color = vec3(0.93, 0.92, 0.88);
uniform vec4 place = vec4(1.0, 1.0, 0.0, 0.0);
// the sheet's width and length (meters), how far over it is, its own number and the numbers its bend takes
uniform vec2 size = vec2(0.2, 0.28);
uniform float sheet_turn = 0.0;
uniform float seed = 0.0;
uniform float st[8];
// how much of the light on one side comes through to the other ([constant Sheet.THROUGH])
uniform float through = 0.45;
// -1: the sheet is bent as its mirror image, its line from its right edge
uniform float mirror = 1.0;
#ifdef PAGE
// the letters lit as they are said, alone, each side's laid as its picture is (sampled alike, or one `tap` cannot take both), and how
// much they shine of their own
uniform sampler2D front_glow : hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform sampler2D back_glow : hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform float glow = 0.2;
#endif
const float SHEEN = 0.12;
varying float seen_back;
varying float own_hue;
#include "res://shaders/terms.gdshaderinc"

// One arc of a bend's line walked: w the walk so far (run, rise, heading, how far along), to where along the arc ends, c how
// tightly it bends; the point at far along the sheet stops where it lies. Worked by its chord, never as a difference of sines
// over c: at a curl near 0 that is millimeters out in a shader's floats, and the sheet tears into columns.
vec4 arc_on(vec4 w, float far, float to, float c) {
	float go = max(min(to, far) - w.w, 0.0);
	float q = 0.5 * c * go;
	float chord = go * (abs(q) < 1e-3 ? 1.0 - q * q / 6.0 : sin(q) / q);
	return vec4(w.xy + vec2(cos(w.z + q), sin(w.z + q)) * chord, w.z + c * go, w.w + go);
}

// THE SHEET'S BEND ([method Sheet.source]): where point uv of the sheet is (meters, the sheet's own space: x across, y off its
// face, z along) at turn (0 as it lies, 1 turned), s its own number. Plain, it lies flat round its middle.
vec3 own_bend(vec2 uv, float turn, float s) {
	""" + _MARK + """
}

// ...and where it is on a sheet that may lie the other way round
vec3 bent(vec2 uv) {
	vec3 p = own_bend(vec2(mirror < 0.0 ? 1.0 - uv.x : uv.x, uv.y), sheet_turn, seed);
	return vec3(p.x * mirror, p.y, p.z);
}

// a small box filter over the pixel's footprint: a picture with no mipmaps keeps its thin lines in a wide shot
vec4 tap(sampler2D tex, vec2 uv) {
	vec2 dx = dFdx(uv) * 0.38;
	vec2 dy = dFdy(uv) * 0.38;
	vec4 c = texture(tex, uv) * 2.0;
	c += texture(tex, uv + dx + dy);
	c += texture(tex, uv + dx - dy);
	c += texture(tex, uv - dx + dy);
	c += texture(tex, uv - dx - dy);
	return c / 6.0;
}

void vertex() {
	vec2 du = vec2(0.00390625, 0.0);
	vec2 dv = vec2(0.0, 0.00390625);
	VERTEX = bent(UV);
	vec3 a = bent(UV + du) - bent(UV - du);
	vec3 b = bent(UV + dv) - bent(UV - dv);
	vec3 n = cross(b, a);
	NORMAL = dot(n, n) > 1e-20 ? normalize(n) : vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 at = vec2(0.5 + (UV.x - 0.5) * place.x, UV.y * place.y + place.w);
	vec2 behind = vec2(1.0 - UV.x, UV.y);
	vec4 face = has_front > 0.5 ? tap(front, at) * vec4(tint, 1.0) : vec4(paper, 1.0);
	vec4 rear = has_back > 0.5 ? tap(back, behind) * vec4(paper, 1.0) : vec4(paper, face.a);
	vec3 written = face.rgb;
	ALBEDO = FRONT_FACING ? face.rgb : rear.rgb;
	BACKLIGHT = ALBEDO * through;
#ifdef PAGE
	ALPHA = FRONT_FACING ? face.a : rear.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec4 near_lit = tap(front_glow, at);
	vec4 far_lit = tap(back_glow, behind);
	vec4 lit = FRONT_FACING ? near_lit : far_lit;
	// (the letters' picture holds their color times how lit they are, as the screen keeps it). A letter cooling stops shining before
	// it loses its color: half lit it is colored ink, never a letter as pale as its paper
	own_hue = lit.a;
	EMISSION = pow(lit.rgb / max(lit.a, 1e-4), vec3(2.2)) * lit.a * lit.a * glow;
	seen_back = 1.0;
#else
	// light through it from the face's side shows the writing there (its rules and ink keep some of it back)
	if (!FRONT_FACING && has_front > 0.5 && has_back < 0.5) {
		float kept = clamp(dot(written, vec3(0.3, 0.59, 0.11)) / max(dot(paper, vec3(0.3, 0.59, 0.11)), 0.01), 0.0, 1.0);
		BACKLIGHT *= mix(1.0, kept, 0.6);
	}
	seen_back = FRONT_FACING ? 0.0 : 1.0;
	own_hue = 0.0;
#endif
	ROUGHNESS = 0.92;
	SPECULAR = SHEEN;
}
""" + PaperLight.GLSL

static var _shaders := {}
static var _plans := {}
static var _lock := Mutex.new()


## Why bend [param bend] is refused ("" where it is not): its rows against [constant SCHEMA]; more numbers taken than it may
## read, one named as what its terms are handed or read back, or whose default is outside its range; a term [Terms] refuses,
## one past [constant Terms.LONGEST] characters, one reading a step before, one calling `noise`; more than
## [constant ARCS_MOST] arcs, or an arc naming no term worked before the walk.
static func why_not(bend: Dictionary) -> String:
	return String(_plan(bend)["error"])


## [method why_not]'s rows: the schema and the numbers taken.
static func _rows_wrong(bend: Dictionary) -> String:
	var said := Schema.problems(bend, SCHEMA, "bend")
	if not said.is_empty():
		return said[0]
	var takes: Dictionary = bend.get("takes", {})
	if takes.size() > TAKES_MOST:
		return "it takes %d numbers; a bend takes at most %d" % [takes.size(), TAKES_MOST]
	for k: Variant in takes:
		var nm := String(k)
		if not RegEx.create_from_string("^[a-z][a-z0-9_]*$").search(nm):
			return "the number \"%s\" is no name a term can read: small letters, digits and _" % nm
		if nm in HANDED or nm in WALKED or nm in READ:
			return "the number \"%s\" is a name its terms are handed or read back already" % nm
		var row: Dictionary = takes[k]
		var r: Array = row["range"]
		if float(row["default"]) < float(r[0]) or float(row["default"]) > float(r[1]):
			return "the number \"%s\" defaults to %s, outside its range %s to %s" % [nm, str(row["default"]), str(r[0]),
				str(r[1])]
	return ""


## The names bend [param bend] takes, in its order (each its slot of the shader's `st`).
static func names_of(bend: Dictionary) -> Array:
	return (bend.get("takes", {}) as Dictionary).keys()


## Bend [param bend] checked and compiled, once a process: `{error, slots, early, late, arcs, at, off}` - `error`
## [method why_not]'s answer, `slots` every name handed and
## every term in one order, `early` the terms worked before the walk and `late` after ([method Terms.compile]'s code), `arcs`
## each `[to, curl]` as a slot (-1: the sheet's end, or straight), `at` and `off` the slots read back; `early_run` and
## `late_run` the terms made fast ([method Terms.fast]), `defaults` the numbers it takes as nobody sets them.
static func _plan(bend: Dictionary) -> Dictionary:
	var key := hash(bend)
	_lock.lock()
	var got: Variant = _plans.get(key)
	_lock.unlock()
	if got != null:
		return got
	var made := _planned(bend)
	_lock.lock()
	if _plans.size() >= KEPT * 4:
		_plans.clear()
	_plans[key] = made
	_lock.unlock()
	return made


static func _planned(bend: Dictionary) -> Dictionary:
	var out := {"error": _rows_wrong(bend), "slots": PackedStringArray(), "early": [], "late": [], "arcs": [], "at": -1,
		"off": -1}
	if not String(out["error"]).is_empty():
		return out
	var names := PackedStringArray(HANDED)
	for k: Variant in bend.get("takes", {}):
		names.append(String(k))
	names.append_array(PackedStringArray(WALKED))
	var rows: Array = bend.get("terms", [])
	var terms: Array = []
	for row: Variant in rows:
		var nm := String((row as Dictionary).get("name", ""))
		var text := String((row as Dictionary).get("formula", ""))
		if text.length() > Terms.LONGEST:
			out["error"] = "the term \"%s\" runs past %d characters: a longer one is a term waiting for a name" % [nm,
				Terms.LONGEST]
			return out
		terms.append([nm, text])
	var made := Terms.compile(terms, names)
	if not bool(made["ok"]):
		out["error"] = String(made["error"])
		return out
	if bool(made["stepped"]):
		out["error"] = "a bend is worked at one moment: no term reads a step before (was_)"
		return out
	var late := {"run": true, "rise": true}
	var slots := names.duplicate()
	for k in terms.size():
		var term: Array = made["code"][k]
		slots.append(String(term[0]))
		var steps: Array = term[1]
		for step: Array in steps:
			if int(step[0]) == Formula.CALL and String(step[1]) in ["noise", "noise2", "patch"]:
				out["error"] = "the term \"%s\" calls %s, which a shader cannot work as a law does" % [term[0], step[1]]
				return out
		var reads := Formula.names_in(String(terms[k][1]))
		var after := false
		for r: String in reads:
			after = after or late.has(r)
		if after:
			late[String(term[0])] = true
			(out["late"] as Array).append(term)
		else:
			(out["early"] as Array).append(term)
	var arcs: Array = bend.get("arcs", [])
	if arcs.size() > ARCS_MOST:
		out["error"] = "its line has %d arcs; a bend's has at most %d" % [arcs.size(), ARCS_MOST]
		return out
	for k in arcs.size():
		var pair := []
		for f: String in ["to", "curl"]:
			var nm := String((arcs[k] as Dictionary).get(f, ""))
			var at := slots.find(nm) if not nm.is_empty() else -1
			if not nm.is_empty() and (at < 0 or late.has(nm)):
				out["error"] = "arc %d's %s names \"%s\", %s" \
					% [k + 1, f, nm, "which reads where the walk is: a term worked after it"
					if late.has(nm) else "which is no term or name of the bend"]
				return out
			pair.append(at)
		(out["arcs"] as Array).append(pair)
	out["slots"] = slots
	out["early_run"] = Terms.fast(out["early"], slots)
	out["late_run"] = Terms.fast(out["late"], slots)
	out["defaults"] = Terms.taken(bend.get("takes", {}), {})
	out["at"] = slots.find("at") if slots.find("at") >= 0 else slots.find("run")
	out["off"] = slots.find("off") if slots.find("off") >= 0 else slots.find("rise")
	return out


## The sheet shader's source with bend [param bend] written in (the flat one for {}), a book's page's where [param page]: its
## handed names and numbers as locals, its terms ([method Terms.glsl]), its walk unrolled one [code]arc_on[/code] an arc, and the
## point it reads back.
static func source(bend: Dictionary, page := false) -> String:
	var whole := _SHADER.replace(_KIND, _KIND + "\n#define PAGE") if page else _SHADER
	if bend.is_empty() or not why_not(bend).is_empty():
		return whole
	var plan := _plan(bend)
	var slots: PackedStringArray = plan["slots"]
	var length := String(bend["along"]) == "length"
	var lines := PackedStringArray()
	var local := {}
	var handed := {"turn": "turn", "across": "uv.x" if length else "uv.y", "wide": "size.x", "long": "size.y", "s": "s"}
	var names := names_of(bend)
	for k in slots.size():
		var nm := slots[k]
		if handed.has(nm):
			lines.append("float s%d = %s;" % [k, handed[nm]])
		elif names.has(nm):
			lines.append("float s%d = st[%d];" % [k, names.find(nm)])
		else:
			continue
		local[k] = true
	var early := Terms.glsl(plan["early"], slots, local)
	lines.append_array(early["lines"])
	for term: Array in plan["early"]:
		local[slots.find(String(term[0]))] = true
	lines.append("vec4 w = vec4(0.0);")
	lines.append("float far = %s;" % ("uv.y * size.y" if length else "uv.x * size.x"))
	for pair: Array in plan["arcs"]:
		lines.append("w = arc_on(w, far, %s, %s);" % ["s%d" % pair[0] if int(pair[0]) >= 0 else "1e9",
			"s%d" % pair[1] if int(pair[1]) >= 0 else "0.0"])
	lines.append("w = arc_on(w, far, 1e9, 0.0);")
	var run := slots.find("run")
	var rise := slots.find("rise")
	lines.append("float s%d = w.x;" % run)
	lines.append("float s%d = w.y;" % rise)
	local[run] = true
	local[rise] = true
	var late := Terms.glsl(plan["late"], slots, local)
	lines.append_array(late["lines"])
	var across := "s%d" % slots.find("across")
	var at := "s%d" % int(plan["at"])
	var off := "s%d" % int(plan["off"])
	lines.append("return vec3((%s - 0.5) * s%d, %s, %s);" % [across, slots.find("wide"), off, at] if length
		else "return vec3(%s, %s, (%s - 0.5) * s%d);" % [at, off, across, slots.find("long")])
	return whole.replace(_MARK, "\n\t".join(lines))


## Where point [param uv] of a sheet [param size] meters (width, length) bent by [param bend] lies at [param turn], in the
## sheet's own space (meters: x across, y off its face, z along), its numbers [param given] by name (the rest their defaults),
## [param s] its own number: what the renderer draws there. Flat round its middle for {} or a bend [method why_not] refuses.
static func at(bend: Dictionary, uv: Vector2, turn: float, size: Vector2, given := {}, s := 0.0) -> Vector3:
	var flat := Vector3((uv.x - 0.5) * size.x, 0.0, (uv.y - 0.5) * size.y)
	if bend.is_empty() or not why_not(bend).is_empty():
		return flat
	var plan := _plan(bend)
	var slots: PackedStringArray = plan["slots"]
	var length := String(bend["along"]) == "length"
	var v := PackedFloat64Array()
	v.resize(slots.size())
	var across := uv.x if length else uv.y
	v[0] = turn
	v[1] = across
	v[2] = size.x
	v[3] = size.y
	v[4] = s
	var nums: Dictionary = plan["defaults"] if given.is_empty() else Terms.taken(bend.get("takes", {}), given)
	for k: Variant in nums:
		v[slots.find(String(k))] = float(nums[k])
	v = (plan["early_run"] as GDScript).call(&"run", v)
	var far := uv.y * size.y if length else uv.x * size.x
	var w := Vector4.ZERO
	for pair: Array in plan["arcs"]:
		w = arc_on(w, far, v[int(pair[0])] if int(pair[0]) >= 0 else 1e9, v[int(pair[1])] if int(pair[1]) >= 0 else 0.0)
	w = arc_on(w, far, 1e9, 0.0)
	v[slots.find("run")] = w.x
	v[slots.find("rise")] = w.y
	v = (plan["late_run"] as GDScript).call(&"run", v)
	var a := v[int(plan["at"])]
	var o := v[int(plan["off"])]
	return Vector3((across - 0.5) * size.x, o, a) if length else Vector3(a, o, (across - 0.5) * size.y)


## One arc of a bend's line walked, as the shader's `arc_on`: [param w] the walk so far (run, rise, heading, how far along),
## [param to] where along the arc ends, [param c] how tightly it bends; the point at [param far] along stops where it lies.
static func arc_on(w: Vector4, far: float, to: float, c: float) -> Vector4:
	var go := maxf(minf(to, far) - w.w, 0.0)
	var q := 0.5 * c * go
	var d := Vector2.from_angle(w.z + q) * go * (1.0 - q * q / 6.0 if absf(q) < 1e-3 else sin(q) / q)
	return Vector4(w.x + d.x, w.y + d.y, w.z + c * go, w.w + go)


## The shader bending a sheet by [param bend] (the flat one for {} or a bend [method why_not] refuses), compiled once a process.
static func shader_of(bend: Dictionary, page := false) -> Shader:
	var src := source(bend, page)
	var key := src.sha256_text()
	_lock.lock()
	var sh: Shader = _shaders.get(key)
	if sh == null:
		if _shaders.size() >= KEPT:
			_shaders.clear()
		sh = LooksSeen.shader_of(src)
		_shaders[key] = sh
	_lock.unlock()
	return sh


## A sheet [param size] meters (width, length) bent by [param bend] (a bend's rows: {} for flat), its face [param front] and its
## back [param back] (null: plain paper in [param paper]), passing [param through] of the light to its other side, [param seed]
## its own number, a book's page where [param page]: its mesh, lying as at turn 0.
static func made(size: Vector2, bend: Dictionary, front: Texture2D = null, back: Texture2D = null,
		paper := Color(0.93, 0.92, 0.88), through := THROUGH, seed := 0.0, page := false) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.subdivide_width = CELLS
	mesh.subdivide_depth = CELLS
	var m := ShaderMaterial.new()
	m.shader = shader_of(bend, page)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("paper", paper)
	m.set_shader_parameter("tint", paper)
	var takes: Dictionary = bend.get("takes", {}) if why_not(bend).is_empty() else {}
	var st := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
	var set := Terms.taken(takes, {})
	var held := {}
	for k: Variant in takes:
		var at := held.size()
		st[at] = float(set[String(k)])
		held[String(k)] = Vector3(at, float(takes[k]["range"][0]), float(takes[k]["range"][1]))
	m.set_shader_parameter("st", st)
	m.set_shader_parameter("through", through)
	m.set_shader_parameter("seed", seed)
	m.set_shader_parameter("has_front", 1.0 if front != null else 0.0)
	m.set_shader_parameter("has_back", 1.0 if back != null else 0.0)
	if front != null:
		m.set_shader_parameter("front", front)
	if back != null:
		m.set_shader_parameter("back", back)
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = m
	out.set_meta("sheet_takes", held)
	_fit_box(out, size)
	return out


## Sheet [param sheet] ([method made]) cut [param size] meters (width, length) instead.
static func resized(sheet: MeshInstance3D, size: Vector2) -> void:
	if sheet.mesh is PlaneMesh:
		(sheet.mesh as PlaneMesh).size = size
	(sheet.material_override as ShaderMaterial).set_shader_parameter("size", size)
	_fit_box(sheet, size)


## (Bent anywhere within its own reach of its middle: the box the renderer culls by holds every turn.)
static func _fit_box(sheet: MeshInstance3D, size: Vector2) -> void:
	var r := size.length()
	sheet.custom_aabb = AABB(Vector3(-r, -r, -r), Vector3(2.0 * r, 2.0 * r, 2.0 * r))


## Sheet [param sheet] cut at [param across] (shares of its width from the edge its line starts at, 0 to 1 in order) and into
## [param along] strips down its length, in place of the even grid it is made with: finer where it bends most.
static func cut(sheet: MeshInstance3D, across: PackedFloat32Array, along: int) -> void:
	var m := sheet.material_override as ShaderMaterial
	var size: Vector2 = m.get_shader_parameter("size")
	var us := across.duplicate()
	if is_mirrored(sheet):
		us.reverse()
		for i in us.size():
			us[i] = 1.0 - us[i]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for r in along + 1:
		var k := float(r) / float(along)
		for u in us:
			v.append(Vector3((u - 0.5) * size.x, 0.0, (k - 0.5) * size.y))
			uv.append(Vector2(u, k))
	for r in along:
		for c in us.size() - 1:
			var a := r * us.size() + c
			var b := a + us.size()
			idx.append_array([a, a + 1, b, a + 1, b + 1, b])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	sheet.mesh = mesh


## Sheet [param sheet] bent as its mirror image: its line runs from its right edge, its pictures read as they did.
static func mirrored(sheet: MeshInstance3D) -> void:
	(sheet.material_override as ShaderMaterial).set_shader_parameter("mirror", -1.0)


static func is_mirrored(sheet: MeshInstance3D) -> bool:
	var m: Variant = (sheet.material_override as ShaderMaterial).get_shader_parameter("mirror")
	return m != null and float(m) < 0.0


## The face of page [param sheet] ([method made] with `page`), or its back where [param behind], showing [param picture] (null:
## plain paper) and over it the letters lit there ([param lit]: theirs alone, clear everywhere else), shining [param glow] of
## their own.
static func side(sheet: MeshInstance3D, behind: bool, picture: Texture2D, lit: Texture2D, glow: float) -> void:
	var nm := "back" if behind else "front"
	var m := sheet.material_override as ShaderMaterial
	m.set_shader_parameter("has_" + nm, 1.0 if picture != null else 0.0)
	m.set_shader_parameter(nm, picture)
	m.set_shader_parameter(nm + "_glow", lit)
	m.set_shader_parameter("glow", glow)


## Sheet [param sheet]'s number [param name] (one its bend takes) set to [param value], held to its range; a name it does not
## take is nothing.
static func state(sheet: MeshInstance3D, name: String, value: float) -> void:
	states(sheet, {name: value})


## ...and several at once, [param given] by name.
static func states(sheet: MeshInstance3D, given: Dictionary) -> void:
	var held: Dictionary = sheet.get_meta("sheet_takes", {})
	var m := sheet.material_override as ShaderMaterial
	var st: PackedFloat32Array = m.get_shader_parameter("st")
	for k: Variant in given:
		if held.has(k):
			var at: Vector3 = held[k]
			st[int(at.x)] = clampf(float(given[k]), at.y, at.z)
	m.set_shader_parameter("st", st)


## Sheet [param sheet]'s face picture placed on it ([param place]: across, as the sheet's width over the picture's; along; unused;
## how far down the sheet it begins, a share of the picture's length), [constant Vector4] (1, 1, 0, 0) where it fills it.
static func placed(sheet: MeshInstance3D, place: Vector4) -> void:
	(sheet.material_override as ShaderMaterial).set_shader_parameter("place", place)


## A sheet's material [param material] ([method made]'s, or [method plain]) in [param paper] (its back, and its face where it has
## no picture), its face's picture multiplied by [param tint], and the picture [param front] (null: kept as it is).
static func dressed(material: ShaderMaterial, paper: Color, tint: Color, front: Texture2D = null) -> void:
	material.set_shader_parameter("paper", paper)
	material.set_shader_parameter("tint", tint)
	if front != null:
		material.set_shader_parameter("front", front)
		material.set_shader_parameter("has_front", 1.0)


## The sheet's paper on any mesh, unbent (a stack of pages a make stands): plain [param paper], lit as a sheet is.
static func plain(paper := Color(0.93, 0.92, 0.88), through := THROUGH) -> ShaderMaterial:
	var src := _SHADER
	var a := src.find(_VERTEX_FROM)
	var b := src.find(_VERTEX_TO)
	src = src.substr(0, a) + src.substr(b)
	var key := src.sha256_text()
	_lock.lock()
	var sh: Shader = _shaders.get(key)
	if sh == null:
		sh = LooksSeen.shader_of(src)
		_shaders[key] = sh
	_lock.unlock()
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("paper", paper)
	m.set_shader_parameter("tint", paper)
	m.set_shader_parameter("through", through)
	return m


## Sheet [param sheet] ([method made]) turned [param turn] of the way over (0 to 1).
static func turned(sheet: MeshInstance3D, turn: float) -> void:
	(sheet.material_override as ShaderMaterial).set_shader_parameter("sheet_turn", clampf(turn, 0.0, 1.0))
