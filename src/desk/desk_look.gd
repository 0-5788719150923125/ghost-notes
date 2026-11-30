extends RefCounted
class_name DeskLook

## DeskLook - what an episode's desk is made of and how it is lit, drawn from its seed ([DeskFormat]): the pad's paper,
## rules and binding, the ink, the pen, the desk's top and a mat on it, the lamp, and a few things lying about.
##
## The top is built as the card table's is ([Tables]: boards with their grain and seams, stone, lacquer, leather or baize,
## the relief raked by the lamp), a mat may lie under the pad ([constant Tables.FABRICS]), and each thing on the desk is its
## role's prop, shipped in data/props ([PropMakes], [method _shipped]) and built as the card table's are ([Props]); a prop kept
## in the library may play it instead (`makes`). Every value is drawn from a range, each kind of choice from its own hash of the
## seed ([method _rng]), so adding a choice never moves the others.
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
## DeskFormat.PARK]), nothing tall in front of it, where the camera looks over it ([method _placed]), and nothing where
## the pen lies before a letter's writer picks it up ([method pen_rest]).

## The things a desk may have. `tall`: kept back from the pad (it would stand in the pen's or the camera's way); `weight`: how
## often it is chosen among the things lying about - none for a candle, which its desk's mood sets down ([constant
## Surroundings.LIGHTS]), and none for what is only ever chosen ([method of]'s `picks`); `lit`: it burns; `layer`: it lies under
## the pad, not on the desk ([method _desk]); `face`: the material of what must be seen of it, kept in the frame before the rest
## ([method _pack]; a dog tag's bone, its chain may hang past the edge).
const THINGS := {
	"mug": {"label": "a mug", "blurb": "A glazed mug, often with coffee or tea in it, its handle any way round.", "tall": true,
		"weight": 3.0},
	"pencil": {"label": "a pencil", "blurb": "A hexagonal pencil lying down, sharpened, an eraser in a metal band at its end.",
		"tall": false, "weight": 3.0},
	"pencil_cup": {"label": "a cup of pencils", "blurb": "A cup holding a few pencils, leaning.", "tall": true, "weight": 1.5},
	"eraser": {"label": "an eraser", "blurb": "A block eraser, its edges worn round.", "tall": false, "weight": 2.0},
	"books": {"label": "books", "blurb": "One to three hardbacks lying in a stack, each a little askew.", "tall": false,
		"weight": 2.5},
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
	"dog_tag": {"label": "a dog tag", "blurb": "A flat, polished steel tag cut in the shape of a dog's bone, a V of two straight struts at the middle of its edge cast with it and a long fine chain through it - dropped beside it in a heap, its clasp along it.", "tall": false, "weight": 0.0, "face": "tag"},
	"mat": {"label": "a desk mat", "blurb": "A mat of felt, wool, linen or cotton under the pad, now and then with a border.",
		"tall": false, "weight": 0.0, "layer": true},
}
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
## What the Letter's widest framing sees of the desk ([constant LetterFormat.LETTER_WIDE] through [constant
## DeskFormat.VFOV]'s narrow lens at 16:9, its corners cast onto the desk: 56 cm across at the binding, 52 at the frame's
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
## the pen taps the desk ([constant LetterFormat.TAP_SPOTS] `desk`, 2 cm out). Past the lane the pen's rest is kept clear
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
## this much (degrees from straight toward the writer), and as long as [DeskFormat] builds it, nib to top. The wide
## framing sees it beside the page's upper half.
const PEN_OFF := Vector2(0.024, 0.04)
const PEN_AT := Vector2(-0.125, -0.095)
const PEN_TURN := Vector2(4.0, 16.0)
const PEN_LONG := 0.155
## A pen for each ink (a letter's, [constant LetterScript.SWAP]): the others lie beside the first, each this much further
## out from the pad (meters), set down a little differently - this much along it and turned this much (at most, either way).
const PEN_APART := 0.026
const PEN_SHIFT := 0.012
const PEN_SWAY := 4.0
## A dog tag's name ([method tag_name]): the share of tags engraved; the salt of the generator that names them (a fixed
## number: tests/desk/letter_check.gd holds the resulting name by its digest, so the name is never written in the code),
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

static var _card_fonts := {}     # a hand -> its font for a card ([method _card_font])

