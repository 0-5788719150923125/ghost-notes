extends RefCounted
class_name CardFaces

## CardFaces - a card's face, its back and its booklet page, composed in 2D for the table.
##
## The painter paints pictures; the deck prints cards. A generated picture is the card's illustration and nothing else (see
## [TablePrompts.card_image]); the stock, the frame, the numeral and the name are printed around it here from the episode's look,
## so every card of a deck shares one frame and every name is spelled right. The back is the same: the painted design inside the
## deck's frame.
##
## Each is a stopped subviewport, the comic's trick: drawn once (UPDATE_ONCE), then held as a texture in VRAM, and drawn again
## only when something it shows changes (a picture landing mid-reading). Never read back to the CPU.

## A tarot card's proportions: 70 x 120 mm.
const ASPECT := 70.0 / 120.0
const FACE_PX := Vector2i(560, 960)
## The canvas a card's picture and back are painted on (rules/table/painter.md's format): 2:3, which no card is.
const PAINTED := Vector2i(1024, 1536)

## A face's pixels: its short side [constant FACE_PX]'s width - a card held sideways as sharp across its height as a
## tall one across its width - or, for a written card's lines of writing, [constant WRITTEN_PX].
static func face_px(look: Dictionary) -> Vector2i:
	var size := TableLook.card_size(look)
	var short := WRITTEN_PX if TableLook.written(look) else FACE_PX.x
	if size.x > size.y:
		return Vector2i(roundi(float(short) * size.x / size.y), short)
	return Vector2i(short, roundi(float(short) * size.y / size.x))
const WRITTEN_PX := 720
## The booklet page: a little white booklet's page, a touch narrower than the card is tall.
const PAGE_PX := Vector2i(660, 940)
const PAGE_ASPECT := float(PAGE_PX.x) / float(PAGE_PX.y)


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


## Draw [param vp] again, once (its content changed).
static func redraw(vp: SubViewport) -> void:
	if vp == null:
		return
	for c in vp.get_children():
		if c is CanvasItem:
			(c as CanvasItem).queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## What of a picture [param ts] across is seen when it covers a place [param dst] across: the whole of it one way,
## and the other way cut evenly off both ends - the picture's center kept.
static func _cover_src(ts: Vector2, dst: Vector2) -> Rect2:
	var want := dst.x / dst.y
	var src := Rect2(Vector2.ZERO, ts)
	if ts.x / ts.y > want:
		src.size.x = ts.y * want
		src.position.x = (ts.x - src.size.x) * 0.5
	else:
		src.size.y = ts.x / want
		src.position.y = (ts.y - src.size.y) * 0.5
	return src


## What a back's window cuts off its canvas, in the canvas's pixels: x off each side, y off each end, one of them
## nothing. Worked out as the back is drawn ([method _cover_src], [method window]), so the painter is told what is
## really cut ([method TablePrompts.back_image]).
static func back_cut(look: Dictionary) -> Vector2i:
	var src := _cover_src(Vector2(PAINTED), window(true, look).size)
	return Vector2i(roundi(src.position.x), roundi(src.position.y))


## [param tex] drawn into [param dst] cropped to cover it - the picture's center kept.
static func _cover(ci: CanvasItem, tex: Texture2D, dst: Rect2, flip := false) -> void:
	var ts := Vector2(tex.get_size())
	var src := _cover_src(ts, dst.size)
	if flip:
		ci.draw_set_transform(dst.get_center(), PI, Vector2.ONE)
		ci.draw_texture_rect_region(tex, Rect2(-dst.size * 0.5, dst.size), src)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		ci.draw_texture_rect_region(tex, dst, src)


## [param tex] drawn into the window [param hole] (a [method outline] round [param dst]), cropped to cover
## [param dst] as [method _cover] does - the picture cut to the window's shape. [param part] is the part
## of that picture drawn (`{crop, mirror, tint}`, [method stand_in]) - all of it, as it is, when empty.
static func _cover_shape(ci: CanvasItem, tex: Texture2D, dst: Rect2, hole: PackedVector2Array, part := {}) -> void:
	var ts := Vector2(tex.get_size())
	var src := _cover_src(ts, dst.size)
	var crop: Rect2 = part.get("crop", Rect2(0.0, 0.0, 1.0, 1.0))
	src = Rect2(src.position + crop.position * src.size, crop.size * src.size)
	var uvs := PackedVector2Array()
	for p in hole:
		var u := (p - dst.position) / dst.size
		if bool(part.get("mirror", false)):
			u.x = 1.0 - u.x
		uvs.append((src.position + u * src.size) / ts)
	ci.draw_polygon(hole, PackedColorArray([part.get("tint", Color.WHITE)]), uvs, tex)


