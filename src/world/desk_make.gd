extends RefCounted
class_name DeskMake

## DeskMake - the desk itself as a prop: ONE DESK FOR EVERY SCENE AT A DESK - the Dispatch desk ([DispatchDesk], which builds what
## holds it up) and every desk format's (a letter's, an episode's, a pop-up book's, a tablet's: [DeskLook]) - its top built as a
## table's is ([Tables]: what it is made of, its color, grain, polish and wear, its boards, its edge and thickness) with its
## surfaces (a pattern inlaid in it, the relief the low light rakes), and the pad or the mat laid on it. Each a property a
## person sets on a note's Props card or Roll draws ([Roll], [constant FIELDS]); the note keeps what it set (`desk`: the Dispatch
## rows' part, a desk format's desk rows, [DeskLookPart]), and everything else is the scene's own desk: the Dispatch desk's
## defaults, a desk format's drawn from its number ([method DeskLook.of]), so an untouched desk stands as it always has.
##
## Its size, and where what stands on it lies, are the scene's: the top is told only what it is made of and how it is cut.
##
## A PROP KEPT IN THE LIBRARY MAY PLAY THE DESK INSTEAD ([PropMakes] role `desk`): any shape, its working surface its part named
## `top` ([method surface_of]) - where the pad, the book and the things stand, and what the packer fills ([method
## DeskLook.dress]).
##
## Test: tests/world/desk_make_unit.gd.

## What a desk can be told. `wood` is the top's color whatever it is made of: the key is a seed salt ([method Roll.drawn]), kept.
## The top's own fields first ([constant TOP]); then what holds it up and the pad on it, which only the Dispatch desk shows.
const FIELDS := {
	"made": {"label": "Made of", "blurb": "What the top is made of.", "type": "enum",
		"options": ["wood", "painted", "stone", "leather", "fabric"],
		"labels": {"painted": "Lacquer", "fabric": "Baize"}, "default": "wood"},
	"wood": {"label": "Color", "blurb": "The top's color: its wood's, its lacquer's, its stone's.", "type": "color",
		"default": "#2a1810",
		"roll": ["#2a1810", "#3b2414", "#5a3820", "#6e4a2a", "#8a6440", "#24160e", "#4a3a2c", "#7a3e22"]},
	"color2": {"label": "Second color", "blurb": "The grain's or the veins' color (none: the color darkened).", "type": "color",
		"default": ""},
	"grain": {"label": "Grain", "blurb": "How fine the wood's grain is.", "type": "float", "min": 0.4, "max": 4.0, "step": 0.1,
		"default": 1.4,
		"roll": [0.8, 2.4]},
	"pattern": {"label": "Figure", "blurb": "How strong the wood's figure or the stone's veins are.", "type": "float",
		"min": 0.0, "max": 1.0, "step": 0.05, "default": 0.6},
	"polish": {"label": "Polish", "blurb": "How much the top shines.", "type": "float", "min": 0.0, "max": 1.0, "step": 0.05,
		"default": 0.1,
		"roll": [0.0, 0.3]},
	"wear": {"label": "Wear", "blurb": "How worn the top is.", "type": "float", "min": 0.0, "max": 1.0, "step": 0.05,
		"default": 0.4,
		"roll": [0.1, 0.75]},
	"boards": {"label": "Boards", "blurb": "How wide its boards are (cm); 0 one slab.", "type": "float", "min": 0.0, "max": 40.0,
		"step": 1.0,
		"default": 19.0, "roll": [10.0, 32.0]},
	"boards_turn": {"label": "Boards run", "blurb": "Which way its boards run: across the desk (0) or toward the reader (90).",
		"type": "float", "min": 0.0, "max": 90.0, "step": 90.0, "default": 0.0},
	"edge": {"label": "Edge", "blurb": "How its top's edge is cut.", "type": "enum",
		"options": ["square", "eased", "bevel", "bullnose", "ogee", "bead"],
		"default": "eased", "roll": ["square", "eased", "bevel", "bullnose", "ogee", "bead"]},
	"thick": {"label": "Top", "blurb": "How thick its top is (cm).", "type": "float", "min": 2.0, "max": 8.0, "step": 0.5,
		"default": 4.5,
		"roll": [3.0, 6.5]},
	"inlay": {"label": "Inlay", "blurb": "A pattern inlaid in the top: parquetry, a chessboard, a marquetry rose.",
		"type": "enum", "options": ["none", "stripes", "checks", "diamonds", "dots", "medallion"], "default": "none"},
	"inlay_color": {"label": "Inlay color", "blurb": "The inlaid pattern's color, set into the top's own.", "type": "color",
		"default": "#c8a874"},
	"relief": {"label": "Relief",
		"blurb": "What the low light rakes across it: its own grain and seams, or a pattern raised or cut in.",
		"type": "enum", "options": ["natural", "none", "raised", "sunk"], "default": "natural"},
	"pad": {"label": "Pad", "blurb": "What lies on it under the keyboard.", "type": "enum",
		"options": ["felt", "velvet", "linen", "none"],
		"default": "felt", "roll": ["felt", "felt", "velvet", "linen", "none"]},
	"pad_color": {"label": "Pad color", "blurb": "The pad's color.", "type": "color", "default": "#2c4a33",
		"roll": ["#2c4a33", "#1f3550", "#5a2020", "#2e2e30", "#4a3a22", "#3d4a2a"]},
	"base": {"label": "Base", "blurb": "What holds it up.", "type": "enum", "options": ["pedestals", "pedestal", "legs"],
		"labels": {"pedestals": "Two pedestals", "pedestal": "A pedestal and legs", "legs": "Four legs"},
		"default": "pedestals", "roll": ["pedestals", "pedestals", "pedestal", "legs"]},
	"drawers": {"label": "Drawers", "blurb": "How many drawers a pedestal has.", "type": "int", "min": 1, "max": 5, "step": 1,
		"default": 3,
		"roll": [2, 4]},
	"handles": {"label": "Handles", "blurb": "The drawers' handles.", "type": "enum", "options": ["bar", "knob"],
		"default": "bar",
		"roll": ["bar", "knob"]},
	"metal": {"label": "Metal", "blurb": "The handles' metal.", "type": "color", "default": "#8c8f94",
		"roll": ["#8c8f94", "#b08d4a", "#3a3a3c", "#a87b5a"]},
}
## The fields of the top alone: what a desk format shows of it (what holds it up is never in its shot, and its mat is a thing of
## its own, [constant DeskLook.THINGS] `mat`).
const TOP := ["made", "wood", "color2", "grain", "pattern", "polish", "wear", "boards", "boards_turn", "edge", "thick", "inlay",
	"inlay_color", "relief"]
