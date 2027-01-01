extends RefCounted
class_name Components

## Components - the parts a note is made of. One registry shaped like [Format]'s: each
## entry says what the component is, what it needs and gives, the components it brings with it, the room it takes in a
## A note is what its components make it: one kind of new note (its words only), and "+" attaches the rest ([method
## attach_menu]). What a note can do, which panel runs it ([method workspace_of]) and what it may take next are read
## off what is attached, never off a list of kinds of note.
##
## Needs and provides are typed names ghost matches ("text", "audio", "reading", "picture", "moments"). A component
## never names another to work, only what it needs, so a need nobody provides is a sentence on a card.
##
## Slots say how many ([constant SLOTS]): components naming the same slot are alternatives, and a note has one of them.
##
## The stage is a capability: anything shown on it asks for `forward_plus`, the desktop renderer, so on a phone every
## component but the text is impossible and "+" offers nothing.
##
## A row's `comes_with` marks a part never attached by itself that brings nothing: its block is kept by whichever of
## those components the note has ([method blocks_of]), and a note carrying its block with none has the first ([method
## attached_of]).
##
## A row's `roles` are the agent roles its work hands to ([NoteAgents]: its writer, painter, designer ...), chosen on the Agents
## card; `roles_by: "format"` says which of them it uses is the format's to say (its parts' rows, [method Format.roles_of]). The
## Writer refines every note's words (their Refine…), which no row names: a row's roles are for work of its own. The Agents card
## stands beside every component that names roles (its row's `stands_with: "roles"`, [method with_parts]), "+" offering it only on
## a note it stands beside nothing on.
##
## A row's `script` is the path of the script that builds the component's card, loaded when a panel builds it ([method
## NoteCards.make]); by path because this registry is under every card. The script answers `KEY` (its block),
## `for_note(ctx)`, `capture()` and `apply(block)`; `tests/note/components_check.gd` holds each to that.
##
## Static and free of autoload names, like [Capabilities], so a test can read it under `--script`.

## The families: a label and a hue in degrees, the color a component's card, chip and marks are drawn in ([Card]);
## "paper", the note's own text, has none. Color is per family because hues run out near eight. The order is the
## order cards stand in on a panel, read top to bottom: the text, what produces a reading, the voice, sound, the crowd, pictures,
## the presentation, its camera, what is round it, the Look, and where the finished video goes.
const FAMILIES := {
	&"paper": {"label": "Text", "hue": -1.0},
	&"producer": {"label": "Producer", "hue": 275.0},
	&"agents": {"label": "Agents", "hue": 128.0},
	&"voice": {"label": "Voice", "hue": 172.0},
	&"training": {"label": "Voice training", "hue": 92.0},
	&"sound": {"label": "Sound", "hue": 212.0},
	&"distributions": {"label": "Distributions", "hue": 300.0},
	&"routines": {"label": "Routines", "hue": 150.0},
	&"picture": {"label": "Picture", "hue": 32.0},
	&"format": {"label": "Format", "hue": 128.0},
	&"camera": {"label": "Camera", "hue": 56.0},
	&"environment": {"label": "Environment", "hue": 245.0},
	&"actor": {"label": "Actor", "hue": 108.0},
	&"look": {"label": "Look", "hue": 322.0},
	&"research": {"label": "Research", "hue": 82.0},
	&"view": {"label": "View", "hue": 190.0},
	&"publish": {"label": "Publish", "hue": 2.0},
}

## The slots: where a note has room for exactly one. `label` reads in a sentence ("this note's clock is its Sound").
const SLOTS := {
	"clock": {"label": "clock",
		"blurb": "What the show is timed by, and how long it is: a sound (a song from a file, or composed), a voice reading the text, or a clip."},
	"print": {"label": "printed form",
		"blurb": "What it is printed as: a book of the chapters beside it, or a paper of its own words."},
	"main": {"label": "main part",
		"blurb": "What its words are for: a voice that reads them, or a book they are printed in."},
	"presentation": {"label": "presentation",
		"blurb": "What the show is seen in: the Format card and the format it names, a card table, an actor's room, or a clip's own frame."},
}

## The workspaces: the panels that run a note. Most components are a card on whichever panel is up; a few are an
## editor of their own, and name the workspace that is ([method workspace_of]). `section` is the panel's [Settings]
## section, and `mode` the name its Contents card works in (the rows it shows, what its words are called, the marks it
## offers: [ScriptWriter], [ScriptMarks] `modes`), the section's where the row names none ([method script_mode]).
## The two a [ReadingPanel] runs say the rest of that panel too, so nothing extends it: `hosts` (which of a note's
## component cards it can show; a table show's Format offers only Table's formats, [method Format.offered]) and `classic` (what a
## panel started without a note - the command line, a test - is made of). No line of help stands under a panel's title
## row: what a card is for is said on hover ([method card_blurb]).
const WORKSPACES := {
	"note": {"label": "Note", "section": "note",
		"blurb": "The note's own panel: its words, and a card for each thing attached."},
	"reading": {"label": "Reading", "section": "generative",
		"blurb": "A voice reads the note: the cast, each speaker's delivery and room, the stream.",
		"hosts": ["agents", "direction", "reference", "voice", "voice_training", "sound", "distributions", "routines", "format",
			"video",
			"camera",
			"environment", "illustrations",
			"actor", "look", "bookends", "research"],
		"classic": ["copies", "voice", "format", "illustrations", "look", "bookends"]},
	# (its settings keep the section they had as Cards, or the workspace would forget them)
	"table": {"label": "Table", "section": "cards", "mode": "table",
		"blurb": "A show at a table: the episodes agents make from the note's brief, and the voice that reads them.",
		# (the Pictures card comes with a show at a table, so it is left out here)
		"hosts": ["table", "agents", "direction", "reference", "voice", "voice_training", "sound", "distributions", "routines",
			"format", "video",
			"camera",
			"environment", "illustrations", "look", "bookends", "research", "view"],
		"classic": ["copies", "table", "voice", "look", "bookends"]},
	"clip": {"label": "Masking", "section": "",
		"blurb": "A clip's editor: its markers, tracks, effects and timeline."},
}

