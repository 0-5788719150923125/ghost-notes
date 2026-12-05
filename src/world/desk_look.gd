extends RefCounted
class_name DeskLook

## DeskLook - what an episode's desk is made of and how it is lit, drawn from its seed ([DeskPart]): the pad's paper,
## rules and binding, the ink, the pen, the desk's top and a mat on it, the lamp, and a few things lying about.
##
## The top is built as the card table's is ([Tables]: boards with their grain and seams, stone, lacquer, leather or baize,
## the relief raked by the lamp), a mat may lie under the pad ([constant Tables.FABRICS]), and each thing on the desk is its
## role's prop, shipped in data/props ([PropMakes], [method _shipped]) and built as the card table's are ([Props]); a prop kept
## in the library may play it instead (`makes`). Every value is drawn from a range, each kind of choice from its own hash of the
## seed ([method _rng]), so adding a choice never moves the others. The books are a book's make, the open book's too, laid
## closed in a stack ([method stacked], [BookMake]): each its own size, thickness, cloth and title, drawn from the seed.
##
## What is on the desk and its light may be chosen: handed `picks` ([method of]: the things, the mat among them, and the
## mood), the seed only places them, so ticking another moves nothing about how the rest look. A desk handed none draws them all.
##
## Nothing here is painted: a top's grain, a stone's veins, a mat's weave and every thing are shapes and shader patterns. The card
## table's one surface an agent paints (a top or a layer that is the episode's painting, and the reading cloth [method
## Tables.sanitize] lays when it is handed no layers) is never chosen, so a desk needs no painter and no agent (proof_check holds
## it).
##
## The desk is lit as a table is: each desk has a mood ([constant Surroundings.LIGHTS], the Environment card's light) - the lamp
## at night, candles, a window's daylight, a low sun at dusk, the moon, none - and the light it writes is the card table's
## ([Lights]: the sky's fill, the sun or the moon through a window, lamps out of the shot), drawn here as the set dresser would
## write it and built by [DeskLight]; the candles it puts on the desk are things like any other ([Props], a wick on the wax),
## their flames the table's.
##
## What is on the desk stays out of the pen's way and the pages': nothing on the pad or behind it (the turned pages lie
## there, [LegalPad]), nothing tall beside the pad's right edge, where the pen leans out as it writes and waits ([constant
## PagePart.PARK]), nothing tall in front of it, where the camera looks over it ([method _placed]), and nothing where
## the pen lies before a letter's writer picks it up ([method pen_rest]).

## The things a desk may have. `tall`: kept back from the pad (it would stand in the pen's or the camera's way); `weight`: how
## often it is chosen among the things lying about - none for a candle, which its desk's mood sets down ([constant
## Surroundings.LIGHTS]), and none for what is only ever chosen ([method of]'s `picks`); `lit`: it burns; `shines`: it throws a
## light of its own (a lamp's, its prop's: [constant Surroundings.LIGHTS] `lamp` sets it down); `aims`: it turns to face the
## work wherever it stands; `foot`: how far round it what stands on the desk reaches (m), where its make reaches out over the
## desk (a lamp's head); `layer`: it lies under
## the pad, not on the desk ([method _desk]); `face`: the material of what must be seen of it, kept in the frame before the rest
## ([method _pack]; a dog tag's bone, its chain may hang past the edge); `stack`: how many of its make lie closed in a stack,
## least and most - a book's make ([method stacked]); `reads`: its front faces the writer, half a turn either way ([method
## _read_way]).
const THINGS := {
	"mug": {"label": "a mug", "blurb": "A glazed mug, often with coffee or tea in it, its handle any way round.", "tall": true,
		"weight": 3.0},
	"pencil": {"label": "a pencil", "blurb": "A hexagonal pencil lying down, sharpened, an eraser in a metal band at its end.",
		"tall": false, "weight": 3.0},
	"pencil_cup": {"label": "a cup of pencils", "blurb": "A cup holding a few pencils, leaning.", "tall": true, "weight": 1.5},
	"eraser": {"label": "an eraser", "blurb": "A block eraser, its edges worn round.", "tall": false, "weight": 2.0},
	"books": {"label": "books",
		"blurb": "One to three books lying closed in a stack, each a little askew: the book's make, each its own size, cloth and title.",
		"tall": false, "weight": 2.5, "stack": [1, 3], "reads": true},
	"clips": {"label": "paper clips", "blurb": "A few bent-wire clips lying loose.", "tall": false, "weight": 1.5},
	"cards": {"label": "index cards", "blurb": "A stack of index cards or a pad of sticky notes.", "tall": false, "weight": 1.5},
	"ruler": {"label": "a ruler", "blurb": "A straight ruler of wood or steel.", "tall": false, "weight": 1.0},
	"cactus": {"label": "a cactus", "blurb": "A small ribbed cactus in a clay pot.", "tall": true, "weight": 1.0},
	"taper": {"label": "a candle",
		"blurb": "A taper burning in a candlestick of brass, pewter, glazed clay or turned wood, its wax dripping.", "tall": true,
		"weight": 0.0, "lit": true},
	"pillar": {"label": "a pillar candle", "blurb": "A thick candle burning on a small dish, one wick or a few.", "tall": true,
		"weight": 0.0, "lit": true},
	"tealights": {"label": "tea lights", "blurb": "Two or three tea lights burning in their tins on a saucer.", "tall": false,
		"weight": 0.0, "lit": true},
	"lamp": {"label": "a desk lamp",
		"blurb": "A desk lamp standing at the back of the desk, its head bent over the work; the light on the page is its own.",
		"tall": true, "weight": 0.0, "shines": true, "aims": true, "foot": 0.09},
	"dog_tag": {"label": "a dog tag", "blurb": "A flat, polished steel tag cut in the shape of a dog's bone, a V of two straight struts at the middle of its edge cast with it and a long fine chain through it - dropped beside it in a heap, its clasp along it.", "tall": false, "weight": 0.0, "face": "tag"},
	"mat": {"label": "a desk mat", "blurb": "A mat of felt, wool, linen or cotton under the pad, now and then with a border.",
		"tall": false, "weight": 0.0, "layer": true},
}
## A prop kept in the library standing on the desk as itself: its key among a desk's things, `kept:` and its name there (the
## library's own key for it, [LibraryProps]).
const KEPT := "kept:"


## What the desk knows of thing [param kind]: its [constant THINGS] row, or a kept prop's ([constant KEPT]) - which is placed by
## what it is built as, kept back from the pad where it stands tall and lit where it has a wick; {} for neither.
static func row_of(kind: String) -> Dictionary:
	if THINGS.has(kind):
		return THINGS[kind]
	if kind.begins_with(KEPT) and kind.length() > KEPT.length():
		return {"label": kind.substr(KEPT.length()), "blurb": "A prop from your library, standing on the desk as it was kept.",
			"tall": false, "weight": 0.0, "kept": true}
	return {}


## A stack of books ([method stacked]): each book's depth (centimeters, its boards'), how much thicker or thinner its pages are
## than its make's, how far it is turned off the one under it (degrees, either way) and moved across it (centimeters), and its
## cloth: a hue (0-1) with its weight, then the saturation and value it is drawn in.
const BOOK_LONG := Vector2(19.0, 26.0)
const BOOK_PAGES := Vector2(0.7, 2.4)
const BOOK_ASKEW := 6.0
const BOOK_SHIFT := 0.6
## The most a stack stands, a share of a tall thing's height ([constant TALL_H]): its pages are thinned to keep under it, so it
## lies among the flat things, as one book does.
const BOOK_LOW := 0.9
const BOOK_HUES := [[0.0, 3.0], [0.36, 1.5], [0.62, 2.0], [0.07, 1.5], [0.11, 0.8], [0.8, 0.5]]
const BOOK_SAT := Vector2(0.3, 0.7)
const BOOK_VALUE := Vector2(0.14, 0.42)
## Where the desk's light comes from ([constant Lights.FROM]'s degrees: 270 the writer's left): the left, as for a right
## hand, whose shadow then falls away from the line.
const FROM_LEFT := Vector2(215.0, 305.0)
## Where a candle stands: just beside the pad's left (meters from its middle), where the wide framing sees its flame and
## its light falls across the page from the writer's left. Nearer than a tall thing may stand ([constant TALL_LEFT]): the
## camera stands over the pad, so a candle there leans out of the picture, away from the page, and covers none of it. A
## flame stands at most about 20 cm up (a taper's holder and wax, data/props/taper.prop.json): the higher it burns the nearer the
## lens, and the further out of the frame.
const CANDLE_BAND := Rect2(-0.24, -0.16, 0.08, 0.24)
const CANDLE_WIDER := Rect2(-0.38, -0.3, 0.22, 0.48)
## ...or beside its right: past the stretch beside the pad's right edge that the pen keeps for itself as it leans out,
## rests, taps the desk and waits ([constant TALL_RIGHT]), at the frame's edge or just past it - its light across the page
## from the right. A desk's candles take their sides by turns from a seeded first ([method _candle_right]), so two light
## it from both.
const CANDLE_RIGHT := Rect2(0.27, -0.12, 0.08, 0.24)
const CANDLE_RIGHT_WIDER := Rect2(0.25, -0.3, 0.18, 0.48)
## How many things a desk has, by weight: none to five.
const FILLS := [[0, 0.5], [1, 1.0], [2, 2.0], [3, 2.0], [4, 1.2], [5, 0.5]]
## Where things may stand, meters from the pad's middle (x right, z toward the reader): the stretch the wide camera sees,
## the pad's footprint with room round it, and how far from the pad's edges a tall thing keeps on its left and its right
## (where the pen leans out).
const REACH := Rect2(-0.45, -0.34, 0.9, 0.62)
## What the Letter's widest framing sees of the desk (its desk's `wide` in data/formats/letter.json, through [constant
## DeskPart.VFOV]'s narrow lens at 16:9, its corners cast onto the desk: 56 cm across at the binding, 52 at the frame's
## foot, 31 cm deep): where a thing chosen for the desk lies when it can ([method _pack]); the whole [constant REACH] is
## mostly past the frame. Close, as the pen writes, it sees about 4 cm past the pad's sides.
const SEEN := [Vector2(-0.27, -0.175), Vector2(0.27, -0.175), Vector2(0.25, 0.13), Vector2(-0.25, 0.13)]
## Packing a chosen desk ([method _pack]): places tried for each thing, the gap kept between two things (meters), how far a
## long thing lying along the pad turns off it (radians, either way), how much a place's share out of [constant SEEN]
## weighs against its distance from the paper (meters for all of it out), and the seeded spread among the best.
const PACK_TRIES := 160
const PACK_GAP := 0.01
const PACK_SWAY := 0.2
const PACK_SEEN := 0.8
const PACK_JITTER := 0.045
## What any of a thing out of [constant SEEN] costs it beside its share (meters): a little overhang is penalized so a thing
## is not left a few millimeters past the frame's edge.
const PACK_EDGE := 0.05
## Both sides of the pad: how often a thing leans to the right, what lying on its other side costs it (meters), how often
## a long thing lies at any angle rather than along the pad, and the lane kept clear beside the pad's right edge, where
## the pen taps the desk ([constant PenGesturesPart.TAP_SPOTS] `desk`, 2 cm out). Past the lane the pen's rest is kept clear
## as a thing is, and what stands keeps back to [constant TALL_RIGHT] as always (the pen leans out over it as it writes,
## and parks there).
const PACK_RIGHT := 0.45
const PACK_SIDE := 0.03
const PACK_ASKEW := 0.3
const TAP_LANE := 0.035
const PAD_ROOM := 0.012
const TALL_LEFT := 0.19
const TALL_RIGHT := 0.23
## A thing this high or higher is tall, whatever its row says (meters).
const TALL_H := 0.04
## Where the pen lies ([method pen_rest]): its nib this far right of the pad's right edge and this far from the pad's
## middle toward the reader - up the pad, so less than none (meters, [least, most]), its body turned out from the pad by
## this much (degrees from straight toward the writer), and as long as [DeskPart] builds it, nib to top. The wide
## framing sees it beside the page's upper half.
const PEN_OFF := Vector2(0.024, 0.04)
const PEN_AT := Vector2(-0.125, -0.095)
const PEN_TURN := Vector2(4.0, 16.0)
const PEN_LONG := 0.155
## A pen for each ink (a letter's, [constant PenPlan.SWAP]): the others lie beside the first, each this much further
## out from the pad (meters), set down a little differently - this much along it and turned this much (at most, either way).
const PEN_APART := 0.026
const PEN_SHIFT := 0.012
const PEN_SWAY := 4.0
## A dog tag's name ([method tag_name]): the share of tags engraved; the salt of the generator that names them (a fixed
## number: tests/world/letter_check.gd holds the resulting name by its digest, so the name is never written in the code),
## the rule the same for every desk; and the engraving's letters - their size in the label's own pixels, their color, dark as
## a cut in polished steel, and how far off the face they lie (meters). Where they go on the tag, their cap height and width
## are its prop's (`engraving`, [method _shipped]).
const TAG_NAMED := 0.25
const TAG_NAME_SALT := 88283
const ENGRAVE_PX := 64
const ENGRAVE_COLOR := Color(0.2, 0.21, 0.23)
const ENGRAVE_LIFT := 0.0006
## What is written on the index cards ([method picks_of]'s `card_text`): on the top card of the stack, in the letter's hand
## and the desk's ink, as on the pad - the hand's size on a pixel of the pad's page, its lines a rule apart, smaller only
## as the words need ([method _write]). Nothing on the desk moves for it: the stack is the one the number drew, where it
## drew it, and the writing turns to it. Its margin (centimeters), how small it may come before a line too long for the
## card is wrapped (a share of the pad's size), the hair it is turned off square (radians, either way) and how far off the
## card it lies (meters, as an engraving does).
const CARD_MARGIN := 0.8
const CARD_LEAST := 0.7
const CARD_TILT := 0.025
const CARD_LIFT := 0.0006
## The desk's layout where its definition names none (its told `layout`), a recipe of data/layouts/ ([Layout]): where its things
## may lie round the pad and how they are packed, read with what the desk is told ([constant FIELDS]) and the pad's size ([method
## _names]).
const LAYOUT := "desk"

