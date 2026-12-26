extends RefCounted
class_name PropMakes

## PropMakes - the parts a scene gives a prop to play (a role: the desk's mug, its terminal, a phone), and the make chosen to play
## one, built (next/library.md). What a role does is the scene's - a mug is lifted to the mouth, a terminal shows its program on
## its screen - and any make of it is built in the role's frame so that holds: its foot on y = 0, centered, its front toward +z,
## its height within the role's ([method made]). A scene works a make through its rig ([PropRig]: its faces, lights and named
## parts), never by its shapes.
##
## A role's own make is a prop shipped with the app (`own`, a `.prop.json` in data/props/ as Export writes one), the scene's own
## (neither: the desk, its top drawn from its properties, data/forms/desk.json), or none (`designed`: an agent designs each make,
## [RoleDesign]); MANY PROPS MAY PLAY ONE ROLE - any kept prop that fits it. A choice is `{}` (the role's own), `{shipped}` (one
## of the everyday things shipped for any scene, [method common]), `{kept}` (a prop kept in the library by that name,
## [ThingLibrary]) or `{aside: true}` (taken off: a scene that lets the role go sets nothing out for it, and its picture is its
## own make's). A make missing what the scene works (`faces`, `needs`: [method missing]) cannot play the role: the role's own
## plays it. The Dex offers makes ([MakeShelf]); the scene keeps the choice in its note. A prop refined is chosen again through
## [method choose_kept], the one operation every scene's Props card uses: the version used checked against the role, read once.

## What a book's make has, written lying open ([constant BOOK_FOLDS]): its boards and blocks boxes, its cover's faces on its front
## board. A `spine` part (a strip between the boards' edges, hidden while it lies open) is stood across its back when it lies
## closed.
const BOOK_NEEDS := {"part front board": "the front cover, a box lying open flat left of the spine (-x), its outside down",
	"part back board": "the back cover, a box lying flat right of the spine (+x), the spine its left edge",
	"part block left": "the block of pages read, a box lying on the front board", "part block right":
		"the block of pages still to read, a box lying on the back board",
	"face title": "where the book's title is set: on the outside of the front board, facing down (-y) and reading toward its far edge (-z), as wide as the title may run",
	"face author": "where its author is set: on the outside of the front board below the title, facing down (-y) and reading toward its far edge (-z)"}
## ...and what of it folds as it is laid closed ([Folded]).
const BOOK_FOLDS := {"stays": "back board", "turns": "front board", "fills": ["block left", "block right"], "spine": "spine"}
## What a book's designer may make of its cover ([constant ROLES] `design`).
const BOOK_DESIGN := "THE COVER IS YOURS TO DESIGN. The book writes its own title and author on those faces, in each face's LETTERING: choose a typeface that suits the book, how large it stands on its face (`fill`, `lines`), its ink or a `foil` (gilt stamping in a polished metal of the thing's, blind embossing in the cover's own material, `raised`), a `rim`. Each face's `text` is a stand-in that shows the lettering (Title, Author). Optional faces, placed the same way: `subtitle`, a smaller line under the title; `cover`, where a painted cover's picture is laid on a plate exactly the face's size (any size on the board - a small panel, a square, the whole board); with no `cover` face the plate is a square between the title and the author. The boards may be any material - cloth, leather, paper over board - with an ornament, a texture, and thin parts laid on their outside: rules, corner pieces, bands across the spine."
## A book's cover words on a kept make whose faces say nothing of their lettering ([constant ROLES] `lettering`): gilt on its
## cloth, or a marker's on a label.
const GILT_WORDS := {"title": {"text": "Title", "hand": "garamond", "weight": 600, "lines": 2, "ink": "#e0bd70"},
	"author": {"text": "Author", "hand": "garamond", "fill": 0.6, "ink": "#e0bd70"}}
const LABEL_WORDS := {"title": {"text": "Title", "hand": "marker", "ink": "#1c1c1c"},
	"author": {"text": "Author", "hand": "marker", "ink": "#1c1c1c"}}