const REGISTRY := {
	# The note's words, every one a copy ([NoteCopies]): its own body, and each markdown file in the folder beside it, read as
	# the `copies:` block says. Always there, never attached or taken off. Its card is titled after what the note makes
	# ([method contents_title]): Episodes on a show's, Chapters on a book's (their rows' `contents`), Contents on any other.
	"copies": {"label": "Contents", "family": &"producer",
		"blurb": "Everything the note is made from, an entry each: its own words, every markdown file in the folder beside it, and what is made of them - each read its own way: as the script a voice reads, a chapter of a book, the brief agents work from, a corpus its lines are drawn from, or notes nothing reads.",
		"needs": [], "provides": ["text"], "requires": [], "slots": [], "workspace": "", "capabilities": [],
		"marks": [], "block": "copies", "card": "copies"},
	# The note's sound: a song from a file, or one composed for the note - its parts synthesized, its
	# words sung - made on its card and played as the file a song is; and the sound effects its script asks for.
	# A note written before keeps `song: {path}`, read as a file ([constant OLD_BLOCKS]). It takes
	# no slot: beside what else times a note (a Voice reading it) its card plays no song and holds the sound effects alone
	# ([method SoundCard.clock_elsewhere]).
	"sound": {"label": "Sound", "family": &"sound",
		"blurb": "What the show is heard with: a song from a file or composed for the note - its parts synthesized from first principles, its words sung, a song file's patterns taken as its own - and the sound effects its script asks for, each made from its words. Beside a voice reading the note, the sound effects alone.",
		"needs": [], "provides": ["audio"], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["stage", "subprocess", "ffmpeg", "python:music", "python:voice"], "roles": ["composer"],
		"marks": [], "block": "sound", "card": "sound", "script": "res://src/music/sound_card.gd",
		"brought_by": "<!--\\s*sound\\s*:"},
	"scenes": {"label": "Scenes", "family": &"picture",
		"blurb": "The visualizer scenes, cut to the sound: picked by the seed, or in the order the note's storyboard writes them (its timeline, beside Play).",
		"needs": ["audio"], "provides": ["picture", "moments"], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["forward_plus"], "marks": [], "block": "", "card": ""},
	"voice": {"label": "Voice", "family": &"voice",
		"blurb": "A voice reads the note: a cast of speakers, each with their own delivery and room, in a local neural voice or Ghost Notes' own formant synthesizer (its voices bred in the Lab's fishing game), or in Morse.",
		"needs": ["text"], "provides": ["audio", "reading", "moments"], "requires": [], "slots": ["clock", "main"],
			"workspace": "reading",
		"capabilities": ["stage", "subprocess", "python:voice"], "marks": ["voices", "timing", "pronunciation"],
		"block": "voice", "card": "voice", "script": "res://src/reading/voice_card.gd"},
	# Someone's own voice: its card teaches a voice to speak as a person does, from
	# their recordings (a folder, files, or links fetched as their sound), and the note reads in it. It brings a Voice.
	"voice_training": {"label": "Voice training", "family": &"training",
		"blurb": "Teaches a voice to speak like someone, from their recordings - files, a folder, or links to videos. The note reads in it, and any Voice card can pick it.",
		"needs": ["reading"], "provides": [], "requires": ["voice"], "slots": [], "workspace": "",
		"capabilities": ["subprocess", "ffmpeg", "python:voice", "python:speech", "python:download", "python:voice_train"],
		"marks": [], "block": "voice_training", "card": "voice_training",
		"script": "res://src/likeness/voice_training_card.gd"},
	# What the note is shown in, one card: a format picked on it - the seeded show, full frame, a comic, a novel, a
	# notebook, a tablet, a letter, a dispatch desk ([member Format.REGISTRY]) - with the rows the format uses
	# ([FormatCard]).
	"format": {"label": "Format", "family": &"format",
		"blurb": "What the note is shown in - Auto (the seeded show), full frame, a comic, a novel, a notebook, a tablet, a letter or a dispatch desk; a table show at its table or a desk - and that format's settings.",
		"needs": ["picture"], "provides": ["places"], "requires": ["scenes"], "slots": ["presentation"], "workspace": "",
		"capabilities": ["forward_plus"], "marks": ["typography", "tablet", "letter", "dispatch"], "block": "format",
			"card": "format", "roles": ["writer", "painter", "designer", "composer", "rigger"], "roles_by": "format",
		"script": "res://src/show/format_card.gd"},
	# The note's pictures, one card: whatever presents the note, its pictures are painted, stepped between or imported
	# here; which marks are pictures is the format's to say (Format.pictures_of). It comes with the Format, standing
	# while its format shows pictures, and with a show whose agents paint pictures of their own
	# (EpisodeFeed.made_pictures), and is never attached by itself.
	"illustrations": {"label": "Pictures", "family": &"picture",
		"blurb": "The note's pictures: painted by an agent from the image marks in its words, imported from a file, or made by a show's agents for its episode.",
		"needs": ["text"], "provides": ["picture"], "requires": [], "comes_with": ["format", "table"],
		"slots": [], "workspace": "",
		"capabilities": ["forward_plus"], "roles": ["painter"], "marks": ["pictures"], "block": "illustrations",
			"card": "pictures",
		"script": "res://src/show/pictures_card.gd"},
	# The note's videos over the whole frame, each from an address or a file ([FilmOver]). It takes no slot: with nothing else to
	# time the note its first video does, its own sound the show's, and with no Format it is all there is to see.
	"video": {"label": "Video", "family": &"picture",
		"blurb": "Videos over the whole frame, under the words: paste the address of a video's page or a stream, or pick a file. Alone, the first is the show, with its own sound; beside a voice or a song, each comes in when you say and plays as long as you say.",
		"needs": [], "provides": ["picture", "audio"], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["forward_plus", "subprocess", "ffmpeg", "python:download"], "marks": [], "block": "video",
			"card": "video", "script": "res://src/show/video_card.gd"},
	# How the camera of the format the note is shown in follows what it turns to ([CameraFollow]): one card over every format
	# that flies one, each row at the format's own until set; where and when it looks stays the format's
	"camera": {"label": "Camera", "family": &"camera",
		"blurb": "How the camera turns to what it looks at, in every format that flies one: how it eases in and settles, how much quicker a long look runs, and the fastest it turns.",
		"needs": ["places"], "provides": [], "requires": [], "comes_with": ["format", "table"], "slots": [], "workspace": "",
		"capabilities": ["forward_plus"], "marks": [], "block": "camera", "card": "camera",
		"script": "res://src/show/facet_card.gd"},
	# What its show has many of, each tuned as a whole: the crowd heard round the voices, what an episode laid out by the
	# hundred, the small agents over it, and the sets of colors they are drawn from ([DistributionsCard])
	"distributions": {"label": "Distributions", "family": &"distributions",
		"blurb": "What the show has many of, each tuned as a whole: the crowd heard round the voices, the buildings, trees and lights an episode laid out, the small agents flying over them - how many, how large, how loud - and the sets of colors they are drawn from, each given to the parts you say.",
		"needs": ["reading"], "provides": [], "requires": [], "slots": [], "workspace": "", "capabilities": ["subprocess"],
		"marks": [], "block": "distributions", "card": "distributions", "script": "res://src/world/distributions_card.gd"},
	# What its show does over and over, each a routine off one shelf run by name ([Routines], [RoutinesCard])
	"routines": {"label": "Routines", "family": &"routines",
		"blurb": "What the show does over and over: carts down its streets, boats on its river, smoke off its chimneys, lamps coming on, a bell somewhere far off. Each a small routine from one shelf, with numbers of its own - turn one off, put another in its place, or run one more.",
		"needs": ["reading"], "provides": [], "requires": [], "slots": [], "workspace": "", "capabilities": ["subprocess"],
		"marks": [], "block": "routines", "card": "routines", "script": "res://src/world/routines_card.gd"},
	# What is round the scene the note is shown in: its light, shafts through its haze, what drifts in its
	# air, what is heard round it and how strongly each lit thing in it shines - read by the scene its Format's format shows
	"environment": {"label": "Environment", "family": &"environment",
		"blurb": "What is round the scene: its light (lamplight, candlelight, daylight, dusk, moonlight, none) and how bright, shafts of light through the haze, what drifts in the air, what is heard, and how strongly each lamp, screen or candle shines.",
		"needs": ["places"], "provides": [], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["forward_plus"], "marks": [], "block": "environment", "card": "environment",
		"script": "res://src/world/environment_card.gd"},
	"look": {"label": "Look", "family": &"look",
		"blurb": "A finish over the whole picture: filters such as grain, noir and a vignette, the tonemapper, and how subtitles appear.",
		"needs": ["picture"], "provides": [], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["forward_plus"], "marks": [], "block": "look", "card": "look",
		"script": "res://src/show/facet_list.gd"},
	# Where to take what is made next: a direction beside the note's words and above them, read by
	# whatever runs agents for the note - a table's episode keeps the one it was made from ([Direction]). An entry of the
	# Contents card, added there
	"direction": {"label": "Direction", "family": &"paper",
		"blurb": "Where to take what is made next: every agent making the next episode is told it first. The note's own words stay as you wrote them.",
		"needs": [], "provides": [], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["agent:writer"], "marks": [], "block": "direction", "card": "copies", "added_on": "copies",
		"script": "res://src/ui/direction_card.gd"},
	"reference": {"label": "Reference", "family": &"picture",
		"blurb": "What an episode is planned from and its agents come back to: the story's beats as storyboard panels, its characters as model sheets, its places, and anything else you add - each with words and painted pictures.",
		"needs": [], "provides": [], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["agent:painter"], "roles": ["writer", "painter"], "marks": [], "block": "references",
			"card": "reference",
		"script": "res://src/world/reference_card.gd"},
	"bookends": {"label": "Intro & outro", "family": &"paper",
		"blurb": "Seconds held before the first word and after the last, and how the show opens.",
		"needs": ["audio"], "provides": [], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["forward_plus"], "marks": [], "block": "bookends", "card": "bookends",
		"script": "res://src/show/facet_card.gd"},
	# Its episodes are listed on the Contents card (its `card`), under a heading that takes it off the note. It hands the reading
	# what is read (the episode's script), where it is heard (the table's sound) and how it goes out (the episode's title and
	# upload notes). It brings a Format, whose formats are Table's (the table, the desk - an episode keeps the one it was made
	# for), the Environment, which lists what the episode's table is heard with and what lasts in its air, the Camera, which lists
	# the cameras the table sees through, and the Sound, which lists the sounds the show makes (a studio's acts). `heading` is
	# what it is called where it is not the label; the tips are what the bookends hold at a table.
	"table": {"label": "Table", "family": &"producer",
		"blurb": "A show of episodes at a table, a desk, the studio or a city, a voice over them: planned, built, painted and written by agents from the note's words, or set from a number and written by you.",
		"needs": ["text"], "provides": ["text", "picture", "moments", "episode"],
			"requires": ["voice", "format", "environment", "camera", "sound"],
		"slots": [], "workspace": "table", "starter": "res://data/starters/table.md",
		"capabilities": ["forward_plus", "subprocess"],
		"roles": ["writer", "painter", "designer"], "marks": [],
		"block": "table", "card": "copies", "heading": "Show", "contents": "Episodes",
		"script": "res://src/reading/episodes_card.gd",
		"shown_by": {"things": "res://src/world/set_props.gd", "air": "res://src/world/set_environment.gd",
			"picked": "res://src/world/set_inspector.gd"},
		"intro_tip": "Seconds the table holds with the channel's name and the episode's title over it; then the table itself, a few seconds more, before the reader speaks. The deck starts shuffling a beat before the first word.",
		"outro_tip": "Seconds held after the last word, the spread on the table and the channel's name over it, fading picture and sound out together."},
	# A book made of the note's chapters ([Book]): its pages, its cover and its ebook, for each binding it comes in. The note's
	# own words are the book's brief, and never printed.
	"book": {"label": "Book", "family": &"producer",
		"blurb": "A book of the chapters beside the note: written here, its cover drawn from a design, and made as an ebook and as pages and covers ready to print.",
		"needs": ["text"], "provides": [], "requires": [], "slots": ["main", "print"], "workspace": "",
		"capabilities": ["subprocess"], "marks": [], "block": "book", "card": "book", "contents": "Chapters",
		"script": "res://src/book/book_card.gd"},
	# The note's own words printed as one document. It leaves the note's main part free: the same words may be read aloud by a
	# Voice and shown, their marks never printed.
	"paper": {"label": "Paper", "family": &"producer",
		"blurb": "The note's words as one document to hand in: an essay, a paper with its references, a report or a story, set in the style asked for and made as a Word file and a PDF.",
		"needs": ["text"], "provides": [], "requires": [], "slots": ["print"], "workspace": "",
		"capabilities": ["subprocess"], "marks": [], "block": "paper", "card": "paper", "script": "res://src/book/paper_card.gd"},
	# A cartoon: its characters puppets rigged from their makers' drawings, its sets painted in their style, its
	# shots written by a director agent into the note's storyboard - played silent, timed by that storyboard, so it is the note's
	# clock: its `audio` is a silent track as long as the storyboard (CartoonCard.playable), what the show, the transport and an
	# export run on.
	"cartoon": {"label": "Cartoon", "family": &"producer",
		"blurb": "A cartoon made from drawings: each character a puppet rigged from its maker's drawing, each set painted in their style, and the shots written by a director agent - played silent, mouths moving as they talk.",
		"needs": [], "provides": ["picture", "moments", "audio"], "requires": [], "slots": ["clock"], "workspace": "",
		"capabilities": ["forward_plus", "subprocess", "python:puppet", "agent:writer", "agent:painter"],
		"roles": ["writer", "painter", "rigger"], "marks": [],
		"block": "cartoon", "card": "cartoon", "script": "res://src/cartoon/cartoon_card.gd"},
	# An actor reads the note: its card builds them from their own videos - the footage surveyed and
	# cut into sets, a still of the set in use, a model of them and their voice - and puts them on the stage, the still
	# moved by their own motion, the mouth and eyes drawn as the voice's phones say. It brings a Voice.
	"actor": {"label": "Actor", "family": &"actor",
		"blurb": "An actor reads the note in their own room, learned from their own videos - their look, motion, face and voice, every pixel their own.",
		"needs": ["reading"], "provides": ["picture"], "requires": ["voice"],
		"slots": ["presentation"], "workspace": "",
		"capabilities": ["forward_plus", "subprocess", "ffmpeg", "python:face", "python:speech", "python:download",
			"agent:writer"], "roles": ["writer"], "marks": [],
		"block": "actor", "card": "actor", "script": "res://src/likeness/actor_card.gd",
		"intro_tip": "Seconds the actor fades up from black, sitting, before starting to read.",
		"outro_tip": "Seconds held after the last word, fading picture and sound out together."},
	"clip": {"label": "Clip", "family": &"picture",
		"blurb": "A video from a file or a link, with chroma-key effects over it: markers, tracks and renders.",
		"needs": [], "provides": ["picture", "audio"], "requires": [], "slots": ["clock", "presentation"], "workspace": "clip",
		"capabilities": ["forward_plus", "subprocess", "ffmpeg"], "marks": [], "block": "clip", "card": "clip"},
	"masks": {"label": "Masks", "family": &"look",
		"blurb": "Chroma-key effects over a clip: markers, tracks and renders.",
		"needs": ["picture"], "provides": [], "requires": ["clip"], "slots": [], "workspace": "",
		"capabilities": ["forward_plus", "subprocess", "ffmpeg"], "marks": [], "block": "", "card": ""},
	# Pictures of what plays, kept for a paper ([Portfolio]).
	"research": {"label": "Research", "family": &"research",
		"blurb": "Keeps pictures of this note's shows for a paper: one of each episode, taken by itself as it plays, and any you take - added to the portfolio at the paper's foot, and never taken out of it here.",
		"needs": ["picture"], "provides": [], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["forward_plus"], "marks": [], "block": "research", "card": "research",
		"script": "res://src/show/research_card.gd"},
	# Which version of an episode is played and exported ([Versions], [ViewCard]): as written, or in another language over the
	# same picture
	"view": {"label": "View", "family": &"view",
		"blurb": "What the episode is watched in - ghosted, vertical or horizontal, whatever it is exported in - and which version of it is played and exported: as written, or in Spanish or French over the same picture - with an actor's own recordings kept, or every line said anew. The others' sound and subtitles can be saved beside the video.",
		"needs": ["episode"], "provides": [], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["subprocess", "python:voice"], "roles": ["writer"], "marks": [], "block": "view", "card": "view",
		"script": "res://src/reading/view_card.gd"},
	# An export's destination: it needs what a video is made of, and the exporter that makes one (Masking's own export
	# is a relaunch of its editor, so its panel offers no "+").
	"youtube": {"label": "Upload", "family": &"publish",
		"blurb": "Uploads the exported video to YouTube, TikTok or both: one title, description and tags, and each site's own settings.",
		"needs": ["picture", "audio"], "provides": [], "requires": [], "slots": [], "workspace": "",
		"capabilities": ["movie_export", "subprocess", "ffmpeg"], "roles": ["writer", "painter"], "marks": [],
		"block": "youtube", "card": "youtube", "script": "res://src/export/youtube_card.gd"},
	# Who does each job the note's agents do, a row a role ([NoteAgents]): standing beside whatever names roles, attached by
	# itself with "+" where nothing does. Its roles are its hosts'; the note's own words' Refine is the Writer on every note.
	"agents": {"label": "Agents", "family": &"agents",
		"blurb": "Who does each job agents do for the note - its writer, painter, designer, composer and rigger - each the agent, the model it runs and how hard it thinks; and the assistant every note shares.",
		"needs": [], "provides": [], "requires": [], "stands_with": "roles", "slots": [], "workspace": "",
		"capabilities": ["subprocess"], "marks": [], "block": "agents", "card": "agents",
		"asks": "who", "script": "res://src/agent/agents_card.gd"},
}