static var _card_fonts := {}     # a hand -> its font for a card ([method _card_font])

## WHAT A DEFINITION MAY TELL THE DESK IT DRESSES - its set part's `generated` ([constant SetPart.GENERATORS] `desk`): each of
## the numbers above as a row, its default the constant, so one format's desk stands its things otherwise than another's
## ([method told_of]). `type`: `pair` `[a, b]`, `rect` `[x, z, width, depth]` (meters from the pad's middle), `points` `[[x, z],
## ...]`, `weights` `[[how many, weight], ...]`, `number`, `whole`.
const FIELDS := {
	"layout": {"label": "Layout", "type": "text", "default": LAYOUT,
		"blurb": "The recipe of data/layouts/ the desk's things are scattered and packed by, by its key ([Layout])."},
	"clear": {"label": "Kept clear", "type": "pair", "default": [],
		"blurb": "The half-size of a stretch round the pad's middle where nothing lies, `[x, z]` (meters): a book open on the desk."},
	"from_left": {"label": "Light from", "type": "pair", "default": FROM_LEFT,
		"blurb": "Where the desk's sun or moon comes from, the least and the most (degrees: 270 the writer's left)."},
	"candle_band": {"label": "Candles on the left", "type": "rect", "default": CANDLE_BAND,
		"blurb": "Where a candle stands beside the pad's left, where the wide framing sees its flame."},
	"candle_wider": {"label": "Candles on the left, wider", "type": "rect", "default": CANDLE_WIDER,
		"blurb": "Where a candle on the left stands when its band has no room."},
	"candle_right": {"label": "Candles on the right", "type": "rect", "default": CANDLE_RIGHT,
		"blurb": "Where a candle stands beside the pad's right, past where the pen leans out."},
	"candle_right_wider": {"label": "Candles on the right, wider", "type": "rect", "default": CANDLE_RIGHT_WIDER,
		"blurb": "Where a candle on the right stands when its band has no room."},
	"fills": {"label": "How many things", "type": "weights", "default": FILLS,
		"blurb": "How many things a desk drawn by its number has, each count with how often it is drawn."},
	"reach": {"label": "Reach", "type": "rect", "default": REACH,
		"blurb": "Where things may stand: the stretch of the desk the wide camera sees."},
	"seen": {"label": "Seen", "type": "points", "default": SEEN,
		"blurb": "What the widest framing sees of the desk, a polygon: where a chosen thing lies when it can."},
	"pack_tries": {"label": "Places tried", "type": "whole", "default": PACK_TRIES,
		"blurb": "How many places are tried for each chosen thing."},
	"pack_gap": {"label": "Gap", "type": "number", "default": PACK_GAP, "blurb": "The gap kept between two things (meters)."},
	"pack_sway": {"label": "Long things turned", "type": "number", "default": PACK_SWAY,
		"blurb": "How far a long thing lying along the pad turns off it (radians, either way)."},
	"pack_seen": {"label": "Kept in the frame", "type": "number", "default": PACK_SEEN,
		"blurb": "What a thing wholly out of the seen stretch costs a place, against its distance from the paper (meters)."},
	"pack_jitter": {"label": "Spread among the best", "type": "number", "default": PACK_JITTER,
		"blurb": "The seeded spread among the best places (meters)."},
	"pack_edge": {"label": "Past the edge", "type": "number", "default": PACK_EDGE,
		"blurb": "What any of a thing out of the seen stretch costs it beside its share (meters)."},
	"pack_right": {"label": "Leaning right", "type": "number", "default": PACK_RIGHT,
		"blurb": "How often a thing leans to the pad's right."},
	"pack_side": {"label": "The other side", "type": "number", "default": PACK_SIDE,
		"blurb": "What lying on the side a thing does not lean to costs it (meters)."},
	"pack_askew": {"label": "Askew", "type": "number", "default": PACK_ASKEW,
		"blurb": "How often a long thing lies at any angle rather than along the pad."},
	"tap_lane": {"label": "The pen's lane", "type": "number", "default": TAP_LANE,
		"blurb": "The lane kept clear beside the pad's right edge, where the pen taps the desk (meters)."},
	"pad_room": {"label": "Room round the pad", "type": "number", "default": PAD_ROOM,
		"blurb": "How far from the pad's edges a thing keeps (meters)."},
	"tall_left": {"label": "Tall things, left", "type": "number", "default": TALL_LEFT,
		"blurb": "How far left of the pad's middle a tall thing keeps back (meters)."},
	"tall_right": {"label": "Tall things, right", "type": "number", "default": TALL_RIGHT,
		"blurb": "How far right of the pad's middle a tall thing keeps back, where the pen leans out (meters)."},
	"tall_h": {"label": "Tall from", "type": "number", "default": TALL_H,
		"blurb": "A thing this high or higher is tall, whatever its row says (meters)."},
	"pen_off": {"label": "The pen out", "type": "pair", "default": PEN_OFF,
		"blurb": "How far right of the pad's right edge the pen's nib lies, the least and the most (meters)."},
	"pen_at": {"label": "The pen along", "type": "pair", "default": PEN_AT,
		"blurb": "How far from the pad's middle toward the reader the pen's nib lies, the least and the most (meters)."},
	"pen_turn": {"label": "The pen turned", "type": "pair", "default": PEN_TURN,
		"blurb": "How far the pen's body is turned out from the pad, the least and the most (degrees)."},
	"pen_apart": {"label": "Pens apart", "type": "number", "default": PEN_APART,
		"blurb": "How much further out each pen after the first lies (meters)."},
	"pen_shift": {"label": "Pens along", "type": "number", "default": PEN_SHIFT,
		"blurb": "How far along the pad each pen after the first may lie off the first (meters, either way)."},
	"pen_sway": {"label": "Pens turned", "type": "number", "default": PEN_SWAY,
		"blurb": "How far each pen after the first may be turned off the first (degrees, either way)."},
}
static var _unknown := {}
static var _unknown_lock := Mutex.new()


## [param told] (a definition's `generated`, [constant FIELDS]) over the rows' defaults, each as the code takes it: a `pair` a
## Vector2, a `rect` a Rect2, `points` Vector2s. A value of the wrong shape is its default; a name no row has is an error, said
## once.
static func told_of(told: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in FIELDS:
		var row: Dictionary = FIELDS[k]
		var v: Variant = _as_told(String(row["type"]), told[k]) if told.has(k) else null
		out[k] = v if v != null else row["default"]
	for k: Variant in told:
		if not FIELDS.has(k):
			_unknown_lock.lock()
			var said := _unknown.has(k)
			_unknown[k] = true
			_unknown_lock.unlock()
			if not said:
				push_error("DeskLook: a desk is told nothing called '%s' (its FIELDS)" % k)
	return out


## [param v] as written (JSON) read as a row of [param type] takes it ([method told_of]); null where it is not that shape.
static func _as_told(type: String, v: Variant) -> Variant:
	match type:
		"pair":
			return Vector2(float(v[0]), float(v[1])) if v is Array and (v as Array).size() == 2 else null
		"rect":
			return Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3])) if v is Array and (v as Array).size() == 4 else null
		"points":
			if not (v is Array) or (v as Array).size() < 3:
				return null
			var pts: Array = []
			for q: Variant in v:
				if not (q is Array) or (q as Array).size() != 2:
					return null
				pts.append(Vector2(float(q[0]), float(q[1])))
			return pts
		"weights":
			if not (v is Array) or (v as Array).is_empty():
				return null
			var ws: Array = []
			for q: Variant in v:
				if not (q is Array) or (q as Array).size() != 2:
					return null
				ws.append([int(q[0]), float(q[1])])
			return ws
		"text":
			return String(v) if v is String and not (v as String).is_empty() else null
		"number":
			return float(v) if v is float or v is int else null
		"whole":
			return int(v) if v is float or v is int else null
	return null


## What [param f]'s definition tells the desk it dresses: its set part's `generated` ([constant FIELDS]), {} where it says
## nothing.
static func told_by(f: Format) -> Dictionary:
	var sp := f.part(SetPart) as SetPart if f != null else null
	var told: Variant = sp.setting("generated") if sp != null else null
	return told if told is Dictionary else {}


## What format [param key]'s definition tells its desk ([method told_by] without a format standing): what a Props card draws
## the desk with, as the scene does ([member DeskRows.told]).
static func told_for(key: String) -> Dictionary:
	var told: Variant = Format.part_settings(key, "set").get("generated")
	return (told as Dictionary).duplicate(true) if told is Dictionary else {}


## What a desk's look was drawn with ([method of]'s `told`, kept in the look where it says anything), read over the defaults.
static func _told_in(look: Dictionary) -> Dictionary:
	return told_of(look.get("told", {}) if look.get("told") is Dictionary else {})


