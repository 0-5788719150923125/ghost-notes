extends RefCounted
class_name Portfolio

## Portfolio - the pictures of what was made, shown in a paper: a markdown file, its pictures in a folder of its name beside it
## and what is said of each in that folder's [constant KEPT]. ONE PICTURE A PIECE: another of the same one takes its place there,
## and every file taken stays in the folder.
##
## The paper shows them twice, each a block this writes whole between its marks, and nothing outside them: THE LATEST [constant
## LATEST] pieces where the paper asks for them ([constant LATEST_FROM], their numbers under them), and every one before those at
## its foot, [constant ACROSS] to a row, the newest first in both. Where the paper asks ([constant SAID_FROM]), WHAT THE LATEST
## HAVE IN COMMON is said of those three, whichever they are ([method compared]): read off each one's rows ([method made_of]),
## never written. Each is small, and a click opens it whole. A caption is changed in KEPT.
##
##   Portfolio.add("res://research/some_paper.md", image, "Arcadia Bay", "1:04, seed 130507", {"Copies placed": "75,000"}) # "" or
##   why not Portfolio.shown("res://research/some_paper.md") # [{path, title, line, facts}], first to last
##
## A piece with `from` ({note: its file's name, seed, at: seconds}) is kept as its show is by [PortfolioKeeper]. A paper whose
## KEPT says `follows` ([{note, show}]) has every episode of that series put in it as it is made: its pieces stand by `when` they
## were last worked on, whatever order they were pictured in, and one its author marks `aside` is remembered and not shown.
##
## Pure but for the files it is named. Test: tests/note/portfolio_unit.gd.

const FROM := "<!-- portfolio -->"
const TO := "<!-- /portfolio -->"
const LATEST_FROM := "<!-- portfolio: latest -->"
const LATEST_TO := "<!-- /portfolio: latest -->"
const SAID_FROM := "<!-- portfolio: compared -->"
const SAID_TO := "<!-- /portfolio: compared -->"
const HEADING := "## Portfolio"
const KEPT := "portfolio.json"
const LATEST := 3
const ACROSS := 4
## How wide a picture is shown (pixels): each of the latest, and at the foot.
const LATEST_WIDE := 260
const FOOT_WIDE := 200
## Where a project keeps its papers.
const PAPERS := "res://research"
## The longest side a picture is kept at (pixels).
const MOST_SIDE := 1600


## The papers there are beside the app's own source, first to last: none in an app that was installed.
static func papers() -> PackedStringArray:
	var out := PackedStringArray()
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(PAPERS)):
		for f in DirAccess.get_files_at(PAPERS):
			if f.get_extension() == "md":
				out.append(PAPERS.path_join(f))
	return out


## What an episode comes to, as a paper says it: how much was written to place its things (in folder [param episode]), and how
## many stand, [param placed].
static func facts_of(episode: String, placed: int) -> Dictionary:
	var out := {}
	var written := Files.size_of(episode.path_join("distributions.json")) if not episode.is_empty() else 0
	if written > 0:
		out["Rows written"] = "%d KB" % maxi(roundi(written / 1000.0), 1)
	if placed > 0:
		var about := roundi(placed / 100.0) * 100
		out["Copies placed"] = str(placed) if placed < 1000 else "about %d,%03d" % [about / 1000, about % 1000]
	return out