## What a card is for, said wherever it is hovered: the blurb of the component [param component], else of the row
## whose `card` is [param card] - the same words "+" offered it with ([method attach_menu]), on its title bar and its
## chip ([method SidePanel.add_card]). "" for a card no component brings.
static func card_blurb(card: String, component := "") -> String:
	if REGISTRY.has(component):
		return String((REGISTRY[component] as Dictionary)["blurb"])
	for k: Variant in REGISTRY:
		if String((REGISTRY[k] as Dictionary)["card"]) == card and not card.is_empty():
			return String((REGISTRY[k] as Dictionary)["blurb"])
	return ""


## The mode the Contents card of workspace [param key] works in: its row's `mode`, else its section.
static func script_mode(key: String) -> String:
	return String(Registry.field(WORKSPACES, key, "mode", Registry.field(WORKSPACES, key, "section", "generative")))


## Which workspace runs a note with [param attached]: the one its components name, or the note's own panel when none
## does. Where two name one, a component another brings gives way to the one that brings it (Table brings a Voice, so
## a table show is run by the Table workspace, not the reading's).
static func workspace_of(attached: Array) -> String:
	var named: Array = []
	for k: Variant in with_required(attached):
		if not String((REGISTRY[k] as Dictionary)["workspace"]).is_empty():
			named.append(k)
	for k: Variant in named:
		var brought := false
		for other: Variant in named:
			if other != k and with_required([other]).has(k):
				brought = true
		if not brought:
			return String((REGISTRY[k] as Dictionary)["workspace"])
	return "note"


