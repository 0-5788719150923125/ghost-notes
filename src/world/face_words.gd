extends Node3D
class_name FaceWords

## FaceWords - the words on a prop's face ([constant Props.SHAPES] `face`): a book's title on its cover, a jar's label, a sign.
## Set in one of [constant HANDS] (a typeface each, or any family the machine has), as large as fits the face ([method laid]:
## broken over as many lines as makes them largest, up to the face's `lines`, inside its `fill`), printed in its `ink` with an
## `rim` round each letter - or, with a `foil`, cut from one of the thing's own materials and standing `raised` off the face,
## as gilt and blind stamping are. What a prop is written with is all there is to its lettering: a scene only hands it words
## ([method say], [method PropRig.say]).
##
## On a face laid round a curved surface ([member sheet], [method Props._wrapped]) its words are bent with it, letter by letter: a
## [Label3D] is flat whatever it lies on, so they are cut as shapes ([GlyphCut], [method _wear]) - their ink, their edge under
## them, or their foil - and laid on the sheet the panel is.
##
## Built off the tree on a worker (a thing is), so it keeps what it was told and makes its nodes as it enters the tree, on the
## app's thread - a [Label3D] set on a worker queues its layout onto the app's thread and the engine crashes ([LateLabel]).
##
## Test: tests/world/face_words_unit.gd.

## The hands words are set in, by the key a face names (`hand`): `font` its file ("" the engine's own), or `system` the
## families asked of the machine, the first it has; `varies` where the file carries every weight (`weight` picks one); `stroke`
## the edge its own ink draws round it, unasked (a marker's broad line).
const HANDS := {
	"print": {"label": "Print", "blurb": "plain sans capitals and lowercase, as a label is printed", "font": ""},
	"marker": {"label": "Marker", "blurb": "a felt pen's round hand, broad",
		"font": "res://data/fonts/hands/PatrickHand-Regular.ttf",
		"stroke": 10.0},
	"type": {"label": "Typewriter", "blurb": "a typewriter's bold slab letters, every one as wide as the next",
		"font": "res://data/fonts/cards/CourierPrime-Bold.ttf"},
	"serif": {"label": "Serif", "blurb": "a book's text face, the machine's own",
		"system": ["EB Garamond", "Libre Baskerville", "Georgia", "Noto Serif", "Liberation Serif", "DejaVu Serif", "serif"]},
	"sans": {"label": "Sans", "blurb": "a clean modern sans, the machine's own",
		"system": ["Inter", "Helvetica Neue", "Noto Sans", "Liberation Sans", "DejaVu Sans", "sans-serif"]},
	"garamond": {"label": "Garamond", "blurb": "an old-style book serif, graceful, at any weight",
		"font": "res://data/fonts/cards/EBGaramond-Variable.ttf", "varies": true},
	"garamond_italic": {"label": "Garamond italic", "blurb": "its italic: a flowing, bookish slant",
		"font": "res://data/fonts/cards/EBGaramond-Italic-Variable.ttf", "varies": true},
	"roman": {"label": "Roman capitals",
		"blurb": "inscriptional capitals as cut in stone, stately - capitals only, at any weight",
		"font": "res://data/fonts/cards/Cinzel-Variable.ttf", "varies": true},
	"fell": {"label": "Fell", "blurb": "a seventeenth-century letterpress roman, worn and uneven",
		"font": "res://data/fonts/cards/IMFellEnglish-Regular.ttf"},
	"fell_italic": {"label": "Fell italic", "blurb": "its italic, lively and antique",
		"font": "res://data/fonts/cards/IMFellEnglish-Italic.ttf"},
	"deco": {"label": "Deco", "blurb": "a 1920s display face, tall with thick-and-hairline strokes",
		"font": "res://data/fonts/cards/Limelight-Regular.ttf"},
	"block": {"label": "Block", "blurb": "heavy signage capitals, wide and blunt",
		"font": "res://data/fonts/cards/Bungee-Regular.ttf"},
	"uncial": {"label": "Uncial", "blurb": "rounded insular letters, as in an old manuscript",
		"font": "res://data/fonts/cards/UncialAntiqua-Regular.ttf"},
	"blackletter": {"label": "Blackletter", "blurb": "broken gothic script, dense and angular",
		"font": "res://data/fonts/cards/UnifrakturMaguntia-Book.ttf"},
	"script": {"label": "Script", "blurb": "quick joined handwriting in pen, at any weight",
		"font": "res://data/fonts/hands/Caveat-Variable.ttf", "varies": true},
	"brush": {"label": "Brush", "blurb": "an informal hand written with a soft tip",
		"font": "res://data/fonts/hands/Kalam-Regular.ttf"},
	"system": {"label": "A font of the machine's",
		"blurb": "any family installed, named in `family` (a serif where it is missing)",
		"system": []},
}
## What a face may say of how its words are set, each `[default, least, most]`: `weight` (100 hairline to 900 black; 0 the hand's
## own), `spacing` between letters (hundredths of a letter's height, 0 as designed), `fill` (the share of the face's width the
## words may take, its height in proportion), `lines` (the most lines they are broken over), `rim_width` (the outline round each
## letter, hundredths of a letter's height), `raised` (how far a foil stands off the face, cm) and `tall` (the most a capital may
## stand, cm; 0 as large as fits).
const NUMBERS := {"weight": [0.0, 0.0, 900.0], "spacing": [0.0, -8.0, 60.0], "fill": [0.86, 0.15, 1.0], "lines": [1.0, 1.0, 4.0],
	"rim_width": [6.0, 1.0, 24.0], "raised": [0.02, 0.0, 0.3], "tall": [0.0, 0.0, 10.0]}
