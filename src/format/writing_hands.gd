extends RefCounted
class_name WritingHands

## WritingHands - the hands words are written in, all OFL, bundled under data/fonts/hands/ (licenses beside them); one is chosen
## per session. [HandLayout] sets a chapter in one, [Handwriting] traces it, and the Director and the Format card check a name
## against them. Its own script, so what checks a hand's name compiles this alone, never the layout engine.

## Each hand by name: `regular` its font, `bold` a file or empty to thicken the regular one, and `size` the body size that
## fills a rule in that hand (sized for a phone). Keep each under Rule / 0.95 (48) or a line of body text takes two rules.
const ROWS := {
	"caveat": {"regular": "res://data/fonts/hands/Caveat-Variable.ttf", "bold": "", "size": 48},
	"kalam": {"regular": "res://data/fonts/hands/Kalam-Regular.ttf",
		"bold": "res://data/fonts/hands/Kalam-Bold.ttf", "size": 36},
	"patrick": {"regular": "res://data/fonts/hands/PatrickHand-Regular.ttf", "bold": "", "size": 40},
}

static var _far := {}            # a hand -> its font for what is seen from afar ([method far])
static var _far_lock := Mutex.new()


## The font [param hand] (any name, [constant ROWS]) is written in on a small thing seen from across a desk: its glyphs with
## mipmaps, several of their pixels to one of the screen's.
static func far(hand: String) -> Font:
	var key := hand if ROWS.has(hand) else String(ROWS.keys()[0])
	_far_lock.lock()
	if not _far.has(key):
		var f := (load(String(ROWS[key]["regular"])) as FontFile).duplicate() as FontFile
		f.generate_mipmaps = true
		_far[key] = f
	var out: Font = _far[key]
	_far_lock.unlock()
	return out


## The hand a session seeded [param seed] is written in: [param chosen] where it is one of [constant ROWS], else the seed's draw.
static func drawn(chosen: String, seed: int) -> String:
	if ROWS.has(chosen):
		return chosen
	var r := RandomNumberGenerator.new()
	r.seed = seed ^ 0x40E7
	var keys := ROWS.keys()
	keys.sort()
	return String(keys[r.randi() % keys.size()])
