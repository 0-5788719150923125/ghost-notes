extends AgentToolset
class_name PageLookTools

## PageLookTools - the art director's look at a sticker book's laid pages (the `page_look` step, next/tabletop.md): what it has
## while it checks the night's pages against the script, as a viewer will see them. Served as tools ([AgentTools]) like the model
## maker's.
##
##   pages    the pages, in order or a stretch of them: each one's set, angle, cast left to right and close, and the words said
##            while it is up
##   look     stills of pages it names, in a run or anywhere in the night, as the book lays them ([CutoutBook])
##   restage  a page staged again: its set, angle, part of the set, cast (poses, facing, depth, view), close and effects
##   undo     a page put back as it was played
##   submit   hand it in
##
## A page is restaged only from what the night has drawn: a set, a character or a thing named that was never painted is refused,
## and a pose or an angle not painted yet is painted after it hands in (its still shows the character's model, or the set's wide,
## until then). What it hands in is kept as the step's file, each restaged page beside the page as it was played; laid over the
## gathered book ([method staged]), only where the page still is as played, so a stretch played again is never restaged by an old
## look, and the book's lists keep the order they were played in, so no painting's place in them moves. What the art director
## reads of its tools and their answers is rules/table/page_look.md's.

const RULES := "table/page_look"
const SUBMITTED := SUBMISSION
## The most pages one look shows, and the most stills it may look at in all.
const AT_ONCE := 6
const STILLS_MOST := 90
## How long after a page comes up its still is taken (seconds): pushed in a little, as it is first seen.
const STILL_AT := 0.8

const TOOLS := {
	"pages": {"args": {"from": {"type": "whole", "minimum": 1}, "to": {"type": "whole", "minimum": 1}},
		"writes": "nothing", "by": "_pages"},
	"look": {"args": {"pages": {"type": "array", "items": {"type": "whole", "minimum": 1}}}, "required": ["pages"],
		"writes": "nothing", "by": "_look_at"},
	"restage": {"args": {"page": {"type": "whole", "minimum": 1}, "set": {"type": "string"}, "angle": {"type": "string"},
			"where": {"type": "string"}, "cast": {"type": "array", "items": {"type": "object", "properties": {
				"who": {"type": "string"}, "thing": {"type": "string"}, "pose": {"type": "string"}, "facing": {"type": "string"},
				"depth": {"type": "string"}, "view": {"type": "string"}, "shadow": {"type": "boolean"}}}},
			"close": {"type": "string"}, "shot": {"type": "string"}, "fx": {"type": "array", "items": {"type": "string"}},
			"why": {"type": "string"}},
		"required": ["page", "why"], "writes": "draft", "by": "_restage"},
	"undo": {"args": {"page": {"type": "whole", "minimum": 1}}, "required": ["page"], "writes": "draft", "by": "_undo"},
	"submit": {"args": {"notes": {"type": "string"}}, "writes": "job", "by": "_submit"},
}

var dir := ""
## The book as it was gathered from what was played ([method PlayedKind.gather]): its pages and its lists.
var played := {}
## The episode's folder, where the book's pictures are.
var pictures := ""
## The script, its marks among its lines ([method GameTools.compose]).
var words := ""
## The frame's shape, wide over tall.
var aspect := 16.0 / 9.0
## Each page restaged so far, by its number (1 up): `{was, page, why}`.
var restaged := {}
var submitted := false

var _stills := 0
var _book: CutoutBook = null
var _book_sign := ""


## The look at [param book_played] (the book as gathered, its pictures in [param folder]), whose script is [param script_text],
## seen in a frame [param frame_aspect] wide over tall; its calls logged into [param job_dir]. A look handed in already
## ([param kept]: its file, as [method _submit] writes it) begins where it left off.
func _init(job_dir: String, book_played: Dictionary, folder: String, script_text: String, frame_aspect: float,
	kept: Dictionary = {}) -> void:
	dir = job_dir
	played = book_played
	pictures = folder
	words = script_text
	aspect = frame_aspect
	DirAccess.make_dir_recursive_absolute(dir)
	AgentToolset.clear_run(dir)
	var list: Array = played.get("pages", [])
	var was: Dictionary = kept.get("pages", {}) if kept.get("pages") is Dictionary else {}
	for k: Variant in was:
		var n := String(k).to_int()
		var e: Variant = was[k]
		if n >= 1 and n <= list.size() and e is Dictionary and (e as Dictionary).get("was") == list[n - 1]:
			restaged[n] = e


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _book != null and _book.viewport != null:
		_book.viewport.queue_free()


