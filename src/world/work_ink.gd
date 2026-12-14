extends RefCounted
class_name WorkInk

## WorkInk - what a pen writes that TeX lays out on a sheet of a work: a formula, a drawing, a line of words with math in it,
## each a `write` of the work ([constant Motions.LAWS]). ghost's own TeX (`hosts/math/typeset.py`, the episode's `ink`
## step) lays each out once; it is drawn here as the hand writes it ([Ink]), into the picture a sheet's writing shows
## ([SheetWriting]). Any show's page can carry a formula or a graph.
## TeX lays out and a hand writes: the structure is TeX's (a fraction's bar between numerator and denominator where
## TeX set it) and the strokes are the Hershey hand's, in the order a hand writes them.
##
## Which writes ([method items_of]): a `tex` (TeX math on its own line; an `align*` or `gather*` is set as the display it
## is), a `draw` (an SVG in figure.py's words: lines, curves, arrows, labels, axes with curves computed from their
## expressions or plotted from the series the solve kept) and a `text` with `$...$` in it (words and math, wrapped at
## the page's width). Words with no math are the sheet's own hand ([method SheetWriting.words]) and never go through TeX.
##
## An item is written on the hand's own schedule ([method strokes_of], [method Ink.schedule]: the pen's speed, its lifts, a breath
## between glyphs, a longer one before a relation) and drawn into its sheet's picture by [InkPicture], so a formula is written
## stroke by stroke as the act's `written` goes from 0 to 1.

## The episode's file of TeX's layout: typeset.py's answer, `{items: [records], fonts}`.
const FILE := "ink.json"
## TeX's measure for a page: a column this many points wide - where words with math wrap, and how wide a page is taken to be.
const PAD_WIDTH := 270.0
## The line a hand writes on, points: TeX's 12 pt type's baseline skip and a little, which a page's words are scaled to.
const LINE_PT := 15.0
## The most words-with-math and formula characters one write may carry.
const MOST_CHARS := 600
## The most characters of an SVG one drawing may carry.
const MOST_SVG := 12000
## The pixels kept clear round a record's ink on its page ([method SheetWriting.page]).
const PAD_PX := 3
## A display environment TeX sets only outside math ([method item]).
static var DISPLAY := RegEx.create_from_string("^\\s*\\\\begin\\{(align|gather|multline|flalign|alignat)\\*?\\}")
## The parts a written thing names inside it: a formula's `\pin{name}{...}`, a drawing's `id="name"`.
const PARTS := "\\\\pin\\s*\\{([\\w-]+)\\}|\\bid\\s*=\\s*[\"']([\\w-]+)[\"']"
## How long a thing takes to write before the ink has measured it (seconds): so much, and so much more a character of a formula's
## TeX or an element of a drawing's SVG.
const EST_BASE := 1.2
const EST_PER_CHAR := 0.2
const EST_PER_ELEMENT := 0.9
## A drawing before TeX has laid it out (points): a viewBox this wide spans the column, and none is taller than this.
const FIGURE_VIEW := Vector2(360.0, 160.0)
const FIGURE_TALL := 200.0


## The item a write lays out by TeX ([param kind] "tex", "draw" or "text"), as typeset.py takes it: `{id, tex, mode}`. Its id is
## a digest of what it is, so the bake finds TeX's record of it from the write alone, [param mark] before it: the hand wavers by
## the id ([method Ink.strokes_of]), so a script's items keep the mark they were first written with.
static func item(kind: String, tex: String, mark := "i") -> Dictionary:
	var mode := "text"
	if kind == "draw":
		mode = "figure"
	elif kind == "tex":
		# Math, unless it is a display environment of its own (align*, gather*), which TeX sets only outside math.
		mode = "display" if DISPLAY.search(tex) != null else "math"
	return {"id": mark + (kind + "|" + tex).sha256_text().substr(0, 12), "tex": tex, "mode": mode}


## The names of the parts [param tex] holds ([constant PARTS]).
static func parts_of(tex: String) -> PackedStringArray:
	var out := PackedStringArray()
	for m in Manuscript._rx(PARTS).search_all(tex):
		var name := m.get_string(1) if not m.get_string(1).is_empty() else m.get_string(2)
		if not out.has(name):
			out.append(name)
	return out


## How long a formula, or a drawing, takes to write before the ink has measured it.
static func estimate(tex: String) -> float:
	if tex.strip_edges().begins_with("<svg"):
		return EST_BASE + EST_PER_ELEMENT * float(maxi(1, tex.count("<") - tex.count("</") - 1))
	return EST_BASE + EST_PER_CHAR * float(tex.length())


