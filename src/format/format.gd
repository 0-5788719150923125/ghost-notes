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

## The formats are DATA: one definition a format, `data/formats/KEY.json` ([member REGISTRY]; next/formats_as_data.md) - a
## `label`, a `blurb` and the fields below. Adding a presentation is a definition there, never new control flow in the Director.
## Keys are what `--format NAME`, `[director] format` in `user://ghost.cfg` and a note's `format: use:` take; `order` is the
## Format picker's.
##
## Every row without a `mode` is a format of the Format card ([FormatCard]): its shared rows are
## shown by `uses` and its own by `card`.
##
##   label   its name in the Format picker
##   order   where it stands in the Format picker
##   parts   what it is made of: each `{part, settings}`, `part` a key of [constant FormatPart.PARTS] ([method assemble]) - one
##           [Format] class for every format so made, never a subclass. A definition names everything by key, never a path.
##   script  for a format not yet made of parts: its script - kept by key in [constant SCRIPTED], never in its definition
##   uses    which optional settings it uses, as the Format card's group names ([constant FEATURES]); a setting a format
##           has no use for is hidden (declared here, not branched on in the panel). `scenes`: it cuts
##           the Director's scenes, so Scene hold and Flourishes mean something. `camera` (its shots steered by
##           the Camera card's Severity, [CameraCard]), `films`,
##           `illustrations` (the note's Pictures card stands), `handwriting` (the shared hand row),
##           `ink` (a voice's pen color, on the Voice card). `opening`: it draws an opening of its own
##           through the intro hold ([Openings], [ShowOpening]) and the Intro & outro card offers one.
##   frames  the frames it can be shown in (next/notes.md): landscape 16:9 for every
##           one, standard 4:3 where a narrower view still holds it (a set seen through a camera keeps
##           its height and loses its sides), portrait 9:16 only where it was measured to work (a table's camera
##           holds its frame's short side, [method CardsLook.lens]: portrait sees the table turned on end).
##   needs   optional: what it needs from the note beyond a sound to cut on. Formats that show a
##           reading (its words, timed by the voice) are not offered for a note with only a song. An
##           `episode` (a table show's, which Table makes): offered to a note with one, and such a note
##           is offered nothing else ([method offered]).
##   card    optional: the format's own rows ([constant SCRIPTED], by key) - a script answering `for_note(ctx)`,
##           `capture()` and `apply(block)`, built into the Format card under the shared rows. What it
##           keeps is part of the Format card's one block; what it hands the reading (its `walk`,
##           `publish`) is why a change to or from such a format opens the note again.
##   about   optional: what the format's own rows say first on the Format card (what an episode in it is).
##   capabilities  optional: what the format asks of the platform ([Capabilities]); a format
##           impossible here is grayed in the picker, saying why.
##   intro_tip, outro_tip  optional: what the Intro & outro card's holds say under this format.
##   follow  optional: how its camera follows what it turns to, as its own ([CameraFollow] settings; the Camera card's are
##           laid over them, [method camera_follow]). A format without one flies no follow.
##   mode    optional: the component it belongs to, which shows its readings in it (the table, the desk and the studio are
##           Table's, drawn from an episode Table produced). Never remembered as the setting ([method pickable]);
##           its component pins it for the session (see [member Director.format_override]). Its script may answer, for the
##           agents who make an episode for it (asked by path, [TableProducer]): `voiced(text, doc)` (the voice's rests for its
##           own work, [EpisodeWalk]), `own_table()` (the table its episodes are blocked on, where it sets its own),
##           `reader_marks()` (a pattern of the marks a reader may write in its passages, kept there) and `reader_rules(told)`
##           (what the reader is told of them; [param told] its passage's planned work, where the format has it written,
##           `own_work`).
##   own_set optional: an episode shown in it is set by the format itself - no surface or room painted, nothing for a set dresser
##           to build; its table is the script's `own_table()` ([method TableEpisode.own_set]).
##   own_work optional (with own_set): its reader writes the work among its words, as the format's marks - no puppeteer blocks it
##           and no table is set for it (the format sets out its own things), and each passage's reader is told its planned work
##           to write ([method TableEpisode.own_work]).
##   episode_own optional: the settings of its parts (`"part.field"`, each a row its part marks `note`) that each episode keeps of
##           its own rather than its note ([EpisodeOwn], [PartRows]): the studio's things - which make plays each, where it
##           stands.
##   bare    optional: it takes no settings - the Format card shows nothing under the picker and picking
##           it resets the Director's dials to their defaults (Auto's definition).
##   blurb   one line, for the picker's tooltip and docs/media.md - one string literal, not a `+`
##           continuation, so docs.py reads it whole
## Where the formats are kept: one definition each, `KEY.json` (next/formats_as_data.md).
const DIR := "res://data/formats"
## A part's step this long or longer on the app's thread (ms) is said in the log ([method _slow]).
const SLOW_MS := 250

