extends RefCounted
class_name PrintedCard

## PrintedCard - a small card as it is printed: its face, its back and the page of a booklet that goes with it, composed in 2D
## round pictures, from a row of `data/prints/` ([constant SCHEMA]: its measures) and a deck's `look`.
##
## A picture is the card's illustration and nothing else; the stock, the frame, the numeral and the name are printed round it
## here, so every card of a deck shares one frame and every name is spelled right. The back is the same: its design inside the
## deck's frame. Two frames print no border: one of the row's `bare` styles, whose picture is the whole card, its type set over it
## on a veil of the stock ([method type_boxes]); and one of its `written`, whose writing is its face ([method written_layout]).
##
## A `look` (all optional): `frame` {`style`, `window` ([Outlines]), `ornament`, `stock`, `ink`, `accent` ([Trim], [Colors]),
## `hand`, `ruling`}, `title_face` ([Fonts]), `palette` and `page` (the booklet page's column, [TypeColumn]). A `card`: `key`,
## `name`, `numeral`, `booklet` {`keywords`, `upright`, `reversed`}, `reversed` and, where it is written, `writing` {`title`,
## `lines`}.
##
## Each is a stopped subviewport ([method viewport]): drawn once, then held as a texture in VRAM, and drawn again only when
## something it shows changes ([method redraw]). Never read back to the CPU.
##
## Test: tests/world/printed_card_unit.gd, tests/world/cards_check.gd, tests/world/card_veil_check.gd (pixels).

const PAIR := {"type": "list", "of": {"type": "number", "min": 0.0, "max": 8192.0}, "required": true}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is printed."},
	"blurb": {"type": "text", "required": true, "blurb": "How it looks, in a sentence."},
	"px": {"type": "number", "min": 0.0, "max": 8192.0, "required": true, "blurb": "A face's short side (px)."},
	"written_px": {"type": "number", "min": 0.0, "max": 8192.0, "required": true,
		"blurb": "...and a written one's, whose lines are finer."},
	"painted": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 8192.0}, "required": true,
		"blurb": "The canvas its pictures and its back are painted on (px)."},
	"border": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
		"blurb": "The stock left round the picture, a share of the card's width."},
	"bands": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 8192.0}, "required": true,
		"blurb": "The room over the picture for its numeral and under it for its name, shares of the height."},
	"details": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
		"blurb": "How much of its window the picture keeps where the card's facts are on its front."},
	"ornament": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 8192.0}, "required": true,
		"blurb": "How far in from the edge an ornament runs, and the room it takes (shares of the width)."},
	"round_least": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
		"blurb": "The least an ornament's corners are rounded."},
	"bare": {"type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "The frame styles with no border: the picture is the whole card."},
	"written": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "The frame styles whose writing is the face."},
	"styles": {"type": "map", "of": {"type": "told"}, "default": {},
		"blurb": "The frame styles beside the trims round a window ([Trim]), as whoever picks one is told them."},
	"rulings": {"type": "map", "of": {"type": "told"}, "default": {}, "blurb": "What a written one's stock is ruled with."},
	"corners": {"type": "map", "required": true, "blurb": "How its corners may be cut.", "of": {"type": "record", "fields": {
		"r": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "The radius (meters)."},
		"about": {"type": "told", "required": true, "blurb": "As whoever picks it is told it."}}}},
	"sizes": {"type": "map", "required": true, "blurb": "The sizes it comes in.", "of": {"type": "record", "fields": {
		"size": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 10.0}, "required": true,
			"blurb": "Across and tall as it is read (meters): one wider than tall is printed and held sideways."},
		"about": {"type": "told", "required": true, "blurb": "As whoever picks it is told it."}}}},
	"cut": {"type": "list", "of": {"type": "key"}, "required": true,
		"blurb": "The size and the corners of a look that names none."},
	"stock": {"type": "color", "required": true, "blurb": "The stock of a look that names none."},
	"ink": {"type": "color", "required": true, "blurb": "...its ink."},
	"accent": {"type": "color", "required": true, "blurb": "...its second color."},
	"palette": {"type": "list", "of": {"type": "color"}, "required": true, "blurb": "...and its palette."},
	"type": {"type": "record", "required": true, "blurb": "Its name and its numeral.", "fields": {
		"face": {"type": "key", "required": true, "blurb": "The type face of a look that names none."},
		"caps": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "The faces a name is set in capitals in."},
		"name": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "The name's largest size, a share of the height."},
		"numeral": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "...and the numeral's."},
		"pad": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "The room kept each side of a name, a share of the width."},
		"facts_numeral": {"type": "number", "min": 0.0, "max": 8192.0, "required": true,
			"blurb": "The numeral's size over a front with the card's facts on it (px)."}}},
	"back": {"type": "record", "required": true, "blurb": "Its back.", "fields": {
		"design": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "The share of the height at each end its design keeps its marks out of: an arch is fitted to the rest."},
		"pad": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "How far an arch stands clear of the design, a share of the width."},
		"flattest": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "The flattest an arch's dome may be."},
		"in": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "How far inside the window a panel of facts lies, and an arch's dome is measured, a share of the window's width."},
		"paper": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "How much paler than the stock the panel's paper is."},
		"round": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "How round its corners are."},
		"line": {"type": "number", "min": 0.0, "max": 8192.0, "required": true, "blurb": "The line round it (px)."},
		"line_in": {"type": "number", "min": 0.0, "max": 8192.0, "required": true, "blurb": "...so far inside it (px)."},
		"line_round": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "...its corners so round."}}},
	"over": {"type": "record", "required": true,
		"blurb": "Type set over a picture: each band's top and foot as shares of the height.", "fields": {
		"in": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "How far in from each side it is set, a share of the width."},
		"numeral": PAIR, "name": PAIR, "facts": PAIR,
		"veil_past": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "How far past the type the veil is at full strength."},
		"veil_fade": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "...and how far it then takes to fade."},
		"veil_most": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "The heaviest veil under a name ([method Legible.veil_under])."},
		"facts_veil_most": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "...and under running text."},
		"keyline": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "The line of the veil's color round each letter, a share of its size."}}},
	"writing": {"type": "record", "required": true, "blurb": "A written card, in shares of its short side.", "fields": {
		"margin": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "Kept clear all round."},
			"head": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "How far under the margin the line under its title is."},
		"title": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "The title's largest size."},
		"pitch": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 8192.0}, "required": true,
			"blurb": "From line to line, at the largest and the smallest."},
		"rule": {"type": "color", "required": true, "blurb": "Its ruled lines' color."},
		"rule_shows": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "How strongly a rule shows."},
		"grid_shows": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "...and a graph paper's."}}},
	"stand_in": {"type": "record", "required": true,
		"blurb": "A part of another card's picture where nobody painted one's own ([method stand_in]).",
		"fields": {"share": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 8192.0}, "required": true,
			"blurb": "How much of the picture's width and height it is, between these."},
			"tint": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
				"blurb": "How far one of the deck's colors tints it."}}},
	"page": {"type": "record", "required": true, "blurb": "Its booklet's page.", "fields": {
		"px": PAIR,
			"column": {"type": "key", "required": true, "blurb": "The column a look that names none is set by (data/columns/)."},
		"round": {"type": "number", "min": 0.0, "max": 1.0, "required": true, "blurb": "How round its corners are."},
		"darker": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "The most one page is darker than the stock, so two are not one sheet."},
		"blots": {"type": "count", "default": 0, "blurb": "The soft blotches of its grain."},
		"pale": {"type": "number", "min": 0.0, "max": 1.0, "required": true,
			"blurb": "How far its pale type goes toward the paper."},
		"silent": {"type": "text", "required": true, "blurb": "What it prints where the card has no entry."}}},
	"columns": {"type": "record", "required": true,
		"blurb": "The columns its facts are set by, printed on its front or its back.", "fields": {
		"front": {"type": "key", "required": true}, "back": {"type": "key", "required": true}}},
	"reversed": {"type": "text", "default": "", "blurb": "What is printed of a card that lies upside down."}}}

