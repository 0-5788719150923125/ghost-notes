extends Node
class_name FormatPart

## FormatPart - one part a format is made of (next/formats_as_data.md): a format is a definition naming its parts, each with its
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

## The format this part is mounted under. EVERY PART IS A ROW HERE, by the key a definition names it by (`{"part": KEY,
## "settings": {...}}`) - never a script's path in a definition, so a part moves or is renamed without touching one, and what a
## definition can be made of is listed in one place (docs/parts.md: each part's settings as its `FIELDS` rows say them). `script`
## is the part's, by path (or `rows` its file in data/parts/); `card` the rows it brings to the Format card ([FormatCard]; the
## first part with one brings the format's, unless another's holds that part's within its own, its `card_holds`) and `props` the
## section it hands the note's Props card ([PropSection]), each by path; `roles` the agent roles its work hands to ([NoteAgents],
## chosen on the Agents card: [method Format.roles_of]). docs.py holds both ways: every script extending FormatPart has a row, and
## every row's script is a FormatPart.
const PARTS := {
	"bare": {"label": "Nothing of its own", "script": "res://src/world/bare_part.gd",
		"blurb": "A black frame with no scenes cut, for what is laid over it: the note's videos and its words."},
	"brought": {"label": "What the show brings", "script": "res://src/world/brought_part.gd",
		"blurb": "What the show played in a format brings beside the note's: its own air and sound, round the format's world."},
	"states": {"label": "States", "script": "res://src/world/states_part.gd",
		"blurb": "Things switched between states by the acts - a lamp on and off, a switch thrown, the power taken down - each eased to its word's value, heard and looked at as it changes."},
	"opening": {"label": "Opening", "script": "res://src/world/opening_part.gd",
		"blurb": "How it opens and closes: the show's name over the world out of focus, the focus pulled in, up from black and down to it."},
	"censor": {"label": "Censor", "script": "res://src/world/censor_part.gd",
		"blurb": "Marked words hidden over the finished frame wherever the eye sees them on a screen, each a box cracked into shards the color of the frame under it."},
	"face_plays": {"label": "What its things show", "script": "res://src/world/face_plays_part.gd",
		"blurb": "The things of a world that show something over show time - a clock running, a printer printing - each a row: what it plays in the set, its play, the face that draws it and the acts that concern it."},
	"films": {"label": "Films", "script": "res://src/world/films_part.gd",
		"blurb": "What the screens play: a video file decoded as it plays, or another note played live inside the show, until something else is put on the screen."},
	"pictures": {"label": "Pictures over the frame", "script": "res://src/world/pictures_part.gd",
		"blurb": "The pictures a script's passages are read over, each over the whole frame: faded in where it is written, dissolving into the next or out after its passage, moving its own way."},
	"words": {"label": "On the words", "script": "res://src/world/words_part.gd",
		"blurb": "Places each act on the voice's words: one that goes on under them from the word after its mark to the word it ends at, one said alone in the rest the voice leaves for it."},
	"live": {"label": "Live view", "script": "res://src/world/live_view_part.gd",
		"blurb": "The world seen live by a second camera, for a screen that shows it: drawn only on a frame a part asks for it."},
	"work": {"label": "What a hand carries", "script": "res://src/world/work_part.gd",
		"blurb": "The set's things a hand carries and each part's, moved by the one act engine along the ways and to the places the parts lay."},
	"spine": {"label": "Spine", "script": "res://src/world/spine_part.gd",
		"blurb": "What every scripted show repeats: the heard words followed, the acts placed and what follows from them asked again as more is heard, the fades, the black, the opening and the close."},
	"script": {"label": "Script", "script": "res://src/world/script_part.gd",
		"card": "res://src/world/laid_top_rows.gd", "card_holds": "top",
		"blurb": "The note walked as a script: read where it changed, its acts held as they are placed, what its document gives handed to the parts that take it."},
	"synth": {"label": "Synth", "script": "res://src/world/synth_part.gd",
		"blurb": "What the show is heard doing, from sounds kept as rows: every part's sounds and the script's own, planned as the acts are placed and made as it plays."},
	"own_lights": {"label": "Its own lights", "script": "res://src/world/own_lights_part.gd",
		"blurb": "The lights a format's world has of its own, tuned by the light the Environment chooses: a fill, a shaft through a crack, candles out of the shot."},
	"dispatch": {"label": "Dispatch desk", "rows": "dispatch_desk",
		"blurb": "What a note sets of its Dispatch desk: which desk by number, which props play its things and how each of its own parts is drawn."},
	"page_framing": {"label": "Page's framing", "script": "res://src/world/writing_framing_part.gd",
		"blurb": "What the camera frames of a page a pen writes on: the whole of it, the line being written, a drawing it is held on, a still."},
	"page": {"label": "Writing page", "script": "res://src/world/page_part.gd",
		"blurb": "A legal pad's page a pen writes on by itself: the ink laid as the pen's plan says, the pen picked up and set down, the pages turned over its head."},
	"written": {"label": "Written as it is read", "script": "res://src/world/written_part.gd",
		"card": "res://src/world/written_rows.gd", "card_holds": "top", "roles": ["writer"],
		"blurb": "A script written by hand on the page as the voice reads it: its lines, drawings, strikes and points laid out, the pen ahead of the voice and the voice waiting where it cannot be."},
	"pen_gestures": {"label": "Pen's gestures", "script": "res://src/world/pen_gestures_part.gd",
		"blurb": "What a writing hand does with its pen besides writing: taps it on the pad or the desk, points it at the lens, changes it for a pen in another ink."},
	"written_acts": {"label": "Work written on a page", "script": "res://src/world/written_acts_part.gd",
		"card": "res://src/world/episode_top_rows.gd", "card_holds": "top",
		"blurb": "A show's work written on one page by a pen: formulas, drawings and words in a hand, each on its way to its words."},
	"episode": {"label": "Episode", "script": "res://src/world/episode_part.gd",
		"blurb": "A show that is an episode: which one the document hands it, and what is said of it as it plays."},
	"episode_set": {"label": "Set of an episode's files", "script": "res://src/world/episode_set_part.gd",
		"blurb": "A show whose set is an episode's files, stood as they land: its plan, the top and the things on it, the pictures, the eye, the light, the air and the work, each handed to the part it is of."},
	"dealt": {"label": "Things dealt", "script": "res://src/world/dealt_part.gd",
		"blurb": "Flat things drawn, shown, laid, turned and mixed, as a row of data/dealt/ says: the pile they come off or the hollow thing they are kept in, what is printed on them and a page beside one held up."},
	"light": {"label": "Set's light", "script": "res://src/world/light_part.gd",
		"blurb": "A lamp hung over the set and its fill, and the set's own light: its flames with their glow, heat and shadows, the rig its light builds, the room's ambient."},
	"room": {"label": "Room", "script": "res://src/world/room_part.gd",
		"blurb": "The room past the set: a picture painted for it, stood where the eye sees it and out of focus by its own blur, dark where the set stands in the dark."},
	"distributed": {"label": "Distributed", "script": "res://src/world/distributed_part.gd",
		"blurb": "An episode's distributions drawn: many copies of the set's members, placed by layouts and made their own by laws - a whole city, a wood, a swarm."},
	"circling": {"label": "Circling", "script": "res://src/world/circling_part.gd",
		"blurb": "The world's eye circling what stands, lazily and from high above, as a tilt-shift photograph of a model."},
	"small_agents": {"label": "Small agents", "script": "res://src/world/small_agents_part.gd",
		"blurb": "The note's small agents flying over what stands now and then, as its Agents card lists them: each its own low-poly body, flying the routines it flies most - coming in to hover a while and leaving, alone or together, in formation, swirling and playing round one another."},
	"sky": {"label": "Sky", "script": "res://src/world/sky_part.gd",
		"blurb": "The sky over what stands, as its episode's distributions name it and the Environment's Sky tunes it: drawn behind the world from every side, the world lit by its sun and hazed in its horizon's color."},
	"through": {"label": "The world through the ribbon", "script": "res://src/world/through_part.gd",
		"blurb": "Another world, seen through the back of the ribbon this one is laid on: stood in a stage of its own and seen by the show's own eye ([ThroughPart])."},
	"cumulus": {"label": "Billowing clouds", "script": "res://src/world/cumulus_part.gd",
		"blurb": "Billowing clouds heaped over what stands, as the Environment's Billowing clouds say: drifting on one wind, moonlit above and lit by the city below, shadowing it, the middle kept clearer."},
	"cloudscape": {"label": "Cloudscape", "script": "res://src/world/cloudscape_part.gd",
		"blurb": "Whole skies of cloud over the world, one to each Cloudscape of the Environment: heaps, towers kilometers tall, decks and high ice, each at its own scale out to the horizon, lit by the sky's own sun."},
	"sun_air": {"label": "Sun rays and rainbows", "script": "res://src/world/sun_air_part.gd",
		"blurb": "What the sun does in the air, as the Environment's Sun rays and Rainbow say: shafts through gaps in the clouds, open from the sky's own sun, and bows standing opposite it."},
	"falling": {"label": "Rain and snow", "script": "res://src/world/falling_part.gd",
		"blurb": "Rain and snow round the world's eye at every distance at once, as the Environment's Rain and snow, the episode's air or the stretch of weather it is in says: drops close by, the air full of them over the streets, curtains far off."},
	"fireworks": {"label": "Fireworks", "script": "res://src/world/fireworks_part.gd",
		"blurb": "Fireworks over what stands, as the Environment's Fireworks say: a shell or two sent up from its streets every so often and now and then a volley of many, each bursting above it and lighting it a moment."},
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
	"browsing": {"label": "Browsing", "script": "res://src/world/browsing_part.gd",
		"blurb": "A reading as somebody browsing on a device lying on a desk: its screen a prop's face, a browser, its pages and searches, the words lit as they are read."},
	"likeness": {"label": "Likeness", "script": "res://src/likeness/likeness.gd",
		"blurb": "The reading said by a likeness of a person: a still brought to life, mouth and head moving with the voice."},
	"book_pages": {"label": "Pages", "script": "res://src/world/book_pages_part.gd",
		"blurb": "A reading's pages typeset from its document by the layout its row names, and the voice followed across them."},
	"bound_book": {"label": "Bound book", "script": "res://src/world/bound_book_part.gd",
		"props": "res://src/world/bound_book_props.gd",
		"roles": ["designer"],
		"blurb": "The book bound: its desk, case and cover, its page blocks and leaves, the leaf turned as the reading reaches the next spread."},
	"book_page": {"label": "Page drawn", "script": "res://src/world/book_page_part.gd",
		"blurb": "A book's page drawn: its paper and ink, the words set and lit as they are said, its pictures and sketches."},
	"book_framing": {"label": "Book's framing", "script": "res://src/world/book_framing_part.gd",
		"blurb": "What of a book its page camera frames: wide on the spread, closing in on the lines being read and back out before the leaf turns; a book of frames shot by shot."},
	"page_camera": {"label": "Page camera", "script": "res://src/world/flat_camera_part.gd",
		"blurb": "The camera on a page someone reads or writes - a book's spread, a pad, a tablet's screen: what the page frames, seen from each page's own angle, wandering, followed by the one follow."},
	"book_hand": {"label": "Written by hand", "script": "res://src/world/book_hand_part.gd",
		"card": "res://src/reading/format_walk.gd",
		"blurb": "A book written in a hand: the session's hand, each voice's ink, emphasis underlined, the writing drifting off its rules letter by letter."},
	"clipped_photos": {"label": "Clipped photos", "script": "res://src/world/clipped_photos_part.gd",
		"blurb": "Photos paper-clipped over a book's writing, lifted off while the words under them are read, the clips showing past the page blocks."},
	"framed_scenes": {"label": "Framed scenes", "script": "res://src/world/framed_scenes_part.gd",
		"blurb": "The show's scenes cast into the frames of a book's pages, laid out by a recipe: a cut the next frame read, a spread read the leaf turned, a clip of the library in a frame."},
	"passages": {"label": "Passages", "script": "res://src/world/passages_part.gd",
		"blurb": "A work read from by reference, kept a verse a line and fetched once: the pages round the passage open typeset in two columns, the words read lit as they are said, a leaf turned by hand, what is marked on its pages, and a block as thick as the whole work's pages."},
	"top": {"label": "Top", "script": "res://src/world/top_part.gd", "card": "res://src/world/top_rows.gd",
		"blurb": "The top it is shown at and what is on it: dressed under what a format shows on it as the note's rows and Environment say, or laid from a recipe for what the script names and works."},
	"laid_book": {"label": "The book on its top", "script": "res://src/world/laid_book_part.gd",
		"blurb": "A bound book lying open on a dressed top, at its real size."},
	"spread_layers": {"label": "Standing layers", "script": "res://src/world/spread_layers_part.gd",
		"card": "res://src/world/layered_rows.gd", "card_holds": "top",
		"blurb": "What stands up off each spread of a bound book: a scene's layers, each a picture on a folded card, its floor printed under them."},
	"book_opens": {"label": "Opens and shuts", "script": "res://src/world/book_opens_part.gd",
		"blurb": "A bound book shown shut, opened before its first word and shut after its last, its voice resting while it opens and turns to a scene."},
	"gaps": {"label": "Gaps", "script": "res://src/world/gaps_part.gd",
		"blurb": "Acts placed a group at a time in the gaps the voice leaves, squeezed where a gap is short: the table's placing."},
	"beats": {"label": "Beats", "script": "res://src/world/beats_part.gd",
		"blurb": "A work's acts placed in beats under the words: each from when its passage's action is done to the passage's last word, in order, never before the word it is cued at is heard."},
	"pen": {"label": "Pen", "script": "res://src/world/pen_part.gd",
		"blurb": "What a desk's pen keeps to as it writes: how long the desk is seen first, and whether a drawing ends with its words."},
	"rests": {"label": "Rests", "script": "res://src/world/rests_part.gd",
		"blurb": "Acts placed in the rests the voice leaves: each before the word it is written before, squeezed where the silence is short, kept once begun."},
	"screen": {"label": "Flip screen", "script": "res://src/world/screen_part.gd",
		"blurb": "A recording camera's flip screen: what a thing's lens sees, mirrored, with REC, the timecode and the meters."},
	"attention": {"label": "Attention", "script": "res://src/world/attention_part.gd",
		"blurb": "The world's eye turned to what the show attends to: looks the format hands it, settled so each is seen, the eye resting on the whole view between."},
	"head": {"label": "Head", "script": "res://src/world/head_part.gd",
		"blurb": "The world's eye as a person's head, performed over the words from the show's phrases and the ones its script calls."},
	"hands": {"label": "Hands", "script": "res://src/world/hands_part.gd", "roles": ["composer"],
		"blurb": "What hands nobody sees work in the world: its things by the kind of surface each is, and which things each verb takes."},
	"world": {"label": "World", "script": "res://src/world/world_part.gd",
		"blurb": "The 3D world it is seen in: the node it is built under, its background and ambient light, its exposure and the eye that sees it."},
	"environment": {"label": "Environment", "script": "res://src/world/environment_part.gd",
		"blurb": "What is round the world: the Environment card's light, shafts, fog, what drifts and what is heard, dressed by one rig."},
	"animation": {"label": "Animation", "script": "res://src/world/animation_part.gd",
		"card": "res://src/world/cast_rows.gd",
		"roles": ["painter", "rigger"],
		"blurb": "A voiced cartoon: the Reference card's characters as puppets on its place, posed from keys made from what the voices say, covered by a camera that cuts as television does."},
	"set": {"label": "Set", "script": "res://src/world/set_part.gd", "card": "res://src/world/set_rows.gd",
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
	"roll": {"type": "text", "blurb": "What rolling it does, where its card can roll it."},
	"was": {"type": "key", "blurb": "What an older note kept it as in its Format block."},
	"empty": {"type": "text", "blurb": "What an empty field says."}}}}