## What the episode in folder [param dir] is made of, as its rows say it: `{rows (how many), layouts (each it uses, the most used
## first), shared (the things it places that came with the app)}`; {} where it places none.
static func made_of(dir: String) -> Dictionary:
	var at := dir.path_join("distributions.json")
	var got: Variant = Files.json(at) if FileAccess.file_exists(at) else null
	var rows: Variant = (got as Dictionary).get("distributions") if got is Dictionary else null
	if not rows is Array or (rows as Array).is_empty():
		return {}
	var uses := {}
	var shared := {}
	for r: Variant in rows:
		if not r is Dictionary:
			continue
		var layout: Variant = (r as Dictionary).get("layout")
		var use := String((layout as Dictionary).get("use", "")) if layout is Dictionary else ""
		if not use.is_empty():
			uses[use] = int(uses.get(use, 0)) + 1
		var members: Variant = (r as Dictionary).get("members")
		for m: Variant in members if members is Array else []:
			var thing := str((m as Dictionary).get("thing", "")) if m is Dictionary else ""
			if thing.is_valid_filename() and FileAccess.file_exists("res://data/props/common/%s.json" % thing):
				shared[thing] = true
	var layouts := uses.keys()
	layouts.sort_custom(func(a: String, b: String) -> bool:
		return a < b if int(uses[a]) == int(uses[b]) else int(uses[a]) > int(uses[b]))
	var things := shared.keys()
	things.sort()
	return {"rows": (rows as Array).size(), "layouts": layouts, "shared": things}


## What [param pieces] have in common and where they part, a line each, from what each is `made` of: how many rows each is, the
## layouts all of them use, those two share, those one alone does, and the app's own things more than one places. "" for fewer
## than two that say.
static func compared(pieces: Array[Dictionary]) -> String:
	var of: Array[Dictionary] = pieces.filter(func(p: Dictionary) -> bool: return not (p.get("made", {}) as Dictionary).is_empty())
	if of.size() < 2:
		return ""
	var names := PackedStringArray(of.map(func(p: Dictionary) -> String: return _plain(String(p["title"]))))
	var out := PackedStringArray(["- One engine, and a file of rows each: %s." % _listed(PackedStringArray(of.map(
		func(p: Dictionary) -> String: return "%s is %d" % [_plain(String(p["title"])), int((p["made"] as Dictionary)["rows"])])))])
	var layouts := _by_whom(of, "layouts")
	var all := range(of.size())
	if layouts.has(all):
		out.append("- All %s use the layout%s %s."
			% [_count(of.size()), "" if (layouts[all] as Array).size() == 1 else "s", _coded(layouts[all])])
	for who: Array in layouts:
		if who.size() > 1 and who != all:
			out.append("- %s share %s." % [_listed(PackedStringArray(who.map(func(i: int) -> String: return names[i]))),
				_coded(layouts[who])])
	for who: Array in layouts:
		if who.size() == 1:
			out.append("- Only %s uses %s." % [names[who[0]], _coded(layouts[who])])
	var things := _by_whom(of, "shared")
	var any := false
	for who: Array in things:
		if who.size() > 1:
			any = true
			out.append("- %s place the same shared props: %s." % [_listed(PackedStringArray(who.map(func(i: int) -> String: return names[i]))),
				_coded(things[who])])
	if not any:
		out.append("- No two of them place the same shared prop: each has its own things.")
	return "\n".join(out)


# Every value any of [param of] has under [param key] of its `made`, by which of them have it: `{[which]: [values]}`.
static func _by_whom(of: Array[Dictionary], key: String) -> Dictionary:
	var whose := {}
	for i in of.size():
		for v: Variant in (of[i]["made"] as Dictionary).get(key, []):
			(whose.get_or_add(String(v), []) as Array).append(i)
	var out := {}
	for v: String in whose:
		(out.get_or_add(whose[v], []) as Array).append(v)
	return out


static func _coded(values: Array) -> String:
	return _listed(PackedStringArray(values.map(func(v: String) -> String: return "`%s`" % v)))


static func _listed(what: PackedStringArray) -> String:
	if what.size() < 2:
		return "".join(what)
	return "%s and %s" % [", ".join(what.slice(0, -1)), what[-1]]


static func _count(n: int) -> String:
	return "both" if n == 2 else "three" if n == 3 else str(n)


## The folder paper [param paper]'s pictures are kept in.
static func folder_of(paper: String) -> String:
	return paper.get_basename()


