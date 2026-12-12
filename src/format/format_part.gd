extends Node
class_name FormatPart

## FormatPart - one piece a format is made of (next/formats_as_data.md): a format is a definition naming its parts, each with its
## settings, and [method Format.make] builds the one [Format] class and mounts them under it - never a subclass per format. The
## format hands each part the show (mount, the session, the words, every frame, the end) and asks them the Director's questions; a
## part answers only what it is for and leaves the rest as the defaults here.
##
## A row marked `note` is one a note may set on its Format card ([PartRows]): a `number` with its `range`, a `toggle`, or a
## `choice` with its `options`.
## A part is told its settings as rows (its own `const FIELDS`: a `label`, a `blurb`, a `default` and its own fields, as layers
## and forces are told theirs; a part with none is told nothing): a definition naming a field no row has is an error, never a
## silent default ([method Format.assemble]). It reads them from [member settings], filled from the rows' defaults where the
## definition is silent. A part never names another part's class: what parts share goes through the format ([member format]).
##
## A part that is only its rows (what a note says of a thing, read by the parts that show it) is a file of them in data/parts/
## ([constant ROWS]), named by its row's `rows` in place of a `script`: a plain FormatPart with those settings.
##
## Test: tests/format/format_parts_check.gd.

## The format this part is mounted under.
## EVERY PART IS A ROW HERE, by the key a definition names it by (`{"part": KEY, "settings": {...}}`) - never a script's path in a
## definition, so a part moves or is renamed without touching one, and what a definition can be made of is listed in one place
## (docs/parts.md: each part's settings as its `FIELDS` rows say them). `script` is the part's, by path (or `rows` its file in
## data/parts/); `card` the rows it brings
## to the Format card ([FormatCard]) and `props` the section it hands the note's Props card ([PropSection]), each by path; `roles`
## the agent roles its work hands to ([NoteAgents], chosen on the Agents card: [method Format.roles_of]).
## docs.py holds both ways: every script extending FormatPart has a row, and every row's script is a FormatPart.
const PARTS := {
	"episode": {"label": "Episode", "script": "res://src/legacy/bespoke/episode_part.gd",
		"blurb": "What a table show's episode brings beside the note's: its own table's air and sound, round the format's world."},
	"screens": {"label": "Screens", "script": "res://src/world/screens_part.gd",
		"blurb": "What the little screens show: the last picture pinned to each, the world live, or dark after an off."},
	"states": {"label": "States", "script": "res://src/world/states_part.gd",
		"blurb": "Things switched between states by the acts - a lamp on and off, a switch thrown, the power taken down - each eased to its word's value, heard and looked at as it changes."},
	"opening": {"label": "Opening", "script": "res://src/world/opening_part.gd",
		"blurb": "How it opens and closes: the show's name over the world out of focus, the focus pulled in, up from black and down to it."},
	"censor": {"label": "Censor", "script": "res://src/world/censor_part.gd",
		"blurb": "Marked words hidden over the finished frame wherever the eye sees them on a screen, each a box cracked into shards the color of the frame under it."},
	"clock": {"label": "Flip clock", "script": "res://src/legacy/bespoke/clock_part.gd",
		"blurb": "A flip clock: set to a time where the format says, running a minute a minute, its cards turning over as a split-flap's do."},
	"films": {"label": "Films", "script": "res://src/world/films_part.gd",
		"blurb": "What the screens play: a video file decoded as it plays, or another note played live inside the show, until something else is put on the screen."},
	"printer": {"label": "Printer", "script": "res://src/legacy/bespoke/printer_part.gd",
		"blurb": "A dot-matrix printer: each print's lines a character at a time as the head goes across and back, on continuous paper fed a line at a time."},
	"phones": {"label": "Phones", "script": "res://src/legacy/bespoke/phones_part.gd",
		"blurb": "Flip phones: called and dialed to the ear, laid open on hold, ringing in their row, brought up to read a text and answer it."},
	"tablet": {"label": "Tablet", "script": "res://src/legacy/bespoke/tablet_part.gd",
		"blurb": "A tablet picked up and browsed as the tablet format browses: pages reached, scrolled to what is said off them and lit, replies typed and sent, laid down lit until it locks."},
	"terminal": {"label": "Terminal", "script": "res://src/legacy/bespoke/terminal_part.gd",
		"blurb": "A terminal's glass: one program on a fixed screen, woken, typed into and put to sleep by the acts, its keys heard."},
	"receiver": {"label": "Receiver", "script": "res://src/legacy/bespoke/receiver_part.gd",
		"blurb": "A shortwave receiver: open in its storms and under the voices heard through it, its oscilloscope tracing its own output and an SDR screen its band."},
	"pictures": {"label": "Pictures over the frame", "script": "res://src/world/pictures_part.gd",
		"blurb": "The pictures a script's passages are read over, each over the whole frame: faded in where it is written, dissolving into the next or out after its passage, moving its own way."},
	"words": {"label": "On the words", "script": "res://src/world/words_part.gd",
		"blurb": "Places each act on the voice's words: one that goes on under them from the word after its mark to the word it ends at, one said alone in the rest the voice leaves for it."},
	"lift": {"label": "Lifted to the mouth", "script": "res://src/world/lift_part.gd",
		"blurb": "A thing lifted to the mouth and drunk from: carried on an arc over what stands under its way, held for the sip and set back down, a hand swaying it."},
	"live": {"label": "Live view", "script": "res://src/world/live_view_part.gd",
		"blurb": "The world seen live by a second camera, for a screen that shows it: drawn only on a frame a part asks for it."},
	"work": {"label": "What a hand carries", "script": "res://src/world/work_part.gd",
		"blurb": "The set's things a hand carries and each part's, moved by the one act engine along the ways and to the places the parts lay."},
	"spine": {"label": "Spine", "script": "res://src/world/spine_part.gd",
		"blurb": "What every scripted show repeats: the heard words followed, the acts placed and what follows from them asked again as more is heard, the fades, the black, the opening and the close."},
	"dispatch": {"label": "Dispatch desk", "script": "res://src/legacy/bespoke/dispatch.gd",
		"blurb": "One desk late at night in a hollow under the ground, seen from the chair: the note's read, the desk built and dressed, its sound plan, and the frame posed by its parts."},
	"desk": {"label": "Desk", "script": "res://src/legacy/bespoke/desk_part.gd",
		"blurb": "A desk under its lamp, the page on it: the lesson laid out on the page, the desk's light, and its camera on the line being written."},
	"page": {"label": "Writing page", "script": "res://src/legacy/bespoke/page_part.gd",
		"blurb": "A legal pad's page a pen writes on by itself: the ink laid as the pen's plan says, the pen picked up and set down, the pages turned over its head."},
	"letter": {"label": "Letter", "script": "res://src/legacy/bespoke/letter_part.gd",
		"blurb": "The desk's pad as a letter written by hand: its own marks laid out on the page, and the camera's arc over each page, caught on a drawing and still on one."},
	"pen_gestures": {"label": "Pen's gestures", "script": "res://src/legacy/bespoke/pen_gestures_part.gd",
		"blurb": "What a writing hand does with its pen besides writing: taps it on the pad or the desk, points it at the lens, changes it for a pen in another ink."},
	"episode_desk": {"label": "Episode at the desk", "script": "res://src/legacy/bespoke/episode_desk_part.gd",
		"blurb": "The desk's pad written as an episode's work is: formulas, drawings and words in a hand, each on its way to its words."},
	"table": {"label": "Table", "script": "res://src/legacy/bespoke/table_part.gd",
		"blurb": "A show at a table, seen from its head: the episode's plan, the table built from what the episode says and its things, the pictures as they land, the eye, the air and when each act falls."},
	"cards": {"label": "Cards", "script": "res://src/legacy/bespoke/cards_part.gd",
		"blurb": "The cards dealt on the table: the deck shuffled, the cards drawn, shown and laid, their faces and foil, the box they are kept in and the booklet's page - none where the episode draws none."},
	"light": {"label": "Set's light", "script": "res://src/world/light_part.gd",
		"blurb": "A lamp hung over the set and its fill, and the set's own light: its flames with their glow, heat and shadows, the rig its light builds, the room's ambient."},
	"room": {"label": "Room", "script": "res://src/world/room_part.gd",
		"blurb": "The room past the set: a picture painted for it, stood where the eye sees it and out of focus by its own blur, dark where the set stands in the dark."},
	"tripod": {"label": "Tripod", "script": "res://src/world/tripod_part.gd",
		"blurb": "The world's eye from a seat: still on its tripod at the base the show plans, swayed as the Camera card says, given what the set rides, cut where a part shoots the show, let go of for a free look."},
	"ride": {"label": "Ride", "script": "res://src/world/ride_part.gd",
		"blurb": "What the set is aboard and the wind over it: each thing's moving parts swung, leaned and turned as they move it, and what the eye's mount gives."},
	"air": {"label": "Air", "script": "res://src/world/air_part.gd",
		"blurb": "The air over a set: the set dresser's bursts and what the wind carries, built for the eye, and its fog, motes and sound handed to what is round the world."},
	"desk_look": {"label": "The desk's look", "rows": "desk_look",
		"blurb": "What a note says of the desk it is shown at: which desk by number, its index cards' words, what is on it and what plays it."},
	"web": {"label": "Web pages", "script": "res://src/format/web_script.gd",
		"blurb": "A script of web pages and the hand's marks between them (a url, a search, a new tab, back, a turn): the grammar its pages are read on."},
	"browsing": {"label": "Browsing", "script": "res://src/legacy/bespoke/browsing_part.gd",
		"blurb": "A reading as somebody browsing on a device lying on a desk: its screen a prop's face, a browser, its pages and searches, the words lit as they are read."},
	"likeness": {"label": "Likeness", "script": "res://src/likeness/likeness.gd",
		"blurb": "The reading said by a likeness of a person: a still brought to life, mouth and head moving with the voice."},
	"book_pages": {"label": "Pages", "script": "res://src/legacy/bespoke/book_pages.gd",
		"blurb": "A reading's pages typeset from its document by the layout its row names, and the voice followed across them."},
	"bound_book": {"label": "Bound book", "script": "res://src/legacy/bespoke/bound_book.gd",
		"props": "res://src/legacy/bespoke/book_props.gd",
		"roles": ["designer"],
		"blurb": "The book bound: its desk, case and cover, its page blocks and leaves, the leaf turned as the reading reaches the next spread."},
	"book_page": {"label": "Page drawn", "script": "res://src/legacy/bespoke/book_page.gd",
		"blurb": "A book's page drawn: its paper and ink, the words set and lit as they are said, its pictures and sketches."},
	"book_framing": {"label": "Book's framing", "script": "res://src/legacy/bespoke/book_framing.gd",
		"blurb": "What of a book its page camera frames: wide on the spread, closing in on the lines being read and back out before the leaf turns; a book of frames shot by shot."},
	"page_camera": {"label": "Page camera", "script": "res://src/legacy/bespoke/page_camera.gd",
		"blurb": "The camera on a page someone reads or writes - a book's spread, a pad, a tablet's screen: what the page frames, seen from each page's own angle, wandering, followed by the one follow."},
	"book_hand": {"label": "Written by hand", "script": "res://src/legacy/bespoke/book_hand_part.gd",
		"card": "res://src/reading/format_walk.gd",
		"blurb": "A book written in a hand: the session's hand, each voice's ink, emphasis underlined, the writing drifting off its rules letter by letter."},
	"clipped_photos": {"label": "Clipped photos", "script": "res://src/legacy/bespoke/clipped_photos_part.gd",
		"blurb": "Photos paper-clipped over a book's writing, lifted off while the words under them are read, the clips showing past the page blocks."},
	"framed_scenes": {"label": "Framed scenes", "script": "res://src/world/framed_scenes_part.gd",
		"blurb": "The show's scenes cast into the frames of a book's pages, laid out by a recipe: a cut the next frame read, a spread read the leaf turned, a clip of the library in a frame."},
	"passages": {"label": "Passages", "script": "res://src/world/passages_part.gd",
		"blurb": "A work read from by reference, kept a verse a line and fetched once: the pages round the passage open typeset in two columns, the words read lit as they are said, a leaf turned by hand, what is marked on its pages, and a block as thick as the whole work's pages."},
	"book_desk": {"label": "The book's desk", "script": "res://src/legacy/bespoke/book_desk_part.gd",
		"blurb": "A bound book lying open on the Letter's desk, at its real size: the desk's top, the things on it, its lamp and candles."},
	"popup": {"label": "Pop-up book", "script": "res://src/legacy/bespoke/popup_part.gd",
		"blurb": "The book as a pop-up book on the Letter's desk: boards turned flat, a scene of folded card standing on each spread."},
	"gaps": {"label": "Gaps", "script": "res://src/world/gaps_part.gd",
		"blurb": "Acts placed a group at a time in the gaps the voice leaves, squeezed where a gap is short: the table's placing."},
	"beats": {"label": "Beats", "script": "res://src/world/beats_part.gd",
		"blurb": "A work's acts placed in beats under the words: each from when its passage's action is done to the passage's last word, in order, never before the word it is cued at is heard."},
	"pen": {"label": "Pen", "script": "res://src/legacy/bespoke/pen_part.gd",
		"blurb": "What a desk's pen keeps to as it writes: how long the desk is seen first, and whether a drawing ends with its words."},
	"rests": {"label": "Rests", "script": "res://src/world/rests_part.gd",
		"blurb": "Acts placed in the rests the voice leaves: each before the word it is written before, squeezed where the silence is short, kept once begun."},
	"radar": {"label": "Radar", "script": "res://src/legacy/bespoke/radar_part.gd",
		"blurb": "A radar's scope: a target found at the places the acts ping and tracked between them, aircraft crossing, clutter with the gain up."},
	"screen": {"label": "Flip screen", "script": "res://src/world/screen_part.gd",
		"blurb": "A recording camera's flip screen: what a thing's lens sees, mirrored, with REC, the timecode and the meters."},
	"attention": {"label": "Attention", "script": "res://src/world/attention_part.gd",
		"blurb": "The world's eye turned to what the show attends to: looks the format hands it, settled so each is seen, the eye resting on the whole view between."},
	"head": {"label": "Head", "script": "res://src/world/head_part.gd",
		"blurb": "The world's eye as a person's head, performed over the words from the show's phrases and the ones its script calls."},
	"hands": {"label": "Hands", "script": "res://src/legacy/bespoke/hands_part.gd", "roles": ["composer"],
		"blurb": "What hands nobody sees work in the world: its things by the kind of surface each is, and which things each verb takes."},
	"world": {"label": "World", "script": "res://src/world/world_part.gd",
		"blurb": "The 3D world it is seen in: the node it is built under, its background and ambient light, its exposure and the eye that sees it."},
	"environment": {"label": "Environment", "script": "res://src/world/environment_part.gd",
		"blurb": "What is round the world: the Environment card's light, shafts, fog, what drifts and what is heard, dressed by one rig."},
	"animation": {"label": "Animation", "script": "res://src/world/animation_part.gd",
		"card": "res://src/legacy/bespoke/animation_rows.gd",
		"roles": ["painter", "rigger"],
		"blurb": "A voiced cartoon: the Reference card's characters as puppets on its place, posed from keys made from what the voices say, covered by a camera that cuts as television does."},
	"set": {"label": "Set", "script": "res://src/world/set_part.gd", "card": "res://src/legacy/bespoke/world_rows.gd",
		"roles": ["designer"],
		"blurb": "The things standing in the world, by role: each placed at a point or another's anchor, the note's makes and places kept."},
}