## THE CODE A FORMAT NOT YET MADE OF PARTS STILL HAS, by its key (laid into its row as the definitions are read): its `script`,
## the script it is built from with its parts under it, and `card`, its own rows on the Format card. Kept here so a definition
## holds no path; a row goes as its format becomes parts alone (next/formats_as_data.md).
const SCRIPTED := {
	"book": {},
	"comic": {},
	"desk": {"card": "res://src/row/episode_desk_rows.gd"},
	"dispatch": {"card": "res://src/dispatch/dispatch_rows.gd"},
	"letter": {"card": "res://src/row/letter_rows.gd"},
	"likeness": {},
	"notebook": {},
	"popup": {"card": "res://src/row/popup_rows.gd"},
	"table": {},
	"tablet": {},
}

## The formats by key, in their `order` (the Format picker's), each the definition kept at [constant DIR] - read once, as the
## class is first named. A file there that is no format's definition is an error, said.
static var REGISTRY: Dictionary = _read_all()


static func _read_all() -> Dictionary:
	var found: Array = []
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".json"):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(f)))
		if not (d is Dictionary) or not (d as Dictionary).has("label") or not (d as Dictionary).has("blurb"):
			push_error("Format: %s is no format's definition (a label and a blurb at least)" % f)
			continue
		found.append([float((d as Dictionary).get("order", 1000.0)), f.get_basename(), d])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and String(a[1]) < String(b[1])))
	var out := {}
	for e: Variant in found:
		var row: Dictionary = e[2]
		row.merge(SCRIPTED.get(String(e[1]), {}), true)
		out[String(e[1])] = row
	return out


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


## The mode [param key]'s format belongs to (a row's `mode`), or "" for one every note may pick.
static func mode_of(key: String) -> String:
	return String(Registry.field(REGISTRY, key, "mode", ""))


## The keys a picker offers, in registry order: every format no mode owns.
static func pickable() -> Array:
	var out: Array = []
	for k: Variant in REGISTRY:
		if mode_of(k).is_empty():
			out.append(k)
	return out

## The groups a row's `uses` may name, each a group of the Format card's settings (the REGISTRY's note says what each is).
const FEATURES := ["scenes", "camera", "films", "illustrations", "handwriting", "ink", "opening"]

static var _told := {}           # what [method uses] reported unknown, once each


## Does [param key]'s format use the [param feature] group? Unknown media and features answer true - a setting that does nothing
## is the lesser failure than a control the author cannot find - and are reported, once each.
static func uses(key: String, feature: String) -> bool:
	if not feature in FEATURES:
		_unknown("feature", feature)
		return true
	if not REGISTRY.has(key):
		_unknown("format", key)
		return true
	return feature in (Registry.field(REGISTRY, key, "uses", []) as Array)


## Whether [param name] was reported as an unknown [param what]: a "format" or "feature" ([method uses]), or a "definition",
## "part" or "setting" ([method assemble]).
static func told(what: String, name: String) -> bool:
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
		for im: Variant in (made.call("pictures_of_note", note, out) as Array):
			# (each the part made listed on the Pipeline by its maker's own section, never the Pictures section again)
			all.append(im if own_keys.has(String((im as Dictionary).get("key", "")))
				else (im as Dictionary).merged({"made": true}))
		out = all
	return _once(out)


## The file what [param key]'s format makes for note [param note] beyond its words is kept in (a pop-up book's design), for a
## card to watch ([FileWatch]) and list its pictures again when it changes; "" for none.
static func pictures_file(key: String, note: String) -> String:
	var made := _script_with(key, "pictures_file")
	return String(made.call("pictures_file", note)) if made != null and not note.is_empty() else ""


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
	return s.callv(method, args) if s != null else dflt


## The format's script, else the first of its parts, with a static method [param method] (null where none has it), found once.
static func _script_with(key: String, method: String) -> GDScript:
	var at := key + "/" + method
	if _pictures_scripts.has(at):
		return _pictures_scripts[at]
	var own: GDScript = null
	var path := String(Registry.field(REGISTRY, key, "script", ""))
	var scripts: Array = [load(path) as GDScript] if not path.is_empty() else []
	# ...else the first of its parts that says so
	for p: Variant in (REGISTRY.get(key, {}) as Dictionary).get("parts", []):
		var part_path := FormatPart.script_of(String((p as Dictionary).get("part", "")) if p is Dictionary else "")
		if not part_path.is_empty():
			scripts.append(load(part_path) as GDScript)
	for script: Variant in scripts:
		if own != null or script == null:
			continue
		for m in (script as GDScript).get_script_method_list():
			if String((m as Dictionary)["name"]) == method:
				own = script
	_pictures_scripts[at] = own
	return own


