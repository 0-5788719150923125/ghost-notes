extends Node2D
class_name Format

## Format - what the show is carried on: the presentation axis.
##
## The [Director] paints one scene full-bleed and cuts to the next; a format makes that choice
## addressable. The plain [Format] is that behavior and the default (Full frame and Auto: definitions made of nothing more);
## the comic's parts cast the same scenes into the panels of an open book ([FramedScenesPart]) and fly a camera over it.
##
## A format is not a mode: a mode decides what drives the show (a song, a storyboard, a written
## script), a format decides what it is presented as. They are independent axes, so every mode gets
## every format.
##
## The contract is four small vetoes rather than a rendering interface, so the Director never learns
## what a comic is:
##
##   host_for(incoming)   - the node an arriving scene is added to. `full` returns the stage.
##   style_for(style)     - veto on the transition style the Director chose.
##   hold_outgoing()      - true when the leaving scene must not fade out (its panel stays drawn).
##   owns_bookend()       - true when the format applies the whole-show fade itself.
##
## A format is a Node2D mounted inside the stage SubViewport, so the stage governor stops the format
## and every panel viewport under it together.

## The formats are DATA: one definition a format, `data/formats/KEY.json` ([member REGISTRY]; next/formats_as_data.md), read
## through [Data] against [constant SCHEMA]. Adding a presentation is a definition there, never new control flow in the Director.
## Keys are what `--format NAME`, `[director] format` in `user://ghost.cfg` and a note's `format: use:` take. Every row without a
## `mode` is a format of the Format card ([FormatCard]): its shared rows are shown by `uses` and its own by its parts' `card`
## ([constant FormatPart.PARTS]). A definition names everything by key, never a path.
## A part as a definition writes it.
const PART_ROW := {"type": "record", "fields": {
	"part": {"type": "key", "required": true, "blurb": "A key of [constant FormatPart.PARTS]."},
	"settings": {"type": "map", "blurb": "Its settings, each a row of its part's `FIELDS` ([method assemble] checks them)."}}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "Its name in the Format picker."},
	"blurb": {"type": "text", "required": true, "blurb": "One line, for the picker's tooltip and docs/media.md."},
	"order": {"type": "whole", "blurb": "Where it stands in the Format picker."},
	"parts": {"type": "list", "blurb": "What it is made of ([method assemble]): one [Format] class for every format so made.",
		"of": PART_ROW},
	"set": {"type": "ref", "to": "sets",
		"blurb": "The place it is shown in, a set in data/sets/: its `parts` stand first, before the format's own ([method _read_all])."},
	"uses": {"type": "list", "of": {"type": "choice", "options": FEATURES},
		"blurb": "Which optional settings it uses, as the Format card's group names; a setting a format has no use for is hidden. `scenes`: it cuts the Director's scenes; `camera`: its shots steered by the Camera card's Severity; `illustrations`: the Pictures card stands; `handwriting`: the shared hand row; `ink`: a voice's pen color; `opening`: it draws an opening of its own through the intro hold ([Openings], [ShowOpening])."},
	"frames": {"type": "list", "of": {"type": "choice", "options": ["landscape", "standard", "portrait"]},
		"blurb": "The frames it can be shown in: landscape for every one, standard where a narrower view still holds it, portrait only where it was measured to work ([method Cameras.lens])."},
	"needs": {"type": "list", "of": {"type": "key"},
		"blurb": "What it needs from the note beyond a sound to cut on: a reading, or an `episode` (a table show's, which Table makes: offered to a note with one, and such a note is offered nothing else, [method offered])."},
	"about": {"type": "text", "blurb": "What its own rows say first on the Format card (what an episode in it is)."},
	"capabilities": {"type": "list", "of": {"type": "ref", "to": "capabilities"},
		"blurb": "What it asks of the platform ([Capabilities]); a format impossible here is grayed in the picker, saying why."},
	"intro_tip": {"type": "text", "blurb": "What the Intro & outro card's intro hold says under it."},
	"outro_tip": {"type": "text", "blurb": "What the Intro & outro card's outro hold says under it."},
	"follow": {"type": "map",
		"blurb": "How its camera follows what it turns to, as its own ([CameraFollow] settings; the Camera card's are laid over them, [method camera_follow]). A format without one flies no follow."},
	"mode": {"type": "key",
		"blurb": "The component it belongs to, which shows its readings in it (the table, the desk and the studio are Table's). Never remembered as the setting ([method pickable]); its component pins it for the session ([member Director.format_override]). Its parts may answer, for the agents who make an episode for it ([method answer]): `voiced`, `own_table`, `reader_marks` and `reader_rules`."},
	"own_set": {"type": "toggle",
		"blurb": "An episode shown in it is set by the format itself: no surface or room painted, nothing for a set dresser to build; its table is its `own_table` (its `sets_itself`)."},
	"own_work": {"type": "toggle",
		"blurb": "With `own_set`: its reader writes the work among its words, as the format's marks - no puppeteer blocks it (its `writes_work`)."},
	"episode_own": {"type": "list", "of": {"type": "record", "fields": {"part": {"type": "key"}, "field": {"type": "key"},
			"facet": {"type": "key"}}},
		"blurb": "What each episode keeps of its own rather than its note ([EpisodeOwn], [PartRows]): a setting of a part (`{part, field}`, a row its part marks `note`) or a facet of its things (`{facet}`, [Things])."},
	"bare": {"type": "toggle",
		"blurb": "It takes no settings: the Format card shows nothing under the picker, and picking it resets the Director's dials."},
	"title_at": {"type": "seconds",
		"blurb": "Where a show in it shows its title whole without an opening that titles it, seconds past its intro hold ([method title_at])."}}}
## A part's step this long or longer on the app's thread (ms) is said in the log ([method _slow]).
const SLOW_MS := 250

## The formats by key, in their `order` (the Format picker's), each its definition in data/formats/ - read once, as the class is
## first named, through [Data].
static var REGISTRY: Dictionary = _read_all()


static func _read_all() -> Dictionary:
	var found: Array = []
	for key: String in Data.keys("formats"):
		var d := Data.read("formats", key, SCHEMA)
		if not d.is_empty():
			found.append([float(d.get("order", 1000.0)), key, d])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and String(a[1]) < String(b[1])))
	var out := {}
	for e: Variant in found:
		var row: Dictionary = (e[2] as Dictionary).duplicate(true)
		if row.has("set"):
			row["parts"] = (Data.read("sets", String(row["set"])).get("parts", []) as Array).duplicate(true) + row["parts"]
		_opened(row)
		out[String(e[1])] = row
	return out


## EVERY FORMAT THAT TAKES SETTINGS OPENS AS ITS NOTE SAYS (the Intro & outro card's opening, [Openings]: the show's name over the
## picture out of focus, which is also the video's thumbnail): a definition [param row] that writes no `opening` part is given
## the plain one, which leaves the whole-show fade to whatever has it, and its `uses` names the opening. Nothing a new format has
## to remember.
static func _opened(row: Dictionary) -> void:
	if bool(row.get("bare", false)):
		return
	var parts: Array = row.get("parts", []) if row.get("parts") is Array else []
	if not parts.any(func(p: Variant) -> bool: return p is Dictionary and String((p as Dictionary).get("part", "")) == "opening"):
		row["parts"] = parts + [{"part": "opening", "settings": {"own_fade": false}}]
	var uses: Array = (row.get("uses", []) as Array).duplicate() if row.get("uses") is Array else []
	if not uses.has("opening"):
		uses.append("opening")
	row["uses"] = uses


## Where a show in [param key]'s format shows its title whole without an opening that titles it, seconds past its intro hold:
## its definition's `title_at` (the pop-up book's closed cover, its title and author on it), or -1 for none.
static func title_at(key: String) -> float:
	return float(Registry.field(REGISTRY, key, "title_at", -1.0)) if REGISTRY.has(key) else -1.0


## Does [param key]'s format take any settings? (A row's `bare`.)
static func takes_settings(key: String) -> bool:
	return not bool(Registry.field(REGISTRY, key, "bare", false))


## The media a picker offers a note that provides [param have] (a note with a song provides
## "audio"; a reading, "reading" too), in registry order - [method pickable] less what needs more. A
## table show's note ("episode") is offered Table's formats and only those: its words are an episode's,
## which no other format reads.
static func offered(have: Array) -> Array:
	var out: Array = []
	var episodic := have.has("episode")
	for k: Variant in REGISTRY:
		var needs: Array = Registry.field(REGISTRY, k, "needs", []) as Array
		if needs.has("episode") != episodic or (not episodic and not mode_of(k).is_empty()):
			continue
		var ok := true
		for n: Variant in needs:
			if not have.has(n):
				ok = false
		if ok:
			out.append(k)
	return out


## Format [param key]'s row of [member REGISTRY], {} for none.
static func row_of(key: String) -> Dictionary:
	return REGISTRY.get(key, {})


## The mode [param key]'s format belongs to (a row's `mode`), or "" for one every note may pick.
static func mode_of(key: String) -> String:
	return String(Registry.field(REGISTRY, key, "mode", ""))


## What an episode planned as [param plan] is shown in, a format of mode [param mode]: the one its plan names; with no plan, the
## one its note is shown in ([param meant]); [param mode] itself for one that names none, or one of another mode.
static func shown_in(plan: Variant, meant: String, mode: String) -> String:
	var named := String((plan as Dictionary).get("format", mode)) if plan is Dictionary else meant
	return named if mode_of(named) == mode else mode


static var _prints := {}
static var _prints_lock := Mutex.new()


## The rules format [param key]'s reader writes its marks under (its `reader_rules`, with nothing planned), as a fingerprint: ""
## where it has none. Worked out once a session: they are the app's own files.
static func rules_print(key: String) -> String:
	_prints_lock.lock()
	var held := String(_prints.get(key, "-"))
	_prints_lock.unlock()
	if held != "-":
		return held
	var told: Variant = answer(key, "reader_rules", [{}])
	held = String(told).sha256_text().left(16) if told is String and not String(told).is_empty() else ""
	_prints_lock.lock()
	_prints[key] = held
	_prints_lock.unlock()
	return held


