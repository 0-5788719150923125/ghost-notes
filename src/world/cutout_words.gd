extends RefCounted
class_name CutoutWords

## CutoutWords - what a page told in cut-out drawings can ask of them, as rows (data/figures/sticker_book.json): the POSE each
## character stands in, the ANGLE a set is seen from, the AIR it has, the SHOT that goes close and the EFFECTS a page marks its
## beat with. No pose or effect names a story or a kind of show. A list is told to an agent, and a word of it read back, by
## [method Registry.told] and [method Registry.key_in].
##
## A character's poses are the stand-in's ([member FigureBody.POSES], data/figures/poses.json): each painted into the character's
## bank the first time a page asks for it ([PoseMaker], [PoseBank]) and kept for every later night; a new kind of pose is a new
## row there. The game master is told them ([method told]) and names one of them, or is refused.
##
## The rows of `poses` ([member POSES]) are the sticker poses an episode made before banks drew from: each painted from the
## character's model alone, read only for those episodes. A scene is covered from its set's ANGLES as a film covers one.

## What data/figures/sticker_book.json holds ([Data]): `poses`, `effects`, `angles`, `airs`, `shots` and `pages`, each read once
## as the class is.
const SCHEMA := {"type": "record", "fields": {
	"poses": {"type": "map", "required": true, "blurb": "The sticker poses an episode made before banks drew from.",
		"of": {"type": "record", "fields": {
			"label": {"type": "text", "required": true, "blurb": "Its name."},
			"blurb": {"type": "text", "required": true, "blurb": "What it is for."},
			"ask": {"type": "told", "required": true, "blurb": "What the painter was told."},
			"close": {"type": "toggle", "blurb": "Head and shoulders filling the page."},
			"tall": {"type": "fraction", "blurb": "How much of the character's standing height its drawing spans."},
			"faces": {"type": "choice", "options": ["side", "front"],
				"blurb": "`side`: turned to the right of the page, mirrored to face left; `front`: never mirrored."},
			"same": {"type": "toggle",
				"blurb": "The model drawn again with one thing changed (its mouth open, [constant SPEAK])."}}}},
	"effects": {"type": "map", "required": true, "blurb": "What a page may mark its beat with.",
		"of": {"type": "record", "fields": {
		"label": {"type": "text", "required": true, "blurb": "Its name."},
		"blurb": {"type": "text", "required": true, "blurb": "What it is."},
		"lasts": {"type": "seconds", "blurb": "Seconds from the page's first moment; 0 for the whole page."}}}},
	"angles": {"type": "map", "required": true, "blurb": "The views of a set a scene is covered from.",
		"of": {"type": "record", "fields": {
			"label": {"type": "text", "required": true, "blurb": "Its name."},
			"blurb": {"type": "told", "required": true, "blurb": "What the game master is told."},
			"ask": {"type": "told", "required": true,
				"blurb": "What the painter is told of it, beside the set's first painting, which is its `wide`."},
			"view": {"type": "key", "blurb": "The view everyone in it is drawn from (data/figures/views.json)."},
			"horizon": {"type": "fraction", "blurb": "Its eye level, a share of the set's height."},
			"feet": {"type": "number", "min": 0.0, "max": 3.0,
				"blurb": "The middle depth's floor, a share of the set's height (past 1: below the painting)."},
			"person": {"type": "number", "min": 0.0, "max": 3.0,
				"blurb": "How tall a person stands there, a share of the set's height."},
			"whole": {"type": "toggle", "blurb": "The page holds the place whole however small those in it stand."},
			"travel": {"type": "toggle",
				"blurb": "A flat side view they walk along while it passes behind them, repeated mirrored."},
			"apart": {"type": "toggle",
				"blurb": "Its cast stands a frame apart across the painting, each alone in a single, nobody turning round."},
			"parallax": {"type": "fraction",
				"blurb": "How fast the place passes as the camera moves, a share of how fast its cast passes."}}}},
	"airs": {"type": "map", "required": true, "blurb": "The air a set's hair and cloth move in.",
		"of": {"type": "record", "fields": {
			"label": {"type": "text", "required": true, "blurb": "Its name."},
			"blurb": {"type": "told", "required": true, "blurb": "What the game master is told."},
			"from": {"type": "degrees", "required": true, "blurb": "Where it blows from, as Winds reads a wind's."},
			"strength": {"type": "fraction", "required": true, "blurb": "Its breeze, 0 still to 1 a strong wind."},
			"gusts": {"type": "fraction", "required": true, "blurb": "Steady to gusty."},
			"every": {"type": "number", "min": 4.0, "max": 600.0, "required": true, "blurb": "Seconds between gusts, about."},
			"reach": {"type": "fraction", "required": true,
				"blurb": "How far the strongest wind pushes what blows most, a share of its drawing's height."}}}},
	"shots": {"type": "map", "required": true, "blurb": "How close the camera goes on who or what a page is close on.",
		"of": {"type": "record", "fields": {
			"label": {"type": "text", "required": true, "blurb": "Its name."},
			"blurb": {"type": "text", "required": true, "blurb": "What it holds."},
			"tall": {"type": "fraction", "required": true,
				"blurb": "How much of a person's standing height the frame's height holds, from the top of their head."}}}},
	"pages": {"type": "record", "required": true, "blurb": "What one page may hold ([CutoutPages]).", "fields": {
		"cast": {"type": "count", "required": true, "blurb": "The most in its cast: more is a crowd nobody reads on a phone."},
		"person": {"type": "number", "min": 1.0, "max": 10000.0, "required": true,
			"blurb": "How tall a character stands where nobody says (centimeters)."},
		"thing": {"type": "number", "min": 1.0, "max": 10000.0, "required": true,
			"blurb": "How tall a thing stands where nobody says (centimeters)."},
		"tall": {"type": "pair", "min": 0.0, "max": 100000.0, "required": true,
			"blurb": "The least and the most either may stand (centimeters)."}}}}}
