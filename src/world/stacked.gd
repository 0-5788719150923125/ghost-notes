extends RefCounted
class_name Stacked

## Stacked - things set one on another as one thing: a pile of books, a stack of plates, boxes in a corner. Each is a description
## as written, sized whole, turned and slid a little on the one under it, its materials its own where they are not the pile's
## already, and one kind of them in another color where it says (`wears`). Pure data: the pile is built as any prop is ([Props]).
##
## Nothing in a pile is worked, so its parts lose their names; what is said on a face is said before ([method FaceWords.worded]).
## No more things than the parts one may have ([constant Props.MAX_PARTS]).
##
## Test: tests/world/folded_unit.gd.


## The things of [param pile], from the bottom up, as one called [param name]: `{thing, materials}`, {} for none. Each says its
## `thing` (its foot's middle at its origin) and `materials` (as written), how `high` it stands (centimeters, at its own size),
## and may say its `scale`, its `turn` (degrees about the upright), its `shift` (a Vector2, centimeters across) and what it
## `wears` (`{a kind of material: a Color}`).
static func of(pile: Array, name: String) -> Dictionary:
	var parts: Array = []
	var mats := {}
	var y := 0.0
	var count := 0
	for i in pile.size():
		var e: Dictionary = pile[i]
		var thing: Dictionary = (e["thing"] as Dictionary).duplicate(true)
		var many := parts_in(thing)
		if many == 0 or count + many > Props.MAX_PARTS:
			break
		count += many
		var renamed := {}
		var wears: Dictionary = e.get("wears", {})
		for nm: String in ThingLibrary.materials_used(thing):
			if not ((e["materials"] as Dictionary).get(nm) is Dictionary):
				continue
			var mat: Dictionary = (e["materials"][nm] as Dictionary).duplicate(true)
			var worn: Variant = wears.get(String(mat.get("kind", "")))
			if worn is Color:
				mat["color"] = "#" + (worn as Color).to_html(false)
				mat["color2"] = "#" + (worn as Color).darkened(0.3).to_html(false)
			if worn is Color or (mats.has(nm) and mats[nm] != mat):
				renamed[nm] = "%s %d" % [nm, i + 1]
			mats[renamed.get(nm, nm)] = mat
		ThingLibrary.rename_materials(thing, renamed)
		_unnamed(thing)
		var k := float(e.get("scale", 1.0))
		var shift: Vector2 = e.get("shift", Vector2.ZERO)
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(e.get("turn", 0.0)))) * Basis.from_scale(Vector3.ONE * k),
			Vector3(shift.x, y, shift.y))
		# (a thing that is groups already goes in as them, one group the less to nest)
		var kids: Array = thing["parts"]
		if not kids.all(func(p: Dictionary) -> bool: return p.has("parts") and not p.has("copies")):
			kids = [{"parts": kids}]
		for g: Dictionary in kids:
			parts.append(Folded.placed(g, xf))
		y += float(e["high"]) * k
	return {"thing": {"name": name, "parts": parts}, "materials": mats} if not parts.is_empty() else {}


## Make [param thing] with its [param materials] (as written) laid closed, once for each of [param books], the biggest at the
## bottom: `{things, materials}`, the pile one thing. It folds by [param row] ([Folded]); each book is `long` (centimeters deep),
## its `pages` so much thicker than the make's, its cloth (the material of kind `fabric`) `cloth`, `turn`ed (degrees) and
## `shift`ed (`[x, z]`, centimeters) on the one under it, and its [param faces] say what it says of them (`title`, `author`).
## Where the pile would stand over [param most] centimeters its pages are thinned. [param kept]: worn as it is on the top one,
## those under it in cloths of their own. A make that does not fold lies as it is.
static func shut(thing: Dictionary, materials: Dictionary, row: Dictionary, faces: Array, books: Array, most: float, kept: bool) \
		-> Dictionary:
	var hb := Folded.high(thing, row)
	var deep := Folded.depth(thing, row)
	if deep <= 0.0:
		return {"things": [thing], "materials": materials}
	var sorted := books.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["long"]) > float(b["long"]))
	var boards := 0.0
	var blocks := 0.0
	for b: Dictionary in sorted:
		boards += float(b["long"]) / deep * hb.x
		blocks += float(b["long"]) / deep * hb.y * float(b["pages"])
	var thin := maxf(0.3, (most - boards) / blocks) if boards + blocks > most and blocks > 0.0 else 1.0
	var pile: Array = []
	for b: Dictionary in sorted:
		var pages := float(b["pages"]) * thin
		var worn: Dictionary = {} if kept and pile.size() == sorted.size() - 1 else {"fabric": b["cloth"]}
		pile.append({"thing": Folded.shut(FaceWords.worded(thing, b, faces + ["subtitle"]), row, pages), "materials": materials,
			"high": hb.x + hb.y * pages, "scale": float(b["long"]) / deep, "turn": b["turn"],
			"shift": Vector2(float(b["shift"][0]), float(b["shift"][1])), "wears": worn})
	var got := of(pile, String(thing.get("name", "a book")))
	return {"things": [got["thing"]], "materials": got["materials"]}


## How many shaped parts [param thing] (as written) and its groups hold.
static func parts_in(thing: Dictionary) -> int:
	var n := 0
	for p: Variant in (thing["parts"] if thing.get("parts") is Array else []):
		if p is Dictionary:
			n += parts_in(p) if (p as Dictionary).get("parts") is Array else 1
	return n


static func _unnamed(of_thing: Dictionary) -> void:
	for p: Variant in (of_thing["parts"] if of_thing.get("parts") is Array else []):
		if p is Dictionary:
			(p as Dictionary).erase("name")
			_unnamed(p)
