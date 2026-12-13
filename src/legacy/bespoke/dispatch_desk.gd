extends RefCounted
class_name DispatchDesk

## DispatchDesk - the Dispatch desk's own desk, as a prop on its Props card ([DispatchProps]): the desk every scene at a desk
## shares (data/forms/desk.json: its top, its surfaces and the pad laid on it), and what holds it up here ([PropMakes]
## `desk_base`, a prop that takes the desk's properties, [PropTakes]) - each a property a person sets or Roll draws ([method
## fields]). Kept unrolled, it is the desk the hollow has always had. Its size and where its pad lies are the scene's ([constant
## DispatchSet.DESK_W], [constant DispatchSet.BLOTTER]), so whatever stands on it stands where it did.
##
## Built out of any tree, in the set's space ([method build]); built alone for its picture and its 3D view ([method made]).

## What can be told of the desk (data/forms/desk.json: its top's rows each where [Tables]' description keeps it, [Described]).
static func fields() -> Dictionary:
	return Data.read("forms", "desk")


## The desk kept as [param spec] (`{seed, <its fields set>}`), every field ([method Roll.own_or_drawn]).
static func values(spec: Dictionary) -> Dictionary:
	return Roll.own_or_drawn(fields(), spec)


## The desk of [param v] in a line: what holds it up, what its top is made of and its pad.
static func line_of(v: Dictionary) -> String:
	return Described.said(fields(), v, ["base", "made", "pad"]) if String(v["pad"]) != "none" \
		else Described.said(fields(), v, ["base", "made"])


## The desk of [param v] ([method values]), its grain drawn from [param seed]: under one node, in the set's space.
static func build(v: Dictionary, seed: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Desk"
	var w := DispatchSet.DESK_W
	var d := DispatchSet.DESK_D
	var y := DispatchSet.DESK_Y
	var mid := Vector2(0.0, (DispatchSet.NEAR + DispatchSet.FAR) * 0.5)
	# ...its own base below (`base`), none of a table's
	var top := Described.of(fields(), v, {"shape": "rect", "size": [w * 100.0, d * 100.0], "base": "none"})
	var layers: Array = []
	if String(v["pad"]) != "none":
		var pad := DispatchSet.BLOTTER
		var blot := pad.get_center()
		var pad_color := Color.html(String(v["pad_color"]))
		layers.append({"name": "the blotter", "what": "a worn blotter", "outline": "rect",
			"size": [pad.size.x * 100.0, pad.size.y * 100.0],
			"at": [(blot.x - mid.x - Tables.TOP_AT.x) * 100.0, (blot.y - mid.y - Tables.TOP_AT.y) * 100.0],
				"turn": DispatchSet.BLOTTER_TURN,
			"fabric": String(v["pad"]), "pattern": {"kind": "plain", "colors": ["#" + pad_color.to_html(false)]},
			"border": {"width": 2.6, "inset": 0.0, "color": "#3b2a1c"}})
	var spec := Tables.sanitize(top, layers, {}, [])
	var built := Tables.build(spec, seed)
	var furniture: Node3D = built["node"]
	furniture.position = Vector3(mid.x - Tables.ORIGIN.x - Tables.TOP_AT.x, y, mid.y - Tables.ORIGIN.y - Tables.TOP_AT.y)
	root.add_child(furniture)
	var told := {"wide": w * 100.0, "deep": d * 100.0, "high": y * 100.0}
	for k: String in ["thick", "base", "drawers", "handles", "wood", "metal"]:
		told[k] = v[k]
	var base := PropRig.new(PropMakes.made("desk_base", {}, seed, told))
	base.node.position = Vector3(mid.x, 0.0, mid.y) - (base.point("middle") as Vector3)
	root.add_child(base.node)
	return root


## The desk of [param v] built alone, for its picture and its 3D view: `{node, size}` - its node out of any tree, its bounds in
## the node's own space.
static func made(v: Dictionary, seed: int) -> Dictionary:
	var node := build(v, seed)
	var mid_z := (DispatchSet.NEAR + DispatchSet.FAR) * 0.5
	var box := AABB(Vector3(-DispatchSet.DESK_W * 0.5, 0.0, mid_z - DispatchSet.DESK_D * 0.5),
		Vector3(DispatchSet.DESK_W, DispatchSet.DESK_Y + float(v["thick"]) * 0.01, DispatchSet.DESK_D))
	return {"node": node, "size": box}
