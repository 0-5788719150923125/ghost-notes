extends Node2D
class_name Format

## Format - what the show is carried on: the presentation axis.
##
## The [Director] paints one scene full-bleed and cuts to the next; a format makes that choice
## addressable. [FullFormat] is that behavior and the default; [ComicFormat] renders the same scenes
## into the panels of an open comic book and flies a real perspective camera over it.
##
## A format is not a mode: a mode decides what drives the show (a song, a storyboard, a written
## script), a format decides what it is presented as. They are independent axes, so every mode gets
## every format.
##
## The contract is four small vetoes rather than a rendering interface, so the Director never learns
## what a comic is:
##
##   host_for(incoming)   - the node an arriving scene is added to. `full` returns the stage;
##                          `comic` returns the next panel's SubViewport, having frozen the one behind.
##   style_for(style)     - veto on the transition style the Director chose.
##   hold_outgoing()      - true when the leaving scene must not fade out (its panel stays drawn).
##   owns_bookend()       - true when the format applies the whole-show fade itself.
##
## A format is a Node2D mounted inside the stage SubViewport, so the stage governor stops the format
## and every panel viewport under it together.

## The registry: one row a format (a `label`, a `blurb`, and the fields of its own kind -
## next/structure.md). Adding a presentation is a row here, never new control flow in the Director.
## Keys are what `--format NAME`, `[director] format` in `user://ghost.cfg` and a note's
## `format: format:` take; the order is the Format picker's.
##
## Every row without a `mode` is a format of the Format card ([FormatCard]): its shared rows are
## shown by `uses` and its own by `card`.
##
##   label   its name in the Format picker
##   script  the format's script, by path (a format a feature brings lives with that feature)
##   uses    which optional settings it uses, as the Format card's group names ([constant FEATURES]); a setting a format
##           has no use for is hidden (declared here, not branched on in the panel). `scenes`: it cuts
##           the Director's scenes, so Scene hold and Flourishes mean something. `camera` (its shots steered by
##           the Camera card's Severity, [CameraCard]), `films`,
##           `illustrations` (the note's Pictures card stands), `handwriting` (the shared hand row),
##           `ink` (a voice's pen color, on the Voice card). `opening`: it draws an opening of its own
##           through the intro hold ([Openings], [ShowOpening]) and the Intro & outro card offers one.
##   frames  the frames it can be shown in (next/notes.md, "Two frames"): landscape 16:9 for every
##           one, standard 4:3 where a narrower view still holds it (a set seen through a camera keeps
##           its height and loses its sides), portrait 9:16 only where it was measured to work (a table's camera
##           holds its frame's short side, [method CardTable.lens]: portrait sees the table turned on end).
##   needs   optional: what it needs from the note beyond a sound to cut on. Formats that show a
##           reading (its words, timed by the voice) are not offered for a note with only a song. An
##           `episode` (a table show's, which Table makes): offered to a note with one, and such a note
##           is offered nothing else ([method offered]).
##   card    optional: the format's own rows, by path - a script answering `for_note(ctx)`,
##           `capture()` and `apply(block)`, built into the Format card under the shared rows. What it
##           keeps is part of the Format card's one block; what it hands the reading (its `walk`,
##           `publish`) is why a change to or from such a format opens the note again.
##   capabilities  optional: what the format asks of the platform ([Capabilities]); a format
##           impossible here is grayed in the picker, saying why.
##   intro_tip, outro_tip  optional: what the Intro & outro card's holds say under this format.
##   follow  optional: how its camera follows what it turns to, as its own ([CameraFollow] settings; the Camera card's are
##           laid over them, [method camera_follow]). A format without one flies no follow.
##   mode    optional: the component it belongs to, which shows its readings in it (the table, the desk and the studio are
##           Table's, drawn from an episode Table produced). Never remembered as the setting ([method pickable]);
##           its component pins it for the session (see [member Director.format_override]). Its script may answer, for the
##           agents who make an episode for it (asked by path, [TableProducer]): `voiced(text, doc)` (the voice's rests for its own
##           work, [EpisodeWalk]), `own_table()` (the table its episodes are blocked on, where it sets its own), `reader_marks()`
##           (a pattern of the marks a reader may write in its passages, kept there) and `reader_rules(told)` (what the reader is
##           told of them; [param told] its passage's planned work, where the format has it written, `own_work`).
##   own_set optional: an episode shown in it is set by the format itself - no surface or room painted, nothing for a set dresser
##           to build; its table is the script's `own_table()` ([method TableEpisode.own_set]).
##   own_work optional (with own_set): its reader writes the work among its words, as the format's marks - no puppeteer blocks it
##           and no table is set for it (the format sets out its own things), and each passage's reader is told its planned work to
##           write ([method TableEpisode.own_work]).
##   bare    optional: it takes no settings - the Format card shows nothing under the picker and picking
##           it resets the Director's dials to their defaults (see [AutoFormat]).
##   blurb   one line, for the picker's tooltip and docs/media.md - one string literal, not a `+`
##           continuation, so docs.py reads it whole
const REGISTRY := {
	"auto": {"label": "Auto", "script": "res://src/formats/auto.gd",
		"uses": [], "frames": ["landscape", "standard"], "bare": true,
		"blurb": "The original show with nothing to set: scenes chosen by the song's own fingerprint and cut on its beat, at the default pacing - the same song is the same show in every note."},
	"full": {"label": "Full frame", "script": "res://src/formats/full.gd",
		"uses": ["scenes"], "frames": ["landscape", "standard", "portrait"],
		"blurb": "One scene at a time, filling the frame. The original show."},
	"comic": {"label": "Comic book", "script": "res://src/formats/comic.gd",
		"uses": ["scenes", "camera", "films"], "frames": ["landscape", "standard"],
		"blurb": "The same scenes drawn into the panels of an open comic book - two facing pages, flown over by a real perspective camera. Each cut fills the next panel; a full spread turns the leaf on its spine."},
	"book": {"label": "Novel", "script": "res://src/formats/book.gd",
		"uses": ["camera", "illustrations"], "frames": ["landscape", "standard"], "needs": ["reading"],
		"follow": {"settle": 1.6},
		"blurb": "The chapter itself, typeset into the pages of an open novel on a desk, with each word lit as it is spoken and the leaf turning as the reading reaches the next spread. Pictures come from the chapter's image markers."},
	"popup": {"label": "Pop-up book", "script": "res://src/desk/popup.gd",
		"uses": ["camera", "illustrations"], "frames": ["landscape", "standard"], "needs": ["reading"],
		"card": "res://src/desk/popup_rows.gd", "follow": {"settle": 1.8},
		"blurb": "The chapter as a pop-up book open on the Letter's desk, one scene a spread: its cut-outs (`<!-- popup: ... -->`) stand up off the gutter, creased and turned as the note's design says, in front of its scenery (`<!-- image: ... -->`); they fold flat as the stiff page turns, the voice resting while it does, and the words are set below, each lit as it is spoken. It opens from its painted cover and shuts it again at the end."},
	"notebook": {"label": "Notebook", "script": "res://src/formats/notebook.gd",
		"uses": ["camera", "illustrations", "handwriting", "ink"], "frames": ["landscape", "standard"], "needs": ["reading"],
		"follow": {"settle": 1.6},
		"blurb": "The chapter handwritten into a ruled research notebook - margin times, underlined emphasis, photos paper-clipped over the writing at an angle, and sketches (`<!-- sketch: ... -->`) drawn onto the page in the same ink. For a chapter drafted as a journal or a lab report."},
	"tablet": {"label": "Tablet", "script": "res://src/formats/tablet.gd",
		"uses": ["camera", "illustrations"], "frames": ["landscape", "standard"], "needs": ["reading"],
		"follow": {"settle": 2.1},
		"blurb": "Somebody browsing on a tablet lying on a desk: the chapter is web pages (`<!-- url: -->`), read aloud as they are scrolled, with searches, new tabs, a turn to landscape and links followed between them - every tap and keystroke timed into the rests the voice leaves for it."},
	"letter": {"label": "Letter", "script": "res://src/desk/letter.gd",
		"uses": ["opening", "illustrations", "handwriting"], "frames": ["landscape", "standard"], "needs": ["reading"],
		"card": "res://src/letter/letter_rows.gd", "follow": {"settle": 2.1},
		"capabilities": ["subprocess", "agent:writer", "tex", "python:math"],
		"intro_tip": "Seconds the desk holds before the letter is begun, its title over it.",
		"outro_tip": "Seconds held after the pen's last stroke, the page on the desk, fading picture and sound out together.",
		"blurb": "Somebody writing a letter at a desk, reading it aloud as the pen puts it down in a cursive hand: a thought said and not written, a line crossed out, a sketch drawn as it is described, the pen tapped while the writer thinks or pointed at whoever watches, and a picture over the whole screen for a passage read over it."},
	"dispatch": {"label": "Dispatch desk", "script": "res://src/dispatch/dispatch.gd",
		"uses": ["opening", "illustrations"], "frames": ["landscape", "standard"], "needs": ["reading"],
		"card": "res://src/dispatch/dispatch_rows.gd", "follow": {"ease_in": 1.1, "settle": 1.7},
		"intro_tip": "Seconds the desk holds, its title over it; then the desk at rest, a few seconds more, before the first word.",
		"outro_tip": "Seconds held after the last word, the desk in the dark, fading picture and sound out together.",
		"blurb": "One desk late at night in a hollow under the ground, seen from the chair: an old terminal that types what is said, a dozen labeled flip phones that ring and are held to the ear (every voice but the room's heard through one), a radar, a shortwave receiver, a printer, small screens - the camera turning to whatever is active, roots growing across the desk."},
	"table": {"label": "Table", "script": "res://src/table/table.gd",
		"uses": ["opening"], "frames": ["landscape", "standard", "portrait"], "mode": "table", "needs": ["episode"],
		"blurb": "A show at a table the agents built, seen from the chair: its things, its light and its room, the cards drawn and read, the work done with the table's things - every move from the episode the agents produced."},
	"desk": {"label": "Desk", "script": "res://src/desk/episode_desk.gd",
		"uses": ["opening"], "frames": ["landscape", "standard"], "mode": "table", "needs": ["episode"], "own_set": true,
		"card": "res://src/desk/episode_desk_rows.gd", "follow": {"settle": 1.6},
		"intro_tip": "Seconds the desk holds before the first line is written, the episode's title over it.",
		"outro_tip": "Seconds held after the pen's last stroke, the page on the desk, fading picture and sound out together.",
		"blurb": "A lesson at a desk, seen close from the chair: a legal pad under a lamp or candles, and a pen writing what the episode's work writes - formulas, drawings, words in a hand - stroke by stroke as the words are said, pointing at what is talked about, turning a page over the binding when it is full. The desk is the Letter's."},
	"studio": {"label": "Studio", "script": "res://src/studio/studio.gd",
		"uses": ["opening"], "frames": ["landscape", "standard"], "mode": "table", "needs": ["episode"], "own_set": true,
		"own_work": true, "card": "res://src/studio/studio_rows.gd", "capabilities": ["subprocess", "python:music"],
		"intro_tip": "Seconds the studio holds, its title over it, before the first word.",
		"outro_tip": "Seconds held after the last word, fading picture and sound out together.",
		"blurb": "A table show's episode as raw ASMR footage from a creator's chair: a camera in the middle of the frame looks back at you, its flip screen showing what it sees - nobody, only the things the hands work - with a giant fluffy microphone between; every sound a thing makes (fur rubbed, a brush swept, blocks scraped and knocked, taps) made by the motion that makes it, heard from where it happens round the microphone."},
	"likeness": {"label": "Likeness", "script": "res://src/likeness/likeness.gd",
		"uses": [], "frames": ["landscape"], "needs": ["reading"], "mode": "likeness",
		"blurb": "An actor reading the note in their own room, from their own footage: their real takes, joined where two frames nearly match, the mouth drawn from their own mouths to the voice's sounds through one mesh over the frame, their gestures on the words a director placed them. The Likeness component's own format."},
}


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
	for k in REGISTRY:
		var needs: Array = Registry.field(REGISTRY, k, "needs", []) as Array
		if needs.has("episode") != episodic or (not episodic and not mode_of(k).is_empty()):
			continue
		var ok := true
		for n in needs:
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
	for k in REGISTRY:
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


