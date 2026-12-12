extends Node

## Test for the NOTEBOOK format's page: that the writing is a notebook's and the pictures lie
## on it the way the format says. Each of these fails as a page that merely looks a little off.
##
##   tests/run_boot_probe.sh tests/format/notebook_check.gd 90
##
## Held: every baseline lies on a rule; a line is ragged (never justified); a timestamp that
## opens a paragraph is set in the margin, left of the red line, and a time mid-sentence is
## not; a photo does NOT push the writing aside (the text runs on under it, as it would under
## a print clipped to a real page) while a sketch DOES take rows of its own; photos that follow
## one another share one clip; `<!-- sketch: -->` is parsed as a sketch with its own key; and
## keying a sketch leaves paper clear and ink solid - all of it measured by the hand's strokes as
## by its face.
##
## The pen writing the book: every printed word is in one line the pen writes, in order; each word's
## ink lies on the word as the layout set it (the control: the layout measured by another hand,
## where it does not); a spread's first line turns the leaf, and no other; the sketch is drawn. On the
## notebook as defined, each leaf shows only its own ink, the leaf turns where the pen's plan turns
## it, a nib laid on a leaf follows it out of the gutter (the control: the gutter dips), and the pen
## keeps with a steady voice on running lines (the control: a voice twice as quick leaves it behind).
## Read as its walk reads it ([FormatWalk]: the rests its pen needs), a quick voice of 0.35 s a word
## never leaves the pen a second behind on any line - a heading's, a margin time's, the first after
## the leaf's turn (the control: the same voice without the rests leaves it behind).

var _fails := 0

const DOC := """---
title: Station Notes
---

## Tuesday

09:40 Arrived before the others and the door was unlocked, which it should not have been, and nothing obviously missing from the bench.

<!-- image: a door -->

10:15 am Channel three reads *consistently high* again, four percent over the reference, and I replaced the cable a second time this morning to be sure of it. We met at 12:30 to talk it over.

<!-- image: bottles -->
<!-- image: the pool -->

Nothing between these two pictures, so they share a clip. And now a drawing, which the writing must go around rather than under.

<!-- sketch: a flask -->

After the drawing the writing picks up again below it, on the next free rule of the page, as a hand would.
"""