## Pixels a letter is drawn at before it is fitted to its face, how far off the face printed words stand (meters), the share of
## the face's height the words may take where they take all of `fill` of its width, and a line's height in letters' heights.
const PX := 64
const LIFT := 0.0003
## ...and off the top of a thing with no face of its own ([method over]): its other parts may stand a hair proud of it.
const OVER := 0.0006
const TALL := 0.9
## How high a capital is, as a share of its font's ascent.
const CAPITAL := 0.72
## How small words written as on a page ([method paged]) come, as a share of the size asked, before a line too long is wrapped.
const WRAPS := 0.7
## The least a foil is thick (meters): a leaf of metal laid on, catching the light at its edge.
const LEAF := 0.00006
## How finely a foil's letters are cut (the engine's curve step, pixels): finer costs triangles.
const CUT := 1.5

## On a bent face: how far an edge reaches out of its letter, as a share of its width in pixels (as a [Label3D] draws it), how
## far under the ink it lies (meters), and how many pieces its round ends are cut in.
const EDGE_SHARE := 0.25
const EDGE_UNDER := 0.00006
const ROUND := 4

## What a face says of its lettering beside [constant NUMBERS]: read by [method sanitize], told by [method told].
const WORDS := ["text", "hand", "family", "caps", "page", "ink", "rim", "foil"]

## The face's part as written: its `size` (cm) and how its words are set. Kept through a copy of its thing ([method
## PropRig.copy]), as its words and its foil are.
@export_storage var part := {}
## The words it says now.
@export_storage var text := ""
## The material its letters are cut from, null for printed words.
@export_storage var foil: Material = null
## A font its scene hands it in place of its hand's (a book written by hand has its name in that hand); null for its own.
@export_storage var handed: Font = null
## What its face is laid round, null for a flat one: shared with every copy.
@export_storage var sheet: SheetWrap = null
## How far off the face its words stand (meters): more where its scene lays something between them (a book's painted plate).
@export_storage var lift := LIFT

var _label: Label3D = null       # printed words, and the edge under a foil
var _type: MeshInstance3D = null # a foil's letters
var _worn: MeshInstance3D = null # the words of a face laid round something: edge, then ink or foil
@export_storage var _worn_as: Array = [] # ...and what they were cut for, so a copy keeps its letters uncut
var _font: Font = null
var _at := Vector2.ZERO          # where the words stand on the face ([method laid_now]'s `at`)


## The words of face [param part] as it stands at [param xf] (meters, in the node it hangs in), its letters cut from
## [param foil] where the face names one of the thing's materials (built by its owner, [method Props.material]), bent with its
## face where that is laid round something ([param round_on]).
static func of(face_part: Dictionary, xf: Transform3D, foil_material: Material = null, round_on: SheetWrap = null) -> FaceWords:
	var w := FaceWords.new()
	w.name = "words"
	w.part = face_part
	w.foil = foil_material
	w.text = String(face_part.get("text", ""))
	w.transform = xf
	w.sheet = round_on
	if round_on != null:
		w._wear()
	return w


