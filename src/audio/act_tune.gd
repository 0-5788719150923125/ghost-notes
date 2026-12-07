extends RefCounted
class_name ActTune

## ActTune - the knobs of an act's sound, as its words set them: each LAYER (every contact of one kind, or every hit, `hit`) takes
## the hands set's `tune` knobs (its level, a low cut, a high cut, a tilt) and its own (`kinds.K.knobs`, `hit.knobs`: the numbers
## its model is made from), each a row `{label, blurb, value, lo, hi, unit}` of data/sounds/hands.json, which the music host
## reads too (hosts/music/contact.py). A piece of an act's words `LAYER KNOB NUMBER [UNIT]` (`slosh level -18 dB`, `slosh wash
## 0.1`, `hit ring 1.5`) sets one ([method take]); the act's sound is made with them (its spec's `tune`, `{layer: {knob:
## number}}`). A layer or knob there is not, or a number outside its row, is said, never guessed at.
##
## Pure; read once. Test: tests/audio/act_tune_unit.gd.

const SET_FILE := "res://data/sounds/hands.json"
## The units a number may be written with, and what each multiplies it by.
const UNITS := {"db": 1.0, "hz": 1.0, "khz": 1000.0, "x": 1.0, "m/s": 1.0, "/s": 1.0, "m": 1.0}

static var _set: Dictionary = {}


static func _hands() -> Dictionary:
	if _set.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SET_FILE))
		_set = d if d is Dictionary else {}
		if _set.is_empty():
			push_error("ActTune: %s could not be read" % SET_FILE)
	return _set


## Every layer, by key, as its row is (`{label, blurb, knobs}`): each kind of contact, then `hit`.
static func layers() -> Dictionary:
	var h := _hands()
	var out: Dictionary = (h.get("kinds", {}) as Dictionary).duplicate()
	out["hit"] = h.get("hit", {})
	return out


## Every knob layer [param layer] takes, by key: the set's `tune` knobs, then its own ({} for no such layer).
static func knobs(layer: String) -> Dictionary:
	var row: Variant = layers().get(layer)
	if not (row is Dictionary):
		return {}
	var out: Dictionary = ((_hands().get("tune", {}) as Dictionary).get("knobs", {}) as Dictionary).duplicate()
	out.merge((row as Dictionary).get("knobs", {}), true)
	return out


## Piece [param piece] of an act's words (lower case, trimmed) read as a knob: `{layer, knob, value}` where it sets one, `{why}`
## where it names a layer but is no knob of it as written (the words to say why), {} where it names no layer.
static func take(piece: String) -> Dictionary:
	var words := piece.strip_edges().to_lower().split(" ", false)
	if words.size() < 2 or not layers().has(words[0]):
		return {}
	var layer := String(words[0])
	var rows := knobs(layer)
	var knob := String(words[1])
	if not rows.has(knob):
		return {"why": "%s (%s has no such knob)" % [piece, layer]}
	if words.size() < 3:
		return {"why": "%s (a number for its %s)" % [piece, knob]}
	var num := " ".join(words.slice(2)).replace(" ", "")
	var times := 1.0
	for u: Variant in UNITS:
		if num.ends_with(String(u)) and num.trim_suffix(String(u)).is_valid_float():
			times = float(UNITS[u])
			num = num.trim_suffix(String(u))
			break
	if not num.is_valid_float():
		return {"why": "%s (a number for its %s)" % [piece, knob]}
	var v := float(num) * times
	var row: Dictionary = rows[knob]
	if v < float(row["lo"]) or v > float(row["hi"]):
		return {"why": "%s (its %s is %s to %s)" % [piece, knob, _num(float(row["lo"])), _num(float(row["hi"]))]}
	return {"layer": layer, "knob": knob, "value": v}


## Every knob as an agent is told them (rules/agents/refine.yaml `knobs`): `{layer, knob, label, blurb, unit, lo, hi, value}`
## each, layer by layer, the shared ones under `every`.
static func told() -> Array:
	var out: Array = []
	var shared: Dictionary = (_hands().get("tune", {}) as Dictionary).get("knobs", {})
	for k: Variant in shared:
		out.append(_told("every", String(k), shared[k]))
	var ls := layers()
	for layer: Variant in ls:
		var own: Dictionary = (ls[layer] as Dictionary).get("knobs", {})
		for k: Variant in own:
			out.append(_told(String(layer), String(k), own[k]))
	return out


## Every layer as an agent is told them: `{layer, label, blurb}`.
static func layers_told() -> Array:
	var out: Array = []
	var ls := layers()
	for layer: Variant in ls:
		out.append({"layer": layer, "label": String((ls[layer] as Dictionary).get("label", layer)),
			"blurb": String((ls[layer] as Dictionary).get("blurb", ""))})
	return out


static func _told(layer: String, knob: String, row: Dictionary) -> Dictionary:
	return {"layer": layer, "knob": knob, "label": String(row["label"]), "blurb": String(row["blurb"]),
		"unit": String(row["unit"]),
		"lo": _num(float(row["lo"])), "hi": _num(float(row["hi"])), "value": _num(float(row["value"]))}


## [param v] as a person writes it: no trailing zeros.
static func _num(v: float) -> String:
	var t := String.num(v, 4)
	return t.trim_suffix(".0") if t.ends_with(".0") else t