## Each frame's size at 1080p, in pixels.
const FRAME_SIZES := {"landscape": Vector2i(1920, 1080), "standard": Vector2i(1440, 1080), "portrait": Vector2i(1080, 1920)}
## Each frame as the Format card's Frame offers it, in [constant FRAME_SIZES]'s order.
const FRAME_LABELS := {"landscape": "Landscape  16:9", "standard": "Standard  4:3", "portrait": "Portrait  9:16"}


## The frames [param key]'s presentation can be shown in.
static func frames(key: String) -> Array:
	return Registry.field(REGISTRY, key, "frames", ["landscape"])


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
	var v: Format = assemble(row, (load(String(row["script"])) as GDScript).new() if row.has("script") else Format.new())
	v.key = key
	v._assembled = true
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
	for entry: Variant in definition.get("parts", []):
		var named := String((entry as Dictionary).get("part", "")) if entry is Dictionary else ""
		var path := FormatPart.script_of(named)
		var script: Script = load(path) if not path.is_empty() and ResourceLoader.exists(path) else null
		var made: Variant = (script as GDScript).new() if script != null and script.can_instantiate() else null
		if not (made is FormatPart):
			_unknown("part", named)
			if made is Node:
				(made as Node).free()
			continue
		var part: FormatPart = made
		var rows: Dictionary = script.get_script_constant_map().get("FIELDS", {})
		var told: Dictionary = (entry as Dictionary).get("settings", {}) if (entry as Dictionary).get("settings") is Dictionary \
			else {}
		for k: Variant in told:
			if not rows.has(k):
				_unknown("setting", "%s.%s" % [named, k])
		for k: Variant in rows:
			part.settings[k] = told[k] if told.has(k) else Registry.field(rows, String(k), "default")
		part.defined = part.settings.duplicate(true)
		part.format = f
		part.name = named
		f.parts.append(part)
		f.add_child(part)
	f._took_parts()
	return f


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
## [param args]: its script's static where it still has one ([constant SCRIPTED]), else the first part its definition names whose
## script answers it, called with the key first - null where none does.
static func answer(key: String, what: String, args: Array = []) -> Variant:
	var row: Dictionary = REGISTRY.get(key, {})
	var path := String(row.get("script", ""))
	var script: GDScript = load(path) as GDScript if not path.is_empty() else null
	if script != null and script.has_method(what):
		return script.callv(what, args)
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


## Whether format [param key] shows a table show's episodes (it `needs` one): each keeps its own things ([EpisodeOwn]).
static func makes_episodes(key: String) -> bool:
	return (Registry.field(REGISTRY, key, "needs", []) as Array).has("episode") if REGISTRY.has(key) else false


## The settings of format [param key]'s parts each episode keeps of its own ([constant REGISTRY] `episode_own`): `"part.field"`.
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
		var path := FormatPart.script_of(named)
		var script: Script = load(path) if not path.is_empty() and ResourceLoader.exists(path) else null
		var rows: Dictionary = script.get_script_constant_map().get("FIELDS", {}) if script != null else {}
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
		var rows: Dictionary = (p.get_script() as Script).get_script_constant_map().get("FIELDS", {})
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
	if v >= 0 and v == _doc_taken and subs.get_instance_id() == _doc_taker and Illustrations.revision == _pics_taken:
		return
	_doc_taken = v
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
var _doc_taken := -2
var _doc_taker := 0
var _pics_taken := -1
var _note_parts := {}                   # the note's own settings as last taken ([method take_note])


## The registry key this instance was built from.
var key := "full"

## What this format reads of the show ([ShowFeed]): the session's seed, the camera and handwriting a
## person chose, the holds at each end, the fade, and the hold left on the scene that is up. Handed by
## [method Director.attach]; the live show for a format nobody handed one (a test). A format reads the
## show here, never by the Director's name (it is below the player: docs/structure.md).
var feed: ShowFeed = ShowFeed.playing()