## The words of [param style] (a face's lettering, its `text` with it) laid on the top of a thing filling [param box] (meters, its
## own space), where it has no face for them: lying flat, turned [param turn] about the upright (radians, its quarter turns
## counted in the room they have). To be hung in the thing's own node.
static func over(box: AABB, style: Dictionary, turn := 0.0) -> FaceWords:
	var across := posmod(roundi(turn / (PI * 0.5)), 2) == 0
	var room_of := Vector2(box.size.x, box.size.z) if across else Vector2(box.size.z, box.size.x)
	var mid := box.get_center()
	var w := FaceWords.of(style.merged({"size": room_of * 100.0}, true),
		Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(mid.x, box.end.y, mid.z)))
	w.lift = OVER
	return w


## Thing [param thing] (as written) with each face named in [param names] saying its words of [param words] (a name -> its text)
## in place of what it is written with - nothing, where it is given none: a copy.
static func worded(thing: Dictionary, words: Dictionary, names: Array) -> Dictionary:
	var out := thing.duplicate(true)
	_word(out.get("parts", []) if out.get("parts") is Array else [], words, names)
	return out


static func _word(parts: Array, words: Dictionary, names: Array) -> void:
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var d: Dictionary = p
		if d.get("parts") is Array:
			_word(d["parts"], words, names)
		elif String(d.get("shape", "")) == "face" and String(d.get("name", "")) in names:
			d.erase("text")
			if not String(words.get(String(d["name"]), "")).is_empty():
				d["text"] = String(words[String(d["name"])])


## Other words in its place, fitted again.
func say(words: String) -> void:
	text = words
	if _label != null or _type != null or sheet != null:
		_lay()


## Set in [param f] in place of its hand's font (null: its own again).
func hand_font(f: Font) -> void:
	if f == handed:
		return
	handed = f
	_font = null
	if _label != null:
		_label.font = font()
		_label.line_spacing = font().get_height(PX) * (leading() - 1.0)
	if _type != null:
		(_type.mesh as TextMesh).font = font()
		(_type.mesh as TextMesh).line_spacing = font().get_height(PX) * (leading() - 1.0)
	if _label != null or _type != null or sheet != null:
		_lay()


## Standing [param off] the face (meters).
func stand_off(off: float) -> void:
	lift = off
	_stand()


func _enter_tree() -> void:
	if sheet != null:
		_wear()
		return
	# (a copy of a thing brings its nodes with it: found again, the letters' mesh its own)
	if _label == null and _type == null:
		_label = get_node_or_null("print") as Label3D
		_type = get_node_or_null("foil") as MeshInstance3D
		if _type != null:
			_type.mesh = _type.mesh.duplicate()
	if _label == null and _type == null:
		_make()
	_lay()


## The face's size (meters).
func room() -> Vector2:
	return (part["size"] as Vector2) * 0.01 if part.get("size") is Vector2 else Vector2(0.1, 0.05)


## The font its words are set in: the one handed it, else its hand's ([method font_of]), made once.
func font() -> Font:
	if _font == null:
		_font = handed if handed != null else font_of(part)
	return _font


## The words as they are laid on the face now ([method laid], or [method paged] where the face is a `page`): `{text, pixel, at}` -
## `at` the middle of centered words, or the left edge and middle height of a page's.
func laid_now() -> Dictionary:
	var edge := edge_px(part)
	var fill := float(part.get("fill", NUMBERS["fill"][0]))
	var tall := float(part.get("tall", 0.0)) * 0.01
	var most := tall / capital(font()) if tall > 0.0 else INF
	if _paged():
		return paged(_cased(text), font(), room(), fill, most, edge, leading())
	return laid(_cased(text), font(), room(), fill, int(part.get("lines", 1)), edge, most).merged({"at": Vector2.ZERO})


## How far a page's lines stand apart, in their font's line heights (its part's `leading`; 1 as the font is designed).
func leading() -> float:
	return float(part.get("leading", 1.0)) if _paged() else 1.0