## WHAT A DEFINITION MAY TELL THE DESK IT DRESSES - its set part's `generated` ([constant SetPart.GENERATORS] `desk`): each of
## the numbers above as a row, its default the constant, so one format's desk stands its things otherwise than another's
## ([method told_of]). `type`: `pair` `[a, b]`, `rect` `[x, z, width, depth]` (meters from the pad's middle), `points` `[[x, z],
## ...]`, `weights` `[[how many, weight], ...]`, `float`, `int`.
const FIELDS := {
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
	"pack_tries": {"label": "Places tried", "type": "int", "default": PACK_TRIES,
		"blurb": "How many places are tried for each chosen thing."},
	"pack_gap": {"label": "Gap", "type": "float", "default": PACK_GAP, "blurb": "The gap kept between two things (meters)."},
	"pack_sway": {"label": "Long things turned", "type": "float", "default": PACK_SWAY,
		"blurb": "How far a long thing lying along the pad turns off it (radians, either way)."},
	"pack_seen": {"label": "Kept in the frame", "type": "float", "default": PACK_SEEN,
		"blurb": "What a thing wholly out of the seen stretch costs a place, against its distance from the paper (meters)."},
	"pack_jitter": {"label": "Spread among the best", "type": "float", "default": PACK_JITTER,
		"blurb": "The seeded spread among the best places (meters)."},
	"pack_edge": {"label": "Past the edge", "type": "float", "default": PACK_EDGE,
		"blurb": "What any of a thing out of the seen stretch costs it beside its share (meters)."},
	"pack_right": {"label": "Leaning right", "type": "float", "default": PACK_RIGHT,
		"blurb": "How often a thing leans to the pad's right."},
	"pack_side": {"label": "The other side", "type": "float", "default": PACK_SIDE,
		"blurb": "What lying on the side a thing does not lean to costs it (meters)."},
	"pack_askew": {"label": "Askew", "type": "float", "default": PACK_ASKEW,
		"blurb": "How often a long thing lies at any angle rather than along the pad."},
	"tap_lane": {"label": "The pen's lane", "type": "float", "default": TAP_LANE,
		"blurb": "The lane kept clear beside the pad's right edge, where the pen taps the desk (meters)."},
	"pad_room": {"label": "Room round the pad", "type": "float", "default": PAD_ROOM,
		"blurb": "How far from the pad's edges a thing keeps (meters)."},
	"tall_left": {"label": "Tall things, left", "type": "float", "default": TALL_LEFT,
		"blurb": "How far left of the pad's middle a tall thing keeps back (meters)."},
	"tall_right": {"label": "Tall things, right", "type": "float", "default": TALL_RIGHT,
		"blurb": "How far right of the pad's middle a tall thing keeps back, where the pen leans out (meters)."},
	"tall_h": {"label": "Tall from", "type": "float", "default": TALL_H,
		"blurb": "A thing this high or higher is tall, whatever its row says (meters)."},
	"pen_off": {"label": "The pen out", "type": "pair", "default": PEN_OFF,
		"blurb": "How far right of the pad's right edge the pen's nib lies, the least and the most (meters)."},
	"pen_at": {"label": "The pen along", "type": "pair", "default": PEN_AT,
		"blurb": "How far from the pad's middle toward the reader the pen's nib lies, the least and the most (meters)."},
	"pen_turn": {"label": "The pen turned", "type": "pair", "default": PEN_TURN,
		"blurb": "How far the pen's body is turned out from the pad, the least and the most (degrees)."},
	"pen_apart": {"label": "Pens apart", "type": "float", "default": PEN_APART,
		"blurb": "How much further out each pen after the first lies (meters)."},
	"pen_shift": {"label": "Pens along", "type": "float", "default": PEN_SHIFT,
		"blurb": "How far along the pad each pen after the first may lie off the first (meters, either way)."},
	"pen_sway": {"label": "Pens turned", "type": "float", "default": PEN_SWAY,
		"blurb": "How far each pen after the first may be turned off the first (degrees, either way)."},
}
static var _unknown := {}
static var _unknown_lock := Mutex.new()


## [param told] (a definition's `generated`, [constant FIELDS]) over the rows' defaults, each as the code takes it: a `pair` a
## Vector2, a `rect` a Rect2, `points` Vector2s. A value of the wrong shape is its default; a name no row has is an error, said
## once.
static func told_of(told: Dictionary) -> Dictionary:
	var out := {}
	for k in FIELDS:
		var row: Dictionary = FIELDS[k]
		var v: Variant = _as_told(String(row["type"]), told[k]) if told.has(k) else null
		out[k] = v if v != null else row["default"]
	for k in told:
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
			for q in v:
				if not (q is Array) or (q as Array).size() != 2:
					return null
				pts.append(Vector2(float(q[0]), float(q[1])))
			return pts
		"weights":
			if not (v is Array) or (v as Array).is_empty():
				return null
			var ws: Array = []
			for q in v:
				if not (q is Array) or (q as Array).size() != 2:
					return null
				ws.append([int(q[0]), float(q[1])])
			return ws
		"float":
			return float(v) if v is float or v is int else null
		"int":
			return int(v) if v is float or v is int else null
	return null


## What [param f]'s definition tells the desk it dresses: its set part's `generated` ([constant FIELDS]), {} where it says
## nothing.
static func told_by(f: Format) -> Dictionary:
	var sp := f.part(SetPart) as SetPart if f != null else null
	var told: Variant = sp.setting("generated") if sp != null else null
	return told if told is Dictionary else {}


## What a desk's look was drawn with ([method of]'s `told`, kept in the look where it says anything), read over the defaults.
static func _told_in(look: Dictionary) -> Dictionary:
	return told_of(look.get("told", {}) if look.get("told") is Dictionary else {})