## Whether [method uses] reported [param name] as an unknown [param what] ("format" or "feature").
static func told(what: String, name: String) -> bool:
	return _told.has("%s|%s" % [what, name])


static func _unknown(what: String, name: String) -> void:
	var k := "%s|%s" % [what, name]
	if _told.has(k):
		return
	_told[k] = true
	push_error("Format.uses: \"%s\" is no %s (%s)" % [name, what, ", ".join(PackedStringArray(FEATURES if what == "feature" else REGISTRY.keys()))])


## How [param key]'s camera follows what it turns to, as its own: its row's `follow` ({} for a format that flies none).
static func follow_of(key: String) -> Dictionary:
	var f: Variant = Registry.field(REGISTRY, key, "follow", {})
	return f if f is Dictionary else {}


## What a format shows as pictures, for the one Pictures card every presentation shares: [param body]'s
## pictures as [param key]'s format shows them ([Manuscript.images] rows, a captured page's with its
## `url`) - asked of its script's static `pictures_in(body)` where it has one (a letter's sketches are
## drawn by its pen, a tablet's pages are captured, a dispatch desk shows each on a screen), else every
## image mark; each picture once, at its first mark. [] for a format that shows none (no "illustrations" in its `uses`).
static func pictures_of(key: String, body: String) -> Array:
	if not uses(key, "illustrations"):
		return []
	var own := _pictures_script(key)
	return _once((own.call("pictures_in", body) as Array) if own != null else Manuscript.images(body))