func _refuse(_name: String) -> Dictionary:
	if _released or submitted:
		return {"text": reply("closed"), "error": true}
	return {}


# --- the book as it stands ------------------------------------------------------------------------------------------------------

## [param game] (a book as [method PlayedKind.gather] gathers it) with the pages a look restaged ([param staging], its file) laid
## over it: each only where the page is still as it was when it was looked at, an angle no page asked for before listed after the
## others. A pure function: what [TableProducer] writes as the night's book, and what the look's stills are drawn from.
static func staged(game: Dictionary, staging: Dictionary) -> Dictionary:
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


## The book with what is restaged so far laid over it.
func book() -> Dictionary:
	return staged(played, {"pages": _staging()})


func _staging() -> Dictionary:
	var out := {}
	for n: Variant in restaged:
		out[str(n)] = restaged[n]
	return out


## The lines said while each page is up, by page (0 up): `[{who, says}]`, and `{table: true}` where the view goes to the table
## between them (a roll, a figure moved).
func said_over() -> Array:
	var of_id := {}
	for d: Dictionary in played.get("events", []):
		if String(d.get("kind", "")) == "picture" and d.has("pic"):
			of_id[int(d.get("id", 0))] = int(d["pic"]) - 1
	var out: Array = []
	for i in (played.get("pages", []) as Array).size():
		out.append([])
	var page := -1
	var who := ""
	for block: String in words.split("\n\n", false):
		var text := PackedStringArray()
		for line: String in block.split("\n"):
			var l := line.strip_edges()
			if l.begins_with("<!-- table:"):
				var bits := l.trim_prefix("<!-- table:").trim_suffix("-->").strip_edges().split(" ", false)
				if bits.size() >= 2 and bits[0] == "picture" and of_id.has(String(bits[1]).to_int()):
					page = int(of_id[String(bits[1]).to_int()])
				elif page >= 0 and bits.size() >= 1 and bits[0] in ["roll", "move", "board"] \
						and ((out[page] as Array).is_empty() or not ((out[page] as Array).back() as Dictionary).has("table")):
					(out[page] as Array).append({"table": true})
			elif l.begins_with("<!-- speaker:"):
				who = l.trim_prefix("<!-- speaker:").trim_suffix("-->").strip_edges()
			elif not l.begins_with("<!--") and not l.is_empty():
				text.append(l)
		if page >= 0 and not text.is_empty():
			(out[page] as Array).append({"who": who, "says": " ".join(text)})
	return out


## Page [param p] said for the art director, number [param n] (1 up), with the lines said while it is up ([param lines]).
func page_said(n: int, p: Dictionary, lines: Array) -> String:
	var cast := PackedStringArray()
	for d: Dictionary in p.get("cast", []):
		var thing := d.has("thing")
		cast.append(reply("member", {"name": String(d.get("thing" if thing else "who", "")), "thing": thing,
			"pose": CutoutWords.label(String(d.get("pose", "stand"))), "facing": String(d.get("facing", "")),
			"depth": String(d.get("depth", "")), "view": String(d.get("view", "")), "shadow": bool(d.get("shadow", false))}))
	var heard := PackedStringArray()
	for d: Dictionary in lines:
		heard.append(reply("table_line") if d.has("table") else reply("said_line", {"who": String(d["who"]),
			"says": String(d["says"])}))
	var angle := String(p.get("angle", "wide"))
	return reply("page", {"n": n, "name": String(p.get("name", "")), "set": String(p.get("set", "")),
		"angle": String(Registry.label(CutoutWords.ANGLES, angle)) if CutoutWords.ANGLES.has(angle) else angle,
		"where": String(p.get("where", "")), "cast": "; ".join(cast), "empty": cast.is_empty(),
		"close": String(p.get("close", "")), "shot": String(p.get("shot", "")),
		"fx": ", ".join(PackedStringArray(p.get("fx", []) if p.get("fx") is Array else [])),
		"restaged": restaged.has(n), "why": String((restaged.get(n, {}) as Dictionary).get("why", "")),
		"heard": "\n".join(heard), "silent": heard.is_empty()})