## The role a kept make plays the desk by ([constant PropMakes.ROLES]), and its key among a desk's makes ([method
## DeskLook.makes_of]).
const ROLE := "desk"
## The name the top's material goes by in its table ([Tables]).
const MATERIAL := "the desk"
## How large an inlaid pattern is (cm).
const INLAY_SCALE := 14.0


## Every field of a desk kept as [param spec] (`{seed, <its fields set>}`): what is set where it is; unset, drawn by its `seed`
## where it has one ([method Roll.values]), else the scene's [param own] (a desk format's drawn desk, [method DeskLook.of]) and
## past that each field's `default` (the Dispatch desk's).
static func values_of(spec: Dictionary, own := {}) -> Dictionary:
	var set := spec.duplicate(true)
	set.erase("seed")
	if typeof(spec.get("seed")) in [TYPE_INT, TYPE_FLOAT]:
		return Roll.values(FIELDS, set, int(spec["seed"]))
	var out := {}
	for k in FIELDS:
		out[k] = set[k] if set.has(k) else own.get(k, (FIELDS[k] as Dictionary).get("default"))
	return out


## [param fields] as a Props card shows the desk kept as [param spec] over [param own] ([method values_of]): each unset field's
## `default` what it is now; only [param keys] (every field where empty).
static func shown_for(spec: Dictionary, own := {}, keys: Array = []) -> Dictionary:
	var now := values_of(spec, own)
	var out := {}
	for k in FIELDS:
		if not keys.is_empty() and not k in keys:
			continue
		var row: Dictionary = (FIELDS[k] as Dictionary).duplicate()
		if not spec.has(k):
			row["default"] = now[k]
		out[k] = row
	return out