func _ready() -> void:
	_check_layout()
	_check_markers()
	_check_keying()
	_check_headings_are_read()
	_check_inks()
	_check_single_spaced()
	_check_heading_kept_with_text()
	_check_photo_covers()
	_check_peel_holds()
	_check_clip_sides()
	_check_hand_drift()
	_check_one_print_size()
	_check_curl_shadow_fills()
	_check_pen_writes()
	_check_written_book()
	_check_never_behind()
	if _fails == 0:
		print("notebook_check: ALL OK")
	else:
		print("notebook_check: %d FAILED" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("notebook_check: FAIL - " + msg)


func _layout(with_images: bool, strokes := false) -> HandLayout:
	var l := HandLayout.new()
	l.hand = "kalam"
	l.hand_seed = 7
	l.body_fs = int(PageHands.ROWS["kalam"]["size"])
	if strokes:
		l.advance_of = BookHandPart.advance_in("kalam")
	var doc := DOC if with_images else Manuscript.strip_frontmatter(DOC)
	if not with_images:
		var re := RegEx.new()
		re.compile("<!--\\s*image[^>]*-->")
		doc = re.sub(doc, "", true)
	l.build(doc, func(_k: String) -> Vector2: return Vector2(1536, 1024), "Station Notes")
	return l


## A curled photo's shadow is always fillable: with the lamp shining back along the curl, the shadow's rising edge can
## fold over itself and the engine drops the whole shadow ("Invalid polygon data"). Swept over every hinge, the
## angles a print is turned to, and the whole peel; the raw outline is counted too, since a sweep that never
## produces the fault proves nothing.
func _check_curl_shadow_fills() -> void:
	var raw_bad := 0
	var bad := 0
	var n := 0
	for hinge: Variant in ["top", "right", "left"]:
		for portrait: Variant in [false, true]:
			var sz := Vector2(420, 290) if not portrait else Vector2(290, 420)
			for deg in range(-10, 11, 2):
				var ang := deg_to_rad(float(deg))
				for pk in 21:
					var peel := float(pk) / 20.0
					var a := Vector2(0, 1)
					var o := Vector2(0, -sz.y * 0.5)
					var length := sz.y
					var width := sz.x
					if hinge == "right":
						a = Vector2(-1, 0)
						o = Vector2(sz.x * 0.5, 0)
						length = sz.x
						width = sz.y
					elif hinge == "left":
						a = Vector2(1, 0)
						o = Vector2(-sz.x * 0.5, 0)
						length = sz.x
						width = sz.y
					var side := Vector2(-a.y, a.x) * width * 0.5
					var t0 := 0.3
					var theta := peel * PI
					var rem := (1.0 - t0) * length
					var r := minf(ClippedPhotosPart.CURL_RADIUS, rem / PI)
					var fold := o + a * t0 * length
					var us := PackedFloat32Array()
					var zs := PackedFloat32Array()
					var ph := PackedFloat32Array()
					for i in 41:
						var sv := rem * float(i) / 40.0
						var bent := minf(sv / r, theta) if theta > 0.0 else 0.0
						var u := r * sin(bent)
						var z := r * (1.0 - cos(bent))
						var rest := sv - bent * r
						if rest > 0.0:
							u += rest * cos(theta)
							z += rest * sin(theta)
						us.append(u)
						zs.append(z)
						ph.append(bent)
					for g: Variant in [4.0, 0.0]:
						n += 1
						var poly := ClippedPhotosPart.curl_shadow(o, fold, side, a, us, zs, ph, ang, g)
						if Geometry2D.triangulate_polygon(poly).is_empty():
							bad += 1
					# the raw outline, as it was drawn before
					var light := ClippedPhotosPart.LIGHT_DIR.rotated(-ang)
					var base_off := ClippedPhotosPart.SHADOW_BASE.rotated(-ang)
					var upper := PackedVector2Array([o + side + base_off, fold + side + base_off])
					var lower := PackedVector2Array([o - side + base_off, fold - side + base_off])
					for i in range(1, 41):
						if ph[i] > PI * 0.5 + 0.01:
							break
						upper.append(fold + a * us[i] + side + base_off + light * zs[i])
						lower.append(fold + a * us[i] - side + base_off + light * zs[i])
					lower.reverse()
					if Geometry2D.triangulate_polygon(upper + lower).is_empty():
						raw_bad += 1
	print("notebook_check: curl shadow - %d raw outlines unfillable, %d of %d after" % [raw_bad, bad, n])
	_ok(raw_bad > 0, "the sweep never produces the unfillable outline - it tests nothing")
	_ok(bad == 0, "%d curl shadows the engine cannot fill" % bad)


## One camera, one print: every inline photo is the same size, and a portrait is that print turned on its side.
func _check_one_print_size() -> void:
	var longs: Array = []
	for portrait: Variant in [false, true]:
		var l := HandLayout.new()
		l.hand = "kalam"
		l.hand_seed = 7
		l.body_fs = int(PageHands.ROWS["kalam"]["size"])
		var px := Vector2(1024, 1536) if portrait else Vector2(1536, 1024)
		l.build(DOC, func(_k: String) -> Vector2: return px, "Station Notes")
		for pg: Dictionary in l.pages:
			for im: Dictionary in pg["images"]:
				if not bool(im.get("photo", false)) or bool(im.get("full", false)):
					continue
				var sz: Vector2 = (im["rect"] as Rect2).size
				longs.append(maxf(sz.x, sz.y))
				_ok((sz.y > sz.x) == portrait, "a %s picture was printed %s" % [
					"portrait" if portrait else "landscape", "tall" if sz.y > sz.x else "wide"])
	_ok(longs.size() >= 4, "the control is wrong - %d inline photos" % longs.size())
	var lo: float = longs.min()
	var hi: float = longs.max()
	_ok(hi - lo < 0.5, "inline prints differ in size: long edges %.1f to %.1f" % [lo, hi])


func _check_layout() -> void:
	for strokes: Variant in [false, true]:
		_check_layout_in(strokes)


## The layout's properties, measured by the hand's face or ([param strokes]) by its strokes.
func _check_layout_in(strokes: bool) -> void:
	var l := _layout(true, strokes)
	_ok(l.words.size() > 60, "the chapter typeset to only %d words" % l.words.size())
	# On the rules: the baseline sits a fixed step above a rule, give or take the hand's wobble.
	var off := 0
	for w: Variant in l.words:
		var y: float = (w["base"] as Vector2).y
		if y < HandLayout.HEADER:
			continue          # the title, in the header strip above the first rule
		var k := (y + 8.0 - HandLayout.HEADER) / HandLayout.RULE
		if absf(k - round(k)) * HandLayout.RULE > 4.0:
			off += 1
	_ok(off == 0, "%d words are off the rules" % off)
	# RAGGED: the right ends of full lines disagree by more than a justified column's would.
	var ends := {}
	for w: Variant in l.words:
		var key := "%d|%d" % [int(w["page"]), int(round((w["base"] as Vector2).y / HandLayout.RULE))]
		var r: Rect2 = w["rect"]
		ends[key] = maxf(float(ends.get(key, 0.0)), r.end.x)
	var xs: Array = ends.values()
	xs.sort()
	_ok(xs.size() > 4 and float(xs[xs.size() - 2]) - float(xs[xs.size() / 2]) > 20.0,
		"the lines end together - the writing is justified")
	# THE MARGIN: "09:40" and "10:15 am" left of the red line; "12:30" mid-sentence is not.
	var margin: Array = []
	for w: Variant in l.words:
		if (w["rect"] as Rect2).end.x < HandLayout.MARGIN_X:
			margin.append(String(w["text"]))
	_ok(margin == ["09:40", "10:15", "am"], "the margin holds %s, wanted 09:40, 10:15 am" % [margin])
	# Photos lie over the writing: the same words on the same lines with and without them.
	var bare := _layout(false, strokes)
	var moved := 0
	var n := mini(bare.words.size(), l.words.size())
	for i in n:
		if String(l.words[i]["text"]) == "drawing,":
			break
		if (l.words[i]["base"] as Vector2).distance_to(bare.words[i]["base"] as Vector2) > 0.5:
			moved += 1
	_ok(moved == 0, "%d words moved for a photo - the writing should run on under it" % moved)
	var photos: Array = []
	var sketches: Array = []
	for pg: Dictionary in l.pages:
		for im: Dictionary in pg["images"]:
			if bool(im.get("photo", false)):
				photos.append(im)
			if bool(im.get("sketch", false)):
				sketches.append(im)
	_ok(photos.size() == 3, "%d photos, wanted 3" % photos.size())
	var clips := 0
	for ph: Variant in photos:
		if not (ph["clip"] as Dictionary).is_empty():
			clips += 1
	_ok(clips == 2, "%d clips for 3 photos - two in a row should share one" % clips)
	# A sketch takes rows: no word's box crosses it.
	_ok(sketches.size() == 1, "%d sketches, wanted 1" % sketches.size())
	if sketches.size() == 1:
		var sr: Rect2 = sketches[0]["rect"]
		var hit := 0
		for w: Variant in l.words:
			if (w["rect"] as Rect2).intersects(sr):
				hit += 1
		_ok(hit == 0, "%d words were written through the sketch" % hit)


func _check_markers() -> void:
	var ims := Manuscript.images("Text.\n\n<!-- sketch: a flask -->\n\n<!-- image: a flask -->\n")
	_ok(ims.size() == 2, "sketch + image parsed to %d blocks" % ims.size())
	if ims.size() == 2:
		_ok(bool((ims[0] as Dictionary).get("sketch", false)) and String(ims[0]["placement"]) == "sketch",
			"the sketch marker was not read as a sketch")
		_ok(not bool((ims[1] as Dictionary).get("sketch", false)), "the image marker was read as a sketch")
		_ok(String(ims[0]["key"]) != String(ims[1]["key"]),
			"a sketch and a picture with the same words share a key - one file for both")
	# The sketch's own style and references (per kind) are held by illustrations_unit.
	var p := Illustrations.build_prompt("a flask", "sketch", "", 0, "/x.png")
	_ok(p.contains("BLACK INK") and p.contains("WHITE"), "the sketch prompt does not ask for ink on white")


func _check_keying() -> void:
	var img := Image.create(64, 32, false, Image.FORMAT_RGB8)
	img.fill(Color(0.95, 0.95, 0.95))               # paper, a touch gray
	img.fill_rect(Rect2i(8, 8, 16, 16), Color.BLACK)  # a stroke
	img.fill_rect(Rect2i(40, 8, 16, 16), Color(0.55, 0.55, 0.55))  # hatching gray
	var ink := Color(0.1, 0.16, 0.46)
	var out := BookPictures.ink_texture(img, ink).get_image()
	_ok(out.get_pixel(2, 2).a < 0.02, "paper survived keying (alpha %.2f)" % out.get_pixel(2, 2).a)
	_ok(out.get_pixel(14, 14).a > 0.98, "a black stroke keyed away (alpha %.2f)" % out.get_pixel(14, 14).a)
	var mid := out.get_pixel(48, 14).a
	_ok(mid > 0.3 and mid < 0.9, "a gray stroke is not a lighter stroke (alpha %.2f)" % mid)
	_ok(out.get_pixel(14, 14).b > 0.4, "the stroke is not in the pen's ink")


## A heading is spoken, so it must be words the reading can follow: set as a label, a dated entry has nothing on the
## page to match and the highlight re-lights the previous paragraph's last word. Held for both layouts.
func _check_headings_are_read() -> void:
	var path := "/home/crow/repos/rift/books/north-star/chapters/41-the-gift-of-guilt.md"
	var doc := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else DOC
	var heads: Array = []
	for b: Variant in Manuscript.blocks(doc):
		if String(b["kind"]) == "heading":
			heads.append(String(b["text"]))
	_ok(not heads.is_empty(), "the control is wrong - the chapter has no headings")
	for lay: BookLayout in [BookLayout.new(), _layout(true)]:
		if lay is HandLayout:
			var hand := HandLayout.new()
			hand.hand = "kalam"
			hand.body_fs = int(PageHands.ROWS["kalam"]["size"])
			lay = hand
		lay.build(doc, func(_k: String) -> Vector2: return Vector2.ZERO, "Title Words")
		# the title is read aloud first, so it is the first thing the reading can follow
		_ok(lay.words.size() > 1 and String(lay.words[0]["norm"]) == "title"
			and String(lay.words[1]["norm"]) == "words",
			"%s: the title is not the first words on the page" % (lay.get_script() as Script).get_global_name())
		var printed := ""
		for w: Variant in lay.words:
			printed += String(w["norm"]) + " "
		var missing := 0
		for h: Variant in heads:
			var want := ""
			for t: Dictionary in lay.tokens(h):
				want += lay.norm(String(t["text"])) + " "
			if not printed.contains(want):
				missing += 1
		_ok(missing == 0, "%s: %d of %d headings are not words the reading can follow"
			% [(lay.get_script() as Script).get_global_name(), missing, heads.size()])


## Each voice writes in its own ink, black by default: words carry their speaker (headings and
## margin times included), a named ink is an ink color, and the format resolves a speaker to
## the ink the document names for it.
func _check_inks() -> void:
	var doc := "Opening.\n\n<!-- speaker: Angel -->\n## Monday\n\n09:40 Blue words here.\n\n<!-- speaker: Ryan -->\nRed words."
	var l := HandLayout.new()
	l.build(doc, func(_k: String) -> Vector2: return Vector2.ZERO, "T")
	var who := {}
	for w: Dictionary in l.words:
		who[String(w["text"])] = String(w.get("speaker", "?"))
	_ok(who.get("Opening.") == Manuscript.NARRATOR and who.get("Monday") == "Angel"
		and who.get("09:40") == "Angel" and who.get("Blue") == "Angel" and who.get("Red") == "Ryan",
		"words do not carry their speaker: %s" % [who])
	_ok(HandLayout.ink_color("blue") == HandLayout.INKS["blue"]
		and HandLayout.ink_color("#335577") == Color.html("#335577")
		and HandLayout.ink_color("nonsense") == HandLayout.INKS["black"],
		"ink names, hex and the black fallback do not resolve")
	# (the notebook as its definition makes it: its book, and the hand beside it answering the book's questions)
	var nb := Format.make("notebook")
	var pd := nb.part(BookPagePart) as BookPagePart
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.document = {"source": doc, "inks": {"Angel": "blue", "Ryan": "red"}}
	(nb.part(BookPagesPart) as BookPagesPart).pages.subs = subs
	pd.drawing.ink = HandLayout.INKS["black"]
	_ok(pd.drawing.ink_for.call({"speaker": "Angel"}) == HandLayout.INKS["blue"]
		and pd.drawing.ink_for.call({"speaker": "Ryan"}) == HandLayout.INKS["red"]
		and pd.drawing.ink_for.call({"speaker": Manuscript.NARRATOR}) == HandLayout.INKS["black"],
		"a speaker is not written in the ink the document names for it")
	subs.free()
	nb.free()


## Every hand writes on every rule: consecutive lines of one paragraph are one rule apart, in each hand.
func _check_single_spaced() -> void:
	var para := "word ".repeat(120)
	for h: Variant in PageHands.ROWS:
		var l := HandLayout.new()
		l.hand = h
		l.body_fs = int(PageHands.ROWS[h]["size"])
		l.build(para, func(_k: String) -> Vector2: return Vector2.ZERO, "")
		var ys: Array = []
		for w: Variant in l.words:
			var y := int(round(((w["base"] as Vector2).y + 8.0 - HandLayout.HEADER) / HandLayout.RULE))
			if not ys.has(y):
				ys.append(y)
		_ok(ys.size() > 3 and int(ys[1]) - int(ys[0]) == 1 and int(ys[2]) - int(ys[1]) == 1,
			"%s is not written on consecutive rules: %s" % [h, ys.slice(0, 4)])


## A page never ends on a heading: every heading has two lines of its own text under it on the same page (unless
## the chapter ends there). Held on chapter 41 in both layouts.
func _check_heading_kept_with_text() -> void:
	var path := "/home/crow/repos/rift/books/north-star/chapters/41-the-gift-of-guilt.md"
	var doc := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else DOC
	for lay: BookLayout in [BookLayout.new(), HandLayout.new()]:
		if lay is HandLayout:
			(lay as HandLayout).hand = "caveat"
			lay.body_fs = int(PageHands.ROWS["caveat"]["size"])
		lay.build(doc, func(_k: String) -> Vector2: return Vector2(1536, 1024), "T")
		var stranded := 0
		for i: int in lay.words.size():
			if not bool((lay.words[i] as Dictionary).get("heading", false)):
				continue
			var j: int = i + 1
			while j < lay.words.size() and bool((lay.words[j] as Dictionary).get("heading", false)) \
					and int(lay.words[j]["page"]) == int(lay.words[i]["page"]):
				j += 1
			if j >= lay.words.size():
				continue                   # the chapter's last words
			if int(lay.words[j]["page"]) != int(lay.words[i]["page"]):
				stranded += 1
		_ok(stranded == 0, "%s: %d headings end a page with their text over the leaf"
			% [(lay.get_script() as Script).get_global_name(), stranded])


## Every clipped photo knows which words it hides, so it can lift while they are read: a photo
## over writing names a real range of words on its own page, and a stack shares one.
func _check_photo_covers() -> void:
	var l := _layout(true)
	var n := 0
	for pg: Dictionary in l.pages:
		for im: Dictionary in pg["images"]:
			if not bool(im.get("photo", false)):
				continue
			var cv: Array = im.get("cover", [-1, -1])
			_ok(cv.size() == 2 and int(cv[0]) >= 0 and int(cv[1]) >= int(cv[0]),
				"a photo over the writing hides no words: %s" % [cv])
			if int(cv[0]) >= 0:
				_ok(int(l.words[int(cv[0])]["page"]) == int(l.pages.find(pg)),
					"a photo claims words on another page")
			n += 1
	_ok(n == 3, "the control is wrong - %d photos" % n)


## A lifted photo does not flicker. Held: once up it stays up while "early" goes false, it drops only after the
## reading passes its last word, never within PEEL_HOLD of lifting, and it does not lift for a reading nowhere near it.
func _check_peel_holds() -> void:
	var L := ClippedPhotosPart.peel_latch
	var at: float = L.call(NAN, 10.0, 50, 60, 90, true)
	_ok(not is_nan(at), "an early lift did not lift")
	at = L.call(at, 10.5, 51, 60, 90, false)
	_ok(not is_nan(at), "the photo dropped when the early test changed its mind")
	at = L.call(at, 11.0, 91, 60, 90, false)
	_ok(not is_nan(at), "the photo dropped within PEEL_HOLD of lifting")
	at = L.call(at, 14.5, 92, 60, 90, false)
	_ok(is_nan(at), "the photo stayed up after its words were read and the hold was over")
	_ok(is_nan(L.call(NAN, 1.0, 5, 60, 90, false)), "a photo lifted for a reading far above it")


## A clip grips a sheet, so both its pages show it: a right-hand page is backed by the next left-hand one (page 0 is
## the cover's inside, with no sheet), and the back is a different drawing from the front - the inner tongue and the
## end past the edge, not the whole clip.
func _check_clip_sides() -> void:
	_ok(ClippedPhotosPart._sheet_partner(1) == 2 and ClippedPhotosPart._sheet_partner(2) == 1
		and ClippedPhotosPart._sheet_partner(5) == 6 and ClippedPhotosPart._sheet_partner(0) == -1,
		"pages are not paired into sheets")
	var front: Array = ClippedPhotosPart._clip_path(false)
	var back: Array = ClippedPhotosPart._clip_path(true)
	var fmax := 0.0
	for pth: Variant in front:
		for pt: Variant in pth:
			fmax = maxf(fmax, (pt as Vector2).y)
	var bmax := 0.0
	for pth: Variant in back:
		for pt: Variant in pth:
			bmax = maxf(bmax, (pt as Vector2).y)
	# the front is the small loop, the back the big one - one loop a side
	_ok(fmax < bmax * 0.85, "the front of a clip is not its small loop (%.0f vs %.0f)" % [fmax, bmax])
	_ok(front.size() == 1 and back.size() == 1, "a side of the clip is drawn as more than one wire")


## The hand drifts, it does not jitter: words sit exactly on the line (no per-word offset) and the drift is smooth -
## a letter a little further along sits almost where its neighbor does, and neighboring lines lean alike.
func _check_hand_drift() -> void:
	var l := HandLayout.new()
	l.hand = "kalam"
	l.body_fs = int(PageHands.ROWS["kalam"]["size"])
	l.build("word ".repeat(40), func(_k: String) -> Vector2: return Vector2.ZERO, "")
	var ys := {}
	var rules := {}
	for w: Variant in l.words:
		ys[snappedf((w["base"] as Vector2).y, 0.01)] = true
		rules[int(round((w["base"] as Vector2).y / HandLayout.RULE))] = true
	_ok(ys.size() == rules.size(), "words are offset one by one: %d baselines on %d lines" % [ys.size(), rules.size()])
	var nf := Format.make("notebook")
	var m := nf.part_by("book_hand") as BookHandPart
	(nf.part(BookPagePart) as BookPagePart).drawing.seed = 1234
	var worst := 0.0
	var y := HandLayout.HEADER + HandLayout.RULE * 4.0
	for x in range(200, 1000, 4):
		worst = maxf(worst, absf(m._drift(3, float(x) + 4.0, y) - m._drift(3, float(x), y)))
	_ok(worst < 0.2, "the drift jumps %.2f px between letters 4 px apart" % worst)
	var a := m._drift(3, 900.0, y) - m._drift(3, 250.0, y)
	var b := m._drift(3, 900.0, y + HandLayout.RULE) - m._drift(3, 250.0, y + HandLayout.RULE)
	_ok(absf(a - b) < 2.0, "neighboring lines do not lean alike (%.1f vs %.1f px)" % [a, b])
	# The hand leans right (positive skew in Godot leans a glyph's top right): every line's slant, per-letter wobble
	# included, stays right of upright or at it.
	var lefts := 0
	for li in 60:
		for k in 5:
			var xf: Transform2D = m._glyph_xform_uncached(li * 7 + k, k,
				Vector2(400.0, HandLayout.HEADER + HandLayout.RULE * float(li)), 3)
			# the direction a glyph's upright stroke is drawn in: its top, from its baseline
			var up := xf.basis_xform(Vector2(0.0, -1.0))
			if up.x < -0.02:
				lefts += 1
	_ok(lefts == 0, "%d of 300 letters lean left - the hand should lean right or stand upright" % lefts)
	nf.free()


# --- the pen writing the book --------------------------------------------------------------------------------------------

## The pen's actions over the layout ([method BookHandPart.writes_of]): every word written once and in order, each word's ink on
## the word as the layout set it, a turn where a spread begins, the sketch drawn. The control: the layout measured by another
## hand sets words where this hand's strokes do not fall.
func _check_pen_writes() -> void:
	var l := _layout(true, true)
	var out := BookHandPart.writes_of(l.written(), "kalam", 7, {})
	var actions: Array = out["actions"]
	_ok(actions.size() > 8, "the pen has %d actions" % actions.size())
	var said := PackedInt32Array()
	var spread_was := 0
	var turns_wrong := 0
	var sketches := 0
	for a: Dictionary in actions:
		for k: Variant in a.get("own", PackedInt32Array()):
			said.append(int(k))
		if bool(a["turn"]) != (int(a["page"]) != spread_was):
			turns_wrong += 1
		spread_was = int(a["page"])
		if a.has("sketch"):
			sketches += 1
			_ok(String(a["kind"]) == "draw" and int(a["span"]) == 0 and int(a["rows"]) >= 2,
				"the sketch is not swept as a drawing in a rest: %s" % [a])
	var in_order := said.size() == l.words.size()
	for k in said.size():
		in_order = in_order and said[k] == k
	_ok(in_order, "the pen writes %d words of %d, or out of order" % [said.size(), l.words.size()])
	_ok(turns_wrong == 0, "%d actions turn the leaf where no spread begins (or keep it where one does)" % turns_wrong)
	_ok(sketches == 1, "%d sketches drawn, wanted 1" % sketches)
	var off := _ink_off_words(l, out)
	_ok(off == 0, "%d words' ink lies off where the layout set them" % off)
	# the control: measured by another hand's strokes, the words are set where this hand's ink does not fall
	var other := _layout(true, false)
	other.advance_of = BookHandPart.advance_in("patrick")
	other.build(DOC, func(_k: String) -> Vector2: return Vector2(1536, 1024), "Station Notes")
	var off_other := _ink_off_words(other, BookHandPart.writes_of(other.written(), "kalam", 7, {}))
	_ok(off_other > 0, "the control is wrong - measured by another hand, every word's ink still lies on it")


## How many of [param l]'s words have ink ([param out]'s strokes) whose middle lies off the middle of the word's box by more than
## a quarter of its size (the hand's slant and drift move it less).
func _ink_off_words(l: HandLayout, out: Dictionary) -> int:
	var off := 0
	for a: Dictionary in out["actions"]:
		var own: PackedInt32Array = a.get("own", PackedInt32Array())
		if own.is_empty():
			continue
		var sched: Dictionary = out["strokes"][String(a["id"])]
		var ppt := float(a["k"]) * Handwriting.PX_PER_PT
		var at: Vector2 = a["at"]
		var dx := BookLayout.PAGE.x * float(int(a["leaf"]) % 2)
		var lo := {}
		var hi := {}
		for st: Variant in sched["strokes"]:
			if String((st as Dictionary).get("name", "")) == "under":
				continue
			var wi := int(st["k"])
			for q in st["points"] as PackedVector2Array:
				var x := at.x + q.x * ppt - dx
				lo[wi] = minf(float(lo.get(wi, INF)), x)
				hi[wi] = maxf(float(hi.get(wi, -INF)), x)
		for wi in own.size():
			var r: Rect2 = (l.words[own[wi]] as Dictionary)["rect"]
			var mid := (float(lo.get(wi, INF)) + float(hi.get(wi, -INF))) * 0.5
			if absf(mid - r.get_center().x) > float((l.words[own[wi]] as Dictionary)["fs"]) * 0.25:
				off += 1
	return off


## The notebook as defined, a pen writing its leaves: each leaf shows only its own ink, the leaf turns where the plan turns it,
## a nib on a leaf follows it out of the gutter, and the pen keeps with a steady voice on running lines.
func _check_written_book() -> void:
	var nb := _written(0.45)
	var pg: PagePart = (nb["format"] as Format).part_by("page")
	var pen: PenPart = (nb["format"] as Format).part_by("pen")
	var bound: BoundBookPart = (nb["format"] as Format).answerer("the_bound_book")
	_ok(pg.on_book() and not pg.state.actions.is_empty(), "the notebook's page writes no actions on the book's leaves")
	_ok(((nb["format"] as Format).part(BookPagePart) as BookPagePart).page_st != null,
		"the page drawn does not draw the pen's ink")
	# each leaf its own ink, the blank verso none
	pg.state.now = 1.0e6
	var leaves := {}
	for a: Variant in pg.state.actions:
		leaves[int(a["leaf"])] = true
	_ok(pg.state.ink_of(0, 1.0) == null, "the blank verso shows ink")
	for leaf: Variant in leaves:
		var want := 0
		for i: int in pg.state.actions.size():
			if int(pg.state.actions[i]["leaf"]) == int(leaf) and not (pg.state.actions[i] as Dictionary).has("sketch"):
				want += 1
		var laid: InkPicture.Laid = pg.state.ink_of(int(leaf), 1.0)
		# its picture: ink on the leaf itself (a right-hand leaf's moved off the spread's left half), only its own writes'
		var offset := Vector2(-BookLayout.PAGE.x, 0.0) if int(leaf) % 2 == 1 else Vector2.ZERO
		var img := InkPicture.drawn(Vector2i(BookLayout.PAGE), pg.state._ink_draws.get(int(leaf), []), offset, 1.0)
		var inked := 0
		var latest := 0.0
		for y in range(0, img.get_height(), 2):
			for x in range(0, img.get_width(), 2):
				var c := InkPicture.at(img, x, y)
				if c.x > 0.0:
					inked += 1
					latest = maxf(latest, c.y)
		_ok(laid != null and laid.count == want and want > 0 and inked > 200 and latest < float(want),
			"leaf %d shows %s of its %d writes (%d points inked, the latest at %.2f)"
			% [int(leaf), str(laid.count) if laid != null else "none", want, inked, latest])
	# the leaf turned where the plan turns it
	var ti := -1
	for i: int in pg.state.actions.size():
		if bool(pg.state.actions[i]["turn"]):
			ti = i
			break
	_ok(ti >= 0, "the control is wrong - the chapter turns no leaf")
	if ti >= 0:
		var ta := float(pen._plan[ti]["turn_at"])
		var sp := int(pg.state.actions[ti]["page"])
		pg.state.now = ta - 1.0
		var due := float(pg.state.turn_due(pg.pen_st))
		_ok(pg.state.leaf_turn(pg.pen_st).says(sp - 1, -1, -1.0) and absf(due - 1.0) < 1e-3,
			"a second before the plan's turn the leaf is %s, due in %.2f" % [pg.state.leaf_turn(pg.pen_st), due])
		pg.state.now = ta + BookKit.TURN_TIME * 0.5
		var mid: BookKit.LeafTurn = pg.state.leaf_turn(pg.pen_st)
		_ok(mid.spread == sp - 1 and mid.to == sp and absf(mid.k - 0.5) < 1e-3,
			"half way through the plan's turn the leaf is %s" % [mid])
		pg.state.now = ta + BookKit.TURN_TIME + 0.01
		var after: BookKit.LeafTurn = pg.state.leaf_turn(pg.pen_st)
		_ok(after.says(sp, -1, -1.0), "after the plan's turn the leaf is %s" % [after])
	# a nib laid on a leaf lies on it, risen out of the gutter (the control: the leaf is not flat)
	var surface: BookSurface = pg.state.pad
	var worst := 0.0
	for x: Variant in [1150.0, 1400.0, 1900.0, 300.0, 900.0]:
		var xf: Transform3D = surface.to_world(Transform3D(Basis.IDENTITY, surface.world(Vector2(x, 700.0), 0.0)))
		var local: Vector3 = bound.book.node.global_transform.affine_inverse() * xf.origin
		var on: Vector2 = bound.leaf_point(absf(x - BookLayout.PAGE.x) / BookLayout.PAGE.x, x >= BookLayout.PAGE.x)
		worst = maxf(worst, Vector2(absf(local.x), local.y).distance_to(on))
	_ok(worst < 1e-4, "a nib laid on a leaf is %.5f off its paper" % worst)
	_ok(float(bound.leaf_height(0.0, true)) < float(bound.leaf_height(0.6, true)) - 0.005
		or float(bound.leaf_height(0.0, false)) < float(bound.leaf_height(0.6, false)) - 0.005,
		"the control is wrong - neither leaf rises out of the gutter")
	var left: Vector3 = surface.to_world(Transform3D(Basis.IDENTITY,
		surface.world(Vector2(BookLayout.PAGE.x - 40.0, 700.0), 0.0))).origin
	var right: Vector3 = surface.to_world(Transform3D(Basis.IDENTITY,
		surface.world(Vector2(BookLayout.PAGE.x + 40.0, 700.0), 0.0))).origin
	_ok(left.distance_to(right) < 0.1, "the nib jumps %.3f across the gutter" % left.distance_to(right))
	# the pen keeps with a steady voice on running lines (a paragraph's own after its first), and a voice twice as quick leaves it
	# behind
	var steady := _behind_running(nb)
	_free_written(nb)
	var quick := _written(0.22)
	var fast := _behind_running(quick)
	_free_written(quick)
	print("notebook_check: the pen behind running lines at most %.2f s at 0.45 s a word, %.2f s at 0.22" % [steady, fast])
	_ok(steady < 1.0, "the pen falls %.2f s behind a steady voice on running lines" % steady)
	_ok(fast > 1.0, "the control is wrong - a voice twice as quick never leaves the pen behind (%.2f s)" % fast)


## Read as the notebook's walk reads it, the rests its pen needs in the voice's words, a quick voice never leaves the pen more
## than a second behind a word on any line; the control: the same voice reading the words as any note's, without them, does.
func _check_never_behind() -> void:
	var plain := ShowFeed.new()
	var session := {"seed": plain.session_seed(), "hand": plain.hand}
	plain.free()
	var walk := FormatWalk.new("notebook", func() -> Dictionary: return session)
	var said := String(walk.spoken(DOC, "Station Notes")["body"])
	_ok(said.contains("hesitation"), "the notebook's walk gives the voice no rests: %s" % said)
	var rested := _written(0.35, _said(said, 0.35))
	var behind := _behind_running(rested, false)
	_free_written(rested)
	var bare := _written(0.35, _said(TextWalk.new().spoken(DOC, "Station Notes")["body"], 0.35))
	var unrested := _behind_running(bare, false)
	_free_written(bare)
	print("notebook_check: the pen behind any line at most %.2f s at 0.35 s a word read with its rests, %.2f s without"
		% [behind, unrested])
	_ok(behind < 1.0, "read with its walk's rests, the pen falls %.2f s behind a voice of 0.35 s a word" % behind)
	_ok(unrested > 1.0, "the control is wrong - without the rests the pen is never a second behind (%.2f s)" % unrested)


## The title and then [param body]'s words as a steady voice says them, [param word] seconds a word, a rest at a sentence's end
## and each hesitation's silence before the word it comes before.
func _said(body: String, word: float) -> Array:
	var rest := RegEx.create_from_string("<!--\\s*hesitation\\s*:\\s*([0-9.]+)\\s*-->")
	var text := rest.sub("Station Notes " + Manuscript.strip_frontmatter(body), " @rest:$1 ", true)
	var out: Array = []
	var t := 2.0
	var si := 0
	for tok in Manuscript._rx(Manuscript.COMMENT).sub(text, " ", true).replace("\n", " ").split(" ", false):
		if tok.begins_with("@rest:"):
			t += float(tok.substr(6))
		elif not WordMatch.norm(tok).is_empty():
			out.append({"text": tok, "t0": t, "t1": t + word * 0.85, "sentence": si})
			t += word
			if tok.rstrip("*_\"'”’)").ends_with("."):
				si += 1
				t += 0.45
	return out


## The notebook as defined writing [constant DOC] (its pictures as stand-ins of every size) as a steady voice says it, [param
## word] seconds a word and a rest at a sentence's end - or as [param said] times its words: `{format, stage, subs, words}`, every
## word heard.
func _written(word: float, said: Array = []) -> Dictionary:
	var stage := SubViewport.new()
	stage.size = Vector2i(320, 180)
	stage.own_world_3d = true
	add_child(stage)
	var f := Format.make("notebook")
	var feed := ShowFeed.new()
	feed.intro_hold = 2.0
	f.feed = feed
	f.mount(stage)
	f.begin_session()
	var l := _layout(true, true)
	var words: Array = said
	var t := 2.0
	var si := 0
	for w: Variant in l.words if said.is_empty() else []:
		words.append({"text": String(w["text"]), "t0": t, "t1": t + word * 0.85, "sentence": si})
		t += word
		if String(w["text"]).ends_with("."):
			si += 1
			t += 0.45
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = words
	subs.document = {"source": DOC, "inks": {}}
	add_child(subs)
	subs.set_process(false)
	f.bind_captions(subs)
	f.advance(Spectrum.current, 0.033, 1.0)
	var pg: Variant = f.part_by("page")
	pg.state.now = 0.0
	f.take_words(words)
	return {"format": f, "stage": stage, "subs": subs, "words": words}


func _free_written(nb: Dictionary) -> void:
	(nb["subs"] as Node).free()
	(nb["stage"] as Node).free()


## The most the pen is behind a word as it is said ([method PenPace.audit]) over the running lines of [param nb]: each line of
## words but a paragraph's first, the first after a sketch and the first on a spread - or, not [param running_only], every line.
func _behind_running(nb: Dictionary, running_only := true) -> float:
	var pg: PagePart = (nb["format"] as Format).part_by("page")
	var pen: PenPart = (nb["format"] as Format).part_by("pen")
	var worst := -INF
	var y_was := -INF
	var spread_was := -1
	var after_sketch := false
	for i: int in pg.state.actions.size():
		var a: Dictionary = pg.state.actions[i]
		if a.has("sketch"):
			after_sketch = true
			continue
		if not a.has("map"):
			continue
		var at: Vector2 = a["at"]
		var running := not after_sketch and int(a["page"]) == spread_was and absf(at.y - y_was - HandLayout.RULE) < 1.0 \
			and float(a["k"]) > 0.0 and int((a["own"] as PackedInt32Array).size()) > 2
		y_was = at.y
		spread_was = int(a["page"])
		after_sketch = false
		if running_only and not running:
			continue
		var times := PackedFloat32Array()
		var drawn := PackedFloat32Array()
		var t := float(pen._plan[i]["start"])
		while t <= float(pen._plan[i]["end"]) + 0.5:
			pg.state.now = t
			times.append(t)
			drawn.append(pen.written(i))
			t += 0.05
		var said: Array = []
		for k: Variant in a["own"]:
			said.append(Vector2(pen._word_t0(k), pen._word_t1(k)))
		worst = maxf(worst, float(PenPace.audit(a["map"], said, times, drawn, pen._length(i))["behind"]))
	return worst