## What a file of data/parts/ holds ([Data]): each setting by its key, a typed row ([Types]) as a part's `FIELDS` are.
const ROWS := {"type": "map", "of": {"type": "record", "fields": {
	"type": {"type": "key", "required": true, "blurb": "Its type, data/types.json."},
	"label": {"type": "text", "required": true, "blurb": "Its name on a card."},
	"blurb": {"type": "text", "required": true, "blurb": "What it does."},
	"default": {"blurb": "Its value where nobody sets it."},
	"of": {"type": "map", "blurb": "What a `list` or a `map` holds, a row of its own."},
	"options": {"blurb": "What a `choice` is between, each key its label, or the name of a registry of them."},
	"range": {"type": "vec2", "blurb": "The least and most a number may be."},
	"note": {"type": "toggle", "blurb": "Whether a note may set it."},
	"set_on": {"type": "text", "blurb": "The card it is set on, where that is not the Format card."},
	"was": {"type": "key", "blurb": "What an older note kept it as in its Format block."},
	"empty": {"type": "text", "blurb": "What an empty field says."}}}}

## Parts a test adds for itself, by key ([method use_for_test]): its fixtures, never the app's.
static var _for_test := {}


## The script of the part keyed [param key] ("" where no part is).
static func script_of(key: String) -> String:
	if _for_test.has(key):
		return String(_for_test[key])
	return String(Registry.field(PARTS, key, "script", "")) if PARTS.has(key) else ""