## The roles: `own` the prop it is shipped as, or `designed` (none: each make an agent's); `find` the words the Dex is first
## filtered by when one is chosen; `tall` its height (cm, least and most) - a make outside it is scaled into it, so what the scene
## does with it still fits; `faces` what the scene shows on it, by name; `feeds` what the scene feeds it, by name, its parts
## following each as their `runs` say ([Motions] `follow`); `needs` what else the scene works on a make, each `face NAME`, `part
## NAME` or `point NAME` -> what it is (a designer is told it, [RoleDesign]); `design` what of it is the designer's to make, told
## beside them; `lettering` how the scene's words are set on a kept make's face that says nothing of its own, by the face's name
## ([method spec]); `folds` how a make written lying open is laid shut ([constant Folded.ROW]); `unit` what a centimeter of one
## designed for it truly is, in meters ([member ThingLibrary.LIFE] where it does not say).
##
## A BOOK IS ONE MAKE: the open book (`bound_book`) and a desk's closed books (`books`) need the same parts ([constant
## BOOK_NEEDS]), so whatever plays one plays the other - written open, laid closed as its `folds` says.
const ROLES := {
	"desk": {"label": "The desk",
		"blurb": "The desk everything stands on: its top the working surface the pad, an open book and the desk's things lie on, and what holds it up below.",
		"find": "desk", "tall": [60.0, 120.0], "faces": [], "feeds": {},
		"needs": {"part top": "the working surface: one flat, level part whose upper face is where the pad, an open book and the desk's things lie, at least 100 cm wide (x) and 60 cm deep (z), the writer at its front edge (+z); nothing stands on it"}},
	"desk_base": {"label": "The desk's base", "blurb": "What holds the desk up: pedestals of drawers, or legs.",
		"own": "res://data/props/desk_base.prop.json", "find": "desk base", "tall": [40.0, 110.0], "faces": [], "feeds": {}},
	"mug": {"label": "The mug", "blurb": "A mug drunk from: lifted to the mouth and set down again in its ring of old coffee.",
		"own": "res://data/props/mug.prop.json", "find": "mug", "tall": [7.0, 13.0], "faces": [], "feeds": {}},
	"pencil_cup": {"label": "The cup of pencils", "blurb": "A cup holding a few pencils, standing on the desk.",
		"own": "res://data/props/pencil_cup.prop.json", "find": "cup", "tall": [8.0, 22.0], "faces": [], "feeds": {}},
	"pencil": {"label": "The pencil", "blurb": "A hexagonal pencil lying down, sharpened, an eraser in a metal band at its end.",
		"own": "res://data/props/pencil.prop.json", "find": "pencil", "tall": [0.5, 2.5], "faces": [], "feeds": {}},
	"legal_pad": {"label": "The legal pad",
		"blurb": "The pad a table's pen writes on: loose sheets, each written in turn and drawn off it.",
		"own": "res://data/props/legal_pad.prop.json", "find": "pad", "tall": [0.2, 3.0], "faces": [], "feeds": {},
		"needs": {"part sheet 10": "the top sheet, loose on a free joint, the first written on",
			"part sheet 9": "the sheet under it, loose on a free joint", "part sheet 8": "the next, loose on a free joint",
			"part sheet 7": "the next, loose on a free joint", "part sheet 6": "the next, loose on a free joint",
			"part sheet 5": "the next, loose on a free joint", "part sheet 4": "the next, loose on a free joint",
			"part sheet 3": "the next, loose on a free joint", "part sheet 2": "the next, loose on a free joint",
			"part sheet 1": "the bottom sheet, loose on a free joint, the last written on"}},
	"pen": {"label": "The pen", "blurb": "The pen a table writes and points with, held by its grip, its nib on the page.",
		"own": "res://data/props/pen.prop.json", "find": "pen", "tall": [0.5, 3.0], "faces": [], "feeds": {},
		"needs": {"point tip": "the nib's point, where the ink goes down", "point grip": "where the fingers hold it"}},
	"bound_book": {"label": "The bound book",
		"blurb": "A clothbound book lying open, its leaves turned as it is read: the cover's cloth one color a session, its title in gilt. The same make lies closed among a desk's books.",
		"own": "res://data/props/bound_book.prop.json", "find": "book", "tall": [0.5, 8.0], "faces": ["title", "author"],
		"lettering": GILT_WORDS, "design": BOOK_DESIGN, "folds": BOOK_FOLDS, "feeds": {}, "needs": BOOK_NEEDS},
	"composition_book": {"label": "The composition book",
		"blurb": "A composition book lying open, written in as it is read: marbled boards, its spine taped, its name on a paper label.",
		"own": "res://data/props/composition_book.prop.json", "find": "notebook", "tall": [0.5, 8.0],
		"faces": ["title", "author"], "lettering": LABEL_WORDS, "design": BOOK_DESIGN, "folds": BOOK_FOLDS, "feeds": {},
		"needs": {"part front board": "the front cover, lying open flat left of the spine (-x), its outside down",
			"part back board": "the back cover, lying flat right of the spine (+x), the spine its left edge",
			"part block left": "the block of pages written, lying on the front board", "part block right":
				"the block of pages still blank, lying on the back board",
			"face title": "where the notebook's name is written: on its label on the outside of the front board, facing down (-y) and reading toward its far edge (-z), as wide as the name may run",
			"face author": "where its author is written: on the label below the name, facing down (-y) and reading toward its far edge (-z)"}},
	"eraser": {"label": "The eraser", "blurb": "A block eraser, its edges worn round.",
		"own": "res://data/props/eraser.prop.json", "find": "eraser", "tall": [0.6, 4.0], "faces": [], "feeds": {}},
	"books": {"label": "The books",
		"blurb": "One to three books lying closed in a stack, each a little askew: a book's make, the open book's too, each its own size, cloth and title.",
		"own": "res://data/props/bound_book.prop.json", "find": "book", "tall": [0.5, 8.0], "faces": ["title", "author"],
		"lettering": GILT_WORDS, "design": BOOK_DESIGN, "folds": BOOK_FOLDS, "feeds": {}, "needs": BOOK_NEEDS},
	"clips": {"label": "The paper clips", "blurb": "A few bent-wire clips lying loose.",
		"own": "res://data/props/clips.prop.json", "find": "clip", "tall": [0.1, 2.0], "faces": [], "feeds": {}},
	"cards": {"label": "The index cards", "blurb": "A stack of index cards or a pad of sticky notes.",
		"own": "res://data/props/cards.prop.json", "find": "card", "tall": [0.2, 4.0], "faces": [], "feeds": {}},
	"ruler": {"label": "The ruler", "blurb": "A straight ruler of wood or steel.",
		"own": "res://data/props/ruler.prop.json", "find": "ruler", "tall": [0.1, 2.0], "faces": [], "feeds": {}},
	"cactus": {"label": "The cactus", "blurb": "A small ribbed cactus in a clay pot.",
		"own": "res://data/props/cactus.prop.json", "find": "cactus", "tall": [5.0, 30.0], "faces": [], "feeds": {}},
	"taper": {"label": "The candle",
		"blurb": "A taper burning in a candlestick of brass, pewter, glazed clay or turned wood, its wax dripping.",
		"own": "res://data/props/taper.prop.json", "find": "candle", "tall": [12.0, 45.0], "faces": [], "feeds": {}},
	"pillar": {"label": "The pillar candle", "blurb": "A thick candle burning on a small dish, one wick or a few.",
		"own": "res://data/props/pillar.prop.json", "find": "candle", "tall": [5.0, 22.0], "faces": [], "feeds": {}},
	"tealights": {"label": "The tea lights", "blurb": "Two or three tea lights burning in their tins on a saucer.",
		"own": "res://data/props/tealights.prop.json", "find": "tea light", "tall": [1.0, 6.0], "faces": [], "feeds": {}},
	"dog_tag": {"label": "The dog tag", "blurb": "A flat, polished steel tag cut in the shape of a dog's bone, a V of two straight struts at the middle of its edge cast with it and a long fine chain through it - dropped beside it in a heap, its clasp along it.",
		"own": "res://data/props/dog_tag.prop.json", "find": "tag", "tall": [0.2, 4.0], "faces": [], "feeds": {}},
	"terminal": {"label": "The terminal", "blurb": "A computer whose screen shows the council's program.",
		"own": "res://data/props/terminal.prop.json", "find": "computer", "tall": [30.0, 60.0], "faces": ["screen"],
		"feeds": {"lit": "how much of the screen is lit, 0 dark to 1 a panel full of text"}},
	"keyboard": {"label": "The keyboard", "blurb": "The keyboard typed at, before the terminal, its cable coiled into the case.",
		"own": "res://data/props/keyboard.prop.json", "find": "keyboard", "tall": [1.5, 6.0], "faces": [], "feeds": {}},
	"phone": {"label": "A phone",
		"blurb": "Each of the desk's phones: lifted to the ear, opened, rung, read; its name on its tape.",
		"own": "res://data/props/phone.prop.json", "find": "phone", "tall": [1.5, 4.0], "faces": ["inner", "outer", "tape"],
		"feeds": {"open": "how open its lid is, 0 shut to 1 open"}},
	"radar": {"label": "The radar", "blurb": "The round scope its sweep and blips are drawn on, and its gain knob.",
		"own": "res://data/props/radar.prop.json", "find": "radar", "tall": [18.0, 45.0], "faces": ["scope"],
		"feeds": {"gain": "the gain the script turns it to, one to ten"}},
	"receiver": {"label": "The receiver",
		"blurb": "The shortwave receiver: its dial at the frequency, the needle swinging with the static, the scope's trace.",
		"own": "res://data/props/receiver.prop.json", "find": "radio", "tall": [18.0, 45.0], "faces": ["dial", "scope"],
		"feeds": {"signal": "how strong what it hears is, 0 to 1"}},
	"sdr": {"label": "The SDR screen", "blurb": "The little modern screen standing on the receiver: the band's spectrum and waterfall, a voice coming in on it bright in the noise.",
		"own": "res://data/props/sdr.prop.json", "find": "screen", "tall": [6.0, 16.0], "faces": ["screen"], "feeds": {}},
	"printer": {"label": "The printer",
		"blurb": "The printer whose paper feeds off the desk's end, its head running across as it prints.",
		"own": "res://data/props/printer.prop.json", "find": "printer", "tall": [8.0, 25.0], "faces": [],
		"feeds": {"head": "where the head is across its rail, -0.5 to 0.5"}},
	"feed": {"label": "The security monitor", "blurb": "The little monitor the security cameras' pictures play on.",
		"own": "res://data/props/security_monitor.prop.json", "find": "monitor", "tall": [12.0, 35.0], "faces": ["screen"],
		"feeds": {"glow": "how brightly its picture lights the desk"}},
	"satellite": {"label": "The satellite's monitor",
		"blurb": "The flat monitor on its arm, the view straight down from orbit on it.",
		"own": "res://data/props/flat_monitor.prop.json", "find": "monitor", "tall": [12.0, 35.0], "faces": ["screen"],
		"feeds": {"glow": "how brightly its picture lights the desk"}},
	"monitor_arm": {"label": "The monitor's arm",
		"blurb": "The jointed arm the flat monitor is held on, clamped to the desk's back edge.",
		"own": "res://data/props/monitor_arm.prop.json", "find": "monitor arm", "tall": [20.0, 60.0], "faces": [],
		"feeds": {"collar": "how high its collar stands on the post (cm)",
			"swivel": "how far it is turned about the post (degrees)",
			"upper": "how far its first beam is raised", "twist": "how far the second beam leans over to a side",
			"fore": "how far it folds at the elbow", "pan": "how far its plate is turned to a side",
				"tilt": "how far its plate is tipped up"},
		"needs": {"point foot": "where it grips the desk's top, at the back edge", "point head": "the end of its second beam",
			"point plate": "where its plate meets the monitor's back"}},
	"patch_panel": {"label": "The patch panel", "blurb": "A low box the cords along a desk's back are plugged into.",
		"own": "res://data/props/patch_panel.prop.json", "find": "patch panel", "tall": [3.0, 12.0], "faces": [], "feeds": {}},
	"office_chair": {"label": "The chair", "blurb": "The empty chair the viewer sits in, seen only from behind it.",
		"own": "res://data/props/office_chair.prop.json", "find": "chair", "tall": [80.0, 130.0], "faces": [], "feeds": {}},
	"tv": {"label": "The television", "blurb": "The small television: a live picture of the desk, a clip, static.",
		"own": "res://data/props/tv.prop.json", "find": "television", "tall": [20.0, 58.0], "faces": ["screen"],
		"feeds": {"glow": "how brightly its picture lights the desk"}},
	"tv_stand": {"label": "The television's stand",
		"blurb": "What the television stands on, high enough to be seen over the radar.",
		"own": "res://data/props/tv_stand.prop.json", "find": "crate", "tall": [15.0, 35.0], "faces": [], "feeds": {}},
	"lamp": {"label": "The lamp", "blurb": "The desk lamp, its light on the keyboard, switched off by the script's lamp.",
		"own": "res://data/props/lamp.prop.json", "find": "lamp", "tall": [30.0, 60.0], "faces": [],
		"feeds": {"lit": "how much of its light is on, 0 to 1"}},
	"switch": {"label": "The switch box", "blurb": "The switch thrown to GOOD or BAD.",
		"own": "res://data/props/switch.prop.json", "find": "switch", "tall": [5.0, 15.0], "faces": [],
		"feeds": {"side": "which way it is thrown, -1 GOOD to 1 BAD"}},
	"handbook": {"label": "The handbook", "blurb": "The fat binder labeled HANDBOOK.",
		"own": "res://data/props/handbook.prop.json", "find": "binder", "tall": [3.0, 12.0], "faces": [], "feeds": {}},
	"stamp": {"label": "The rubber stamp", "blurb": "A rubber stamp beside its pad.",
		"own": "res://data/props/stamp.prop.json", "find": "stamp", "tall": [3.0, 12.0], "faces": [], "feeds": {}},
	"tracker": {"label": "The GPS tracker", "blurb": "A small tracker, its light blinking.",
		"own": "res://data/props/tracker.prop.json", "find": "tracker", "tall": [1.0, 5.0], "faces": [], "feeds": {}},
	"chart": {"label": "The chart", "blurb": "The chart of the council's hours, taped down.",
		"own": "res://data/props/chart.prop.json", "find": "chart", "tall": [0.05, 2.0], "faces": ["chart"], "feeds": {}},
	"clock": {"label": "The flip clock", "blurb": "The clock whose cards turn over to the hour the script tells.",
		"own": "res://data/props/clock.prop.json", "find": "clock", "tall": [4.0, 15.0], "faces": ["cards"], "feeds": {}},
	"tablet": {"label": "The tablet", "blurb": "The tablet picked up and read, its pages on its screen.",
		"own": "res://data/props/tablet.prop.json", "find": "tablet", "tall": [0.5, 3.0], "faces": ["screen"], "feeds": {}},
	"camera": {"label": "The camera", "blurb": "A camera looking back at the viewer, its flip screen turned toward them showing what it sees; tapped, it sways.",
		"designed": true, "find": "camera", "tall": [6.0, 30.0], "faces": ["screen"], "feeds": {},
		"needs": {"face screen": "its flip screen, out at its side and turned to face its front (+z) as a selfie screen is",
			"point lens": "the middle of the front of its lens, which faces its front (+z)",
			"point body": "the top of its body, where a fingertip taps it"}},
	"tripod": {"label": "The tripod", "blurb": "The floor tripod the camera stands on.",
		"designed": true, "find": "tripod", "tall": [90.0, 180.0], "faces": [], "feeds": {},
		"needs": {"point top": "the middle of the plate on its head, where the camera stands"}},
	"ring_light": {"label": "The ring light", "blurb": "A ring of light behind the camera, lighting what it sees.",
		"designed": true, "find": "light", "tall": [100.0, 200.0], "faces": [], "feeds": {},
		"needs": {"point middle": "the middle of the ring, where the camera's lens looks through it",
			"part ring": "the ring's face, glowing: a flat ring (a `ring` with a `width`) upright and facing its front (+z), its diffuser white and lit (`lit` 1, never hidden inside another part), with a `light` that shines toward its front"}},
	"microphone": {"label": "The microphone",
		"blurb": "A big microphone in a fluffy windscreen, its fur pressed, rubbed and brushed, its body tapped.",
		"designed": true, "find": "microphone", "tall": [20.0, 60.0], "faces": [], "feeds": {},
		"needs": {"part windscreen": "a fluffy windscreen as big as a head over its whole head: one round part carrying `fur`",
			"point capsule": "the top of the windscreen, over the capsule inside it",
				"point body": "the front of its metal body, where it is tapped"}},
	"block": {"label": "The wooden block", "blurb": "One of two blocks of hardwood, scraped and knocked together.",
		"designed": true, "find": "block", "tall": [1.0, 10.0], "faces": [], "feeds": {},
		"needs": {"point face": "the middle of its top face, the face scraped against the other block"}},
	"brush": {"label": "The powder brush", "blurb": "A big, soft brush swept over the windscreen and the lens.",
		"designed": true, "find": "brush", "tall": [10.0, 35.0], "faces": [], "feeds": {},
		"needs": {"point tip": "the tip of its bristles (`tuft` parts, whose hairs bend as it sweeps), straight up its length",
			"point grip": "where a hand holds its handle"}},
	"piece": {"label": "The piece", "blurb": "A thing the hands bring out from beside the chair to show and work - a glass, a jar, a shell: whatever the episode asks for, in its own words, standing upright on its base as it is held. A liquid in it is a `liquid` material part whose flat top part sloshes (`move` `slosh`). Not on the set until someone describes it.",
		"designed": true, "find": "piece", "tall": [3.0, 40.0], "faces": [], "feeds": {}, "needs": {}},
	"dressing": {"label": "A thing in the room", "blurb": "Something that dresses the room the set stands in - a string of lights round a window, a plant, a poster, a lamp, a shelf - whatever the episode asks for, in its own words: nothing works it, and it stands on the floor or a thing there, or hangs on a wall or from the ceiling, where it is placed. A string of lights is a `strand` laid `hang` with `bulbs`. Not on the set until someone describes it.",
		"designed": true, "find": "dressing", "tall": [3.0, 260.0], "faces": [], "feeds": {}, "needs": {}},
	"member": {"label": "A thing of the place", "blurb": "One kind of thing a whole place is built of, many times over - a tower, a cottage, a length of wall, a fence, a tree, a light - whatever the episode asks for, in its own words. It is drawn hundreds or thousands of times, each copy sized, turned and colored its own way, and seen both from far above and from the street, a few steps off. ITS SHAPE: read by its outline and its proportions, built as such a thing is - a house has its walls, its roof with eaves, a chimney, a door, a few windows, a wing or a jutting floor - of 3 to 20 parts and few triangles (boxes, blocks, turned shapes of few sides, `round` 0), no part thinner than a fiftieth of it. Made upright on its base, the middle of its footprint at its middle, its front toward +z; a thing laid in a line (a wall, a fence, a hedge) runs front to back along z, its ends flat so the next meets it. Its size is only its proportions, since each copy is stretched to the width, depth and height it is given: make it a centimeter to the meter, a cottage about 10 cm long, a castle 40. ITS MATERIALS are named for the part they cover, in one plain word each - wall, base, roof, trim, door, window, chimney, trunk, leaves, wood, stone - because the place colors each part by that name: the wall of every copy its own color, the roof another. Every part it colors is made WHITE or nearly, so the color comes through; a part it does not (a door, a lit window) in its own. Each wears the texture of what it is made of - rubble or ashlar on stone, bricks, timbered or boards on a wall, thatch, shingles or pantiles on a roof, crumbled on leaves - with `texture_size` the real stone or tile at the thing's own scale (a fieldstone 0.5 to 0.9, a shingle 0.4, a framed panel 1.6), a `color2` darker than the stone for its joints, and a little `weather` (0.2 to 0.5) on what stands out in the rain. A window lit from inside is a thin pane that shines of its own. The plan's words for it say all of this: what it is and its shape, what each part is made of, and the names of the parts the place colors. Not in the place until someone describes it.",
		"designed": true, "unit": 1.0, "find": "city", "tall": [0.5, 300.0], "faces": [], "feeds": {}, "needs": {}},
	"creature": {"label": "A creature of the place", "blurb": "A living thing that moves about the place by itself - a fish, a school of fish, a ray, a turtle, a jellyfish, a bird, a bat, a beetle - whatever the episode asks for, in its own words. EVERY LIVING THING THAT SWIMS, FLIES OR WALKS ABOUT IS ONE OF THESE, never a thing of the place: it is not laid out with the place but flown through it as a small agent, alone or many together as a school or a flock, each kind of its own designed once. ITS SHAPE: one of it, read by its outline from any side - a fish its body, its fins and its tail, a ray its wings and its tail - of 3 to 14 parts and few triangles, no part thinner than a fiftieth of it. Made as it goes, its belly down, its head toward +z and the middle of its body at the middle; how large it is is said where it is flown, so make it a centimeter to the meter, a fish about 8 cm long. ITS MATERIALS are its own colors, each part named for what it is - body, belly, fin, tail, shell, eye - in the colors and patterns it has in life; what glows of its own (a jellyfish's bell, a lantern fish's lure) shines. The plan's words for it say what it is, its shape and its colors, and how it moves about: alone or how many together, where it goes and how often it is seen.",
		"designed": true, "unit": 1.0, "find": "creature", "tall": [0.5, 300.0], "faces": [], "feeds": {}, "needs": {}},
	"desk_thing": {"label": "A thing on the desk", "blurb": "Something that stands or lies on the desk beside what is read or written there - a candle, a small figure, a framed card, a cup, a box, a little lamp - whatever the episode asks for, in its own words: nothing works it, and it rests on the desk top where it is placed. Small enough to keep beside an open book: no more than 18 cm across, and at most 40 cm tall. Not on the set until someone describes it.",
		"designed": true, "find": "desk thing", "tall": [2.0, 40.0], "faces": [], "feeds": {}, "needs": {}},
	"backdrop": {"label": "The green screen", "blurb": "A green cloth backdrop on its stands behind the viewer's chair: the camera's flip screen shows it behind nobody.",
		"designed": true, "find": "backdrop", "tall": [180.0, 300.0], "faces": [], "feeds": {},
		"needs": {"part cloth": "the cloth, chroma-key green and matte, hung wide (at least two meters across) and flat enough to key, facing its front (+z)"}},
	"room": {"label": "The room", "blurb": "The room the studio stands in: four plain walls, a door, a few windows, a floor and a ceiling and nothing else - so dark that only its shape shows.",
		"designed": true, "find": "room", "tall": [240.0, 280.0], "faces": [], "feeds": {},
		"needs": {"part floor": "the floor, its top at height 0 under the whole room, the room's middle over the origin: about 360 cm wide (x) and 380 cm deep (z), four walls standing on its edges and a ceiling over them, each wall, the floor and the ceiling built of panels no more than 300 cm long; one plain door in a wall and two or three plain windows, a faint night outside them; every surface matte and nearly black, nothing on the walls and nothing in the room"}},
}

