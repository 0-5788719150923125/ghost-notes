extends RefCounted
class_name BookMake

## BookMake - a book as a prop: one make ([PropMakes] `bound_book`, `books`) written lying open - its `front board` left of the
## spine (-x) and its `back board` right of it, a page block on each (`block left`, `block right`), its `title` and `author`
## faces on the outside of its front board, and, where it has one, its `spine` (a strip between the boards' edges, hidden while
## the book lies open) - that a scene stands open ([BoundBookPart]) or lays closed ([method closed]). Closed, all that lies left
## of the spine is folded over onto the right half: its block on the other block, its front board on top, the cover's faces up,
## the spine stood up across the boards' back edges. Pure data, the make as written: what is laid closed is built as any prop is
## ([Props]), and a make refined or kept is laid closed the same way.
##
## A stack ([method stack]) is closed copies of one make, one prop: each book a pair of groups (what stays and what folds), sized
## whole ([Props] a group's `scale`), its blocks as thick as its pages, its cloth (the make's fabrics) and its words its own -
## said on its `title` and `author` faces in each face's own lettering ([FaceWords]) - set a little askew on the one under it. A
## make whose boards and blocks are not boxes at its top level is no book and lays none.
##
## Test: tests/legacy/bespoke/book_make_unit.gd.

## The parts a book is measured by, each a box at the make's top level.
const PARTS := ["front board", "back board", "block left", "block right"]
## The faces a book's words are said on.
const WORDS := ["title", "subtitle", "author"]


## Whether [param thing] (as written) is a book that lies closed: its boards and blocks named, boxes at its top level.
static func is_book(thing: Dictionary) -> bool:
	return not _measured(_parts_of(thing)).is_empty()


## Book make [param thing] (as written) laid closed, its blocks [param pages] times as thick as the make's: a thing as written,
## {} where it is no book ([method is_book]).
static func closed(thing: Dictionary, pages := 1.0) -> Dictionary:
	return stack(thing, {}, [{"pages": pages}]).get("thing", {})


## Book make [param thing] with its [param materials] (as written) laid closed in a stack, one book for each of [param books]
## from the bottom up: `{thing, materials}`, or {} where it is no book. Each book's entry may say its `long` (centimeters: its
## boards' depth; the make's own where it says none), `pages` (how much thicker its blocks are than the make's), `cloth` (a Color
## its fabrics take; the make's own where it says none), `title` and `author` (written on its faces), `turn` (degrees about the
## upright) and `shift` (a Vector2, centimeters across). No more books than the parts a thing may have ([constant
## Props.MAX_PARTS]) allow.
static func stack(thing: Dictionary, materials: Dictionary, books: Array) -> Dictionary:
	var parts := _parts_of(thing)
	var m := _measured(parts)
	if m.is_empty() or books.is_empty():
		return {}
	var n := mini(books.size(), maxi(1, Props.MAX_PARTS / maxi(1, _count(parts))))
	var out: Array = []
	var mats := materials.duplicate(true)
	var y := 0.0
	for i in n:
		var b: Dictionary = books[i]
		var c := _closed(parts, m, maxf(0.05, float(b.get("pages", 1.0))))
		var renamed := {}
		if b.get("cloth") is Color:
			var cl: Color = b["cloth"]
			for nm: Variant in materials:
				if (materials[nm] is Dictionary) and String((materials[nm] as Dictionary).get("kind", "")) == "fabric":
					var mat: Dictionary = (materials[nm] as Dictionary).duplicate(true)
					mat["color"] = "#" + cl.to_html(false)
					mat["color2"] = "#" + cl.darkened(0.3).to_html(false)
					renamed[String(nm)] = "%s %d" % [nm, i + 1]
					mats[renamed[String(nm)]] = mat
		var words := {"title": String(b.get("title", "")), "author": String(b.get("author", ""))}
		for list: Variant in [c["back"], c["front"]]:
			for p: Variant in list:
				_dress(p, renamed, words)
		var k := maxf(0.05, float(b.get("long", m["depth"]))) / float(m["depth"])
		var shift: Vector2 = b.get("shift", Vector2.ZERO) if b.get("shift") is Vector2 else Vector2.ZERO
		var base := Transform3D(Basis(Vector3.UP, deg_to_rad(float(b.get("turn", 0.0)))), Vector3(shift.x, y, shift.y)) \
			* Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) \
				* Transform3D(Basis.IDENTITY, -(c["middle"] as Vector3))
		for half: Variant in [[c["back"], base], [c["front"], base * (c["fold"] as Transform3D)]]:
			if not (half[0] as Array).is_empty():
				out.append(_group(half[0], half[1], k))
		y += float(c["high"]) * k
	return {"thing": {"name": String(thing.get("name", "a book")), "parts": out}, "materials": mats}


## Book make [param thing] (as written) saying [param words] (`{title, subtitle, author}`) on its faces for them ([constant
## WORDS]) in place of what they are written with - nothing, on one given none: a copy, as written.
static func worded(thing: Dictionary, words: Dictionary) -> Dictionary:
	var out := thing.duplicate(true)
	_word(out.get("parts", []) if out.get("parts") is Array else [], words)
	return out


static func _word(parts: Array, words: Dictionary) -> void:
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var d: Dictionary = p
		if d.get("parts") is Array:
			_word(d["parts"], words)
		elif String(d.get("shape", "")) == "face" and String(d.get("name", "")) in WORDS:
			d.erase("text")
			if not String(words.get(String(d["name"]), "")).is_empty():
				d["text"] = String(words[String(d["name"])])