## The top of a desk of [param v] ([method values_of]) [param size] centimeters wide and deep: `{top, materials}` as [method
## Tables.sanitize] takes them - [param base] what holds it up ("none": never seen), [param look] the material's own fields a
## scene drew beyond the desk's (its rings, its clarity), kept where the desk changes none of them.
static func top_of(v: Dictionary, size: Vector2, base := "none", look := {}) -> Dictionary:
	var c := Color.html(String(v["wood"]))
	var made := String(v["made"])
	var second := String(v.get("color2", ""))
	var mat: Dictionary = look.duplicate()
	mat.merge({"kind": made, "color": "#" + c.to_html(false),
		"color2": second if not second.is_empty() else "#" + c.darkened(0.52).to_html(false),
		"polish": float(v["polish"]), "pattern": float(v["pattern"]), "grain": float(v["grain"]), "wear": float(v["wear"])},
		true)
	var top := {"shape": "rect", "size": [size.x, size.y], "thickness": float(v["thick"]), "edge": String(v["edge"]),
		"material": MATERIAL, "base": base}
	if float(v["boards"]) > 0.0:
		top["boards"] = {"width": float(v["boards"]), "turn": float(v["boards_turn"])}
	if String(v["inlay"]) != "none":
		top["pattern"] = {"kind": String(v["inlay"]), "colors": [String(v["inlay_color"]), "#" + c.to_html(false)],
			"scale": INLAY_SCALE}
	if String(v["relief"]) != "natural":
		top["relief"] = {"kind": String(v["relief"])}
	return {"top": top, "materials": {MATERIAL: Props.sanitize_material(mat, "#" + c.to_html(false))}}


## The fields a scene's drawn top ([param top] and its material [param mat], made safe: [method Props.sanitize_material]) has
## as a desk ([constant TOP]): what [method values_of] lays a note's own over.
static func own_of(top: Dictionary, mat: Dictionary) -> Dictionary:
	var b: Dictionary = top.get("boards", {}) if top.get("boards") is Dictionary else {}
	return {"made": String(mat.get("kind", "wood")), "wood": String(mat.get("color", "#2a1810")),
		"color2": String(mat.get("color2", "")), "grain": float(mat.get("grain", 1.4)),
		"pattern": float(mat.get("pattern", 0.6)), "polish": float(mat.get("polish", 0.1)), "wear": float(mat.get("wear", 0.0)),
		"boards": float(b.get("width", 0.0)), "boards_turn": float(b.get("turn", 0.0)), "edge": String(top.get("edge", "eased")),
		"thick": float(top.get("thickness", 4.5)), "inlay": "none", "inlay_color": "#c8a874", "relief": "natural"}


## The desk's top of [param v] [param size] cm built alone, for its picture and its 3D view, out of any tree: `{node, size}`.
static func made(v: Dictionary, size: Vector2, layers: Array = []) -> Dictionary:
	var t := top_of(v, size, "legs")
	var spec := Tables.sanitize(t["top"], layers, t["materials"], [])
	var built := Tables.build(spec, 1)
	var node := Node3D.new()
	node.add_child(built["node"])
	var half := size * 0.005
	return {"node": node, "size": AABB(Vector3(-half.x, 0.0, -half.y), Vector3(half.x * 2.0, Tables.HIGH + 0.06, half.y * 2.0))}


## The desk mat [param layer] (a layer of the desk's top, [method DeskLook.mat_layer]) lying on a piece of the desk of [param v]
## a little larger than it, for its picture and its 3D view, out of any tree: `{node, size}`.
static func mat_made(v: Dictionary, layer: Dictionary) -> Dictionary:
	var size := Vector2(float(layer["size"][0]), float(layer["size"][1])) + Vector2(8.0, 8.0)
	var t := top_of(v, size, "none")
	(t["top"] as Dictionary)["thickness"] = minf(float((t["top"] as Dictionary)["thickness"]), 2.0)
	var lay := layer.duplicate(true)
	lay["at"] = [0.0, 0.0]
	lay["turn"] = 0.0
	var built := Tables.build(Tables.sanitize(t["top"], [lay], t["materials"], []), 1)
	var node := Node3D.new()
	node.add_child(built["node"])
	var half := size * 0.005
	return {"node": node, "size": AABB(Vector3(-half.x, Tables.HIGH - 0.03, -half.y), Vector3(half.x * 2.0, 0.04, half.y * 2.0))}