static var _owns := {}           # a role's `own` path -> its prop as read ([method own_of])
static var _owns_lock := Mutex.new()


## Role [param role]'s make for [param choice], built ([method Props.build]'s answer, meters: its foot on y = 0, centered, its
## front toward +z) and fitted to the role; [param seed] the scene's own number for it. {} where nothing can be built. Touches no
## tree: a scene builds on a worker. Built once and copied after ([PropBuilds]), so a set stood again costs no building.
static func made(role: String, choice: Dictionary, seed: int, told := {}) -> Dictionary:
	var row: Dictionary = ROLES.get(role, {})
	var e := _kept_of(choice)
	var kept := not e.is_empty() and fits(role, e["thing"])
	var sp := spec(role, choice, seed, told)
	if sp.is_empty():
		return {}
	var safe := Props.sanitize({"things": [sp["thing"]], "materials": sp["materials"]}, ["#888888"])
	if (safe["things"] as Array).is_empty():
		return {}
	var t: Dictionary = (safe["things"] as Array)[0]
	var mats: Dictionary = safe["materials"]
	var at := hash([seed, "made", String(choice["kept"]) if kept else role])
	var tall: Array = row.get("tall", [])
	return PropBuilds.built(PropBuilds.key_of([t, mats, at, kept, tall]), func() -> Dictionary:
		var b := Props.build(t, mats, at)
		# what is in it is a liquid wherever it is carried ([PropLiquids])
		PropLiquids.of(b, mats)
		# a kept make is fitted to the role; the role's own is built at its own size
		return fitted(b, float(t.get("scale", 1.0)), tall) if kept else b)