## [param pictures], each picture once, where it is first shown: a picture shown twice is one picture to make.
static func _once(pictures: Array) -> Array:
	var seen := {}
	var out: Array = []
	for im in pictures:
		var k := String((im as Dictionary).get("key", ""))
		if seen.has(k):
			continue
		seen[k] = true
		out.append(im)
	return out


## Each format's script, where it says for itself what it shows as pictures (null where it does not), found once.
static var _pictures_scripts := {}

static func _pictures_script(key: String) -> GDScript:
	if _pictures_scripts.has(key):
		return _pictures_scripts[key]
	var own: GDScript = null
	var path := String(Registry.field(REGISTRY, key, "script", ""))
	var script: GDScript = load(path) as GDScript if not path.is_empty() else null
	if script != null:
		for m in script.get_script_method_list():
			if String((m as Dictionary)["name"]) == "pictures_in":
				own = script
	_pictures_scripts[key] = own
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
	for tag in rows:
		var on := uses(key, String(tag))
		for row in rows[tag] as Array:
			if is_instance_valid(row):
				(row as Control).visible = on




## Build the format for [param key], falling back to `full` for an unknown one.
static func make(key: String) -> Format:
	var path := String(Registry.field(REGISTRY, key, "script", REGISTRY["full"]["script"]))
	if not REGISTRY.has(key):
		push_warning("ghost: unknown format '%s' - falling back to full frame" % key)
	var v: Format = load(path).new()
	v.key = key if REGISTRY.has(key) else "full"
	return v


