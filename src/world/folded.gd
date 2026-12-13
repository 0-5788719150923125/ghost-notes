extends RefCounted
class_name Folded

## Folded - a thing written lying open, laid shut: one half turned over onto the other about the edge between them - a book, a
## compact, a hinged box, a folding case. What folds is said by its parts' names, in a row ([constant ROW]) a role carries
## ([constant PropMakes.ROLES]' `folds`), so any make with those parts shuts, refined or kept. Pure data, in and out: what is shut
## is built as any prop is ([Props]), and can be one of a stack ([Stacked]).
##
## The half that turns lies left (-x) of the half that stays; whatever else of the thing lies left of the edge goes with it. Their
## fillings (a book's blocks of pages, a compact's powder and glass) come to lie one on the other, as thick as asked. A `spine`, a
## strip lying between the halves, stands up across their edges.
##
## Test: tests/world/folded_unit.gd.

## What names the parts: the half that `stays` and the half that `turns`, each a box at the thing's top level; `fills`, what each
## carries (boxes too); and the `spine` between them, where it has one.
const ROW := {"stays": "", "turns": "", "fills": [], "spine": ""}


## Whether [param thing] (as written) folds as [param row] says: each part it names a box at its top level.
static func folds(thing: Dictionary, row: Dictionary) -> bool:
	return not _measured(_parts_of(thing), row).is_empty()


## [param thing] (as written) laid shut as [param row] says, its fillings [param thicker] times as thick: a thing as written, of
## two groups (what stayed and what turned), its foot's middle at its origin; {} where it does not fold.
static func shut(thing: Dictionary, row: Dictionary, thicker := 1.0) -> Dictionary:
	var parts := _parts_of(thing)
	var m := _measured(parts, row)
	if m.is_empty():
		return {}
	var edge := Vector3(float(m["edge"]), float(m["top"]) + float(m["filled"]) * thicker * 0.5, 0.0)
	var half := Basis(Vector3.BACK, PI)
	var tall := (edge.y - float(m["bottom"])) * 2.0
	var stayed: Array = []
	var turned: Array = []
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var q: Dictionary = (p as Dictionary).duplicate(true)
		var nm := String(q.get("name", ""))
		var size := vec(q.get("size"))
		if nm in (row["fills"] as Array):
			q["size"] = [size.x, size.y * thicker, size.z]
		if nm == String(row.get("spine", "")) and not nm.is_empty() and size.length() > 0.0:
			var z := vec(q.get("at")).z
			q["size"] = [tall, size.y, size.z]
			q["at"] = [0.0, 0.0, 0.0]
			stayed.append({"parts": [q], "at": [edge.x, float(m["bottom"]) + tall * 0.5, z], "turn": [0.0, 0.0, 90.0]})
			continue
		(turned if vec(q.get("at")).x < edge.x else stayed).append(q)
	var stand := Transform3D(Basis.IDENTITY, -(m["middle"] as Vector3))
	var out: Array = []
	for group: Array in [[stayed, stand], [turned, stand * Transform3D(half, edge - half * edge)]]:
		if not (group[0] as Array).is_empty():
			out.append(placed({"parts": group[0]}, group[1]))
	var shut_thing := thing.duplicate()
	shut_thing["parts"] = out
	return shut_thing


## How high [param thing] lies shut, centimeters at its own size: x what its halves take, y what its fillings take as thick as
## they are written, so [param thicker] times as thick it is `x + y * thicker`; zero where it does not fold.
static func high(thing: Dictionary, row: Dictionary) -> Vector2:
	var m := _measured(_parts_of(thing), row)
	return Vector2((float(m["top"]) - float(m["bottom"])) * 2.0, float(m["filled"])) if not m.is_empty() else Vector2.ZERO


## How deep [param thing] is (centimeters, the half that stays); 0 where it does not fold.
static func depth(thing: Dictionary, row: Dictionary) -> float:
	return float(_measured(_parts_of(thing), row).get("depth", 0.0))


## Group [param g] (as written) placed by [param xf] over where it stands in its own right: its turn, its size and its place.
static func placed(g: Dictionary, xf: Transform3D) -> Dictionary:
	var turn := vec(g.get("turn"))
	var stood := xf * Transform3D(Basis.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), deg_to_rad(turn.z))) \
		* Basis.from_scale(Vector3.ONE * float(g.get("scale", 1.0))), vec(g.get("at")))
	var k := stood.basis.get_scale().x
	var e := stood.basis.scaled(Vector3.ONE / k).orthonormalized().get_euler()
	var out := g.duplicate()
	out["at"] = [stood.origin.x, stood.origin.y, stood.origin.z]
	out["turn"] = [rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)]
	out["scale"] = k
	return out


## [param v] as written (`[x, y, z]`) or made safe (a Vector3); zero for anything else.
static func vec(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.ZERO


static func _parts_of(thing: Dictionary) -> Array:
	return thing.get("parts", []) if thing.get("parts") is Array else []


## What folding [param parts] needs to know, in centimeters: the `edge` it turns about (x), the halves' `bottom` and `top`, how
## thick both fillings are (`filled`), how `depth` the half that stays is, and the `middle` of its foot; {} where a part is
## missing.
static func _measured(parts: Array, row: Dictionary) -> Dictionary:
	var wanted: Array = [row["stays"], row["turns"]] + (row["fills"] as Array)
	var named := {}
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var nm := String((p as Dictionary).get("name", ""))
		if nm in wanted and not named.has(nm) and String((p as Dictionary).get("shape", "")) == "box" \
				and vec((p as Dictionary).get("size")).length() > 0.0:
			named[nm] = p
	if named.size() < wanted.size():
		return {}
	var at := vec((named[row["stays"]] as Dictionary).get("at"))
	var size := vec((named[row["stays"]] as Dictionary).get("size"))
	var filled := 0.0
	for nm: Variant in row["fills"]:
		filled += vec((named[nm] as Dictionary)["size"]).y
	return {"edge": at.x - size.x * 0.5, "bottom": at.y, "top": at.y + size.y, "filled": filled, "depth": maxf(size.z, 0.1),
		"middle": Vector3(at.x, at.y, at.z)}