## How many strips a veil's fade is drawn in.
const STRIPS := 12

var row := {}
var look := {}
var frame := {}
## The card's own size (meters), its corners' radius (a share of its width), and its face's pixels: its short side the row's, so
## one held sideways is as sharp across its height as a tall one across its width.
var size := Vector2.ONE
var corner := 0.0
var px := Vector2i.ONE
var bare := false
var written := false


## A card [param of_size] across and tall (meters), its corners rounded [param round] of its width, printed as row [param of_row]
## says in [param of_look].
func _init(of_row: Dictionary, of_look := {}, of_size := Vector2(0.07, 0.12), round := 0.0) -> void:
	row = of_row
	look = of_look
	frame = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	size = of_size
	corner = round
	var style := String(frame.get("style", "")).strip_edges().to_lower()
	bare = (row["bare"] as Array).has(style)
	written = (row["written"] as Array).has(style)
	var short := float(row["written_px" if written else "px"])
	px = Vector2i(roundi(short * size.x / size.y), int(short)) if size.x > size.y \
		else Vector2i(int(short), roundi(short * size.y / size.x))


static var _rows: Dictionary[String, Dictionary] = {}
static var _lock := Mutex.new()


## The row `data/prints/`[param key], filled, read once.
static func row_of(key: String) -> Dictionary:
	_lock.lock()
	var out: Dictionary = _rows.get(key, {})
	if out.is_empty():
		out = Schema.filled(Data.read("prints", key), SCHEMA)
		_rows[key] = out
	_lock.unlock()
	return out


static func _pair(v: Variant) -> Vector2:
	return Vector2(float((v as Array)[0]), float((v as Array)[1]))


## The canvas its pictures are painted on, and its booklet page's (px).
func painted() -> Vector2i:
	return Vector2i(_pair(row["painted"]))


func page_px() -> Vector2:
	return _pair(_part("page")["px"])


func _part(key: String) -> Dictionary:
	return row[key]