## The rows of the part keyed [param key], its settings by key: its file's in data/parts/, or its script's `FIELDS`; {} for none.
static func fields_of(key: String) -> Dictionary:
	var file := String(Registry.field(PARTS, key, "rows", "")) if PARTS.has(key) and not _for_test.has(key) else ""
	if not file.is_empty():
		return Data.read("parts", file, ROWS)
	var path := script_of(key)
	var script: Script = load(path) if not path.is_empty() and ResourceLoader.exists(path) else null
	return script.get_script_constant_map().get("FIELDS", {}) if script != null else {}


## Whether a part is keyed [param key]: its row's file, or a script that is one.
static func is_part(key: String) -> bool:
	if PARTS.has(key) and not _for_test.has(key) and (PARTS[key] as Dictionary).has("rows"):
		return true
	var path := script_of(key)
	return not path.is_empty() and ResourceLoader.exists(path)


## The part keyed [param key] made, with no settings yet (null where no part is, or its script is none).
static func of_key(key: String) -> FormatPart:
	if not is_part(key):
		return null
	var path := script_of(key)
	if path.is_empty():
		var plain := FormatPart.new()
		plain.fields = fields_of(key)
		return plain
	var script := load(path) as GDScript
	var got: Variant = script.new() if script != null and script.can_instantiate() else null
	if got is FormatPart:
		(got as FormatPart).fields = fields_of(key)
		return got
	if got is Node:
		(got as Node).free()
	return null


