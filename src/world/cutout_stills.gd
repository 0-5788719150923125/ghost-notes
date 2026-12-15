extends RefCounted
class_name CutoutStills

## CutoutStills - stills laid out of what is painted once and stuck on again, in the words of [CutoutWords]: what has been drawn
## so far, and a page checked against it. A page is a SET, the place painted empty (its `looks` and `air` the first time it is
## named), the ANGLE it is seen from, where in it (`where`), its CAST left to right, and its EFFECTS. Named again, a set,
## character or thing is drawn as it was.
##
## Its state is its pages ([method apply]), so a list of them read again has drawn the same. What it answers is said from the
## `page` parts of a rules file (rules/table/ledger.md). Test: tests/world/cutout_stills_unit.gd.

## The parts of a set a page may stand in, and how close or far a member of its cast may stand.
const WHERE := ["left", "middle", "right"]
const DEPTHS := ["near", "far"]
const FACINGS := ["left", "right"]
## The angle a set is first painted from.
const WIDE := "wide"

## Each set by name -> {name, looks}, and each character or thing by name -> {name, looks, height, thing}.
var sets := {}
var drawn := {}
var count := 0
var _words := ""


func _init(words: String) -> void:
	_words = words


## What the page [param e] leaves drawn. One with no `set` is a whole painting, and draws nothing a later page could use.
func apply(e: Dictionary) -> void:
	count += 1
	if not e.has("set"):
		return
	var where := String(e["set"])
	if not sets.has(where.to_lower()):
		sets[where.to_lower()] = {"name": where, "looks": String(e.get("set_looks", ""))}
	for m: Dictionary in e.get("cast", []) if e.get("cast") is Array else []:
		var named := name_of(m)
		if not drawn.has(named.to_lower()):
			drawn[named.to_lower()] = {"name": named, "looks": String(m.get("looks", "")), "height": float(m.get("height", 0.0)),
				"thing": m.has("thing")}


## Who or what one of a page's cast is.
static func name_of(m: Dictionary) -> String:
	return String(m.get("who", m.get("thing", "")))


## The names in [param named], one after another, "" for none.
static func names(named: Dictionary) -> String:
	var out := PackedStringArray()
	for k: String in named:
		out.append(String((named[k] as Dictionary).get("name", k)))
	return ", ".join(out)


func _say(part: String, vars := {}) -> String:
	return Rules.say(_words + ".page." + part, vars)


func _no(part: String, vars := {}) -> Dictionary:
	return {"ok": false, "words": _say("refused." + part, vars)}


static func _said(p: Dictionary, key: String) -> String:
	return String(p.get(key, "")).strip_edges()


