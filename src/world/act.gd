extends RefCounted
class_name Act

## Act - one beat's work on a set's things, typed ([method Motions.sanitize_acts] makes it from what the puppeteer wrote,
## `acts.json`; a format's part hands it found, [method WorkPart.looked]): its name, what it is about, the beat it is in ("intro",
## "close" or a beat's place), the painting layers it was made from, how long it takes (`under`: as long as the words under it),
## its tracks ([ActTrack]) and its cues ([ActCue]). What is worked out of it beside its length - how long it takes at a hand's
## pace (`natural`), the least it can be quickened to, and how much of it is trips and moves no extra time slows (`fixed`) - is
## kept here as the acts are taken and fitted, never once they are bound.

var name := ""
var about := ""
var beat := ""
var layers := PackedStringArray()
var length := 6.0
var under := false
var tracks: Array[ActTrack] = []
var cues: Array[ActCue] = []
var has_natural := false
var natural := 0.0
var min_length := 0.0
var fixed := 0.0


## An act found already ([method WorkPart.looked]): named [param act_name], working [param list].
static func found(act_name: String, list: Array[ActTrack]) -> Act:
	var a := Act.new()
	a.name = act_name
	a.tracks = list
	return a


## Keep [param seconds] as what it takes at a hand's pace, and [param least] as the least it can be quickened to.
func keep_natural(seconds: float, least: float) -> void:
	natural = seconds
	has_natural = true
	min_length = least


## A copy of this act: its tracks each a copy of its own.
func copy() -> Act:
	var a := Act.new()
	a.name = name
	a.about = about
	a.beat = beat
	a.layers = layers.duplicate()
	a.length = length
	a.under = under
	var ts: Array[ActTrack] = []
	for t in tracks:
		ts.append(t.copy())
	a.tracks = ts
	a.cues = cues.duplicate()
	a.has_natural = has_natural
	a.natural = natural
	a.min_length = min_length
	a.fixed = fixed
	return a


## The act as it is written out (a test, a tool's words, a key of what the acts are).
func to_dict() -> Dictionary:
	var out := {"name": name, "about": about, "beat": beat, "length": length, "under": under,
		"tracks": tracks.map(func(t: ActTrack) -> Dictionary: return t.to_dict()),
		"cues": cues.map(func(c: ActCue) -> Dictionary: return c.to_dict())}
	if not layers.is_empty():
		out["layers"] = Array(layers)
	if has_natural:
		out["_natural"] = natural
		out["_min_length"] = min_length
	if fixed > 0.0:
		out["_fixed"] = fixed
	return out