# --- the tools --------------------------------------------------------------------------------------------------------------

func _pages(args: Dictionary) -> Dictionary:
	var list: Array = book().get("pages", [])
	if list.is_empty():
		return {"text": reply("no_pages"), "error": true}
	var a := clampi(int(args.get("from", 1)), 1, list.size())
	var b := clampi(int(args.get("to", list.size())), a, list.size())
	var lines := said_over()
	var out := PackedStringArray()
	for n in range(a, b + 1):
		out.append(page_said(n, list[n - 1], lines[n - 1]))
	return {"text": reply("pages", {"pages": "\n\n".join(out), "count": list.size(), "from": a, "to": b,
		"restaged": restaged.size()})}


func _look_at(args: Dictionary) -> Dictionary:
	var list: Array = book().get("pages", [])
	var asked: Array = args.get("pages", []) if args.get("pages") is Array else []
	if asked.size() > AT_ONCE:
		return {"text": reply("look_many", {"most": AT_ONCE}), "error": true}
	var want: Array = []
	for v: Variant in asked:
		var n := int(v)
		if n < 1 or n > list.size():
			return {"text": reply("no_page", {"n": n, "count": list.size()}), "error": true}
		if not want.has(n):
			want.append(n)
	if want.is_empty():
		return {"text": reply("look_none"), "error": true}
	if not PropStudio.can_see():
		return {"text": reply("no_renderer"), "error": true}
	if _stills + want.size() > STILLS_MOST:
		return {"text": reply("no_looks", {"most": STILLS_MOST}), "error": true}
	var images: Array = []
	for n: int in want:
		var img: Image = await still(n)
		if img == null:
			return {"text": reply("unlaid", {"n": n}), "error": true}
		images.append(img)
	_stills += want.size()
	return {"text": reply("looked", {"pages": ", ".join(PackedStringArray(want.map(func(n: int) -> String: return str(n)))),
		"left": STILLS_MOST - _stills}), "images": images}