## The page [param p] asks for: `{ok, event, words}`, the event not yet applied; or a refusal, and nothing happened. [param p]:
## `set`, its `looks` and `air` the first time it is named; `angle` ([member CutoutWords.ANGLES]), its wide where unsaid; `where`;
## `cast`, each `{who, pose}` for a character in a pose or `{thing}` for an object that matters, either with `looks` and `height`
## (centimeters) the first time it is drawn, `facing`, `depth` and `view` ([member FigureBody.VIEWS]) where it matters, and
## `shadow` true for someone overtaken by something dark ([member CelPuppet.shadowed]); who or what the camera is `close` on and
## how close (`shot`, [member CutoutWords.SHOTS]); `fx`; `name`. [param standing]: figures already described elsewhere, by name ->
## {looks, height}, which a character needs no `looks` to be drawn from.
func page(p: Dictionary, standing := {}) -> Dictionary:
	var where := _said(p, "set")
	if where.is_empty():
		return _no("no_set")
	var set_looks := _said(p, "looks")
	var new_set := not sets.has(where.to_lower())
	if new_set and set_looks.is_empty():
		return _no("new_set", {"set": where, "sets": names(sets)})
	var raw: Array = p.get("cast", []) if p.get("cast") is Array else []
	var most := int(CutoutWords.PAGES["cast"])
	if raw.size() > most:
		return _no("crowd", {"n": raw.size(), "most": most})
	var cast: Array = []
	var told: Array = []
	var fresh := PackedStringArray()
	for c: Variant in raw:
		if not (c is Dictionary):
			return _no("no_cast")
		var m := {}
		var wrong := _member(c as Dictionary, m, cast, standing)
		if not wrong.is_empty():
			return wrong
		if m.has("looks"):
			fresh.append(name_of(m))
		cast.append(m)
		told.append(name_of(m) + (" (%s)" % CutoutWords.label(String(m["pose"])) if m.has("pose") else ""))
	var close := _said(p, "close")
	var on := ""
	for m: Dictionary in cast:
		if not close.is_empty() and name_of(m).to_lower() == close.to_lower():
			on = name_of(m)
	if not close.is_empty() and on.is_empty():
		return _no("not_there", {"name": close})
	var e := {"kind": "picture", "name": _said(p, "name"), "set": where, "cast": cast,
		"fx": Registry.keys_in(CutoutWords.EFFECTS, p.get("fx", []))}
	var angle := Registry.key_in(CutoutWords.ANGLES, p.get("angle"), WIDE)
	if angle != WIDE:
		e["angle"] = angle
	if new_set:
		e["set_looks"] = set_looks
		e["set_air"] = Registry.key_in(CutoutWords.AIRS, p.get("air"), CutoutWords.AIR)
	_take(e, p, "where", WHERE)
	if not on.is_empty():
		e["close"] = on
		_take(e, p, "shot", CutoutWords.SHOTS.keys())
	return {"ok": true, "event": e, "words": _say("shown", {"set": where,
		"angle": Registry.label(CutoutWords.ANGLES, angle).to_lower() if angle != WIDE else "", "cast": ", ".join(told),
			"new_set": new_set,
		"fresh": ", ".join(fresh), "count": count + 1})}


# One of a page's cast as [param d] asks for it, beside those already in [param cast], written into [param m]; a refusal, or {}
# where it can be drawn.
func _member(d: Dictionary, m: Dictionary, cast: Array, standing: Dictionary) -> Dictionary:
	var thing := not _said(d, "thing").is_empty()
	var named := _said(d, "thing" if thing else "who")
	if named.is_empty():
		return _no("no_name")
	if cast.any(func(other: Dictionary) -> bool: return name_of(other).to_lower() == named.to_lower()):
		return _no("twice", {"name": named})
	m["thing" if thing else "who"] = named
	var known := {} if thing else _standing(standing, named)
	var has := drawn.has(named.to_lower())
	var looks := _said(d, "looks")
	if not has and looks.is_empty() and String(known.get("looks", "")).is_empty():
		return _no("not_drawn", {"name": named, "drawn": names(drawn)})
	var h: Variant = d.get("height")
	var limits: Array = CutoutWords.PAGES["tall"]
	var tall := clampf(float(h), float(limits[0]), float(limits[1])) if (h is float or h is int) and float(h) > 0.0 else 0.0
	if not has and not looks.is_empty():
		m["looks"] = looks
		if tall <= 0.0:
			tall = float(known.get("height", 0.0))
		m["height"] = tall if tall > 0.0 else usual_tall(thing)
	elif not has and tall > 0.0:
		m["height"] = tall
	if not thing:
		m["pose"] = CutoutWords.key_of(String(d.get("pose", "")))
	_take(m, d, "facing", FACINGS)
	_take(m, d, "depth", DEPTHS)
	if not thing:
		_take(m, d, "view", FigureBody.VIEWS.keys())
		if String(m.get("view", "")) == FigureBody.FIRST_VIEW:
			m.erase("view")
		if d.get("shadow") is bool and bool(d["shadow"]):
			m["shadow"] = true
	return {}


## How tall a character, or a [param thing], first drawn with no height stands (centimeters).
static func usual_tall(thing: bool) -> float:
	return float(CutoutWords.PAGES["thing" if thing else "person"])