## How this format's camera follows what it turns to ([CameraFollow]): the Camera card's settings ([member
## ShowFeed.camera_follow]) over its format's own ([method follow_of]; a format built by hand, under no key of its own, is
## known by its script).
func camera_follow() -> Dictionary:
	var own := follow_of(key)
	if own.is_empty():
		var path := String(get_script().resource_path) if get_script() != null else ""
		for k: Variant in REGISTRY:
			if String(Registry.field(REGISTRY, k, "script", "")) == path:
				own = follow_of(String(k))
	return CameraFollow.settings(own, feed.camera_follow if feed != null else {})


## The stage this format is mounted in - the SubViewport [main] composites. Set by
## [method mount] before the Director attaches.
var stage: SubViewport = null


## Mount on the stage. The base parents itself; a format with its own furniture (panel viewports, a
## page) builds it here.
##
## Seed-independent work only: mounting happens before the Director has resolved the session seed, so
## anything sampled belongs in [method begin_session].
func mount(st: SubViewport) -> void:
	_assemble_own()
	stage = st
	st.add_child(self)
	for p in parts:
		var t0 := Time.get_ticks_usec()
		p.mount(st)
		_slow("mount", p, t0)


## A format built from its script alone (a test's `LetterPart.new()`) takes the parts its definition names as it is mounted: the
## definition naming its script, or the nearest script it extends - so however a format is built, it is its definition. One made
## by [method make] already has them.
func _assemble_own() -> void:
	if _assembled:
		return
	_assembled = true
	if not parts.is_empty():
		return
	var s: Script = get_script()
	while s != null and s != Format:
		for k: Variant in REGISTRY:
			if String((REGISTRY[k] as Dictionary).get("script", "")) == s.resource_path:
				assemble(REGISTRY[k], self)
				key = String(k)
				return
		s = s.get_base_script()