## The blocks attaching the component [param key] to a note adds: its own marker (`voice:` for a Voice), or {} for one
## not attached by itself (the scenes with the Format, a clip's masks) or that is the note (its text). A block only
## says the component is there; every setting is written by its card the first time it changes, since an empty block
## is not "the defaults" to every card.
static func attach_blocks(key: String) -> Dictionary:
	match key:
		"voice":
			return {"voice": {}}
		"table":
			return {"table": {}}
		"book":
			return {"book": {}}
		"paper":
			return {"paper": {}}
		"direction":
			return {"direction": {}}
		"reference":
			return {"references": {}}
		"actor":
			return {"actor": {}}
		"voice_training":
			return {"voice_training": {}}
		# a new Sound is composed: the seeded song plays once Generate makes it, and its card lists a file instead
		"sound":
			return {"sound": {"songs": [{"kind": "composed"}]}}
		"clip":
			return {"clip": {"path": ""}}
		# A format starts as the seeded show; its card picks another format. Its pictures start with a look of their own -
		# no style, no references (an empty block is that look, [method Illustrations.set_look]) - never the look of the
		# note shown last, which the picture library still holds.
		"format":
			return {"format": {"use": "auto"}, "illustrations": {}}
		"video":
			return {"video": {"videos": []}}
		"look":
			return {"look": {}}
		"agents":
			return {"agents": {}}
		"bookends":
			return {"bookends": {}}
		"environment":
			return {"environment": {}}
		"camera":
			return {"camera": {}}
		"distributions":
			return {"distributions": {}}
		"routines":
			return {"routines": {}}
		"view":
			return {"view": {}}
		# its card fills its defaults (nothing goes up until "Upload after export" is ticked)
		"youtube":
			return {"youtube": {}}
	return {}


