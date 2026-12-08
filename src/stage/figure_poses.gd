extends RefCounted
class_name FigurePoses

## FigurePoses - the poses kept in the library for every 3D figure of a class (next/figures_3d.md): the library's `poses`
## shelf, a pose a file, beside the poses shipped with the app (data/figures/poses.json, [FigureBody]). A kept pose is written as
## a shipped one is - `turn` each joint's turn from rest (degrees about x, y and z), `reach` a hand brought to a place, `hands`
## which shape each hand takes - with `root` where the hips moved from their place (centimeters, written for a body 165 cm tall
## and scaled to each, [constant FigureBody.WRITTEN_TALL]), `face` (a row of data/figures/faces.json, or shapes weighed), its
## `class` (the body it is written for, body.json's) and `from` (the figure it was posed on). [method FigureBody.row] finds a kept
## pose by its name where no shipped pose has it, so an action's key ([FigureActions]) names either.
##
## Kept by a person's choice ([method keep]: the figure's view, or an agent working with them), never by itself; a test keeps its
## own library ([member Library.root]). Test: tests/stage/figure_actions_unit.gd.

const SHELF := "poses"
## The fields a kept pose keeps: what it is, and nothing of where it was made.
const OWN := ["name", "label", "blurb", "class", "turn", "reach", "hands", "root", "face", "from", "by"]
## The longest name and line a pose is kept under.
const NAME_MOST := 60
const LINE_MOST := 240

## The shelf: a pose a file, listed and held until it changes ([Library]).
static var shelf := Library.new(SHELF, _read)


## The pose kept as [param name] as a pose row, {} where none is: its `label` its name where it has none.
static func row_of(name: String) -> Dictionary:
	if name.is_empty():
		return {}
	var e := shelf.find(name)
	if e.is_empty():
		return {}
	var out := {}
	for k: String in OWN:
		if e.has(k):
			out[k] = e[k]
	if not out.has("label"):
		out["label"] = String(e.get("name", name))
	return out


## Every kept pose's name, sorted.
static func names() -> Array:
	return shelf.names()


## Pose [param row] kept as [param name] ([constant OWN] of it, its `class` the humanoid where it says none): "" kept, else why
## not. A name a shipped pose has is taken: a kept pose never hides one.
static func keep(name: String, row: Dictionary) -> String:
	var n := name.strip_edges().left(NAME_MOST)
	if n.is_empty():
		return "a pose is kept under a name"
	if FigureBody.POSES.has(n) or FigureBody.POSES.has(Manuscript.slug(n)):
		return "\"%s\" is a pose the app comes with: keep it under another name" % n
	if not Library.writable():
		return "this session cannot write the library"
	var out := {"name": n, "class": String(row.get("class", FigureBody.CLASS))}
	for k: String in OWN:
		if row.has(k) and not out.has(k):
			out[k] = row[k]
	if out.has("blurb"):
		out["blurb"] = String(out["blurb"]).left(LINE_MOST)
	return shelf.write(n, out)


## The kept pose [param name] taken to the trash: "" done, else why not.
static func forget(name: String) -> String:
	return shelf.remove(name)


## A pose's row as one figure's joints stand: [param turns] (`{joint: Quaternion}`, from rest) as degrees, each turn below
## [param least] degrees left out, with [param hands] (`{l, r}` shapes) and [param root] (centimeters the hips moved, on a figure
## [param tall] centimeters tall: written for [constant FigureBody.WRITTEN_TALL]).
static func row_from(turns: Dictionary, hands: Dictionary, root: Vector3, tall: float, least := 0.2) -> Dictionary:
	var turn := {}
	for j: Variant in turns:
		var q: Quaternion = turns[j]
		if rad_to_deg(q.get_angle()) < least:
			continue
		var e := q.get_euler() * (180.0 / PI)
		turn[String(j)] = [snappedf(e.x, 0.1), snappedf(e.y, 0.1), snappedf(e.z, 0.1)]
	var out := {"turn": turn, "hands": hands.duplicate()}
	if root.length() > 0.05:
		var k := FigureBody.WRITTEN_TALL / maxf(tall, 1.0)
		out["root"] = [snappedf(root.x * k, 0.1), snappedf(root.y * k, 0.1), snappedf(root.z * k, 0.1)]
	return out


static func _read(path: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (j is Dictionary) or not ((j as Dictionary).get("turn") is Dictionary or (j as Dictionary).get("reach") is Dictionary):
		return {}
	var e: Dictionary = j
	if not (e.get("name") is String):
		e["name"] = path.get_file().get_basename()
	return e