func _paged() -> bool:
	return bool(part.get("page", false))


## How high a capital of [param f] is at [constant PX] (pixels).
static func capital(f: Font) -> float:
	return maxf(f.get_ascent(PX) * CAPITAL, 1.0)


## The font face [param style] names: its hand's file or the machine's family, at its `weight`, its letters `spacing` apart.
static func font_of(style: Dictionary) -> Font:
	var hand: Dictionary = HANDS.get(String(style.get("hand", "print")), HANDS["print"])
	var weight := int(style.get("weight", 0))
	var base: Font = null
	if hand.has("system"):
		var sys := SystemFont.new()
		var names := PackedStringArray()
		if not String(style.get("family", "")).is_empty():
			names.append(String(style["family"]))
		names.append_array(PackedStringArray(hand["system"] if not (hand["system"] as Array).is_empty()
			else HANDS["serif"]["system"]))
		sys.font_names = names
		if weight > 0:
			sys.font_weight = weight
		base = sys
	else:
		var path := String(hand.get("font", ""))
		base = load(path) as Font if not path.is_empty() and ResourceLoader.exists(path) else ThemeDB.fallback_font
	var spacing := float(style.get("spacing", 0.0))
	var varied := weight > 0 and not hand.has("system")
	if not varied and is_zero_approx(spacing):
		return base
	var fv := FontVariation.new()
	fv.base_font = base
	if varied:
		if bool(hand.get("varies", false)):
			fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		elif weight >= 600:
			fv.variation_embolden = clampf(float(weight - 400) / 500.0, 0.0, 1.0)
	fv.spacing_glyph = roundi(spacing * 0.01 * float(PX))
	return fv


## The edge drawn round each letter of face [param style]'s words (pixels at [constant PX]): what it asks (`rim`), else its
## hand's own stroke, else none.
static func edge_px(style: Dictionary) -> float:
	if style.has("rim"):
		return float(style.get("rim_width", NUMBERS["rim_width"][0])) * 0.01 * float(PX)
	return float((HANDS.get(String(style.get("hand", "print")), {}) as Dictionary).get("stroke", 0.0))


## [param words] laid on a face [param size] (meters) in [param f]: broken over the number of lines, up to [param lines], that
## sets them largest (words written with a line break keep theirs), inside [param fill] of its width and that share of
## [constant TALL] of its height, an [param edge] (pixels) round each letter counted, a pixel never over [param most].
## `{text, pixel}`: the words with their breaks, and a pixel's size (meters) at [constant PX]. Pure.
static func laid(words: String, f: Font, size: Vector2, fill: float, lines: int, edge := 0.0, most := INF) -> Dictionary:
	var best := {"text": words, "pixel": 0.0}
	var written := words.contains("\n")
	var bits := words.split(" ", false)
	for n in range(1, (1 if written else clampi(lines, 1, maxi(bits.size(), 1))) + 1):
		var broken := words if written or n == 1 else _broken(bits, n, f)
		var rows := broken.split("\n")
		var widest := 1.0
		for row in rows:
			widest = maxf(widest, f.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x)
		widest += 2.0 * edge
		var tall := maxf(f.get_height(PX) * float(rows.size()) + 2.0 * edge, 1.0)
		var pixel := minf(minf(size.x * fill / widest, size.y * fill * TALL / tall), most)
		if pixel > float(best["pixel"]) * 1.02:
			best = {"text": broken, "pixel": pixel}
	return best


