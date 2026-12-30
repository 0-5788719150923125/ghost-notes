extends RefCounted
class_name Icons

## Icons - the few pictures a button wears in place of words. Drawn, never imported: each is a stroke
## path on a 24-unit square, made into a texture at the size it is asked for ([method texture]), so a
## phone's button is as sharp as a desktop's and a new icon is a row, with no file for the import step to
## miss (a `--path .` run never imports). Drawn white: a [Button] tints its icon by its own state colors.
## A button that wears one says what it does in its tooltip. The paths are our own plain geometry.

## One row an icon: `label` (what the button does), `blurb`, and `svg`, the shapes inside a 24x24 view.
const ROWS := {
	"new": {"label": "New note",
		"blurb": "A plus: a new note, with nothing on it yet.",
		"svg": "<path d=\"M12 5v14M5 12h14\"/>"},
	"existing": {"label": "Existing note",
		"blurb": "A folder: a markdown file from anywhere, kept in the list where it is.",
		"svg": "<path d=\"M3 6.5A1.5 1.5 0 0 1 4.5 5H9l2 2.5h8.5A1.5 1.5 0 0 1 21 9v9.5a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 18.5z\"/>"},
	"code": {"label": "New note from a code",
		"blurb": "A number sign: a world drawn from its code, kept as a note.",
		"svg": "<path d=\"M9.5 4 7.5 20M16.5 4l-2 16M4.5 9h15.5M4 15h15.5\"/>"},
	"browser": {"label": "Browser",
		"blurb": "A globe: ghost's own browser, for the sites a show goes up to.",
		"svg": "<circle cx=\"12\" cy=\"12\" r=\"8.5\"/><path d=\"M3.5 12h17M12 3.5c5 5 5 12 0 17M12 3.5c-5 5-5 12 0 17\"/>"},
	"search": {"label": "Search",
		"blurb": "A magnifier: the notes narrowed to those that say what is typed.",
		"svg": "<circle cx=\"10.5\" cy=\"10.5\" r=\"6.5\"/><path d=\"M15.5 15.5 21 21\"/>"},
	"open": {"label": "Open the whole note",
		"blurb": "An arrow out of a box: the note on its own panel, where + attaches what it becomes.",
		"svg": "<path d=\"M14 4h6v6M20 4l-8 8\"/><path d=\"M18 14v4.5a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 4 18.5v-11A1.5 1.5 0 0 1 5.5 6H10\"/>"},
	"delete": {"label": "Delete this note",
		"blurb": "A bin: the note thrown away, asked first.",
		"svg": "<path d=\"M4 7h16M9.5 7V4.5h5V7M6 7l1 12.5A1.5 1.5 0 0 0 8.5 21h7a1.5 1.5 0 0 0 1.5-1.5L18 7\"/>"},
	"graphics": {"label": "Graphics",
		"blurb": "A framed picture, a hill and a sun: how finely the picture is drawn, live and in an export.",
		"svg": "<rect x=\"3\" y=\"5\" width=\"18\" height=\"14\" rx=\"1.5\"/><circle cx=\"9\" cy=\"10\" r=\"1.5\"/><path d=\"M21 15.5 16 11l-9 8\"/>"},
	"dex": {"label": "Dex",
		"blurb": "Books on a shelf, one leaning: what the library keeps, props and voices.",
		"svg": "<rect x=\"4\" y=\"5\" width=\"3.5\" height=\"15\" rx=\"0.5\"/><rect x=\"9\" y=\"7\" width=\"3.5\" height=\"13\" rx=\"0.5\"/><path d=\"M14.5 20 17.6 7.6l3.3.9-3.1 11.5\"/><path d=\"M3 20h18\"/>"},
	"link": {"label": "Your desktop's notes",
		"blurb": "Two arrows round each other: this phone's notes and a desktop's kept as one.",
		"svg": "<path d=\"M4 11a8 8 0 0 1 13.6-4.6L20 9M20 4v5h-5\"/><path d=\"M20 13a8 8 0 0 1-13.6 4.6L4 15M4 20v-5h5\"/>"},
	"working": {"label": "Being made",
		"blurb": "Three arrows chasing each other round a triangle: a step at work ([Spinner]).",
		"svg": "<path transform=\"rotate(0 12 12)\" d=\"M10.3 5.3 L12.0 2.4 L16.8 10.8 L18.2 6.6\"/><path transform=\"rotate(120 12 12)\" d=\"M10.3 5.3 L12.0 2.4 L16.8 10.8 L18.2 6.6\"/><path transform=\"rotate(240 12 12)\" d=\"M10.3 5.3 L12.0 2.4 L16.8 10.8 L18.2 6.6\"/>"},
	"play": {"label": "Make it",
		"blurb": "A filled triangle: a press makes what waits.",
		"svg": "<path fill=\"#ffffff\" d=\"M8 5.5v13l10.5-6.5z\"/>"},
	"stop": {"label": "Stop",
		"blurb": "A filled square: a press stops what is under way.",
		"svg": "<rect fill=\"#ffffff\" x=\"6.5\" y=\"6.5\" width=\"11\" height=\"11\" rx=\"1\"/>"},
	"again": {"label": "Again",
		"blurb": "An arrow going round: a press makes it again.",
		"svg": "<path d=\"M19 12a7 7 0 1 1-2.2-5.1\"/><path d=\"M17.5 3v4.2h-4.2\"/>"},
	"setup": {"label": "Setup",
		"blurb": "A wrench: what ghost runs on, and what it fetches for itself.",
		"svg": "<path d=\"M14.7 6.3a4 4 0 0 0 5 5L21 10a5.5 5.5 0 0 1-6.6 4.4L7 21.8a2 2 0 0 1-2.8-2.8l7.4-7.4A5.5 5.5 0 0 1 16 5z\"/>"},
	"made": {"label": "Made",
		"blurb": "A tick: everything the note asks for is made.",
		"svg": "<path d=\"M4.5 12.5 9.5 17.5 19.5 6.5\"/>"},
	"failed": {"label": "Failed",
		"blurb": "A cross: a step stopped on an error.",
		"svg": "<path d=\"M6 6l12 12M18 6 6 18\"/>"},
	"look": {"label": "To look at",
		"blurb": "A triangle with a mark: something stale or found wrong, to look at.",
		"svg": "<path d=\"M12 3.5 21.5 20h-19z\"/><path d=\"M12 10v4.5M12 17.4v.1\"/>"},
	"waiting": {"label": "Not made yet",
		"blurb": "An empty ring: something the note asks for, not made yet.",
		"svg": "<circle cx=\"12\" cy=\"12\" r=\"7\"/>"},
	"chat": {"label": "Chat",
		"blurb": "A speech bubble: a box to write to the conversation in, opened and closed.",
		"svg": "<path d=\"M4 5.5A1.5 1.5 0 0 1 5.5 4h13A1.5 1.5 0 0 1 20 5.5v9a1.5 1.5 0 0 1-1.5 1.5H10l-4.5 4v-4h0A1.5 1.5 0 0 1 4 14.5z\"/>"},
	"export": {"label": "Export this note",
		"blurb": "An arrow up out of a tray: the note written out to a file elsewhere.",
		"svg": "<path d=\"M12 15V4M7.5 8.5 12 4l4.5 4.5\"/><path d=\"M5 13v5.5A1.5 1.5 0 0 0 6.5 20h11a1.5 1.5 0 0 0 1.5-1.5V13\"/>"},
	"render": {"label": "Render the video",
		"blurb": "An arrow down onto a line: the show rendered to a video file.",
		"svg": "<path d=\"M12 4v11M7.5 10.5 12 15l4.5-4.5\"/><path d=\"M5 19.5h14\"/>"},
	"home": {"label": "Home",
		"blurb": "A house: back to the notes list.",
		"svg": "<path d=\"M4 11.5 12 4.5l8 7\"/><path d=\"M6.5 9.5V19.5h11V9.5\"/>"},
	"console": {"label": "Console",
		"blurb": "A prompt and a cursor: the app's own log, live.",
		"svg": "<path d=\"M5 7l5 5-5 5\"/><path d=\"M12 18h7\"/>"},
}

