extends RefCounted
class_name StickerPoses

## StickerPoses - what a page of a sticker book ([StickerBook], next/tabletop.md) can ask of the drawings laid on it: the POSE
## each character stands in, the ANGLE a set is seen from and the EFFECTS a page marks its beat with. Generic as a body is: no
## pose or effect names a story, a game or a kind of show.
##
## A character's poses are the stand-in's ([member FigureBody.POSES], data/figures/poses.json): each painted into the character's
## bank the first time a page asks for it ([PoseMaker], [PoseBank]) and kept for every later night; a new kind of pose is a new
## row there. The game master is told them ([method told]) and names one of them, or is refused.
##
## The rows below ([constant POSES]) are the sticker poses an episode made before banks drew from: each painted from the
## character's model alone, read only for those episodes. A pose row: `label`, `blurb`, `ask` (what the painter was told), `close`
## (head and shoulders filling the page), `tall` (how much of the character's standing height its drawing spans) and `faces`
## ("side": turned to the right of the page, mirrored to face left; "front": never mirrored); `same`, the model drawn again with
## one thing changed (its mouth open, [constant SPEAK]).
##
## An effect row: `label`, `blurb`, and `lasts` (seconds from the page's first moment; 0 for the whole page).
##
## An ANGLE row: one view of a set, `label`, `blurb` (what the game master is told) and `ask` (what the painter is told of it,
## beside the set's first painting, which is its `wide`). A scene is covered from its set's angles as a film covers one. Where the
## camera is changes the stage the cast stands on: `view` the view everyone in it is drawn from (data/figures/views.json: from
## below, above or overhead), `horizon` and `feet` its eye level and the middle depth's floor and `person` how tall a person
## stands there (shares of the set's height, as [StickerBook]'s own are), `whole` that the page holds the place whole however
## small those in it stand, and `travel` a flat side view they walk along while it passes behind them, repeated mirrored.

## The pose a character talks in ([StickerBook]): their model with only its mouth open.
const SPEAK := "speak"

