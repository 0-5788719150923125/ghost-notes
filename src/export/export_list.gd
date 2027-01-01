extends RefCounted
class_name ExportList

## ExportList - the videos a note is exported as, each an entry of its Upload card: its shape, quality and length, how it closes,
## and where it goes up once it is saved. Plain data, in the note's `youtube: exports:`, each field left out at its default:
##
##   {frame, quality, length, fade, sides, to}
##
## `frame` and `quality` left out are the show's own frame and that frame's usual preset. A LONGER LENGTH THAN THE SHOW'S is the
## show played on past its end: the longest of them is how long the show plays ([method longest], [member ShowFeed.played_past]),
## and each shorter one is cut at its own ([method length_of]).
##
## The entries are shown by [ExportRows] and made by [Exporter]. Test: tests/export/export_list_unit.gd.

const KEY := "exports"
## Where an export can go up, in the order they are offered.
const TARGETS := {"youtube": "YouTube", "tiktok": "TikTok"}
const LENGTH_MOST := 3600.0
const FADE_MOST := 60.0
## A frame as a person reads it.
const SHAPES := {"landscape": "Horizontal", "portrait": "Vertical", "standard": "Standard"}


## The rows of entry [param e] on a show of [param frame] that can be exported in [param frames], [param own] seconds long (0 not
## known) and closing over [param outro].
static func rows(e: Dictionary, frame: String, frames: PackedStringArray, own: float, outro: float) -> Dictionary:
	var shapes := PackedStringArray([frame])
	for f in frames:
		if f != frame:
			shapes.append(f)
	var tags := []
	var labels := {}
	for q: Dictionary in Exporter.qualities_for(frame_of(e, frame)):
		tags.append(String(q["tag"]))
		labels[String(q["tag"])] = String(q["label"])
	var out := {
		"frame": {"type": "choice", "label": "Shape", "options": Array(shapes), "labels": SHAPES, "default": frame,
			"blurb": "The shape of the video. Horizontal shows the whole width of the scene."},
		"quality": {"type": "choice", "label": "Quality", "options": tags, "labels": labels,
			"default": tags[Exporter.DEFAULT_QUALITY], "blurb": "Its size and frames a second."},
		"length": {"type": "seconds", "label": "Length (s)", "min": 0.0, "max": LENGTH_MOST, "step": 0.5, "default": own,
			"blurb": "How long it runs. Longer than the show, the show plays on past its end, live too, and the shorter videos stop where it ends."},
	}
	if length_of(e, own) > own:
		out["fade"] = {"type": "seconds", "label": "Fade out (s)", "min": 0.5, "max": FADE_MOST, "step": 0.1,
			"default": maxf(outro, 0.5),
			"blurb": "How long this longer video takes to go to black at its end."}
	if frame == "portrait" and frame_of(e, frame) == "landscape":
		out["sides"] = {"type": "toggle", "label": "Ghosted", "default": false,
			"blurb": "The vertical picture in the middle, a faint ghost of what lies past its sides beside it, in place of the whole wide scene."}
	for k: String in TARGETS:
		out[k] = {"type": "toggle", "label": TARGETS[k], "default": false, "blurb": "Send it to %s once it is saved."
			% TARGETS[k]}
	return out


static func frame_of(e: Dictionary, frame: String) -> String:
	return String(e.get("frame", frame))


## The preset entry [param e] is made at: its frame's usual one where it names none of that frame's.
static func quality_of(e: Dictionary, frame: String) -> Dictionary:
	var list := Exporter.qualities_for(frame_of(e, frame))
	for q: Dictionary in list:
		if String(q["tag"]) == String(e.get("quality", "")):
			return q
	return list[Exporter.DEFAULT_QUALITY]


static func to_of(e: Dictionary) -> Array:
	var to: Variant = e.get("to", [])
	return TARGETS.keys().filter(func(k: String) -> bool: return to is Array and (to as Array).has(k))


## How long entry [param e] runs of a show [param own] seconds long: never shorter than it; 0 for one with no length set,
## which ends where its words do.
static func length_of(e: Dictionary, own: float) -> float:
	return maxf(float(e.get("length", 0.0)), own) if own > 0.0 else 0.0


## The longest of [param list] where it is longer than the show's [param own] seconds: `{length, fade}` (fade 0 for the show's
## outro), {} for none.
static func longest(list: Array, own: float) -> Dictionary:
	var out := {}
	for e: Dictionary in list:
		if length_of(e, own) > maxf(own, float(out.get("length", 0.0))):
			out = {"length": length_of(e, own), "fade": float(e.get("fade", 0.0))}
	return out