var _assembled := false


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
	_eye_own()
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
	if poses_parts:
		part_pose(now())
	_eye_looked(delta)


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
## nothing answers, is an error said once, never a silent fallback
## (next/framework.md, "Data checked as code").
const QUESTIONS := {
	"after_last": {"label": "After the last word", "args": 0, "optional": true,
		"blurb": "How long the show goes on after the voice's last word (s): the spine's."},
	"all_planned": {"label": "All planned", "args": 0, "optional": true,
		"blurb": "The last word of a plan made again: what holds the plan works out what follows from it all."},
	"aspect": {"label": "Frame aspect", "args": 0, "optional": true,
		"blurb": "The frame the format's picture is shown in, width over height: what a game's pages and lens are laid out for."},
	"arrival_at": {"label": "Arrival", "args": 2, "optional": true,
		"blurb": "When a message reaches a device after a moment, for a role (s)."},
	"black_from": {"label": "Black from", "args": 1, "optional": true,
		"blurb": "When the black before fade up `i` is whole (s): the spine's."},
	"book_arc": {"label": "Book's arc", "args": 0, "optional": true,
		"blurb": "How far the book's leaf arcs as it turns, for its debug line."},
	"book_build_world": {"label": "Book build world", "optional": true,
		"blurb": "A book's build world, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_cover_font": {"label": "Book cover font", "optional": true,
		"blurb": "A book's cover font, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_debug_more": {"label": "Book's debug", "args": 0, "optional": true,
		"blurb": "More for the book's debug line, from the part beside it."},
	"book_decorate_word": {"label": "Book decorate word", "optional": true,
		"blurb": "A book's decorate word, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_draw_image": {"label": "Book draw image", "optional": true,
		"blurb": "A book's draw image, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_draw_overlay": {"label": "Book draw overlay", "optional": true,
		"blurb": "A book's draw overlay, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_draw_page": {"label": "Book draw page", "optional": true,
		"blurb": "A book's draw page, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_draw_paper": {"label": "Book draw paper", "optional": true,
		"blurb": "A book's draw paper, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_fade_out": {"label": "Book fade out", "optional": true,
		"blurb": "A book's fade out, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_glyph_xform": {"label": "Book glyph xform", "optional": true,
		"blurb": "A book's glyph xform, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_ink_for": {"label": "Book ink for", "optional": true,
		"blurb": "A book's ink for, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_layout": {"label": "Book's layout", "args": 0, "optional": true,
		"blurb": "The pages a part beside a book's pages lays out itself (a page of frames'), never typeset: none where the pages typeset the document."},
	"book_leaf_bend": {"label": "Book leaf bend", "optional": true,
		"blurb": "A book's leaf bend, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_leaf_turn": {"label": "Leaf turned", "args": 0, "optional": true,
		"blurb": "Where a book's leaf is as the part that plans its turns has it (a pen writing its leaves), a `BookKit.LeafTurn`: its `spread`, and its `to` and `k` while it turns; none, the book turns it as the reading reaches the next spread."},
	"book_open_now": {"label": "Book open now", "optional": true,
		"blurb": "A book's open now, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_shut_back": {"label": "Shut over its back", "args": 0, "optional": true,
		"blurb": "Whether a book, where it is not lying open, is shut over its back - the back board brought over the front, as a book read through is closed - asked of the part beside it; over its front where none answers."},
	"book_opens_at": {"label": "Opens at", "args": 0, "optional": true,
		"blurb": "When a closed book starts to open (show seconds): what its camera's entrance sweeps across; none where the book opens as its own timing says."},
	"book_page_pad": {"label": "Book page pad", "optional": true,
		"blurb": "A book's page pad, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_page_pad_bottom": {"label": "Book page pad bottom", "optional": true,
		"blurb": "A book's page pad bottom, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_page_pad_top": {"label": "Book page pad top", "optional": true,
		"blurb": "A book's page pad top, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_page_state": {"label": "Book page state", "optional": true,
		"blurb": "A book's page state, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_place_leaves": {"label": "Book place leaves", "optional": true,
		"blurb": "A book's place leaves, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_reading_at": {"label": "Book reading at", "args": 0, "optional": true,
		"blurb": "The frame of a book of frames being read, a `BookKit.FrameRead` (`page`, `rect`, `shot`, `contain`), for its camera: none where the book is read by its words."},
	"book_refresh_pages": {"label": "Book refresh pages", "optional": true,
		"blurb": "A book's refresh pages, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_set_cover": {"label": "Book set cover", "optional": true,
		"blurb": "A book's set cover, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_spread_bare": {"label": "Bare spread", "args": 0, "optional": true,
		"blurb": "Whether the open spread has nothing standing on it (a pop-up book's sources): its camera looks from above."},
	"book_standing": {"label": "Standing", "args": 1, "optional": true,
		"blurb": "What stands on a spread lying open, a `BookKit.Standing` (each panel's top edge, the tallest): a pop-up book's scene, which its reading camera keeps in frame; none where nothing stands on a page."},
	"book_spread_wanted": {"label": "Book spread wanted", "optional": true,
		"blurb": "A book's spread wanted, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_turn_due": {"label": "Turn due", "args": 0, "optional": true,
		"blurb": "How long until a book's leaf turns as the part that plans its turns has it (s; 0 or less while it turns, INF for none): what a clipped photo comes down for."},
	"book_turn_lead": {"label": "Book turn lead", "optional": true,
		"blurb": "A book's turn lead, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_turn_ready": {"label": "Book turn ready", "optional": true,
		"blurb": "A book's turn ready, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_typeset_in": {"label": "Book typeset in", "optional": true,
		"blurb": "A book's typeset in, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_underline": {"label": "Book underline", "optional": true,
		"blurb": "A book's underline, asked of the part beside it (a pop-up book's, a hand's, clipped photos'); the book's own where none answers."},
	"book_writing_at": {"label": "Writing at", "args": 1, "optional": true,
		"blurb": "Where a pen writes a book's open spread so many seconds ahead, a `BookKit.WritingAt`: its `page` (its leaf) and `y` (how far down it), what its camera frames; none where no pen writes it."},
	"brightness_scale": {"label": "Own blacks", "args": 1, "optional": true,
		"blurb": "The format's own share of the picture at a moment (0 black): the spine's fades."},
	"camera_aim": {"label": "Camera aim", "args": 0, "optional": true,
		"blurb": "Where the format's camera aims now, in the world: what a pen pointed at the lens is held over."},
	"camera_lead": {"label": "Camera lead", "args": 0, "optional": true,
		"blurb": "How long a camera's framing looks ahead of what it frames (s): a page's pen is picked up once it has had that long."},
	"close_from": {"label": "Close from", "args": 0, "optional": true,
		"blurb": "Where the show's close begins (s): the last word and what is done after it."},
	"desk_camera_pace": {"label": "Desk camera pace", "optional": true,
		"blurb": "A desk's camera pace, asked of the part beside it (a letter's, an episode desk's); the desk's own where none answers."},
	"desk_end_fade": {"label": "Desk end fade", "optional": true,
		"blurb": "A desk's end fade, asked of the part beside it (a letter's, an episode desk's); the desk's own where none answers."},
	"desk_ended": {"label": "Desk ended", "optional": true,
		"blurb": "A desk's ended, asked of the part beside it (a letter's, an episode desk's); the desk's own where none answers."},
	"desk_ensure_doc": {"label": "Desk ensure doc", "optional": true,
		"blurb": "A desk's ensure doc, asked of the part beside it (a letter's, an episode desk's); the desk's own where none answers."},
	"desk_framing": {"label": "Desk framing", "optional": true,
		"blurb": "A desk's framing, asked of the part beside it (a letter's, an episode desk's); the desk's own where none answers."},
	"desk_opening": {"label": "Desk opening", "optional": true,
		"blurb": "A desk's opening, asked of the part beside it (a letter's, an episode desk's); the desk's own where none answers."},
	"desk_wander_time": {"label": "Desk wander time", "optional": true,
		"blurb": "A desk's wander time, asked of the part beside it (a letter's, an episode desk's); the desk's own where none answers."},
	"dress": {"label": "Dress", "args": 1, "optional": false,
		"blurb": "The environment dressed now with what a format hands in (the environment part's)."},
	"ends": {"label": "Act ends", "args": 0, "optional": true,
		"blurb": "Where each act ends, as the placing part placed them (s)."},
	"environment_levels": {"label": "Environment levels", "args": 1, "optional": true,
		"blurb": "Each element's share of itself at a moment, from a format whose own lights flicker."},
	"environment_room": {"label": "Environment lights the room", "args": 0, "optional": true,
		"blurb": "Whether the note's Environment lights the room itself (its sky, sun or lamps out of the shot): a part's own room light stands down."},
	"environment_tune": {"label": "Environment tune", "optional": true,
		"blurb": "A format's own lights tuned by the Environment block (a lamp, candles: [member EnvironmentRig.tune_own])."},
	"episode_report": {"label": "Episode report", "args": 0, "optional": true,
		"blurb": "What a feedback report says of the episode playing."},
	"eye_spot": {"label": "Eye's spot", "args": 1, "optional": true,
		"blurb": "Where the eye is looking at a moment, for a carried thing kept out of its way."},
	"fade_at": {"label": "Fade at", "args": 1, "optional": true,
		"blurb": "How black the picture is at a moment (0 up, 1 black): the spine's."},
	"feed_static": {"label": "Static", "args": 0, "optional": true,
		"blurb": "How much snow a security feed's screen shows."},
	"film_power": {"label": "Film power", "args": 1, "optional": true,
		"blurb": "How much power a screen's footage has at a moment, by its key (0-1)."},
	"follow_heard": {"label": "Follow heard", "args": 1, "optional": false,
		"blurb": "The words heard so far handed to the spine."},
	"follow_words": {"label": "Follow words", "args": 7, "optional": false,
		"blurb": "The words a document says handed to the spine to follow."},
	"frame_covered": {"label": "Frame covered", "args": 0, "optional": true,
		"blurb": "Whether the frame is covered by something of the format's own (its plan waits)."},
	"framing_wide": {"label": "Wide framing", "args": 0, "optional": false,
		"blurb": "A book's wide view as its framing stands now, for a part that frames by it."},
	"generate": {"label": "Generate", "args": 1, "optional": false,
		"blurb": "The set stood again from what a format hands its generator (the set part's)."},
	"lamp_share": {"label": "Lamp share", "args": 0, "optional": true,
		"blurb": "How strongly the lamp throws its light (the Environment's share)."},
	"live_texture": {"label": "Live texture", "args": 0, "optional": true,
		"blurb": "The picture a device shows live (a note played inside another)."},
	"live_view": {"label": "Live view", "args": 0, "optional": true,
		"blurb": "The live view's picture, for a screen that shows it."},
	"look_reach": {"label": "Look reach", "args": 0, "optional": true,
		"blurb": "How far ahead of the eye what it looks at is (m): what a paused show looked over turns about ([method look_over])."},
	"measure_set": {"label": "Measure set", "optional": true,
		"blurb": "What a part works out of where the set's things stand, on the worker that stood it ([method SetPart.stand])."},
	"minutes_at": {"label": "Minutes at", "args": 1, "optional": true,
		"blurb": "The time of day at a moment, in minutes past midnight."},
	"on_reading": {"label": "On the reading", "args": 2, "optional": true,
		"blurb": "A moment of an act's own time put on the reading's clock (s)."},
	"opening_at": {"label": "Opening at", "args": 0, "optional": true,
		"blurb": "Where the opening's settle begins (s): the spine's."},
	"opening_held_at": {"label": "Opening held at", "args": 0, "optional": true,
		"blurb": "Where the opening's settle begins, held by the format itself (a desk's, a table's)."},
	"opening_title": {"label": "Opening title", "args": 0, "optional": false,
		"blurb": "The name the opening shows, for the part that colors it."},
	"overhead": {"label": "Overhead", "args": 0, "optional": true,
		"blurb": "What passes overhead for the radar to show."},
	"page_during": {"label": "Page during", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): during."},
	"page_head": {"label": "Page head", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): head."},
	"page_in_hand_by": {"label": "Page in hand by", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): in hand by."},
	"page_ink": {"label": "Page ink", "args": 2, "optional": true,
		"blurb": "The ink a pen writes on a page, drawn once at a scale (an `InkPicture.Laid`, null until drawn): what a book's page drawn shows in place of its words, as far as `page_written` says."},
	"page_length": {"label": "Page length", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): length."},
	"page_now": {"label": "Page now", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): now."},
	"page_opening": {"label": "Page opening", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): opening."},
	"page_park": {"label": "Page park", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): park."},
	"page_point": {"label": "Page point", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): point."},
	"page_shot": {"label": "Page shot", "args": 0, "optional": true,
		"blurb": "What a page camera frames now, a `PageShot` (the wide look and the close one, how close it is between them, the page up): the page's owner's - a book's framing, the desk, the tablet's browsing."},
	"plan_again": {"label": "Plan again", "args": 0, "optional": true,
		"blurb": "The plan made again where a note set a setting it reads ([method take_note]): the spine's."},
	"page_rest_near": {"label": "Page rest near", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): rest near."},
	"page_sketches": {"label": "Page sketches", "args": 1, "optional": true,
		"blurb": "The sketches a pen lays on a page by now, each as far down it as the nib has swept: what a book's page drawn lays over its ink."},
	"page_written": {"label": "Page written", "args": 1, "optional": true,
		"blurb": "How far the pen has got on a page now, in its writes: how much of its `page_ink` a book's page drawn shows."},
	"pick": {"label": "Pick", "optional": true,
		"blurb": "Which scene the format picks to show next, asked of its picker (the Director's schedule asks it)."},
	"picture": {"label": "Picture", "args": 1, "optional": true,
		"blurb": "A picture by its key, for a screen that shows it."},
	"planned_first": {"label": "Planned first", "args": 0, "optional": true,
		"blurb": "What holds the plan works out where its acts fell, first, as the spine plans."},
	"pull_at": {"label": "Focus pull", "args": 3, "optional": true,
		"blurb": "The focus pull at a moment, as the format has it (0 the intro's blur, 1 sharp)."},
	"receiver_share": {"label": "Receiver share", "args": 0, "optional": true,
		"blurb": "How strongly the receiver is heard (its share of the Environment's light and sound)."},
	"redress": {"label": "Redress", "args": 0, "optional": false,
		"blurb": "The environment dressed again at the next frame: a format whose look changed says it."},
	"ride_give": {"label": "Ride's give", "args": 1, "optional": true,
		"blurb": "What the eye's mount gives at a moment aboard what the set rides (a buzz, a nod at a jolt), radians about each axis."},
	"said_by": {"label": "Said by", "args": 1, "optional": true,
		"blurb": "When spoken word `i` is said (s), heard or guessed."},
	"sent_at": {"label": "Sent at", "args": 1, "optional": true,
		"blurb": "When message `k` is sent (s)."},
	"set_stood": {"label": "Set stood", "args": 1, "optional": true,
		"blurb": "The format told its set stood."},
	"show_on": {"label": "Show on", "args": 3, "optional": true,
		"blurb": "Whether a screen shows what its part draws at a moment, by its key."},
	"starts": {"label": "Act starts", "args": 0, "optional": true,
		"blurb": "Where each act starts, as the placing part placed them (s)."},
	"take_acts": {"label": "Take acts", "args": 1, "optional": false,
		"blurb": "The acts handed to the placing part, none placed."},
	"target_box": {"label": "Target box", "optional": true,
		"blurb": "What the pen's plan asks of its page ([PenPart]): target box."},
	"the_bound_book": {"label": "The bound book", "optional": true,
		"blurb": "The part that is bound book, reached through the format (never by its class)."},
	"the_desk": {"label": "The desk", "optional": true,
		"blurb": "The part that is desk, reached through the format (never by its class)."},
	"the_page": {"label": "The page", "optional": true,
		"blurb": "The part that is page, reached through the format (never by its class)."},
	"the_pages": {"label": "The pages", "optional": true,
		"blurb": "The part that is pages, reached through the format (never by its class)."},
	"word_t0": {"label": "Word starts", "args": 1, "optional": true,
		"blurb": "When spoken word `i` begins (s), INF not heard."},
	"word_t1": {"label": "Word ends", "args": 1, "optional": true,
		"blurb": "When spoken word `i` ends (s), INF not heard."},
	"work_report": {"label": "Work report", "args": 0, "optional": true,
		"blurb": "What a feedback report says of the work at the table."},
	"writing_action_point": {"label": "Writing action point", "optional": true,
		"blurb": "Where an action begins or ends on a writing page, asked of the part beside it (the pen's gestures'); the page's own where none answers."},
	"writing_lay_out": {"label": "Writing lay out", "optional": true,
		"blurb": "A writing page laid out again where its document changed, asked of the part that lays it out (a desk's) each frame before the page reads the moment."},
	"writing_pen_during": {"label": "Writing pen during", "optional": true,
		"blurb": "Where a writing page's nib is as it does an action, asked of the part beside it (the pen's gestures'); the page's own where none answers."},
	"writing_pen_in_hand": {"label": "Writing pen in hand", "optional": true,
		"blurb": "Which of a writing page's pens is in hand, asked of the part beside it (the pen's gestures'); the page's own where none answers."},
	"writing_pen_xf": {"label": "Writing pen xf", "optional": true,
		"blurb": "A writing page's pen placed, asked of the part beside it (the pen's gestures'); the page's own where none answers."},
	"writing_place_pen": {"label": "Writing place pen", "optional": true,
		"blurb": "A writing page's pens placed, the one in hand and those lying by the pad, asked of the part beside it (the pen's gestures'); the page's own where none answers."},
	"writing_released_by": {"label": "Writing released by", "optional": true,
		"blurb": "How long a writing page's pen stays in hand past its last action, asked of the part beside it (the pen's gestures'); the page's own where none answers."},
}
static var _said_questions := {}
static var _said_lock := Mutex.new()


## What the format, else the first part that answers [param what], says to [param args] - [param fallback] where none does: a duck
## question a part asks of the others through the format, never naming them (the opening part's `close_from`, ...).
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


## Who answers question [param what]: the format where it has the method itself, else the first of its parts that does; null
## for none ([method asked]).
func answerer(what: String) -> Object:
	if not QUESTIONS.has(what):
		_say_question(what, "no question called '%s' (Format.QUESTIONS)" % what)
	if has_method(what):
		return self
	for p in parts:
		if p.has_method(what):
			return p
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


## The show's time as the format keeps it now (the plan's `now`, else the feed's).
func now() -> float:
	var plan := act_plan()
	return float(plan["now"]) if plan.has("now") else (feed.show_time() if feed != null else 0.0)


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


## [method act_plan] typed ([ActPlan]), as the format or a part holds it (its `plan_held()`); an empty plan where none does.
func held_plan() -> ActPlan:
	if has_method("plan_held"):
		return call("plan_held")
	for p in parts:
		if p.has_method("plan_held"):
			return p.call("plan_held")
	return _no_plan


var _no_plan := ActPlan.new()


## The words as followed ([method words_followed]) as a frame reads them: the follower (null for none) and how many words the
## script says.
class WordsHeld:
	var follower: ReadingFollower = null
	var spoken_n := 0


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


## The eye turned [param yaw] and tipped [param pitch] radians, drawn to [param reach] times as far ([method can_look],
## [method Director.look_by]): about what it looks at, as far ahead as the part that flies it says (`look_reach`), held while the
## show is paused and eased back once it plays ([FreeLook]). ONE LOOK FOR EVERY FORMAT: the parts pose the show's own eye and
## never know of it.
func look_over(yaw: float, pitch: float, reach := 1.0) -> void:
	if not can_look():
		return
	if not _look.active():
		_look_reach = maxf(float(asked("look_reach", [], FreeLook.PIVOT)), 0.05)
	_look.look_by(yaw, pitch, reach)


## Whether the eye is looked over now ([method look_over]).
func looked_over() -> bool:
	return _look.active()


# The show's own eye given back before the parts advance, where none has posed it since the look was laid on it: a part that
# reads the eye (a follow, a thing aimed at the lens) reads the show's.
func _eye_own() -> void:
	if _looked and world_camera != null and is_instance_valid(world_camera) \
		and world_camera.transform.is_equal_approx(_look_shown):
		world_camera.transform = _look_own
	_looked = false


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
	_look.reset()
	for p in parts:
		p.release()


## A part's step on the app's thread that took [constant SLOW_MS] or longer since [param t0] (usec), said in the log by the part
## and the step: what a long frame of the stage was spent on, as the stage governor says only how long it was.
func _slow(what: String, who: Object, t0: int) -> void:
	var ms := (Time.get_ticks_usec() - t0) / 1000
	if ms >= SLOW_MS:
		print("ghost: slow frame - %s %s took %d ms"
			% [(who.get_script() as Script).resource_path.get_file().get_basename(), what,
			ms])