## The look of the desk with seed [param seed]: `paper`, `rule`, `margin`, `ink`, `binding`, `board` (colors); `pen` ({body, trim,
## rest - its nib and turn, [method pen_rest]}); `lamp` ({color, energy, at, share - of it on}); `fill` (a color); `mood`
## ([constant Surroundings.LIGHTS]) and `light` (the room's, [method Lights.sanitize]d) and `given` (whether the Environment's
## entries give it); `top` and `layers` ([Tables]' spec, `materials` its materials) and `things` ([{kind, thing, materials}], not
## yet placed - [method dress] places them; the candles first).
##
## [param picks] is what was chosen for it ([method picks_of]): `things` (the [constant THINGS] keys on it, the mat among
## them - each once, any order), `mood`, what is written on its index cards (`card_text`, in `hand`), and the props kept that
## play its things (`makes`, [method _played]). What it leaves out is drawn from the seed; given `things`, the look is `picked`
## ([method _chosen]).
##
## [param told] is what its definition tells the desk ([constant FIELDS]): kept in the look where it says anything, so what is
## placed by it later ([method dress], [method pen_rest]) is placed the same way.
static func of(seed: int, picks := {}, told := {}) -> Dictionary:
	var cfg := told_of(told)
	var out := {}
	if not told.is_empty():
		out["told"] = told.duplicate(true)
	var r := _rng(seed, "paper")
	var paper_kind := String(_pick(r, [["canary", 5.0], ["white", 3.0], ["pastel", 2.0]]))
	match paper_kind:
		"canary":
			out["paper"] = Color.from_hsv(r.randf_range(0.125, 0.15), r.randf_range(0.12, 0.3), r.randf_range(0.97, 1.0))
		"white":
			out["paper"] = Color.from_hsv(r.randf_range(0.1, 0.16), r.randf_range(0.0, 0.05), r.randf_range(0.96, 1.0))
		_:
			out["paper"] = Color.from_hsv(r.randf(), r.randf_range(0.08, 0.18), r.randf_range(0.95, 1.0))
	out["rule"] = Color.from_hsv(r.randf_range(0.55, 0.6), r.randf_range(0.3, 0.45), r.randf_range(0.8, 0.9), 0.85)
	out["margin"] = Color.from_hsv(fposmod(r.randf_range(-0.02, 0.02), 1.0), r.randf_range(0.45, 0.6), r.randf_range(0.8, 0.9),
		0.8)
	r = _rng(seed, "ink")
	match _pick(r, [["blue-black", 4.0], ["black", 3.0], ["blue", 2.0], ["green", 0.7], ["brown", 0.7]]):
		"blue-black":
			out["ink"] = Color.from_hsv(r.randf_range(0.62, 0.66), r.randf_range(0.5, 0.7), r.randf_range(0.24, 0.32))
		"black":
			out["ink"] = Color.from_hsv(r.randf_range(0.0, 1.0), r.randf_range(0.0, 0.15), r.randf_range(0.06, 0.12))
		"blue":
			out["ink"] = Color.from_hsv(r.randf_range(0.6, 0.64), r.randf_range(0.7, 0.85), r.randf_range(0.36, 0.46))
		"green":
			out["ink"] = Color.from_hsv(r.randf_range(0.36, 0.42), r.randf_range(0.6, 0.8), r.randf_range(0.18, 0.26))
		_:
			out["ink"] = Color.from_hsv(r.randf_range(0.05, 0.08), r.randf_range(0.6, 0.8), r.randf_range(0.18, 0.26))
	r = _rng(seed, "binding")
	match _pick(r, [["red", 5.0], ["black", 2.5], ["blue", 1.5], ["green", 0.8], ["brown", 0.8]]):
		"red":
			out["binding"] = Color.from_hsv(fposmod(r.randf_range(-0.03, 0.01), 1.0), r.randf_range(0.55, 0.75),
				r.randf_range(0.35, 0.6))
		"black":
			out["binding"] = Color.from_hsv(r.randf(), r.randf_range(0.0, 0.1), r.randf_range(0.07, 0.14))
		"blue":
			out["binding"] = Color.from_hsv(r.randf_range(0.58, 0.66), r.randf_range(0.5, 0.7), r.randf_range(0.25, 0.45))
		"green":
			out["binding"] = Color.from_hsv(r.randf_range(0.3, 0.4), r.randf_range(0.4, 0.6), r.randf_range(0.2, 0.35))
		_:
			out["binding"] = Color.from_hsv(r.randf_range(0.06, 0.09), r.randf_range(0.5, 0.7), r.randf_range(0.2, 0.35))
	out["board"] = Color.from_hsv(r.randf_range(0.07, 0.1), r.randf_range(0.25, 0.4), r.randf_range(0.28, 0.4))
	r = _rng(seed, "pen")
	var body := Color.from_hsv(r.randf(), r.randf_range(0.3, 0.7), r.randf_range(0.08, 0.32)) if r.randf() < 0.55 \
		else Color.from_hsv(r.randf(), r.randf_range(0.0, 0.2), r.randf_range(0.04, 0.08))
	var trim := String(_pick(r, [["brass", 3.0], ["silver", 2.0], ["copper", 0.7]]))
	out["pen"] = {"body": body, "trim": {"brass": Color(0.78, 0.62, 0.32), "silver": Color(0.8, 0.8, 0.82),
		"copper": Color(0.76, 0.46, 0.33)}[trim]}
	# where it lies ([method pen_rest]), on a generator of its own, so nothing else on the desk moves for it
	r = _rng(seed, "pen rest")
	out["pen"]["seed"] = seed
	var pen_off: Vector2 = cfg["pen_off"]
	var pen_at: Vector2 = cfg["pen_at"]
	var pen_turn: Vector2 = cfg["pen_turn"]
	out["pen"]["rest"] = {"nib": Vector2(LegalPad.W * 0.5 + r.randf_range(pen_off.x, pen_off.y),
		r.randf_range(pen_at.x, pen_at.y)),
		"turn": deg_to_rad(r.randf_range(pen_turn.x, pen_turn.y))}
	r = _rng(seed, "lamp")
	out["lamp"] = {"color": _kelvin(r.randf_range(2700.0, 4300.0)), "energy": r.randf_range(1.3, 1.7),
		"at": Vector3(r.randf_range(-0.62, -0.4), r.randf_range(0.55, 0.72), r.randf_range(-0.36, -0.06))}
	out["fill"] = Color.from_hsv(r.randf_range(0.55, 0.65), r.randf_range(0.1, 0.25), r.randf_range(0.8, 0.95))
	r = _rng(seed, "mood")
	var weights: Array = []
	for k: Variant in Surroundings.LIGHTS:
		weights.append([k, float((Surroundings.LIGHTS[k] as Dictionary)["weight"])])
	var mood := String(picks.get("mood", ""))
	if not Surroundings.LIGHTS.has(mood):
		mood = String(_pick(r, weights))
	out["mood"] = mood
	(out["lamp"] as Dictionary)["share"] = float((Surroundings.LIGHTS[mood] as Dictionary)["lamp"])
	# the room's light: its Environment entries where they are placed ([method room_of]; lit by the format's [EnvironmentRig],
	# `given`), else as the mood draws it (lit by the desk's own, [DeskLight])
	out["light"] = Lights.sanitize(picks["room"] if picks.get("room") is Dictionary else _light(seed, mood, cfg))
	out["given"] = picks.get("room") is Dictionary and bool(picks.get("given", false))
	var chosen: Variant = picks.get("things")
	var desk := _desk(seed, ("mat" in (chosen as Array)) if chosen is Array else null,
		picks.get("top", {}) if picks.get("top") is Dictionary else {})
	out["top"] = desk["top"]
	# a kept make playing the desk ([DeskMake]): the top's outline its working surface's, which the mat and the hand keep to
	var desk_choice: Variant = (picks.get("makes", {}) as Dictionary).get(DeskMake.ROLE) if picks.get("makes") is Dictionary \
		else null
	if desk_choice is Dictionary and (desk_choice as Dictionary).has("kept"):
		var surf := DeskMake.surface_for(desk_choice)
		if not surf.is_empty():
			var rect: Rect2 = surf["rect"]
			out["desk_make"] = (desk_choice as Dictionary).duplicate()
			out["top"] = (out["top"] as Dictionary).duplicate()
			(out["top"] as Dictionary)["size"] = [rect.size.x * 100.0, rect.size.y * 100.0]
	for k: Variant in ["turns", "places", "sizes"]:
		if picks.get(k) is Dictionary:
			out[k] = (picks[k] as Dictionary).duplicate(true)
	out["layers"] = desk["layers"]
	out["materials"] = desk["materials"]
	if chosen is Array:
		out["things"] = _chosen(seed, mood, chosen, String(picks.get("card_text", "")), String(picks.get("hand", "")))
		out["picked"] = true
	else:
		# the lamp where the mood has one on, set down as a desk thing of its own (last: nothing else moves for it), its light the
		# prop's
		out["things"] = _candles(seed, mood) + _things(seed, cfg) \
			+ (_shipped_things(["lamp"]) if float((out["lamp"] as Dictionary)["share"]) > 0.0 else [])
	out["things"] = _played(out["things"], picks.get("makes", {}) if picks.get("makes") is Dictionary else {}, seed)
	return out


## [param things] (a desk's, [method of]) each played by the prop [param makes] keeps for its kind (`{kind: {kept: name}}`, a desk
## thing refined - [method DeskRows.set_make]): its parts and materials the kept one's, its kind, writing and engraving its own -
## the words laid out on the card it is now ([method _card_of]); a stack's books ([method stacked]) the kept make laid closed on
## the desk of [param seed]. A name the library lacks, or a make that cannot play the role ([method PropMakes.fits]), is the
## desk's own.
static func _played(things: Array, makes: Dictionary, seed: int) -> Array:
	if makes.is_empty():
		return things
	var out: Array = []
	for t: Variant in things:
		var entry: Dictionary = t
		var kind := String(entry.get("kind", ""))
		var m: Variant = makes.get(kind)
		var e := ThingLibrary.read(String((m as Dictionary).get("kept", ""))) if m is Dictionary else {}
		if not e.is_empty() and PropMakes.ROLES.has(kind) and not PropMakes.fits(kind, e["thing"]):
			e = {}
		if not e.is_empty():
			var spec := {"things": [e["thing"]], "materials": e["materials"]}
			if (THINGS.get(kind, {}) as Dictionary).has("stack"):
				spec = stacked(kind, e["thing"], e["materials"], seed, true)
			var safe := Props.sanitize(spec, ["#888888"])
			if not (safe["things"] as Array).is_empty():
				entry = entry.duplicate()
				entry["thing"] = (safe["things"] as Array)[0]
				entry["materials"] = safe["materials"]
				var card: Variant = _card_of(entry["thing"])
				if entry.get("writing") is Dictionary and card is Vector3:
					entry["writing"] = (entry["writing"] as Dictionary).merged({"card": card}, true)
		out.append(entry)
	return out


## The props kept that play a document's desk things ([param cfg]'s `makes`), each a [constant THINGS] kind - or the desk itself
## ([constant DeskMake.ROLE]) - played by `{kept: name}` with the version it was chosen at (`v`, [method PropMakes.chosen]); any
## other dropped.
static func makes_of(cfg: Dictionary) -> Dictionary:
	var out := {}
	var m: Dictionary = cfg["makes"] if cfg.get("makes") is Dictionary else {}
	for k: Variant in m:
		var c: Variant = m[k]
		if (THINGS.has(String(k)) or String(k) == DeskMake.ROLE) and c is Dictionary and (c as Dictionary).get("kept") is String \
			and not String(c["kept"]).strip_edges().is_empty():
			out[String(k)] = {"kept": String(c["kept"])}
			if (c as Dictionary).get("v") is String:
				out[String(k)]["v"] = String(c["v"])
	return out


## What a document's `letter` chose for its desk ([LetterRows]): `things`, `makes` and the desk itself (`top`) where it carries
## them, what is written on
## its index cards (`card_text`) with the hand it is written in, and its light (`mood`) where the document's [param environment]
## chooses one ([constant Surroundings.LIGHTS], the Environment card's) - [method of]'s `picks`. Given the desk's number
## [param seed] (and what its definition tells it, [param told]) and a placed block, the room is lit by its entries (`room`,
## [method room_of]), the desk's own light set out as them first ([method lights_of]); `given` where the block lists them itself,
## so the format's [EnvironmentRig] lights the room, else the desk's own ([DeskLight]) as it drew it.
static func picks_of(letter: Dictionary, environment: Variant = {}, seed := -1, told := {}) -> Dictionary:
	var out := {}
	# (given the desk's number, its own light set out as the entries the Environment lists, and the room lit by them)
	if seed > 0 and environment is Dictionary and bool((environment as Dictionary).get("placed", false)):
		# (the room the format's EnvironmentRig lights where the block lists its entries itself; else the desk's own, as drawn)
		var listed := bool((environment as Dictionary).get("rooms", false)) or Surroundings.in_use(
			Surroundings.sanitize(environment), "light").any(func(e: Dictionary) -> bool:
				return String(e["kind"]) in Surroundings.ROOM_KINDS)
		environment = lights_of(environment, seed, told)
		out["room"] = room_of(environment, seed, told)
		out["given"] = listed
	if letter.get("things") is Array:
		out["things"] = (letter["things"] as Array).duplicate()
	var light := Surroundings.preset_of(environment)
	if Surroundings.LIGHTS.has(light):
		out["mood"] = light
	elif environment is Dictionary and bool((environment as Dictionary).get("placed", false)) \
			and Surroundings.light_element(Surroundings.sanitize(environment)).is_empty():
		# (lights placed and none of them the room's: no light, only what burns or shines on the desk)
		out["mood"] = "darkness"
	var card := String(letter.get("card_text", "")).strip_edges()
	if not card.is_empty():
		out["card_text"] = card
		out["hand"] = Handwriting.of(String(letter.get("hand", "")))
	var makes := makes_of(letter)
	if not makes.is_empty():
		out["makes"] = makes
	# what the note set of the desk itself ([DeskMake])
	if letter.get("top") is Dictionary and not (letter["top"] as Dictionary).is_empty():
		out["top"] = (letter["top"] as Dictionary).duplicate(true)
	# how the note turned its things ([DeskLookPart] `turns`): degrees about the upright, by kind
	# ...and placed and sized them (`places`, meters from the pad's middle; `sizes`, times its own)
	for k: Variant in ["turns", "places", "sizes"]:
		if letter.get(k) is Dictionary and not (letter[k] as Dictionary).is_empty():
			out[k] = (letter[k] as Dictionary).duplicate(true)
	# each prop kept in the library that stands or plays on it, as the library has it now ([method ThingLibrary.stamp]): one
	# refined, or another of its versions used, is another desk
	var as_kept := {}
	for k: Variant in (out.get("things", []) as Array):
		if String(k).begins_with(KEPT):
			as_kept[String(k).substr(KEPT.length())] = ThingLibrary.stamp(String(k).substr(KEPT.length()))
	for k: Variant in makes:
		as_kept[String(makes[k]["kept"])] = ThingLibrary.stamp(String(makes[k]["kept"]))
	if not as_kept.is_empty():
		out["kept_as"] = as_kept
	return out


## What [param look] has on it, by [constant THINGS] key in its order - the mat among them when one lies under the pad - then
## its kept props ([constant KEPT]) in theirs:
## what the Letter's rows show ticked for a desk it has chosen nothing for.
static func kinds(look: Dictionary) -> Array:
	var have := {}
	for t: Variant in look.get("things", []):
		have[String((t as Dictionary)["kind"])] = true
	if not (look.get("layers", []) as Array).is_empty():
		have["mat"] = true
	var out: Array = []
	for k: Variant in THINGS:
		if have.has(k):
			out.append(k)
	for k: Variant in have:
		if not THINGS.has(k):
			out.append(k)
	return out