## Picture [param image] kept for [param paper] as the one of the piece called [param title]: [param line] what more there is to
## say of it, [param facts] its numbers, `{what: how much}`, [param when] it was last worked on. "" once it is, else why not.
static func add(paper: String, image: Image, title: String, line: String, facts := {}, from := {}, when := "") -> String:
	if not FileAccess.file_exists(paper):
		return "There is no paper at %s." % paper
	if image == null or image.is_empty():
		return "There is no picture to keep yet."
	var kept := _fitted(image)
	var to := folder_of(paper).path_join("%03d_%s.webp" % [next_number(paper), slug(title)])
	var why := Files.save_image(kept, to, 0.9)
	if not why.is_empty():
		return why
	var pieces := put(pieces_of(paper), {"title": title, "line": line, "file": to.get_file(), "facts": facts}.merged(
		{"from": from} if not from.is_empty() else {}).merged({"when": when} if not when.is_empty() else {}))
	return keep(paper, pieces)


## [param pieces] kept as those of [param paper], and the paper written from them; what else its KEPT says stands. "" once it is,
## else why not.
static func keep(paper: String, pieces: Array[Dictionary]) -> String:
	var said := _kept_of(paper)
	for p in pieces:
		var from: Dictionary = p.get("from", {}) if p.get("from") is Dictionary else {}
		var made := made_of(Episode.root.path_join(String(from.get("show", ""))).path_join(str(int(from.get("seed", 0))))) \
			if from.has("show") else {}
		if not made.is_empty():
			p["made"] = made
	said["pieces"] = pieces
	var why := Files.write_json(folder_of(paper).path_join(KEPT), said)
	return why if not why.is_empty() else write(paper)


## The series [param paper] shows every episode of: `[{note: its file's name, show}]`.
static func follows(paper: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var said: Variant = _kept_of(paper).get("follows")
	for e: Variant in said if said is Array else []:
		if e is Dictionary:
			out.append(e as Dictionary)
	return out


static func _kept_of(paper: String) -> Dictionary:
	var at := folder_of(paper).path_join(KEPT)
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(at)) if FileAccess.file_exists(at) else null
	return got if got is Dictionary else {}


static func _fitted(image: Image) -> Image:
	var kept := image.duplicate() as Image
	var by := float(MOST_SIDE) / maxf(kept.get_width(), kept.get_height())
	if by < 1.0:
		kept.resize(roundi(kept.get_width() * by), roundi(kept.get_height() * by), Image.INTERPOLATE_LANCZOS)
	return kept


## The piece called [param title] of [param paper] as it is now: [param image] in the place of its picture, under the same name
## (null leaves it), its numbers, [param facts], and [param at] how many seconds in it is of (under 0, as it was). What is said of
## it stands, but for that moment. "" once it is, else why not.
static func again(paper: String, title: String, image: Image, facts: Dictionary, at := -1.0) -> String:
	var pieces := pieces_of(paper)
	for p in pieces:
		if String(p["title"]) != title:
			continue
		var why := Files.save_image(_fitted(image), folder_of(paper).path_join(String(p["file"])), 0.9) if image != null else ""
		p["facts"] = facts
		if at >= 0.0 and p.get("from") is Dictionary:
			var from: Dictionary = p["from"]
			p["line"] = String(p["line"]).replace(Clock.text(float(from["at"])), Clock.text(at))
			from["at"] = snappedf(at, 0.01)
		return why if not why.is_empty() else keep(paper, pieces)
	return "The paper has no picture of %s." % title


## How far apart two pictures are to the eye, 0 the same to 1: the mean difference of them seen small, where grain and the edge of
## a leaf are nothing.
static func apart(a: Image, b: Image) -> float:
	if a == null or b == null or a.is_empty() or b.is_empty():
		return 1.0
	var seen: Array[PackedByteArray] = []
	for i: Image in [a, b]:
		var small := i.duplicate() as Image
		if small.is_compressed():
			small.decompress()
		small.convert(Image.FORMAT_RGB8)
		small.resize(48, 48, Image.INTERPOLATE_LANCZOS)
		seen.append(small.get_data())
	var sum := 0.0
	for i in seen[0].size():
		sum += absi(seen[0][i] - seen[1][i])
	return sum / (255.0 * seen[0].size())