## Built thing [param b] at its own scale [param own], made [param tall] tall where it is not (cm, least and most): its node,
## size, foot and outline scaled as one. Its wicks are its node's own (whoever lights them places each through the node), so
## the node's scale carries them and its flames with it.
static func fitted(b: Dictionary, own: float, tall: Array) -> Dictionary:
	if not (b.get("node") is Node3D):
		return b
	var size: AABB = b["size"]
	var k := own
	var h := size.size.y * own * 100.0
	if tall.size() == 2 and h > 0.0:
		k *= clampf(h, float(tall[0]), float(tall[1])) / h
	if is_equal_approx(k, 1.0):
		return b
	var out := b.duplicate()
	(b["node"] as Node3D).scale *= k
	out["size"] = AABB(size.position * k, size.size * k)
	for key: Variant in ["foot", "outline"]:
		if b.get(key) is PackedVector2Array:
			var scaled := PackedVector2Array()
			for p in (b[key] as PackedVector2Array):
				scaled.append(p * k)
			out[key] = scaled
	out["sized"] = k
	return out


## Role [param role]'s make for [param choice] as written before it is built: `{thing, materials}` - the spec its picture and its
## 3D view are made from - or {} where there is none. A kept make that cannot play the role ([method fits]) is the role's own,
## told [param told] where it takes properties ([PropTakes]).
static func spec(role: String, choice: Dictionary, seed: int, told := {}) -> Dictionary:
	var row: Dictionary = ROLES.get(role, {})
	# (asked at every refresh of a row: only what plays is copied, never its versions)
	var e := _kept_of(choice) if not choice.has("shipped") else shipped(COMMON.path_join(String(choice["shipped"]) + PROP_FILE))
	if not e.is_empty() and fits(role, e["thing"]):
		return {"thing": lettered(role, e["thing"]), "materials": (e["materials"] as Dictionary).duplicate(true)}
	if row.has("own"):
		var o := own_of(role, told)
		return {"thing": o["thing"], "materials": o["materials"]} if not o.is_empty() else {}
	return {}