## [param words] as they are written on a page [param size] (meters) in [param f]: from its top left, inside a margin even all
## round (what [param fill] leaves of its shorter side), a pixel [param most] at the most - smaller while a line is too long for
## the page, to [constant WRAPS] of that, then wrapped, and smaller again only where the lines overrun it, which stand [param
## apart] line heights from each other. `{text, pixel, at}`: `at` their left edge and middle height. Pure.
static func paged(words: String, f: Font, size: Vector2, fill: float, most := INF, edge := 0.0, apart := 1.0) -> Dictionary:
	var page := size - Vector2.ONE * minf(size.x, size.y) * (1.0 - fill)
	var written := words.split("\n").size()
	var high := f.get_height(PX)
	var tall_of := func(rows: int) -> float: return high * (1.0 + apart * float(rows - 1)) + 2.0 * edge
	var pixel := minf(most, page.y / float(tall_of.call(written)))
	var asked := pixel
	var broken := words
	while pixel > asked * 0.02:
		broken = _wrapped(words, f, page.x / pixel - 2.0 * edge)
		var rows := broken.split("\n")
		var widest := 0.0
		for row in rows:
			widest = maxf(widest, f.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x)
		var fits := (widest + 2.0 * edge) * pixel <= page.x \
			and float(tall_of.call(rows.size())) * pixel <= page.y
		if fits and (rows.size() == written or pixel <= asked * WRAPS):
			break
		pixel *= 0.97
	var tall := float(tall_of.call(broken.count("\n") + 1)) * pixel
	return {"text": broken, "pixel": pixel, "at": Vector2(edge * pixel - page.x * 0.5, (page.y - tall) * 0.5)}


## [param words] with every line longer than [param wide] (pixels at [constant PX]) broken at the last space that fits.
static func _wrapped(words: String, f: Font, wide: float) -> String:
	var out := PackedStringArray()
	for line in words.split("\n"):
		var row := ""
		for bit in line.split(" ", false):
			var longer := bit if row.is_empty() else row + " " + bit
			if not row.is_empty() and f.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x > wide:
				out.append(row)
				longer = bit
			row = longer
		out.append(row)
	return "\n".join(out)


## [param bits] (words) over [param n] lines as even as they go: each line filled to the mean width before the next begins.
static func _broken(bits: PackedStringArray, n: int, f: Font) -> String:
	var widths := PackedFloat32Array()
	var whole := 0.0
	var gap := f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
	for b in bits:
		widths.append(f.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x)
		whole += widths[widths.size() - 1] + gap
	var rows := PackedStringArray()
	var row := PackedStringArray()
	var run := 0.0
	var done := 0.0
	for i in bits.size():
		var w := widths[i] + gap
		var left := n - rows.size()
		# (a line is closed once it has its share of what is left - never the last, which takes the rest)
		if not row.is_empty() and left > 1 and run + w * 0.5 > (whole - done) / float(left):
			rows.append(" ".join(row))
			done += run
			row = PackedStringArray()
			run = 0.0
		row.append(bits[i])
		run += w
	rows.append(" ".join(row))
	return "\n".join(rows)


func _cased(words: String) -> String:
	return words.to_upper() if bool(part.get("caps", false)) else words


## Its nodes, made on the app's thread: printed words a [Label3D] in the face's ink; a foil's letters a [TextMesh] of its
## material, with a [Label3D] under them showing only its edge where the face asks one.
func _make() -> void:
	var edge := edge_px(part)
	if foil == null or edge > 0.0:
		_label = Label3D.new()
		_label.name = "print"
		_label.font = font()
		_label.font_size = PX
		_label.shaded = true
		_label.double_sided = false
		# (a page's writing is small and its strokes thin: blended, since a cut would drop them from across a desk)
		_label.alpha_cut = Label3D.ALPHA_CUT_DISABLED if _paged() else Label3D.ALPHA_CUT_DISCARD
		_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _paged() else HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.line_spacing = font().get_height(PX) * (leading() - 1.0)
		_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink := Color.html(String(part.get("ink", "#141414")))
		_label.modulate = ink if foil == null else Color(ink, 0.0)
		_label.outline_size = roundi(edge)
		_label.outline_modulate = Color.html(String(part["rim"])) if part.has("rim") else ink
		add_child(_label)
	if foil != null:
		_type = MeshInstance3D.new()
		_type.name = "foil"
		var tm := TextMesh.new()
		tm.font = font()
		tm.font_size = PX
		tm.curve_step = CUT
		tm.depth = foil_deep()
		tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _paged() else HORIZONTAL_ALIGNMENT_CENTER
		tm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tm.line_spacing = font().get_height(PX) * (leading() - 1.0)
		tm.material = foil
		_type.mesh = tm
		_type.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_type)
	_stand()


## How deep a foil's letters are (meters): as raised as the face says, a leaf at the least.
func foil_deep() -> float:
	return maxf(float(part.get("raised", NUMBERS["raised"][0])) * 0.01, LEAF)