## Paper [param paper]'s blocks written again from what is kept of it. "" once they are, else why not.
static func write(paper: String) -> String:
	return Files.write_text(paper, with(FileAccess.get_file_as_string(paper), folder_of(paper).get_file(), pieces_of(paper)))


## The number after the last a picture of [param paper] has.
static func next_number(paper: String) -> int:
	var last := 0
	var at := ProjectSettings.globalize_path(folder_of(paper))
	for f in DirAccess.get_files_at(at) if DirAccess.dir_exists_absolute(at) else PackedStringArray():
		last = maxi(last, f.get_slice("_", 0).to_int())
	return last + 1


## The pieces [param paper] has a picture of, first to last: `{title, line, file, facts}` each.
static func pieces_of(paper: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var said: Variant = _kept_of(paper).get("pieces")
	for e: Variant in said if said is Array else []:
		if e is Dictionary:
			out.append(e as Dictionary)
	return in_order(out)


## [param pieces] by when they were last worked on, those that do not say first; of two alike, as they stood.
static func in_order(pieces: Array[Dictionary]) -> Array[Dictionary]:
	var at := range(pieces.size())
	at.sort_custom(func(a: int, b: int) -> bool:
		var one := String(pieces[a].get("when", ""))
		var two := String(pieces[b].get("when", ""))
		return a < b if one == two else one < two)
	var out: Array[Dictionary] = []
	for i: int in at:
		out.append(pieces[i])
	return out


## [param pieces] with [param piece] in the place of the one of its title, last where there is none.
static func put(pieces: Array[Dictionary], piece: Dictionary) -> Array[Dictionary]:
	var out := pieces.duplicate()
	for i in out.size():
		if String(out[i]["title"]) == String(piece["title"]):
			out[i] = piece
			return out
	out.append(piece)
	return out


## Paper [param text] showing the pieces [param all], their files in [param folder]: the latest where it asks for them, the rest
## at its foot - put there, the first time there are any. A paper that asks for no latest has every one at its foot.
static func with(text: String, folder: String, all: Array[Dictionary]) -> String:
	var pieces := _not_aside(all)
	var asks := text.contains(LATEST_FROM) and text.contains(LATEST_TO)
	var cut := maxi(pieces.size() - LATEST, 0) if asks else pieces.size()
	var out := text
	if asks:
		out = _between(out, LATEST_FROM, LATEST_TO, _latest(_newest_first(pieces.slice(cut)), folder))
	if out.contains(SAID_FROM) and out.contains(SAID_TO):
		out = _between(out, SAID_FROM, SAID_TO, compared(_newest_first(pieces.slice(maxi(pieces.size() - LATEST, 0)))))
	var foot := _foot(_newest_first(pieces.slice(0, cut)), folder)
	if out.contains(FROM) and out.contains(TO):
		return _between(out, FROM, TO, foot)
	return out if foot.is_empty() else "%s\n\n%s\n\n%s\n\n%s\n" % [out.strip_edges(false, true), FROM, foot, TO]


static func _not_aside(pieces: Array[Dictionary]) -> Array[Dictionary]:
	return pieces.filter(func(p: Dictionary) -> bool: return not bool(p.get("aside", false)))


static func _newest_first(pieces: Array[Dictionary]) -> Array[Dictionary]:
	var out := pieces.duplicate()
	out.reverse()
	return out


static func _between(text: String, from: String, to: String, what: String) -> String:
	var a := text.find(from) + from.length()
	return text.substr(0, a) + ("\n\n%s\n\n" % what if not what.is_empty() else "\n") + text.substr(text.find(to, a))


# The latest side by side, a row of them and a row for each thing any of them has a number of: in HTML, where a picture narrower
# than the one beside it stands at the top of its cell, as no markdown table has it.
static func _latest(pieces: Array[Dictionary], folder: String) -> String:
	if pieces.is_empty():
		return ""
	var titles := PackedStringArray([""])
	var pictures := PackedStringArray([""])
	var said := PackedStringArray([""])
	var whats := PackedStringArray()
	for p in pieces:
		for what: String in p.get("facts", {}):
			if not whats.has(what):
				whats.append(what)
		pictures.append(_picture(p, folder, LATEST_WIDE))
		titles.append(_plain(String(p["title"])))
		said.append(_plain(String(p["line"])))
	var rows := PackedStringArray([_row(titles, "th"), _row(pictures), _row(said)])
	for what in whats:
		var row := PackedStringArray([_plain(what)])
		for p in pieces:
			row.append(_plain(String((p.get("facts", {}) as Dictionary).get(what, ""))))
		rows.append(_row(row))
	return "<table>\n%s\n</table>" % "\n".join(rows)


static func _row(cells: PackedStringArray, kind := "td") -> String:
	var out := ""
	for c in cells:
		out += "<%s%s>%s</%s>" % [kind, "" if kind == "th" else " valign=\"top\"", c, kind]
	return "<tr>%s</tr>" % out


static func _plain(text: String) -> String:
	return text.replace("\n", " ").xml_escape()


# The rest, some to a row, under a heading of their own: each cell its picture, with its name under it.
static func _foot(pieces: Array[Dictionary], folder: String) -> String:
	if pieces.is_empty():
		return ""
	var rows := PackedStringArray()
	for at in range(0, pieces.size(), ACROSS):
		var row := PackedStringArray()
		for p: Dictionary in pieces.slice(at, at + ACROSS):
			row.append("%s<br>%s" % [_picture(p, folder, FOOT_WIDE), _plain(String(p["title"]))])
		rows.append(_row(row))
	return "%s\n\n<table>\n%s\n</table>" % [HEADING, "\n".join(rows)]


static func _picture(p: Dictionary, folder: String, wide: int) -> String:
	var at := folder.path_join(String(p["file"]))
	return "<a href=\"%s\"><img src=\"%s\" width=\"%d\" alt=\"%s\"></a>" \
		% [at, at, wide, String(p["title"]).xml_escape(true).replace("|", "/")]


## What is pictured for [param paper], first to last: `{path, title, line, facts}` each.
static func shown(paper: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in _not_aside(pieces_of(paper)):
		out.append({"path": folder_of(paper).path_join(String(p["file"])), "title": p["title"], "line": p["line"],
			"facts": p.get("facts", {})})
	return out


static func slug(title: String) -> String:
	var out := ""
	for c in title.to_lower():
		out += c if c >= "a" and c <= "z" or c >= "0" and c <= "9" else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	return out.trim_prefix("_").trim_suffix("_").left(48)


## How much there is to see in [param image], 0 to 1: light and dark both in it, many colors, and something everywhere one looks;
## a black frame, a blank sky and one blown out are little.
static func graded(image: Image) -> float:
	if image == null or image.is_empty():
		return 0.0
	var small := image.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	small.resize(32, 32, Image.INTERPOLATE_BILINEAR)
	var lit := PackedFloat32Array()
	var mean := 0.0
	var colors := Vector2.ZERO
	var strong := 0.0
	for y in 32:
		for x in 32:
			var c := small.get_pixel(x, y)
			var l := c.get_luminance()
			lit.append(l)
			mean += l / 1024.0
			colors += Vector2(cos(c.h * TAU), sin(c.h * TAU)) * c.s / 1024.0
			strong += c.s / 1024.0
	var spread := 0.0
	var full := 0
	for j in 8:
		for i in 8:
			var lo := 1.0
			var hi := 0.0
			for k in 16:
				var l := lit[(j * 4 + k / 4) * 32 + i * 4 + k % 4]
				lo = minf(lo, l)
				hi = maxf(hi, l)
			full += 1 if hi - lo > 0.04 else 0
	for l in lit:
		spread += (l - mean) * (l - mean) / 1024.0
	var exposed := smoothstep(0.03, 0.2, mean) * (1.0 - smoothstep(0.7, 0.95, mean))
	return exposed \
		* (0.35 * minf(sqrt(spread) / 0.25, 1.0) + 0.4 * float(full) / 64.0 + 0.25
		* clampf((strong - colors.length()) / 0.2, 0.0, 1.0))