## The room's light for Environment block [param env] on the desk of [param seed], as its entries say ([method
## Surroundings.room_of]: what the Environment lights the room with in every format), its sun through the window this desk's
## number draws ([method window_of]). Pure.
static func room_of(env: Dictionary, seed: int, told := {}) -> Dictionary:
	return Surroundings.room_of(Surroundings.sanitize(env), window_of(seed, told))


## Whether picks [param now] differ from [param was] ([method picks_of]) in the room's light alone (its entries, or who lights
## it), given as entries both times: what relights a desk without standing it again. Pure.
static func room_alone(now: Dictionary, was: Dictionary) -> bool:
	if not (now.get("room") is Dictionary) or not (was.get("room") is Dictionary) \
			or (now["room"] == was["room"] and now.get("given") == was.get("given")):
		return false
	var a := now.duplicate()
	var b := was.duplicate()
	for k: Variant in ["room", "given"]:
		a.erase(k)
		b.erase(k)
	return a == b


## The window the desk of [param seed] has, that its sun or moon falls through: the one its number has always drawn.
static func window_of(seed: int, told := {}) -> Dictionary:
	var r := _rng(seed, "light")
	var from_left: Vector2 = told_of(told)["from_left"]
	r.randf_range(from_left.x, from_left.y)
	return {"name": "the window", "kind": String(_pick(r, [["window", 5.0], ["lattice", 1.0]])),
		"at": [r.randf_range(-12.0, 12.0), r.randf_range(-15.0, 8.0)],
		"size": [r.randf_range(80.0, 130.0), r.randf_range(100.0, 150.0)],
		"panes": [r.randi_range(1, 3), r.randi_range(2, 4)], "bars": r.randf_range(1.5, 3.0),
		"pattern": String(_pick(r, [["grid", 2.0], ["diamonds", 1.0], ["hexes", 0.5]])), "cell": r.randf_range(9.0, 18.0)}


## Environment block [param env] with the desk of [param seed]'s own light set out as entries, once (the block marked `rooms`
## after): where its light is the scene's own (`own`) the mood its number draws takes its place, and the room's light its mood
## draws is placed beside it - its sky's fill, its sun or moon, a lamp out of the shot - each with what the desk always had
## ([method _light]); any already there is kept. A block set out before, or with no light, is only marked. Pure.
static func lights_of(env: Variant, seed: int, told := {}) -> Dictionary:
	var d: Dictionary = (env as Dictionary).duplicate(true) if env is Dictionary else {}
	if bool(d.get("rooms", false)):
		return d
	d["rooms"] = true
	var els: Array = d.get("elements", []) if d.get("elements") is Array else []
	var at := -1
	for i in els.size():
		if els[i] is Dictionary and String((els[i] as Dictionary).get("kind", "")) == "light":
			at = i
	if at < 0:
		return d
	var mood := String((els[at] as Dictionary).get("preset", "own"))
	if not Surroundings.LIGHTS.has(mood):
		mood = mood_of(seed)
		(els[at] as Dictionary)["preset"] = mood
	var have := {}
	for e: Variant in els:
		if e is Dictionary:
			have[String((e as Dictionary).get("kind", ""))] = true
	var light := Lights.sanitize(_light(seed, mood, told_of(told)))
	var add: Array = []
	if not have.has("sky") and not light.is_empty():
		var sky: Dictionary = light["sky"]
		add.append({"kind": "sky", "seed": seed, "color": sky["color"], "strength": sky["strength"], "shadows": sky["shadows"]})
	if not have.has("sun") and not (light.get("sun", {}) as Dictionary).is_empty():
		var sun: Dictionary = light["sun"]
		add.append({"kind": "sun", "seed": seed, "look": sun["look"], "from": sun["from"], "height": sun["height"],
			"strength": sun["strength"], "color": sun["color"], "softness": sun["softness"],
			"clouds": float((light.get("clouds", {}) as Dictionary).get("cover", 0.0)),
			"birds": String((light.get("birds", {}) as Dictionary).get("look", "none"))})
	if not have.has("room_lamp"):
		for l: Variant in light.get("lamps", []):
			add.append({"kind": "room_lamp", "seed": seed, "look": (l as Dictionary)["look"], "from": (l as Dictionary)["from"],
				"strength": (l as Dictionary)["strength"]})
	els.append_array(add)
	d["elements"] = els
	return d


## The light desk number [param seed] draws for itself where nothing chooses one ([constant Surroundings.LIGHTS]' weights).
static func mood_of(seed: int) -> String:
	var weights: Array = []
	for k: Variant in Surroundings.LIGHTS:
		weights.append([k, float((Surroundings.LIGHTS[k] as Dictionary)["weight"])])
	return String(_pick(_rng(seed, "mood"), weights))


## Whether desk look [param look] has no light of the room's (every room light taken away from its Environment): no sky, no
## window, no ambient - only what burns or shines on the desk.
static func unlit(look: Dictionary) -> bool:
	return (look.get("light", {}) as Dictionary).is_empty()


## The room's light for a desk of [param mood], as the set dresser writes a table's ([Lights]): the sky's fill and what
## else lights the room. Night is a dim blue sky and perhaps a lamp out of the shot or the moon in a window; day the sun
## through a window aimed across the pad, clouds passing now and then; dusk a low gold sun through it. Every sun and moon
## comes from the writer's left ([constant FROM_LEFT]).
static func _light(seed: int, mood: String, cfg: Dictionary) -> Dictionary:
	var r := _rng(seed, "light")
	var from_left: Vector2 = cfg["from_left"]
	var from := r.randf_range(from_left.x, from_left.y)
	var window := {"name": "the window", "kind": String(_pick(r, [["window", 5.0], ["lattice", 1.0]])),
		"at": [r.randf_range(-12.0, 12.0), r.randf_range(-15.0, 8.0)],
			"size": [r.randf_range(80.0, 130.0), r.randf_range(100.0, 150.0)],
		"panes": [r.randi_range(1, 3), r.randi_range(2, 4)], "bars": r.randf_range(1.5, 3.0),
		"pattern": String(_pick(r, [["grid", 2.0], ["diamonds", 1.0], ["hexes", 0.5]])), "cell": r.randf_range(9.0, 18.0)}
	var night_sky := {"color": _hex(Color.from_hsv(r.randf_range(0.58, 0.68), r.randf_range(0.2, 0.45),
		r.randf_range(0.35, 0.6))),
		"strength": r.randf_range(0.1, 0.25)}
	var out := {}
	match mood:
		"daylight":
			out["sky"] = {"color": _hex(Color.from_hsv(r.randf_range(0.56, 0.62), r.randf_range(0.08, 0.2),
				r.randf_range(0.82, 0.95))),
				"strength": r.randf_range(0.45, 0.8), "shadows": r.randf_range(0.3, 0.7)}
			out["sun"] = {"look": "sun", "from": from, "height": r.randf_range(28.0, 55.0), "strength": r.randf_range(0.6, 0.9),
				"softness": r.randf_range(0.1, 0.25)}
			out["through"] = [window]
			if r.randf() < 0.4:
				out["clouds"] = {"cover": r.randf_range(0.2, 0.5), "size": r.randf_range(0.3, 0.7),
					"speed": r.randf_range(0.2, 0.5)}
			if r.randf() < 0.15:
				out["birds"] = {"look": String(_pick(r, [["pigeon", 2.0], ["crow", 1.0], ["gull", 1.0], ["swallow", 1.0]])),
					"every": r.randf_range(40.0, 120.0)}
		"dusk":
			out["sky"] = {"color": _hex(Color.from_hsv(r.randf_range(0.7, 0.8), r.randf_range(0.15, 0.35),
				r.randf_range(0.5, 0.75))),
				"strength": r.randf_range(0.2, 0.4)}
			out["sun"] = {"look": "sun", "from": from, "height": r.randf_range(8.0, 18.0), "strength": r.randf_range(0.5, 0.8),
				"color": _hex(_kelvin(r.randf_range(2200.0, 3000.0))), "softness": r.randf_range(0.15, 0.35)}
			out["through"] = [window]
		"moonlight":
			night_sky["strength"] = r.randf_range(0.1, 0.18)
			out["sky"] = night_sky
			out["sun"] = {"look": "moon", "from": from, "height": r.randf_range(30.0, 50.0), "strength": r.randf_range(0.5, 0.65),
				"color": String((Surroundings.LIGHTS["moonlight"] as Dictionary)["key_color"]),
					"softness": r.randf_range(0.3, 0.5)}
			out["through"] = [window]
		"darkness":
			pass
		"candlelight":
			night_sky["strength"] = r.randf_range(0.05, 0.14)
			out["sky"] = night_sky
			if r.randf() < 0.5:
				out["lamps"] = [{"name": "the room's light",
					"look": String(_pick(r, [["fire", 1.5], ["candles", 1.5], ["lantern", 1.0]])),
					"from": r.randf_range(0.0, 360.0), "strength": r.randf_range(0.3, 0.7)}]
		_:
			out["sky"] = night_sky
			if r.randf() < 0.6:
				out["lamps"] = [{"name": "the room's light",
					"look": String(_pick(r, [["screen", 1.5], ["street lamp", 1.5], ["candles", 1.2],
					["fire", 1.0], ["lantern", 0.6]])), "from": r.randf_range(0.0, 360.0), "strength": r.randf_range(0.3, 0.7)}]
			if r.randf() < 0.35:
				out["sun"] = {"look": "moon", "from": from, "height": r.randf_range(25.0, 50.0)}
				out["through"] = [window]
	return out