## A drawing's size before TeX has laid it out (points, as a record has it): its viewBox's shape across the column, no taller than
## [constant FIGURE_TALL].
static func figure_size(svg: String) -> Dictionary:
	var view := FIGURE_VIEW
	var m := Manuscript._rx("viewBox\\s*=\\s*[\"']([^\"']*)[\"']").search(svg)
	if m != null:
		var bits := m.get_string(1).replace(",", " ").split(" ", false)
		if bits.size() == 4 and float(bits[2]) > 0.0 and float(bits[3]) > 0.0:
			view = Vector2(float(bits[2]), float(bits[3]))
	var s := minf(minf(PAD_WIDTH / FIGURE_VIEW.x, PAD_WIDTH / view.x), FIGURE_TALL / view.y)
	return {"w": view.x * s, "h": view.y * s, "d": 0.0}


## The records of TeX's answer [param ink] (`{items}`) by id: the ones it set.
static func records_of(ink: Variant) -> Dictionary:
	var out := {}
	if ink is Dictionary:
		for r: Variant in (ink as Dictionary).get("items", []):
			if r is Dictionary and bool((r as Dictionary).get("ok", false)):
				out[String((r as Dictionary)["id"])] = r
	return out


## How long each of [param records] (id -> record) takes to write in the hand of [param seed], glyphs no hand has traced from
## [param fonts] (the answer's `fonts`).
static func lengths_of(records: Dictionary, seed: int, fonts: Dictionary = {}) -> Dictionary:
	var out := {}
	for id: Variant in records:
		var got := Ink.strokes_of(records[id], seed, fonts)
		out[id] = float(Ink.schedule(got["strokes"], seed)["length"])
	return out


## The item [param track] (a `write`, as [method Motions.law] made it) lays out by TeX, or `{}` for words in the sheet's own hand.
static func item_of_track(track: Dictionary) -> Dictionary:
	return item_of(String(track.get("draw", "")), String(track.get("tex", "")), String(track.get("text", "")))


## The item a write of drawing [param draw], formula [param tex] or words [param text] lays out by TeX (an [ActTrack]'s), or `{}`
## for words in the sheet's own hand.
static func item_of(draw: String, tex: String, text: String) -> Dictionary:
	if not draw.is_empty():
		return item("draw", draw)
	if not tex.is_empty():
		return item("tex", tex)
	if text.count("$") >= 2:
		return item("text", text)
	return {}


## Every item the acts [param raw] (`acts.json` as parsed) write by TeX, once each, in order: what the ink step typesets.
static func items_of(raw: Variant) -> Array:
	var acts: Array = (raw as Dictionary).get("acts", []) if raw is Dictionary and (raw as Dictionary).get("acts") is Array \
		else (raw if raw is Array else [])
	var seen := {}
	var out: Array = []
	for a: Variant in acts:
		if not (a is Dictionary) or not ((a as Dictionary).get("tracks") is Array):
			continue
		for t: Variant in (a as Dictionary)["tracks"]:
			if not (t is Dictionary) or String((t as Dictionary).get("law", "")) != "write":
				continue
			var it := item_of_track(raw_write(t as Dictionary))
			if not it.is_empty() and not seen.has(String(it["id"])):
				seen[String(it["id"])] = true
				out.append(it)
	return out


## A write as an agent wrote it, read as [method Motions.law] reads it: what it writes, trimmed to what a write may carry.
static func raw_write(t: Dictionary) -> Dictionary:
	var out := {}
	var draw := String(t.get("draw", "")).strip_edges()
	if draw.begins_with("<svg") and draw.length() <= MOST_SVG:
		out["draw"] = draw
		return out
	var tex := String(t.get("tex", "")).strip_edges().trim_prefix("$$").trim_suffix("$$").strip_edges()
	if not tex.is_empty():
		out["tex"] = tex.left(MOST_CHARS)
		return out
	var text := String(t.get("text", "")).strip_edges().replace("\\n", "\n")
	out["text"] = text.left(MOST_CHARS) if text.count("$") >= 2 else text.left(160)
	return out


## TeX's layout of [param items] now (typeset.py), for an agent waiting on it - the puppeteer's `act`, so it sees its
## formulas as they will be written and hears what TeX refuses while it can still fix them ([method laid_beside]); never
## called in a build. [param data] names the series a drawing plots, [param work] is a folder of its own. Awaits the
## host: the answer `{items, fonts}`, or `{error}` ("" when TeX is not installed yet and the ink step will lay it out
## later).
static func typeset(items: Array, data: Dictionary, work: String) -> Dictionary:
	var py := Deps.venv_bin("user://math_venv", "python")
	var host := BundledHosts.path("res://hosts/math/typeset.py")
	var latex := Provision.tool_path("tex", "latex")
	if host.is_empty() or latex.is_empty() or not FileAccess.file_exists(py):
		return {"error": ""}
	DirAccess.make_dir_recursive_absolute(work)
	var stamp := "%d_%d" % [Time.get_ticks_usec(), randi()]
	var spec := work.path_join("ink_%s.json" % stamp)
	var out := work.path_join("ink_%s.out.json" % stamp)
	var log := work.path_join("ink_%s.log" % stamp)
	var err := Files.write_text(spec,
		JSON.stringify({"items": items, "out": out, "work": work.path_join("tex"), "width": PAD_WIDTH,
		"outlines": true, "bin": latex.get_base_dir(), "data": data}))
	if not err.is_empty():
		return {"error": err}
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", host, spec]), log, "ink")
	if pid <= 0:
		return {"error": "TeX's layout could not start"}
	var tree := Engine.get_main_loop() as SceneTree
	while Subprocess.alive(pid):
		await tree.create_timer(0.1).timeout
	var answer: Variant = JSON.parse_string(FileAccess.get_file_as_string(out)) if FileAccess.file_exists(out) else null
	for f: Variant in [spec, out]:
		Files.remove(f)
	if not (answer is Dictionary):
		return {"error": "TeX's layout failed: " + FileAccess.get_file_as_string(log).strip_edges().right(300)}
	Files.remove(log)
	return answer