## The blocks that are [param key]'s in a note: its own (and its old name's), and those of what only comes with it (the
## Format's illustrations). What a panel showing the component keeps, and what the note loses when it is detached.
static func blocks_of(key: String) -> Array:
	var out: Array = attach_blocks(key).keys()
	var own := String((REGISTRY.get(key, {}) as Dictionary).get("block", ""))
	if OLD_BLOCKS.has(own):
		out.append(OLD_BLOCKS[own])
	for k: Variant in REGISTRY:
		var row: Dictionary = REGISTRY[k]
		var b := String(row["block"])
		var with := (row["requires"] as Array).has(key) or (row.get("comes_with", []) as Array).has(key)
		if with and attach_blocks(k).is_empty() and not b.is_empty() and not out.has(b):
			out.append(b)
	return out


## Why [param key] cannot be detached from a note with [param attached], "" when it can: the text is the note itself,
## and a component another one brings stays while that one does.
static func detach_blocker(key: String, attached: Array) -> String:
	if attach_blocks(key).is_empty():
		return "%s is not attached by itself." % title_of(key)
	for other: Variant in attached:
		if other != key and REGISTRY.has(other) and not attach_blocks(other).is_empty() \
				and ((REGISTRY[other] as Dictionary)["requires"] as Array).has(key):
			var label := title_of(other)
			return "It comes with %s - detach %s first." % [label, label]
	return ""


