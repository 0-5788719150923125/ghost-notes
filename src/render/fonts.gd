extends RefCounted
class_name Fonts

## Fonts - the type faces the app sets words in, by key (OFL fonts, `data/fonts/cards/`): a card's name and numeral, a title, a
## booklet's text - each loaded once ([method face]), a variable face at the weight its row names. A part or a look names a face
## by its key.

## The type on a card: the face its name and numeral are set in. One string literal per entry,
## and the description is what the producer reads when it chooses (OFL fonts, `data/fonts/cards/`).
const FACES := {
	"roman": {"file": "res://data/fonts/cards/Cinzel-Variable.ttf", "weight": 600,
		"about": "inscriptional Roman capitals - classical, carved, the traditional tarot title"},
	"fell": {"file": "res://data/fonts/cards/IMFellEnglish-Regular.ttf",
		"about": "seventeenth-century English printing type, a little rough - old almanacs and broadsides"},
	"black": {"file": "res://data/fonts/cards/UnifrakturMaguntia-Book.ttf",
		"about": "blackletter - Gothic manuscripts, German woodcuts"},
	"uncial": {"file": "res://data/fonts/cards/UncialAntiqua-Regular.ttf",
		"about": "insular uncial - illuminated Celtic manuscripts"},
	"deco": {"file": "res://data/fonts/cards/Limelight-Regular.ttf",
		"about": "high-contrast Art Deco display - 1920s cinema, cocktail menus"},
	"sign": {"file": "res://data/fonts/cards/Bungee-Regular.ttf",
		"about": "chunky signage capitals - storefronts, arcades, roadside neon"},
	"typed": {"file": "res://data/fonts/cards/CourierPrime-Bold.ttf",
		"about": "a typewriter - carbon copies, case files, office memos"},
}

## The booklet's text face, whatever the deck: little white booklets are set in a book face.
const BOOK_FACE := "res://data/fonts/cards/EBGaramond-Variable.ttf"
const BOOK_ITALIC := "res://data/fonts/cards/EBGaramond-Italic-Variable.ttf"
## The text faces by key, beside the card faces: a booklet's, a byline's, a typewriter's plain weight,
## a hand's, a poster's grotesque.
const TEXT := {"book": BOOK_FACE, "book_italic": BOOK_ITALIC, "typed_plain": "res://data/fonts/cards/CourierPrime-Regular.ttf",
	"handwritten": "res://data/fonts/hands/Caveat-Variable.ttf",
	"grotesque": "res://data/fonts/cards/LiberationSans-Regular.ttf",
		"grotesque_bold": "res://data/fonts/cards/LiberationSans-Bold.ttf"}

static var _fonts := {}
## ...guarded: the set dresser's table is built on a worker thread while the show may build its own
static var _fonts_lock := Mutex.new()

## The [Font] for a face key (or a font path), loaded once. A variable face is set at the
## weight the registry names.
static func face(key: String) -> Font:
	_fonts_lock.lock()
	var known: Font = _fonts.get(key)
	_fonts_lock.unlock()
	if known != null:
		return known
	var entry: Dictionary = FACES.get(key, {})
	var path := String(entry.get("file", TEXT.get(key, key)))
	var f: Font = null
	# Imported fonts live in the PCK as resources. load_dynamic_font() reads the raw
	# .ttf from FileAccess, which is absent from a normal Godot export.
	if ResourceLoader.exists(path):
		var imported := ResourceLoader.load(path)
		if imported is Font:
			f = imported
	if f == null and FileAccess.file_exists(path):
		var ff := FontFile.new()
		if ff.load_dynamic_font(path) == OK:
			f = ff
	if f != null and entry.has("weight"):
		var fv := FontVariation.new()
		fv.base_font = f
		fv.variation_opentype = {"wght": int(entry["weight"])}
		f = fv
	if f == null:
		f = ThemeDB.fallback_font
	_fonts_lock.lock()
	_fonts[key] = f
	_fonts_lock.unlock()
	return f