## The pose a character talks in: their model with only its mouth open.
const SPEAK := "speak"

static var POSES: Dictionary = Data.read("sticker_book", "", SCHEMA)["poses"]

static var EFFECTS: Dictionary = Data.read("sticker_book", "", SCHEMA)["effects"]

static var ANGLES: Dictionary = Data.read("sticker_book", "", SCHEMA)["angles"]

## The air a set's hair and cloth move in ([SetAir]): a set says its own when it is first named, else [constant AIR].
static var AIRS: Dictionary = Data.read("sticker_book", "", SCHEMA)["airs"]
const AIR := "breeze"

## How close the camera goes on who or what a page is close on (an extreme close is held on the eyes, its frame cutting the
## face).
static var SHOTS: Dictionary = Data.read("sticker_book", "", SCHEMA)["shots"]

## What one page may hold: `{cast, person, thing, tall}`.
static var PAGES: Dictionary = Data.read("sticker_book", "", SCHEMA)["pages"]

## The poses of standing at rest that a character's keys take over as it talks ([method moving]).
const MOVING := ["stand", "easy", "crossed", "behind", "hip", "hips", "belt", "clasp"]

## The drawings of a walk, in turn: a page seen from a `travel` angle walks everyone in it through them.
const WALK := PoseMaker.WALK

## How a page's camera is rolled: degrees the frame turns, by the effect that asks for it.
const TILT := 9.0

## The share of a standing figure a pose with no row here spans, and how it faces.
const OWN_TALL := 1.0


## The key of the pose [param said] a character is drawn in: a stand-in's pose ([member FigureBody.POSES], painted into its bank,
## [PoseMaker]) as said - any case, spaces for underscores - "stand" for nothing said, "" for one there is none of.
static func key_of(said: String) -> String:
	var k := said.strip_edges().to_lower().replace(" ", "_").replace("-", "_")
	if k.is_empty():
		return "stand"
	return k if FigureBody.POSES.has(k) else ""