## The look of the desk with seed [param seed]: `paper`, `rule`, `margin`, `ink`, `binding`, `board` (colors); `pen` ({body, trim,
## rest - its nib and turn, [method pen_rest]}); `lamp` ({color, energy, at, share - of it on}); `fill` (a color); `mood`
## ([constant Surroundings.LIGHTS]) and `light` (the room's, [method Lights.sanitize]d); `top` and `layers` ([Tables]' spec,
## `materials` its materials) and `things` ([{kind, thing, materials}], not yet placed - [method dress] places them; the candles
## first).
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
		"at": Vector3(r.randf_range(-0.7, -0.42), r.randf_range(0.82, 1.1), r.randf_range(-0.42, -0.08))}
	out["fill"] = Color.from_hsv(r.randf_range(0.55, 0.65), r.randf_range(0.1, 0.25), r.randf_range(0.8, 0.95))
	r = _rng(seed, "mood")
	var weights: Array = []
	for k in Surroundings.LIGHTS:
		weights.append([k, float((Surroundings.LIGHTS[k] as Dictionary)["weight"])])
	var mood := String(picks.get("mood", ""))
	if not Surroundings.LIGHTS.has(mood):
		mood = String(_pick(r, weights))
	out["mood"] = mood
	(out["lamp"] as Dictionary)["share"] = float((Surroundings.LIGHTS[mood] as Dictionary)["lamp"])
	out["light"] = Lights.sanitize(_light(seed, mood, cfg))
	var chosen: Variant = picks.get("things")
	var desk := _desk(seed, ("mat" in (chosen as Array)) if chosen is Array else null)
	out["top"] = desk["top"]
	out["layers"] = desk["layers"]
	out["materials"] = desk["materials"]
	if chosen is Array:
		out["things"] = _chosen(seed, mood, chosen, String(picks.get("card_text", "")), String(picks.get("hand", "")))
		out["picked"] = true
	else:
		out["things"] = _candles(seed, mood) + _things(seed, cfg)
	out["things"] = _played(out["things"], picks.get("makes", {}) if picks.get("makes") is Dictionary else {})
	return out


## [param things] (a desk's, [method of]) each played by the prop [param makes] keeps for its kind (`{kind: {kept: name}}`, a desk
## thing refined - [method DeskRows.set_make]): its parts and materials the kept one's, its kind, writing and engraving its own -
## the words laid out on the card it is now ([method _card_of]). A name the library lacks is the desk's own.
static func _played(things: Array, makes: Dictionary) -> Array:
	if makes.is_empty():
		return things
	var out: Array = []
	for t in things:
		var entry: Dictionary = t
		var m: Variant = makes.get(String(entry.get("kind", "")))
		var e := ThingLibrary.read(String((m as Dictionary).get("kept", ""))) if m is Dictionary else {}
		if not e.is_empty():
			var safe := Props.sanitize({"things": [e["thing"]], "materials": e["materials"]}, ["#888888"])
			if not (safe["things"] as Array).is_empty():
				entry = entry.duplicate()
				entry["thing"] = (safe["things"] as Array)[0]
				entry["materials"] = safe["materials"]
				var card: Variant = _card_of(entry["thing"])
				if entry.get("writing") is Dictionary and card is Vector3:
					entry["writing"] = (entry["writing"] as Dictionary).merged({"card": card}, true)
		out.append(entry)
	return out


## The props kept that play a document's desk things ([param cfg]'s `makes`), each a [constant THINGS] kind played by `{kept:
## name}` with the version it was chosen at (`v`, [method PropMakes.chosen]); any other dropped.
static func makes_of(cfg: Dictionary) -> Dictionary:
	var out := {}
	var m: Dictionary = cfg["makes"] if cfg.get("makes") is Dictionary else {}
	for k in m:
		var c: Variant = m[k]
		if THINGS.has(String(k)) and c is Dictionary and (c as Dictionary).get("kept") is String \
			and not String(c["kept"]).strip_edges().is_empty():
			out[String(k)] = {"kept": String(c["kept"])}
			if (c as Dictionary).get("v") is String:
				out[String(k)]["v"] = String(c["v"])
	return out


## What a document's `letter` chose for its desk ([LetterRows]): `things` and `makes` where it carries them, what is written on
## its index cards (`card_text`) with the hand it is written in, and its light (`mood`) where the document's [param environment]
## chooses one ([constant Surroundings.LIGHTS], the Environment card's) - [method of]'s `picks`.
static func picks_of(letter: Dictionary, environment: Variant = {}) -> Dictionary:
	var out := {}
	if letter.get("things") is Array:
		out["things"] = (letter["things"] as Array).duplicate()
	var light := Surroundings.preset_of(environment)
	if Surroundings.LIGHTS.has(light):
		out["mood"] = light
	var card := String(letter.get("card_text", "")).strip_edges()
	if not card.is_empty():
		out["card_text"] = card
		out["hand"] = Handwriting.of(String(letter.get("hand", "")))
	var makes := makes_of(letter)
	if not makes.is_empty():
		out["makes"] = makes
	return out


## What [param look] has on it, by [constant THINGS] key in its order - the mat among them when one lies under the pad:
## what the Letter's rows show ticked for a desk it has chosen nothing for.
static func kinds(look: Dictionary) -> Array:
	var have := {}
	for t in look.get("things", []):
		have[String((t as Dictionary)["kind"])] = true
	if not (look.get("layers", []) as Array).is_empty():
		have["mat"] = true
	var out: Array = []
	for k in THINGS:
		if have.has(k):
			out.append(k)
	return out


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
			night_sky["strength"] = r.randf_range(0.03, 0.06)
			out["sky"] = night_sky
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
## mat_chosen] says so, or now and then when it is null (nothing chosen) - its look drawn the same either way.
static func _desk(seed: int, mat_chosen: Variant = null) -> Dictionary:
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
	var mats := {"the desk": Props.sanitize_material(mat, String(mat["color"]))}
	return {"top": top, "layers": layers, "materials": mats}