## The default part [param key]'s row says for its setting [param field] (null where it has no such row): what a part reading
## another part's settings through [method Format.part_settings] falls back on, never naming that part.
static func default_of(key: String, field: String) -> Variant:
	var rows := fields_of(key)
	return Registry.field(rows, field, "default") if rows.has(field) else null


## A test's own part, keyed [param key], the script at [param path] (a fixture): known as a row is until the test ends.
static func use_for_test(key: String, path: String) -> void:
	_for_test[key] = path


var format: Format = null


## Before any part of the format advances this frame (the document taken, the words handed): what the others' frame is worked out
## from.
func before_advance(_features: Variant, _delta: float, _bookend: float) -> void:
	pass


## Once every part of the format has advanced this frame: what is worked out from where the others put things (the eye, the set).
func after_advance(_delta: float) -> void:
	pass


## The words heard so far ([method Format._hand_words]: as they grow; [param again] where the show was sought back).
func take_words(_words: Array, _again: bool) -> void:
	pass
## This part's rows ([method fields_of]), set as it is made.
var fields := {}
## This part's settings: the definition's, over its rows' defaults, and a note's own over those ([method Format.take_note]).
var settings := {}
## ...the definition's alone ([method Format.assemble]): what a note's settings are laid over.
var defined := {}