## What the acts [param raw] write by TeX and file [constant FILE] of [param dir] has not heard of yet, laid out into it now
## ([method typeset], its data [param data], in the work folder [param work]): what could not be, in TeX's own words. Nothing
## where TeX is not installed yet.
static func laid_beside(raw: Variant, data: Dictionary, dir: String, work: String) -> Array:
	var path := dir.path_join(FILE)
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var doc: Dictionary = was if was is Dictionary else {}
	var records: Array = doc.get("items", [])
	var known := records.map(func(r: Dictionary) -> String: return String(r.get("id", "")))
	var fresh := {}
	for it: Dictionary in items_of(raw):
		if not known.has(String(it["id"])):
			fresh[String(it["id"])] = it
	if fresh.is_empty():
		return []
	var got := await typeset(fresh.values(), data, work)
	if got.has("error"):
		return [] if String(got["error"]).is_empty() \
			else [Rules.say("table/table_preview.untypeset", {"error": String(got["error"])})]
	var refused: Array = []
	for r: Variant in got.get("items", []):
		if r is Dictionary:
			records.append(r)
			if not bool((r as Dictionary).get("ok", false)):
				var of: Dictionary = fresh.get(String((r as Dictionary).get("id", "")), {})
				refused.append(Rules.say("table/table_preview.unset",
					{"tex": String(of.get("tex", "")).left(160), "error": String((r as Dictionary).get("error", ""))}))
	var fonts: Dictionary = got["fonts"] if got.get("fonts") is Dictionary else {}
	DirAccess.make_dir_recursive_absolute(dir)
	Files.write_text(path, JSON.stringify({"items": records, "fonts": (doc.get("fonts", {}) as Dictionary).merged(fonts, true)}))
	return refused


## TeX's record of [param it] in [param doc] (the ink step's answer), `{}` when it has none or TeX refused it.
static func record_in(doc: Dictionary, it: Dictionary) -> Dictionary:
	if it.is_empty():
		return {}
	for r: Variant in doc.get("items", []):
		if r is Dictionary and String((r as Dictionary).get("id", "")) == String(it["id"]):
			return r if bool((r as Dictionary).get("ok", false)) else {}
	return {}


## The size of record [param rec] in TeX points: `Vector2(w, h + d)`.
static func size_of(rec: Dictionary) -> Vector2:
	return Vector2(maxf(float(rec.get("w", 0.0)), 1.0), maxf(float(rec.get("h", 0.0)) + float(rec.get("d", 0.0)), 1.0))


## Record [param rec] written by the hand seeded [param seed]: `{strokes, length, missing, seconds}` - the hand's schedule
## ([method Ink.schedule]: each stroke's points in the record's TeX points, y down from its first baseline, and when it is drawn),
## which its sheet's picture draws ([InkPicture]) and a pen seen follows ([method WorkWriting._pen_nib]); `missing` the glyphs it
## found no stroke for. [param outlines] is the answer's `fonts`, for a glyph no stroke font has.
static func strokes_of(rec: Dictionary, seed: int, outlines: Dictionary = {}) -> Dictionary:
	var made := Ink.strokes_of(rec, seed, outlines)
	var sched := Ink.schedule(made["strokes"], seed)
	return {"strokes": sched["strokes"], "length": float(sched["length"]), "missing": made["missing"],
		"seconds": maxf(float(sched["length"]), 1e-3)}


## What the typesetter is told: what [param acts] write that TeX lays out, with the series [param ep]'s solve kept.
static func spec_of(acts: Variant, ep: Episode) -> Dictionary:
	return {"items": items_of(acts), "width": PAD_WIDTH, "outlines": true, "data": DataPath.record(ep.read_json("data"))}


## Its [param answer], kept as it is: what TeX refused is named in the log and left blank on its page, the rest written all the
## same.
static func landed(answer: Dictionary) -> Dictionary:
	var broken := PackedStringArray()
	for r: Variant in answer.get("items", []):
		if r is Dictionary and not bool((r as Dictionary).get("ok", false)):
			broken.append("%s: %s" % [String((r as Dictionary).get("id", "")), String((r as Dictionary).get("error", ""))])
	if not broken.is_empty():
		push_warning("ghost: TeX refused %d of what the work writes, left blank: %s" % [broken.size(), "; ".join(broken)])
	return answer