## The registry key this instance was built from.
var key := "full"

## What this format reads of the show ([ShowFeed]): the session's seed, the camera and handwriting a
## person chose, the holds at each end, the fade, and the hold left on the scene that is up. Handed by
## [method Director.attach]; the live show for a format nobody handed one (a gate). A format reads the
## show here, never by the Director's name (it is below the player: docs/structure.md).
var feed: ShowFeed = ShowFeed.playing()

## How this format's camera follows what it turns to ([CameraFollow]): the Camera card's settings ([member
## ShowFeed.camera_follow]) over its format's own ([method follow_of]; a format built by hand, under no key of its own, is
## known by its script).
func camera_follow() -> Dictionary:
	var own := follow_of(key)
	if own.is_empty():
		var path := String(get_script().resource_path) if get_script() != null else ""
		for k in REGISTRY:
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
	stage = st
	st.add_child(self)


## A session is starting and [method Director.session_seed] is valid: roll everything sampled here.
## Called by [method Director.attach], and again for every take a reading restarts.
func begin_session() -> void:
	pass


## The node an arriving scene should be added to. Called by the [Director] wherever it would add a
## scene to the host; `comic` uses the call itself as the signal to freeze the panel behind and open
## the next one.
func host_for(_incoming: GhostScene) -> Node:
	return stage


## Veto on the transition style (a [enum Director.Style] value). Return it unchanged to accept.
func style_for(style: int) -> int:
	return style


## True when the outgoing scene must be held at full opacity through a transition instead of fading
## out (a comic panel already on the paper cannot un-draw itself).
func hold_outgoing() -> bool:
	return false


## True when this format applies the whole-show bookend fade itself, so the [Director] stops folding
## it into the scene's alpha (on a comic page that would fade one panel and leave the paper lit).
func owns_bookend() -> bool:
	return false


## True when this format makes and owns the scenes itself rather than showing the one the [Director]
## makes per cut: a comic page has several scenes on it at once, so a cut means "move the reading to
## the next panel". A format that says true must answer [method take_over]; the Director then never
## creates, parents or frees a scene on its own.
func owns_cast() -> bool:
	return false


## The scene the show is now on, for a format that owns its cast. Non-null means the scene is already
## built and parented: adopt it as current and leave [param outgoing] alone (it is still on the page
## and must not be freed; null on the first call of a session). Null keeps the Director's own
## behavior, so a format can decline a particular change.
func take_over(_outgoing: GhostScene) -> GhostScene:
	return null


## The session's words and their clock, handed over when the karaoke overlay is made. Return true when
## this format shows the words itself, and main hides the overlay.
func bind_captions(_subs) -> bool:
	return false


## Per-frame, after the Director has advanced the schedule. [param features] is the
## live [AudioFeatures]; [param bookend] is the whole-show fade, 1 except at the ends.
func advance(_features, _delta: float, _bookend: float) -> void:
	pass


## The stage changed size (a window resize, or the export's fixed render size being
## applied). A format that sizes its own render targets off the stage re-sizes them here.
func on_stage_resized(_size: Vector2) -> void:
	pass


## Whether the reading's document ([param subs]'s) changed since this format last asked ([LiveDocument]): a format works its
## document out again only then, never by comparing the document itself each frame. A holder that does not count is always changed.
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
	pass