## Each of [param kinds] ([constant THINGS] keys) as its role's shipped prop: `{kind, thing, materials}`, made safe.
static func _shipped_things(kinds: Array) -> Array:
	var out: Array = []
	for kind: Variant in kinds:
		var safe := Props.sanitize(_shipped(String(kind), -1), ["#888888"])
		if not (safe["things"] as Array).is_empty():
			out.append({"kind": String(kind), "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return out


## The candles a desk of [param mood] burns ([constant Surroundings.LIGHTS]): as many as it says, each a [constant THINGS]
## candle ([method _shipped]) - `{kind, thing, materials}`, made safe, as [method _things] gives.
static func _candles(seed: int, mood: String) -> Array:
	var r := _rng(seed, "candles")
	var span: Array = (Surroundings.LIGHTS[mood] as Dictionary)["candles"]
	var out: Array = []
	for i in r.randi_range(int(span[0]), int(span[1])):
		var kind := String(_pick(r, [["taper", 3.0], ["pillar", 2.0], ["tealights", 1.0]]))
		var safe := Props.sanitize(_shipped(kind, -1), ["#888888"])
		if not (safe["things"] as Array).is_empty():
			out.append({"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return out


## The desk's top and what lies on it, as the set dresser would write them ([Tables]): a mat under the pad when [param
## mat_chosen] says so, or now and then when it is null (nothing chosen) - its look drawn the same either way. The top is the
## desk's ([DeskMake]): drawn here, and what the note set of it ([param desk], its `top`) laid over what was drawn.
static func _desk(seed: int, mat_chosen: Variant = null, desk := {}) -> Dictionary:
	var r := _rng(seed, "top")
	var kind := String(_pick(r, [["wood", 6.5], ["painted", 1.2], ["stone", 1.2], ["leather", 0.6], ["fabric", 0.5]]))
	var mat := {"kind": kind}
	var top := {"shape": "rect", "size": [r.randf_range(150.0, 200.0), r.randf_range(110.0, 140.0)],
		"thickness": r.randf_range(2.5, 4.5),
		"edge": "eased", "material": "the desk"}
	match kind:
		"wood":
			var c := Color.from_hsv(r.randf_range(0.04, 0.1), r.randf_range(0.35, 0.65), r.randf_range(0.14, 0.55))
			mat["color"] = _hex(c)
			mat["color2"] = _hex(Color.from_hsv(c.h, minf(c.s + 0.08, 1.0), c.v * r.randf_range(0.5, 0.72)))
			mat["polish"] = r.randf_range(0.25, 0.7)
			mat["pattern"] = r.randf_range(0.35, 0.75)
			mat["grain"] = r.randf_range(0.9, 2.0)
			mat["wear"] = r.randf_range(0.0, 0.25)
			if r.randf() < 0.6:
				top["boards"] = {"width": r.randf_range(9.0, 22.0), "turn": 0.0 if r.randf() < 0.75 else 90.0}
		"stone":
			var light := r.randf() < 0.5
			var c := Color.from_hsv(r.randf(), r.randf_range(0.0, 0.1), r.randf_range(0.75, 0.92) if light
				else r.randf_range(0.12, 0.3))
			mat["color"] = _hex(c)
			mat["color2"] = _hex(c.darkened(r.randf_range(0.3, 0.5)) if light else c.lightened(r.randf_range(0.15, 0.3)))
			mat["polish"] = r.randf_range(0.2, 0.7)
			mat["pattern"] = r.randf_range(0.25, 0.6)
		"painted":
			mat["color"] = _hex(Color.from_hsv(r.randf(), r.randf_range(0.15, 0.5), r.randf_range(0.15, 0.6)))
			mat["polish"] = r.randf_range(0.3, 0.8)
			mat["wear"] = r.randf_range(0.0, 0.3)
		"leather":
			mat["color"] = _hex(Color.from_hsv(r.randf_range(0.0, 0.1) if r.randf() < 0.7 else r.randf_range(0.3, 0.42),
				r.randf_range(0.4, 0.7), r.randf_range(0.1, 0.35)))
			mat["wear"] = r.randf_range(0.1, 0.4)
		_:
			mat["color"] = _hex(Color.from_hsv(r.randf_range(0.28, 0.42) if r.randf() < 0.6 else r.randf(),
				r.randf_range(0.3, 0.6), r.randf_range(0.12, 0.35)))
	var layers: Array = []
	r = _rng(seed, "mat")
	var drawn := r.randf() < 0.45
	if bool(mat_chosen) if mat_chosen != null else drawn:
		var mc := Color.from_hsv(r.randf(), r.randf_range(0.15, 0.6), r.randf_range(0.12, 0.45))
		var lay := {"name": "the desk mat", "what": "a mat to write on", "outline": "rect",
			"size": [r.randf_range(52.0, 75.0), r.randf_range(38.0, 55.0)],
				"at": [r.randf_range(-3.0, 3.0), r.randf_range(-2.0, 5.0)],
			"turn": r.randf_range(-3.0, 3.0), "fabric": _pick(r, [["felt", 3.0], ["wool", 1.5], ["linen", 1.0], ["cotton", 0.8]]),
			"pattern": {"kind": "plain", "colors": [_hex(mc)]}}
		if r.randf() < 0.3:
			lay["border"] = {"width": r.randf_range(0.6, 2.0), "inset": r.randf_range(0.5, 2.5),
				"color": _hex(mc.lightened(r.randf_range(0.2, 0.5)))}
		layers.append(lay)
	var mats := {DeskMake.MATERIAL: Props.sanitize_material(mat, String(mat["color"]))}
	var drawn_desk := {"top": top, "layers": layers, "materials": mats}
	if desk.is_empty():
		return drawn_desk
	var size := Vector2(float(top["size"][0]), float(top["size"][1]))
	var own := DeskMake.own_of(top, mats[DeskMake.MATERIAL])
	var made := DeskMake.top_of(DeskMake.values_of(desk, own), size, "none", mats[DeskMake.MATERIAL])
	return {"top": made["top"], "layers": layers, "materials": made["materials"]}


## The mat the desk of [param seed] lays under the pad when it has one (its layer, as [method _desk] draws it), for its picture.
static func mat_layer(seed: int) -> Dictionary:
	var layers: Array = _desk(seed, true)["layers"]
	return layers[0] if not layers.is_empty() else {}


## The desk's top of the desk of [param seed] as drawn, each field ([method DeskMake.own_of]): what a note's own is laid over.
static func desk_own(seed: int) -> Dictionary:
	var d := _desk(seed, false)
	return DeskMake.own_of(d["top"], (d["materials"] as Dictionary)[DeskMake.MATERIAL])


## The desk's top size (cm) of the desk of [param seed].
static func desk_size(seed: int) -> Vector2:
	var t: Dictionary = _desk(seed, false)["top"]
	return Vector2(float(t["size"][0]), float(t["size"][1]))


## The things on the desk with seed [param seed], as the set dresser would write them ([Props]): each
## `{kind, thing, materials}`, made safe.
static func _things(seed: int, cfg: Dictionary) -> Array:
	var r := _rng(seed, "things")
	var n := int(_pick(r, cfg["fills"]))
	var weights: Array = []
	for k: Variant in THINGS:
		if float((THINGS[k] as Dictionary)["weight"]) > 0.0:
			weights.append([k, float((THINGS[k] as Dictionary)["weight"])])
	var out: Array = []
	var had := {}
	for i in n:
		var kind := String(_pick(r, weights))
		if had.has(kind) and kind not in ["pencil", "clips"]:
			continue
		had[kind] = true
		# (a stack's books drawn from the desk's number; nothing else here is: a dog tag's name is a chosen desk's)
		var spec := _shipped(kind, seed if (THINGS[kind] as Dictionary).has("stack") else -1)
		var safe := Props.sanitize(spec, ["#888888"])
		if (safe["things"] as Array).is_empty():
			continue
		out.append({"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return out


## The things chosen for the desk of [param seed] ([param kinds], [constant THINGS] keys; the mat is the top's, [method _desk]):
## each once, in [constant THINGS]' order, the candles first as [method dress] places them, each its role's prop ([method
## _shipped]), then each kept prop named among them ([constant KEPT]) as the library has it. A desk lit by candles ([constant
## Surroundings.LIGHTS] `leads`) and given none has a taper set down, since its page would have no light of its own. The index
## cards carry [param card] written on them in [param hand] (`writing`, [method _write]).
static func _chosen(seed: int, mood: String, kinds: Array, card := "", hand := "") -> Array:
	var want := {}
	var lit := false
	for k: Variant in kinds:
		var row: Dictionary = THINGS.get(String(k), {})
		if not row.is_empty() and not bool(row.get("layer", false)):
			want[String(k)] = true
			lit = lit or bool(row.get("lit", false))
	if bool((Surroundings.LIGHTS[mood] as Dictionary)["leads"]) and not lit:
		want["taper"] = true
	var out: Array = []
	for burning: Variant in [true, false]:
		for kind: Variant in THINGS:
			if not want.has(kind) or bool((THINGS[kind] as Dictionary).get("lit", false)) != burning:
				continue
			var spec := _shipped(kind, seed, card if kind == "cards" else "")
			var safe := Props.sanitize(spec, ["#888888"])
			if not (safe["things"] as Array).is_empty():
				var entry := {"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"],
					"engraving": spec.get("engraving", {})}
				if spec.get("writing") is Dictionary:
					entry["writing"] = (spec["writing"] as Dictionary).merged({"hand": Handwriting.of(hand)})
				out.append(entry)
	# ...then the props kept in the library that stand on it as themselves ([constant KEPT]), in the order they were set out
	var had := {}
	for k: Variant in kinds:
		var kind := String(k)
		if had.has(kind) or not bool(row_of(kind).get("kept", false)):
			continue
		had[kind] = true
		var e := ThingLibrary.read(kind.substr(KEPT.length()))
		if e.is_empty():
			continue
		var safe := Props.sanitize({"things": [e["thing"]], "materials": e["materials"]}, ["#888888"])
		if not (safe["things"] as Array).is_empty():
			out.append({"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"], "engraving": {}})
	return out


## What one of the desk's things is written as before it is built: `{things, materials}`, its role's prop with what the desk of
## [param seed] puts on it - what the Props card pictures it as ([DeskProps]).
static func spec_of(kind: String, seed: int) -> Dictionary:
	return _shipped(kind, seed)


## Thing [param kind]'s own make: its role's prop shipped in data/props ([constant PropMakes.ROLES] `own`), `{things, materials}`
## - with the index cards' [param written] words on them (`writing`) and a dog tag's name, drawn from the desk's [param seed],
## engraved where its prop says (`engraving`, [method tag_name]; never a name kept in the prop). A stack's make is laid closed
## in it ([method stacked]).
static func _shipped(kind: String, seed: int, written := "") -> Dictionary:
	var o := PropMakes.own_of(kind)
	if o.is_empty():
		return {"things": [], "materials": {}}
	if (THINGS.get(kind, {}) as Dictionary).has("stack"):
		return stacked(kind, o["thing"], o["materials"], seed, false)
	var out := {"things": [o["thing"]], "materials": o["materials"]}
	var card: Variant = _card_of(o["thing"])
	if kind == "cards" and not written.is_empty() and card is Vector3:
		out["writing"] = {"text": written, "card": card}
	var name := tag_name(seed) if kind == "dog_tag" and seed >= 0 else ""
	if not name.is_empty():
		var e := _engraving_of(kind)
		if not e.is_empty():
			var at: Array = e["at"]
			out["engraving"] = {"text": name.to_upper(), "at": Vector3(float(at[0]), float(at[1]), float(at[2])),
				"cap": float(e["cap"]),
				"wide": float(e["wide"])}
	return out


## Book make [param thing] with its [param materials] (as written) laid closed as thing [param kind]'s stack on the desk of [param
## seed] ([BookMake]): `{things, materials}`, the stack one thing. How many lie in it is the kind's `stack`, each book drawn on a
## generator of its own - its depth, its pages' thickness, its cloth, its title and author made up ([method
## BrowserChrome.made_up]) and how askew it lies on the one under it - the biggest at the bottom. A [param kept] make is worn as
## kept on the top book, the books under it in cloths of their own. A make that is no book lies as it is.
static func stacked(kind: String, thing: Dictionary, materials: Dictionary, seed: int, kept: bool) -> Dictionary:
	var most: Array = (THINGS.get(kind, {}) as Dictionary).get("stack", [1, 1])
	var r := _rng(seed, "book stack")
	var books: Array = []
	for i in r.randi_range(int(most[0]), int(most[1])):
		var hue := float(_pick(r, BOOK_HUES)) + r.randf_range(-0.025, 0.025)
		var title := BrowserChrome.made_up(r)
		if r.randf() < 0.35:
			title += " " + BrowserChrome.made_up(r)
		books.append({"long": r.randf_range(BOOK_LONG.x, BOOK_LONG.y), "pages": r.randf_range(BOOK_PAGES.x, BOOK_PAGES.y),
			"cloth": Color.from_hsv(fposmod(hue, 1.0), r.randf_range(BOOK_SAT.x, BOOK_SAT.y),
				r.randf_range(BOOK_VALUE.x, BOOK_VALUE.y)),
			"title": title, "author": BrowserChrome.made_up(r), "turn": r.randf_range(-BOOK_ASKEW, BOOK_ASKEW),
			"shift": Vector2(r.randf_range(-BOOK_SHIFT, BOOK_SHIFT), r.randf_range(-BOOK_SHIFT, BOOK_SHIFT))})
	books.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["long"]) > float(b["long"]))
	# ...its pages thinned where the stack would stand as high as a tall thing ([constant BOOK_LOW]): it lies where flat things do
	var hb := BookMake.high(thing)
	var deep := BookMake.depth(thing)
	if deep > 0.0:
		var boards := 0.0
		var blocks := 0.0
		for b: Variant in books:
			boards += float(b["long"]) / deep * hb.x
			blocks += float(b["long"]) / deep * hb.y * float(b["pages"])
		var low := TALL_H * 100.0 * BOOK_LOW
		if boards + blocks > low and blocks > 0.0:
			var f := maxf(0.3, (low - boards) / blocks)
			for b: Variant in books:
				b["pages"] = float(b["pages"]) * f
	if kept and not books.is_empty():
		(books[books.size() - 1] as Dictionary).erase("cloth")
	var got := BookMake.stack(thing, materials, books)
	if got.is_empty():
		return {"things": [thing], "materials": materials}
	return {"things": [got["thing"]], "materials": got["materials"]}


## The card words are written on in [param thing] (as written or made safe): its first part's box, centimeters, about its
## middle - null where its first part is no box.
static func _card_of(thing: Dictionary) -> Variant:
	var parts: Array = thing.get("parts", [])
	if parts.is_empty() or not (parts[0] is Dictionary) or String((parts[0] as Dictionary).get("shape", "")) != "box":
		return null
	var size: Variant = (parts[0] as Dictionary).get("size")
	if size is Vector3:
		return size
	if size is Array and (size as Array).size() == 3:
		return Vector3(float(size[0]), float(size[1]), float(size[2]))
	return null


static var _engravings := {}
static var _engravings_lock := Mutex.new()


## Where a name goes on thing [param kind]'s shipped prop (its file's `engraving`: `{at, cap, wide}`), {} where it takes none;
## read once.
static func _engraving_of(kind: String) -> Dictionary:
	_engravings_lock.lock()
	if not _engravings.has(kind):
		var path := String((PropMakes.ROLES.get(kind, {}) as Dictionary).get("own", ""))
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if not path.is_empty() \
			and FileAccess.file_exists(path) else null
		_engravings[kind] = (d as Dictionary).get("engraving", {}) if d is Dictionary \
			and (d as Dictionary).get("engraving") is Dictionary else {}
	var e: Dictionary = _engravings[kind]
	_engravings_lock.unlock()
	return e


## The name on the dog tag of the desk of [param seed], or "" for none (three tags in four): a made-up name of two or three
## syllables, as the tablet names its apps ([method BrowserChrome.made_up]), from a generator of its own salted with
## [constant TAG_NAME_SALT].
static func tag_name(seed: int) -> String:
	var r := _rng(seed, "tag name %d" % TAG_NAME_SALT)
	if r.randf() >= TAG_NAMED:
		return ""
	return BrowserChrome.made_up(r)


## A name engraved on a thing's face ([param e], `{text, at, cap, wide}` - centimeters in the thing's own space): plain
## capitals lying flat on it, dark as a cut in polished steel, their tops toward the V so they read as the tag hangs.
## Godot's own [Label3D] in its fallback face, made as it enters the tree ([LateLabel]).
static func _engrave(node: Node3D, e: Dictionary) -> void:
	var label := LateLabel.new()
	label.name = "engraving"
	var text := String(e["text"])
	var font := ThemeDB.fallback_font
	label.put("text", text)
	label.put("font", font)
	label.put("font_size", ENGRAVE_PX)
	label.put("outline_size", 0)
	label.put("modulate", ENGRAVE_COLOR)
	label.put("shaded", true)
	label.put("alpha_cut", Label3D.ALPHA_CUT_DISCARD)
	label.put("texture_filter", BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC)
	label.put("horizontal_alignment", HORIZONTAL_ALIGNMENT_CENTER)
	label.put("vertical_alignment", VERTICAL_ALIGNMENT_CENTER)
	# its capitals the cap height asked, never wider than the bone's middle allows
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, ENGRAVE_PX).x
	var cap := font.get_ascent(ENGRAVE_PX) * 0.72
	label.put("pixel_size", minf(float(e["cap"]) * 0.01 / maxf(cap, 1.0), float(e["wide"]) * 0.01 / maxf(wide, 1.0)))
	# a hair off the face, casting nothing: a fifth of a millimeter is hidden by the plate, half a millimeter shows (far
	# under a pixel from any camera)
	label.position = (e["at"] as Vector3) * 0.01 + Vector3(0.0, ENGRAVE_LIFT, 0.0)
	label.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	label.put("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	node.add_child(label)


## Words written on the top index card ([param w], `{text, card, hand}` - the card's size in centimeters, as its prop
## builds it about its middle): in the letter's hand ([constant PageHands.ROWS]' font) and [param ink], from the
## card's top left inside [constant CARD_MARGIN], turned a hair off square ([constant CARD_TILT], from [param r]). As the
## pad is written: the hand's size ([method Handwriting.size_px]) on a pixel of the pad's page ([constant LegalPad.PH] to
## [constant LegalPad.H]), its lines a rule apart ([constant LegalPad.RULE]), smaller where a line is too long for the
## card (to [constant CARD_LEAST] of it), then wrapped, and smaller again only where the lines overrun it; rastered finer, a
## glyph's thin strokes are averaged away by its mipmaps from across the desk. The writing is turned on the card by the
## quarter turn that leaves it nearest upright from the writer's seat, however the number turned the card ([param turn],
## its node's `rotation.y`). Godot's own [Label3D], as the dog tag's name is ([LateLabel]).
static func _write(node: Node3D, w: Dictionary, turn: float, ink: Color, r: RandomNumberGenerator) -> void:
	var card: Vector3 = w["card"]
	var font := _card_font(String(w["hand"]))
	var text := String(w["text"])
	# the quarter turn on the card nearest upright on the desk: a card's turn and its writing's, added, nearest none
	var quarter := roundi(-turn / (PI * 0.5))
	var across := posmod(quarter, 2) == 0
	var room := (Vector2(card.x, card.z) if across else Vector2(card.z, card.x)) - Vector2.ONE * CARD_MARGIN * 2.0
	room *= 0.01
	var px := int(Handwriting.size_px(String(w["hand"])))
	# meters a pixel of the font's: the pad's - smaller while its longest line is wider than the card, to CARD_LEAST of it,
	# and then while the words wrapped to the card's width overrun it
	var pad := LegalPad.H / LegalPad.PH
	var size := pad
	var widest := 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	for _smaller in 80:
		var long := widest * size > room.x and size > pad * CARD_LEAST
		if not long and card_lines(font, text, room.x / size, px) * LegalPad.RULE * size <= room.y:
			break
		size *= 0.97
	var label := LateLabel.new()
	label.name = "writing"
	label.put("text", text)
	label.put("font", font)
	label.put("font_size", px)
	label.put("line_spacing", LegalPad.RULE - font.get_height(px))
	label.put("outline_size", 0)
	label.put("modulate", ink)
	label.put("shaded", true)
	label.put("texture_filter", BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC)
	label.put("horizontal_alignment", HORIZONTAL_ALIGNMENT_LEFT)
	label.put("vertical_alignment", VERTICAL_ALIGNMENT_TOP)
	label.put("autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
	label.put("width", room.x / size)
	label.put("pixel_size", size)
	label.put("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# flat on the card, its first line's top left at the margin's corner: the text runs +x and down the card toward +z
	label.position = Vector3(-room.x * 0.5, 0.0, -room.y * 0.5)
	label.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	var on := Node3D.new()
	on.name = "card writing"
	on.position = Vector3(0.0, card.y * 0.01 + CARD_LIFT, 0.0)
	on.rotation.y = float(quarter) * PI * 0.5 + r.randf_range(-CARD_TILT, CARD_TILT)
	on.add_child(label)
	node.add_child(on)


## How many lines [param text] takes in [param font] at [param px], wrapped to [param wide] of its pixels, as a [Label3D]
## wraps it.
static func card_lines(font: Font, text: String, wide: float, px: int) -> int:
	var breaks := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, px, -1, breaks).y
	return roundi(tall / font.get_height(px))


## The font [param hand] is written in on a card ([constant PageHands.ROWS]' own), its glyphs with mipmaps: a card is
## seen from across the desk, several of a glyph's pixels to one of the screen's.
static func _card_font(hand: String) -> Font:
	var key := Handwriting.of(hand)
	if not _card_fonts.has(key):
		var f := (load(String(PageHands.ROWS[key]["regular"])) as FontFile).duplicate() as FontFile
		f.generate_mipmaps = true
		_card_fonts[key] = f
	return _card_fonts[key]


## Where [param look]'s `places` hold thing [param kind] (x, z; meters from the pad's middle), null where they do not: a row
## `[x, z]`, or `[x, z, x0, z0]` with where it was held before a hand moved it ([method DeskRows.set_thing_axis]).
static func placed_by_hand(look: Dictionary, kind: String) -> Variant:
	var places: Variant = look.get("places")
	var p: Variant = (places as Dictionary).get(kind) if places is Dictionary else null
	if p is Array and (p as Array).size() >= 2 and (p[0] is float or p[0] is int) and (p[1] is float or p[1] is int):
		return Vector2(float(p[0]), float(p[1]))
	return null


## The desk as a set generator ([constant SetPart.GENERATORS] `desk`): [param inputs] `{look, seed, face}` dressed ([method
## dress]), nothing the desk's number laid left lying within [param told]'s `clear` (`[x, z]`, half the stretch round the pad's
## middle a book open on it covers; what a hand placed stands wherever it was put), and the pad a page is written on where `pad`
## names its role and make (`{role, choice}`, [method PagePart.pad]: the make [PropMakes] chooses, stood by its page at the pad's
## middle, [method LegalPad.place]): `{root, things: [{key, role, made, settle}], lit, ground, floor}`, each thing its kind's
## role, one a hand placed resting on what is under it where it was put (`settle`, [method Resting.rest_set]) on the top
## (`ground`) or the floor under it (`floor`). Touches no tree.
static func generate(inputs: Dictionary, told: Dictionary) -> Dictionary:
	var face := float(inputs.get("face", LegalPad.DESK_Y))
	var look: Dictionary = inputs["look"]
	var cfg := told_of((look.get("told", {}) as Dictionary).merged(told, true) if look.get("told") is Dictionary else told)
	var dressed := dress(look, int(inputs.get("seed", 1)), face, cfg)
	var clear: Variant = cfg["clear"]
	if clear is Vector2:
		var half: Vector2 = clear
		var kept: Array = []
		for t: Variant in dressed["things"]:
			var n: Node3D = (t as Dictionary)["made"]["node"]
			# (WHAT A HAND PLACED STANDS WHERE IT WAS PUT, never taken off: the author sees it by the book and moves it)
			if absf(n.position.x) < half.x and absf(n.position.z) < half.y \
				and placed_by_hand(look, String(n.get_meta("kind", ""))) == null:
				(dressed["node"] as Node).remove_child(n)
				n.free()
			else:
				kept.append(t)
		dressed["things"] = kept
		dressed["lit"] = (dressed["lit"] as Array).filter(func(l: Dictionary) -> bool: return is_instance_valid(l.get("node")))
	# what stood, for what lists the desk ([method stood_of])
	var stood: Array = (dressed["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	var at := {}
	for t: Variant in dressed["things"]:
		var n: Variant = ((t as Dictionary)["made"] as Dictionary).get("node")
		if n is Node3D and (n as Node3D).has_meta("at"):
			at[String((t as Dictionary)["key"])] = (n as Node3D).get_meta("at")
	_stood_lock.lock()
	_stood[stood_key(look, int(inputs.get("seed", 1)))] = stood
	_stood_at[stood_key(look, int(inputs.get("seed", 1)))] = at
	_stood_lock.unlock()
	var pad: Variant = inputs.get("pad")
	if pad is Dictionary and PropMakes.ROLES.has(String((pad as Dictionary).get("role", ""))):
		var role := String(pad["role"])
		var choice: Variant = (pad as Dictionary).get("choice", {})
		var b := PropMakes.made(role, choice if PropMakes.valid(choice) else {}, hash([int(inputs.get("seed", 1)), "pad"]))
		if not b.is_empty():
			b = LegalPad.place(b)
			(dressed["node"] as Node3D).add_child(b["node"])
			(dressed["things"] as Array).append({"key": role, "role": role, "made": b})
	for t: Variant in dressed["things"]:
		if placed_by_hand(look, String((t as Dictionary)["key"])) != null:
			(t as Dictionary)["settle"] = true
	return {"root": dressed["node"], "things": dressed["things"], "lit": dressed["lit"], "ground": dressed["ground"],
		"floor": dressed["floor"]}


static var _stood := {}          # a look's key ([method stood_key]) -> the things its set stood, by kind
static var _stood_at := {}       # ...and where each stood: kind -> its middle and its turn (x, z, radians; the pad's frame)
static var _stood_lock := Mutex.new()
## How large a hand may make a thing on a desk, times its own size ([DeskLookPart] `sizes`): the bounds of the `placed` facet's
## `size` (data/facets/placed.json), held equal by tests/row/desk_placed_check.gd.
const SIZED := Vector2(0.4, 2.5)


## Where each thing of [param look]'s desk (drawn for desk [param seed]) stood once its set has stood, by kind: its middle and
## its turn about the upright (x, z, radians; meters, the pad's frame) - what a thing's place on the Props card starts from,
## and what every thing is held at once one is placed by hand ([method DeskRows.set_thing_place]). {} before. [param key] is the
## look's key where its asker holds it ([method stood_key]).
static func placed_of(look: Dictionary, seed: int, key := "") -> Dictionary:
	_stood_lock.lock()
	var got: Variant = _stood_at.get(key if not key.is_empty() else stood_key(look, seed))
	_stood_lock.unlock()
	return (got as Dictionary).duplicate() if got is Dictionary else {}


## Where a thing may be set on [param look]'s desk by hand (x, z; the pad's frame): the whole of its top, its middle kept
## [constant HAND_EDGE] inside the edge - and never less than the stretch its packer sets things in.
static func reach_in(look: Dictionary) -> Rect2:
	var o := Tables.top_outline(look["top"] if look.get("top") is Dictionary else Tables.DEFAULT_TOP)
	var half: Vector2 = (o["half"] as Vector2) - Vector2.ONE * HAND_EDGE
	var mid: Vector2 = (o["center"] as Vector2) - Tables.ORIGIN
	var top := Rect2(mid - half, half * 2.0)
	# (a kept desk's surface is all there is: nothing is set past its edge)
	return top if look.has("desk_make") else top.merge(_told_in(look)["reach"])


## How far inside the top's edge the middle of a thing set by hand is held (m).
const HAND_EDGE := 0.03
## How many points round its edge the top things stand on is drawn with ([method dress]'s `ground`).
const GROUND_RAYS := 48


## What the desk of [param look] (drawn for desk [param seed], [method of]) has on it as the scene builds it, by [constant
## THINGS] key in its order, the mat among them where one lies: once its set has stood ([method generate]) what stood - nothing
## left under an open book (its `clear`), nothing with no room - and before, what the look draws ([method kinds]). What a Props
## card lists of a desk ([DeskRows]). [param key] is the look's key where its asker holds it ([method stood_key]).
static func stood_of(look: Dictionary, seed: int, key := "") -> Array:
	_stood_lock.lock()
	var got: Variant = _stood.get(key if not key.is_empty() else stood_key(look, seed))
	_stood_lock.unlock()
	var all := kinds(look)
	if not (got is Array):
		return all
	return all.filter(func(k: String) -> bool: return k in (got as Array) or bool(row_of(k).get("layer", false)))


## [param look]'s key for what its set stood: its number, what it was told, and each thing by kind and make. It reads every
## thing's whole make: what asks of one look again and again works it out once and hands it back ([method stood_of], [method
## placed_of]).
static func stood_key(look: Dictionary, seed: int) -> String:
	var things: Array = (look.get("things", []) as Array).map(func(t: Dictionary) -> String:
		return "%s:%d" % [String(t["kind"]), hash(str(t.get("thing", {})))])
	return str([seed, look.get("told", {}), things])


## The desk, dressed: the top and what lies on it ([method Tables.build]) and every thing standing where [method _placed]
## puts it, under one node, the top's face at [param face] (the pad's frame, the pad's middle at x = z = 0). Built off the
## tree; the caller adds it. `{node, lit, things, ground, floor}`: `lit` the things that burn, each `{node, wicks, glows,
## meshes}` as [method Props.build] gives them (`wicks` in the thing's own space); `things` each thing on it, `{key, role, made}`
## (its kind, and what [method Props.build] made of it, placed); `ground` its top, `floor` how high the floor under it is
## ([Resting]).
##
## [param cfg] is what it is told ([method told_of]); none, what its look was drawn with ([method of]).
static func dress(look: Dictionary, seed: int, face: float, cfg := {}) -> Dictionary:
	var c := cfg if not cfg.is_empty() else _told_in(look)
	var root := Node3D.new()
	root.name = "Desk"
	# ...a top alone: what holds it up is never in the shot ([constant Tables.BASES] `none`)
	var top: Dictionary = (look["top"] as Dictionary).duplicate() if look.get("top") is Dictionary \
		else Tables.DEFAULT_TOP.duplicate()
	top["base"] = "none"
	var spec := Tables.sanitize(top, look["layers"], look["materials"], [])
	var built := Tables.build(spec, seed)
	var furniture: Node3D = built["node"]
	furniture.position = Vector3(-Tables.ORIGIN.x, face, -Tables.ORIGIN.y)
	root.add_child(furniture)
	# the top things stand on, in the pad's frame: the drawn top's, or a kept desk's working surface
	var surface := Geo.moved(Tables.edge_points(Tables.top_outline(spec["top"]), GROUND_RAYS), -Tables.ORIGIN)
	if look.get("desk_make") is Dictionary:
		var surf := _stand_desk(look, seed, face, root, furniture)
		if surf.has_area():
			c = _on_surface(c, surf)
			surface = Geo.of_rect(surf)
	var ground := [{"name": "the desk", "y": face, "outline": surface,
		"thick": float((spec["top"] as Dictionary).get("thickness", 4.0)) * 0.01}]
	var floor_y := face - Tables.HIGH
	var taken := _pen_taken(look, face, c)
	var lit: Array = []
	var things: Array = []
	var mat := _mat_rect(spec)
	if bool(look.get("picked", false)):
		_pack(look, seed, face, root, mat, lit, things, c)
		return {"node": root, "lit": lit, "things": things, "ground": ground, "floor": floor_y}
	for i in (look["things"] as Array).size():
		var t: Dictionary = look["things"][i]
		var made := Props.build(t["thing"], t["materials"], hash([seed, "desk thing", i]))
		# (as large as a hand made it, [DeskLookPart] `sizes`)
		var own: Variant = (look["sizes"] as Dictionary).get(String(t["kind"])) if look.get("sizes") is Dictionary else null
		if (own is float or own is int) and not is_equal_approx(float(own), 1.0):
			made = PropMakes.fitted(made, clampf(float(own), SIZED.x, SIZED.y), [])
		var size: AABB = made["size"]
		var rad := 0.5 * Vector2(size.size.x, size.size.z).length()
		if (THINGS[String(t["kind"])] as Dictionary).has("foot"):
			rad = float(THINGS[String(t["kind"])]["foot"])
		var tall := bool((THINGS[String(t["kind"])] as Dictionary)["tall"]) or size.size.y >= float(c["tall_h"])
		var near := bool((THINGS[String(t["kind"])] as Dictionary).get("lit", false))
		var r := _rng(seed, "place %d" % i)
		var right := near and _candle_right(seed, lit.size())
		var at := _placed(r, rad, (tall and not near) or right, taken, (c["candle_right"] if right else c["candle_band"]) if near
			else c["reach"], c)
		if bool((THINGS[String(t["kind"])] as Dictionary).get("aims", false)):
			at = lamp_stand(look)
		else:
			# (where a hand placed it, [DeskLookPart] `places`, anywhere on the top)
			var put: Variant = placed_by_hand(look, String(t["kind"]))
			if put is Vector2:
				var reach := reach_in(look)
				at = Vector2(clampf((put as Vector2).x, reach.position.x, reach.end.x),
					clampf((put as Vector2).y, reach.position.y, reach.end.y))
		if near and at.x == INF:
			# a candle is the light: past the frame's edge, or anywhere it fits, before none at all
			at = _placed(r, rad, right, taken, c["candle_right_wider"] if right else c["candle_wider"], c)
			if at.x == INF:
				at = _placed(r, rad, tall, taken, c["reach"], c)
		if at.x == INF:
			(made["node"] as Node).free()
			continue
		taken.append(Vector3(at.x, at.y, rad))
		var node: Node3D = made["node"]
		node.set_meta("kind", String(t["kind"]))
		var on_mat := mat.has_point(at)
		node.position = Vector3(at.x, face + (Tables.LAYER_FLOOR + 0.0001 if on_mat else 0.0), at.y)
		node.rotation.y = _rng(seed, "turn %d" % i).randf_range(0.0, TAU)
		var along: Dictionary = Layout.recipe(String(c["layout"]))["lie_along"]
		if String(t["kind"]) in (along["kinds"] as Array) and absf(at.x) < float(along["within"]):
			node.rotation.y = PI * 0.5 + _rng(seed, "turn %d" % i).randf_range(-float(along["sway"]), float(along["sway"]))
		node.rotation.y = _turned(look, String(t["kind"]), _read_way(String(t["kind"]), node.rotation.y))
		node.set_meta("at", Vector3(at.x, at.y, node.rotation.y))
		_aim(made, String(t["kind"]), face, DeskLight.paper_lum(look))
		root.add_child(node)
		things.append({"key": String(t["kind"]), "role": String(t["kind"]), "made": made})
		if not (made["wicks"] as Array).is_empty():
			lit.append({"node": node, "wicks": made["wicks"], "flames": made.get("flames", []), "glows": made["glows"],
				"meshes": made["meshes"]})
	return {"node": root, "lit": lit, "things": things, "ground": ground, "floor": floor_y}


## The kept make playing [param look]'s desk ([constant DeskMake.ROLE], its `desk_make`) built for [param seed] and stood under
## [param root] with its working surface ([method DeskMake.surface_of]) where the drawn top's face was - at [param face], its
## middle the top's - and the drawn top taken out of [param furniture], the mat laid on it kept. Its surface in the pad's frame
## (x, z), an empty rect where it cannot play the desk (the drawn top then stays).
static func _stand_desk(look: Dictionary, seed: int, face: float, root: Node3D, furniture: Node3D) -> Rect2:
	return _stood_desk(PropMakes.made(DeskMake.ROLE, look["desk_make"], hash([seed, "desk"])), look, face, root, furniture)


## Desk make [param b] ([method Props.build]'s answer) stood as [method _stand_desk] stands it.
static func _stood_desk(b: Dictionary, look: Dictionary, face: float, root: Node3D, furniture: Node3D) -> Rect2:
	var surf := DeskMake.surface_of(b) if not b.is_empty() else {}
	if surf.is_empty():
		if b.get("node") is Node:
			(b["node"] as Node).free()
		return Rect2()
	var rect: Rect2 = surf["rect"]
	var mid: Vector2 = (Tables.top_outline(look["top"])["center"] as Vector2) - Tables.ORIGIN
	var node: Node3D = b["node"]
	node.name = "DeskMake"
	node.position += Vector3(mid.x - rect.get_center().x, face - float(surf["y"]), mid.y - rect.get_center().y)
	root.add_child(node)
	var drawn := furniture.get_node_or_null("Top")
	if drawn != null:
		drawn.free()
	return Rect2(mid - rect.size * 0.5, rect.size)


## [param c] ([method told_of]) with every stretch things are set in ([constant FIELDS] `rect`) kept to [param surface] where they
## meet: a kept desk's working surface ([method _stand_desk]), past whose edge nothing stands. One it misses is left as it is.
static func _on_surface(c: Dictionary, surface: Rect2) -> Dictionary:
	var out := c.duplicate()
	for k: Variant in FIELDS:
		if String((FIELDS[k] as Dictionary)["type"]) != "rect" or not (out.get(k) is Rect2):
			continue
		var met := (out[k] as Rect2).intersection(surface)
		if met.has_area():
			out[k] = met
	return out


## A chosen desk's things packed in to the paper ([method _chosen]) by the desk's layout ([constant LAYOUT]'s `pack`, [method
## Layout.pack]). The widest framing sees the stretch [constant SEEN], and while the pen writes the camera sees about four
## centimeters past the pad's sides. Each thing is tried at many places ([constant PACK_TRIES]), most snug against the pad, and
## set where it is closest to the paper and most in the wide frame, its footprint its own turned rectangle (a long thing lying
## along the pad), never the circle round it. Flat things first, smallest first; then what stands, kept back from the pad
## ([constant TALL_LEFT], [constant TALL_RIGHT]); and the candles last, wherever is left nearest their bands, since their light
## falls on the page from anywhere. Each thing leans to a side of the pad by the seed ([constant PACK_RIGHT]); nothing lies on
## the pad or behind it, in the lane beside its right edge where the pen taps the desk ([constant TAP_LANE]), or on the pens
## ([method pen_rest]), and nothing tall where the pen leans out and waits ([constant PagePart.PARK]). Each thing's tries are its
## own kind's ([method _rng]). Each is added under [param root], what burns to [param lit] and each thing to [param things_out]
## as [method dress] gives them.
static func _pack(look: Dictionary, seed: int, face: float, root: Node3D, mat: Rect2, lit: Array, things_out: Array,
	c: Dictionary) -> void:
	var pack_gap := float(c["pack_gap"])
	var things: Array = look["things"]
	var sizes: Dictionary = look["sizes"] if look.get("sizes") is Dictionary else {}
	var made_all: Array = []
	var items: Array = []
	# (nothing is laid under a book open on the desk, where it would be taken off, [method generate]: things lie round it, and
	# one set down never sends another under it)
	var under: Array = []
	if c.get("clear") is Vector2:
		under.append(Layout.box(-(c["clear"] as Vector2), c["clear"]))
	for i in things.size():
		var t: Dictionary = things[i]
		var made := Props.build(t["thing"], t["materials"], hash([seed, "desk thing", String(t["kind"])]))
		var row := row_of(String(t["kind"]))
		var kept := bool(row.get("kept", false))
		# (a kept prop at the size it was kept at; any thing as large as a hand made it, [DeskLookPart] `sizes`)
		var own: Variant = sizes.get(String(t["kind"]))
		var times := clampf(float(own), SIZED.x, SIZED.y) if own is float or own is int else 1.0
		if kept or not is_equal_approx(times, 1.0):
			made = PropMakes.fitted(made, (float((t["thing"] as Dictionary).get("scale", 1.0)) if kept else 1.0) * times, [])
		made_all.append(made)
		var foot: AABB = made["size"]
		if row.has("foot"):
			var f := float(row["foot"])
			foot = AABB(Vector3(-f, 0.0, -f), Vector3(f * 2.0, foot.size.y, f * 2.0))
		var burns := bool(row.get("lit", false)) or (kept and not (made["wicks"] as Array).is_empty())
		var tall := bool(row["tall"]) or (kept and foot.size.y >= float(c["tall_h"]))
		items.append({"size": foot, "rng": _rng(seed, "pack " + String(t["kind"])),
			"class": "lit" if burns else ("tall" if tall else "flat"), "show": kept, "avoid": under,
			"face": Layout.face_of(t["thing"], String(row.get("face", "")))})
	# what is in the way: the pens lying by the pad (corners, with half the gap)
	var placed: Array = []
	for j in maxi(1, int(look.get("pens", 1))):
		var pen := pen_rest(look, face, j, c)
		var nib := Vector2((pen["nib"] as Vector3).x, (pen["nib"] as Vector3).z)
		var top := Vector2((pen["top"] as Vector3).x, (pen["top"] as Vector3).z)
		var side := (top - nib).orthogonal().normalized() * (0.006 + pack_gap * 0.5)
		var along := (top - nib).normalized() * 0.006
		placed.append(PackedVector2Array([nib - along - side, top + along - side, top + along + side, nib - along + side]))
	# what a hand placed ([DeskLookPart] `places`) lies where it was put, anywhere on the top, and is in the others' way
	var reach := reach_in(look)
	var free: Array = []
	var free_items: Array = []
	var results: Array = []
	for i in things.size():
		var kind := String((things[i] as Dictionary)["kind"])
		var p: Variant = placed_by_hand(look, kind)
		if not (p is Vector2) or bool(row_of(kind).get("aims", false)):
			free.append(i)
			free_items.append(items[i])
			continue
		var at := Vector2(clampf((p as Vector2).x, reach.position.x, reach.end.x),
			clampf((p as Vector2).y, reach.position.y, reach.end.y))
		var th := _turned(look, kind, _read_way(kind, 0.0))
		var size: AABB = (items[i] as Dictionary)["size"]
		var half := Vector2(size.size.x, size.size.z) * 0.5
		var bare := PackedVector2Array()
		var wide := PackedVector2Array()
		for corner: Variant in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			bare.append(at + Layout.turned(half * corner, th))
			wide.append(at + Layout.turned((half + Vector2.ONE * pack_gap * 0.5) * corner, th))
		placed.append(wide)
		results.append({"i": i, "at": at, "turn": th, "bare": bare})
	var first_right := _rng(seed, "candle side").randf() < 0.5
	for got: Variant in Layout.pack(Layout.recipe(String(c["layout"]))["pack"], free_items, _names(c), placed, first_right):
		results.append((got as Dictionary).merged({"i": free[int(got["i"])]}, true))
	for got: Dictionary in results:
		var i := int(got["i"])
		var t: Dictionary = things[i]
		var made: Dictionary = made_all[i]
		var kind := String(t["kind"])
		var aims := bool(row_of(kind).get("aims", false))
		if not got.has("at") and not aims:
			print("ghost: desk - no room for %s; left off" % String(row_of(kind)["label"]))
			(made["node"] as Node).free()
			continue
		var size: AABB = (items[i] as Dictionary)["size"]
		var half := Vector2(size.size.x, size.size.z) * 0.5
		var mid := Vector2(size.position.x, size.position.z) + half
		var at: Vector2 = lamp_stand(look) if aims else got["at"]
		# (its footprint the same rectangle turned half round: what reads may face the writer)
		var th := _turned(look, kind, _read_way(kind, float(got.get("turn", 0.0))))
		var node: Node3D = made["node"]
		node.set_meta("kind", kind)
		node.set_meta("at", Vector3(at.x, at.y, th))
		node.set_meta("foot", got.get("bare", PackedVector2Array()))
		if not (t.get("engraving", {}) as Dictionary).is_empty():
			_engrave(node, t["engraving"])
		if t.get("writing") is Dictionary:
			_write(node, t["writing"], th, look.get("ink", Color(0.1, 0.1, 0.12)), _rng(seed, "card writing"))
		node.rotation.y = th
		var off := Layout.turned(mid, th)
		node.position = Vector3(at.x - off.x, face + (Tables.LAYER_FLOOR + 0.0001 if mat.has_point(at) else 0.0), at.y - off.y)
		_aim(made, kind, face, DeskLight.paper_lum(look))
		root.add_child(node)
		things_out.append({"key": kind, "role": kind, "made": made})
		if not (made["wicks"] as Array).is_empty():
			lit.append({"node": node, "wicks": made["wicks"], "flames": made.get("flames", []), "glows": made["glows"],
				"meshes": made["meshes"]})


## Where on the desk a lamp of look [param look] stands: back from where its light hangs (the look's `lamp` `at`, the place its
## number has always lit the desk from) by as far as its make reaches its head out over the work ([constant LAMP_REACH]), so its
## light falls from where it did.
static func lamp_stand(look: Dictionary) -> Vector2:
	var at: Vector3 = (look.get("lamp", {}) as Dictionary).get("at", Vector3(-0.5, 0.6, -0.2))
	var flat := Vector2(at.x, at.z)
	return flat + flat.normalized() * LAMP_REACH if flat.length() > 1e-3 else Vector2(-LAMP_REACH, 0.0)


## How far a desk lamp's make reaches its head out from its base (m): the shipped lamp's gooseneck.
const LAMP_REACH := 0.32


## A thing of [param kind] that `aims` ([constant THINGS]) as [method Props.build] made it ([param made]), turned where it stands
## so its front (its make's +z: a lamp's head reaching over) faces the work at the pad's middle, on the desk's face [param face];
## each light it throws aimed there from where it is, as strong as paper [param paper] light takes where it falls hardest, as a
## candle at most is ([constant DeskLight.PAGE_HEAT]): the page lit as brightly wherever the lamp stands, never burnt out. Off the
## tree: placed by the transforms under it.
static func _aim(made: Dictionary, kind: String, face: float, paper: float) -> void:
	if not bool((THINGS.get(kind, {}) as Dictionary).get("aims", false)):
		return
	var node: Node3D = made["node"]
	node.rotation.y = atan2(-node.position.x, -node.position.z)
	var bases := {}
	for e: Variant in made.get("lights", []):
		bases[(e as Dictionary)["node"]] = e
	var work := Vector3(0.0, face, 0.0)
	for n in node.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		var up := Transform3D.IDENTITY
		var at: Node = l.get_parent()
		while at != null and at != node:
			if at is Node3D:
				up = (at as Node3D).transform * up
			at = at.get_parent()
		var parent := node.transform * up
		var from := parent * l.position
		if (work - from).length() < 1e-3:
			continue
		var want := Basis.looking_at(work - from, Vector3.UP if absf((work - from).normalized().y) < 0.99 else Vector3.FORWARD)
		l.basis = parent.basis.inverse() * want
		var most := DeskLight.PAGE_HEAT / maxf(paper * DeskLight.page_field(from - work).y, 1e-4)
		l.light_energy = most
		if bases.has(l):
			(bases[l] as Dictionary)["energy"] = most


## Thing [param kind]'s turn: as the note set it ([param look]'s `turns`, degrees; 0 its front to the writer), else [param drawn]
## (radians), as the desk's number laid it.
static func _turned(look: Dictionary, kind: String, drawn: float) -> float:
	var t: Variant = (look.get("turns", {}) as Dictionary).get(kind) if look.get("turns") is Dictionary else null
	return deg_to_rad(float(t)) if t is float or t is int else drawn


## Thing [param kind] turned [param th] (radians about the upright), or half a turn more where it `reads` ([constant THINGS]) and
## its front would face away from the writer: a stack's titles read from the writer's seat.
static func _read_way(kind: String, th: float) -> float:
	return th + PI if bool((THINGS.get(kind, {}) as Dictionary).get("reads", false)) and cos(th) < 0.0 else th


## Whether candle [param k] of the desk of [param seed] stands beside the pad's right ([constant CANDLE_RIGHT]) or its left
## ([constant CANDLE_BAND]): the first's side drawn even, each after it on the other side from the last.
static func _candle_right(seed: int, k: int) -> bool:
	return (_rng(seed, "candle side").randf() < 0.5) != (k % 2 == 1)


## The names the desk's layout reads ([constant LAYOUT]): what it is told ([param c], [method told_of]) and the pad's size.
static func _names(c: Dictionary) -> Dictionary:
	return c.merged({"pad_w": LegalPad.W, "pad_h": LegalPad.H, "pad_half_w": LegalPad.W * 0.5, "pad_half_h": LegalPad.H * 0.5,
		"binding": LegalPad.BIND_W})


## Where the pen lies when nobody holds it (a letter's, before its writer picks it up, [LetterPart]): beside the pad's
## right edge, its top toward the writer and turned a little out from the pad - as a right hand sets it down and picks it
## up again ([constant Pen.UP]) - on the desk or on the mat there. `{nib, top}`, the ends of its axis on the
## surface under it (meters, the pad's frame, [param face] the desk's face; the pen's own radius is the format's).
##
## Pen [param k] of a letter's (`look["pens"]` of them, [constant PEN_APART]): beside the first, further out.
static func pen_rest(look: Dictionary, face: float, k := 0, cfg := {}) -> Dictionary:
	var rest: Dictionary = (look["pen"] as Dictionary)["rest"]
	var nib: Vector2 = rest["nib"]
	var turn := float(rest["turn"])
	if k > 0:
		var c := cfg if not cfg.is_empty() else _told_in(look)
		var r := _rng(int((look["pen"] as Dictionary).get("seed", 0)), "pen %d" % k)
		nib += Vector2(float(c["pen_apart"]) * float(k), r.randf_range(-float(c["pen_shift"]), float(c["pen_shift"])))
		turn += deg_to_rad(r.randf_range(-float(c["pen_sway"]), float(c["pen_sway"])))
	var top := nib + Vector2(sin(turn), cos(turn)) * PEN_LONG
	var mat := _mat_rect(Tables.sanitize(look["top"], look["layers"], look["materials"], []))
	var y := face + (Tables.LAYER_FLOOR + 0.0001 if mat.has_point((nib + top) * 0.5) else 0.0)
	return {"nib": Vector3(nib.x, y, nib.y), "top": Vector3(top.x, y, top.y)}


## The pens' places (`look["pens"]` of them, one by default), as [method _placed] keeps things off them: `[x, z,
## reach]` along each, a pen's width apart.
static func _pen_taken(look: Dictionary, face: float, cfg := {}) -> Array:
	var out: Array = []
	for j in maxi(1, int(look.get("pens", 1))):
		var pen := pen_rest(look, face, j, cfg)
		var n := int(ceil(PEN_LONG / 0.01))
		for k in n + 1:
			var p := (pen["nib"] as Vector3).lerp(pen["top"], float(k) / float(n))
			out.append(Vector3(p.x, p.z, 0.006))
	return out


## Where the desk mat lies (meters, the pad's frame), or an empty rect: no mat.
static func _mat_rect(spec: Dictionary) -> Rect2:
	for l: Variant in spec.get("layers", []):
		var at: Array = (l as Dictionary).get("at", [0.0, 0.0]) if (l as Dictionary).get("at") is Array else [0.0, 0.0]
		var size: Array = (l as Dictionary)["size"]
		var c := Vector2(float(at[0]), float(at[1])) * 0.01
		var half := Vector2(float(size[0]), float(size[1])) * 0.005
		return Rect2(c - half, half * 2.0)
	return Rect2()


## Where a thing stands (x, z meters from the pad's middle), [param rad] its reach, [param tall] whether it stands up, clear of
## the things [param taken] ([x, z, reach]), somewhere in [param within] (its middle; the whole of it within the desk's [constant
## REACH], a candle's [constant CANDLE_BAND]); (INF, INF) when no place is found - by the desk's layout ([constant LAYOUT]'s
## `scatter`, [method Layout.scatter]): never on the pad nor behind it (where turned pages lie), a tall one never close beside it
## nor in front.
static func _placed(r: RandomNumberGenerator, rad: float, tall: bool, taken: Array, within := REACH, cfg := {}) -> Vector2:
	var c := cfg if not cfg.is_empty() else told_of({})
	return Layout.scatter(Layout.recipe(String(c["layout"]))["scatter"], r, rad, tall, taken, within, within
		== (c["reach"] as Rect2),
		_names(c))


## How far [param foot] lies from the pad's edge (meters; it never lies on it) - on the right, from the lane past it where the pen
## taps the desk ([constant TAP_LANE]), so neither side is nearer: the `near` the desk's layout packs by ([constant LAYOUT]).
static func _gap(foot: PackedVector2Array, cfg := {}) -> float:
	var c := cfg if not cfg.is_empty() else told_of({})
	return Layout.gap_to(foot, Layout.rect(Layout.recipe(String(c["layout"]))["pack"]["score"]["near"], _names(c)))


## A random number generator of its own for each kind of choice ([param what]) on the desk of
## [param seed].
static func _rng(seed: int, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["desk-look", seed, what])
	return r


## One of [param options] ([[value, weight], ...]), by weight.
static func _pick(r: RandomNumberGenerator, options: Array) -> Variant:
	var total := 0.0
	for o: Variant in options:
		total += float((o as Array)[1])
	var x := r.randf() * total
	for o: Variant in options:
		x -= float((o as Array)[1])
		if x <= 0.0:
			return (o as Array)[0]
	return (options[options.size() - 1] as Array)[0]


static func _hex(c: Color) -> String:
	return "#" + c.to_html(false)


## A lamp's color at [param k] kelvin (Tanner Helland's fit to blackbody colors).
static func _kelvin(k: float) -> Color:
	var t := k / 100.0
	var red := 1.0 if t <= 66.0 else clampf(329.698727446 * pow(t - 60.0, -0.1332047592) / 255.0, 0.0, 1.0)
	var green := clampf((99.4708025861 * log(t) - 161.1195681661) / 255.0, 0.0, 1.0) if t <= 66.0 \
		else clampf(288.1221695283 * pow(t - 60.0, -0.0755148492) / 255.0, 0.0, 1.0)
	var blue := 1.0 if t >= 66.0 \
		else (0.0 if t <= 19.0 else clampf((138.5177312231 * log(t - 10.0) - 305.0447927307) / 255.0, 0.0, 1.0))
	return Color(red, green, blue)
