extends RefCounted
class_name DeliveryCurves

## DeliveryCurves - the pitch, or a quality of the voice, a delivery draws on PLACES of the words it covers: each clause's last
## syllable, every sentence's first word, a whole clause. A delivery's spec ([method DeliveryBank.spec_of]) holds them in
## `curves`, each a row
##
##   {of: "clause", at: "last syllable", points: [[0.0, 0.0], [0.4, 4.0], [1.0, 4.0]], flatten: 1.0, hold: 0.15}
##   {axis: "fry", of: "sentence", at: "last syllable", points: [[0.0, 0.0], [0.4, 1.0], [1.0, 1.0]], flatten: 0.0, hold: 0.1}
##
## - `axis` what it draws: the pitch where it says none, or an axis of the bank's that is `placed` ([constant DeliveryBank.AXES]),
##   its points then in that axis's units, added to what the axis is over the stretch;
## - `of` ([constant OF]) the pieces its words are cut into, `at` ([constant AT]) the place in each, `points` semitones from where
## the voice would be, along that place (0 to 1), eased between; `flatten` how much of the voice's own melody there is taken out;
## `hold` the seconds that place is held longer: a level pitch's vowel, else the last of its voice (hosts/voice/inflection.py).
##
## [method lay] puts each on its words as the voice host reads it (a token's `curves`, hosts/voice/inflection.py): one on a word
## or a syllable whole, one over several words cut into a slice a word (`wide`), so it reads the same wherever a take is cut.
## Pure.

## What a stretch is cut into: a clause ends at any mark, a sentence at its own, and both where the stretch does.
const OF := {
	"word": {"label": "every word", "blurb": "Each word of the stretch."},
	"clause": {"label": "every clause",
		"blurb": "Each run of words up to a comma, colon, semicolon or sentence end, or to the stretch's end."},
	"sentence": {"label": "every sentence",
		"blurb": "Each run of words up to a full stop, question or exclamation mark, or to the stretch's end."},
	"stretch": {"label": "the stretch", "blurb": "All the words the delivery covers, as one."},
}
## The place in each piece.
const AT := {
	"whole": {"label": "All", "blurb": "The whole piece, its first sound to its last."},
	"first word": {"label": "First word", "blurb": "Its first word."},
	"last word": {"label": "Last word", "blurb": "Its last word."},
	"first syllable": {"label": "First syllable", "blurb": "The first syllable of its first word, from the vowel."},
	"stressed syllable": {"label": "Stressed syllable",
		"blurb": "The stressed syllable of its last word (of each word, for every word), from the vowel."},
	"last syllable": {"label": "Last syllable", "blurb": "The last syllable of its last word, from the vowel to the word's end."},
}
## The curves a new one starts from in the Lab.
const STARTS := {
	"level": {"label": "Level", "points": [[0.0, 0.0], [1.0, 0.0]]},
	"up": {"label": "Up and held", "points": [[0.0, 0.0], [0.4, 3.0], [1.0, 3.0]]},
	"down": {"label": "Down and held", "points": [[0.0, 0.0], [0.4, -3.0], [1.0, -3.0]]},
	"settle": {"label": "Settle", "points": [[0.0, 0.0], [0.15, 2.5], [0.7, 0.0], [1.0, -3.0]]},
	"hill": {"label": "Hill", "points": [[0.0, 0.0], [0.4, 4.0], [1.0, -2.0]]},
	"slide": {"label": "Slide", "points": [[0.0, 3.0], [1.0, -4.0]]},
	"swoop": {"label": "Swoop", "points": [[0.0, 0.0], [0.35, -3.0], [1.0, 4.0]]},
	"bounce": {"label": "Bounce", "points": [[0.0, 0.0], [0.25, 3.0], [0.5, 0.0], [0.75, 3.0], [1.0, 0.0]]},
}
## The marks that end a sentence.
const SENTENCE_ENDS := [".", "?", "!"]
const MOST_SEMIS := 12.0
const PITCH := "pitch"
const MOST_HOLD := 1.0
## The host's name for each place within a word (inflection.py `CURVE_AT`).
const HOST_AT := {"first syllable": "first", "stressed syllable": "stress", "last syllable": "last"}
## The points a slice of a wide curve is read at, its ends with them.
const SLICE := 5