## The stroke, in the view's units.
const STROKE := 2.0

static var _made := {}


## [param key]'s icon, [param px] pixels square (made once per size), or null for a key with no row.
static func texture(key: String, px: int) -> Texture2D:
	var id := "%s@%d" % [key, px]
	if _made.has(id):
		return _made[id]
	if not ROWS.has(key):
		return null
	var svg := ("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" "
		+ "fill=\"none\" stroke=\"#ffffff\" stroke-width=\"%s\" stroke-linecap=\"round\" stroke-linejoin=\"round\">%s</svg>") \
		% [STROKE, String(ROWS[key]["svg"])]
	var img := Image.new()
	# a quarter pixel over, so the loader lands on px whether it rounds or floors
	if img.load_svg_from_string(svg, (maxf(px, 1) + 0.25) / 24.0) != OK:
		return null
	var tex := ImageTexture.create_from_image(img)
	_made[id] = tex
	return tex


## A button that wears icon [param key] and no words, [param px] pixels square inside its padding: its
## tooltip says what it does ([param tip], else the row's label).
static func button(key: String, px: int, tip := "") -> Button:
	var b := Button.new()
	b.icon = texture(key, px)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = false
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip if not tip.is_empty() else Registry.label(ROWS, key)
	var side := px + roundi(px * 0.66)
	b.custom_minimum_size = Vector2(side, side)
	return b