const POSES := {
	"stand": {"label": "Standing", "close": false, "tall": 1.0, "faces": "side",
		"ask": "standing at ease, whole, head to foot, turned a little toward the RIGHT side of the page, arms relaxed, whatever it always carries held as it carries it",
		"blurb": "at ease: the pose for just being there"},
	"speak": {"label": "Speaking", "close": false, "tall": 1.0, "faces": "side", "same": true,
		"ask": "EXACTLY the attached drawing, line for line - the same pose, the same size and the same place on the page, every line and color where it was - with only its mouth open, mid-word, as a mouth is open on a vowel",
		"blurb": "the model with its mouth open, drawn for every character for its talk"},
	"talk": {"label": "Talking", "close": false, "tall": 1.0, "faces": "side",
		"ask": "talking, mouth open mid-word, one hand out in a gesture, whole, head to foot, turned a little toward the RIGHT side of the page",
		"blurb": "saying something, a hand out"},
	"point": {"label": "Pointing", "close": false, "tall": 1.0, "faces": "side",
		"ask": "pointing hard at something off the RIGHT edge of the page, arm straight out, looking where it points, whole, head to foot",
		"blurb": "pointing at something or someone"},
	"shock": {"label": "Shocked", "close": false, "tall": 0.97, "faces": "side",
		"ask": "recoiling in shock, leaning back, eyes huge, mouth wide open, both hands flung up, whole, head to foot, turned a little toward the RIGHT side of the page",
		"blurb": "recoiling in surprise"},
	"laugh": {"label": "Laughing", "close": false, "tall": 0.97, "faces": "side",
		"ask": "laughing hard, eyes squeezed shut, mouth wide, leaning back with a hand on its belly, whole, head to foot",
		"blurb": "doubled over laughing"},
	"angry": {"label": "Furious", "close": false, "tall": 0.97, "faces": "side",
		"ask": "furious, brows down, teeth bared, fists clenched, leaning forward toward the RIGHT side of the page, whole, head to foot",
		"blurb": "furious, leaning in"},
	"sad": {"label": "Dejected", "close": false, "tall": 0.92, "faces": "side",
		"ask": "dejected, shoulders slumped, head hung, arms hanging, whole, head to foot, turned a little toward the RIGHT side of the page",
		"blurb": "slumped, defeated"},
	"scared": {"label": "Cowering", "close": false, "tall": 0.72, "faces": "side",
		"ask": "cowering, crouched low with both arms up to shield its face, trembling, whole, turned a little toward the RIGHT side of the page",
		"blurb": "cowering in fear"},
	"think": {"label": "Thinking", "close": false, "tall": 1.0, "faces": "side",
		"ask": "thinking hard, a hand on its chin, eyes turned up and aside, whole, head to foot, turned a little toward the RIGHT side of the page",
		"blurb": "pondering, hand on chin"},
	"proud": {"label": "Proud", "close": false, "tall": 1.0, "faces": "front",
		"ask": "standing tall and proud facing us, chest out, fists on hips, chin up, whole, head to foot",
		"blurb": "chest out, triumphant"},
	"cheer": {"label": "Cheering", "close": false, "tall": 1.15, "faces": "front",
		"ask": "cheering, both arms thrown straight up, mouth wide open, facing us, whole, head to foot",
		"blurb": "arms up in a cheer"},
	"run": {"label": "Running", "close": false, "tall": 0.95, "faces": "side",
		"ask": "running flat out toward the RIGHT side of the page, seen from the side, mid-stride, leaning into it, arms pumping, whole, head to foot",
		"blurb": "running, seen from the side"},
	"sneak": {"label": "Sneaking", "close": false, "tall": 0.85, "faces": "side",
		"ask": "creeping toward the RIGHT side of the page on tiptoe, hunched, arms held up, seen from the side, whole, head to foot",
		"blurb": "creeping on tiptoe"},
	"strike": {"label": "Striking", "close": false, "tall": 0.98, "faces": "side",
		"ask": "mid-blow, swinging whatever it holds (or a fist) hard toward the RIGHT side of the page, body twisted into it, whole, head to foot",
		"blurb": "swinging a blow"},
	"thrust": {"label": "Hands out", "close": false, "tall": 1.0, "faces": "side",
		"ask": "both hands thrust out toward the RIGHT side of the page, fingers spread, straining, as if pushing something unseen away, whole, head to foot",
		"blurb": "both hands thrust out, straining at something unseen"},
	"hold": {"label": "Holding up", "close": false, "tall": 1.0, "faces": "front",
		"ask": "holding something up in both hands in front of it to look at it, facing us, whole, head to foot",
		"blurb": "holding something up to look at"},
	"wave": {"label": "Waving", "close": false, "tall": 1.0, "faces": "side",
		"ask": "waving one hand high in greeting, smiling, whole, head to foot, turned a little toward the RIGHT side of the page",
		"blurb": "waving hello"},
	"shrug": {"label": "Shrugging", "close": false, "tall": 0.98, "faces": "front",
		"ask": "shrugging, shoulders up, palms turned up, eyebrows raised, facing us, whole, head to foot",
		"blurb": "shrugging, palms up"},
	"crouch": {"label": "Crouching", "close": false, "tall": 0.66, "faces": "side",
		"ask": "crouched low and ready, one hand on the ground, looking toward the RIGHT side of the page, whole",
		"blurb": "crouched, ready to spring"},
	"sit": {"label": "Sitting", "close": false, "tall": 0.62, "faces": "side",
		"ask": "sitting on the ground, legs crossed, turned a little toward the RIGHT side of the page, whole",
		"blurb": "sitting on the ground"},
	"fall": {"label": "Knocked flat", "close": false, "tall": 0.36, "faces": "side",
		"ask": "knocked flat on its back on the ground, arms and legs flung out, dazed, seen from the side, its head toward the RIGHT side of the page, whole",
		"blurb": "flat on its back"},
	"back": {"label": "From behind", "close": false, "tall": 1.0, "faces": "front",
		"ask": "seen from behind, its back to us, walking away, whole, head to foot",
		"blurb": "its back to us, walking away"},
	"face": {"label": "Close: calm", "close": true, "tall": 1.0, "faces": "side",
		"ask": "close up: its head and shoulders filling the page, turned a little toward the RIGHT side of the page, calm, mouth closed",
		"blurb": "a close shot, calm"},
	"face_talk": {"label": "Close: talking", "close": true, "tall": 1.0, "faces": "side",
		"ask": "close up: its head and shoulders filling the page, turned a little toward the RIGHT side of the page, mouth open mid-word",
		"blurb": "a close shot, saying something"},
	"face_shock": {"label": "Close: shocked", "close": true, "tall": 1.0, "faces": "front",
		"ask": "close up: its head and shoulders filling the page, facing us, eyes huge, mouth wide open in shock",
		"blurb": "a close shot, shocked"},
	"face_smile": {"label": "Close: smiling", "close": true, "tall": 1.0, "faces": "side",
		"ask": "close up: its head and shoulders filling the page, turned a little toward the RIGHT side of the page, a broad warm smile",
		"blurb": "a close shot, smiling"},
	"face_smug": {"label": "Close: smug", "close": true, "tall": 1.0, "faces": "side",
		"ask": "close up: its head and shoulders filling the page, turned a little toward the RIGHT side of the page, a sly, smug half-smile, eyes narrowed",
		"blurb": "a close shot, smug"},
	"face_angry": {"label": "Close: furious", "close": true, "tall": 1.0, "faces": "front",
		"ask": "close up: its head and shoulders filling the page, facing us, brows down hard, teeth bared",
		"blurb": "a close shot, furious"},
	"face_worried": {"label": "Close: worried", "close": true, "tall": 1.0, "faces": "side",
		"ask": "close up: its head and shoulders filling the page, turned a little toward the RIGHT side of the page, brows up, a bead of sweat, biting its lip",
		"blurb": "a close shot, worried"},
	"face_sad": {"label": "Close: crushed", "close": true, "tall": 1.0, "faces": "side",
		"ask": "close up: its head and shoulders filling the page, turned a little toward the RIGHT side of the page, eyes welling, mouth trembling",
		"blurb": "a close shot, close to tears"},
	"face_blank": {"label": "Close: deadpan", "close": true, "tall": 1.0, "faces": "front",
		"ask": "close up: its head and shoulders filling the page, facing us dead on, a completely flat, expressionless stare",
		"blurb": "a close shot, a flat deadpan stare at us"},
}