## The keys a picker offers, in registry order: every format no mode owns.
static func pickable() -> Array:
	var out: Array = []
	for k: Variant in REGISTRY:
		if mode_of(k).is_empty():
			out.append(k)
	return out

## The groups a row's `uses` may name, each a group of the Format card's settings (the REGISTRY's note says what each is).
const FEATURES := ["scenes", "camera", "films", "illustrations", "handwriting", "ink", "opening"]
## A group no row names, answered from what it does: it flies a camera of its own (a `follow`) or plans its own shots (`camera`).
const FLIES := "follow"

static var _told := {}           # what [method uses] reported unknown, once each


## Does [param key]'s format use the [param feature] group ([constant FLIES] answered from its row)? Unknown media and features
## answer true - a setting that does nothing is the lesser failure than a control the author cannot find - and are reported, once
## each.
static func uses(key: String, feature: String) -> bool:
	if feature == FLIES:
		return uses(key, "camera") or not follow_of(key).is_empty()
	if not feature in FEATURES:
		_unknown("feature", feature)
		return true
	if not REGISTRY.has(key):
		_unknown("format", key)
		return true
	return feature in (Registry.field(REGISTRY, key, "uses", []) as Array)


## Whether [param name] was reported as an unknown [param what]: a "format" or "feature" ([method uses]), or a "definition" or
## "part" ([method assemble]); for a "setting", whether a problem with a part's settings was said that holds [param name].
static func told(what: String, name: String) -> bool:
	if what == "setting":
		return _told.keys().any(func(k: Variant) -> bool: return String(k).begins_with("setting|") and name in String(k))
	return _told.has("%s|%s" % [what, name])


static func _unknown(what: String, name: String) -> void:
	var k := "%s|%s" % [what, name]
	if _told.has(k):
		return
	_told[k] = true
	var known := {"feature": FEATURES, "format": REGISTRY.keys()}
	push_error("Format: \"%s\" is no %s%s" % [name, what,
		(" (%s)" % ", ".join(PackedStringArray(known[what]))) if known.has(what) else ""])


## How [param key]'s camera follows what it turns to, as its own: its row's `follow` ({} for a format that flies none).
static func follow_of(key: String) -> Dictionary:
	var f: Variant = Registry.field(REGISTRY, key, "follow", {})
	return f if f is Dictionary else {}


## What a format shows as pictures, for the one Pictures card every presentation shares: [param body]'s
## pictures as [param key]'s format shows them ([Manuscript.images] rows, a captured page's with its
## `url`) - asked of its script's static `pictures_in(body)` where it has one (else a part's) (a letter's sketches are
## drawn by its pen, a tablet's pages are captured, a dispatch desk shows each on a screen), else every
## image mark; each picture once, at its first mark. [] for a format that shows none (no "illustrations" in its `uses`).
static func pictures_of(key: String, body: String, note := "") -> Array:
	if not uses(key, "illustrations"):
		return []
	var own := _pictures_script(key)
	var out: Array = (own.call("pictures_in", body) as Array) if own != null else Manuscript.images(body)
	# ...and what a part makes for the note beyond its words (a pop-up book's layers and cover, its engineer's design), which
	# may stand in for some of the words' own (a cover of its own over the script's)
	var made := _script_with(key, "pictures_of_note")
	if made != null and not note.is_empty():
		var own_keys := {}
		for im: Variant in out:
			own_keys[String((im as Dictionary).get("key", ""))] = true
		var all: Array = []
		for im: Variant in (made.call("pictures_of_note", key, note, out) as Array):
			# (each the part made listed on the Pipeline by its maker's own section, never the Pictures section again)
			all.append(im if own_keys.has(String((im as Dictionary).get("key", "")))
				else (im as Dictionary).merged({"made": true}))
		out = all
	return _once(out)


## The file what [param key]'s format makes for note [param note] beyond its words is kept in (a pop-up book's design), for a
## card to watch ([FileWatch]) and list its pictures again when it changes; "" for none.
static func pictures_file(key: String, note: String) -> String:
	var made := _script_with(key, "pictures_file")
	return String(made.call("pictures_file", key, note)) if made != null and not note.is_empty() else ""


## [param pictures], each picture once, where it is first shown: a picture shown twice is one picture to make.
static func _once(pictures: Array) -> Array:
	var seen := {}
	var out: Array = []
	for im: Variant in pictures:
		var k := String((im as Dictionary).get("key", ""))
		if seen.has(k):
			continue
		seen[k] = true
		out.append(im)
	return out


## Each format's script, else the first of its parts, where it says for itself what it shows as pictures (null where none
## does), found once.
static var _pictures_scripts := {}

static func _pictures_script(key: String) -> GDScript:
	return _script_with(key, "pictures_in")


## A question about a note that nothing is playing, asked of format [param key]: its script's static [param method], else the
## first of its parts with one, called with [param args]; [param dflt] where none answers (how a pop-up fits its cover's picture,
## `cover_fit_of_note`).
static func of_note(key: String, method: String, args: Array, dflt: Variant = null) -> Variant:
	var s := _script_with(key, method)
	return s.callv(method, [key] + args) if s != null else dflt


## The first of what reads the format's script ([method ScriptGrammar.readers]: its parts, and what its parts walk it with) that
## has a static method [param method] (null where none has it), found once.
static func _script_with(key: String, method: String) -> GDScript:
	var at := key + "/" + method
	if _pictures_scripts.has(at):
		return _pictures_scripts[at]
	var own: GDScript = null
	for r: Array in ScriptGrammar.readers(key):
		if own == null and ScriptGrammar.answers(r[0] as Script, method):
			own = r[0]
	_pictures_scripts[at] = own
	return own


## Each frame's size at 1080p, in pixels.
const FRAME_SIZES := {"landscape": Vector2i(1920, 1080), "standard": Vector2i(1440, 1080), "portrait": Vector2i(1080, 1920)}
## Each frame as the Format card's Frame offers it, in [constant FRAME_SIZES]'s order.
const FRAME_LABELS := {"landscape": "Landscape  16:9", "standard": "Standard  4:3", "portrait": "Portrait  9:16"}
## What a show is watched in, whatever frame it is made in ([method Director.shown_view]): `frame` the one it is drawn in
## ([constant FRAME_SIZES]), `label` and `blurb` what the View card says of it.
const VIEWS := {
	"ghosted": {"label": "Ghosted", "frame": "portrait",
		"blurb": "Vertical, a faint ghost of what lies past its sides beside it."},
	"vertical": {"label": "Vertical", "frame": "portrait", "blurb": "Vertical, nothing beside it."},
	"horizontal": {"label": "Horizontal", "frame": "landscape",
		"blurb": "The whole width of the scene, drawn for a wide screen."},
	"standard": {"label": "Standard", "frame": "standard", "blurb": "An old screen's 4:3."},
}


## The frames [param key]'s presentation can be shown in.
static func frames(key: String) -> Array:
	return Registry.field(REGISTRY, key, "frames", ["landscape"])


## The frame a show watched in [param view] ([constant VIEWS]) is drawn in; "" for a view there is none of.
static func frame_of(view: String) -> String:
	return String((VIEWS.get(view, {}) as Dictionary).get("frame", ""))


## The view a show made in [param frame] is watched in until another is picked: the first of its frame.
static func view_of(frame: String) -> String:
	for v: String in VIEWS:
		if frame_of(v) == frame:
			return v
	return "horizontal"


## Can [param key]'s presentation be shown in [param frame]?
static func supports(key: String, frame: String) -> bool:
	return frames(key).has(frame)


## Show each row only where [param key]'s format has its feature: [param rows] maps a `uses` tag to
## the controls that answer to it. The key is the caller's (`Director.resolved_format()`), so this
## file names no autoload.
static func show_rows(rows: Dictionary, key: String) -> void:
	for tag: Variant in rows:
		var on := uses(key, String(tag))
		for row: Variant in rows[tag] as Array:
			if is_instance_valid(row):
				(row as Control).visible = on


## Build the format for [param key], falling back to `full` for an unknown one: assembled from the parts its definition names
## ([method assemble]), or, for one not yet made of parts, from its script.
static func make(key: String) -> Format:
	if not REGISTRY.has(key):
		push_warning("ghost: unknown format '%s' - falling back to full frame" % key)
		key = "full"
	var row: Dictionary = REGISTRY[key]
	var v: Format = assemble(row, Format.new())
	v.key = key
	return v


## Document [param doc]'s Environment block as format [param f] shows it: its definition's starting entries placed in it once
## (its `environment` part's `start`, [method Surroundings.placed]); the block as it is where the format has no such part.
static func environment_of(f: Format, doc: Dictionary) -> Variant:
	var p: Object = f.part_by("environment") if f != null else null
	return p.call(&"placed", doc.get("environment")) if p != null and p.has_method("placed") else doc.get("environment")


## The Environment entries a note shown in format [param key] starts with: its definition's `environment` part's `start` ([]
## for none).
static func environment_start(key: String) -> Array:
	var row: Dictionary = REGISTRY.get(key, {})
	for e: Variant in row.get("parts", []):
		if e is Dictionary and String((e as Dictionary).get("part", "")) == "environment":
			var st: Variant = ((e as Dictionary).get("settings", {}) as Dictionary).get("start")
			return st if st is Array else []
	return []