## Where any of [param list] goes up.
static func targets(list: Array) -> Array:
	return TARGETS.keys().filter(func(k: String) -> bool:
		return list.any(func(e: Dictionary) -> bool: return to_of(e).has(k)))


## What entry [param e] is called among the others.
static func name_of(e: Dictionary, frame: String) -> String:
	return String(SHAPES.get(frame_of(e, frame), frame_of(e, frame).capitalize())) + (", ghosted" if sides(e, frame) else "")


static func sides(e: Dictionary, frame: String) -> bool:
	return bool(e.get("sides", false)) and frame == "portrait" and frame_of(e, frame) == "landscape"


## Entry [param e] in a line: its size, its length and where it goes.
static func line_of(e: Dictionary, frame: String, own: float) -> String:
	var q := quality_of(e, frame)
	var parts := PackedStringArray(["%d x %d" % [int(q["w"]), int(q["h"])]])
	if length_of(e, own) > 0.0:
		parts.append(Clock.text(length_of(e, own)))
	var to := to_of(e).map(func(k: String) -> String: return String(TARGETS[k]))
	parts.append("to " + " and ".join(PackedStringArray(to)) if not to.is_empty() else "only saved")
	return ", ".join(parts)


## What a file of entry [param e] says after the show's name: nothing for one of the show's own shape.
static func suffix_of(e: Dictionary, frame: String) -> String:
	return " (%s)" % name_of(e, frame).to_lower().replace(",", "") if frame_of(e, frame) != frame else ""


## The file entry [param e] is saved as beside [param first], the file entry [param of] was: one not there yet.
static func beside(first: String, of: Dictionary, e: Dictionary, frame: String) -> String:
	var base := first.get_basename().trim_suffix(suffix_of(of, frame)) + suffix_of(e, frame)
	var out := base + ".mp4"
	var n := 2
	while out == first or FileAccess.file_exists(out):
		out = "%s %d.mp4" % [base, n]
		n += 1
	return out


## What entry [param e] goes up as, from [param meta], what the card says of the show's upload: its own targets alone. One of
## another shape than the show's keeps its result in a record of its own. {} for nothing to send.
static func meta_of(meta: Dictionary, e: Dictionary, frame: String) -> Dictionary:
	if meta.is_empty() or meta.has("refused") or to_of(e).is_empty():
		return {}
	var out := meta.duplicate()
	out["targets"] = to_of(e)
	if not to_of(e).has("tiktok"):
		out.erase("tiktok")
	var rec := str(out.get("record", ""))
	if not rec.is_empty() and frame_of(e, frame) != frame:
		out["record"] = wide_record(rec)
	return out


## The record beside [param rec] of the uploads in another shape than the show's.
static func wide_record(rec: String) -> String:
	return rec.get_basename() + "_wide." + rec.get_extension()


## The entries of block [param b]: its own, or what a block that says `upload`, `targets` and `wide` comes to.
static func read(b: Dictionary) -> Array:
	if b.get(KEY) is Array:
		return (b[KEY] as Array).filter(func(e: Variant) -> bool: return e is Dictionary).duplicate(true)
	var out: Array = []
	var up := bool(b.get("upload", false))
	var wide := bool(b.get("wide", false))
	if up or wide:
		out.append({"to": Array(b["targets"]) if b.get("targets") is Array else ["youtube"]} if up else {})
	if wide:
		var e := {"frame": "landscape", "sides": true}
		if float(b.get("wide_length", 0.0)) > 0.0:
			e["length"] = float(b["wide_length"])
		if up and (out[0]["to"] as Array).has("youtube"):
			e["to"] = ["youtube"]
		out.append(e)
	return out


## [param list] with [param k] of its entry [param i] set to [param v], null for its default.
static func put(list: Array, i: int, k: String, v: Variant) -> Array:
	var out := list.duplicate(true)
	var e: Dictionary = out[i]
	if TARGETS.has(k):
		var to := to_of(e).filter(func(t: String) -> bool: return t != k)
		if v == true:
			to.append(k)
		e["to"] = to
		e["to"] = to_of(e)
		if to.is_empty():
			e.erase("to")
	elif v == null:
		e.erase(k)
	else:
		e[k] = v
	# (a shape's presets are its own)
	if k == "frame":
		e.erase("quality")
	return out