const EFFECTS := {
	"flash": {"label": "Flash", "lasts": 0.32, "blurb": "the page comes up out of a white flash: a sudden thing"},
	"shake": {"label": "Shake", "lasts": 0.5, "blurb": "the frame shakes as the page comes up: an impact, a crash"},
	"lines": {"label": "Focus lines", "lasts": 0.0,
		"blurb": "lines rush in from the edges toward who or what the page is about: a big realization, a dramatic beat"},
	"burst": {"label": "Burst", "lasts": 0.0,
		"blurb": "a jagged burst behind who or what the page is about: shock, impact, a roll's extreme"},
	"dark": {"label": "Dark", "lasts": 0.0,
		"blurb": "the set goes dark behind the cast: a dread moment, someone alone with a thought"},
	"red": {"label": "Red", "lasts": 0.0, "blurb": "the whole page goes red: rage, danger, fire"},
	"blue": {"label": "Blue", "lasts": 0.0, "blurb": "the whole page goes cold blue: gloom, a chill, embarrassment"},
	"gold": {"label": "Gold", "lasts": 0.0, "blurb": "the whole page glows gold: glory, a triumph, something precious"},
	"boom": {"label": "Explosion", "lasts": 0.9,
		"blurb": "an explosion where who or what the page is about is: a flash, a shake and a burst of smoke"},
	"glide": {"label": "Glide", "lasts": 0.0, "blurb": "the camera moves to this picture across the same view instead of cutting: following someone across the place, rarely"},
	"still": {"label": "Still", "lasts": 0.0, "blurb": "the page is held dead still, never pushed in: a long awkward silence"},
	"tilt": {"label": "Tilt", "lasts": 0.0,
		"blurb": "the frame is turned on its side a little: something is wrong, unsteady or about to go badly"},
}