## A padlock, closed or open (a glyph the theme's fonts lack is a font search at every layout -
## Boot.lend_symbol_fonts): 14 by 12 pixels, its edges smoothed (each pixel covered as far as the shape
## reaches into it). Closed, its shackle stands over the body; open, it is swung to the left, hooked in
## by its right leg alone.
static func padlock(closed: bool) -> ImageTexture:
	var key := "closed" if closed else "open"
	if _locks.has(key):
		return _locks[key]
	var img := Image.create(LOCK_SIZE.x, LOCK_SIZE.y, false, Image.FORMAT_RGBA8)
	for y in LOCK_SIZE.y:
		for x in LOCK_SIZE.x:
			var a := clampf(0.5 - lock_distance(Vector2(x + 0.5, y + 0.5), closed), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, 0.88 * a))
	_locks[key] = ImageTexture.create_from_image(img)
	return _locks[key]


const LOCK_SIZE := Vector2i(14, 12)


## How far [param p] (pixels of the icon) lies outside the padlock, negative inside: its body a rounded box with a keyhole, its
## shackle an arch of stroke 1.4 px - over the body when [param closed], swung to its left when not.
static func lock_distance(p: Vector2, closed: bool) -> float:
	var c := Vector2(9.0, 8.6)                    # the body: 8 by 6, its corners rounded
	var half := Vector2(4.0, 3.0)
	var q := (p - c).abs() - (half - Vector2(1.2, 1.2))
	var body := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 1.2
	body = maxf(body, -(p.distance_to(Vector2(9.0, 8.3)) - 1.0))       # ...less its keyhole
	var w := 0.7                                   # half the shackle's stroke
	var r := 2.4
	var ac := Vector2(9.0, 3.4) if closed else Vector2(4.2, 2.9)      # the arch's middle: over the body, or swung left
	var arch := absf(p.distance_to(ac) - r) - w if p.y <= ac.y else INF
	var right_end := 6.0                          # each leg down into the body - the open one's left leg hangs free
	var left_end := 6.0 if closed else ac.y + 1.4
	var right := _to_segment(p, ac + Vector2(r, 0.0), Vector2(ac.x + r, right_end)) - w
	var left := _to_segment(p, ac - Vector2(r, 0.0), Vector2(ac.x - r, left_end)) - w
	return minf(body, minf(arch, minf(right, left)))


static func _to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static var _locks := {}