## What a person sees component [param key] called: its card's title - a row's `heading` where it is titled otherwise
## (Table's is Show), else its `label` - on its card, on the note's tile on the home screen, in "+" and in every
## sentence about it. The key stays the code's name.
static func title_of(key: String) -> String:
	var row: Dictionary = REGISTRY.get(key, {})
	return String(row.get("heading", row.get("label", key)))


## What the card of a note's words is titled on a note with [param attached]: what the first of them that says so makes of them
## (its row's `contents`), else Contents.
static func contents_title(attached: Array) -> String:
	for k: Variant in attached:
		var row: Dictionary = REGISTRY.get(k, {})
		if row.has("contents"):
			return String(row["contents"])
	return title_of("copies")


## Which components a note has, read off its blocks: its copies always, and each component whose block it carries. A
## part that comes with another, carried with none of them, has the first (a chapter keeping `illustrations:` and no
## `format:` is still shown with its pictures).
static func attached_of(blocks: Dictionary, words := "") -> Array:
	var out: Array = ["copies"]
	for k: Variant in REGISTRY:
		var b := String((REGISTRY[k] as Dictionary)["block"])
		if not b.is_empty() and not out.has(k) and (blocks.get(b) is Dictionary or _old_block_of(b, blocks)):
			out.append(k)
	for k: Variant in brought_by(words):
		if not out.has(k):
			out.append(k)
	for k: Variant in out.duplicate():
		var hosts: Array = (REGISTRY.get(k, {}) as Dictionary).get("comes_with", [])
		var have := with_required(out)
		if not hosts.is_empty() and not hosts.any(func(h: String) -> bool: return have.has(h)):
			out.append(hosts[0])
	return out


## The components a note's [param words] bring by their marks, whether their blocks are written or not: each row whose
## `brought_by` (a pattern) the words match - a sound mark brings the Sound, whose card holds the sounds it asks for. Its card
## has no × ([method NoteCards.build]): the marks keep it.
static func brought_by(words: String) -> Array:
	var out: Array = []
	if words.is_empty():
		return out
	for k: Variant in REGISTRY:
		var pat := String((REGISTRY[k] as Dictionary).get("brought_by", ""))
		if not pat.is_empty() and RegEx.create_from_string(pat).search(words) != null:
			out.append(k)
	return out


## The blocks a component kept before its block was renamed: a Song's `song: {path}` is a Sound's file source.
const OLD_BLOCKS := {"sound": "song"}


## Whether [param blocks] keep [param block]'s old name ([constant OLD_BLOCKS]) and not its own.
static func _old_block_of(block: String, blocks: Dictionary) -> bool:
	return OLD_BLOCKS.has(block) and not blocks.has(block) and blocks.get(OLD_BLOCKS[block]) is Dictionary