## Every part of the format is made ([method Format.assemble]), and again whenever one is swapped ([method Format.use_part]): a
## part takes here, once, what it reads of the others - a shared state ([PageState], [TypesetPages], ...) or an answer it holds.
func took_parts() -> void:
	pass


## The reading's document changed ([method Format._take_document]): [param doc] as it is now, [param changed] the keys of it that
## changed (`pictures` where a picture was painted). A part reads its own keys here, once, and works out again only what they
## feed - never the document each frame.
func took_document(_doc: Dictionary, _changed: PackedStringArray) -> void:
	pass


## The note set one of this part's settings ([method Format.take_note]): what it works out from them, worked out again.
func settings_changed() -> void:
	pass


## The part's setting [param key] ([member settings], its row's default where the definition said nothing).
func setting(key: String) -> Variant:
	if settings.has(key):
		return settings[key]
	if fields.is_empty():
		fields = (get_script() as Script).get_script_constant_map().get("FIELDS", {})
	return Registry.field(fields, key, "default") if fields.has(key) else null


## [param told] with this part's settings over it, each under its own key, but those left as their rows make them.
func over(told: Dictionary) -> Dictionary:
	var out := told.duplicate(true)
	for k: Variant in fields:
		var v: Variant = setting(String(k))
		if v != null and v != Registry.field(fields, String(k), "default"):
			out[k] = v
	return out


## Setting [param key] as a box, written `[x, y, z, width, height, depth]`.
func box(key: String) -> AABB:
	return as_box(setting(key))


## Setting [param key] as boxes, each written as [method box] has it.
func boxes(key: String) -> Array:
	var out: Array = []
	for b: Variant in (setting(key) as Array if setting(key) is Array else []):
		out.append(as_box(b))
	return out


## Setting [param key] as a pair, written `[a, b]`.
func vec2(key: String) -> Vector2:
	var v: Variant = setting(key)
	return Vector2(float(v[0]), float(v[1])) if v is Array and (v as Array).size() >= 2 else Vector2.ZERO


## Setting [param key] as a point, written `[x, y, z]`.
func vec3(key: String) -> Vector3:
	var v: Variant = setting(key)
	return Vector3(float(v[0]), float(v[1]), float(v[2])) if v is Array and (v as Array).size() >= 3 else Vector3.ZERO