## How much of a painting stands in for one nobody painted ([method stand_in]): this share of its width
## and height, so two to three times its size - and how far the deck's own color tints it.
const STAND_IN_SHARE := Vector2(0.34, 0.5)
const STAND_IN_TINT := 0.22


## A painting nobody painted, for a card nobody drew ([member Face.part]): a part of one of the deck's own paintings - `{crop,
## mirror, tint}`, [constant STAND_IN_SHARE] of it somewhere in it, mirrored or not, tinted toward one of [param palette]'s colors
## - seeded by [param seed], so the card always shows the same one. Painting a card costs a painter's run, and a card only glanced
## at in its box is never painted: enlarged, mirrored and tinted, a corner of another card's picture is the deck's hand and colors
## and no picture the viewer has seen.
static func stand_in(palette: Array, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var share := rng.randf_range(STAND_IN_SHARE.x, STAND_IN_SHARE.y)
	var at := Vector2(rng.randf(), rng.randf()) * (1.0 - share)
	var mirror := rng.randf() < 0.5
	var tint := Color.WHITE
	if not palette.is_empty():
		tint = Color.WHITE.lerp(Colors.color(String(palette[rng.randi_range(0, palette.size() - 1)])).lightened(0.5),
			STAND_IN_TINT)
	return {"crop": Rect2(at, Vector2(share, share)), "mirror": mirror, "tint": tint}


## A picture not painted yet: a soft field of the deck's own colors, seeded per card - a
## picture still arriving, never a gray broken plate - inside the window [param hole] when it has one.
static func _placeholder(ci: CanvasItem, r: Rect2, palette: Array, seed: int, hole := PackedVector2Array()) -> void:
	for piece: Variant in placeholder_pieces(r, palette, seed, hole):
		ci.draw_colored_polygon(piece[0], piece[1])


## [method _placeholder]'s field as `[[polygon, color], ...]`: the window filled, then soft discs cut to it. Only what can be
## drawn: a disc grazing a curved window (an oval) leaves a sliver of three points all but in a line, which the renderer cannot
## triangulate.
static func placeholder_pieces(r: Rect2, palette: Array, seed: int, hole := PackedVector2Array()) -> Array:
	if palette.is_empty():
		palette = TableLook.FALLBACK_PALETTE
	if hole.is_empty():
		hole = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var a := Colors.color(String(palette[0])) if not palette.is_empty() else Color(0.2, 0.2, 0.3)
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


## The ornament round the card's edge ([Trim]), along [method edge_path] - in the frame's ink and accent, on face and back alike.
static func ornament(ci: CanvasItem, look: Dictionary, ink: Color, accent: Color) -> void:
	var wide := float(face_px(look).x)
	Trim.draw(ci, Trim.of(ornament_of(look)), func(out: float) -> PackedVector2Array:
		return edge_path(look, wide * ORNAMENT_INSET - out), wide / Trim.UNITS, ink, accent)


## Where the picture goes on a card face (pixels, [constant FACE_PX]): inside a border of stock, with
## a band above it for the numeral and below it for the name - a back has no bands. A card printed with an
## ornament round its edge ([Trim]) keeps a wider border for it: the ornament's
## line, its own width, then the frame's outermost rule ([method frame_reach]) - so the rules never crowd it.
## A borderless card's picture is the whole card, face and back: its type is set over it ([method type_boxes]).
static func window(back := false, look: Dictionary = {}) -> Rect2:
	var sz := Vector2(face_px(look))
	if borderless(look) or TableLook.written(look):
		return Rect2(Vector2.ZERO, sz)
	var m := sz.x * 0.06
	if ornament_of(look) != "none":
		m = sz.x * (ORNAMENT_INSET + ORNAMENT_BAND + frame_reach(look))
	var top := 0.0 if back else sz.y * 0.075
	var bottom := 0.0 if back else sz.y * 0.105
	return Rect2(Vector2(m, m + top), Vector2(sz.x - 2.0 * m, sz.y - 2.0 * m - top - bottom))


## The arch round a back's design. A back's painting runs to the edges and keeps its own marks inside the middle four sixths
## ([code]cards/painter.back[/code]), its ornate rectangle among them, so the arch is fitted to that: its foot stands [constant
## BACK_PAD] under the painting's last sixth, and its springing line [constant BACK_PAD] above the first, the dome a shallower
## arch between there and [param win]'s top rather than a half circle that would cut the rectangle's corners. The painting keeps
## the scale it has in [param win]
## - only the frame and the cut move. Returns `{win, dome}`: the arch's box, and its dome's height for [method outline].
static func back_arch(look: Dictionary, win: Rect2) -> Dictionary:
	var sz := Vector2(face_px(look))
	var pad := sz.x * BACK_PAD
	var foot := minf(sz.y * 5.0 / 6.0 + pad, win.end.y)
	var spring := maxf(sz.y / 6.0 - pad, win.position.y)
	var half := win.size.x * 0.5 - win.size.x * 0.07
	var dome := clampf((spring - win.position.y) / half, 0.15, 1.0)
	return {"win": Rect2(win.position, Vector2(win.size.x, foot - win.position.y)), "dome": dome}


## How far the back's arch stands clear of the painting's middle four sixths (a share of the card's width).
const BACK_PAD := 0.012


## A card with details on its front reserves the lower part of the face for its printed text - a
## borderless one sets that text over its painting, which still fills the card.
static func front_window(look: Dictionary, details := false) -> Rect2:
	var full := window(false, look)
	if TableLook.written(look):
		return full
	return Rect2(full.position, Vector2(full.size.x, full.size.y * 0.48)) if details and not borderless(look) else full


## A written card's margin, a share of the card's short side.
const WRITTEN_MARGIN := 0.06
## Its lines' pitch at the largest and the smallest, shares of the short side: the writing set as large as lets
## every line fit.
const PITCH := Vector2(0.115, 0.05)


## A written card's writing laid out ([member Face.writing]): its title [param title] on the head line, and [param lines] each on
## a rule of its own, wrapped onto the next one, indented, where it runs long, across the whole card (it has no picture: [constant
## TableLook.frames] `written`). As large as fits every line, from [constant PITCH]'s largest down; past its smallest, what does
## not fit is left off with an ellipsis. `{pitch, size, head, rules: [y], title: {at, size}, rows: [{text, at}]}` - pixels, in
## [param font] at its hand's [param scale] ([constant SheetWriting.HANDS]).
static func written_layout(look: Dictionary, title: String, lines: PackedStringArray, font: Font, scale := 1.0) -> Dictionary:
	var sz := Vector2(face_px(look))
	var short := minf(sz.x, sz.y)
	var m := short * WRITTEN_MARGIN
	var head := m + short * 0.17
	var title_w := sz.x - 2.0 * m
	var ts := mini(int(short * 0.1), TypeColumn.fit(font, title, int(short * 0.1), title_w))
	var out := {"head": head,
		"title": {"at": Vector2(m, head - font.get_descent(ts) - short * 0.012), "size": ts, "width": title_w}}
	var bottom := sz.y - m * 0.7
	var px := short * PITCH.x
	while true:
		var fs := int(px * 0.74 * scale)
		var indent := float(fs) * 0.9
		var rows: Array = []
		var y := head + px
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
				rows.append({"text": cur, "at": Vector2(m + lead, y - px * 0.16)})
				y += px
				cur = ""
				lead = indent
				if k >= words.size():
					break
			if not fits:
				break
		if fits or px <= short * PITCH.y:
			if not fits and not rows.is_empty():
				(rows[rows.size() - 1] as Dictionary)["text"] = String((rows[rows.size() - 1] as Dictionary)["text"]) + " ..."
			var rules: Array = []
			var ry := head + px
			while ry <= bottom + 0.5:
				rules.append(ry)
				ry += px
			out["pitch"] = px
			out["size"] = fs
			out["rows"] = rows
			out["rules"] = rules
			return out
		px = maxf(short * PITCH.y, px - 1.0)
	return out


static func borderless(look: Dictionary) -> bool:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	return String(f.get("style", "")) == "borderless"


## Where a borderless card's type goes ([method type_boxes]): each band's top and foot as shares of the
## card's height, the type [constant TYPE_INSET] of its width in from each side; and its veil's reach
## past the type at full strength, and the fade beyond that (shares of the height).
const TYPE_INSET := 0.08
const NUMERAL_BAND := Vector2(0.03, 0.095)
const NAME_BAND := Vector2(0.885, 0.965)
const PANEL_BAND := Vector2(0.5, 0.965)
const VEIL_PAD := 0.012
const VEIL_FADE := 0.07
## The keyline round each letter set on a painting, a share of its size: the veil's color at full
## strength, so every stroke's edge stands on the stock however the painting shows through the veil.
const KEYLINE := 0.1


## A borderless card's type, set on its painting (pixels): `numeral`, a band at the top; `name`, a band at the foot; `panel`, its
## details over the lower half when the front prints them. Under each, a veil of the stock ([method TableLook.veil_alpha]) runs
## from the card's nearer edge to [constant VEIL_PAD] past the type at full strength, then fades into the painting over [constant
## VEIL_FADE] - the painting's own foot gone pale or dark, never a plate - and the type is fit to the width the veil runs.
static func type_boxes(look: Dictionary) -> Dictionary:
	var sz := Vector2(face_px(look))
	var x := sz.x * TYPE_INSET
	var w := sz.x - 2.0 * x
	var out := {}
	for k: Variant in [["numeral", NUMERAL_BAND], ["name", NAME_BAND], ["panel", PANEL_BAND]]:
		var b: Vector2 = k[1]
		out[k[0]] = Rect2(x, sz.y * b.x, w, sz.y * (b.y - b.x))
	return out


## The largest size up to [param size] at which [param text] in [param font], ringed by its keyline
## ([constant KEYLINE]), fits inside [param box] - across it and from its ascent to its descent.
static func fit_box(font: Font, text: String, size: int, box: Rect2) -> int:
	var s := size
	while s > 10:
		var ring := keyline(s)
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + ring <= box.size.x \
				and font.get_ascent(s) + font.get_descent(s) + ring <= box.size.y:
			break
		s -= 1
	return s


static func keyline(size: int) -> int:
	return maxi(2, roundi(float(size) * KEYLINE))


## The painting no type is set over (pixels): where the foil may key its highlights - the window, or on a borderless card what
## lies clear of its veils at their full strength ([method type_boxes]); a light ink's letters keyed with the painting's
## highlights would glow. [param numbered]: a numeral is printed; [param named]: a name is.
static func bare(look: Dictionary, details := false, numbered := false, named := true) -> Rect2:
	var win := front_window(look, details)
	if not borderless(look):
		return win
	var sz := Vector2(face_px(look))
	var boxes := type_boxes(look)
	var pad := sz.y * VEIL_PAD
	var top := (boxes["numeral"] as Rect2).end.y + pad if numbered else 0.0
	var foot := sz.y
	if details:
		foot = (boxes["panel"] as Rect2).position.y - pad
	elif named:
		foot = (boxes["name"] as Rect2).position.y - pad
	return Rect2(0.0, top, sz.x, foot - top)


## Where the ornament runs, this far in from the card's edge, and the room it takes itself (shares of the
## card's width).
const ORNAMENT_INSET := 0.045
const ORNAMENT_BAND := 0.04


## How far the frame's outermost rule stands outside the picture's window (a share of the card's width, [method Trim.reach]): what
## the room kept round the window and the type set under it clear.
static func frame_reach(look: Dictionary) -> float:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	return Trim.reach(Trim.of(String(f.get("style", "line"))))


static func ornament_of(look: Dictionary) -> String:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	return String(f.get("ornament", "none"))


static func window_of(look: Dictionary) -> String:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	return String(f.get("window", "rect"))


## The card's own edge, [param inset] pixels in: a rectangle rounded as the card is cut ([method
## TableLook.corner_radius]) - the line an ornament runs along.
static func edge_path(look: Dictionary, inset: float) -> PackedVector2Array:
	var sz := Vector2(face_px(look))
	var r := Rect2(Vector2(inset, inset), sz - Vector2(inset, inset) * 2.0)
	var cr := maxf(TableLook.corner_radius(look) / 0.07 * sz.x - inset, sz.x * 0.03)
	return Outlines.rounded(r, cr)


## The printed card - face or back. Everything it draws comes from the episode's look and the
## card; the picture is optional (a placeholder until it lands).
class Face:
	extends Node2D

	var look: Dictionary = {}
	var card: Dictionary = {}
	var art: Texture2D = null
	var back := false
	var details := false
	## A back with the card's text on it ([constant TableLook.TEXTS] `back`): [member card]'s booklet
	## printed in a panel over the printing's back, as a baseball card's stats are.
	var printed := false
	## A card nobody wrote, printed as the others are ([member printed]): the panel's type ruled where a
	## name, a few facts and a paragraph would be set - the unseen cards in a box, whose backs have to be
	## the drawn cards' kind of back. [member card] carries only a `key`, which seeds the lines. On a
	## Front it is a card with no name to print: its band is left bare, its details ruled.
	var anonymous := false
	## The part of [member art] this face shows ([method CardFaces.stand_in]) when the picture is
	## another card's, standing in for one nobody painted - all of it when empty, as a drawn card's is.
	var part := {}
	var seed := 0

	func _draw() -> void:
		var sz := Vector2(CardFaces.face_px(look))
		var frame: Dictionary = look.get("frame", {})
		var style := String(frame.get("style", "line"))
		var stock := Colors.color(String(frame.get("stock", "#efe6d2")))
		var ink := Colors.color(String(frame.get("ink", "#1d1a2b")))
		var accent := Colors.color(String(frame.get("accent", "#c9a227")))
		# the whole face is stock: the card's slab is cut to its corners ([method TableLook.corner_radius])
		draw_rect(Rect2(Vector2.ZERO, sz), stock)
		# A written card is ruled first, its picture laid on the stock, its writing over the rules
		var written := TableLook.written(look) and not back
		var layout := {}
		if written:
			var wr := _writing_of()
			layout = CardFaces.written_layout(look, String(wr["title"]), wr["lines"], _hand(),
				float(_hand_row().get("scale", 1.0)))
			_ruling(layout, sz, accent)
		var win := CardFaces.window(true, look) if back else CardFaces.front_window(look, details)
		var shape := CardFaces.window_of(look)
		# a back's arch is fitted to its design ([method CardFaces.back_arch]); the painting stays as it lies in win
		var frame_win := win
		var dome := 1.0
		if back and shape == "arch" and not CardFaces.borderless(look):
			var fit := CardFaces.back_arch(look, win)
			frame_win = fit["win"]
			dome = fit["dome"]
		var hole := Outlines.of(shape, frame_win, 0.0, dome)
		if written:
			# ...nothing painted on it: its writing is all a written card's face is
			pass
		elif art != null:
			# a reversed card is printed the right way up: the table turns it over
			CardFaces._cover_shape(self, art, win, hole, part)
		else:
			CardFaces._placeholder(self, win, look.get("palette", []),
				hash([seed, String(card.get("key", "back"))]), hole)
		# a borderless card is its painting: no rules round it, no ornament, its type set on it - and a written one
		# is its writing
		var bare_card := CardFaces.borderless(look)
		if not bare_card and not TableLook.written(look):
			Trim.draw(self, Trim.of(style), func(out: float) -> PackedVector2Array: return Outlines.of(shape, frame_win, out, dome),
				sz.x / Trim.UNITS, ink, accent)
			CardFaces.ornament(self, look, ink, accent)
		if written:
			_writing(layout, ink, sz)
		elif details and not back:
			_printed_front(win, stock, ink, accent)
		elif not back and not anonymous:
			if bare_card:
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
		var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
		return SheetWriting.HANDS.get(String(f.get("hand", "neat")), SheetWriting.HANDS["neat"])

	func _hand() -> Font:
		return Fonts.face(String(_hand_row()["file"]))

	## A written card's stock, ruled ([constant TableLook.RULINGS]) to [param layout]'s pitch ([method
	## CardFaces.written_layout]): faint blue lines from edge to edge under a line of [param accent] below the title, or
	## graph paper's squares - or nothing, on plain stock.
	func _ruling(layout: Dictionary, sz: Vector2, accent: Color) -> void:
		var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
		var kind := String(f.get("ruling", "ruled"))
		if kind == "plain" or layout.is_empty():
			return
		var head := float(layout["head"])
		var px := float(layout["pitch"])
		var w := maxf(1.5, minf(sz.x, sz.y) * 0.003)
		if kind == "grid":
			var step := px * 0.5
			var x := fposmod(sz.x * 0.5, step)
			while x < sz.x:
				draw_line(Vector2(x, 0.0), Vector2(x, sz.y), Color(RULE_BLUE, 0.3), w * 0.6)
				x += step
			var y := fposmod(head, step)
			while y < sz.y:
				draw_line(Vector2(0.0, y), Vector2(sz.x, y), Color(RULE_BLUE, 0.3), w * 0.6)
				y += step
		else:
			for ry: Variant in layout["rules"]:
				draw_line(Vector2(0.0, float(ry)), Vector2(sz.x, float(ry)), RULE_BLUE, w)
		draw_line(Vector2(0.0, head), Vector2(sz.x, head), Color(accent, 0.85), w * 1.4)

	## An index card's blue.
	const RULE_BLUE := Color(0.42, 0.58, 0.82, 0.55)

	## A written card's writing, as [param layout] sets it, in [param ink] - or, on a card nobody wrote (one of a box's
	## own, [member anonymous]), ink scribbled where a title and a few lines would be.
	func _writing(layout: Dictionary, ink: Color, sz: Vector2) -> void:
		var hand := _hand()
		var t: Dictionary = layout["title"]
		if anonymous:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([seed, String(card.get("key", "")), "scribbles"])
			var px := float(layout["pitch"])
			var m := minf(sz.x, sz.y) * CardFaces.WRITTEN_MARGIN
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

	## The painting no type is set over on this front ([method CardFaces.bare]) - where foil may key it.
	func bare() -> Rect2:
		return CardFaces.bare(look, details, not anonymous and not String(card.get("numeral", "")).is_empty(), not anonymous)

	## The illustration and the card's facts share its front. The name and text are type, not
	## part of the generated picture, so they stay consistent across a printing.
	func _printed_front(win: Rect2, stock: Color, ink: Color, accent: Color) -> void:
		if CardFaces.borderless(look):
			# running text over the painting: a veil of the stock under the whole panel, planned for it
			var panel_box: Rect2 = CardFaces.type_boxes(look)["panel"]
			var v := TableLook.veil_of(ink, stock, TableLook.PANEL_CONTRAST, TableLook.PANEL_HEAVIEST)
			_veil(panel_box, v["veil"], v["alpha"])
			if not anonymous:
				_painted_numeral(ink, stock)
			_details("card_front", panel_box, v["ink"], accent)
			return
		var full := CardFaces.window(false, look)
		# the frame's rules stand outside the window: the type starts clear of them, not under them
		var reach := CardFaces.frame_reach(look) * float(CardFaces.face_px(look).x)
		var below := reach + 12.0
		var panel := Rect2(Vector2(win.position.x, win.end.y + below),
			Vector2(win.size.x, Vector2(CardFaces.face_px(look)).y - full.position.x - win.end.y - below))
		var text_ink := TableLook.legible_ink(ink, stock, TableLook.TEXT_CONTRAST)
		var number := String(card.get("numeral", ""))
		if not anonymous and not number.is_empty():
			var face := Fonts.face(String(look.get("title_face", "roman")))
			var w := panel.size.x - 24.0
			var num_size := TypeColumn.fit(face, number, 34, w)
			draw_string(face, Vector2(panel.position.x + 12.0, full.position.y - below), number, HORIZONTAL_ALIGNMENT_CENTER, w,
				num_size, text_ink)
		_details("card_front", panel, text_ink, accent)

	## The card's facts in [param panel], set by column [param column] (data/columns/) - ruled word by word on a card nobody
	## wrote.
	func _details(column: String, panel: Rect2, text_ink: Color, accent: Color) -> void:
		TypeColumn.draw(self, TypeColumn.of(column), panel, CardFaces.said(card), CardFaces.faces_of(look),
			{"ink": text_ink, "accent": accent, "pale": text_ink, "on_accent": text_ink},
			absi(hash([seed, String(card.get("key", "")), "ruled type"])) if anonymous else -1)

	## The card's text on its back: a panel of the card's stock over the back's design. Its paper is opaque and pale: a dark
	## design under it makes a long entry unreadable by candlelight, the more on dark stock.
	func _printed_back(win: Rect2, stock: Color, ink: Color, accent: Color) -> void:
		var panel := win.grow(-win.size.x * 0.07)
		var paper := stock.lightened(0.8)
		TypeColumn.box(self, panel, paper, win.size.x * 0.03)
		TypeColumn.box(self, panel.grow(-6.0), accent, win.size.x * 0.025, 3.0)
		_details("card_back", panel, TableLook.legible_ink(ink, paper, TableLook.TEXT_CONTRAST), accent)

	func _lettering(win: Rect2, ink: Color, sz: Vector2) -> void:
		var face := Fonts.face(String(look.get("title_face", "roman")))
		var caps := String(look.get("title_face", "roman")) in ["roman", "deco", "sign", "typed"]
		var name := String(card.get("name", ""))
		if caps:
			name = name.to_upper()
		var num := String(card.get("numeral", ""))
		# the bands span the plain border's width, whatever the window: an ornament runs outside them
		var plain := CardFaces.window()
		var band_top := Rect2(Vector2(plain.position.x, sz.y * 0.06 * 0.5), Vector2(plain.size.x, win.position.y - sz.y * 0.03))
		var band_bot := Rect2(Vector2(plain.position.x, win.end.y), Vector2(plain.size.x, sz.y - win.end.y - sz.x * 0.05))
		var pad := sz.x * 0.06
		var size := TypeColumn.fit(face, name, int(sz.y * 0.052), band_bot.size.x - pad * 2.0)
		var asc := face.get_ascent(size)
		var desc := face.get_descent(size)
		var y := band_bot.get_center().y + (asc - desc) * 0.5
		draw_string(face, Vector2(band_bot.position.x, y), name, HORIZONTAL_ALIGNMENT_CENTER,
			band_bot.size.x, size, ink)
		if not num.is_empty():
			var ns := int(sz.y * 0.045)
			var ny := band_top.get_center().y + (face.get_ascent(ns) - face.get_descent(ns)) * 0.5
			draw_string(face, Vector2(band_top.position.x, ny), num, HORIZONTAL_ALIGNMENT_CENTER,
				band_top.size.x, ns, ink)

	## A borderless card's name and numeral, set on its painting ([method CardFaces.type_boxes]), each on a
	## veil of the stock planned for it ([method TableLook.veil_of]).
	func _painted_lettering(ink: Color, stock: Color, sz: Vector2) -> void:
		var face := Fonts.face(String(look.get("title_face", "roman")))
		var name := String(card.get("name", ""))
		if String(look.get("title_face", "roman")) in ["roman", "deco", "sign", "typed"]:
			name = name.to_upper()
		_painted_line(face, name, CardFaces.type_boxes(look)["name"], int(sz.y * 0.052), ink, stock)
		_painted_numeral(ink, stock)

	func _painted_numeral(ink: Color, stock: Color) -> void:
		var num := String(card.get("numeral", ""))
		if not num.is_empty():
			_painted_line(Fonts.face(String(look.get("title_face", "roman"))), num, CardFaces.type_boxes(look)["numeral"],
				int(float(CardFaces.face_px(look).y) * 0.045), ink, stock)

	## One line of type on the painting, centered in [param band] as large as fits up to [param cap]: its
	## veil, then the keyline round its letters in the veil's color ([constant CardFaces.KEYLINE]), then the
	## letters - at [constant TableLook.TEXT_CONTRAST] against whatever the painting under them is.
	func _painted_line(face: Font, text: String, band: Rect2, cap: int, ink: Color, stock: Color) -> void:
		var v := TableLook.veil_of(ink, stock, TableLook.TEXT_CONTRAST, TableLook.VEIL_HEAVIEST)
		_veil(band, v["veil"], v["alpha"])
		var size := CardFaces.fit_box(face, text, cap, band)
		var at := Vector2(band.position.x, band.get_center().y + (face.get_ascent(size) - face.get_descent(size)) * 0.5)
		draw_string_outline(face, at, text, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, size, CardFaces.keyline(size), v["veil"])
		draw_string(face, at, text, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, size, v["ink"])

	## The veil under [param band]: [param color] at [param alpha], across the whole card, from the card's
	## nearer edge to [constant CardFaces.VEIL_PAD] past the band - then eased out to nothing over
	## [constant CardFaces.VEIL_FADE], in strips whose edges carry a smoothstep's values.
	func _veil(band: Rect2, color: Color, alpha: float) -> void:
		var sz := Vector2(CardFaces.face_px(look))
		var pad := sz.y * CardFaces.VEIL_PAD
		var fade := sz.y * CardFaces.VEIL_FADE
		var at_top := band.get_center().y < sz.y * 0.5
		var edge := band.end.y + pad if at_top else band.position.y - pad
		var away := 1.0 if at_top else -1.0
		draw_rect(Rect2(0.0, 0.0, sz.x, edge) if at_top else Rect2(0.0, edge, sz.x, sz.y - edge), Color(color, alpha))
		var strips := 12
		for i in strips:
			var y0 := edge + away * fade * float(i) / float(strips)
			var y1 := edge + away * fade * float(i + 1) / float(strips)
			var c0 := Color(color, alpha * (1.0 - smoothstep(0.0, 1.0, float(i) / float(strips))))
			var c1 := Color(color, alpha * (1.0 - smoothstep(0.0, 1.0, float(i + 1) / float(strips))))
			draw_polygon(PackedVector2Array([Vector2(0.0, y0), Vector2(sz.x, y0), Vector2(sz.x, y1), Vector2(0.0, y1)]),
				PackedColorArray([c0, c0, c1, c1]))


## The booklet's colors are the card's: its stock for the paper, its ink and accent for the type,
## each kept readable on that paper (the running text at [constant TableLook.TEXT_CONTRAST]).
## [param shade] (0..1) takes a page a hair darker, so two pages are not one sheet.
static func page_colors(look: Dictionary, shade: float) -> Dictionary:
	var frame: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	var stock := Colors.color(String(frame.get("stock", "#efe6d2")))
	var paper := stock.lerp(stock.darkened(0.04), shade)
	return {"paper": paper,
		"ink": TableLook.legible_ink(Colors.color(String(frame.get("ink", "#1d1a2b"))), paper,
			TableLook.TEXT_CONTRAST),
		"accent": TableLook.legible_ink(Colors.color(String(frame.get("accent", "#7a2e3a"))), paper)}


## What a card says in print, by the fields a column sets ([TypeColumn]): its name and numeral, its entry's keywords and text -
## the one for a card that lies reversed, where it does and has one - and that it lies so.
static func said(card: Dictionary) -> Dictionary:
	var b: Dictionary = card.get("booklet", {}) if card.get("booklet") is Dictionary else {}
	var over := bool(card.get("reversed", false))
	return {"name": String(card.get("name", "")), "numeral": String(card.get("numeral", "")),
		"keywords": DataPath.strings(b.get("keywords", [])),
		"text": String(b.get("upright", "")), "over": String(b.get("reversed" if over and b.has("reversed") else "upright", "")),
		"reversed": "Reversed" if over else ""}


## The type faces a card and its page are printed in.
static func faces_of(look: Dictionary) -> Dictionary:
	return {"title": Fonts.face(String(look.get("title_face", "roman"))), "book": Fonts.face(Fonts.BOOK_FACE),
		"italic": Fonts.face(Fonts.BOOK_ITALIC)}


## The booklet page beside a drawn card: its entry in the deck's little booklet, set as the deck's `page` says (data/columns/) in
## the card's colors ([method page_colors]). Shown, never read aloud.
class Page:
	extends Node2D

	var look: Dictionary = {}
	var card: Dictionary = {}
	var seed := 0

	func _draw() -> void:
		var sz := Vector2(CardFaces.PAGE_PX)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, "page"])
		var col := CardFaces.page_colors(look, rng.randf())
		var paper: Color = col["paper"]
		var ink: Color = col["ink"]
		var accent: Color = col["accent"]
		TypeColumn.box(self, Rect2(Vector2.ZERO, sz), paper, sz.x * 0.012)
		# the page's own grain: a few soft blotches, never a texture that fights the type
		for i in 24:
			var c := paper.darkened(rng.randf_range(0.004, 0.012))
			draw_circle(Vector2(rng.randf(), rng.randf()) * sz, rng.randf_range(20.0, 90.0), c)
		var say := CardFaces.said(card)
		say["text"] = say["over"] if not String(say["over"]).strip_edges().is_empty() else "The booklet is silent on this card."
		var column := TypeColumn.of(String(look.get("page", "classic")))
		TypeColumn.draw(self, column if not column.is_empty() else TypeColumn.of("classic"), Rect2(Vector2.ZERO, sz), say,
			CardFaces.faces_of(look),
				{"ink": ink, "accent": accent, "pale": ink.lerp(paper, 0.13), "on_accent": TableLook.legible_ink(paper, accent)})