## Whether role [param role] has a make for [param choice]: [method spec] is not empty, with nothing copied - asked of every
## thing of a set at each look of its card.
static func plays(role: String, choice: Dictionary) -> bool:
	var e := _kept_of(choice) if not choice.has("shipped") else shipped(COMMON.path_join(String(choice["shipped"]) + PROP_FILE))
	return not e.is_empty() and fits(role, e["thing"]) \
		or (ROLES.get(role, {}) as Dictionary).has("own") and not own_of(role).is_empty()


## What kept choice [param choice] plays, only to be read: the draft it carries ([method drafting]), else the entry its name finds
## as held; {} for none.
static func _kept_of(choice: Dictionary) -> Dictionary:
	if not choice.has("kept"):
		return {}
	if choice.get("draft") is Dictionary:
		return choice["draft"]
	var e := ThingLibrary.held(String(choice["kept"]))
	return e if not e.is_empty() else ThingLibrary.read(String(choice["kept"]))


## Makes [param makes] (`{key: choice}`) as they would be with draft [param draft] of a kept prop (`{name, thing, materials}`)
## used: a copy where [param key], and every other key the same prop plays, plays the draft. Only for a look at a set
## ([SceneLook]): a choice that carries a draft is never kept.
static func drafting(makes: Dictionary, key: String, draft: Dictionary) -> Dictionary:
	var out := makes.duplicate(true)
	var choice := {"kept": String(draft["name"]), "draft": {"thing": draft["thing"], "materials": draft["materials"]}}
	for k: Variant in out.keys() + [key]:
		var was: Dictionary = out.get(k, {}) if out.get(k) is Dictionary else {}
		if String(k) == key or String(was.get("kept", "")) == String(draft["name"]):
			# (what else it says, the words it was asked for in, stays)
			out[k] = was.merged(choice, true)
	return out