## [param v], written `[x, y, z, width, height, depth]`, as a box (an empty one for anything else).
static func as_box(v: Variant) -> AABB:
	if v is Array and (v as Array).size() >= 6:
		return AABB(Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])))
	return AABB()


## Mounted on the stage, the format already under it: seed-independent work only (see [method Format.mount]).
func mount(_st: SubViewport) -> void:
	pass


## A session is starting: roll everything sampled ([method Format.begin_session]).
func begin_session() -> void:
	pass


## The session's words and their clock: true when this part shows the words itself ([method Format.bind_captions]).
func bind_captions(_subs: Variant) -> bool:
	return false


## The clock of the words heard: [param subs]'s `now()` (what [method bind_captions] was handed: the Subtitles node or a
## stand-in with its `now` and `words`), or [param otherwise] when there is none.
static func heard_now(subs: Object, otherwise: float) -> float:
	return float(subs.call(&"now")) if subs != null and is_instance_valid(subs) and subs.has_method(&"now") else otherwise


## The words [param subs] holds, each a Dictionary (`t0`, `t1`, `sentence`), or none.
static func heard_words(subs: Object) -> Array:
	var w: Variant = subs.get(&"words") if subs != null and is_instance_valid(subs) else null
	return w if w is Array else []


## ...and the phones heard ([member Subtitles.phones]), empty where there are none.
static func heard_phones(subs: Object) -> Array:
	var p: Variant = subs.get(&"phones") if subs != null and is_instance_valid(subs) else null
	return p if p is Array else []


## The words heard as a frame reads them: when each began and ended on the words' clock ([method heard_words]' `t0` and `t1`),
## read on as they grow, and from the first again where they are another reading's ([method read_on]).
class Heard:
	extends RefCounted
	var t0 := PackedFloat64Array()
	var t1 := PackedFloat64Array()
	var _of: Array = []

	## [param subs]' words read on: only those added since, every one where they are another array or fewer.
	func read_on(subs: Object) -> Heard:
		var words := FormatPart.heard_words(subs)
		if not is_same(_of, words) or words.size() < t0.size():
			_of = words
			t0.clear()
			t1.clear()
		for i in range(t0.size(), words.size()):
			var w: Dictionary = words[i]
			t0.append(float(w.get("t0", 0.0)))
			t1.append(float(w.get("t1", 0.0)))
		return self


## Every frame, after the Director has advanced ([method Format.advance]).
func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	pass


## The stage changed size ([method Format.on_stage_resized]).
func on_stage_resized(_size: Vector2) -> void:
	pass


## The session is over: let go of what it held ([method Format.release]).
func release() -> void:
	pass


## The node an arriving scene is added to, null to leave it to the next part (or the stage) ([method Format.host_for]).
func host_for(_incoming: GhostScene) -> Node:
	return null


## Veto on the transition style ([method Format.style_for]): unchanged to accept.
func style_for(style: int) -> int:
	return style


## True when the outgoing scene must be held ([method Format.hold_outgoing]).
func hold_outgoing() -> bool:
	return false


## True when this part applies the whole-show fade itself ([method Format.owns_bookend]).
func owns_bookend() -> bool:
	return false


## How lit this part has the picture (0 black, 1 whole): what the whole-show fade it applies came to this frame, kept by whatever
## applies it ([method light_world], or a part that dims its own drawing) for what is laid over the finished frame ([method
## Format.picture_light]).
var picture_light := 1.0


## The world [param env] lights brought to [param amount] of its brightness (0 black, 1 whole): the one way a part fades a world.
func light_world(env: Environment, amount: float) -> void:
	picture_light = clampf(amount, 0.0, 1.0)
	env.adjustment_brightness = picture_light


## True when this part makes and owns the scenes ([method Format.owns_cast]); it then answers [method take_over].
func owns_cast() -> bool:
	return false


## The scene the show is now on, for a part that owns its cast ([method Format.take_over]).
func take_over(_outgoing: GhostScene) -> GhostScene:
	return null


## Setting [param name] as a color (written `#rrggbb`), white where it is none.
func color(name: String) -> Color:
	return as_color(setting(name))


## [param v] (`[x, y, z]`) as a vector, zero where it is not one.
static func as_vec3(v: Variant) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2])) if v is Array and (v as Array).size() >= 3 else Vector3.ZERO


## [param v] (a color written `#rrggbb`, or `#rrggbbaa`) as a color, white where it is not one.
static func as_color(v: Variant) -> Color:
	return Color.html(v) if v is String and Color.html_is_valid(v) else Color.WHITE
