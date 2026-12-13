extends "res://tests/unit_ok_case.gd"

## folded_unit - a thing written lying open laid shut ([Folded]), and things set one on another ([Stacked]), on two that fold and
## one that does not, with no tree:
##
## - A BOOK (the shipped bound book, folding as its role says) and a POWDER COMPACT written here, its lid and its glass left of
##   its hinge: shut, each is one half wide and as high as its layers, what faced down on the half that turned faces up on top,
##   its fillings lying one on the other. Controls: open, each is two halves wide and that face looks down.
## - The book's spine stands across its back edge, as high as the book; fillings twice as thick make it thicker by them alone.
## - A thing without the parts its row names does not fold.
## - A PILE: three books, and three plates that fold not at all: each stands on the one under it at its own size, wears the color
##   it is given on a material of its own, says its own words, and nothing in it has a name. No more things than one may have
##   parts.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=folded_unit`)

const COMPACT := {"name": "a compact", "parts": [
	{"shape": "box", "name": "pan", "material": "shell", "size": [7.0, 0.8, 7.0], "at": [3.5, 0.0, 0.0]},
	{"shape": "box", "name": "lid", "material": "shell", "size": [7.0, 0.8, 7.0], "at": [-3.5, 0.0, 0.0]},
	{"shape": "box", "name": "powder", "material": "powder", "size": [5.0, 0.3, 5.0], "at": [3.5, 0.8, 0.0]},
	{"shape": "box", "name": "glass", "material": "glass", "size": [5.5, 0.1, 5.5], "at": [-3.5, 0.8, 0.0]},
	{"shape": "face", "name": "mark", "material": "shell", "text": "R", "size": [3.0, 3.0], "at": [-3.5, -0.03, 0.0],
		"turn": [90, 180, 0]}]}
const FOLDS := {"stays": "pan", "turns": "lid", "fills": ["powder", "glass"]}
const STUFF := {"shell": {"kind": "painted", "color": "#202028"}, "powder": {"kind": "painted", "color": "#d8b09a"},
	"glass": {"kind": "metal", "color": "#e8eef2"}}
const PLATE := {"name": "a plate", "parts": [{"shape": "lathe", "name": "dish", "material": "china",
	"profile": [[0, 0], [5, 0], [11, 1.5], [11, 1.9], [5, 0.4], [0, 0.4]]}]}