## The things on the desk with seed [param seed], as the set dresser would write them ([Props]): each
## `{kind, thing, materials}`, made safe.
static func _things(seed: int, cfg: Dictionary) -> Array:
	var r := _rng(seed, "things")
	var n := int(_pick(r, cfg["fills"]))
	var weights: Array = []
	for k in THINGS:
		if float((THINGS[k] as Dictionary)["weight"]) > 0.0:
			weights.append([k, float((THINGS[k] as Dictionary)["weight"])])
	var out: Array = []
	var had := {}
	for i in n:
		var kind := String(_pick(r, weights))
		if had.has(kind) and kind not in ["pencil", "clips"]:
			continue
		had[kind] = true
		var spec := _shipped(kind, -1)
		var safe := Props.sanitize(spec, ["#888888"])
		if (safe["things"] as Array).is_empty():
			continue
		out.append({"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return out


## The things chosen for the desk of [param seed] ([param kinds], [constant THINGS] keys; the mat is the top's, [method
## _desk]): each once, in [constant THINGS]' order, the candles first as [method dress] places them, each its role's prop
## ([method _shipped]). A desk lit by candles ([constant Surroundings.LIGHTS] `leads`) and given none has a taper set down, since
## its page would have no light of its own. The index cards carry [param card] written on them in [param hand] (`writing`,
## [method _write]).
static func _chosen(seed: int, mood: String, kinds: Array, card := "", hand := "") -> Array:
	var want := {}
	var lit := false
	for k in kinds:
		var row: Dictionary = THINGS.get(String(k), {})
		if not row.is_empty() and not bool(row.get("layer", false)):
			want[String(k)] = true
			lit = lit or bool(row.get("lit", false))
	if bool((Surroundings.LIGHTS[mood] as Dictionary)["leads"]) and not lit:
		want["taper"] = true
	var out: Array = []
	for burning in [true, false]:
		for kind in THINGS:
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
	return out


## What one of the desk's things is written as before it is built: `{things, materials}`, its role's prop with what the desk of
## [param seed] puts on it - what the Props card pictures it as ([DeskProps]).
static func spec_of(kind: String, seed: int) -> Dictionary:
	return _shipped(kind, seed)


## Thing [param kind]'s own make: its role's prop shipped in data/props ([constant PropMakes.ROLES] `own`), `{things, materials}`
## - with the index cards' [param written] words on them (`writing`) and a dog tag's name, drawn from the desk's [param seed],
## engraved where its prop says (`engraving`, [method tag_name]; never a name kept in the prop).
static func _shipped(kind: String, seed: int, written := "") -> Dictionary:
	var o := PropMakes.own_of(kind)
	if o.is_empty():
		return {"things": [], "materials": {}}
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
## syllables, as the tablet names its apps ([method TabletFormat.made_up]), from a generator of its own salted with
## [constant TAG_NAME_SALT].
static func tag_name(seed: int) -> String:
	var r := _rng(seed, "tag name %d" % TAG_NAME_SALT)
	if r.randf() >= TAG_NAMED:
		return ""
	return TabletFormat.made_up(r)


## A name engraved on a thing's face ([param e], `{text, at, cap, wide}` - centimeters in the thing's own space): plain
## capitals lying flat on it, dark as a cut in polished steel, their tops toward the V so they read as the tag hangs.
## Godot's own [Label3D] in its fallback face.
static func _engrave(node: Node3D, e: Dictionary) -> void:
	var label := Label3D.new()
	label.name = "engraving"
	label.text = String(e["text"])
	label.font = ThemeDB.fallback_font
	label.font_size = ENGRAVE_PX
	label.outline_size = 0
	label.modulate = ENGRAVE_COLOR
	label.shaded = true
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# its capitals the cap height asked, never wider than the bone's middle allows
	var wide := label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ENGRAVE_PX).x
	var cap := label.font.get_ascent(ENGRAVE_PX) * 0.72
	label.pixel_size = minf(float(e["cap"]) * 0.01 / maxf(cap, 1.0), float(e["wide"]) * 0.01 / maxf(wide, 1.0))
	# a hair off the face, casting nothing: a fifth of a millimeter is hidden by the plate, half a millimeter shows (far
	# under a pixel from any camera)
	label.position = (e["at"] as Vector3) * 0.01 + Vector3(0.0, ENGRAVE_LIFT, 0.0)
	label.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(label)


## Words written on the top index card ([param w], `{text, card, hand}` - the card's size in centimeters, as its prop
## builds it about its middle): in the letter's hand ([constant NotebookLayout.HANDS]' font) and [param ink], from the
## card's top left inside [constant CARD_MARGIN], turned a hair off square ([constant CARD_TILT], from [param r]). As the
## pad is written: the hand's size ([method Handwriting.size_px]) on a pixel of the pad's page ([constant DeskScript.PH] to
## [constant LegalPad.H]), its lines a rule apart ([constant DeskScript.RULE]), smaller where a line is too long for the
## card (to [constant CARD_LEAST] of it), then wrapped, and smaller again only where the lines overrun it; rastered finer, a
## glyph's thin strokes are averaged away by its mipmaps from across the desk. The writing is turned on the card by the
## quarter turn that leaves it nearest upright from the writer's seat, however the number turned the card ([param turn],
## its node's `rotation.y`). Godot's own [Label3D], as the dog tag's name is.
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
	var pad := LegalPad.H / DeskScript.PH
	var size := pad
	var widest := 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	for _smaller in 80:
		var long := widest * size > room.x and size > pad * CARD_LEAST
		if not long and card_lines(font, text, room.x / size, px) * DeskScript.RULE * size <= room.y:
			break
		size *= 0.97
	var label := Label3D.new()
	label.name = "writing"
	label.text = text
	label.font = font
	label.font_size = px
	label.line_spacing = DeskScript.RULE - font.get_height(px)
	label.outline_size = 0
	label.modulate = ink
	label.shaded = true
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = room.x / size
	label.pixel_size = size
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


## The font [param hand] is written in on a card ([constant NotebookLayout.HANDS]' own), its glyphs with mipmaps: a card is
## seen from across the desk, several of a glyph's pixels to one of the screen's.
static func _card_font(hand: String) -> Font:
	var key := Handwriting.of(hand)
	if not _card_fonts.has(key):
		var f := (load(String(NotebookLayout.HANDS[key]["regular"])) as FontFile).duplicate() as FontFile
		f.generate_mipmaps = true
		_card_fonts[key] = f
	return _card_fonts[key]


## The desk as a set generator ([constant SetPart.GENERATORS] `desk`): [param inputs] `{look, seed, face}` dressed ([method
## dress]), nothing left lying within [param told]'s `clear` (`[x, z]`, half the stretch round the pad's middle a book open on it
## covers): `{root, things: [{key, role, made}], lit}`, each thing its kind's role. Touches no tree.
static func generate(inputs: Dictionary, told: Dictionary) -> Dictionary:
	var face := float(inputs.get("face", LegalPad.DESK_Y))
	var look: Dictionary = inputs["look"]
	var cfg := told_of((look.get("told", {}) as Dictionary).merged(told, true) if look.get("told") is Dictionary else told)
	var dressed := dress(look, int(inputs.get("seed", 1)), face, cfg)
	var clear: Variant = cfg["clear"]
	if clear is Vector2:
		var half: Vector2 = clear
		var kept: Array = []
		for t in dressed["things"]:
			var n: Node3D = (t as Dictionary)["made"]["node"]
			if absf(n.position.x) < half.x and absf(n.position.z) < half.y:
				(dressed["node"] as Node).remove_child(n)
				n.free()
			else:
				kept.append(t)
		dressed["things"] = kept
		dressed["lit"] = (dressed["lit"] as Array).filter(func(l: Dictionary) -> bool: return is_instance_valid(l.get("node")))
	return {"root": dressed["node"], "things": dressed["things"], "lit": dressed["lit"]}


## The desk, dressed: the top and what lies on it ([method Tables.build]) and every thing standing where [method _placed]
## puts it, under one node, the top's face at [param face] (the pad's frame, the pad's middle at x = z = 0). Built off the
## tree; the caller adds it. `{node, lit, things}`: `lit` the things that burn, each `{node, wicks, glows, meshes}` as [method
## Props.build] gives them (`wicks` in the thing's own space); `things` each thing on it, `{key, role, made}` (its kind, and what
## [method Props.build] made of it, placed).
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
	var taken := _pen_taken(look, face, c)
	var lit: Array = []
	var things: Array = []
	var mat := _mat_rect(spec)
	if bool(look.get("picked", false)):
		_pack(look, seed, face, root, taken, mat, lit, things, c)
		return {"node": root, "lit": lit, "things": things}
	for i in (look["things"] as Array).size():
		var t: Dictionary = look["things"][i]
		var made := Props.build(t["thing"], t["materials"], hash([seed, "desk thing", i]))
		var size: AABB = made["size"]
		var rad := 0.5 * Vector2(size.size.x, size.size.z).length()
		var tall := bool((THINGS[String(t["kind"])] as Dictionary)["tall"]) or size.size.y >= float(c["tall_h"])
		var near := bool((THINGS[String(t["kind"])] as Dictionary).get("lit", false))
		var r := _rng(seed, "place %d" % i)
		var right := near and _candle_right(seed, lit.size())
		var at := _placed(r, rad, (tall and not near) or right, taken, (c["candle_right"] if right else c["candle_band"]) if near
			else c["reach"], c)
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
		if String(t["kind"]) in ["pencil", "ruler"] and absf(at.x) < 0.2:
			node.rotation.y = PI * 0.5 + _rng(seed, "turn %d" % i).randf_range(-0.35, 0.35)
		root.add_child(node)
		things.append({"key": String(t["kind"]), "role": String(t["kind"]), "made": made})
		if not (made["wicks"] as Array).is_empty():
			lit.append({"node": node, "wicks": made["wicks"], "glows": made["glows"], "meshes": made["meshes"]})
	return {"node": root, "lit": lit, "things": things}


## A chosen desk's things packed in to the paper ([method _chosen]). The widest framing sees the stretch [constant SEEN],
## and while the pen writes the camera sees about four centimeters past the pad's sides. Each thing is tried at many places
## ([constant PACK_TRIES]), most snug against the pad, and set where it is closest to the paper and most in the wide frame,
## its footprint its own turned rectangle (a long thing lying along the pad), never the circle round it. Flat things first,
## smallest first; then what stands, kept back from the pad ([constant TALL_LEFT], [constant TALL_RIGHT]); and the candles
## last, wherever is left nearest their bands, since their light falls on the page from anywhere. Each thing leans to a side
## of the pad by the seed ([constant PACK_RIGHT]); nothing lies on the pad or behind it, in the lane beside its right edge
## where the pen taps the desk ([constant TAP_LANE]), or on the pens ([method pen_rest]), and nothing tall where the pen
## leans out and waits ([constant DeskFormat.PARK]). Each thing's tries are its own kind's ([method _rng]). Each is added
## under [param root], what burns to [param lit] and each thing to [param things_out] as [method dress] gives them.
static func _pack(look: Dictionary, seed: int, face: float, root: Node3D, taken: Array, mat: Rect2, lit: Array,
	things_out: Array, c: Dictionary) -> void:
	var tall_h := float(c["tall_h"])
	var pack_gap := float(c["pack_gap"])
	var pad_room := float(c["pad_room"])
	var tap_lane := float(c["tap_lane"])
	var tall_left := float(c["tall_left"])
	var tall_right := float(c["tall_right"])
	var reach_all: Rect2 = c["reach"]
	var pack_sway := float(c["pack_sway"])
	var pack_seen := float(c["pack_seen"])
	var things: Array = look["things"]
	var made_all: Array = []
	var rank: Array = []
	for i in things.size():
		var t: Dictionary = things[i]
		var made := Props.build(t["thing"], t["materials"], hash([seed, "desk thing", String(t["kind"])]))
		made_all.append(made)
		var size: AABB = made["size"]
		var row: Dictionary = THINGS[String(t["kind"])]
		var band := 2.0 if bool(row.get("lit", false)) else (1.0 if bool(row["tall"]) or size.size.y >= tall_h else 0.0)
		rank.append(band * 10.0 + size.size.x * size.size.z)
	var order: Array = range(things.size())
	order.sort_custom(func(a: int, b: int) -> bool: return float(rank[a]) < float(rank[b]))
	# what is in the way: the pens lying by the pad, then each thing as it is set down (corners, with half the gap)
	var placed: Array = []
	for j in maxi(1, int(look.get("pens", 1))):
		var pen := pen_rest(look, face, j, c)
		var nib := Vector2((pen["nib"] as Vector3).x, (pen["nib"] as Vector3).z)
		var top := Vector2((pen["top"] as Vector3).x, (pen["top"] as Vector3).z)
		var side := (top - nib).orthogonal().normalized() * (0.006 + pack_gap * 0.5)
		var along := (top - nib).normalized() * 0.006
		placed.append(PackedVector2Array([nib - along - side, top + along - side, top + along + side, nib - along + side]))
	var pad_top := -LegalPad.H * 0.5 - LegalPad.BIND_W
	var seen := PackedVector2Array(c["seen"])
	var forbid := [
		# the pad and the turned pages behind it, and beside its right edge the lane where the pen taps the desk
		_box(Vector2(-LegalPad.W * 0.5 - pad_room, -9.0), Vector2(LegalPad.W * 0.5 + tap_lane, LegalPad.H * 0.5 + pad_room)),
	]
	var tall_forbid := forbid + [
		# a tall thing keeps back from the pad's sides and from in front of it, where the camera looks over it
		_box(Vector2(-tall_left, -9.0), Vector2(tall_right, 9.0)),
		_box(Vector2(-9.0, LegalPad.H * 0.5 - 0.028), Vector2(9.0, 9.0)),
	]
	var candle_k := 0
	for i in order:
		var t: Dictionary = things[i]
		var made: Dictionary = made_all[i]
		var kind := String(t["kind"])
		var row: Dictionary = THINGS[kind]
		var size: AABB = made["size"]
		var burns := bool(row.get("lit", false))
		var tall := not burns and (bool(row["tall"]) or size.size.y >= tall_h)
		var half := Vector2(size.size.x, size.size.z) * 0.5
		var mid := Vector2(size.position.x, size.position.z) + half
		var long := maxf(half.x, half.y) > 1.6 * maxf(minf(half.x, half.y), 1e-4)
		# Its face, what must be seen of it ([constant THINGS] `face`; none: all of it): its rectangle in the thing's own space
		var shown := _face(t, row)
		var r := _rng(seed, "pack " + kind)
		var right := burns and _candle_right(seed, candle_k)
		candle_k += int(burns)
		# the side this thing leans to: it lies on the other only when its own has no better place
		var leans_right := r.randf() < float(c["pack_right"])
		var band: Rect2 = (c["candle_right"] if right else c["candle_band"]) if burns else Rect2()
		var written := t.get("writing") is Dictionary
		var best := {}
		for _try in int(c["pack_tries"]):
			# turned: a long thing mostly along the pad's side, either end first; any other half the time square to the pad,
			# as things are set down beside a page, and half any way round
			var th := r.randf() * TAU
			if long and r.randf() >= float(c["pack_askew"]):
				th = (PI * 0.5 if half.x > half.y else 0.0) + r.randf_range(-pack_sway, pack_sway) \
					+ (PI if r.randf() < 0.5 else 0.0)
			elif not long and r.randf() < 0.5:
				th = PI * 0.5 * float(r.randi_range(0, 3)) + r.randf_range(-pack_sway, pack_sway)
			var reach := Vector2.ZERO
			for corner in [Vector2(half.x, half.y), Vector2(half.x, -half.y)]:
				var w := _turned(corner, th)
				reach = reach.max(Vector2(absf(w.x), absf(w.y)))
			# Mostly snug beside the pad, on the side it leans to more often than not (or, for what stands, as near as it may
			# come; a candle, round its band), the rest anywhere it reaches
			var at := Vector2(r.randf_range(reach_all.position.x, reach_all.end.x), r.randf_range(reach_all.position.y,
				reach_all.end.y))
			var on_right := r.randf() < (0.7 if leans_right else 0.3)
			if r.randf() < 0.75:
				if burns:
					var around := band.grow(0.12)
					at = Vector2(r.randf_range(around.position.x, around.end.x), r.randf_range(around.position.y, around.end.y))
				elif on_right:
					var edge := LegalPad.W * 0.5 + tap_lane if not tall else tall_right
					at.x = edge + reach.x + 0.001 + pow(r.randf(), 2.0) * 0.18
				else:
					var edge := -LegalPad.W * 0.5 - pad_room if not tall else -tall_left
					at.x = edge - reach.x - 0.001 - pow(r.randf(), 2.0) * 0.18
			if at.y < pad_top - 0.3 or not reach_all.has_point(at):
				continue
			var foot := PackedVector2Array()
			var bare := PackedVector2Array()
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				foot.append(at + _turned((half + Vector2.ONE * pack_gap * 0.5) * (corner as Vector2), th))
				bare.append(at + _turned(half * (corner as Vector2), th))
			var clear := true
			for f in tall_forbid if tall or right else forbid:
				if _overlap(bare, f):
					clear = false
					break
			for f in placed:
				if clear and _overlap(foot, f):
					clear = false
			if not clear:
				continue
			var score := r.randf() * float(c["pack_jitter"])
			if burns:
				score += at.distance_to(band.get_center())
			else:
				# out of the frame at all costs a step, and then by how much: wholly in it wherever there is room
				var outside := 1.0 - _area(Geometry2D.intersect_polygons(bare, seen)) / maxf(_area([bare]), 1e-8)
				if shown.size.x > 0.0:
					# a face kept in the frame first, the rest of it after: a dog tag's chain may hang past the edge, its bone not
					var seen_face := PackedVector2Array()
					for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
						seen_face.append(at + _turned(shown.get_center() - mid + shown.size * 0.5 * (corner as Vector2), th))
					var rest := outside
					outside = 1.0 - _area(Geometry2D.intersect_polygons(seen_face, seen)) / maxf(_area([seen_face]), 1e-8)
					score += pack_seen * 0.25 * rest
				score += _gap(bare, c) + pack_seen * outside + (float(c["pack_edge"]) if outside > 0.01 else 0.0) \
					+ (float(c["pack_side"]) if (at.x > 0.0) != leans_right else 0.0)
			if best.is_empty() or score < float(best["score"]):
				best = {"score": score, "at": at, "turn": th, "foot": foot, "bare": bare}
		if best.is_empty():
			print("ghost: desk - no room for %s; left off" % String(row["label"]))
			(made["node"] as Node).free()
			continue
		placed.append(best["foot"])
		var at: Vector2 = best["at"]
		var node: Node3D = made["node"]
		node.set_meta("kind", kind)
		node.set_meta("foot", best["bare"])
		if not (t.get("engraving", {}) as Dictionary).is_empty():
			_engrave(node, t["engraving"])
		if written:
			_write(node, t["writing"], float(best["turn"]), look.get("ink", Color(0.1, 0.1, 0.12)), _rng(seed, "card writing"))
		node.rotation.y = float(best["turn"])
		var off := _turned(mid, float(best["turn"]))
		node.position = Vector3(at.x - off.x, face + (Tables.LAYER_FLOOR + 0.0001 if mat.has_point(at) else 0.0), at.y - off.y)
		root.add_child(node)
		things_out.append({"key": kind, "role": kind, "made": made})
		if not (made["wicks"] as Array).is_empty():
			lit.append({"node": node, "wicks": made["wicks"], "glows": made["glows"], "meshes": made["meshes"]})


## Whether candle [param k] of the desk of [param seed] stands beside the pad's right ([constant CANDLE_RIGHT]) or its left
## ([constant CANDLE_BAND]): the first's side drawn even, each after it on the other side from the last.
static func _candle_right(seed: int, k: int) -> bool:
	return (_rng(seed, "candle side").randf() < 0.5) != (k % 2 == 1)


## [param v] (x, z) turned [param th] about the vertical, as a node's `rotation.y` turns it.
static func _turned(v: Vector2, th: float) -> Vector2:
	var w := Basis(Vector3.UP, th) * Vector3(v.x, 0.0, v.y)
	return Vector2(w.x, w.z)


## An axis-aligned box from [param lo] to [param hi] as a polygon (x, z).
static func _box(lo: Vector2, hi: Vector2) -> PackedVector2Array:
	return PackedVector2Array([lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)])