## Page [param n] (1 up) as the book lays it, a moment after it comes up, the book as restaged so far: null where it cannot be
## drawn. The book is built again only once a page has changed since it was last built, on a worker.
func still(n: int) -> Image:
	var b := book()
	var sign := JSON.stringify(b.get("pages", [])) + JSON.stringify(b.get("angles", []))
	if _book == null or sign != _book_sign:
		if _book != null and _book.viewport != null:
			_book.viewport.queue_free()
		var made := CutoutBook.new(b, pictures, PageStaging.of("front_row", aspect))
		var built: Variant = await Workers.away(func() -> bool:
			made.build()
			return true, "page look", false)
		if not bool(built) or made.viewport == null:
			return null
		_book = made
		_book_sign = sign
	var vp := _book.viewport
	if not vp.is_inside_tree():
		PropStudio.tree().root.add_child(vp)
	_book.show(true)
	_book.pose_at(STILL_AT, n - 1, 0.0, -1, 0.0)
	var img: Image = await StandInGuide.shot(vp)
	_book.show(false)
	if img == null or img.is_empty():
		return null
	var long := maxi(img.get_width(), img.get_height())
	if long > TextGen.LOOK_EDGE:
		var k := float(TextGen.LOOK_EDGE) / float(long)
		img.resize(roundi(img.get_width() * k), roundi(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
	return img


func _restage(args: Dictionary) -> Dictionary:
	var list: Array = played.get("pages", [])
	var n := int(args.get("page", 0))
	if n < 1 or n > list.size():
		return {"text": reply("no_page", {"n": n, "count": list.size()}), "error": true}
	var why := String(args.get("why", "")).strip_edges()
	if why.is_empty():
		return {"text": reply("no_why"), "error": true}
	var now: Dictionary = (book()["pages"] as Array)[n - 1]
	var p := now.duplicate(true)
	if args.has("set"):
		var s := _named(played.get("sets", []), String(args["set"]))
		if s.is_empty():
			return {"text": reply("no_set", {"name": String(args["set"]), "sets": _names(played.get("sets", []))}),
				"error": true}
		p["set"] = s
	if args.has("angle"):
		var angle := String(args["angle"]).strip_edges().to_lower()
		if not CutoutWords.ANGLES.has(angle):
			return {"text": reply("no_angle", {"name": angle, "angles": ", ".join(CutoutWords.ANGLES.keys())}), "error": true}
		if angle == "wide":
			p.erase("angle")
		else:
			p["angle"] = angle
	if args.has("where"):
		var part := String(args["where"]).strip_edges().to_lower()
		if part.is_empty():
			p.erase("where")
		elif part in CutoutPages.WHERE:
			p["where"] = part
		else:
			return {"text": reply("no_where", {"where": ", ".join(CutoutPages.WHERE)}), "error": true}
	if args.has("cast"):
		var cast := _cast(args["cast"])
		if cast.has("error"):
			return {"text": String(cast["error"]), "error": true}
		p["cast"] = cast["cast"]
	if args.has("fx"):
		p["fx"] = Registry.keys_in(CutoutWords.EFFECTS, args["fx"])
	if args.has("close"):
		var close := String(args["close"]).strip_edges()
		p.erase("close")
		p.erase("shot")
		if not close.is_empty():
			var on := ""
			for m: Variant in p.get("cast", []):
				var nm := String((m as Dictionary).get("who", (m as Dictionary).get("thing", "")))
				if nm.to_lower() == close.to_lower():
					on = nm
			if on.is_empty():
				return {"text": reply("close_out", {"name": close}), "error": true}
			p["close"] = on
	elif p.has("close") and not (p.get("cast", []) as Array).any(func(m: Dictionary) -> bool:
			return String(m.get("who", m.get("thing", ""))).to_lower() == String(p["close"]).to_lower()):
		p.erase("close")
		p.erase("shot")
	if args.has("shot") and p.has("close"):
		var shot := String(args["shot"]).strip_edges().to_lower()
		if CutoutWords.SHOTS.has(shot):
			p["shot"] = shot
		else:
			p.erase("shot")
	var was: Dictionary = list[n - 1]
	if p == was:
		restaged.erase(n)
	else:
		restaged[n] = {"was": was, "page": p, "why": why}
	var lines := said_over()
	return {"text": reply("restaged", {"page": page_said(n, p, lines[n - 1]), "unpainted": _unpainted(p),
		"has_unpainted": not _unpainted(p).is_empty()})}


func _undo(args: Dictionary) -> Dictionary:
	var list: Array = played.get("pages", [])
	var n := int(args.get("page", 0))
	if n < 1 or n > list.size():
		return {"text": reply("no_page", {"n": n, "count": list.size()}), "error": true}
	if not restaged.has(n):
		return {"text": reply("not_restaged", {"n": n})}
	restaged.erase(n)
	return {"text": reply("undone", {"n": n})}


func _submit(args: Dictionary) -> Dictionary:
	var path := dir.path_join(SUBMITTED)
	var notes := String(args.get("notes", "")).strip_edges()
	if not Files.write_text(path, JSON.stringify({"pages": _staging(), "notes": notes})).is_empty():
		return {"text": reply("unwritten"), "error": true}
	submitted = true
	return {"text": reply("handed_in", {"restaged": restaged.size()})}


# --- a page made safe ---------------------------------------------------------------------------------------------------------

## A cast as the art director wrote it, made safe: `{cast}`, or `{error}` (words for it) where someone in it was never drawn
## tonight, is in it twice, or the page is a crowd.
func _cast(raw: Variant) -> Dictionary:
	var list: Array = raw if raw is Array else []
	if list.size() > int(CutoutWords.PAGES["cast"]):
		return {"error": reply("crowd", {"most": int(CutoutWords.PAGES["cast"])})}
	var out: Array = []
	var said := PackedStringArray()
	for c: Variant in list:
		var d: Dictionary = c if c is Dictionary else {}
		var thing := not String(d.get("thing", "")).strip_edges().is_empty()
		var nm := _named(played.get("things" if thing else "cast", []), String(d.get("thing" if thing else "who", "")))
		if nm.is_empty():
			var asked := String(d.get("thing" if thing else "who", "")).strip_edges()
			return {"error": reply("never_drawn", {"name": asked, "thing": thing,
				"drawn": _names(played.get("things" if thing else "cast", []))})}
		if said.has(nm.to_lower()):
			return {"error": reply("twice", {"name": nm})}
		said.append(nm.to_lower())
		var m := {"thing" if thing else "who": nm}
		if not thing:
			# ...in a pose it is drawn in: what its bank holds ([method PoseMaker.kit_poses]) and what the night stands it in -
			# only the host's pictures and the acting ask for a new drawing
			m["pose"] = CutoutWords.key_of(String(d.get("pose", "")))
			var kit := PoseMaker.kit_poses(nm)
			for pg: Variant in played.get("pages", []) if played.get("pages") is Array else []:
				for o: Variant in (pg as Dictionary).get("cast", []) if (pg as Dictionary).get("cast") is Array else []:
					var pose := String((o as Dictionary).get("pose", ""))
					if String((o as Dictionary).get("who", "")).to_lower() == nm.to_lower() and not pose.is_empty() \
							and not kit.has(pose):
						kit.append(pose)
			if not kit.has(String(m["pose"])):
				return {"error": reply("no_pose", {"name": nm, "pose": String(d.get("pose", "")), "poses": ", ".join(kit)})}
		var facing := String(d.get("facing", "")).strip_edges().to_lower()
		if facing in ["left", "right"]:
			m["facing"] = facing
		var depth := String(d.get("depth", "")).strip_edges().to_lower()
		if depth in CutoutPages.DEPTHS:
			m["depth"] = depth
		var view := String(d.get("view", "")).strip_edges().to_lower()
		if not thing and FigureBody.VIEWS.has(view) and view != FigureBody.FIRST_VIEW:
			m["view"] = view
		if not thing and d.get("shadow") is bool and bool(d["shadow"]):
			m["shadow"] = true
		out.append(m)
	return {"cast": out}


## What page [param p] shows that nothing has painted yet, said: an angle of its set no page asked for before, and each pose of
## its cast their bank lacks ([method TableEpisode.poses_in], [method PoseMaker.lacks]).
func _unpainted(p: Dictionary) -> String:
	var out := PackedStringArray()
	var angle := String(p.get("angle", "wide"))
	if angle != "wide" and not (played.get("angles", []) as Array).any(func(a: Dictionary) -> bool:
			return String(a.get("set", "")).to_lower() == String(p.get("set", "")).to_lower() and String(a.get("angle", "")) \
				== angle):
		out.append(reply("unpainted_angle", {"set": String(p.get("set", "")), "angle": angle}))
	var cast: Array = played.get("cast", [])
	var lone := book().duplicate()
	lone["pages"] = [p]
	for m: Variant in p.get("cast", []):
		var k := 1 + cast.find_custom(func(c: Dictionary) -> bool:
			return String(c.get("name", "")).to_lower() == String((m as Dictionary).get("who", "")).to_lower())
		if k < 1:
			continue
		var name := String((cast[k - 1] as Dictionary)["name"])
		var lacks := PoseMaker.lacks(PoseBank.folder_of(name), Array(TableEpisode.poses_in(lone, k)))
		if not lacks.is_empty():
			out.append(reply("unpainted_poses", {"name": name, "poses": ", ".join(lacks)}))
	return "\n".join(out)


## The name in [param list] (each `{name}`) that [param asked] is, any case; "" for none.
static func _named(list: Variant, asked: String) -> String:
	for e: Variant in list if list is Array else []:
		var nm := String((e as Dictionary).get("name", ""))
		if not nm.is_empty() and nm.to_lower() == asked.strip_edges().to_lower():
			return nm
	return ""


static func _names(list: Variant) -> String:
	var all: Array = list if list is Array else []
	return ", ".join(PackedStringArray(all.map(func(e: Variant) -> String: return String((e as Dictionary).get("name", "")))))