## Its nodes as far off the face as it stands: a foil's letters resting on the face, the edge under them.
func _stand() -> void:
	if sheet != null:
		_wear()
	if _label != null:
		_label.position = Vector3(_at.x, _at.y, lift)
	if _type != null:
		_type.position = Vector3(_at.x, _at.y, lift + LIFT + (_type.mesh as TextMesh).depth * 0.5)


## The words it says set on its nodes, laid and fitted ([method laid]).
func _lay() -> void:
	if sheet != null:
		_wear()
		return
	var l := laid_now()
	if _label != null:
		_label.text = String(l["text"])
		_label.pixel_size = float(l["pixel"])
	if _type != null:
		var tm: TextMesh = _type.mesh
		tm.text = String(l["text"])
		tm.pixel_size = float(l["pixel"])
		_type.visible = not text.is_empty()
	_at = l["at"]
	_stand()


## The words it says cut and bent on its sheet ([SheetWrap]): the edge round them under their ink or their foil. Cut as it is
## made, on its thing's worker - it is all geometry, no [Label3D] - and again only for other words, another font or another stand.
func _wear() -> void:
	if _worn == null:
		_worn = get_node_or_null("worn") as MeshInstance3D
	if _worn == null:
		_worn = MeshInstance3D.new()
		_worn.name = "worn"
		_worn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_worn)
	var as_now := [text, handed, lift]
	if _worn_as == as_now:
		return
	_worn_as = as_now
	_worn.mesh = null
	var l := laid_now()
	if String(l["text"]).strip_edges().is_empty() or float(l["pixel"]) <= 0.0:
		return
	var cut := GlyphCut.of(String(l["text"]), font(), PX, CUT, _paged(), leading())
	var px := float(l["pixel"])
	if _paged():
		var by := Transform2D(0.0, (l["at"] as Vector2) / px)
		cut["fill"] = by * (cut["fill"] as PackedVector2Array)
		var moved: Array[PackedVector2Array] = []
		for ring: PackedVector2Array in cut["rings"]:
			moved.append(by * ring)
		cut["rings"] = moved
	var rings: Array[PackedVector2Array] = cut["rings"]
	var deep := foil_deep() if foil != null else 0.0
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for p: Vector2 in cut["fill"]:
		v.append(Vector3(p.x * px, p.y * px, lift + (LIFT + deep if foil != null else 0.0)))
		n.append(Vector3.BACK)
	if v.is_empty():
		return
	if foil != null:
		_walled(rings, px, lift + LIFT, deep, v, n)
	var uv := PackedVector2Array()
	for p in v:
		uv.append(Vector2(p.x, -p.y) / room() + Vector2(0.5, 0.5))
	var ink := Color.html(String(part.get("ink", "#141414")))
	var made := ArrayMesh.new()
	var edge := edge_px(part) * EDGE_SHARE
	if edge > 0.0:
		var under := PackedVector3Array()
		for p in edged(rings, edge):
			under.append(Vector3(p.x * px, p.y * px, lift if foil != null else lift - EDGE_UNDER))
		var up := PackedVector3Array()
		up.resize(under.size())
		up.fill(Vector3.BACK)
		var none := PackedVector2Array()
		none.resize(under.size())
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sheet.bent(under, up, none))
		made.surface_set_material(0, _inked(Color.html(String(part["rim"])) if part.has("rim") else ink))
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sheet.bent(v, n, uv))
	made.surface_set_material(made.get_surface_count() - 1, foil if foil != null else _inked(ink))
	_worn.mesh = made