## Whether [param key] (a [method key_of]) is a close shot of the head and shoulders.
static func close(key: String) -> bool:
	return bool(Registry.field(POSES, key, "close", false)) if POSES.has(key) else false


## How much of a standing figure's height pose [param key]'s drawing spans.
static func tall(key: String) -> float:
	return float(Registry.field(POSES, key, "tall", OWN_TALL)) if POSES.has(key) else OWN_TALL


## Whether pose [param key] is drawn turned (so mirrored to face left); a front pose never is.
static func turned(key: String) -> bool:
	return String(Registry.field(POSES, key, "faces", "side")) == "side" if POSES.has(key) else true


## What the painter is told of pose [param key]: its row's words, or the game master's own.
static func ask(key: String) -> String:
	if POSES.has(key):
		return String(Registry.field(POSES, key, "ask", ""))
	return "%s, whole, head to foot, turned a little toward the RIGHT side of the page" % key.trim_prefix("own:")


## What a row of the Pipeline card or the Dex calls pose [param key]: a stand-in's pose's label, an older sticker pose's, or the
## words it was said in.
static func label(key: String) -> String:
	if FigureBody.POSES.has(key):
		return String((FigureBody.POSES[key] as Dictionary).get("label", key))
	return Registry.label(POSES, key) if POSES.has(key) else key.trim_prefix("own:")


## What angle [param key] is called.
static func angle_label(key: String) -> String:
	return Registry.label(ANGLES, key)


## Whether pose [param key] is its model with one thing changed ([constant SPEAK]): painted as the model again, and only what
## changed kept.
static func same(key: String) -> bool:
	return bool(Registry.field(POSES, key, "same", false)) if POSES.has(key) else false


## Every pose as the game master is told it: "key: what it is", one a line - every whole figure of data/figures/poses.json
## ([method PoseMaker.vocabulary]): what a character's bank holds costs nothing, a pose it lacks is painted, a few an episode.
static func told() -> String:
	var rows := {}
	for k: String in PoseMaker.vocabulary():
		rows[k] = FigureBody.POSES.get(k, {})
	return Registry.told(rows, true)


## Whether one standing in pose [param key] on a page moves as it talks: a pose of standing at rest, which its keys take over
## with its gestures ([CartoonMotion]); one doing something (sitting, crouching, walking) holds it.
static func moving(key: String) -> bool:
	return key.is_empty() or key in MOVING


## Every view a character can be drawn from as the game master is told it ([member FigureBody.VIEWS]): those level with the
## first, since how high the camera stands is a page's angle, which brings its own view ([member ANGLES] `view`).
static func views_told() -> String:
	var level := float((FigureBody.VIEWS[FigureBody.FIRST_VIEW] as Dictionary).get("pitch", 0.0))
	var rows := {}
	for k: Variant in FigureBody.VIEWS:
		if is_equal_approx(float((FigureBody.VIEWS[k] as Dictionary).get("pitch", 0.0)), level):
			rows[k] = FigureBody.VIEWS[k]
	return Registry.told(rows)


## The view a character is drawn from on a page seen from angle [param angle], said [param said] for them: the angle's own view
## where it brings one, else the one said where it is one, else the first.
static func view_on(angle: String, said: Variant) -> String:
	return PoseMaker.view_on(ANGLES.get(angle, {}), said)


## Each of its lists as an agent is told it - the angles, poses, views, shots, effects and airs there are - and, as `..._names`,
## the words themselves where a tool takes one of them.
static func listed() -> Dictionary:
	return {"angles": Registry.told(ANGLES), "poses": told(), "views": views_told(), "shots": Registry.told(SHOTS),
		"effects": Registry.told(EFFECTS),
		"airs": Registry.told(AIRS), "angle_names": ANGLES.keys(), "view_names": FigureBody.VIEWS.keys(),
			"shot_names": SHOTS.keys(), "air_names": AIRS.keys(),
		"where_names": CutoutPages.WHERE, "depth_names": CutoutPages.DEPTHS}