## Where a desk make built as [param b] ([method Props.build]'s answer, fitted or not) has its working surface, its part named
## `top`: `{rect, y}` - the part's extent seen from above (x by z, meters) and the height of its upper face, in the frame the
## built node stands in. {} where it has no such part.
static func surface_of(b: Dictionary) -> Dictionary:
	var root: Node3D = b.get("node")
	var box := AABB()
	var found := false
	for s in (b.get("solids", []) as Array):
		var solid: Dictionary = s
		# (a part's name as written, or where making it safe keeps it: its `work`)
		var part: Dictionary = solid["part"]
		var work: Dictionary = part.get("work", {}) if part.get("work") is Dictionary else {}
		if String(part.get("name", work.get("name", ""))) != "top":
			continue
		var xf: Transform3D = solid["xform"]
		var n: Node = solid["holder"]
		while n != null:
			xf = (n as Node3D).transform * xf
			if n == root:
				break
			n = n.get_parent()
		var placed: AABB = xf * (solid["box"] as AABB)
		box = placed if not found else box.merge(placed)
		found = true
	if not found:
		return {}
	return {"rect": Rect2(box.position.x, box.position.z, box.size.x, box.size.z), "y": box.end.y}


static var _surfaces := {}       # a desk make's PropMakes.now_key -> its surface_of
static var _surfaces_lock := Mutex.new()


## Where the desk [param choice] (`{kept}`, [PropMakes]) has its working surface as the role builds it ([method surface_of]),
## built once for each version of it and held; {} where it cannot play the desk.
static func surface_for(choice: Dictionary) -> Dictionary:
	var key := PropMakes.now_key(choice)
	_surfaces_lock.lock()
	var got: Variant = _surfaces.get(key)
	_surfaces_lock.unlock()
	if got is Dictionary:
		return got
	var b := PropMakes.made(ROLE, choice, 0) if choice.has("kept") else {}
	var surf := surface_of(b) if not b.is_empty() else {}
	if b.get("node") is Node:
		(b["node"] as Node).free()
	_surfaces_lock.lock()
	_surfaces[key] = surf
	_surfaces_lock.unlock()
	return surf


## What the mat [param layer] on a desk of [param v] is, as a short hash: its picture's name.
static func mat_hash(v: Dictionary, layer: Dictionary) -> String:
	return ("mat " + JSON.stringify([v, layer], "", true)).sha256_text().left(16)


## A desk built by [param make] (`() -> {node, size}`, [method made]) on a worker, waited for frame by frame: its picture's and
## its 3D view's.
static func away(make: Callable) -> Dictionary:
	var out := [{}]
	var task := WorkerThreadPool.add_task(func() -> void: out[0] = make.call(), false, "a desk pictured")
	var tree := Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return out[0]


## What a desk of [param v] at [param size] is, as a short hash: its picture's name.
static func hash_of(v: Dictionary, size: Vector2) -> String:
	return ("desk " + JSON.stringify([v, size.x, size.y], "", true)).sha256_text().left(16)


## What the top of [param v] is, in a line.
static func top_line(v: Dictionary) -> String:
	var made := String((FIELDS["made"]["labels"] as Dictionary).get(String(v["made"]), String(v["made"]))).to_lower()
	var boards := "" if String(v["made"]) != "wood" else (", one slab" if float(v["boards"]) <= 0.0
		else ", %d cm boards" % roundi(float(v["boards"])))
	var inlay := "" if String(v["inlay"]) == "none" else ", %s inlaid" % String(v["inlay"])
	return "%s top%s%s" % [made, boards, inlay]


## What the desk of [param v] is, in a line: its base, its boards and its pad (the Dispatch desk's whole).
static func line_of(v: Dictionary) -> String:
	var base := String((FIELDS["base"]["labels"] as Dictionary).get(String(v["base"]), String(v["base"]))).to_lower()
	var pad := "no pad" if String(v["pad"]) == "none" else "a %s pad" % String(v["pad"])
	var boards := "one slab" if float(v["boards"]) <= 0.0 else "%d cm boards" % roundi(float(v["boards"]))
	return "%s, %s, %s" % [base, boards, pad]
