extends RefCounted
class_name CutoutPages

## CutoutPages - pages laid out of what is painted once and stuck on again, in the words of [CutoutWords]: what has been drawn so far, and a
## page checked against it. A page is a SET, the place painted empty (its `looks` and `air` the first time it is named), the ANGLE it is
## seen from, where in it (`where`), its CAST left to right, and its EFFECTS. Named again, a set, character or thing is drawn as it was.
##
## Its state is its pages ([method apply]), so a list of them read again has drawn the same. What it answers is said from the `page` parts of
## a rules file (rules/table/ledger.md).
## Test: tests/world/cutout_pages_unit.gd.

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


## The page [param p] asks for: `{ok, event, words}`, the event not yet applied; or a refusal, and nothing happened. [param p]: `set`, its
## `looks` and `air` the first time it is named; `angle` ([member CutoutWords.ANGLES]), its wide where unsaid; `where`; `cast`, each
## `{who, pose}` for a character in a pose or `{thing}` for an object that matters, either with `looks` and `height` (centimeters) the
## first time it is drawn, `facing`, `depth` and `view` ([member FigureBody.VIEWS]) where it matters, and `shadow` true for someone overtaken
## by something dark ([member CelPuppet.shadowed]); who or what the camera is `close` on and how close (`shot`, [member
## CutoutWords.SHOTS]); `fx`; `name`.
## [param standing]: figures already described elsewhere, by name -> {looks, height}, which a character needs no `looks` to be drawn from.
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
		"angle": Registry.label(CutoutWords.ANGLES, angle).to_lower() if angle != WIDE else "", "cast": ", ".join(told), "new_set": new_set,
		"fresh": ", ".join(fresh), "count": count + 1})}


# One of a page's cast as [param d] asks for it, beside those already in [param cast], written into [param m]; a refusal, or {} where it can
# be drawn.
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