## A viewport holding [param canvas], sized [param px], drawn once.
static func viewport(host: Node, canvas: Node2D, px: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = px
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(canvas)
	host.add_child(vp)
	return vp


static var _slabs := {}                   # "size|radius|thickness" -> its mesh


## Its slab, [param thick] thick, its corners a share of [param wide]: shared by all of a size.
func slab(thick: float, wide: float) -> ArrayMesh:
	var r := minf(corner * wide, size.x * 0.12)
	var key := "%.5f|%.5f|%.5f|%.5f" % [size.x, size.y, r, thick]
	_lock.lock()
	if not _slabs.has(key):
		_slabs[key] = RoundedSlab.mesh(size, thick, r)
	var out: ArrayMesh = _slabs[key]
	_lock.unlock()
	return out


## A mesh of [param of_slab] wearing [param front] and [param back], its edge [param edge].
static func worn(of_slab: ArrayMesh, front: Material, back: Material, edge: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = of_slab
	wear(out, front, back)
	out.set_surface_override_material(2, edge)
	return out


static func wear(m: MeshInstance3D, front: Material, back: Material) -> void:
	if m.get_surface_override_material(0) != front or m.get_surface_override_material(1) != back:
		m.set_surface_override_material(0, front)
		m.set_surface_override_material(1, back)


## Draw [param vp] again, once (its content changed).
static func redraw(vp: SubViewport) -> void:
	if vp == null:
		return
	for c in vp.get_children():
		if c is CanvasItem:
			(c as CanvasItem).queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## What a back's window cuts off its canvas, in the canvas's pixels: x off each side, y off each end, one of them nothing - worked
## out as the back is drawn ([method PictureFit.cover], [method window]), so a painter is told what is really cut.
func back_cut() -> Vector2i:
	var src := PictureFit.cover(Vector2(painted()), window(true).size)
	return Vector2i(roundi(src.position.x), roundi(src.position.y))


## [param tex] drawn into the window [param hole] (a [method outline] round [param dst]), cropped to cover
## [param dst] - the picture cut to the window's shape. [param part] is the part
## of that picture drawn (`{crop, mirror, tint}`, [method stand_in]) - all of it, as it is, when empty.
static func _cover_shape(ci: CanvasItem, tex: Texture2D, dst: Rect2, hole: PackedVector2Array, part := {}) -> void:
	var ts := Vector2(tex.get_size())
	var src := PictureFit.cover(ts, dst.size)
	var crop: Rect2 = part.get("crop", Rect2(0.0, 0.0, 1.0, 1.0))
	src = Rect2(src.position + crop.position * src.size, crop.size * src.size)
	var uvs := PackedVector2Array()
	for p in hole:
		var u := (p - dst.position) / dst.size
		if bool(part.get("mirror", false)):
			u.x = 1.0 - u.x
		uvs.append((src.position + u * src.size) / ts)
	ci.draw_polygon(hole, PackedColorArray([part.get("tint", Color.WHITE)]), uvs, tex)


## A painting nobody painted, for a card nobody drew ([member Face.part]): a part of one of the deck's own paintings - `{crop,
## mirror, tint}`, somewhere in it, mirrored or not, tinted toward one of the palette's colors - seeded by [param seed], so the
## card always shows the same one. Painting a card costs a painter's run: enlarged, mirrored and tinted, a corner of another
## card's picture is the deck's hand and colors and no picture the viewer has seen.
func stand_in(seed: int) -> Dictionary:
	var of := _part("stand_in")
	var palette: Array = look.get("palette", []) if look.get("palette") is Array else []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var share := rng.randf_range(float(of["share"][0]), float(of["share"][1]))
	var at := Vector2(rng.randf(), rng.randf()) * (1.0 - share)
	var mirror := rng.randf() < 0.5
	var tint := Color.WHITE
	if not palette.is_empty():
		tint = Color.WHITE.lerp(Colors.color(String(palette[rng.randi_range(0, palette.size() - 1)])).lightened(0.5),
			float(of["tint"]))
	return {"crop": Rect2(at, Vector2(share, share)), "mirror": mirror, "tint": tint}


## A picture not painted yet: a soft field of the deck's own colors, seeded per card - a
## picture still arriving, never a gray broken plate - inside the window [param hole] when it has one.
func _placeholder(ci: CanvasItem, r: Rect2, seed: int, hole := PackedVector2Array()) -> void:
	for piece: Variant in placeholder_pieces(r, seed, hole):
		ci.draw_colored_polygon(piece[0], piece[1])


## [method _placeholder]'s field as `[[polygon, color], ...]`: the window filled, then soft discs cut to it. Only what can be
## drawn: a disc grazing a curved window (an oval) leaves a sliver of three points all but in a line, which the renderer cannot
## triangulate.
func placeholder_pieces(r: Rect2, seed: int, hole := PackedVector2Array()) -> Array:
	var palette: Array = look.get("palette", []) if look.get("palette") is Array else []
	if palette.is_empty():
		palette = row["palette"]
	if hole.is_empty():
		hole = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var a := Colors.color(String(palette[0]))
	var out: Array = [[hole, a.darkened(0.2)]]
	for i in 9:
		var c := Colors.color(String(palette[rng.randi_range(0, maxi(0, palette.size() - 1))]))
		c.a = 0.22
		var p := r.position + Vector2(rng.randf(), rng.randf()) * r.size
		var rad := rng.randf_range(0.12, 0.38) * r.size.x
		for k in 5:
			var disc := PackedVector2Array()
			for j in 24:
				disc.append(p + Vector2.from_angle(TAU * float(j) / 24.0) * rad * (1.0 - float(k) * 0.17))
			for piece in Geometry2D.intersect_polygons(disc, hole):
				if Outlines.drawable(piece):
					out.append([piece, c])
	return out


## The ornament round the card's edge ([Trim]), along [method edge_path], in [param ink] and [param accent].
func ornament(ci: CanvasItem, ink: Color, accent: Color) -> void:
	var wide := float(px.x)
	Trim.draw(ci, Trim.of(ornament_key()), func(out: float) -> PackedVector2Array:
		return edge_path(wide * float(row["ornament"][0]) - out), wide / Trim.UNITS, ink, accent)


## Where the picture goes (pixels): inside a border of stock, with a band above it for the numeral and below it for the name - a
## [param back] has no bands. One printed with an ornament round its edge keeps a wider border for it: the ornament's line, its
## own width, then the frame's outermost rule ([method frame_reach]), so the rules never crowd it. A bare card's and a written
## one's is the whole card.
func window(back := false) -> Rect2:
	var sz := Vector2(px)
	if bare or written:
		return Rect2(Vector2.ZERO, sz)
	var m := sz.x * float(row["border"])
	if ornament_key() != "none":
		m = sz.x * (float(row["ornament"][0]) + float(row["ornament"][1]) + frame_reach())
	var top := 0.0 if back else sz.y * float(row["bands"][0])
	var bottom := 0.0 if back else sz.y * float(row["bands"][1])
	return Rect2(Vector2(m, m + top), Vector2(sz.x - 2.0 * m, sz.y - 2.0 * m - top - bottom))


## The arch round a back's design. A design runs to the edges and keeps its own marks out of the row's `design` share at each end,
## its ornate rectangle among them, so the arch is fitted to that: its foot stands the row's `pad` under the design's foot, and
## its springing line as far above its top, the dome a shallower arch between there and [param win]'s top rather than a half
## circle that would cut the rectangle's corners. The painting keeps the scale it has in [param win] - only the frame and the cut
## move. `{win, dome}`: the arch's box, and its dome's height for [method Outlines.of].
func back_arch(win: Rect2) -> Dictionary:
	var of := _part("back")
	var sz := Vector2(px)
	var pad := sz.x * float(of["pad"])
	var foot := minf(sz.y * (1.0 - float(of["design"])) + pad, win.end.y)
	var spring := maxf(sz.y * float(of["design"]) - pad, win.position.y)
	var half := win.size.x * 0.5 - win.size.x * float(of["in"])
	var dome := clampf((spring - win.position.y) / half, float(of["flattest"]), 1.0)
	return {"win": Rect2(win.position, Vector2(win.size.x, foot - win.position.y)), "dome": dome}


## The picture's window on a front: one with the card's [param details] printed on it keeps the lower part of the face for them -
## a bare one sets them over its painting, which still fills the card.
func front_window(details := false) -> Rect2:
	var full := window()
	if details and not bare and not written:
		return Rect2(full.position, Vector2(full.size.x, full.size.y * float(row["details"])))
	return full


## A written card's writing laid out ([member Face.writing]): its title [param title] on the head line, and [param lines] each on
## a rule of its own, wrapped onto the next one, indented, where it runs long, across the whole card (it has no picture). As large
## as fits every line, from the row's largest `pitch` down; past its smallest, what does not fit is left off with an ellipsis.
## `{pitch, size, head, rules: [y], title: {at, size}, rows: [{text, at}]}` - pixels, in [param font] at its hand's [param scale]
## ([constant SheetWriting.HANDS]).
func written_layout(title: String, lines: PackedStringArray, font: Font, scale := 1.0) -> Dictionary:
	var of := _part("writing")
	var least := float(of["pitch"][1])
	var sz := Vector2(px)
	var short := minf(sz.x, sz.y)
	var m := short * float(of["margin"])
	var head := m + short * float(of["head"])
	var title_w := sz.x - 2.0 * m
	var ts := TypeColumn.fit(font, title, int(short * float(of["title"])), title_w)
	var out := {"head": head,
		"title": {"at": Vector2(m, head - font.get_descent(ts) - short * 0.012), "size": ts, "width": title_w}}
	var bottom := sz.y - m * 0.7
	var line_px := short * float(of["pitch"][0])
	while true:
		var fs := int(line_px * 0.74 * scale)
		var indent := float(fs) * 0.9
		var rows: Array = []
		var y := head + line_px
		var fits := true
		for line in lines:
			var words := String(line).strip_edges().split(" ", false)
			var cur := ""
			var lead := 0.0
			var k := 0
			while fits and k <= words.size():
				var right := sz.x - m
				if k < words.size():
					var next := words[k] if cur.is_empty() else cur + " " + words[k]
					if cur.is_empty() or font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= right - m - lead:
						cur = next
						k += 1
						continue
				if cur.is_empty():
					break
				if y > bottom:
					fits = false
					break
				rows.append({"text": cur, "at": Vector2(m + lead, y - line_px * 0.16)})
				y += line_px
				cur = ""
				lead = indent
				if k >= words.size():
					break
			if not fits:
				break
		if fits or line_px <= short * least:
			if not fits and not rows.is_empty():
				(rows[rows.size() - 1] as Dictionary)["text"] = String((rows[rows.size() - 1] as Dictionary)["text"]) + " ..."
			var rules: Array = []
			var ry := head + line_px
			while ry <= bottom + 0.5:
				rules.append(ry)
				ry += line_px
			out["pitch"] = line_px
			out["size"] = fs
			out["rows"] = rows
			out["rules"] = rules
			return out
		line_px = maxf(short * least, line_px - 1.0)
	return out


## Where a bare card's type goes, set on its painting (pixels): `numeral`, a band at the top; `name`, a band at the foot; `facts`,
## over the lower half when the front prints them. Under each, a veil of the stock ([method Legible.alpha_for]) runs from the
## card's nearer edge to past the type at full strength, then fades into the painting - the painting's own foot gone pale or dark,
## never a plate - and the type is fit to the width the veil runs.
func type_boxes() -> Dictionary:
	var of := _part("over")
	var sz := Vector2(px)
	var x := sz.x * float(of["in"])
	var out := {}
	for k: String in ["numeral", "name", "facts"]:
		var from := float(of[k][0])
		out[k] = Rect2(x, sz.y * from, sz.x - 2.0 * x, sz.y * (float(of[k][1]) - from))
	return out


## The largest size up to [param most] at which [param text] in [param font], ringed by its keyline, fits inside [param box] -
## across it and from its ascent to its descent.
func fit_box(font: Font, text: String, most: int, box: Rect2) -> int:
	var s := most
	while s > 10:
		var ring := keyline(s)
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + ring <= box.size.x \
				and font.get_ascent(s) + font.get_descent(s) + ring <= box.size.y:
			break
		s -= 1
	return s


## The line round each letter set on a painting at size [param type_size] (px): the veil's color at full strength, so every
## stroke's edge stands on the stock however the painting shows through the veil.
func keyline(type_size: int) -> int:
	return maxi(2, roundi(float(type_size) * float(_part("over")["keyline"])))


## The painting no type is set over (pixels): the window, or on a bare card what lies clear of its veils at their full strength
## ([method type_boxes]). [param numbered]: a numeral is printed; [param named]: a name is.
func clear_window(details := false, numbered := false, named := true) -> Rect2:
	var win := front_window(details)
	if not bare:
		return win
	var sz := Vector2(px)
	var boxes := type_boxes()
	var pad := sz.y * float(_part("over")["veil_past"])
	var top := (boxes["numeral"] as Rect2).end.y + pad if numbered else 0.0
	var foot := sz.y
	if details:
		foot = (boxes["facts"] as Rect2).position.y - pad
	elif named:
		foot = (boxes["name"] as Rect2).position.y - pad
	return Rect2(0.0, top, sz.x, foot - top)


## How far the frame's outermost rule stands outside the picture's window (a share of the card's width, [method Trim.reach]): what
## the room kept round the window and the type set under it clear.
func frame_reach() -> float:
	return Trim.reach(Trim.of(String(frame.get("style", "line"))))


func ornament_key() -> String:
	return String(frame.get("ornament", "none"))


func window_key() -> String:
	return String(frame.get("window", "rect"))


## Its [param what] ("stock", "ink" or "accent"): the frame's, else the row's.
func color_of(what: String) -> Color:
	return Colors.color(String(frame.get(what, row[what])))


func title_face() -> Font:
	return Fonts.face(String(look.get("title_face", _part("type")["face"])))


## [param name] as its type face sets a title.
func titled(name: String) -> String:
	var type := _part("type")
	return name.to_upper() if (type["caps"] as Array).has(String(look.get("title_face", type["face"]))) else name


## The card's own edge, [param inset] pixels in: a rectangle rounded as the card is cut - the line an ornament runs along.
func edge_path(inset: float) -> PackedVector2Array:
	var sz := Vector2(px)
	var r := Rect2(Vector2(inset, inset), sz - Vector2(inset, inset) * 2.0)
	return Outlines.rounded(r, maxf(corner * sz.x - inset, sz.x * float(row["round_least"])))


## The booklet's colors are the card's: its stock for the paper, its ink and accent for the type, each kept readable on that paper
## (the running text at [constant Legible.BODY]). [param shade] (0..1) takes a page a hair darker, so two pages are not one sheet.
func page_colors(shade: float) -> Dictionary:
	var stock := color_of("stock")
	var paper := stock.lerp(stock.darkened(float(_part("page")["darker"])), shade)
	return {"paper": paper, "ink": Legible.ink_on(color_of("ink"), paper, Legible.BODY),
		"accent": Legible.ink_on(color_of("accent"), paper)}


## What [param card] says in print, by the fields a column sets ([TypeColumn]): its name and numeral, its entry's keywords and
## text
## - the one for a card that lies reversed, where it does and has one - and that it lies so.
func said(card: Dictionary) -> Dictionary:
	var b: Dictionary = card.get("booklet", {}) if card.get("booklet") is Dictionary else {}
	var over := bool(card.get("reversed", false))
	return {"name": String(card.get("name", "")), "numeral": String(card.get("numeral", "")),
		"keywords": DataPath.strings(b.get("keywords", [])),
		"text": String(b.get("upright", "")), "over": String(b.get("reversed" if over and b.has("reversed") else "upright", "")),
		"reversed": String(row["reversed"]) if over else ""}


## The type faces a card and its page are printed in.
func faces() -> Dictionary:
	return {"title": title_face(), "book": Fonts.face(Fonts.BOOK_FACE), "italic": Fonts.face(Fonts.BOOK_ITALIC)}


## The printed card - face or back. Everything it draws comes from its printing and the
## card; the picture is optional (a placeholder until it lands).
class Face:
	extends Node2D

	## What it is printed as.
	var printing: PrintedCard
	var card: Dictionary = {}
	var art: Texture2D = null
	var back := false
	var details := false
	## A back with the card's text on it : [member card]'s booklet
	## printed in a panel over the printing's back, as a baseball card's stats are.
	var printed := false
	## A card nobody wrote, printed as the others are ([member printed]): the panel's type ruled where a
	## name, a few facts and a paragraph would be set - the unseen cards in a box, whose backs have to be
	## the drawn cards' kind of back. [member card] carries only a `key`, which seeds the lines. On a
	## Front it is a card with no name to print: its band is left bare, its details ruled.
	var anonymous := false
	## The part of [member art] this face shows ([method PrintedCard.stand_in]) when the picture is
	## another card's, standing in for one nobody painted - all of it when empty, as a drawn card's is.
	var part := {}
	var seed := 0

	func _draw() -> void:
		var sz := Vector2(printing.px)
		var stock := printing.color_of("stock")
		var ink := printing.color_of("ink")
		var accent := printing.color_of("accent")
		# the whole face is stock: the card is cut to its corners
		draw_rect(Rect2(Vector2.ZERO, sz), stock)
		# A written card is ruled first, its picture laid on the stock, its writing over the rules
		var written := printing.written and not back
		var layout := {}
		if written:
			var wr := _writing_of()
			layout = printing.written_layout(String(wr["title"]), wr["lines"], _hand(),
				float(_hand_row().get("scale", 1.0)))
			_ruling(layout, sz, accent)
		var win := printing.window(true) if back else printing.front_window(details)
		var shape := printing.window_key()
		# a back's arch is fitted to its design ([method PrintedCard.back_arch]); the painting stays as it lies in win
		var frame_win := win
		var dome := 1.0
		if back and shape == "arch" and not printing.bare:
			var fit := printing.back_arch(win)
			frame_win = fit["win"]
			dome = fit["dome"]
		var hole := Outlines.of(shape, frame_win, 0.0, dome)
		if written:
			# ...nothing painted on it: its writing is all a written card's face is
			pass
		elif art != null:
			# a reversed card is printed the right way up: the table turns it over
			PrintedCard._cover_shape(self, art, win, hole, part)
		else:
			printing._placeholder(self, win, hash([seed, String(card.get("key", "back"))]), hole)
		# a bare card is its painting: no rules round it, no ornament, its type set on it - and a written one
		# is its writing
		if not printing.bare and not printing.written:
			Trim.draw(self, Trim.of(String(printing.frame.get("style", "line"))), func(out: float) -> PackedVector2Array: return Outlines.of(shape, frame_win, out, dome),
				sz.x / Trim.UNITS, ink, accent)
			printing.ornament(self, ink, accent)
		if written:
			_writing(layout, ink, sz)
		elif details and not back:
			_printed_front(win, stock, ink, accent)
		elif not back and not anonymous:
			if printing.bare:
				_painted_lettering(ink, stock, sz)
			else:
				_lettering(win, ink, sz)
		elif printed:
			_printed_back(win, stock, ink, accent)

	## What a written card says: its designer's `writing` - its title and its lines - else its name, and its entry's
	## text a line to each line written.
	func _writing_of() -> Dictionary:
		var w: Dictionary = card.get("writing", {}) if card.get("writing") is Dictionary else {}
		var lines := PackedStringArray(DataPath.strings(w.get("lines", [])))
		if lines.is_empty() and card.get("booklet") is Dictionary:
			lines = String((card["booklet"] as Dictionary).get("upright", "")).split("\n", false)
		return {"title": String(w.get("title", card.get("name", ""))) if not anonymous else "", "lines": lines if not anonymous
			else PackedStringArray()}

	## The hand a written card is written in ([constant SheetWriting.HANDS]), its row and its font.
	func _hand_row() -> Dictionary:
		return SheetWriting.HANDS.get(String(printing.frame.get("hand", "neat")), SheetWriting.HANDS["neat"])

	func _hand() -> Font:
		return Fonts.face(String(_hand_row()["file"]))

	## A written card's stock, ruled to [param layout]'s pitch ([method
	## PrintedCard.written_layout]): faint blue lines from edge to edge under a line of [param accent] below the title, or
	## graph paper's squares - or nothing, on plain stock.
	func _ruling(layout: Dictionary, sz: Vector2, accent: Color) -> void:
		var of := printing._part("writing")
		var blue := Colors.color(String(of["rule"]))
		var kind := String(printing.frame.get("ruling", "ruled"))
		if kind == "plain" or layout.is_empty():
			return
		var head := float(layout["head"])
		var px := float(layout["pitch"])
		var w := maxf(1.5, minf(sz.x, sz.y) * 0.003)
		if kind == "grid":
			var step := px * 0.5
			var x := fposmod(sz.x * 0.5, step)
			while x < sz.x:
				draw_line(Vector2(x, 0.0), Vector2(x, sz.y), Color(blue, float(of["grid_shows"])), w * 0.6)
				x += step
			var y := fposmod(head, step)
			while y < sz.y:
				draw_line(Vector2(0.0, y), Vector2(sz.x, y), Color(blue, float(of["grid_shows"])), w * 0.6)
				y += step
		else:
			for ry: Variant in layout["rules"]:
				draw_line(Vector2(0.0, float(ry)), Vector2(sz.x, float(ry)), Color(blue, float(of["rule_shows"])), w)
		draw_line(Vector2(0.0, head), Vector2(sz.x, head), Color(accent, 0.85), w * 1.4)

	## A written card's writing, as [param layout] sets it, in [param ink] - or, on a card nobody wrote (one of a box's
	## own, [member anonymous]), ink scribbled where a title and a few lines would be.
	func _writing(layout: Dictionary, ink: Color, sz: Vector2) -> void:
		var hand := _hand()
		var t: Dictionary = layout["title"]
		if anonymous:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([seed, String(card.get("key", "")), "scribbles"])
			var px := float(layout["pitch"])
			var m := minf(sz.x, sz.y) * float(printing._part("writing")["margin"])
			var scrawl := func(x0: float, x1: float, y: float, thick: float) -> void:
				var x := x0
				while x < x1 - thick:
					var run := minf(thick * rng.randf_range(2.0, 7.0), x1 - x)
					draw_rect(Rect2(x, y - thick, run, thick), Color(ink, 0.5))
					x += run + thick * 1.1
			scrawl.call(m, m + float(t["width"]) * rng.randf_range(0.4, 0.75), (t["at"] as Vector2).y, px * 0.2)
			var rules: Array = layout["rules"]
			for i in mini(rules.size(), rng.randi_range(3, maxi(3, rules.size()))):
				scrawl.call(m, sz.x * rng.randf_range(0.35, 0.85), float(rules[i]) - px * 0.2, px * 0.12)
			return
		draw_string(hand, t["at"], String(_writing_of()["title"]), HORIZONTAL_ALIGNMENT_LEFT, float(t["width"]), int(t["size"]),
			ink)
		for r: Variant in layout["rows"]:
			draw_string(hand, (r as Dictionary)["at"], String((r as Dictionary)["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1,
				int(layout["size"]), ink)

	## The painting no type is set over on this front ([method PrintedCard.clear_window]) - where foil may key it.
	func clear_window() -> Rect2:
		return printing.clear_window(details, not anonymous and not String(card.get("numeral", "")).is_empty(), not anonymous)

	## The illustration and the card's facts share its front. The name and text are type, not
	## part of the generated picture, so they stay consistent across a printing.
	func _printed_front(win: Rect2, stock: Color, ink: Color, accent: Color) -> void:
		if printing.bare:
			# running text over the painting: a veil of the stock under the whole panel, planned for it
			var panel_box: Rect2 = printing.type_boxes()["facts"]
			var v := Legible.veil_under(ink, stock, Legible.CLEAR, float(printing._part("over")["facts_veil_most"]))
			_veil(panel_box, v.color, v.alpha)
			if not anonymous:
				_painted_numeral(ink, stock)
			_details(String(printing._part("columns")["front"]), panel_box, v.ink, accent)
			return
		var full := printing.window()
		# the frame's rules stand outside the window: the type starts clear of them, not under them
		var reach := printing.frame_reach() * float(printing.px.x)
		var below := reach + 12.0
		var panel := Rect2(Vector2(win.position.x, win.end.y + below),
			Vector2(win.size.x, float(printing.px.y) - full.position.x - win.end.y - below))
		var text_ink := Legible.ink_on(ink, stock, Legible.BODY)
		var number := String(card.get("numeral", ""))
		if not anonymous and not number.is_empty():
			var face := printing.title_face()
			var w := panel.size.x - 24.0
			var num_size := TypeColumn.fit(face, number, int(printing._part("type")["facts_numeral"]), w)
			draw_string(face, Vector2(panel.position.x + 12.0, full.position.y - below), number, HORIZONTAL_ALIGNMENT_CENTER, w,
				num_size, text_ink)
		_details(String(printing._part("columns")["front"]), panel, text_ink, accent)

	## The card's facts in [param panel], set by column [param column] (data/columns/) - ruled word by word on a card nobody
	## wrote.
	func _details(column: String, panel: Rect2, text_ink: Color, accent: Color) -> void:
		TypeColumn.draw(self, TypeColumn.of(column), panel, printing.said(card), printing.faces(),
			{"ink": text_ink, "accent": accent, "pale": text_ink, "on_accent": text_ink},
			absi(hash([seed, String(card.get("key", "")), "ruled type"])) if anonymous else -1)

	## The card's text on its back: a panel of the card's stock over the back's design. Its paper is opaque and pale: a dark
	## design under it makes a long entry unreadable by candlelight, the more on dark stock.
	func _printed_back(win: Rect2, stock: Color, ink: Color, accent: Color) -> void:
		var of := printing._part("back")
		var panel := win.grow(-win.size.x * float(of["in"]))
		var paper := stock.lightened(float(of["paper"]))
		TypeColumn.box(self, panel, paper, win.size.x * float(of["round"]))
		TypeColumn.box(self, panel.grow(-float(of["line_in"])), accent, win.size.x * float(of["line_round"]), float(of["line"]))
		_details(String(printing._part("columns")["back"]), panel, Legible.ink_on(ink, paper, Legible.BODY), accent)

	func _lettering(win: Rect2, ink: Color, sz: Vector2) -> void:
		var face := printing.title_face()
		var type := printing._part("type")
		var name := printing.titled(String(card.get("name", "")))
		var num := String(card.get("numeral", ""))
		# the bands span the plain border's width, whatever the window: an ornament runs outside them
		var plain := PrintedCard.new(printing.row, {}, printing.size).window()
		var band_top := Rect2(Vector2(plain.position.x, sz.y * 0.06 * 0.5), Vector2(plain.size.x, win.position.y - sz.y * 0.03))
		var band_bot := Rect2(Vector2(plain.position.x, win.end.y), Vector2(plain.size.x, sz.y - win.end.y - sz.x * 0.05))
		var pad := sz.x * float(type["pad"])
		var size := TypeColumn.fit(face, name, int(sz.y * float(type["name"])), band_bot.size.x - pad * 2.0)
		var asc := face.get_ascent(size)
		var desc := face.get_descent(size)
		var y := band_bot.get_center().y + (asc - desc) * 0.5
		draw_string(face, Vector2(band_bot.position.x, y), name, HORIZONTAL_ALIGNMENT_CENTER,
			band_bot.size.x, size, ink)
		if not num.is_empty():
			var ns := int(sz.y * float(type["numeral"]))
			var ny := band_top.get_center().y + (face.get_ascent(ns) - face.get_descent(ns)) * 0.5
			draw_string(face, Vector2(band_top.position.x, ny), num, HORIZONTAL_ALIGNMENT_CENTER,
				band_top.size.x, ns, ink)

	## A bare card's name and numeral, set on its painting ([method PrintedCard.type_boxes]), each on a
	## veil of the stock planned for it ([method Legible.veil_under]).
	func _painted_lettering(ink: Color, stock: Color, sz: Vector2) -> void:
		var face := printing.title_face()
		_painted_line(face, printing.titled(String(card.get("name", ""))), printing.type_boxes()["name"],
			int(sz.y * float(printing._part("type")["name"])), ink, stock)
		_painted_numeral(ink, stock)

	func _painted_numeral(ink: Color, stock: Color) -> void:
		var num := String(card.get("numeral", ""))
		if not num.is_empty():
			_painted_line(printing.title_face(), num, printing.type_boxes()["numeral"],
				int(float(printing.px.y) * float(printing._part("type")["numeral"])), ink, stock)

	## One line of type on the painting, centered in [param band] as large as fits up to [param cap]: its
	## veil, then the keyline round its letters in the veil's color ([method PrintedCard.keyline]), then the
	## letters - at [constant Legible.BODY] against whatever the painting under them is.
	func _painted_line(face: Font, text: String, band: Rect2, cap: int, ink: Color, stock: Color) -> void:
		var v := Legible.veil_under(ink, stock, Legible.BODY, float(printing._part("over")["veil_most"]))
		_veil(band, v.color, v.alpha)
		var size := printing.fit_box(face, text, cap, band)
		var at := Vector2(band.position.x, band.get_center().y + (face.get_ascent(size) - face.get_descent(size)) * 0.5)
		draw_string_outline(face, at, text, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, size, printing.keyline(size), v.color)
		draw_string(face, at, text, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, size, v.ink)

	## The veil under [param band]: [param color] at [param alpha], across the whole card, from the card's
	## nearer edge to the row's `veil_past` past the band - then eased out to nothing over its
	## `veil_fade`, in strips whose edges carry a smoothstep's values.
	func _veil(band: Rect2, color: Color, alpha: float) -> void:
		var sz := Vector2(printing.px)
		var pad := sz.y * float(printing._part("over")["veil_past"])
		var fade := sz.y * float(printing._part("over")["veil_fade"])
		var at_top := band.get_center().y < sz.y * 0.5
		var edge := band.end.y + pad if at_top else band.position.y - pad
		var away := 1.0 if at_top else -1.0
		draw_rect(Rect2(0.0, 0.0, sz.x, edge) if at_top else Rect2(0.0, edge, sz.x, sz.y - edge), Color(color, alpha))
		for i in STRIPS:
			var y0 := edge + away * fade * float(i) / float(STRIPS)
			var y1 := edge + away * fade * float(i + 1) / float(STRIPS)
			var c0 := Color(color, alpha * (1.0 - smoothstep(0.0, 1.0, float(i) / float(STRIPS))))
			var c1 := Color(color, alpha * (1.0 - smoothstep(0.0, 1.0, float(i + 1) / float(STRIPS))))
			draw_polygon(PackedVector2Array([Vector2(0.0, y0), Vector2(sz.x, y0), Vector2(sz.x, y1), Vector2(0.0, y1)]),
				PackedColorArray([c0, c0, c1, c1]))


## The booklet page beside a drawn card: its entry in the deck's little booklet, set as the deck's `page` says (data/columns/) in
## the card's colors ([method page_colors]). Shown, never read aloud.
class Page:
	extends Node2D

	var printing: PrintedCard
	var card: Dictionary = {}
	var seed := 0

	func _draw() -> void:
		var of := printing._part("page")
		var sz := printing.page_px()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, "page"])
		var col := printing.page_colors(rng.randf())
		var paper: Color = col["paper"]
		var ink: Color = col["ink"]
		var accent: Color = col["accent"]
		TypeColumn.box(self, Rect2(Vector2.ZERO, sz), paper, sz.x * float(of["round"]))
		# the page's own grain: a few soft blotches, never a texture that fights the type
		for i in int(of["blots"]):
			var c := paper.darkened(rng.randf_range(0.004, 0.012))
			draw_circle(Vector2(rng.randf(), rng.randf()) * sz, rng.randf_range(20.0, 90.0), c)
		var say := printing.said(card)
		say["text"] = say["over"] if not String(say["over"]).strip_edges().is_empty() else String(of["silent"])
		var column := TypeColumn.of(String(printing.look.get("page", of["column"])))
		TypeColumn.draw(self, column if not column.is_empty() else TypeColumn.of(String(of["column"])), Rect2(Vector2.ZERO, sz),
			say,
			printing.faces(),
				{"ink": ink, "accent": accent, "pale": ink.lerp(paper, float(of["pale"])),
					"on_accent": Legible.ink_on(paper, accent)})


## How many printings a look may mix ([method look_of]).
const MOST_SERIES := 6


## What a look may name of row [param key], each by its list's name, as whoever picks one is told it: a frame's `styles` (the
## trims round a window, then the row's own), `windows`, `corners`, `ornaments`, a written one's `hands` and `rulings`, `sizes`,
## `faces`, a booklet's `pages`.
static func offered(key := "card") -> Dictionary:
	var r := row_of(key)
	var styles := Trim.offered("window")
	styles.merge(r["styles"] as Dictionary)
	var ornaments := {"none": "nothing round the edge"}
	ornaments.merge(Trim.offered("edge"))
	return {"styles": styles, "windows": Outlines.SHAPES, "corners": r["corners"], "ornaments": ornaments,
		"hands": SheetWriting.HANDS,
		"rulings": r["rulings"], "sizes": r["sizes"], "faces": Fonts.FACES, "pages": TypeColumn.offered("page")}


## [param look] made safe to draw, whatever an agent wrote: the rows of `data/forms/look.json` ([method Described.safe]) over what
## row [param key] offers, the ink one that reads on its stock, and the printings it mixes.
static func look_safe(look: Dictionary, key := "card") -> Dictionary:
	var out := Described.safe(Data.read("forms", "look"), look, offered(key))
	var f: Dictionary = out["frame"]
	var ink := Colors.color(String(f["ink"]))
	var readable := Legible.ink_on(ink, Colors.color(String(f["stock"])))
	if readable != ink:
		f["ink"] = "#" + readable.to_html(false)
	var mixed := _series(look)
	if mixed.is_empty():
		out.erase("series")
	else:
		out["series"] = mixed
	return out


## The printings [param look] mixes, each a name once and what it prints otherwise.
static func _series(look: Dictionary) -> Array:
	var series: Array = []
	for sv: Variant in look.get("series", []) if look.get("series") is Array else []:
		if sv is Dictionary and not str((sv as Dictionary).get("name", "")).strip_edges().is_empty() and series.size() \
			< MOST_SERIES \
				and not series.any(func(o: Variant) -> bool: return str((o as Dictionary)["name"]).to_lower() == str((sv as Dictionary)["name"]).strip_edges().to_lower()):
			var e := {"name": str((sv as Dictionary)["name"]).strip_edges()}
			for k: Variant in ["deck_style", "card_back", "title_face"]:
				if (sv as Dictionary).get(k) is String:
					e[k] = String((sv as Dictionary)[k])
			if (sv as Dictionary).get("palette") is Array:
				e["palette"] = (sv as Dictionary)["palette"]
			if (sv as Dictionary).get("frame") is Dictionary:
				e["frame"] = (sv as Dictionary)["frame"]
			if (sv as Dictionary).get("foil") is float or (sv as Dictionary).get("foil") is int:
				e["foil"] = (sv as Dictionary)["foil"]
			series.append(e)
	return series


## A card of [param look] as row [param key] prints it.
static func of(look: Dictionary, key := "card") -> PrintedCard:
	var r := row_of(key)
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	var cuts: Dictionary = r["corners"]
	var cut_as: Dictionary = cuts.get(String(f.get("corners", "")), cuts[r["cut"][1]])
	return PrintedCard.new(r, look, size_of(look, key), float(cut_as["r"]) / _pair(r["sizes"][r["cut"][0]]["size"]).x)


## How big one printed in [param look] is, as whoever sets out round it is told: across and down, centimeters to the millimeter.
static func size_told(look: Dictionary) -> Array:
	var size := size_of(look_safe(look)) * 100.0
	return [snappedf(size.x, 0.1), snappedf(size.y, 0.1)]


## How wide and tall [param look]'s cards are as they are read (meters), of the sizes of row [param key].
static func size_of(look: Dictionary, key := "card") -> Vector2:
	var r := row_of(key)
	var come: Dictionary = r["sizes"]
	var named := str(look.get("card_size", "")).strip_edges().to_lower()
	return _pair((come.get(named, come[r["cut"][0]]) as Dictionary)["size"])


## Whether [param look]'s cards are written ones: a recipe, a note, a list, their writing the face, in a hand.
static func writes(look: Dictionary, key := "card") -> bool:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	return (row_of(key)["written"] as Array).has(str(f.get("style", "")).strip_edges().to_lower())


## The printing [param card] belongs to, by name, in [param look]'s `series` - its own `series`, or its
## group's name when a printing is called that - or "" for the deck's own.
static func series_of(look: Dictionary, card: Dictionary) -> String:
	var names: Array = []
	for s: Variant in look.get("series", []) if look.get("series") is Array else []:
		if s is Dictionary and not str((s as Dictionary).get("name", "")).strip_edges().is_empty():
			names.append(str((s as Dictionary)["name"]).strip_edges())
	for want: String in [str(card.get("series", "")), str(card.get("group", ""))]:
		for n: Variant in names:
			if String(n).to_lower() == want.strip_edges().to_lower() and not want.strip_edges().is_empty():
				return String(n)
	return ""


## ...as a file is named by it, "" for the deck's own.
static func printing_of(look: Dictionary, card: Dictionary) -> String:
	var name := series_of(look, card)
	return Manuscript.slug(name) if not name.is_empty() else ""


## The look [param card] is printed in: [param look], with its printing's own written over it (its
## style, its back, its palette, its frame - a frame's colors one by one - its title face, its foil), made
## safe. A deck of one printing is every card's look.
static func look_of(look: Dictionary, card: Dictionary) -> Dictionary:
	var name := series_of(look, card)
	if name.is_empty():
		return look
	var out := look.duplicate(true)
	for s: Variant in look["series"]:
		if not (s is Dictionary) or str((s as Dictionary).get("name", "")).strip_edges() != name:
			continue
		for k: Variant in (s as Dictionary):
			var v: Variant = (s as Dictionary)[k]
			if k == "name":
				continue
			if k == "frame" and v is Dictionary:
				var f: Dictionary = (out.get("frame", {}) as Dictionary).duplicate() if out.get("frame") is Dictionary else {}
				f.merge(v as Dictionary, true)
				out["frame"] = f
			elif k in ["deck_style", "card_back", "palette", "title_face", "foil"]:
				out[k] = v
		break
	out.erase("series")
	return look_safe(out)


## The colors of [param look], those of one that names none where it has none.
static func palette_of(look: Dictionary) -> Array:
	return look["palette"] if look.get("palette") is Array else Data.read("forms", "look")["palette"]["default"]


## What they are, for a picture or a role: the kind the producer named from the brief ("tarot deck",
## "baseball card set"), or a plain "deck" for a look that names none.
static func noun_of(look: Dictionary) -> String:
	var kind := DataPath.text(look.get("kind", ""))
	return kind if not kind.is_empty() else "deck"


## [param look] as its printing whose file key is [param key] has it.
static func look_by(look: Dictionary, key: String) -> Dictionary:
	for s: Variant in look.get("series", []) if look.get("series") is Array else []:
		if s is Dictionary and Manuscript.slug(String((s as Dictionary).get("name", ""))) == key:
			return look_of(look, {"series": String((s as Dictionary)["name"])})
	return look_of(look, {"series": ""})


## What a painter is told of the canvas a card in [param look] is painted on: the `window` its picture shows through, whether it
## is `shaped` or the card is `borderless`, and what a plain window cuts away (`cut`, of its `sides` or its ends, as `cut_px` and
## `cut_percent`) and leaves (`seen`).
static func canvas_told(look: Dictionary) -> Dictionary:
	var printing := PrintedCard.of(look)
	var shape := printing.window_key()
	var shaped := shape != "rect" and Outlines.SHAPES.has(shape) and not printing.bare
	var cut := printing.back_cut()
	var canvas := printing.painted()
	var sides := cut.x > 0
	var off := cut.x if sides else cut.y
	return {"window": String(Outlines.SHAPES.get(shape, "a plain rectangle")), "borderless": printing.bare, "shaped": shaped,
		"sides": sides, "cut": off > 0 and not shaped, "cut_px": off,
		"cut_percent": ceili(100.0 * off / (canvas.x if sides else canvas.y)),
		"seen": "%d x %d" % [canvas.x - 2 * cut.x, canvas.y - 2 * cut.y]}