## Kept make [param thing] as [param role] plays it: a copy, each face the role letters (its row's `lettering`) that says nothing
## of its own lettering given the role's.
static func lettered(role: String, thing: Dictionary) -> Dictionary:
	var out := thing.duplicate(true)
	var row: Dictionary = ROLES.get(role, {})
	if row.get("lettering") is Dictionary and out.get("parts") is Array:
		_letter(out["parts"], row["lettering"])
	return out


## Each face among [param parts] (and their groups) that a role letters ([param lettering], by the face's name) and that says
## nothing of its own lettering - no hand, ink nor foil - given the role's, in place.
static func _letter(parts: Array, lettering: Dictionary) -> void:
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var d: Dictionary = p
		if d.get("parts") is Array:
			_letter(d["parts"], lettering)
		elif String(d.get("shape", "")) == "face" and lettering.has(String(d.get("name", ""))) \
				and not (d.has("hand") or d.has("ink") or d.has("foil")):
			d.merge(lettering[String(d["name"])] as Dictionary)


## [param sp] (`{thing, materials}`, as [method spec] answers) as its picture is asked for: `[hash, thing, materials]`, its hash
## "" where there is no thing. [param sp] is plain data as a file has it: a thing [method Props.sanitize] made is not made safe
## again.
static func written(sp: Dictionary) -> Array:
	var thing: Dictionary = sp.get("thing", {}) if sp.get("thing") is Dictionary else {}
	var mats: Dictionary = sp.get("materials", {}) if sp.get("materials") is Dictionary else {}
	return [ThingLibrary.hash_of(thing, mats) if not thing.is_empty() else "", thing, mats]


## The prop role [param role] is shipped as (its `own`), read and bounded once ([method ThingLibrary.sanitized]): `{name, line,
## thing, materials, hash}`, or {} where it has none.
static func own_of(role: String, told := {}) -> Dictionary:
	var path := String((ROLES.get(role, {}) as Dictionary).get("own", ""))
	return shipped(path, told) if not path.is_empty() else {}


## THE EVERYDAY THINGS shipped for any scene to stand (data/props/common/: a barrel, a stall, a flag on its pole), each a prop
## file of its own, of few triangles: its key (its file's name) -> its `line`, what it is in a few words. One too large or small
## to be drawn life size says what a centimeter of it is (`unit`, [method life_of]). A distribution copies one by its key ([method
## make_for]); any choice may name one (`{shipped}`).
static func common() -> Dictionary:
	_owns_lock.lock()
	if _common.is_empty():
		for f in DirAccess.get_files_at(COMMON):
			if f.ends_with(PROP_FILE):
				var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(COMMON.path_join(f)))
				if d is Dictionary:
					_common[f.trim_suffix(PROP_FILE)] = String((d as Dictionary).get("line", ""))
					_common_life[f.trim_suffix(PROP_FILE)] = float((d as Dictionary).get("unit", ThingLibrary.LIFE)) \
						/ ThingLibrary.LIFE
	var out := _common
	_owns_lock.unlock()
	return out


## How many times its drawn size everyday thing [param key] is in life: 1 for one drawn life size.
static func life_of(key: String) -> float:
	common()
	return float(_common_life.get(key, 1.0))


const COMMON := "res://data/props/common"
const PROP_FILE := ".prop.json"
static var _common := {}
static var _solids := {}          # a file -> its solid ([method solid_of])
static var _common_life := {}


