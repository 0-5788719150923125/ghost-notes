extends FormatPart
class_name LaidTopPart

## LaidTopPart - a show at a crowded top laid from its recipe ([LaidTop], data/layouts/): the top stood by the format's [SetPart]
## (its generator `laid_top`) for the labels the script names, what it works, the night's number and what the note chose for its
## things, stood again whenever one of those changes while the reading is kept where it is; what its things have printed on them
## drawn here (the recipe's `faces`), a printed page's dates counted from the document's `night`; and every other part handed
## what the note keeps of the things (its `took_makes(makes)`: a screen's color, a trace's). Each frame, once every part has
## advanced - the camera first - the world is posed whole with what the parts feed it ([method Format.part_frame]). Written last
## in its definition. A pure function of show time.
##
## Test: tests/world/laid_top_unit.gd, tests/legacy/bespoke/dispatch_check.gd (a desk's).

const Macros := preload("res://src/core/macros.gd")

const FIELDS := {
	"recipe": {"label": "Recipe", "type": "ref", "to": "layouts", "default": "", "blurb": "The top it is, data/layouts/."},
}

## What is chosen for its things, as it was last stood ([method LaidTop.makes_of]), and the top standing (null before).
var makes := {}
var top: LaidTop = null

var _labels := PackedStringArray()
var _wants := {}                        # the things the script uses that only some tops have
var _seed := 1
var _built_for := ""
var _printed := {}                      # each name its things are printed by -> its [Faces.Shown]
var _dated := {}                        # ...and what of it is counted from the night
var _night := "?"                       # the night last printed; none yet


func mount(_st: SubViewport) -> void:
	format.poses_parts = false
	var faces: Dictionary = Layout.recipe(_recipe()).get("faces", {})
	for k: String in faces:
		var row: Dictionary = faces[k]
		_printed[k] = Faces.shown(self, Data.read("faces", String(row["face"])))
		if row.has("dated"):
			_dated[k] = row["dated"]


func _recipe() -> String:
	return String(setting("recipe"))


## What the Environment's air is laid out for: the eye and lens the whole top is seen by.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var home := LaidTop.home_of(_recipe())
	var eye: Vector3 = home["eye"]
	return {"camera": Transform3D(Basis.looking_at((home["aim"] as Vector3) - eye, Vector3.UP), eye), "fov": float(home["fov"])}


# --- what it is stood for --------------------------------------------------------------------------------------------------

## The document's night (`YYYY-MM-DD`; tonight for anything else), which its printed dates are counted from.
func took_document(d: Dictionary, _changed: PackedStringArray) -> void:
	var night := String(d.get("night", ""))
	if night == _night:
		return
	_night = night
	var day := Macros.date_of(night)
	if day.is_empty():
		day = Macros.tonight()
	for k: String in _dated:
		(_printed[k] as Faces.Shown).fill(dates(_dated[k], day))


## What [param rows] (a face's `dated`: `{name: {days, as}}`) fill a face printed round [param day] with: the date so many `days`
## from it, written `as` a pattern ([method Macros.written]), or counted from the first of 1970 where it says none.
static func dates(rows: Dictionary, day: Dictionary) -> Dictionary:
	var out := {}
	for name: String in rows:
		var row: Dictionary = rows[name]
		var then := Macros.shifted(day, int(row.get("days", 0)))
		out[name] = Macros.written(then, String(row["as"])) if row.has("as") \
			else float(Macros.days_between({"year": 1970, "month": 1, "day": 1}, then))
	return out


## What the document gives beside the script ([ScriptPart]): what is chosen for the things, stood again where that changed while
## the same script plays ([param again]).
func given(told: Dictionary, again: bool) -> void:
	var chosen := LaidTop.makes_of(_recipe(), told)
	if chosen == makes:
		return
	makes = chosen
	if again:
		_stand()


## The script read ([method Format.part_took]): the labels it names and what it works.
func took(parsed: Dictionary, seed: int, _fresh: bool) -> void:
	_wants = parsed["wants"]
	_labels = parsed["phones"]
	_seed = seed
	_stand()


## Laid again by number [param seed] while the note plays ([ScriptPart]).
func reseed(seed: int) -> void:
	_seed = seed
	_stand()


## The top asked for as it is wanted now, where that is not how it was last asked for: on a worker while the show waits, or at
## once where pictures wait for what is built ([method SetPart.restand]).
func _stand() -> void:
	var key := "%s|%d|%s|%s" % [",".join(_labels), _seed, ",".join(PackedStringArray(_wants.keys())), JSON.stringify(makes)]
	if key == _built_for:
		return
	_built_for = key
	var pictures := {}
	for k: String in _printed:
		pictures[k] = (_printed[k] as Faces.Shown).texture()
	for p in format.parts:
		if p.has_method("took_makes"):
			p.call("took_makes", makes)
	format.asked("generate", [{"labels": _labels, "seed": _seed, "tex": pictures, "wants": _wants.duplicate(),
		"makes": makes.duplicate(true)}])


## The top its set part stood: the eye put where it looks at once, and what follows from where things stand planned again.
func stood(on: Dictionary) -> void:
	top = (on.get("generated", {}) as Dictionary).get("desk") as LaidTop
	if top == null:
		return
	for p in format.parts:
		if p.has_method("snap"):
			p.call("snap")
	var spine := SpineState.of(format)
	if spine != null and spine.built_n > 0:
		format.part_by("spine").call(&"plan_after")


## The world posed whole, once every part has advanced.
func after_advance(_delta: float) -> void:
	if top != null:
		format.part_frame(format.now())