const ANGLES := {
	"wide": {"label": "Wide", "ask": "",
		"blurb": "the whole place from the front, as the set was first painted: to open a scene, and to come back to when someone arrives or leaves"},
	"reverse": {"label": "Reverse",
		"ask": "seen from the opposite side, looking back toward where the first view was painted from: what was behind that view is in front of this one",
		"blurb": "the same place from the other side, looking back: the other half of a conversation, or what someone sees when they turn round"},
	"side": {"label": "From the side",
		"ask": "seen from its left-hand side, at a right angle to the first view",
		"blurb": "the same place from one side, at a right angle to the wide: someone coming in, two facing off"},
	"close": {"label": "Close",
		"ask": "seen close, from where someone stands in it: one part of it - a wall, a corner, a workbench - filling the view, its floor at the bottom",
		"blurb": "one part of the place seen close, a wall or a corner or a bench filling the view: behind a close shot, or a few people in a tight spot"},
	"far": {"label": "From far away", "person": 0.14, "horizon": 0.5, "feet": 0.72, "whole": true,
		"ask": "seen from very far away: the whole place small in the middle of a much wider view of the land or the hall round it, with a great deal of empty space, anyone in it tiny",
		"blurb": "the place from very far off, everyone in it tiny: a fight seen in the distance, someone small against something huge, the scene's last look"},
	"low": {"label": "From below", "view": "low", "horizon": 0.86, "feet": 0.97, "person": 0.62,
		"ask": "seen from low down near the ground, looking up: the ceiling or the sky filling most of the view, the floor a thin strip along the bottom",
		"blurb": "from near the ground looking up at whoever is in it: someone looming, a threat, a giant, a hero's moment"},
	"high": {"label": "From above", "view": "high", "horizon": 0.06, "feet": 0.82, "person": 0.42,
		"ask": "seen from high above, looking down at the floor: the floor filling most of the view, the walls or the horizon along the very top",
		"blurb": "from above looking down at whoever is in it: someone small, cornered, overwhelmed, or lost"},
	"overhead": {"label": "Overhead", "view": "overhead", "horizon": 0.0, "feet": 0.7, "person": 0.36,
		"ask": "seen from straight overhead, looking down on its floor as on a map, no wall or sky seen",
		"blurb": "straight down on the place like a map: where everyone stands, someone laid out on the floor, a chase"},
	"travel": {"label": "On the way", "travel": true, "view": "profile", "horizon": 0.74, "feet": 0.9,
		"ask": "a flat side-on view of the way they go, like a stage flat or the backdrop of a side-scrolling game: the ground they walk on is the bottom quarter of the picture, level from edge to edge and seen from just above; along its far side, a quarter of the way up from the bottom, whatever lines the way - walls, fences, house fronts, hedges, trees - stands square to us in a straight level row, and everything behind it is flat against the picture too. No road or street leading away into the distance, no vanishing point, nothing seen at an angle; nothing tall cut by the left or right edge",
		"blurb": "a long side view of the way they go: everyone in it walks, seen from the side, while the place passes behind them - for talk on the move"},
}

## How close the camera goes on who or what a page is close on: `tall` how much of a person's standing height the frame's
## height holds, from the top of their head (a share; an extreme close is held on the eyes, its frame cutting the face).
const SHOTS := {
	"medium": {"label": "Medium", "tall": 0.55,
		"blurb": "from the waist up, their hands seen: what they do while they talk"},
	"close": {"label": "Close", "tall": 0.3,
		"blurb": "the head and shoulders filling the frame: a reaction, a line that lands"},
	"extreme": {"label": "Extreme close", "tall": 0.17,
		"blurb": "the eyes alone, so close the frame cuts the face: shock, fury, a stare-down, the moment before it goes wrong"},
}