static func _standing(standing: Dictionary, named: String) -> Dictionary:
	for k: String in standing:
		if k.to_lower() == named.to_lower():
			return standing[k]
	return {}


# [param into]'s [param key] as [param from] says it, where that is one of [param of].
static func _take(into: Dictionary, from: Dictionary, key: String, of: Array) -> void:
	var v := _said(from, key).to_lower()
	if of.has(v):
		into[key] = v


# --- a book of them ---------------------------------------------------------------------------------------------

## A page's own entry in [param book] (`{sets, angles, cast, things}`), from its event [param d]: each set, character and thing it
## names listed there the first time, one with no looks of its own looking as [param looks_of] (a name -> `{looks, height}`) has
## it.
static func bound(d: Dictionary, book: Dictionary, looks_of: Dictionary) -> Dictionary:
	var where := String(d.get("set", ""))
	if _index(book["sets"], where) < 0:
		(book["sets"] as Array).append({"name": where, "looks": String(d.get("set_looks", "")),
			"air": Registry.key_in(CutoutWords.AIRS, d.get("set_air"), CutoutWords.AIR)})
	var cast: Array = []
	for c: Variant in d.get("cast", []) if d.get("cast") is Array else []:
		var m: Dictionary = (c as Dictionary).duplicate()
		var thing := m.has("thing")
		var nm := String(m.get("thing" if thing else "who", ""))
		var list: Array = book["things" if thing else "cast"]
		if _index(list, nm) < 0:
			var fig: Dictionary = looks_of.get(nm.to_lower(), {}) if not thing else {}
			var looks := String(m.get("looks", ""))
			if looks.is_empty():
				looks = String(fig.get("looks", ""))
			var tall := float(m.get("height", 0.0))
			if tall <= 0.0:
				tall = float(fig.get("height", 0.0))
			if tall <= 0.0:
				tall = usual_tall(thing)
			list.append({"name": nm, "looks": looks, "height": tall})
		m.erase("looks")
		m.erase("height")
		cast.append(m)
	# ...each angle of a set but its wide, which its own painting is, listed once
	var angle := String(d.get("angle", "wide"))
	if angle != "wide" and not (book["angles"] as Array).any(func(a: Dictionary) -> bool: return String(a["set"]).to_lower() == where.to_lower() and String(a["angle"]) == angle):
		(book["angles"] as Array).append({"set": where, "angle": angle})
	var out := {"name": String(d.get("name", "")), "set": where, "cast": cast, "fx": d.get("fx", []) if d.get("fx") is Array
		else []}
	for k: Variant in ["where", "close", "shot", "angle"]:
		if d.has(k):
			out[k] = d[k]
	return out


## Where [param name] is in [param list] (each `{name}`), any case; -1 for nowhere.
static func _index(list: Array, name: String) -> int:
	for i in list.size():
		if String((list[i] as Dictionary).get("name", "")).to_lower() == name.to_lower():
			return i
	return -1


# --- pages staged again -----------------------------------------------------------------------------------------

## [param game] (a book, its `pages` as [method bound] has them) with the pages a look restaged ([param staging], its file) laid
## over it: each only where the page is still as it was when it was looked at, an angle no page asked for before listed after the
## others. Pure: the session as it is kept is laid by it, and what the look draws its stills from.
static func restaged(game: Dictionary, staging: Dictionary) -> Dictionary:
	var pages: Array = game.get("pages", [])
	var by: Dictionary = staging.get("pages", {}) if staging.get("pages") is Dictionary else {}
	if pages.is_empty() or by.is_empty():
		return game
	var out := game.duplicate()
	var list := pages.duplicate()
	var angles: Array = (game.get("angles", []) as Array).duplicate()
	for k: Variant in by:
		var n := String(k).to_int()
		var e: Variant = by[k]
		if n < 1 or n > list.size() or not (e is Dictionary) or (e as Dictionary).get("was") != pages[n - 1] \
				or not ((e as Dictionary).get("page") is Dictionary):
			continue
		var p: Dictionary = (e as Dictionary)["page"]
		list[n - 1] = p
		var angle := String(p.get("angle", "wide"))
		if angle != "wide" and not angles.any(func(a: Dictionary) -> bool:
				return String(a.get("set", "")).to_lower() == String(p.get("set", "")).to_lower() and String(a.get("angle", "")) \
					== angle):
			angles.append({"set": String(p.get("set", "")), "angle": angle})
	out["pages"] = list
	if not angles.is_empty():
		out["angles"] = angles
	return out