## What must be seen of [param t] (a [constant THINGS] row [param row] with a `face`: the material of its parts that must be
## in the frame): their rectangle in the thing's own space (meters, x z) - or an empty one, all of it.
static func _face(t: Dictionary, row: Dictionary) -> Rect2:
	var material := String(row.get("face", ""))
	if material.is_empty():
		return Rect2()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in (t["thing"] as Dictionary)["parts"]:
		var part: Dictionary = p
		if String(part.get("material", "")) != material or not (part.get("points") is Array):
			continue
		var at: Vector3 = part.get("at", Vector3.ZERO) if part.get("at") is Vector3 else Vector3.ZERO
		for q in part["points"]:
			var v := (Vector2(at.x, at.z) + (q as Vector2)) * 0.01
			lo = lo.min(v)
			hi = hi.max(v)
	return Rect2(lo, hi - lo) if lo.x < INF else Rect2()


## Whether two convex polygons overlap: no axis of either's edges parts them.
static func _overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly in [a, b]:
		var p: PackedVector2Array = poly
		for i in p.size():
			var axis := (p[(i + 1) % p.size()] - p[i]).orthogonal()
			var a0 := INF
			var a1 := -INF
			for q in a:
				a0 = minf(a0, axis.dot(q))
				a1 = maxf(a1, axis.dot(q))
			var b0 := INF
			var b1 := -INF
			for q in b:
				b0 = minf(b0, axis.dot(q))
				b1 = maxf(b1, axis.dot(q))
			if a1 <= b0 or b1 <= a0:
				return false
	return true