## The poses of standing at rest that a character's keys take over as it talks ([method moving]).
const MOVING := ["stand", "easy", "crossed", "behind", "hip", "hips", "belt", "clasp"]

## The drawings of a walk, in turn: a page seen from a `travel` angle walks everyone in it through them.
const WALK := ["walk_1", "walk_2", "walk_3", "walk_4"]

## How a page's camera is rolled ([StickerBook]): degrees the frame turns, by the effect that asks for it.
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


## Whether pose [param key] is its model with one thing changed ([constant SPEAK]): painted as the model again, and only what
## changed kept.
static func same(key: String) -> bool:
	return bool(Registry.field(POSES, key, "same", false)) if POSES.has(key) else false


## Every pose as the game master is told it: "key: what it is", one a line - the poses of a character's kit ([method
## PoseMaker.kit_poses], data/figures/kit.json), every one painted once into each character's bank and none other.
static func told() -> String:
	var out := PackedStringArray()
	for k: String in PoseMaker.kit_poses(""):
		var row: Dictionary = FigureBody.POSES.get(k, {})
		out.append("%s: %s - %s" % [k, String(row.get("label", k)), String(row.get("blurb", ""))])
	return "\n".join(out)


## Whether one standing in pose [param key] on a page moves as it talks: a pose of standing at rest, which its keys take over
## with its gestures ([CartoonMotion]); one doing something (sitting, crouching, walking) holds it.
static func moving(key: String) -> bool:
	return key.is_empty() or key in MOVING


## Every view a character can be drawn from as the game master is told it ([member FigureBody.VIEWS]): those level with the
## first, since how high the camera stands is a page's angle, which brings its own view ([constant ANGLES] `view`).
static func views_told() -> String:
	var level := float((FigureBody.VIEWS[FigureBody.FIRST_VIEW] as Dictionary).get("pitch", 0.0))
	var out := PackedStringArray()
	for k: Variant in FigureBody.VIEWS:
		var row: Dictionary = FigureBody.VIEWS[k]
		if is_equal_approx(float(row.get("pitch", 0.0)), level):
			out.append("%s: %s" % [k, String(row.get("blurb", ""))])
	return "\n".join(out)


## The view a character is drawn from on a page seen from angle [param angle], said [param said] for them: the angle's own view
## where it brings one, else the one said where it is one, else the first.
static func view_on(angle: String, said: Variant) -> String:
	var brought := String((ANGLES.get(angle, {}) as Dictionary).get("view", ""))
	if not brought.is_empty():
		return brought
	var k := String(said).strip_edges().to_lower() if said is String else ""
	return k if FigureBody.VIEWS.has(k) else FigureBody.FIRST_VIEW


## Every shot as the game master is told it.
static func shots_told() -> String:
	var out := PackedStringArray()
	for k: Variant in SHOTS:
		out.append("%s: %s" % [k, Registry.blurb(SHOTS, k)])
	return "\n".join(out)


## Every angle as the game master is told it.
static func angles_told() -> String:
	var out := PackedStringArray()
	for k: Variant in ANGLES:
		out.append("%s: %s" % [k, Registry.blurb(ANGLES, k)])
	return "\n".join(out)


## The angle [param said] names (any case), "wide" for nothing said or a name that is none.
static func angle_of(said: Variant) -> String:
	var k := String(said).strip_edges().to_lower() if said is String else ""
	return k if ANGLES.has(k) else "wide"


## Every effect as the game master is told it.
static func effects_told() -> String:
	var out := PackedStringArray()
	for k: Variant in EFFECTS:
		out.append("%s: %s" % [k, Registry.blurb(EFFECTS, k)])
	return "\n".join(out)


## The effects of [param said] that are rows, in order, each once.
static func effects_of(said: Variant) -> Array:
	var out: Array = []
	var list: Array = said if said is Array else ([said] if said is String else [])
	for v: Variant in list:
		var k := String(v).strip_edges().to_lower()
		if EFFECTS.has(k) and not out.has(k):
			out.append(k)
	return out