## The pages of [param kept] (`{pages: {number: {was, page, why}}}`, as [method staged] leaves them) that [param book] still has
## as they were.
static func taken_up(book: Dictionary, kept: Variant) -> Dictionary:
	var list: Array = book.get("pages", [])
	var out := {}
	var was := DataPath.record(DataPath.record(kept).get("pages"))
	for k: Variant in was:
		var n := String(k).to_int()
		if n >= 1 and n <= list.size() and was[k] is Dictionary and (was[k] as Dictionary).get("was") == list[n - 1]:
			out[str(n)] = was[k]
	return {"pages": out}


## Page [param n] (1 up) of [param book] staged again by [param args] (its `set`, `angle`, `where`, `cast`, `fx`, `close` and
## `shot`, those given, and `why`) over what [param draft] has of it: `{draft}`, or `{refused, ...}` with what it names that
## nothing has drawn. As it was again, it is no restaging.
static func staged(draft: Dictionary, book: Dictionary, n: int, args: Dictionary) -> Dictionary:
	var held: Dictionary = DataPath.record(draft.get("pages"))
	var was: Dictionary = (book["pages"] as Array)[n - 1]
	var p := (DataPath.record(held.get(str(n))).get("page", was) as Dictionary).duplicate(true)
	if args.has("set"):
		var s: Variant = Pipeline.row_for(book.get("sets", []), ["name"], args["set"])
		if s == null or str(args["set"]).strip_edges().is_empty():
			return {"refused": "no_set", "name": String(args["set"]), "sets": _all_of(book.get("sets", []))}
		p["set"] = String(s["name"])
	if args.has("angle"):
		var angle := String(args["angle"]).strip_edges().to_lower()
		if not CutoutWords.ANGLES.has(angle):
			return {"refused": "no_angle", "name": angle, "angles": ", ".join(CutoutWords.ANGLES.keys())}
		p["angle"] = angle
		if angle == WIDE:
			p.erase("angle")
	if args.has("where"):
		var part := String(args["where"]).strip_edges().to_lower()
		if not part.is_empty() and not part in WHERE:
			return {"refused": "no_where", "where": ", ".join(WHERE)}
		p["where"] = part
		if part.is_empty():
			p.erase("where")
	if args.has("cast"):
		var cast := _cast_again(book, args["cast"])
		if cast.has("refused"):
			return cast
		p["cast"] = cast["cast"]
	if args.has("fx"):
		p["fx"] = Registry.keys_in(CutoutWords.EFFECTS, args["fx"])
	var close := String(args.get("close", p.get("close", ""))).strip_edges()
	var on := ""
	for m: Dictionary in p.get("cast", []):
		if not close.is_empty() and name_of(m).to_lower() == close.to_lower():
			on = name_of(m)
	if on.is_empty() and args.has("close") and not close.is_empty():
		return {"refused": "close_out", "name": close}
	if on.is_empty() or args.has("close"):
		p.erase("close")
		p.erase("shot")
	if args.has("close") and not on.is_empty():
		p["close"] = on
	if args.has("shot") and p.has("close"):
		p["shot"] = String(args["shot"]).strip_edges().to_lower()
		if not CutoutWords.SHOTS.has(p["shot"]):
			p.erase("shot")
	var now := held.duplicate()
	now[str(n)] = {"was": was, "page": p, "why": String(args["why"]).strip_edges()}
	if p == was:
		now.erase(str(n))
	return {"draft": draft.merged({"pages": now}, true)}