## How high book make [param thing] (as written) lies closed, centimeters at its own size: `[boards, blocks]` - what its boards
## take and what its blocks take at the make's own thickness (pages 1), so with pages `p` it is `boards + blocks * p` high; [0, 0]
## where it is no book.
static func high(thing: Dictionary) -> Vector2:
	var m := _measured(_parts_of(thing))
	if m.is_empty():
		return Vector2.ZERO
	return Vector2((float(m["top"]) - float(m["bottom"])) * 2.0, float(m["left"]) + float(m["right"]))


## How deep book make [param thing] (as written) is, centimeters: its back board's depth; 0 where it is no book.
static func depth(thing: Dictionary) -> float:
	return float(_measured(_parts_of(thing)).get("depth", 0.0))


## [param thing]'s parts as written.
static func _parts_of(thing: Dictionary) -> Array:
	return thing.get("parts", []) if thing.get("parts") is Array else []


## A book's measures from its top-level [param parts] (centimeters, the make's own space): `spine` (x of the back board's left
## edge), `bottom` and `top` (its boards' underside and top), `wide` and `depth` (the back board's), `z` (its middle) and the
## blocks' thickness (`left`, `right`); {} where its boards and blocks are not all boxes.
static func _measured(parts: Array) -> Dictionary:
	var named := {}
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var nm := String((p as Dictionary).get("name", ""))
		if nm in PARTS and not named.has(nm) and String((p as Dictionary).get("shape", "")) == "box" \
				and _v3((p as Dictionary).get("size")).length() > 0.0:
			named[nm] = p
	if named.size() < PARTS.size():
		return {}
	var at := _v3((named["back board"] as Dictionary).get("at"))
	var size := _v3((named["back board"] as Dictionary).get("size"))
	return {"spine": at.x - size.x * 0.5, "bottom": at.y, "top": at.y + size.y, "wide": size.x, "depth": maxf(size.z, 0.1),
		"z": at.z, "left": _v3((named["block left"] as Dictionary)["size"]).y,
		"right": _v3((named["block right"] as Dictionary)["size"]).y}


## [param parts] (a book, measured as [param m]) laid closed, its blocks [param pages] times as thick: `back` (the parts that
## stay, the spine stood among them), `front` (the parts that fold, as written), `fold` (what folds them over: half a turn about
## the spine's edge, at the height between the blocks), `middle` (the closed book's foot, under the back board's middle) and
## `high` (how high it lies closed).
static func _closed(parts: Array, m: Dictionary, pages: float) -> Dictionary:
	var hinge := Vector3(float(m["spine"]), float(m["top"]) + (float(m["left"]) + float(m["right"])) * pages * 0.5, 0.0)
	var half := Basis(Vector3.BACK, PI)
	var high := (hinge.y - float(m["bottom"])) * 2.0
	var back: Array = []
	var front: Array = []
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var q: Dictionary = (p as Dictionary).duplicate(true)
		var nm := String(q.get("name", ""))
		if nm in ["block left", "block right"]:
			var s := _v3(q["size"])
			q["size"] = [s.x, s.y * pages, s.z]
		if nm == "spine" and q.get("size") is Array and (q["size"] as Array).size() == 3:
			# ...stood up across the boards' back edges, as high as the book lies closed
			var s := _v3(q["size"])
			var z := _v3(q.get("at")).z
			q["size"] = [high, s.y, s.z]
			q["at"] = [0.0, 0.0, 0.0]
			back.append({"parts": [q], "at": [hinge.x, float(m["bottom"]) + high * 0.5, z], "turn": [0.0, 0.0, 90.0]})
			continue
		(front if _v3(q.get("at")).x < hinge.x else back).append(q)
	return {"back": back, "front": front, "fold": Transform3D(half, hinge - half * hinge),
		"middle": Vector3(float(m["spine"]) + float(m["wide"]) * 0.5, float(m["bottom"]), float(m["z"])), "high": high}


## Part [param p] (or a group, and all in it) as one book of a stack has it: its materials [param renamed] (`{make's: the
## book's}`), its faces for words ([constant WORDS]) saying [param words] in their own lettering - nothing, where it has none
## for them - and no name: nothing in a stack is worked.
static func _dress(p: Dictionary, renamed: Dictionary, words: Dictionary) -> void:
	var nm := String(p.get("name", ""))
	if String(p.get("shape", "")) == "face" and nm in WORDS:
		p.erase("text")
		if not String(words.get(nm, "")).is_empty():
			p["text"] = String(words[nm])
	p.erase("name")
	for k: Variant in ["material", "foil"]:
		if p.get(k) is String and renamed.has(String(p[k])):
			p[k] = renamed[String(p[k])]
	if p.get("material") is Array:
		p["material"] = (p["material"] as Array).map(func(x: Variant) -> Variant:
			return renamed.get(String(x), x) if x is String else x)
	for q: Variant in (p["parts"] if p.get("parts") is Array else []):
		if q is Dictionary:
			_dress(q, renamed, words)


## [param parts] gathered in one group placed by [param xf] (centimeters: a turn, then [param k] its size, then where it stands).
static func _group(parts: Array, xf: Transform3D, k: float) -> Dictionary:
	var e := xf.basis.scaled(Vector3.ONE / k).orthonormalized().get_euler()
	return {"parts": parts, "at": [xf.origin.x, xf.origin.y, xf.origin.z],
		"turn": [rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)], "scale": k}


## How many shaped parts [param parts] and their groups hold.
static func _count(parts: Array) -> int:
	var n := 0
	for p: Variant in parts:
		if p is Dictionary:
			n += _count((p as Dictionary)["parts"]) if (p as Dictionary).get("parts") is Array else 1
	return n


## [param v] as written (`[x, y, z]`) or made safe (a Vector3); zero for anything else.
static func _v3(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.ZERO