## Ink [param c] on a bent face: lit as its surface is, as a printed label's is.
static func _inked(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


## The walls of letters outlined by [param rings] (pixels, [param px] meters each), standing [param deep] from height [param z]:
## onto [param v] and [param n].
static func _walled(rings: Array[PackedVector2Array], px: float, z: float, deep: float, v: PackedVector3Array,
		n: PackedVector3Array) -> void:
	for ring in rings:
		for i in ring.size():
			var p := ring[i] * px
			var q := ring[(i + 1) % ring.size()] * px
			# (a letter is on the left of its outline, so out of it is the right)
			var away := Vector3(q.y - p.y, p.x - q.x, 0.0).normalized()
			var a := Vector3(p.x, p.y, z)
			var b := Vector3(q.x, q.y, z)
			var up := Vector3(0.0, 0.0, deep)
			v.append_array([a, b + up, b, a, a + up, b + up])
			n.append_array([away, away, away, away, away, away])


## A band [param wide] either side of every outline of [param rings], its corners round: triangles wound as a front is.
static func edged(rings: Array[PackedVector2Array], wide: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for ring in rings:
		for i in ring.size():
			var p := ring[i]
			var q := ring[(i + 1) % ring.size()]
			if p == q:
				continue
			var way := (q - p).normalized() * wide
			# a pill round the edge: half a turn about each end
			var pill := PackedVector2Array()
			for k in ROUND + 1:
				pill.append(q + way.rotated(PI * 0.5 - PI * float(k) / float(ROUND)))
			for k in ROUND + 1:
				pill.append(p + way.rotated(-PI * 0.5 - PI * float(k) / float(ROUND)))
			for k in range(1, pill.size() - 1):
				out.append_array([pill[0], pill[k], pill[k + 1]])
	return out


## A face's lettering as [param p] (as written) says it, made safe into [param out]: only what it says, a `foil` only where it
## names one of the thing's [param mats].
static func sanitize(p: Dictionary, out: Dictionary, mats: Dictionary) -> void:
	var words := Props._text(p.get("text", ""), 200) if p.get("text") is String else ""
	if not words.is_empty():
		out["text"] = words
	var hand := String(p["hand"]).strip_edges().to_lower() if p.get("hand") is String else ""
	if HANDS.has(hand):
		out["hand"] = hand
	if p.get("family") is String and not String(p["family"]).strip_edges().is_empty():
		out["family"] = Props._text(p["family"], 60)
	for k: Variant in ["caps", "page"]:
		if p.has(k):
			out[k] = Props._flag(p[k])
	for k: Variant in ["ink", "rim"]:
		if p.get(k) is String and not String(p[k]).strip_edges().is_empty():
			out[k] = Props._color(p[k], "#141414")
	for k: Variant in NUMBERS:
		if p.has(k):
			var n: Array = NUMBERS[k]
			out[k] = Props._num(p[k], float(n[0]), float(n[1]), float(n[2]))
	var of_mat := String(p["foil"]).strip_edges() if p.get("foil") is String else ""
	if mats.has(of_mat) and not of_mat.is_empty():
		out["foil"] = of_mat


## A face's lettering as an agent is told it: every field, and every hand by its key.
static func told() -> String:
	var hands := PackedStringArray()
	for k: Variant in HANDS:
		hands.append("%s (%s)" % [k, Registry.blurb(HANDS, k)])
	return "LETTERING, how a face's `text` is set - the words as large as fit the face, broken over lines where that sets them larger: `hand` the typeface, one of %s. `family` with hand system: the family's name. `weight` 100-900 (400 regular, 700 bold; where the hand takes any weight, else 600 and over thickens it). `spacing` between letters, hundredths of a letter's height (0 as designed; 8-20 is the wide tracking of an engraved title). `caps` true sets it all in capitals. `tall`: the most a capital letter may stand, centimeters, where the words should not grow to fill the face (0 as large as fits) - an engraved name, a note in a person's hand. `page` true writes the words as on a page - from the top left corner, a line too long wrapped - for a note, a list or a letter. `fill` 0.15-1: the share of the face's width the words may take (0.86 unless said) - a small title in a wide margin is a low fill. `lines`: the most lines they may be broken over (1 unless said; up to 4). `ink` their color, #rrggbb. `rim` a second color drawn round each letter (a gold title with a dark edge, a dark one with a pale halo) and `rim_width` its width, hundredths of a letter's height (6 unless said). `foil`: the name of one of the thing's own materials to CUT THE LETTERS FROM in place of ink - a gold or silver for gilt stamping (a `metal` mirrors its room and goes dark in a dim one; a polished `painted` gold reads in any light), the cover's own leather or cloth for blind embossing - standing `raised` centimeters off the face (0.02 a stamped foil, 0.05-0.15 embossed), lit and shadowed as the thing is." \
		% ", ".join(hands)