## The Format card's one block from a note's blocks written before it (remove with [code]main._adopt_old_media[/code]): a
## Picture's `picture:` (its `format:` the format), a Letter's `letter:` or a Dispatch desk's `dispatch:` becomes one
## `format:`, standing where the first of them stood. [param blocks] itself where none of them is there, or `format:`
## already is.
static func adopted_format(blocks: Dictionary) -> Dictionary:
	if blocks.has("format"):
		return blocks
	var med := {}
	for own: Variant in ["letter", "dispatch"]:
		if med.is_empty() and blocks.get(own) is Dictionary:
			med = {"use": own}
			med.merge(blocks[own] as Dictionary)
	if med.is_empty() and blocks.get("picture") is Dictionary:
		var pic: Dictionary = blocks["picture"]
		med = {"use": String(pic.get("format", "auto"))}
		for k: Variant in pic:
			if k != "format":
				med[k] = pic[k]
	if med.is_empty():
		return blocks
	var out := {}
	for k: Variant in blocks:
		if k in ["picture", "letter", "dispatch"]:
			if not out.has("format"):
				out["format"] = med
		else:
			out[k] = blocks[k]
	return out


## Every capability [param keys] ask for between them, in order, once each: the components' own and those of the
## components they bring.
static func capabilities_of(keys: Array) -> Array:
	var out: Array = []
	for k: Variant in with_required(keys):
		for c: Variant in (REGISTRY[k] as Dictionary)["capabilities"]:
			if not out.has(c):
				out.append(c)
	return out


## [param keys] and every component they bring with them ([member REGISTRY]'s `requires`), in order.
static func with_required(keys: Array) -> Array:
	var out: Array = []
	var todo := keys.duplicate()
	while not todo.is_empty():
		var k: String = todo.pop_front()
		if out.has(k) or not REGISTRY.has(k):
			continue
		out.append(k)
		todo.append_array((REGISTRY[k] as Dictionary)["requires"])
	return out


## [param keys] and what comes with them ([member REGISTRY]'s `comes_with`): a part never attached by itself, stood
## beside whichever of its hosts a note has; and what stands beside them ([method standing]).
static func with_parts(keys: Array) -> Array:
	var out := standing(keys)
	for k: Variant in REGISTRY:
		var hosts: Array = (REGISTRY[k] as Dictionary).get("comes_with", [])
		if not out.has(k) and hosts.any(func(h: String) -> bool: return keys.has(h)):
			out.append(k)
	return out


## [param keys] and each component that stands beside one of them ([method stands_with]): the Agents card beside whatever runs
## agents.
static func standing(keys: Array) -> Array:
	# (a card that asks somebody is not there where nobody is: the note keeps its block)
	var out := keys.filter(func(k: String) -> bool:
		var asks := String((REGISTRY.get(k, {}) as Dictionary).get("asks", ""))
		return asks.is_empty() or Asking.offers(asks))
	for k: Variant in REGISTRY:
		if not out.has(k) and stands_with(k, keys) and impossible(k).is_empty():
			out.append(k)
	return out


## Whether component [param key] stands beside one of [param keys] without its block: its row's `stands_with: "roles"` beside any
## that names agent roles ([method roles_of]) - the Agents card beside whatever runs agents.
static func stands_with(key: String, keys: Array) -> bool:
	if String((REGISTRY.get(key, {}) as Dictionary).get("stands_with", "")) != "roles":
		return false
	return keys.any(func(k: String) -> bool: return k != key and not roles_of(k).is_empty())


## The agent roles component [param key] may hand work to (its row's `roles`, [NoteAgents]); which of them a `roles_by: "format"`
## row uses is the format's to say.
static func roles_of(key: String) -> Array:
	return (REGISTRY.get(key, {}) as Dictionary).get("roles", [])


## Why the component [param key] cannot be attached here at all, "" when it can.
static func impossible(key: String) -> String:
	var asks := String((REGISTRY.get(key, {}) as Dictionary).get("asks", ""))
	return Asking.NOBODY if not asks.is_empty() and not Asking.offers(asks) \
		else Capabilities.impossible_any(capabilities_of([key]))


## Which of [param attached] cannot run on this platform at all ([method impossible]): a note that has any is still listed, opened
## and written in there, those parts grayed and left as they are in its file.
static func out_of_reach(attached: Array) -> Array:
	return attached.filter(func(k: String) -> bool: return REGISTRY.has(k) and not impossible(k).is_empty())


## Why [param key] cannot be attached right now, "" when it can.
static func not_ready(key: String) -> String:
	return Capabilities.not_ready_any(capabilities_of([key]))


## What [param keys] and what they bring provide ("text", "audio", "reading", "episode" ...), each once.
static func provided(keys: Array) -> Array:
	var have: Array = []
	for k: Variant in with_required(keys):
		for n: Variant in (REGISTRY[k] as Dictionary)["provides"]:
			if not have.has(n):
				have.append(n)
	return have


## The needs of [param keys] that none of them provides: what a card says is missing ("the
## Notebook follows a reading - attach a voice").
static func unmet(keys: Array) -> Array:
	var have := provided(keys)
	var out: Array = []
	for k: Variant in with_required(keys):
		for n: Variant in (REGISTRY[k] as Dictionary)["needs"]:
			if not have.has(n) and not out.has(n):
				out.append(n)
	return out


## Which of [param attached] holds the slot [param slot], "" when it is free.
static func holder(slot: String, attached: Array) -> String:
	for k: Variant in with_required(attached):
		if ((REGISTRY[k] as Dictionary)["slots"] as Array).has(slot):
			return k
	return ""