# The cast [param raw] of a page of [param book] made safe: `{cast}`, or `{refused, ...}` where someone in it was never drawn, is
# in it twice, or the page is a crowd. Each is in a pose it is drawn in: one its kit holds ([method PoseMaker.kit_poses]), or one
# a page stands it in.
static func _cast_again(book: Dictionary, raw: Variant) -> Dictionary:
	var list: Array = raw if raw is Array else []
	var most := int(CutoutWords.PAGES["cast"])
	if list.size() > most:
		return {"refused": "crowd", "most": most}
	var out: Array = []
	for c: Variant in list:
		var d: Dictionary = DataPath.record(c)
		var thing := not String(d.get("thing", "")).strip_edges().is_empty()
		var of := "thing" if thing else "who"
		var known: Variant = book.get("things" if thing else "cast", [])
		var asked := String(d.get(of, "")).strip_edges()
		var row: Variant = Pipeline.row_for(known, ["name"], asked) if not asked.is_empty() else null
		if row == null:
			return {"refused": "never_drawn", "name": asked, "thing": thing, "drawn": _all_of(known)}
		var named := String(row["name"])
		if out.any(func(o: Dictionary) -> bool: return name_of(o).to_lower() == named.to_lower()):
			return {"refused": "twice", "name": named}
		var m := {of: named}
		if not thing:
			m["pose"] = CutoutWords.key_of(String(d.get("pose", "")))
			var kit := PoseMaker.kit_poses(named)
			for page: Dictionary in book.get("pages", []):
				for o: Dictionary in page.get("cast", []):
					var pose := String(o.get("pose", ""))
					if String(o.get("who", "")).to_lower() == named.to_lower() and not pose.is_empty() and not kit.has(pose):
						kit.append(pose)
			if not kit.has(String(m["pose"])):
				return {"refused": "no_pose", "name": named, "pose": String(d.get("pose", "")), "poses": ", ".join(kit)}
		_take(m, d, "facing", FACINGS)
		_take(m, d, "depth", DEPTHS)
		var view := String(d.get("view", "")).strip_edges().to_lower()
		if not thing and FigureBody.VIEWS.has(view) and view != FigureBody.FIRST_VIEW:
			m["view"] = view
		if not thing and d.get("shadow") is bool and bool(d["shadow"]):
			m["shadow"] = true
		out.append(m)
	return {"cast": out}


static func _all_of(list: Variant) -> String:
	return ", ".join(PackedStringArray((list as Array).map(func(e: Dictionary) -> String: return String(e.get("name", ""))))) if list is Array else ""


## What page [param n] of [param book] shows that nothing has painted yet, each `{set, angle}` (an angle none of [param played]'s
## pages asked for) or `{name, poses}` (what their bank lacks, [method PoseMaker.lacks]).
static func unpainted(book: Dictionary, played: Dictionary, n: int) -> Array:
	var out: Array = []
	var p: Dictionary = (book["pages"] as Array)[n - 1]
	var angle := String(p.get("angle", WIDE))
	var of := String(p.get("set", ""))
	if angle != WIDE and not (played.get("angles", []) as Array).any(func(a: Dictionary) -> bool:
			return String(a.get("set", "")).to_lower() == of.to_lower() and String(a.get("angle", "")) == angle):
		out.append({"set": of, "angle": angle})
	var lone := book.duplicate()
	lone["pages"] = [p]
	for m: Dictionary in p.get("cast", []):
		var k := Pipeline.index_of(played.get("cast", []), "name", [m], "who", 1)
		if k < 1:
			continue
		var named := String(played["cast"][k - 1]["name"])
		var lacks := PoseMaker.lacks(PoseBank.folder_of(named), PoseMaker.wanted_of(lone, k))
		if not lacks.is_empty():
			out.append({"name": named, "poses": ", ".join(lacks)})
	return out