func _init() -> void:
	_fold()
	_pile()
	print("folded_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _fold() -> void:
	var book := PropMakes.own_of("bound_book")
	var of_book: Dictionary = PropMakes.ROLES["bound_book"]["folds"]
	for c: Array in [["a book", book["thing"], book["materials"], of_book, "title", Vector3(0.2064, 0.0226, 0.304)],
			["a compact", COMPACT, STUFF, FOLDS, "mark", Vector3(0.07, 0.02, 0.07)]]:
		var open := _look(c[1], c[2], c[4])
		var shut := _look(Folded.shut(c[1], c[3]), c[2], c[4])
		var want: Vector3 = c[5]
		_ok((shut.size as Vector3 - want).abs() < Vector3.ONE * 0.002, "%s laid shut is one half wide, its layers high (%s)"
			% [c[0], shut.size])
		_ok((open.size as Vector3).x > want.x * 1.8, "control: open, it is two halves wide (%.3f)" % (open.size as Vector3).x)
		_ok((shut.looks as Vector3).dot(Vector3.UP) > 0.999 and (shut.reads as Vector3).dot(Vector3.FORWARD) > 0.999
			and absf(float(shut.at_top)) < 0.002 and (open.looks as Vector3).dot(Vector3.DOWN) > 0.999,
			"...what is on the outside of what turned looks up off its top, reading toward its far edge (control: open, down)")
		var high := Folded.high(c[1], c[3])
		_ok(absf((high.x + high.y) * 0.01 - want.y) < 0.0005, "...as high as is said of it (%s cm)" % high)
	var thin := _built(Folded.shut(book["thing"], of_book), book["materials"])
	var fat := _built(Folded.shut(book["thing"], of_book, 2.0), book["materials"])
	var grown := ((fat["size"] as AABB).size.y - (thin["size"] as AABB).size.y) * 100.0
	_ok(absf(grown - Folded.high(book["thing"], of_book).y) < 0.05,
		"fillings twice as thick make it thicker by them alone (%.2f cm)" % grown)
	var box: AABB = thin["size"]
	var stands := 0
	for mi in (thin["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		var at := _xf(mi as Node3D) * (mi as MeshInstance3D).get_aabb()
		stands += int(at.size.x < 0.01 and absf(at.size.y - box.size.y) < 0.002 and at.position.x - box.position.x < 0.001)
	_ok(stands == 1, "the spine stands across its back edge, as high as the book")
	for b: Dictionary in [thin, fat]:
		(b["node"] as Node).free()
	_ok(Folded.shut(PLATE, FOLDS).is_empty() and not Folded.folds(PLATE, FOLDS) and Folded.folds(COMPACT, FOLDS)
		and Folded.depth(PLATE, FOLDS) == 0.0,
			"a thing without the parts its row names does not fold (control: the compact does)")


func _pile() -> void:
	var book := PropMakes.own_of("bound_book")
	var row: Dictionary = PropMakes.ROLES["bound_book"]["folds"]
	var shut := func(title: String) -> Dictionary:
		return Folded.shut(FaceWords.worded(book["thing"], {"title": title}, ["title", "subtitle", "author"]), row)
	var high := Folded.high(book["thing"], row).x + Folded.high(book["thing"], row).y
	var pile := [{"thing": shut.call("Velomar"), "materials": book["materials"], "high": high, "scale": 0.9,
		"wears": {"fabric": Color.RED}},
		{"thing": shut.call("Sotu"), "materials": book["materials"], "high": high, "scale": 0.7, "turn": 8.0,
			"wears": {"fabric": Color.GREEN}},
		{"thing": shut.call(""), "materials": book["materials"], "high": high, "scale": 0.6, "turn": -6.0,
			"shift": Vector2(1.0, 0.0)}]
	var got := Stacked.of(pile, "books")
	var mats: Dictionary = got["materials"]
	var built := _built(got["thing"], mats)
	_ok(absf((built["size"] as AABB).size.y * 100.0 - high * 2.2) < 0.2,
		"three books stand one on another, each its own size (%.2f cm)"
		% ((built["size"] as AABB).size.y * 100.0))
	(built["node"] as Node).free()
	_ok(mats["book cloth 1"]["color"] == "#ff0000" and mats["book cloth 2"]["color"] == "#00ff00"
		and mats["book cloth"] == book["materials"]["book cloth"] and mats.keys().filter(func(k: String) -> bool: return k.begins_with("page")).size() == 1,
		"each wears its own color on a material of its own, one given none the make's, and what is alike is shared (%s)"
			% [mats.keys()])
	var texts := _said(got["thing"])
	_ok(texts == ["Velomar", "Sotu"], "each says its own words, and one given none says none (%s)" % [texts])
	_ok(not _named(got["thing"]["parts"]) and _named(book["thing"]["parts"]),
		"nothing in a pile has a name to be worked by (control: the make's parts have)")
	var china := {"china": {"kind": "stone", "color": "#f4f2ea"}}
	var plates := Stacked.of(range(3).map(func(i: int) -> Dictionary:
		return {"thing": PLATE, "materials": china, "high": 0.5, "scale": 1.0 - 0.1 * i}), "plates")
	built = _built(plates["thing"], plates["materials"])
	_ok(absf((built["size"] as AABB).size.y * 100.0 - (0.5 + 0.45 + 1.9 * 0.8)) < 0.05
		and (plates["materials"] as Dictionary).size() == 1,
		"three plates, each in the one under it, of one china (%.2f cm)" % ((built["size"] as AABB).size.y * 100.0))
	(built["node"] as Node).free()
	var crowd := {"name": "a crowd", "parts": range(Props.MAX_PARTS / 2 - 1).map(func(i: int) -> Dictionary:
		return {"shape": "box", "size": [1, 1, 1], "at": [i, 0, 0], "material": "china"})}
	var many: Array = Stacked.of([crowd, crowd, crowd].map(func(t: Dictionary) -> Dictionary:
		return {"thing": t, "materials": china, "high": 1.0}), "crowds")["thing"]["parts"]
	_ok(many.size() == 2, "no more things are piled than one may have parts (%d of 3)" % many.size())


## How a thing looks built: its size, and which way the face named [param face] looks and reads, and how far off its top it is.
func _look(thing: Dictionary, mats: Dictionary, face: String) -> Dictionary:
	var b := _built(thing, mats)
	var box: AABB = b["size"]
	var out := {"size": box.size}
	for f: Dictionary in b["faces"]:
		if f["name"] == face:
			var xf := _xf(f["node"])
			out.merge({"looks": xf.basis.z.normalized(), "reads": xf.basis.y.normalized(), "at_top": xf.origin.y - box.end.y})
	(b["node"] as Node).free()
	return out


static func _built(thing: Dictionary, mats: Dictionary) -> Dictionary:
	var safe := Props.sanitize({"things": [thing], "materials": mats}, ["#888888"])
	return Props.build((safe["things"] as Array)[0], safe["materials"], 1)


static func _xf(n: Node) -> Transform3D:
	var out := Transform3D.IDENTITY
	while n is Node3D:
		out = (n as Node3D).transform * out
		n = n.get_parent()
	return out


static func _said(thing: Dictionary) -> Array:
	var out: Array = []
	for p: Dictionary in thing.get("parts", []):
		if p.has("text"):
			out.append(p["text"])
		out.append_array(_said(p))
	return out


static func _named(parts: Array) -> bool:
	return parts.any(func(p: Dictionary) -> bool: return p.has("name") or _named(p.get("parts", [])))