## Why a slot [param key] takes is not free in a note with [param attached], as a sentence for the
## "+" menu ("This note's clock is its Sound - detach that first."), or "" when it has room.
static func slot_note(key: String, attached: Array) -> String:
	for c: Variant in with_required([key]):
		if with_required(attached).has(c):
			continue
		for slot: Variant in (REGISTRY[c] as Dictionary)["slots"]:
			var held := holder(String(slot), attached)
			if not held.is_empty():
				return "This note's %s is its %s - detach that first." % [
					String((SLOTS[slot] as Dictionary)["label"]), title_of(held)]
	return ""


## What "+" offers a note with [param attached], in the families' order: every component that is attached by itself,
## is not there already (nor standing beside what is, [method standing]) and is possible on this platform - but one added on a
## card (its row's `added_on`), which that card offers.
static func offered(attached: Array) -> Array:
	var have := standing(with_required(attached))
	var order: Array = FAMILIES.keys()
	var keys: Array = REGISTRY.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return order.find(REGISTRY[a]["family"]) < order.find(REGISTRY[b]["family"]))
	return keys.filter(func(k: String) -> bool:
		return not have.has(k) and not (REGISTRY[k] as Dictionary).has("added_on") and not attach_blocks(k).is_empty() \
			and impossible(k).is_empty())


## Why [param key] cannot be attached to a note with [param attached] this moment, "" when it can:
## the room it takes is taken, something it runs on is not installed yet, or it needs what nothing
## attached gives.
static func cannot_attach(key: String, attached: Array) -> String:
	var why := slot_note(key, attached)
	if why.is_empty():
		why = not_ready(key)
	if why.is_empty():
		why = needs_note(key, attached)
	if why.is_empty():
		why = host_note(key, attached)
	return why


## Why the panel a note with [param attached] would run on, once [param key] is attached, shows no card for it (its
## workspace's `hosts`), "" when it does. A panel with no `hosts` (the note's own) shows every card; where the video
## goes is every panel's own to build.
static func host_note(key: String, attached: Array) -> String:
	var row: Dictionary = REGISTRY.get(key, {})
	if StringName(row.get("family", &"")) == &"publish":
		return ""
	var ws := workspace_of(attached + [key])
	var hosts: Variant = (WORKSPACES.get(ws, {}) as Dictionary).get("hosts")
	if not (hosts is Array) or (hosts as Array).has(key):
		return ""
	return "The %s panel shows no %s - it goes on a note of its own, or with what brings it." % [
		String((WORKSPACES[ws] as Dictionary)["label"]), title_of(key)]


## The "+" menu: every component [method offered] a note with [param attached], what can be attached now first and,
## under a line, what cannot be had yet, each grayed with its reason as the tooltip ([method cannot_attach]). What is
## impossible on this platform or attached already is left out. A component that agents run says which are installed,
## or lists every one its roles support ([method Capabilities.agents_tooltip]). Each item's metadata is its key ("" on
## the line between).
static func attach_menu(menu: PopupMenu, attached: Array) -> void:
	menu.clear()
	var keys := offered(attached)
	var lit: Array = keys.filter(func(k: String) -> bool: return cannot_attach(k, attached).is_empty())
	var waiting: Array = keys.filter(func(k: String) -> bool: return not lit.has(k))
	for k: Variant in lit:
		_menu_item(menu, k, attached)
	if not lit.is_empty() and not waiting.is_empty():
		menu.add_separator()
		menu.set_item_metadata(menu.item_count - 1, "")
	for k: Variant in waiting:
		_menu_item(menu, k, attached)


static func _menu_item(menu: PopupMenu, k: String, attached: Array) -> void:
	var row: Dictionary = REGISTRY[k]
	menu.add_item(title_of(k))
	var i := menu.item_count - 1
	menu.set_item_metadata(i, k)
	var why := cannot_attach(k, attached)
	menu.set_item_disabled(i, not why.is_empty())
	var tip := String(row["blurb"])
	# (the agents it cannot do without, else those it hands work to)
	var roles := Capabilities.roles_of(capabilities_of([k]))
	if roles.is_empty():
		roles = roles_of(k).filter(func(r: String) -> bool: return not Capabilities.agents_of(r).is_empty())
	var missing := Capabilities.missing_roles(roles)
	if not roles.is_empty():
		tip += "\n\n" + Capabilities.agents_tooltip(roles, missing)
	# a missing agent is said above, in full; any other reason is said here
	if not why.is_empty() and not (not missing.is_empty() and why == not_ready(k)):
		tip += "\n\n" + why
	menu.set_item_tooltip(i, tip)


## What attaching each need's provider looks like, for [method needs_note].
const NEED_HINTS := {"text": "text", "audio": "a sound or a voice", "reading": "a voice",
	"picture": "a Format", "places": "a Format", "moments": "a sound or a voice"}


## The needs [param key] brings that nothing in [param attached] provides, as a sentence for the "+"
## menu ("Needs a Format - attach it first."), or "" when everything it needs is there.
static func needs_note(key: String, attached: Array) -> String:
	var have: Array = []
	for c: Variant in with_required(attached + [key]):
		have.append_array((REGISTRY[c] as Dictionary)["provides"])
	var hints := PackedStringArray()
	for c: Variant in with_required([key]):
		for n: Variant in (REGISTRY[c] as Dictionary)["needs"]:
			var h := String(NEED_HINTS.get(n, n))
			if not have.has(n) and not hints.has(h):
				hints.append(h)
	if hints.is_empty():
		return ""
	return "Needs %s - attach %s first." % [" and ".join(hints), "it" if hints.size() == 1 else "them"]