## How far [param foot] lies from the pad's edge (meters; it never lies on it) - on the right, from the lane past it where
## the pen taps the desk ([constant TAP_LANE]), so neither side is nearer.
static func _gap(foot: PackedVector2Array, cfg := {}) -> float:
	var c := cfg if not cfg.is_empty() else told_of({})
	var pad := Rect2(-LegalPad.W * 0.5, -LegalPad.H * 0.5 - LegalPad.BIND_W, LegalPad.W + float(c["tap_lane"])
		- float(c["pad_room"]), LegalPad.H + LegalPad.BIND_W)
	var least := INF
	for q in foot:
		var d := Vector2(maxf(maxf(pad.position.x - q.x, q.x - pad.end.x), 0.0),
			maxf(maxf(pad.position.y - q.y, q.y - pad.end.y), 0.0))
		least = minf(least, d.length())
	return least


## The area of [param polys] together (each a polygon, as [method Geometry2D.intersect_polygons] gives them).
static func _area(polys: Array) -> float:
	var out := 0.0
	for poly in polys:
		var p: PackedVector2Array = poly
		var s := 0.0
		for i in p.size():
			s += p[i].cross(p[(i + 1) % p.size()])
		out += absf(s) * 0.5
	return out


## Where the pen lies when nobody holds it (a letter's, before its writer picks it up, [LetterFormat]): beside the pad's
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
	for l in spec.get("layers", []):
		var at: Array = (l as Dictionary).get("at", [0.0, 0.0]) if (l as Dictionary).get("at") is Array else [0.0, 0.0]
		var size: Array = (l as Dictionary)["size"]
		var c := Vector2(float(at[0]), float(at[1])) * 0.01
		var half := Vector2(float(size[0]), float(size[1])) * 0.005
		return Rect2(c - half, half * 2.0)
	return Rect2()