## The curves [param list] gives, each made whole and held to its limits; one that names no place, or does nothing, left out.
static func clean(list: Variant) -> Array:
	var out: Array = []
	for c: Variant in (list if list is Array else []):
		if not (c is Dictionary):
			continue
		var of := String((c as Dictionary).get("of", "clause"))
		var at := String((c as Dictionary).get("at", "whole"))
		if not OF.has(of) or not AT.has(at):
			continue
		var axis := axis_of(c)
		if not axes().has(axis):
			continue
		if of == "word" and at.ends_with(" word"):
			at = "whole"
		var held := bounds(axis)
		var points: Array = []
		for p: Variant in ((c as Dictionary).get("points") if (c as Dictionary).get("points") is Array else []):
			if p is Array and (p as Array).size() >= 2 and _number(p[0]) and _number(p[1]):
				points.append([clampf(float(p[0]), 0.0, 1.0), clampf(float(p[1]), held.x, held.y)])
		points.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var hold := clampf(_num(c, "hold", 0.0), 0.0, MOST_HOLD) if not is_wide(of, at) else 0.0
		if points.is_empty() and hold <= 0.0:
			continue
		var row := {"of": of, "at": at, "points": points,
			"flatten": clampf(_num(c, "flatten", flatten_for(of, at)), 0.0, 1.0) if axis == PITCH else 0.0, "hold": hold}
		if axis != PITCH:
			row["axis"] = axis
		out.append(row)
	return out


## What a curve may draw: the pitch, then every axis of the bank's that is `placed`, key -> `{label, blurb}`.
static func axes() -> Dictionary:
	var out := {PITCH: {"label": "Pitch", "blurb": "The voice's melody there, in semitones from where it would be."}}
	for k: Variant in DeliveryBank.AXES:
		if bool((DeliveryBank.AXES[k] as Dictionary).get("placed", false)):
			out[k] = DeliveryBank.AXES[k]
	return out


## What curve [param c] draws: a key of [method axes].
static func axis_of(c: Dictionary) -> String:
	return String(c.get("axis", PITCH))


## The least and the most a curve of [param axis] is drawn at.
static func bounds(axis: String) -> Vector2:
	if axis == PITCH:
		return Vector2(-MOST_SEMIS, MOST_SEMIS)
	return Vector2(float(DeliveryBank.AXES[axis]["lo"]), float(DeliveryBank.AXES[axis]["hi"]))


## The unit a curve of [param axis] is drawn in, "" for a plain number.
static func unit_of(axis: String) -> String:
	return "st" if axis == PITCH else String(DeliveryBank.AXES[axis]["unit"])


## Whether [param c], as [method lay] puts it on a word, is that word's accent: its pitch, and of the word alone.
static func accents(c: Dictionary) -> bool:
	return axis_of(c) == PITCH and not c.has("wide")


## How much of the voice's own melody a curve takes out where it does not say: most of it on a word or a syllable, none over
## more.
static func flatten_for(of: String, at: String) -> float:
	return 0.0 if is_wide(of, at) else 0.8


## Whether a curve of [param of] at [param at] runs over several words.
static func is_wide(of: String, at: String) -> bool:
	return at == "whole" and of != "word"


## What in [param list] no curve takes ([method clean] leaves it out), in a few words each.
static func unknown_in(list: Variant) -> Array:
	var out: Array = []
	for c: Variant in (list if list is Array else []):
		if not (c is Dictionary):
			out.append("a curve that is no object")
			continue
		for k: Variant in c:
			if not String(k) in ["axis", "of", "at", "points", "flatten", "hold"]:
				out.append("a curve's " + String(k))
		if not OF.has(String((c as Dictionary).get("of", "clause"))):
			out.append("a curve of " + String(c["of"]))
		if not AT.has(String((c as Dictionary).get("at", "whole"))):
			out.append("a curve at " + String(c["at"]))
		if not axes().has(axis_of(c)):
			out.append("a curve of the axis %s: it is moved over the whole stretch alone" % axis_of(c)
				if DeliveryBank.AXES.has(axis_of(c)) else "a curve of the axis " + axis_of(c))
	return out


## [param list] said [param deg] times as much: what it draws and its holds.
static func scaled(list: Array, deg: float) -> Array:
	var out: Array = []
	for c: Dictionary in list:
		var d := c.duplicate(true)
		var held := bounds(axis_of(c))
		for p: Array in d["points"]:
			p[1] = clampf(float(p[1]) * deg, held.x, held.y)
		d["hold"] = clampf(float(d["hold"]) * deg, 0.0, MOST_HOLD)
		out.append(d)
	return out


## Curve [param c] in a few words, as a list shows it: "last syllable of every clause 0 → +4 st, held 0.15 s", "fry on the last
## syllable of every sentence 0 → 1".
static func line_of(c: Dictionary) -> String:
	var of := String(OF[c["of"]]["label"])
	var at := String(AT[c["at"]]["label"]).to_lower()
	var out := of if at == "all" else "%s of %s" % [at, of]
	var axis := axis_of(c)
	if axis != PITCH:
		out = "%s on %s" % [String(DeliveryBank.AXES[axis]["label"]).to_lower(), out if at == "all" else "the " + out]
	# a quality with no under to it says its numbers plain
	var signed := bounds(axis).x < 0.0
	var points: Array = c["points"]
	if not points.is_empty():
		var said := PackedStringArray()
		for p: Array in points:
			var v := (("%+.1f" if signed else "%.1f") % float(p[1])).trim_suffix(".0")
			v = "0" if v in ["+0", "-0"] else v
			if said.is_empty() or said[said.size() - 1] != v:
				said.append(v)
		out += (" %s %s" % [" → ".join(said), unit_of(axis)]).rstrip(" ")
	if float(c["hold"]) > 0.0:
		out += ", held %s s" % String.num(float(c["hold"]), 2)
	return out