## The prop in file [param path] (a `.prop.json` of data/props/), as [method own_of] hands a role's.
static func shipped(path: String, told := {}) -> Dictionary:
	_owns_lock.lock()
	if not _owns.has(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		# (one that takes properties is kept as written, made safe once it is told them)
		_owns[path] = (d if (d as Dictionary).has("takes") else ThingLibrary.sanitized(d)) if d is Dictionary else {}
		ThingLibrary.hear_unit(_owns[path])
	var e: Dictionary = (_owns[path] as Dictionary).duplicate(true)
	_owns_lock.unlock()
	return ThingLibrary.sanitized(PropTakes.written(e, told)) if e.has("takes") else e


## Everyday thing [param thing] ([method common]) as a card shows it: [method written] of it, worked out once and only to be read.
## Hashing one takes milliseconds and a place copies dozens: [method PlacedRows.file_in]'s worker has them ready before a card
## asks. For any thread.
static func shipped_written(thing: String) -> Array:
	_owns_lock.lock()
	var had: Array = _written.get(thing, [])
	_owns_lock.unlock()
	if not had.is_empty():
		return had
	var out := written(spec("member", {"shipped": thing}, 1))
	_owns_lock.lock()
	_written[thing] = out
	_owns_lock.unlock()
	return out


static var _written := {}         # an everyday thing -> [hash, thing, materials]


## The prop in file [param path] told [param told] ([method shipped]), made safe to build ([method Props.build]): `{thing,
## materials}`, {} for none.
static func to_build(path: String, told := {}) -> Dictionary:
	var e := shipped(path, told)
	var safe := Props.sanitize({"things": [e["thing"]], "materials": e["materials"]}, ["#888888"]) if not e.is_empty() \
		else {"things": []}
	return {"thing": (safe["things"] as Array)[0], "materials": safe["materials"]} if not (safe["things"] as Array).is_empty() \
		else {}


## The solid the prop in file [param path] is ([method shipped]): the first part of shape `solid` in it, made safe. Read
## once, and only to be read; null where it has none.
static func solid_of(path: String) -> PropPart:
	_owns_lock.lock()
	var had: PropPart = _solids.get(path)
	_owns_lock.unlock()
	if had != null:
		return had
	var e := shipped(path)
	var safe := Props.sanitize({"things": [e.get("thing", {})], "materials": e.get("materials", {})}, [])
	var out: PropPart = null
	for p in PropPart.list((safe["things"][0] as Dictionary)["parts"] if not (safe["things"] as Array).is_empty() else []):
		if p.shape == "solid" and out == null:
			out = p
	_owns_lock.lock()
	_solids[path] = out
	_owns_lock.unlock()
	return out


## Whether [param thing] (as written) can play role [param role]: it has every face the scene shows something on, and all else the
## role `needs` ([method missing]).
static func fits(role: String, thing: Dictionary) -> bool:
	return missing(role, thing).is_empty()


## What role [param role] works on a make that [param thing] (as written) lacks, each as a `needs` key names it: a face the scene
## shows something on (`face screen`, its `faces`) and all else it `needs` (`point lens`); a `part` that must carry fur (its words
## say `fur`) without it counts as missing - and, [param strict] (a make designed or refined for the role), one whose words name a
## `light` with none in it, or say it glows with nothing in it lit.
static func missing(role: String, thing: Dictionary, strict := false) -> PackedStringArray:
	var out := PackedStringArray()
	var parts: Array = thing.get("parts", []) if thing.get("parts") is Array else []
	var row: Dictionary = ROLES.get(role, {})
	var needs: Dictionary = row.get("needs", {})
	var has := faces_of(parts)
	for f: Variant in row.get("faces", []):
		if not has.has(String(f)):
			out.append("face " + String(f))
	for k: Variant in needs:
		if out.has(String(k)):
			continue
		var kind := String(k).get_slice(" ", 0)
		var nm := String(k).substr(kind.length() + 1)
		var found := false
		match kind:
			"face":
				found = has.has(nm)
			"point":
				found = _has_point(parts, nm)
			"part":
				var part := _part_named(parts, nm)
				var words := String(needs[k])
				found = not part.is_empty() and (not words.contains("`fur`") or part.get("fur") is Dictionary)
				if found and strict and words.contains("`light`") and not _carries(part, "light"):
					out.append(String(k) + "'s light")
				if found and strict and words.contains("glowing") and not _glows(part):
					out.append(String(k) + " lit")
		if not found:
			out.append(String(k))
	return out


## Whether [param part] or a part in it carries [param key].
static func _carries(part: Dictionary, key: String) -> bool:
	if part.has(key):
		return true
	for q: Variant in (part.get("parts", []) if part.get("parts") is Array else []):
		if q is Dictionary and _carries(q, key):
			return true
	return false


## Whether [param part] or a part in it glows: lit, or starting lit.
static func _glows(part: Dictionary) -> bool:
	var lit: Variant = part.get("lit")
	if (lit is float or lit is int) and float(lit) > 0.0:
		return true
	var start: Variant = part.get("start")
	if start is Dictionary and float((start as Dictionary).get("glow", 0.0)) > 0.0:
		return true
	for q: Variant in (part.get("parts", []) if part.get("parts") is Array else []):
		if q is Dictionary and _glows(q):
			return true
	return false


## Whether one of [param parts] (or their groups') names point [param nm].
static func _has_point(parts: Array, nm: String) -> bool:
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		if (p as Dictionary).get("points") is Dictionary and ((p as Dictionary)["points"] as Dictionary).has(nm):
			return true
		if (p as Dictionary).get("parts") is Array and _has_point((p as Dictionary)["parts"], nm):
			return true
	return false


## The part of [param parts] (or their groups') named [param nm], {} for none.
static func _part_named(parts: Array, nm: String) -> Dictionary:
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		if String((p as Dictionary).get("name", "")) == nm:
			return p
		if (p as Dictionary).get("parts") is Array:
			var d := _part_named((p as Dictionary)["parts"], nm)
			if not d.is_empty():
				return d
	return {}


## The names of the faces among [param parts] and their groups, as written.
static func faces_of(parts: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var d: Dictionary = p
		if d.get("parts") is Array:
			out.append_array(faces_of(d["parts"]))
		elif String(d.get("shape", "")) == "face" and d.get("name") is String:
			out.append(String(d["name"]))
	return out


## What [param choice] plays as it stands now, as a key: a kept make by its name and the hash its file holds now (read as held,
## [method ThingLibrary.held]), so what is worked out from it once ([method PropSection.made_once]) is worked out again only once
## that file changes - a version used, a refine kept - and never at every refresh.
static func now_key(choice: Dictionary) -> String:
	if choice.has("shipped"):
		return "shipped:%s" % choice["shipped"]
	if not choice.has("kept"):
		return "own"
	var name := String(choice["kept"])
	var e := ThingLibrary.held(name)
	# ...a prop chosen by a former name, as read finds it
	return "kept:%s@%s" % [name, String((e if not e.is_empty() else ThingLibrary.read(name)).get("hash", ""))]


## What [param choice] is called, for role [param role]: the scene's own or the kept prop's name.
static func name_of(role: String, choice: Dictionary) -> String:
	var row: Dictionary = ROLES.get(role, {})
	var noun := String(row.get("label", role)).trim_prefix("The ").trim_prefix("A ")
	if choice.has("kept"):
		return String(choice["kept"])
	if bool(row.get("designed", false)):
		return "%s not designed yet" % noun
	return String(row.get("label", role))




## The role a set's thing keyed [param k] plays: [param k] itself where it is a role, else the role a numbered one of many is of
## (`dressing_2` plays `dressing`, [method SetPart.keys_of]), else [param k].
static func role_of_key(k: String) -> String:
	if ROLES.has(k):
		return k
	var cut := k.rfind("_")
	if cut > 0 and k.substr(cut + 1).is_valid_int() and ROLES.has(k.substr(0, cut)):
		return k.substr(0, cut)
	return k


## Whether [param choice] is one role [param role] can be handed ([method valid]).
static func valid_for(role: String, choice: Variant) -> bool:
	return ROLES.has(role) and valid(choice)


## [param choice] as a scene keeps it: a kept prop with its version used now (`v`, that version's hash), so another version used
## is another choice and the scene stands again with it; any other as it is. A kept choice already naming its version (one [method
## choose_kept] made, from the library as it read it) is kept as it is: the library is not read again.
static func chosen(choice: Dictionary) -> Dictionary:
	var c := choice.duplicate(true)
	if c.get("kept") is String and not (c.get("v") is String):
		var e := ThingLibrary.read(String(c["kept"]))
		c["v"] = String(e.get("hash", "")) if not e.is_empty() else ""
	return c


## [param makes] (`{role: choice}`) with role [param role] played by [param choice], as a scene keeps it ([method chosen]); {} its
## own.
static func played(makes: Dictionary, role: String, choice: Dictionary) -> Dictionary:
	var out := makes.duplicate(true)
	if choice.is_empty():
		out.erase(role)
	else:
		out[role] = chosen(choice)
	return out


## Role [param role] played by the prop kept as [param name] - refined, or another of its versions used - where the choice now is
## [param current]: `{choice, changed, why}`. `choice` the kept prop with its version used (as [method chosen] keeps it), or
## [param current] where the version used lacks what the role works (`why` then names it, from [method missing]: "the version used
## lacks face screen"); `changed` whether `choice` differs from [param current], so a scene keeps it only then. The library is
## read once. A role of "" is a thing no scene works through a role: whatever it is fits.
static func choose_kept(role: String, name: String, current: Dictionary) -> Dictionary:
	var e := ThingLibrary.read(name)
	if not e.is_empty() and not role.is_empty():
		var lacks := missing(role, e["thing"])
		if not lacks.is_empty():
			return {"choice": current, "changed": false, "why": "the version used lacks %s" % ", ".join(lacks)}
	var choice := {"kept": name, "v": String(e.get("hash", "")) if not e.is_empty() else ""}
	return {"choice": choice, "changed": choice != current, "why": ""}


## Every choice among [param rows]' `makes` (the Format card's, [PartRows]: each part's `{role or kind: choice}`) that names the
## prop kept as [param name] brought to the version used now ([method chosen]): a prop chosen or refined for one role is the same
## prop in every other it plays (an open book and a desk's books), each standing again with it.
static func follow(rows: PartRows, name: String) -> void:
	if rows == null or name.is_empty():
		return
	var parts: Dictionary = rows.capture().get("parts", {})
	for part: Variant in parts:
		var makes: Variant = (parts[part] as Dictionary).get("makes") if parts[part] is Dictionary else null
		if not (makes is Dictionary):
			continue
		var next: Dictionary = (makes as Dictionary).duplicate(true)
		var now := chosen({"kept": name})
		var moved := false
		for k: Variant in next:
			if next[k] is Dictionary and String((next[k] as Dictionary).get("kept", "")) == name and next[k] != now:
				next[k] = now
				moved = true
		if moved:
			rows.put(String(part), "makes", next)


## Whether [param choice] is one a role can be handed: none (its own), a kept prop by name, or taken off.
static func valid(choice: Variant) -> bool:
	if not (choice is Dictionary):
		return false
	var c: Dictionary = choice
	if c.is_empty():
		return true
	if c.has("aside"):
		return c.size() == 1 and c["aside"] == true
	if c.has("shipped"):
		return common().has(String(c["shipped"]))
	if c.has("kept"):
		return c["kept"] is String and not String(c["kept"]).strip_edges().is_empty()
	return false


## Where a make built as [param b] ([method Props.build]'s answer, fitted or not) has its working surface, its part named
## `top`: `{rect, y}` - the part's extent seen from above (x by z, meters) and the height of its upper face, in the frame the
## built node stands in. {} where it has no such part: what a make is worked on, a desk's.
static func surface_of(b: Dictionary) -> Dictionary:
	var root: Node3D = b.get("node")
	var box := AABB()
	var found := false
	for s: Variant in (b.get("solids", []) as Array):
		var solid: Dictionary = s
		# (a part's name is where making it safe keeps it: its `work`)
		var part: PropPart = solid["part"]
		if String(part.work.get("name", "")) != "top":
			continue
		var xf: Transform3D = solid["xform"]
		var n: Node = solid["holder"]
		while n != null:
			xf = (n as Node3D).transform * xf
			if n == root:
				break
			n = n.get_parent()
		var placed: AABB = xf * (solid["box"] as AABB)
		box = placed if not found else box.merge(placed)
		found = true
	if not found:
		return {}
	return {"rect": Rect2(box.position.x, box.position.z, box.size.x, box.size.z), "y": box.end.y}


static var _surfaces := {}       # a role and a make's now_key -> its surface_of
static var _surfaces_lock := Mutex.new()


## Where [param choice] (`{kept}`) has its working surface as [param role] builds it ([method surface_of]), built once for each
## version of it and held; {} where it cannot play the role.
static func surface_for(role: String, choice: Dictionary) -> Dictionary:
	var key := role + " " + now_key(choice)
	_surfaces_lock.lock()
	var got: Variant = _surfaces.get(key)
	_surfaces_lock.unlock()
	if got is Dictionary:
		return got
	var b := made(role, choice, 0) if choice.has("kept") else {}
	var surf := surface_of(b) if not b.is_empty() else {}
	if b.get("node") is Node:
		(b["node"] as Node).free()
	_surfaces_lock.lock()
	_surfaces[key] = surf
	_surfaces_lock.unlock()
	return surf


# --- what a plan adds -------------------------------------------------------------------------------

## The things a distribution may name, in the order the plan [param adds] them (`{thing, words}` each, those of role [param
## role]): each `{key, words}` under the key the set plays it by.
static func members_of(adds: Array, role := "member") -> Array:
	var out: Array = []
	for a: Variant in adds:
		if a is Dictionary and String((a as Dictionary).get("thing", "")) == role:
			var n := out.size() + 1
			out.append({"key": role if n == 1 else "%s_%d" % [role, n], "words": String((a as Dictionary).get("words", ""))})
	return out


## The members of the plan's [param adds] as their writer is told them (the distributor, the creatures'), a line each: its key
## and the plan's words.
static func members_told(adds: Variant, role := "member") -> String:
	var lines := PackedStringArray()
	for m: Dictionary in members_of(adds if adds is Array else [], role):
		lines.append("- `%s`: %s" % [String(m["key"]), String(m["words"])])
	return "\n".join(lines)


## The make playing member [param key] among the set's [param makes] (`{key: choice}`): the one brought for the plan's words for
## it ([param adds]) wherever it stands - a make carried from an episode before moves the keys the rest stand by - else its key's;
## else the everyday thing of that name ([method common]); {} for none.
static func make_for(key: String, makes: Dictionary, adds: Array, role := "member") -> Dictionary:
	for m: Dictionary in members_of(adds, role):
		if String(m["key"]) != key:
			continue
		for k: Variant in makes:
			var c: Variant = makes[k]
			if c is Dictionary and not (c as Dictionary).is_empty() and valid(c) \
				and String((c as Dictionary).get("asked", "")) == String(m["words"]):
				return c
	if makes.get(key) is Dictionary and not (makes[key] as Dictionary).is_empty() and valid(makes[key]):
		return makes[key]
	return {"shipped": key} if common().has(key) else {}


## Thing [param key] of the set built to be drawn as copies ([InstancedProps]): its make among [param makes] for a plan's
## [param adds], in role [param role], with [param seed] for what a make draws and [param salt] for what it is built as; {} where
## it is not made.
static func built_for(key: String, makes: Dictionary, adds: Array, role: String, seed: int, salt: String) -> Dictionary:
	if key.is_empty():
		return {}
	var choice := make_for(key, makes, adds, role)
	var sp := spec(role, choice, seed) if not choice.is_empty() else {}
	if sp.is_empty():
		return {}
	var safe := Props.sanitize({"things": [sp["thing"]], "materials": InstancedProps.drawable(sp["materials"])}, ["#ffffff"])
	if (safe["things"] as Array).is_empty():
		return {}
	return Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed, salt, key]), false, true)