## Parts a test adds for itself, by key ([method use_for_test]): its fixtures, never the app's.
static var _for_test := {}


## The script of the part keyed [param key] ("" where no part is).
static func script_of(key: String) -> String:
	if _for_test.has(key):
		return String(_for_test[key])
	return String(Registry.field(PARTS, key, "script", "")) if PARTS.has(key) else ""


## Every script a format's parts and their cards are, by path: what a note opened loads by name.
static func scripts() -> Array[String]:
	var out: Array[String] = []
	for key: String in PARTS:
		for path in scripts_of(key):
			if not out.has(path):
				out.append(path)
	return out


## The scripts of the part keyed [param key]: its own, its card's and its Props section's, whichever it has.
static func scripts_of(key: String) -> Array[String]:
	var out: Array[String] = []
	for field: String in ["script", "card", "props"]:
		var path := String(Registry.field(PARTS, key, field, "")) if PARTS.has(key) else ""
		if not path.is_empty():
			out.append(path)
	return out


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


## Last in the frame, everything where it will be drawn, the eye and the lights with it: what is told of the moment to what draws
## it ([ShowState], [EyeTrail]). A part that read the eye or the sun any sooner would draw the first frame of a show, and of
## every stretch of a render, by none.
func once_placed(_delta: float) -> void:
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
	var t0 := PackedFloat32Array()
	var t1 := PackedFloat32Array()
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