## Curves [param list] laid on the words [param idx] (places in [param tokens], in order) of a stretch: [param put] handed each
## `(token, curve)` as the host reads it. [param syl] is the syllables of each token, [param share] the share of the delivery
## heard at 0 to 1 along the stretch (its shape), which scales each piece's curve.
static func lay(list: Array, tokens: Array, idx: Array, syl: Array, share: Callable, put: Callable) -> void:
	if list.is_empty() or idx.is_empty():
		return
	var total := _syllables(idx, syl)
	for c: Dictionary in list:
		var before := 0.0
		for piece: Array in pieces(tokens, idx, String(c["of"])):
			var long := _syllables(piece, syl)
			var w := float(share.call((before + long * 0.5) / total))
			before += long
			var one: Dictionary = scaled([c], w)[0]
			if is_wide(String(c["of"]), String(c["at"])):
				_lay_wide(one, piece, syl, long, put)
				continue
			var at := String(c["at"])
			var k := int(piece[0]) if at.begins_with("first") else int(piece[piece.size() - 1])
			var row := {"at": String(HOST_AT.get(at, "word")), "points": _rounded(one["points"])}
			if float(one["flatten"]) > 0.0 and not (one["points"] as Array).is_empty():
				row["flatten"] = float(one["flatten"])
			if float(one["hold"]) > 0.0:
				row["hold"] = snappedf(float(one["hold"]), 0.001)
			if axis_of(one) != PITCH:
				row["axis"] = axis_of(one)
			put.call(k, row)


## A curve over the words [param piece], a slice on each by its syllables.
static func _lay_wide(c: Dictionary, piece: Array, syl: Array, long: float, put: Callable) -> void:
	var at := 0.0
	for k: Variant in piece:
		var to := at + float(syl[int(k)])
		var points: Array = []
		for i in SLICE:
			var u := float(i) / float(SLICE - 1)
			points.append([u, value_at(c["points"], lerpf(at, to, u) / long)])
		var row := {"at": "word", "points": _rounded(points), "wide": true}
		if float(c["flatten"]) > 0.0:
			row["flatten"] = float(c["flatten"])
		if axis_of(c) != PITCH:
			row["axis"] = axis_of(c)
		put.call(int(k), row)
		at = to


## The words [param idx] of [param tokens] cut into what [param of] says, each a list of places: none empty. A place missing
## between two (words said another way) ends a piece as a mark does.
static func pieces(tokens: Array, idx: Array, of: String) -> Array:
	var out: Array = []
	var now: Array = []
	for i in idx.size():
		var k := int(idx[i])
		if not String((tokens[k] as Dictionary).get("text", "")).strip_edges().is_empty():
			now.append(k)
		var punct := String((tokens[k] as Dictionary).get("punct", ""))
		var ends := of == "word" or (of == "clause" and not punct.is_empty()) \
			or (of in ["clause", "sentence"] and punct in SENTENCE_ENDS) \
			or (i + 1 < idx.size() and int(idx[i + 1]) != k + 1)
		if ends and not now.is_empty():
			out.append(now)
			now = []
	if not now.is_empty():
		out.append(now)
	return out


## [param points] read at [param x]: eased between, held past the ends, as the host reads a word's.
static func value_at(points: Array, x: float) -> float:
	if points.is_empty():
		return 0.0
	if x <= float(points[0][0]):
		return float(points[0][1])
	for i in range(1, points.size()):
		var a: Array = points[i - 1]
		var b: Array = points[i]
		if x <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), smoothstep(float(a[0]), float(b[0]), x)) if float(b[0]) > float(a[0]) \
				else float(b[1])
	return float(points[points.size() - 1][1])


static func _syllables(idx: Array, syl: Array) -> float:
	var n := 0.0
	for k: Variant in idx:
		n += float(syl[int(k)])
	return maxf(n, 1e-6)


static func _rounded(points: Array) -> Array:
	return points.map(func(p: Array) -> Array: return [snappedf(float(p[0]), 0.001), snappedf(float(p[1]), 0.001)])


static func _number(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]


static func _num(c: Dictionary, key: String, default: float) -> float:
	return float(c[key]) if _number(c.get(key)) else default
