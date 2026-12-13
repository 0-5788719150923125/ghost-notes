extends RefCounted
class_name DescribedDesk

## DescribedDesk - the desk itself as a prop of properties, by a recipe's `desk` row ([constant SCHEMA]): what can be told of it
## is a form's rows over a table's description ([Described], [Tables]: its top, its surfaces, the pad laid on it), what holds it
## up a role's make that takes the same properties ([PropTakes]) - each property set by a person, or drawn ([method values]). Its
## size and where its pad lies are the set's, so whatever stands on it stands where it did.
##
## Built out of any tree, in the set's space ([method build]); alone for its picture and its 3D view ([method made]).
##
## Test: tests/world/described_desk_unit.gd, tests/legacy/bespoke/desk_top_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"blurb": {"type": "text"},
	"form": {"type": "ref", "to": "forms", "default": "desk",
		"blurb": "What can be told of it ([SchemaForm] rows, [Described])."},
	"base": {"type": "ref", "to": "roles", "default": "desk_base", "blurb": "The role whose make holds it up."},
	"told": {"type": "list", "of": {"type": "key"}, "default": ["thick", "base", "drawers", "handles", "wood", "metal"],
		"blurb": "The properties its base takes as well."},
	"said": {"type": "list", "of": {"type": "key"}, "default": ["base", "made"],
		"blurb": "What says it in a line; its pad after."},
	"pad": {"type": "record", "blurb": "The pad under what is worked: where it lies, and its border.", "fields": {
		"rect": {"type": "list", "of": {"type": "number"}, "blurb": "`[x, z, width, depth]` (m)."},
		"turn": {"type": "degrees", "default": 0.0},
		"border": {"type": "number", "default": 2.6, "blurb": "How wide its border is (cm)."},
		"border_color": {"type": "color", "default": "#3b2a1c"}}}}}


## Recipe row [param row] as it is read.
static func row_of(row: Dictionary) -> Dictionary:
	return Schema.filled(row, SCHEMA)


## What can be told of it.
static func fields(row: Dictionary) -> Dictionary:
	return Data.read("forms", String(row["form"]))


## The desk kept as [param spec] (`{seed, <its fields set>}`), every field ([method Roll.own_or_drawn]).
static func values(row: Dictionary, spec: Dictionary) -> Dictionary:
	return Roll.own_or_drawn(fields(row), spec)


## The desk of [param v] in a line: what holds it up, what its top is made of, and its pad where it has one.
static func line_of(row: Dictionary, v: Dictionary) -> String:
	var keys: Array = (row["said"] as Array).duplicate()
	if _padded(v):
		keys.append("pad")
	return Described.said(fields(row), v, keys)


static func _padded(v: Dictionary) -> bool:
	return String(v.get("pad", "none")) != "none"


## Where its pad lies (x, z: m), turned by its row's `turn`; none where the row has no pad.
static func pad_rect(row: Dictionary) -> Rect2:
	var pad: Dictionary = row.get("pad", {})
	return Layout.rect(pad["rect"], {}) if pad.has("rect") else Rect2()


## The desk of [param v] ([method values]) with its top [param top] (`{w, far, near, y}`), its grain drawn from [param seed]:
## under one node, in the set's space.
static func build(row: Dictionary, top: Dictionary, v: Dictionary, seed: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Desk"
	var w := float(top["w"])
	var d := deep(top)
	var y := float(top["y"])
	var mid := Vector2(0.0, _middle(top))
	# ...its own base below, none of a table's
	var made := Described.of(fields(row), v, {"shape": "rect", "size": [w * 100.0, d * 100.0], "base": "none"})
	var layers: Array = []
	var pad := pad_rect(row)
	if _padded(v) and pad.has_area():
		var p: Dictionary = row["pad"]
		var at := pad.get_center()
		layers.append({"name": "the pad", "what": "a worn pad", "outline": "rect",
			"size": [pad.size.x * 100.0, pad.size.y * 100.0],
			"at": [(at.x - mid.x - Tables.TOP_AT.x) * 100.0, (at.y - mid.y - Tables.TOP_AT.y) * 100.0], "turn": float(p["turn"]),
			"fabric": String(v["pad"]), "pattern": {"kind": "plain", "colors": [String(v["pad_color"])]},
			"border": {"width": float(p["border"]), "inset": 0.0, "color": String(p["border_color"])}})
	var built := Tables.build(Tables.sanitize(made, layers, {}, [], PackedStringArray(), false), seed)
	var furniture: Node3D = built["node"]
	furniture.position = Vector3(mid.x - Tables.ORIGIN.x - Tables.TOP_AT.x, y, mid.y - Tables.ORIGIN.y - Tables.TOP_AT.y)
	root.add_child(furniture)
	var told := {"wide": w * 100.0, "deep": d * 100.0, "high": y * 100.0}
	for k: String in row["told"]:
		told[k] = v[k]
	var base := PropRig.new(PropMakes.made(String(row["base"]), {}, seed, told))
	base.node.position = Vector3(mid.x, 0.0, mid.y) - (base.point("middle") as Vector3)
	root.add_child(base.node)
	return root


## How deep a top is, and where its middle is toward the viewer.
static func deep(top: Dictionary) -> float:
	return snappedf(float(top["near"]) - float(top["far"]), 1e-6)


static func _middle(top: Dictionary) -> float:
	return (float(top["near"]) + float(top["far"])) * 0.5


## The desk of [param v] built alone, for its picture and its 3D view: `{node, size}` - its node out of any tree, its bounds in
## the node's own space.
static func made(row: Dictionary, top: Dictionary, v: Dictionary, seed: int) -> Dictionary:
	var w := float(top["w"])
	var d := deep(top)
	return {"node": build(row, top, v, seed), "size": AABB(Vector3(-w * 0.5, 0.0, _middle(top) - d * 0.5),
		Vector3(w, float(top["y"]) + float(v["thick"]) * 0.01, d))}
