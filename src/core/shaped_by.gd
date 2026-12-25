extends RefCounted
class_name ShapedBy

## ShapedBy - the numbers in the code that shape what a card's thing looks or sounds like, as a person is shown them: grayed,
## never set. A file of data/shaping/ for each card says which ([constant SCHEMA]): what each is called, what it does, and the
## constant it is (or the value of a data file). THE NUMBER IS READ WHERE IT STANDS, never written in the file, so what is shown
## is what acts.
##
##   ShapedBy.used("distributions", file, scale)     # -> Array[Used], for a [UsedList]
##
## ONLY WHAT ACTS NOW IS SHOWN: a group or a row says `where` it does, a path into what the card shows (`seen.land.shape`; `*`
## any of a list or a map) and what must be there: `set`, `unset` (none, nothing or 0), a number (at least that) or the words
## themselves. A group with no row left is not shown.
##
## Pure. Test: tests/core/shaped_by_unit.gd.

const AS := ["share", "cm", "m", "number"]
const WHERE := {"type": "map", "default": {}, "blurb": "When it acts: a path into what the card shows, and what must be there."}
const SCHEMA := {"type": "record", "fields": {
	"groups": {"type": "list", "required": true, "blurb": "What is shaped, an entry each.",
		"of": {"type": "record", "fields": {
			"key": {"type": "key", "required": true, "blurb": "Its name in the file."},
			"label": {"type": "text", "required": true, "blurb": "What is shaped."},
			"blurb": {"type": "text", "default": "", "blurb": "What these numbers do together."},
			"where": WHERE,
			"rows": {"type": "list", "required": true, "blurb": "Its numbers, the strongest first.",
				"of": {"type": "record", "fields": {
					"label": {"type": "text", "required": true, "blurb": "What it is called."},
					"blurb": {"type": "text", "required": true, "blurb": "What it does, and what more or less of it would."},
					"const": {"type": "text", "default": "", "blurb": "The constant it is, `Class.NAME`."},
					"data": {"type": "text", "default": "", "blurb": "Or the data file it stands in, `kind/key`."},
					"at": {"type": "list", "default": [],
						"blurb": "The way into that constant or file, where it holds more than one."},
					"as": {"type": "choice", "options": AS, "default": "number",
						"blurb": "What it is: a share, a length of the model (cm or m), or a plain number."},
					"of": {"type": "text", "default": "",
						"blurb": "The words after it: what it is a share of, or how many of what."},
					"where": WHERE}}}}}}}}


## What shapes card [param card]'s thing where it shows [param doc], a place [param scale] times its model's size.
static func used(card: String, doc: Dictionary, scale := 1.0) -> Array[Used]:
	return of(Data.read("shaping", card), doc, scale)


## ...as file [param said] has it.
static func of(said: Dictionary, doc: Dictionary, scale := 1.0) -> Array[Used]:
	var out: Array[Used] = []
	if doc.is_empty():
		return out
	for g: Dictionary in said.get("groups", []):
		if not acts(g.get("where", {}), doc):
			continue
		var u := Used.new(String(g["key"]), String(g["label"]), "", String(g.get("blurb", "")))
		for i in (g["rows"] as Array).size():
			var row: Dictionary = g["rows"][i]
			var v: Variant = value(row)
			if v != null and acts(row.get("where", {}), doc):
				u.say("row_%d" % i, String(row["label"]), words(float(v), row, scale),
					"%s\nIn the code: %s." % [row["blurb"], source(row)])
		if u.opens():
			u.line = "%d numbers" % u.rows.size() if u.rows.size() > 1 else "1 number"
			out.append(u)
	return out


## The number row [param row] tells of, null where there is none.
static func value(row: Dictionary) -> Variant:
	var held: Variant = null
	var named := String(row.get("const", ""))
	if not named.is_empty():
		var path := _script_of(named.get_slice(".", 0))
		var script := load(path) as Script if not path.is_empty() else null
		held = script.get_script_constant_map().get(named.get_slice(".", 1)) if script != null else null
	elif not String(row.get("data", "")).is_empty():
		held = Data.read(String(row["data"]).get_slice("/", 0), String(row["data"]).get_slice("/", 1))
	for step: Variant in row.get("at", []):
		if held is Dictionary:
			held = (held as Dictionary).get(step)
		elif held is Array and int(step) < (held as Array).size():
			held = (held as Array)[int(step)]
		elif held is Vector2 and int(step) < 2:
			held = (held as Vector2)[int(step)]
		else:
			return null
	return held if held is float or held is int else null


## Where it stands: `CutBlocks.GULLY`, or the data file.
static func source(row: Dictionary) -> String:
	return String(row["const"]) if row.has("const") and not String(row["const"]).is_empty() else "data/%s.json" \
		% row.get("data", "")


# Where the script of class [param named] is, "" for none.
static func _script_of(named: String) -> String:
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if String(c["class"]) == named:
			return c["path"]
	return ""


## Number [param v] as row [param row] says it is read, its lengths true ones.
static func words(v: float, row: Dictionary, scale := 1.0) -> String:
	var out := ""
	match String(row.get("as", "number")):
		"share":
			out = Measure.words(Measure.rounded(v * 100.0, 3)) + "%"
		"cm":
			out = Measure.said(v * 0.01 * scale)
		"m":
			out = Measure.said(v * scale)
		_:
			out = Measure.words(Measure.rounded(v, 6))
	return ("%s %s" % [out, row.get("of", "")]).strip_edges()


## Whether all that [param where] asks is so in [param doc].
static func acts(where: Dictionary, doc: Dictionary) -> bool:
	for path: String in where:
		if not _found(doc, path.split("."), 0, where[path]):
			return false
	return true


static func _found(v: Variant, path: PackedStringArray, i: int, want: Variant) -> bool:
	if i == path.size():
		return _is(v, want)
	if path[i] == "*":
		var each: Array = v if v is Array else (v as Dictionary).values() if v is Dictionary else []
		return each.any(func(x: Variant) -> bool: return _found(x, path, i + 1, want))
	return _found((v as Dictionary).get(path[i]) if v is Dictionary else null, path, i + 1, want)


static func _is(v: Variant, want: Variant) -> bool:
	var none: bool = Used.says_nothing(v) or (v is bool and not v) or ((v is float or v is int) and float(v) == 0.0)
	if want is String:
		return none if want == "unset" else not none if want == "set" else v is String and v == want
	return (v is float or v is int) and float(v) >= float(want)