## The definition kept at [param path] (`{parts: [{part, settings}]}`), {} where there is none or it is not one (reported).
static func read_definition(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (d is Dictionary) or not ((d as Dictionary).get("parts") is Array):
		_unknown("definition", path)
		return {}
	return d


## One [Format] made of the parts [param definition] names (its `parts`: each `{part, settings}`, `part` a key of [constant
## FormatPart.PARTS]), each told its settings over its rows' defaults (the part's `FIELDS`), in the order named. A key no part
## has, and a setting no row of its part has, is an error, reported ([method told]) and left out - never a silent default.
static func assemble(definition: Dictionary, f: Format = null) -> Format:
	if f == null:
		f = Format.new()
	var catalogs := Data.catalogs(true)
	for entry: Variant in definition.get("parts", []):
		var named := String((entry as Dictionary).get("part", "")) if entry is Dictionary else ""
		var part := FormatPart.of_key(named)
		if part == null:
			_unknown("part", named)
			continue
		var rows := part.fields
		var told: Dictionary = (entry as Dictionary).get("settings", {}) if (entry as Dictionary).get("settings") is Dictionary \
			else {}
		for problem: String in Schema.problems(told, {"type": "record", "fields": rows}, "%s parts[%s]" % [
				definition.get("label", "format"), named], catalogs):
			if not _told.has("setting|" + problem):
				_told["setting|" + problem] = true
				push_error("Format: " + problem)
		for k: Variant in rows:
			part.settings[k] = told[k] if told.has(k) else Registry.field(rows, String(k), "default")
		part.defined = part.settings.duplicate(true)
		part.format = f
		part.name = named
		f.parts.append(part)
		f.add_child(part)
	f._took_parts()
	return f


## What is wrong with the part settings of every definition, each checked against its part's `FIELDS` as [method assemble] checks
## it, nothing built.
static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	var catalogs := Data.catalogs(true)
	for key: String in REGISTRY:
		for entry: Variant in (REGISTRY[key] as Dictionary).get("parts", []):
			var named := String((entry as Dictionary).get("part", ""))
			if not FormatPart.is_part(named):
				out.append("data/formats/%s.json names the part '%s', which is none" % [key, named])
				continue
			out.append_array(Schema.problems((entry as Dictionary).get("settings", {}), {"type": "record",
				"fields": FormatPart.fields_of(named)}, "data/formats/%s.json parts[%s]" % [key, named],
				catalogs))
	return out


## Every part told the format's parts are made ([method FormatPart.took_parts]).
func _took_parts() -> void:
	for p in parts:
		p.took_parts()


## The parts this format is made of, in the order its definition names them ([method assemble]). A format whose definition still
## names its script is that script with these parts under it, handed the show where the script hands it on (`super`).
var parts: Array[FormatPart] = []

## What parts share of the 3D world the format builds (set by whatever builds it - a part, or a script not yet made of parts): the
## environment it is seen through, the node it is built under, and the things standing in it by role ([PropRig]s).
var world_env: Environment = null
var world_root: Node3D = null
## ...and the eye that sees it ([WorldPart]), null where the format has none of its own.
var world_camera: Camera3D = null
var world_rigs: Dictionary = {}
## ...and the set as it last stood ([SetPart]: `{root, rigs, anchors, geo}`, `geo` what the format measures of it), {} before.
var world_set: Dictionary = {}


## What format [param key] answers to [param what] for the agents who make its episodes (a show's producer, its walk), called with
## [param args]: the first part its definition names whose script answers it, called with the key first - null where none does.
static func answer(key: String, what: String, args: Array = []) -> Variant:
	var row: Dictionary = REGISTRY.get(key, {})
	for p: Variant in row.get("parts", []):
		var ps := FormatPart.script_of(String((p as Dictionary).get("part", ""))) if p is Dictionary else ""
		var s: GDScript = load(ps) as GDScript if not ps.is_empty() else null
		if s != null and s.has_method(what):
			return s.callv(what, [key] + args)
	return null


## The settings format [param key]'s definition gives its part [param part_key] ([constant FormatPart.PARTS]): {} where it names
## none.
static func part_settings(key: String, part_key: String) -> Dictionary:
	for p: Variant in (REGISTRY.get(key, {}) as Dictionary).get("parts", []):
		if p is Dictionary and String((p as Dictionary).get("part", "")) == part_key:
			return (p as Dictionary).get("settings", {})
	return {}


## The parts format [param key]'s definition names ([constant FormatPart.PARTS]), in its order.
static func parts_of(key: String) -> Array:
	return ((REGISTRY.get(key, {}) as Dictionary).get("parts", []) as Array).map(func(p: Variant) -> String:
		return String((p as Dictionary).get("part", "")) if p is Dictionary else "")


## Whether format [param key]'s definition names the part [param part_key].
static func names_part(key: String, part_key: String) -> bool:
	return parts_of(key).has(part_key)


## The agent roles format [param key] hands work to (the Agents card's, which lists them in its own order), each once: its own
## row's (`roles`), each of its parts' ([constant FormatPart.PARTS] `roles`) and the painter where it shows pictures
## (`illustrations`). None for an unknown format.
static func roles_of(key: String) -> Array:
	if not REGISTRY.has(key):
		return []
	var row: Dictionary = REGISTRY[key]
	var named: Array = (row.get("roles", []) as Array).duplicate()
	for p: Variant in row.get("parts", []):
		if p is Dictionary:
			named.append_array(Registry.field(FormatPart.PARTS, String((p as Dictionary).get("part", "")), "roles", []) as Array)
	if uses(key, "illustrations"):
		named.append("painter")
	var out: Array = []
	for r: Variant in named:
		if not out.has(r):
			out.append(r)
	return out


## Whether format [param key] shows a table show's episodes (it `needs` one): each keeps its own things ([EpisodeOwn]).
static func makes_episodes(key: String) -> bool:
	return (Registry.field(REGISTRY, key, "needs", []) as Array).has("episode") if REGISTRY.has(key) else false


## What each episode of format [param key] keeps of its own ([constant REGISTRY] `episode_own`): `{part, field}` a setting of a
## part, `{facet}` a facet of its things.
static func episode_own(key: String) -> Array:
	var v: Variant = Registry.field(REGISTRY, key, "episode_own", [])
	return (v as Array).duplicate() if v is Array else []


## This format's part keyed [param key] in its definition (its row in [constant FormatPart.PARTS]), null where it has none: how
## one part reaches another by name, never by its class.
func part_by(key: String) -> FormatPart:
	for p in parts:
		if String(p.name) == key:
			return p
	return null


## Part [param made] in place of this format's part keyed [param key] (a test's own, overriding what it would check), told the
## same settings; the one it replaces is freed.
func use_part(key: String, made: FormatPart) -> void:
	var old := part_by(key)
	if old == null:
		_unknown("part", key)
		return
	made.name = key
	made.format = self
	made.settings = old.settings.duplicate(true)
	made.defined = old.defined.duplicate(true)
	made.fields = (made.get_script() as Script).get_script_constant_map().get("FIELDS", {})
	parts[parts.find(old)] = made
	# (the one replaced leaves first, or the tree renames the new one and it is no longer found by its key)
	var at := old.get_index()
	old.free()
	add_child(made)
	move_child(made, at)
	_took_parts()


## This format's part made from [param script] (or a script extending it), null where it has none.
func part(script: Script) -> FormatPart:
	for p in parts:
		var s: Script = p.get_script()
		while s != null:
			if s == script:
				return p
			s = s.get_base_script()
	return null


## The settings a note may set of format [param key]'s parts ([PartRows]): `{part, field, row, defined}` for each row its part
## marks `note`, in the definition's order, `defined` what the definition says.
static func note_rows(key: String) -> Array:
	var out: Array = []
	for entry: Variant in (REGISTRY.get(key, {}) as Dictionary).get("parts", []):
		var named := String((entry as Dictionary).get("part", "")) if entry is Dictionary else ""
		var rows := FormatPart.fields_of(named)
		var told: Dictionary = (entry as Dictionary).get("settings", {}) if (entry as Dictionary).get("settings") is Dictionary \
			else {}
		for k: Variant in rows:
			if (rows[k] as Dictionary).get("note", false):
				out.append({"part": named, "field": String(k), "row": rows[k],
					"defined": told[k] if told.has(k) else Registry.field(rows, String(k), "default")})
	return out


## A note's own settings of its parts ([param block]: `{part: {setting: value}}`, the document's `parts`), each over the
## definition's ([member FormatPart.defined]); only a row its part marks `note` is taken. A part whose settings changed hears it
## ([method FormatPart.settings_changed]) and the plan is made again (`plan_again`); a block as it was before changes nothing.
func take_note(block: Dictionary) -> void:
	if block == _note_parts:
		return
	_note_parts = block.duplicate(true)
	var changed := false
	for p in parts:
		var rows := p.fields
		var mine: Dictionary = block.get(String(p.name), {}) if block.get(String(p.name)) is Dictionary else {}
		var now := p.defined.duplicate(true)
		for k: Variant in mine:
			if not rows.has(k):
				_unknown("setting", "%s.%s" % [p.name, k])
			elif not (rows[k] as Dictionary).get("note", false):
				_unknown("setting a note may set", "%s.%s" % [p.name, k])
			else:
				now[k] = mine[k]
		if now != p.settings:
			p.settings = now
			p.settings_changed()
			changed = true
	# (what follows from the plan worked out again on what was set: where the eye turns, how long a ping holds it)
	var spine: Object = asked("plan_again") if changed else null
	if spine != null:
		spine.call("plan_again")


## The reading's document taken where it changed ([member document]): each part told once which of its keys changed
## ([method FormatPart.took_document]) - a key whose value is the same as before is no change, though the document was published
## again - and the note's own settings of the parts laid over the definition's ([method take_note]). The pictures painted count as
## a key of their own, `pictures` ([member Illustrations.revision]).
func _take_document() -> void:
	var subs: Object = _words_of
	if subs == null or not is_instance_valid(subs):
		return
	var v := LiveDocument.version(subs)
	if v >= 0 and v == _doc_rev and subs.get_instance_id() == _doc_taker and Illustrations.revision == _pics_taken:
		return
	_doc_rev = v
	_doc_taker = subs.get_instance_id()
	var d: Variant = subs.get("document")
	var doc: Dictionary = d if d is Dictionary else {}
	var changed := PackedStringArray()
	var seen := {}
	for k: Variant in doc:
		var h := hash(doc[k])
		seen[k] = h
		if not _doc_hashes.has(k) or int(_doc_hashes[k]) != h:
			changed.append(String(k))
	for k: Variant in _doc_hashes:
		if not seen.has(k):
			changed.append(String(k))
	if Illustrations.revision != _pics_taken:
		changed.append("pictures")
		_pics_taken = Illustrations.revision
	_doc_hashes = seen
	document = doc
	if changed.is_empty():
		return
	if changed.has("parts") or changed.has("format") or _note_parts.is_empty():
		take_note(_note_of(doc))
	for p in parts:
		var t0 := Time.get_ticks_usec()
		p.took_document(doc, changed)
		_slow("took_document", p, t0)


## What document [param doc] sets of this format's parts: its `parts`, and - where they say nothing of a row - what an older note
## kept of it in its Format block under the row's `was` (a render of a note its card has not yet opened and moved).
func _note_of(doc: Dictionary) -> Dictionary:
	var told: Dictionary = (doc["parts"] as Dictionary).duplicate(true) if doc.get("parts") is Dictionary else {}
	var block: Dictionary = doc.get("format", {}) if doc.get("format") is Dictionary else {}
	if block.is_empty():
		return told
	for r: Variant in note_rows(key):
		var was := String(((r as Dictionary)["row"] as Dictionary).get("was", ""))
		if was.is_empty() or not block.has(was):
			continue
		var part := String((r as Dictionary)["part"])
		var mine: Dictionary = told.get(part, {}) if told.get(part) is Dictionary else {}
		if not mine.has(String((r as Dictionary)["field"])):
			mine[String((r as Dictionary)["field"])] = block[was]
			told[part] = mine
	return told


## The reading's document as last taken ([method _take_document]; {} before any).
var document := {}
var _doc_hashes := {}                   # each key of the document as last taken, hashed
var _doc_rev := -2                      # the document's version as last taken ([method LiveDocument.version])
var _doc_taker := 0
var _pics_taken := -1
var _note_parts := {}                   # the note's own settings as last taken ([method take_note])


## The registry key this instance was built from.
var key := "full"
## How many copies of its things stand in the world, set by the part that places them.
var placed := 0

## What this format reads of the show ([ShowFeed]): the session's seed, the camera and handwriting a
## person chose, the holds at each end, the fade, and the hold left on the scene that is up. Handed by
## [method Director.attach]; the live show for a format nobody handed one (a test). A format reads the
## show here, never by the Director's name (it is below the player: docs/structure.md).
var feed: ShowFeed = ShowFeed.playing()

## How this format's camera follows what it turns to ([CameraFollow]): the Camera card's settings ([member
## ShowFeed.camera_follow]) over its format's own ([method follow_of]).
func camera_follow() -> Dictionary:
	return CameraFollow.settings(follow_of(key), feed.camera_follow if feed != null else {})


## The stage this format is mounted in - the SubViewport [main] composites. Set by
## [method mount] before the Director attaches.
var stage: SubViewport = null


## Mount on the stage. The base parents itself; a format with its own furniture (panel viewports, a
## page) builds it here.
##
## Seed-independent work only: mounting happens before the Director has resolved the session seed, so
## anything sampled belongs in [method begin_session].
func mount(st: SubViewport) -> void:
	stage = st
	st.add_child(self)
	for p in parts:
		var t0 := Time.get_ticks_usec()
		p.mount(st)
		_slow("mount", p, t0)


## A session is starting and [method Director.session_seed] is valid: roll everything sampled here.
## Called by [method Director.attach], and again for every take a reading restarts.
func begin_session() -> void:
	for p in parts:
		p.begin_session()


## The node an arriving scene should be added to. Called by the [Director] wherever it would add a
## scene to the host; `comic` uses the call itself as the signal to freeze the panel behind and open
## the next one.
func host_for(incoming: GhostScene) -> Node:
	for p in parts:
		var host := p.host_for(incoming)
		if host != null:
			return host
	return stage


## Veto on the transition style (a [enum Director.Style] value). Return it unchanged to accept.
func style_for(style: int) -> int:
	for p in parts:
		style = p.style_for(style)
	return style


## True when the outgoing scene must be held at full opacity through a transition instead of fading
## out (a comic panel already on the paper cannot un-draw itself).
func hold_outgoing() -> bool:
	return parts.any(func(p: FormatPart) -> bool: return p.hold_outgoing())


## True when this format applies the whole-show bookend fade itself, so the [Director] stops folding
## it into the scene's alpha (on a comic page that would fade one panel and leave the paper lit).
func owns_bookend() -> bool:
	return parts.any(func(p: FormatPart) -> bool: return p.owns_bookend())


## How lit the format has the picture this frame (0 black, 1 whole), where it applies the whole-show fade itself: every part's
## own ([member FormatPart.picture_light]) together.
func picture_light() -> float:
	var lit := 1.0
	for p in parts:
		lit *= p.picture_light
	return lit


## True when this format makes and owns the scenes itself rather than showing the one the [Director]
## makes per cut: a comic page has several scenes on it at once, so a cut means "move the reading to
## the next panel". A format that says true must answer [method take_over]; the Director then never
## creates, parents or frees a scene on its own.
func owns_cast() -> bool:
	return parts.any(func(p: FormatPart) -> bool: return p.owns_cast())


## The scene the show is now on, for a format that owns its cast. Non-null means the scene is already
## built and parented: adopt it as current and leave [param outgoing] alone (it is still on the page
## and must not be freed; null on the first call of a session). Null keeps the Director's own
## behavior, so a format can decline a particular change.
func take_over(outgoing: GhostScene) -> GhostScene:
	for p in parts:
		var now := p.take_over(outgoing)
		if now != null:
			return now
	return null


## The session's words and their clock, handed over when the karaoke overlay is made. Return true when
## this format shows the words itself, and main hides the overlay.
func bind_captions(subs: Variant) -> bool:
	_words_of = subs
	_words_n = -1
	var shown := false
	for p in parts:
		shown = p.bind_captions(subs) or shown
	return shown


## Per-frame, after the Director has advanced the schedule. [param features] is the
## live [AudioFeatures]; [param bookend] is the whole-show fade, 1 except at the ends.
func advance(features: Variant, delta: float, bookend: float) -> void:
	var t_all := Time.get_ticks_usec()
	_lens_own()
	_eye_own()
	# (a worker building it reads what the words would move: they are handed on once it is back)
	if not building():
		_hand_words()
	_slow("hand_words", self, t_all)
	_take_document()
	for p in parts:
		var t0 := Time.get_ticks_usec()
		p.before_advance(features, delta, bookend)
		_slow("before_advance", p, t0)
	for p in parts:
		var t0 := Time.get_ticks_usec()
		p.advance(features, delta, bookend)
		_slow("advance", p, t0)
	for p in parts:
		var t0 := Time.get_ticks_usec()
		p.after_advance(delta)
		_slow("after_advance", p, t0)
	for p in parts:
		var t0 := Time.get_ticks_usec()
		p.once_placed(delta)
		_slow("once_placed", p, t0)
	if poses_parts:
		part_pose(now())
	_eye_looked(delta)
	_lens_profiled()


## Whether the format poses its parts each frame once they have advanced ([method part_pose]); a script that poses them in a
## loop of its own says not.
var poses_parts := true


## The words heard so far handed to every part (a test's way in; a playing show's come by [method _hand_words]). A format's own
## script may answer it for itself.
func take_words(words: Array) -> void:
	for p in parts:
		p.take_words(words, false)


## THE WORDS HEARD ARE HANDED ON BY THE FORMAT, ONCE: each part's `take_words(words, again)` as they grow, `again` where the show
## was sought back (the part works its own out from none) - one count compared a frame, never the words themselves.
func _hand_words() -> void:
	if _words_of == null or not is_instance_valid(_words_of) or parts.is_empty():
		return
	var now := feed.show_time() if feed != null else 0.0
	var again := now < _words_at - SOUGHT_BACK
	_words_at = now
	var words: Variant = _words_of.get("words")
	if not (words is Array) or ((words as Array).size() == _words_n and not again):
		return
	_words_n = (words as Array).size()
	for p in parts:
		p.take_words(words, again)


## How far back the show must go in a frame to be taken as sought back (s): further than a frame's jitter or a long frame.
const SOUGHT_BACK := 1.0
var _words_of: Object = null
var _words_n := -1
var _words_at := -INF


## Where the thing playing role [param role] stands in the world, as a part asks to be heard or seen from it: the format's own
## answer where it has one, else the first part's (`stands_at(role)`, a Vector3: a set that knows its places better than its rigs
## do, [method SetPart.stands_at]), else that role's rig in the set ([member world_rigs]), else the world's middle.
func where(role: String) -> Vector3:
	if has_method("stands_at"):
		return call("stands_at", role)
	for p in parts:
		if p.has_method("stands_at"):
			var at: Variant = p.call("stands_at", role)
			if at is Vector3:
				return at
	var rig: Variant = world_rigs.get(role)
	var node: Variant = (rig as Object).get("node") if rig is Object else null
	if node is Node3D and (node as Node3D).is_inside_tree():
		return (node as Node3D).global_position
	return Vector3.ZERO


## Where [param offset] in the eye's frame is (a thing held in the hand before it, heard there), the world's middle with no eye.
func before_eye(offset: Vector3) -> Vector3:
	return world_camera.global_position + offset if world_camera != null else offset


## WHAT A FORMAT'S PARTS ARE HEARD DOING, GATHERED ONCE: each part's `sounds()` (`{t, t1?, what | kind, at, ...}` - a one-shot at
## a moment or what goes on from one moment to another, `at` where it is heard), in the parts' order.
func part_sounds() -> Array:
	var out: Array = []
	for p in parts:
		if p.has_method("sounds"):
			out.append_array(p.call("sounds"))
	return out


## The loudest the show's own sounds are at [param t] (each ear, dBFS), as the part making them says (its `peak_at(t)`), and the
## gain its sounds are recorded at (its `input_gain()`): what a meter shows, asked here, never of a part by name. A floor and none
## where no part makes them.
func heard_peak(t: float) -> Vector2:
	for p in parts:
		if p.has_method("peak_at"):
			return p.call("peak_at", t)
	return Vector2(-120.0, -120.0)


func heard_gain() -> float:
	for p in parts:
		if p.has_method("input_gain"):
			return float(p.call("input_gain"))
	return 0.0


## THE QUESTIONS A PART ASKS THROUGH THE FORMAT ([method asked]), one row each: what it asks (`blurb`), how many it is handed
## (`args`, unchecked where the asker calls the answer itself through [method answerer]) and whether a format may have no part
## answering it (`optional`: the asker's fallback is the answer then). An ask of a question with no row, or of a required one
## nothing answers, is an error said once, never a silent fallback.
const QUESTIONS := {
	"all_planned": {"label": "All planned", "args": 0, "optional": true,
		"blurb": "The last word of a plan made again: what holds the plan works out what follows from it all."},
	"aspect": {"label": "Frame aspect", "args": 0, "optional": true,
		"blurb": "The frame the format's picture is shown in, width over height: what a game's pages and lens are laid out for."},
	"arrival_at": {"label": "Arrival", "args": 2, "optional": true,
		"blurb": "When a message reaches a device after a moment, for a role (s)."},
	"book_arc": {"label": "Book's arc", "args": 0, "optional": true,
		"blurb": "How far the book's leaf arcs as it turns, for its debug line."},
	"book_attention": {"label": "Book's attention", "args": 0, "optional": true,
		"blurb": "How close the framing may come to the page now, 0 (the whole spread) to 1 (the words read), asked of the part beside the book (a work read only in places): where no part answers, how far through the spread's words the reading is says."},
	"book_block": {"label": "Book's block", "args": 0, "optional": true,
		"blurb": "How thick all a book's leaves are together (its units: a page is 1 wide) and how far through the work it lies open, a `Vector2`, asked of the part beside it (a work read by reference): the book's own block where none answers or it answers ZERO."},
	"book_debug_more": {"label": "Book's debug", "args": 0, "optional": true,
		"blurb": "More for the book's debug line, from the part beside it."},
	"book_draw_image": {"label": "Book draw image", "optional": true,
		"blurb": "A book's draw image, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_layout": {"label": "Book's layout", "args": 0, "optional": true,
		"blurb": "The pages a part beside a book's pages lays out itself (a page of frames'), never typeset: none where the pages typeset the document."},
	"book_shut_back": {"label": "Shut over its back", "args": 0, "optional": true,
		"blurb": "Whether a book, where it is not lying open, is shut over its back - the back board brought over the front, as a book read through is closed - asked of the part beside it; over its front where none answers."},
	"book_page_state": {"label": "Book page state", "optional": true,
		"blurb": "A book's page state, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_place": {"label": "Book's place", "args": 0, "optional": true,
		"blurb": "The printed word the book lies open at (a layout index, -1 for none), asked of the part beside it (a work read by reference): what the framing looks at while no word of the open pages has been read."},
	"book_place_leaves": {"label": "Book place leaves", "optional": true,
		"blurb": "A book's place leaves, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_printed": {"label": "Book printed word", "args": 2, "optional": true,
		"blurb": "Which printed word a word heard is (its index among the words heard, the word), -1 for none, asked of the part beside a book's pages whose script is only partly the page's words; matched in order by the pages where none answers."},
	"book_reading_at": {"label": "Book reading at", "args": 0, "optional": true,
		"blurb": "The frame of a book of frames being read, a `BookKit.FrameRead` (`page`, `rect`, `shot`, `contain`), for its camera: none where the book is read by its words."},
	"book_spread_wanted": {"label": "Book spread wanted", "optional": true,
		"blurb": "A book's spread wanted, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_text": {"label": "Book's text", "args": 0, "optional": true,
		"blurb": "What a book's pages are typeset from in place of the document, asked of the part beside them each frame (a work read by reference: the pages round the passage open); the document's words where none answers."},
	"book_turn_lead": {"label": "Book turn lead", "optional": true,
		"blurb": "A book's turn lead, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_typeset": {"label": "Book typeset", "args": 1, "optional": true,
		"blurb": "The part that gave a book's pages their text (`book_text`) told the layout they were typeset in, each time they are."},
	"camera_aim": {"label": "Camera aim", "args": 0, "optional": true,
		"blurb": "Where the format's camera aims now, in the world: what a pen pointed at the lens is held over."},
	"camera_lead": {"label": "Camera lead", "args": 0, "optional": true,
		"blurb": "How long a camera's framing looks ahead of what it frames (s): a page's pen is picked up once it has had that long."},
	"close_held_at": {"label": "Close held at", "args": 0, "optional": true,
		"blurb": "Where the close begins, held by the format itself (a pen still writing after the last word), INF while it is not known; the spine's where none answers."},
	"covered": {"label": "Covered", "args": 3, "optional": true,
		"blurb": "How high what lies at a point (x, z) of a top is at a moment, so far round it: where what drifts may not come down, skid or lie uncovered; -INF where nothing lies."},
	"dealt_files": {"label": "Files of what is dealt", "args": 0, "optional": true,
		"blurb": "The files of a show's folder that what is dealt is printed from, for whoever watches them."},
	"dealt_made": {"label": "Dealt made", "args": 1, "optional": true,
		"blurb": "What is dealt made anew of what the show gives, a [Dealt] filled."},
	"dealt_moments": {"label": "Moments of what is dealt", "args": 0, "optional": true,
		"blurb": "The moments a burst can mark, by name: when each is, what it is on and where that goes ([method Effects.Air.plan])."},
	"dealt_pictures": {"label": "Pictures of what is dealt", "args": 1, "optional": true,
		"blurb": "The pictures in a folder that have landed shown on what is dealt."},
	"dealt_round": {"label": "Dealt round", "args": 2, "optional": true,
		"blurb": "What stands round what is dealt stands: it is dealt again and its mixes planned, the first taken reckoned to come then (s), their tables worked when ([enum GroupLaws.Worked])."},
	"dress": {"label": "Dress", "args": 1, "optional": false,
		"blurb": "The environment dressed now with what a format hands in (the environment part's)."},
	"dress_top": {"label": "Dress the top", "args": 1, "optional": true,
		"blurb": "The top a page lies on dressed as the document says now, with the blocks handed laid over it: asked by what lays the page out, once it has."},
	"ends": {"label": "Act ends", "args": 0, "optional": true,
		"blurb": "Where each act ends, as the placing part placed them (s)."},
	"environment_room": {"label": "Environment lights the room", "args": 0, "optional": true,
		"blurb": "Whether the note's Environment lights the room itself (its sky, sun or lamps out of the shot): a part's own room light stands down."},
	"environment_tune": {"label": "Environment tune", "optional": true,
		"blurb": "A format's own lights tuned by the Environment block (a lamp, candles: [member EnvironmentRig.tune_own])."},
	"eye_freed": {"label": "Eye freed", "args": 1, "optional": true,
		"blurb": "The eye let go of for a person to look round, or given back: what is hidden from the show's own eye shown meanwhile."},
	"looking_freely": {"label": "Looking freely", "args": 0, "optional": true,
		"blurb": "Whether the eye is let go of for a person to look round ([TripodPart])."},
	"episode_report": {"label": "Episode report", "args": 0, "optional": true,
		"blurb": "What a feedback report says of the episode playing."},
	"eye_spot": {"label": "Eye's spot", "args": 1, "optional": true,
		"blurb": "Where the eye is looking at a moment, for a carried thing kept out of its way."},
	"film_power": {"label": "Film power", "args": 1, "optional": true,
		"blurb": "How much power a screen's footage has at a moment, by its key (0-1)."},
	"frame_covered": {"label": "Frame covered", "args": 0, "optional": true,
		"blurb": "Whether the frame is covered by something of the format's own (its plan waits)."},
	"framing_wide": {"label": "Wide framing", "args": 0, "optional": false,
		"blurb": "A book's wide view as its framing stands now, for a part that frames by it."},
	"generate": {"label": "Generate", "args": 1, "optional": false,
		"blurb": "The set stood again from what a format hands its generator (the set part's)."},
	"lamp_share": {"label": "Lamp share", "args": 0, "optional": true,
		"blurb": "How strongly the lamp throws its light (the Environment's share)."},
	"hesitates_after": {"label": "Hesitates after", "args": 1, "optional": true,
		"blurb": "Whether a hesitation follows a spoken word, for a pen writing ahead of the voice ([PenPart]): a letter's."},
	"live_texture": {"label": "Live texture", "args": 0, "optional": true,
		"blurb": "The picture a device shows live (a note played inside another)."},
	"live_view": {"label": "Live view", "args": 0, "optional": true,
		"blurb": "The live view's picture, for a screen that shows it."},
	"look_reach": {"label": "Look reach", "args": 0, "optional": true,
		"blurb": "How far ahead of the eye what it looks at is (m): what a paused show looked over turns about ([method look_over])."},
	"measure_set": {"label": "Measure set", "optional": true,
		"blurb": "What a part works out of where the set's things stand, on the worker that stood it ([method SetPart.stand])."},
	"count_at": {"label": "Count at", "args": 1, "optional": true,
		"blurb": "The number a running count shows at a moment (a clock's: minutes past midnight), -1 before it is set."},
	"lens_near": {"label": "Lens near", "args": 2, "optional": true,
		"blurb": "Whether a pen is held up to the camera at a moment or within so long after it (s): what a camera over a page stands back for."},
	"moment_at": {"label": "Moment", "args": 1, "optional": true,
		"blurb": "When a moment of the show by its name falls (s; INF: not yet): what a set's moves begin at."},
	"moved_at": {"label": "Moved", "args": 2, "optional": true,
		"blurb": "How far a thing of the set, by its name, is moved at a moment from where the set stands it: what lies in it goes as far."},
	"on_reading": {"label": "On the reading", "args": 2, "optional": true,
		"blurb": "A moment of an act's own time put on the reading's clock (s)."},
	"opening_held_at": {"label": "Opening held at", "args": 0, "optional": true,
		"blurb": "Where the opening's settle begins, held by the format itself (a desk's, a table's)."},
	"opening_title": {"label": "Opening title", "args": 0, "optional": true,
		"blurb": "The name the opening shows, for the part that colors it."},
	"overhead": {"label": "Overhead", "args": 0, "optional": true,
		"blurb": "What passes overhead for the radar to show."},
	"page_opening": {"label": "Page opening", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): opening."},
	"page_shot": {"label": "Page shot", "args": 0, "optional": true,
		"blurb": "What a page camera frames now, a `FlatShot` (the wide look and the close one, how close it is between them, the page up): the page's owner's - a book's framing, a written page's, the tablet's browsing."},
	"pens_lying": {"label": "Pens lying", "args": 0, "optional": true,
		"blurb": "How many pens lie by the page, one for each ink it is written in (the pen's gestures')."},
	"plan_again": {"label": "Plan again", "args": 0, "optional": true,
		"blurb": "The plan made again where a note set a setting it reads ([method take_note]): the spine's."},
	"pick": {"label": "Pick", "optional": true,
		"blurb": "Which scene the format picks to show next, asked of its picker (the Director's schedule asks it)."},
	"picture": {"label": "Picture", "args": 1, "optional": true,
		"blurb": "A picture by its key, for a screen that shows it."},
	"pictured_at": {"label": "Pictured at", "args": 1, "optional": true,
		"blurb": "Whether a spoken word is read under a picture, where nobody reads along with the pen ([PenPart]): a letter's."},
	"planned_first": {"label": "Planned first", "args": 0, "optional": true,
		"blurb": "What holds the plan works out where its acts fell, first, as the spine plans."},
	"pose_dealt": {"label": "Pose what is dealt", "args": 1, "optional": true,
		"blurb": "What is dealt posed at a moment, before the eye and what follows it."},
	"redress": {"label": "Redress", "args": 0, "optional": false,
		"blurb": "The environment dressed again at the next frame: a format whose look changed says it."},
	"ride_give": {"label": "Ride's give", "args": 1, "optional": true,
		"blurb": "What the eye's mount gives at a moment aboard what the set rides (a buzz, a nod at a jolt), radians about each axis."},
	"set_stood": {"label": "Set stood", "args": 1, "optional": true,
		"blurb": "The format told its set stood."},
	"stood_ebb": {"label": "What the water does", "args": 0, "optional": true,
		"blurb": "The water everything in a city is moved by, null where its air is no water."},
	"stood_box": {"label": "What stands", "args": 0, "optional": true,
		"blurb": "The box a format's distributions fill (m), empty before they stand: what a camera circles."},
	"glow_below": {"label": "Glow below", "args": 0, "optional": true,
		"blurb": "What glows in a format's distributions seen from above (`{image, rect}`: linear colors, meters), {} before they stand: what lights the bellies of clouds over them."},
	"glow_image": {"label": "Glow image", "args": 0, "optional": true,
		"blurb": "The picture of `glow_below`, null before what stands stands."},
	"glow_rect": {"label": "Glow rect", "args": 0, "optional": true,
		"blurb": "The ground `glow_below`'s picture covers (m), empty before what stands stands."},
	"skyline": {"label": "Skyline", "args": 0, "optional": true,
		"blurb": "How high what stands reaches over each place, smoothed (a Skyline), null before what stands stands."},
	"cloud_deck": {"label": "Cloud deck", "args": 0, "optional": true,
		"blurb": "The band billowing clouds fill over what stands (m), empty with none: where what flies may play among them."},
	"wind_carried": {"label": "Wind carried", "args": 1, "optional": true,
		"blurb": "The world's one wind at show time t ([Weather]): `{carried, velocity, strength}` - how far it has carried the air since the show began (m, a Vector3 in xz, in closed form), how fast it blows now (m/s, a Vector3 in xz) and how hard (0-1); {} with no Wind or no weather: what clouds, fireworks and fliers in a world built small drift on."},
	"weather_plan": {"label": "Weather plan", "args": 0, "optional": true,
		"blurb": "The world's weather as planned ([Weather.Plan]), null with no Wind or no weather: what a part asks each frame and works its wind out of in closed form ([method Weather.carried]), reading no row by key."},
	"episode_sky": {"label": "Episode's sky", "args": 0, "optional": true,
		"blurb": "The sky what stands is under as its distributions name it ([SkyField]), {} for none: what the sky is drawn from."},
	"sky_now": {"label": "Sky now", "args": 0, "optional": true,
		"blurb": "The sky over the world at this moment, as the Environment card tunes it ([SkyLook], another each moment where it becomes another), null for none: what the clouds' shadows are drawn from."},
	"ribbon_under": {"label": "Ribbon under it", "args": 0, "optional": true,
		"blurb": "The ribbon the world is bent onto ([Ribbon]), null where its ground is level: what a camera flies along."},
	"world_passes": {"label": "Ways through", "args": 0, "optional": true,
		"blurb": "The ways a camera goes through what stands, written with its distributions ([method Passes.of]: `only`, `list`), {} for none."},
	"world_moved": {"label": "How the world moves", "args": 0, "optional": true,
		"blurb": "How what stands moves whole over the show, and the line it may be set on (WorldMoves.Moved), null where it stands still."},
	"climes_over": {"label": "Stretches of weather", "args": 0, "optional": true,
		"blurb": "The stretches of the world with an hour and a weather of their own (Climes.Stood), null for none."},
	"what_stands": {"label": "All that stands", "args": 0, "optional": true,
		"blurb": "All of what stands as it was built ([DistributedPart]), the same one as long as it stands, {} before anything does: the ground small creatures live on."},
	"world_through": {"label": "World seen through", "args": 0, "optional": true,
		"blurb": "The world seen through a ribbon's back as it was built ([DistributedPart]), {} for none."},
	"eye_looks": {"label": "Eye's turning", "args": 0, "optional": true,
		"blurb": "How far the eye has turned since its shot began, and the shot a dissolve still shows ([WindowEye], its Looks: one record, written each frame): what a world seen through a ribbon's back is looked round by."},
	"shown_shots": {"label": "Shots ahead", "args": 0, "optional": true,
		"blurb": "The shots the eye sees through the show, known ahead ([ShownShots]: the same record as long as they stand), null while the show's length or what stands is not known: what flies by itself comes before them."},
	"world_reach": {"label": "World's reach", "args": 0, "optional": true,
		"blurb": "How far off an eye has something to see past what stands (m), 0 where nothing is: how far a camera sees and whether it looks out."},
	"land_under": {"label": "Land under it", "args": 0, "optional": true,
		"blurb": "The land what stands is on ([Landform]), null for none: what a camera flying over it keeps clear of."},
	"streets": {"label": "Streets", "args": 0, "optional": true,
		"blurb": "The streets a format's distributions were laid along, each a line along the ground (m), none before they stand: what a camera goes down."},
	"show_on": {"label": "Show on", "args": 3, "optional": true,
		"blurb": "Whether a screen shows what its part draws at a moment, by its key."},
	"still_between": {"label": "Still between", "args": 2, "optional": true,
		"blurb": "Whether a still begins between two spoken words, the pen out of the way for it ([PenPart]): a letter's."},
	"sound_share": {"label": "Sound's share", "args": 1, "optional": true,
		"blurb": "How much of the sounds sharing a name is let through, as the note's Environment has it: what a thing drawing its own sound draws."},
	"stands_in_air": {"label": "Stands in the air", "args": 0, "optional": true,
		"blurb": "What of a part's own the air goes round, boxes in the world, beside the set's things."},
	"starts": {"label": "Act starts", "args": 0, "optional": true,
		"blurb": "Where each act starts, as the placing part placed them (s)."},
	"take_acts": {"label": "Take acts", "args": 1, "optional": false,
		"blurb": "The acts handed to the placing part, none placed."},
	"the_bound_book": {"label": "The bound book", "optional": true,
		"blurb": "The part that is bound book, reached through the format (never by its class)."},
	"the_page": {"label": "The page", "optional": true,
		"blurb": "The part that is page, reached through the format (never by its class)."},
	"the_pages": {"label": "The pages", "optional": true,
		"blurb": "The part that is pages, reached through the format (never by its class)."},
	"to_deal": {"label": "To deal", "args": 0, "optional": true,
		"blurb": "An empty one of what a part deals ([Dealt]), for whoever plans the show to fill and hand over (`dealt_made`)."},
	"top_look": {"label": "Top's look", "args": 0, "optional": true,
		"blurb": "The look of the dressed top a format's things lie on ([DressedTop]), {} before it is dressed."},
	"top_seen": {"label": "Top seen", "args": 0, "optional": true,
		"blurb": "Where a dressed top is seen from at its widest, a `Transform3D` in the world, asked of the part that lays the thing read on it: what its light and air are laid out for."},
	"work_report": {"label": "Work report", "args": 0, "optional": true,
		"blurb": "What a feedback report says of the work at the table."},
	"writing_lay_out": {"label": "Writing lay out", "optional": true,
		"blurb": "A writing page laid out again where its document changed, asked of the part that lays it out (a book's hand) each frame before the page reads the moment."},
}
static var _said_questions := {}
static var _said_lock := Mutex.new()


## What the format, else the first part that answers [param what], says to [param args] - [param fallback] where none does: a duck
## question a part asks of the others through the format, never naming them (the radar's `overhead`, ...).
func asked(what: String, args: Array = [], fallback: Variant = null) -> Variant:
	var row: Dictionary = QUESTIONS.get(what, {})
	var by := answerer(what)
	if row.is_empty():
		_say_question(what, "no question called '%s' (Format.QUESTIONS)" % what)
	elif row.has("args") and args.size() != int(row["args"]):
		_say_question(what, "'%s' is asked with %d, its row says %d" % [what, args.size(), int(row["args"])])
	elif by == null and not bool(row["optional"]):
		_say_question(key + ":" + what, "%s: nothing answers '%s', which a part of it asks" % [key, what])
	return by.callv(what, args) if by != null else fallback


## A question asked wrongly ([method asked]) said once, by [param said_by].
static func _say_question(said_by: String, why: String) -> void:
	_said_lock.lock()
	var said := _said_questions.has(said_by)
	_said_questions[said_by] = true
	_said_lock.unlock()
	if not said:
		push_error("Format: " + why)


## Who answers question [param what]: the format where it has the method itself, else the first of its parts that does or holds
## what does (its `answers_for(what)`: a thing's play, [FacePlaysPart]); null for none ([method asked]).
func answerer(what: String) -> Object:
	if not QUESTIONS.has(what):
		_say_question(what, "no question called '%s' (Format.QUESTIONS)" % what)
	if has_method(what):
		return self
	for p in parts:
		if p.has_method(what):
			return p
		var held: Object = p.call("answers_for", what) if p.has_method("answers_for") else null
		if held != null:
			return held
	return null


## How much power the world has at [param t] (0-1; [param flicker]: a tube's collapse strobes, a glass takes it steady), and
## whether it is coming back: as the part that runs the grid says (its `power_at`, `rising`), whole where none does.
func grid(t: float, flicker := true) -> float:
	for p in parts:
		if p.has_method("power_at"):
			return float(p.call("power_at", t, flicker))
	return 1.0


func grid_rising(t: float) -> bool:
	for p in parts:
		if p.has_method("rising"):
			return bool(p.call("rising", t))
	return false


## The show's time as the format keeps it now (the held plan's `now`, else the feed's).
func now() -> float:
	var t := held_plan().now
	return t if not is_nan(t) else (feed.show_time() if feed != null else 0.0)


## ...and where that is in the whole show, wherever it was begun ([method ShowFeed.whole_time]).
func whole_now() -> float:
	return now() + (feed.part_from if feed != null else 0.0)


## WHAT THE PARTS HAVE A HAND CARRY, GATHERED ONCE: each part's `work_acts(thing_of)` (`[{name, tracks, t0, t1}]` - acts of the
## one act engine, [Work], each track on the thing [param thing_of] names (`thing_of.call(name)`: its index in the work, -1 for
## none) and placed at its times), in the parts' order.
func part_work(thing_of: Callable) -> Array:
	var out: Array = []
	for p in parts:
		if p.has_method("work_acts"):
			out.append_array(p.call("work_acts", thing_of))
	return out


## EACH TYPED ACT'S KEYS, GATHERED ONCE: each part's `keys(was)` (`{act: each key's moment}`, INF for one not placed or heard yet;
## [param was] the keys as they last stood, which a line under way keeps), merged in the parts' order.
func part_keys(was: Dictionary) -> Dictionary:
	var out := {}
	for p in parts:
		if p.has_method("keys"):
			out.merge(p.call("keys", was), true)
	return out


## WHAT EACH PART FEEDS ITS THING AT SHOW TIME [param t], GATHERED ONCE: each part's `feeds(t)` (`{role: {name: value}}`, what a
## thing's make reads to pose itself, [method PropRig.pose]), merged in the parts' order.
func part_feeds(t: float) -> Dictionary:
	var out := {}
	for p in parts:
		if p.has_method("feeds"):
			out.merge(p.call("feeds", t), true)
	return out


## THE SCRIPT READ, HANDED TO EVERY PART ONCE: each part's `took(parsed, seed, fresh)` - what a document reader made of the script
## ([param parsed]: its acts, its words and each part's own pieces), the night's [param seed], [param fresh] where it was read
## anew (not the same words handed again by a seek).
func part_took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	for p in parts:
		if p.has_method("took"):
			p.call("took", parsed, seed, fresh)


## THE WORLD AT [param t], ONCE A FRAME: what every part feeds its things ([method part_feeds]), every part posed ([method
## part_pose], with what it feeds as it is posed), then every thing the set stood posed with what it is fed by its key ([member
## world_rigs], each its rig's `pose`). Hands back the feeds.
func part_frame(t: float) -> Dictionary:
	var fed := part_feeds(t)
	fed.merge(part_pose(t), true)
	for k: Variant in world_rigs:
		var rig: Variant = world_rigs[k]
		if rig is Object and (rig as Object).has_method("pose"):
			(rig as Object).call("pose", t, fed.get(k, {}))
	return fed


## EVERY PART POSES ITS OWN THINGS at [param t] (its `pose(t)`), in the definition's order, once a frame: what each feeds its
## things as it is posed (a pose that hands back a Dictionary, `{thing: feed}`), gathered.
func part_pose(t: float) -> Dictionary:
	var out := {}
	for p in parts:
		if p.has_method("pose"):
			var fed: Variant = p.call("pose", t)
			if fed is Dictionary:
				out.merge(fed, true)
	return out


## WHEN THE EYE TURNS TO WHAT A PART DOES, GATHERED ONCE: the looks every part has for act [param i] (its `looks_for(i, spot)`:
## `[{t0, t1, spot, hold?, linger?, sticky?, leaves?, kind?}]`, [AttentionPart]'s), [param spot] what each asks where to look
## (`spot.call(key, fov)` - a key of the format's spots, a lens for a close one, 0 for its own), in the parts' order.
func part_looks(i: int, spot: Callable) -> Array:
	var out: Array = []
	for p in parts:
		if p.has_method("looks_for"):
			out.append_array(p.call("looks_for", i, spot))
	return out


## Where the eye is over show time, as a part performs it (its `eye_plan()`: a [HeadPlan]), {} where none does: what keeps clear
## of it asks here, never a part by name.
func eye_plan() -> Dictionary:
	for p in parts:
		if p.has_method("eye_plan"):
			return p.call("eye_plan")
	return {}


## The words as the format (a script that follows its own) or a part follows them (its `followed()`: `{follower, spoken_n, midway,
## heard_n}` - the [ReadingFollower], how many words the script says, whether the reading began part way, how many have been
## heard), {} where none does: when the first word came and the last ends is asked here, never of a part by name.
func words_followed() -> Dictionary:
	if has_method("followed"):
		return call("followed")
	for p in parts:
		if p.has_method("followed"):
			return p.call("followed")
	return {}


## Until when a look held from [param least] runs on to the end of the sentence being said, from spoken word [param after]: that
## sentence's end and a breath where it is heard ending by [param latest], else [param least] - what holds the eye on a thing a
## moment longer so it is not cut away from mid-sentence.
func sentence_end(after: int, least: float, latest: float) -> float:
	var heard := words_followed()
	var f: ReadingFollower = heard.get("follower")
	var ends: PackedByteArray = heard.get("ends", PackedByteArray())
	if f == null:
		return least
	for si in range(maxi(after, 0), mini(ends.size(), f.said1.size())):
		var w := f.said1[si]
		if w == ReadingFollower.NO_TIME or w > latest:
			break
		if w >= least and ends[si] == 1:
			return w + SENTENCE_BREATH
	return least


## The breath a look held to a sentence's end runs on past it ([method sentence_end]).
const SENTENCE_BREATH := 0.3


## The acts as placed over show time, as the format's script or a part places them (its `acts_planned()`: `{acts, t0, sp}` -
## each act a Dictionary with its `kind`, `after` (the word it falls before) and `len` (seconds at speed 1), and each one's
## start, INF until placed, and speed): what a part that plays acts reads, never a part by name. {} where none does.
func act_plan() -> Dictionary:
	if has_method("acts_planned"):
		return call("acts_planned")
	for p in parts:
		if p.has_method("acts_planned"):
			return p.call("acts_planned")
	return {}


## The acts as placed ([method act_plan]) as a frame reads them: the same arrays, no dictionary made or read.
class ActPlan:
	var acts: Array = []
	var t0 := PackedFloat32Array()
	var sp := PackedFloat32Array()
	var chars := {}
	var now := NAN                  # the moment the acts are placed against; NAN where the feed's time stands


## [method act_plan] typed ([ActPlan]), as the format or a part holds it (its `plan_held()`); an empty plan where none does.
func held_plan() -> ActPlan:
	if has_method("plan_held"):
		return call("plan_held")
	for p in parts:
		if p.has_method("plan_held"):
			return p.call("plan_held")
	return _no_plan


var _no_plan := ActPlan.new()


## The words as followed ([method words_followed]) as a frame reads them: the follower (null for none), how many words the
## script says, whether the reading began part way and how many have been heard.
class WordsHeld:
	var follower: ReadingFollower = null
	var spoken_n := 0
	var midway := false
	var heard_n := 0


## [method words_followed] typed ([WordsHeld]), as the format or a part holds it (its `words_held()`); no follower where none
## does.
func held_words() -> WordsHeld:
	if has_method("words_held"):
		return call("words_held")
	for p in parts:
		if p.has_method("words_held"):
			return p.call("words_held")
	return _no_words


var _no_words := WordsHeld.new()


var _look := FreeLook.new()                 # the eye as a person looking the paused show over turned it
var _look_reach := FreeLook.PIVOT           # how far ahead of the eye it turns about (m)
var _look_own := Transform3D()              # the show's own eye under the look, and the eye shown: one no part has posed
var _look_shown := Transform3D()            # since is given back its own before the parts advance
var _looked := false
var _filming := not Engine.get_write_movie_path().is_empty()


## Whether the show's eye can be looked over while it is paused ([StageLook]): any format seen through a camera of the world
## ([member world_camera]). Never in a render: what is exported is the show's own eye.
func can_look() -> bool:
	return not _filming and world_camera != null and is_instance_valid(world_camera)


## The eye turned [param yaw] and tipped [param pitch] radians about what it looks at (as far ahead as the part that flies it
## says, `look_reach`), drawn to [param reach] times as far, and lifted [param rise] meters, which breaks it free to be flown
## ([method can_look], [method Director.look_by]): held while the show is paused and eased back once it plays ([FreeLook]). ONE
## LOOK FOR EVERY FORMAT: the parts pose the show's own eye and never know of it.
func look_over(yaw: float, pitch: float, reach := 1.0, rise := 0.0) -> void:
	if not can_look():
		return
	if not _look.active():
		_look_reach = maxf(float(asked("look_reach", [], FreeLook.PIVOT)), 0.05)
	_look.look_by(yaw, pitch, reach, rise)


## Whether the eye is looked over now ([method look_over]).
func looked_over() -> bool:
	return _look.active()


## The show's own eye as the video has it now, in the world's own frame ([member world_root]): `{xf, fov, aspect}` - where it
## stands and looks (a Transform3D), its lens (degrees tall) and how wide the picture is against its height. Under any look a
## person laid over it ([method look_over]): what a render shows. {} where no camera of the world shows the format.
func show_eye() -> Dictionary:
	if world_camera == null or not is_instance_valid(world_camera) or not world_camera.is_inside_tree():
		return {}
	var global := world_camera.global_transform
	if _look.active() and world_camera.transform.is_equal_approx(_look_shown):
		global = global * world_camera.transform.affine_inverse() * _look_own
	var size := world_camera.get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var fov := world_camera.fov
	if world_camera.keep_aspect == Camera3D.KEEP_WIDTH:
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) / maxf(aspect, 0.01)))
	var frame := world_root.global_transform if world_root != null and is_instance_valid(world_root) \
		and world_root.is_inside_tree() else Transform3D.IDENTITY
	return {"xf": frame.affine_inverse() * global, "fov": fov, "aspect": aspect}


## Where the world's eye was drawn from, the look over the show's own while looked over: a room cut away round it ([WorldPart]).
func eye_drawn() -> Vector3:
	if world_camera == null or not is_instance_valid(world_camera) or not world_camera.is_inside_tree():
		return Vector3.ZERO
	return (world_camera.global_transform * world_camera.transform.affine_inverse() * _look_shown).origin \
		if _look.active() else world_camera.global_position


# The show's own eye given back before the parts advance, where none has posed it since the look was laid on it: a part that
# reads the eye (a follow, a thing aimed at the lens) reads the show's.
func _eye_own() -> void:
	if _looked and world_camera != null and is_instance_valid(world_camera) \
		and world_camera.transform.is_equal_approx(_look_shown):
		world_camera.transform = _look_own
	_looked = false


## What the show's eye looks at this frame (the world's), told by the part that poses it; not finite where none does: then it is
## where the middle of its picture meets the height it was stood to look at ([member looks_down_to]).
var looks_at := Vector3.INF
var looks_down_to := 0.0
var _lens := CameraAttributesPractical.new()      # the eye's as a profile dresses it, and its own the while
var _lens_was: CameraAttributes = null


# The eye given back its own depth of field before the parts advance: an opening pulls that one's focus.
func _lens_own() -> void:
	looks_at = Vector3.INF
	if _lens_was != null and world_camera != null and is_instance_valid(world_camera) and world_camera.attributes == _lens:
		world_camera.attributes = _lens_was
	_lens_was = null


# The profile over every camera ([CameraProfile]) laid on the eye as this frame has it, an opening's own focus pull mixed into it
# ([method CameraProfile.dress_over]) so the pull ends on the profile.
func _lens_profiled() -> void:
	if not (CameraProfile.on() or CameraProfile.far_soft()) or world_camera == null or not is_instance_valid(world_camera) \
			or not world_camera.is_inside_tree():
		return
	var own := world_camera.attributes as CameraAttributesPractical
	var pulling := own != null and own.dof_blur_far_enabled
	var at := looks_at
	if not at.is_finite():
		var eye := world_camera.global_position
		var way := -world_camera.global_basis.z
		var falls := (looks_down_to - eye.y) / way.y if absf(way.y) > 0.01 else 0.0
		at = eye + way * (falls if falls > 0.0 else maxf(absf(eye.y - looks_down_to), 1.0))
	var size := world_camera.get_viewport().get_visible_rect().size
	if CameraProfile.dress_over(world_camera, at, size, _lens, own) if pulling \
		else CameraProfile.dress(world_camera, at, size, _lens):
		_lens_was = own


# The look laid on the eye the parts posed, once they all have ([method look_over]).
func _eye_looked(delta: float) -> void:
	if not _look.active() or world_camera == null or not is_instance_valid(world_camera):
		return
	_look_own = world_camera.transform
	_look_shown = _look.eye(_look_own, delta, feed != null and feed.paused(), _look_reach)
	world_camera.transform = _look_shown
	_looked = true


## The stage changed size (a window resize, or the export's fixed render size being
## applied). A format that sizes its own render targets off the stage re-sizes them here.
func on_stage_resized(size: Vector2) -> void:
	for p in parts:
		p.on_stage_resized(size)


## Whether the reading's document ([param subs]'s) changed since this format last asked ([LiveDocument]): a format works its
## document out again only then, never by comparing the document itself each frame. A holder that does not count is always
## changed.
func doc_changed(subs: Object) -> bool:
	var v := LiveDocument.version(subs)
	if v < 0:
		return true
	var id := subs.get_instance_id()
	if v == _doc_seen and id == _doc_holder:
		return false
	_doc_seen = v
	_doc_holder = id
	return true


## The document taken as changed at the next ask ([method doc_changed]): what a format that lets its document go says.
func doc_forget() -> void:
	_doc_seen = -1


var _doc_seen := -1
var _doc_holder := 0


## Session teardown (the Director detached). Release anything held.
func release() -> void:
	if given_up:
		return
	if building() and not built():
		_give_up()
		return
	_look.reset()
	for p in parts:
		p.release()


# --- built aside ------------------------------------------------------------------------------------------

## Built off the stage by a thread that is not the app's: on a worker of its own ([method build_away]), or by whoever stands one
## for a look. Its long loops then give the app a breath ([method breathe]).
var aside := false
## Out of the tree and coming back: its leaving is no teardown (a part's `_exit_tree` asks).
var away := false
## ...built for the show, so what it bakes goes on a thread of its own once it is back ([method WorkPhysics.build]).
var live_build := false
## Left by its session while it was being built ([method release]): it frees itself once the build is done, and whoever held it
## makes another.
var given_up := false
var _build_task := -1
var _away_from: Node = null
var _away_at := -1
var _breaths := 0


## [param build] run on a worker with this format out of the tree, its world with it (a worker may touch no node in it): whoever
## asks holds the show meanwhile, sees it done ([method built]) and puts it back ([method settle_away]). Each part that keeps
## something in the world a build may not carry lets go of it first (its `built_away()`), and takes it up again as the format
## comes back (`built_back()`).
func build_away(build: Callable, what: String) -> void:
	parts_do(&"built_away")
	_away_from = get_parent()
	_away_at = get_index()
	away = true
	aside = true
	live_build = true
	_away_from.remove_child(self)
	_build_task = WorkerThreadPool.add_task(build, false, what)


## Whether a build of it is in hand ([method build_away]), and whether that is done.
func building() -> bool:
	return _build_task >= 0


func built() -> bool:
	return _build_task >= 0 and WorkerThreadPool.is_task_completed(_build_task)


## The build in hand done ([method Workers.wait]ed for, if it is not yet: a session let go mid-build) and the format put back
## where it was.
func settle_away() -> void:
	if _build_task < 0:
		return
	Workers.wait(_build_task)
	_build_task = -1
	aside = false
	live_build = false
	if _away_from != null and is_instance_valid(_away_from):
		_away_from.add_child(self)
		_away_from.move_child(self, mini(_away_at, _away_from.get_child_count() - 1))
	parts_do(&"built_back")
	away = false
	_away_from = null


## The session over, and whoever holds it done with it: let go and freed - by itself, where it is still being built ([member
## given_up]).
func retire() -> void:
	release()
	if not given_up:
		queue_free()


## Let go of while a worker builds it: THE APP'S THREAD NEVER WAITS FOR A BUILD NOBODY WILL SEE. What it asks of the show is let
## go at once (a part's `build_left()`); the rest is let go and freed once the worker is done, on a stage of its own that is
## never drawn - the one it came from may hold another by then.
func _give_up() -> void:
	given_up = true
	parts_do(&"build_left")
	await Workers.until(_build_task)
	_build_task = -1
	var apart := SubViewport.new()
	apart.own_world_3d = true
	apart.render_target_update_mode = SubViewport.UPDATE_DISABLED
	(Engine.get_main_loop() as SceneTree).root.add_child(apart)
	apart.add_child(self)
	parts_do(&"built_back")
	aside = false
	live_build = false
	away = false
	_away_from = null
	_look.reset()
	for p in parts:
		p.release()
	apart.queue_free()


## Every part that has method [param what] told it, handed [param args].
func parts_do(what: StringName, args: Array = []) -> void:
	for p in parts:
		if p.has_method(what):
			p.callv(what, args)


## Whether what is baked in it is baked on the caller's thread: built aside for a look, or out of the tree.
func solves_here() -> bool:
	return not live_build and (aside or not is_inside_tree())


## A breath for the app, in a format built [member aside]: a worker in a long loop of GDScript holds the engine's object locks so
## tightly that the main thread draws at a few frames a second; a moment given up now and then gives it back its frames and the
## build gets no slower. It changes nothing built.
func breathe() -> void:
	if not aside:
		return
	_breaths += 1
	if _breaths % 64 == 0:
		OS.delay_usec(0)


## A part's step on the app's thread that took [constant SLOW_MS] or longer since [param t0] (usec), said in the log by the part
## and the step: what a long frame of the stage was spent on, as the stage governor says only how long it was.
func _slow(what: String, who: Object, t0: int) -> void:
	var ms := (Time.get_ticks_usec() - t0) / 1000
	if ms >= SLOW_MS:
		print("ghost: slow frame - %s %s took %d ms"
			% [(who.get_script() as Script).resource_path.get_file().get_basename(), what,
			ms])