## Where a thing stands (x, z meters from the pad's middle), [param rad] its reach, [param tall] whether it
## stands up, clear of the things [param taken] ([x, z, reach]), somewhere in [param within] (its middle; the
## desk's whole [constant REACH] by default, a candle's [constant CANDLE_BAND]); (INF, INF) when no place is found.
## Never on the pad nor behind it (where turned pages lie), a tall one never close beside it nor in front.
static func _placed(r: RandomNumberGenerator, rad: float, tall: bool, taken: Array, within := REACH, cfg := {}) -> Vector2:
	var c := cfg if not cfg.is_empty() else told_of({})
	var pad_room := float(c["pad_room"])
	var tall_left := float(c["tall_left"])
	var tall_right := float(c["tall_right"])
	var pad_x := LegalPad.W * 0.5 + pad_room + rad
	var pad_top := -LegalPad.H * 0.5 - LegalPad.BIND_W - pad_room - rad
	var pad_foot := LegalPad.H * 0.5 + pad_room + rad
	var area := within if within == (c["reach"] as Rect2) else within.grow(rad)
	for _try in 80:
		var p := Vector2(r.randf_range(area.position.x + rad, area.end.x - rad),
			r.randf_range(area.position.y + rad, area.end.y - rad))
		if absf(p.x) < pad_x and p.y < pad_foot:
			continue            # on the pad, or behind it where the turned pages lie
		if tall and (p.x > -tall_left - rad and p.x < tall_right + rad or p.y > pad_foot - 0.04):
			continue
		if p.x > 0.0 and p.x < tall_right + rad and p.y < 0.0:
			continue            # where the pen waits, off the pad's top right
		var clear := true
		for q in taken:
			if p.distance_to(Vector2((q as Vector3).x, (q as Vector3).y)) < rad + (q as Vector3).z + 0.012:
				clear = false
				break
		if clear and p.y > pad_top - 0.3:
			return p
	return Vector2(INF, INF)


## A random number generator of its own for each kind of choice ([param what]) on the desk of
## [param seed].
static func _rng(seed: int, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["desk-look", seed, what])
	return r


## One of [param options] ([[value, weight], ...]), by weight.
static func _pick(r: RandomNumberGenerator, options: Array) -> Variant:
	var total := 0.0
	for o in options:
		total += float((o as Array)[1])
	var x := r.randf() * total
	for o in options:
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
