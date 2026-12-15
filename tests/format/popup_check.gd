extends SceneTree

## popup_check - that a pop-up book is set, stood, folded and read the way [SpreadLayout], [SpreadLayersPart] and [method
## BookOpensPart.voiced] say.
##
## Held: a scene opens at a picture after words and takes a spread of its own, which says which scene it shows; its pop-ups stand
## on it in the order written, at most three; its picture stands behind them as its scenery, and a floor picture is printed across
## both pages; its words are set below the pop-up band, split over the two pages within a line or two of even (a scene of a few
## lines kept whole on its left page, a paragraph's end passed over where the rest would not fit the right page); the title is the
## first spread's first words and counted; the cover is the book's and printed on no page; what follows the unread line is set at
## the back, every word inside its page. The crease: open flat it stands upright, square to both feet at every opening, leaning
## forward as the spread closes and nothing standing once it has. A piece's footprint: a V's ridge toward the reader, a box's
## front facing the reader, and any piece at any height asked kept inside the page, off the words and folding flat inside the
## page. The voice rests where each scene opens, longest after the title. A spread's brief is its own and never painted. The paper
## engineer is told every scene's words, brief and pictures; the layers it stands are each their own picture, painted as what they
## are (once), told when made smaller, at most its row's `most`; a layer is refined only once painted; five cut-outs stand back to
## front; its prompt renders whole. The cover's picture is a plate between the book's own title and author, whole on it ([method
## _cover]); the engineer looks at it, sets its picture's size and place, has it painted again or anew, and is told to begin with
## it ([method _cover_tools]). The cover opens over its time and closes never before the last word, shut a while before the end.
## Nothing on the desk lies under the open book: its set's `clear` (data/formats/ popup.json, [method LaidTop.generate]) covers
## the book's own footprint ([method SpreadLayersPart.page_m]) with room round it, and a desk dressed with it lays nothing there -
## the control, the same desk with nothing cleared, does.
##
## The reading camera ([BookFramingPart] `close_on: page`): a page's look fitted to a portrait frame holds the page across its
## width, to a landscape frame up its height, all of it inside either way ([method FlatShot.fit]); and it is on the left page,
## then the right from as far ahead of its first word as the camera looks, then the whole spread from its time before the leaf
## lifts until the next spread lies still and has been seen whole, a scene too short to come close for seen whole
## ([method CloseSpell.half_at]); a scene standing taller than its height eases the pitch, never under the least
## ([method LookOver.eased]), a panel's top edge is cut to the page it stands over ([method LookOver.cut_to]); the
## close look drifts steadily across a spread's reading, held (drift 0) only steps onto the right page, a firm one keeps most of
## the way for the crossing ([PanAcross]).
## The page block is closed at the spine under the leaves' dip, its ends under their curve (control: no gap, nothing built). A
## leaf's sheet is cut fine enough at the spine to keep to its roll (control: the same cuts laid evenly stray further). A
## scene too long for its spread is set smaller and kept on it, never spilling onto a bare spread.
## Shown on the mounted book by tests/format/popup_camera_check.gd.
##
## Controls that must fail: a cover's plate over its whole board lies under its title, a novel's layout of the same
## chapter sets words above the pop-up's band, feet square to the spine
## never rise, a page's portrait look seen in a landscape frame loses the page's top and foot, and a camera given no time to pull
## out is still close as the leaf lifts.
##
## Run: godot --headless --path . --script tests/format/popup_check.gd

var fails := 0
var checks := 0
var made := LayeredDesign.of("popup")

const DOC := """---
title: The Paper Town
---

<!-- image (cover): a paper town on a hill -->

<!-- image: a river valley at dusk -->
<!-- popup: a lighthouse -->
<!-- popup: a fishing boat -->

The first scene is long enough to run over more than one page of the spread, so that its lines must be split between the left page and the right one, and it goes on a while longer still, sentence after sentence, until the split has something real to weigh. It keeps going past the point where a single page would hold it comfortably, and then it stops.

A second paragraph closes the first scene with a few more words.

<!-- image (floor): cobblestones -->
<!-- popup: a market stall -->
<!-- popup: a bicycle -->
<!-- popup: a cat -->
<!-- popup: a dog that will be left lying -->

The second scene is short.

<!-- spread: a bridge over a river -->

The third scene cites a source (Leavitt et al., 2015) and ends.

<!-- unread -->

## References

Leavitt, P. A., Covarrubias, R., Perez, Y. A., & Fryberg, S. A. (2015). "Frozen in time": The impact of Native American media representations on identity and self-understanding. *Journal of Social Issues, 71*(1), 39-53. https://doi.org/10.1111/josi.12095/a-long-address-that-will-not-fit-on-one-line-of-the-page-at-all
"""


func _init() -> void:
	_proportions()
	_layout()
	_crease()
	_leaf_cut()
	_footprints()
	_rests()
	_timing()
	_guide()
	await _engineer()
	_cover()
	await _cover_tools()
	_clear()
	_reading_camera()
	if fails == 0:
		print("popup_check: ALL OK (%d checks)" % checks)
	else:
		print("popup_check: %d FAILED of %d" % [fails, checks])
	quit(1 if fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: " + what)


## The open book's stretch of the desk, cleared ([method LaidTop.generate]'s `clear`, the definition's): it covers the book's
## own footprint, and nothing lies in it; the control, the same desk cleared of nothing, lays something there.
func _clear() -> void:
	var clear: Array = (Format.part_settings("popup", "set").get("generated", {}) as Dictionary).get("clear", [])
	var book := Vector2(1.06 * SpreadLayersPart.page_m("popup"), (BookKit.PAGE_H + 0.1) * 0.5 * SpreadLayersPart.page_m("popup"))
	_ok(clear.size() == 2 and float(clear[0]) >= book.x + 0.03 and float(clear[1]) >= book.y + 0.03,
		"the pop-up's set clears the open book's footprint with room round it (%s for a book %.3f by %.3f)"
			% [clear, book.x, book.y])
	var seed := 1
	var under := 0
	var under_control := 0
	while seed < 60:
		var look := DressedTop.of("desk", seed,
			{"things": ["books", "eraser", "pencil", "clips", "ruler", "cards"], "mood": "lamplight"})
		for told: Dictionary in [{"clear": clear}, {}]:
			var got := LaidTop.generate({"look": look, "seed": seed}, told)
			for t: Variant in got["things"]:
				var n: Node3D = (t as Dictionary)["made"]["node"]
				if clear.size() == 2 and absf(n.position.x) < float(clear[0]) and absf(n.position.z) < float(clear[1]):
					if told.is_empty():
						under_control += 1
					else:
						under += 1
			(got["root"] as Node).free()
		seed += 1
	_ok(under == 0 and under_control > 0,
		"nothing lies under the open book on 59 desks - the control, nothing cleared, laid %d there" % under_control)


func _layout() -> void:
	var lay := SpreadLayout.new(Data.read("spreads", "popup"))
	lay.build(DOC, func(_k: String) -> Vector2: return Vector2.ZERO)
	_ok(lay.spreads() == 4 and lay.back_from == 3, "three scenes and the back are not four spreads, the back last (%d, back %d)"
		% [lay.spreads(), lay.back_from])
	_ok(lay.pieces.size() == lay.spreads() and lay.backs.size() == lay.spreads() and lay.scene_of == [0, 1, 2, -1],
		"not every spread says what stands on it and which scene it shows: %s" % str(lay.scene_of))
	if lay.pieces.size() < 4:
		return
	var p0: Array = lay.pieces[0]
	_ok(p0.size() == 2 and String(p0[0]["prompt"]) == "a lighthouse" and String(p0[1]["prompt"]) == "a fishing boat",
		"the first spread's pop-ups are not the lighthouse then the boat: %s" % str(p0))
	_ok((lay.pieces[1] as Array).size() == 3, "a spread stands more or fewer than three when four are written")
	_ok((lay.pieces[3] as Array).is_empty() and (lay.backs[3] as Dictionary).is_empty(), "something stands on the sources")
	_ok(lay.briefs == ["", "", "a bridge over a river", ""] and (lay.pieces[2] as Array).is_empty(),
		"a spread's brief is not its own, or stands as a piece: %s" % str(lay.briefs))
	_ok(String((lay.backs[0] as Dictionary).get("prompt", "")) == "a river valley at dusk",
		"the scene's picture is not its scenery")
	_ok((lay.backs[1] as Dictionary).is_empty(), "a floor stands as scenery")
	var printed_first := 0
	var floor_spans: Array = []
	for side in 2:
		printed_first += ((lay.pages[side] as Dictionary)["images"] as Array).size()
		for im: Variant in (lay.pages[2 + side] as Dictionary)["images"]:
			floor_spans.append(int((im as Dictionary).get("span", -1)))
	_ok(printed_first == 0, "the scenery is printed flat on the page")
	_ok(floor_spans == [0, 1], "the floor does not lie across both pages: %s" % str(floor_spans))
	_ok(String(lay.cover.get("prompt", "")) == "a paper town on a hill", "the cover is not the book's cover: %s" % str(lay.cover))
	var titled := false
	for pg: Variant in lay.pages:
		for l: Variant in (pg as Dictionary)["labels"]:
			titled = titled or String((l as Dictionary).get("text", "")).contains("Paper Town")
	_ok(not titled and lay.words.size() > 1 and String(lay.words[0]["text"]) == "The" and String(lay.words[1]["text"]) == "first"
		and int(lay.words[0]["page"]) == 0, "the title is printed on a spread, or comes before the story's first words: %s"
			% str(lay.words.slice(0, 3)))
	var top := BookLayout.PAGE.y * float(Data.read("spreads", "popup")["text_top"])
	var lines := [{}, {}]
	var above := 0
	var outside := 0
	var short_pages := {}
	var back_words := 0
	for w: Variant in lay.words:
		var r: Rect2 = w["rect"]
		var page := int(w["page"])
		if page < lay.back_from * 2 and r.position.y < top - 2.0:
			above += 1
		if r.position.x < 0.0 or r.end.x > BookLayout.PAGE.x or r.end.y > BookLayout.PAGE.y:
			outside += 1
		if page < 2:
			lines[page][int(r.position.y)] = true
		if page >= 4 and page < 6:
			short_pages[page] = true
		if page >= lay.back_from * 2:
			back_words += 1
	_ok(above == 0, "%d scene words are set above the words' top, under the pop-up" % above)
	_ok(outside == 0, "%d words run off their page" % outside)
	var nl := (lines[0] as Dictionary).size()
	var nr := (lines[1] as Dictionary).size()
	_ok(nl > 0 and nr > 0 and absi(nl - nr) <= 2, "the first scene's words are not split over both pages (%d, %d lines)"
		% [nl, nr])
	_ok(short_pages.keys() == [4], "a scene of two lines is split over its pages: %s" % str(short_pages.keys()))
	_split_balance()
	_gutter()
	_block_casts()
	_long_scene()
	_ok(back_words > 10, "the sources are not set at the back")
	# a paragraph's end near the middle is passed over where what follows it would not fit on the right page
	var lorem := "lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor incididunt labore dolore magna aliqua".split(" ")
	var pa := PackedStringArray()
	for i in 28:
		pa.append(lorem[i % lorem.size()])
	var pb := PackedStringArray()
	for i in 70:
		pb.append(lorem[(i + 3) % lorem.size()])
	# four lines, then thirteen: split at the paragraph's end, the right page would overflow by four
	var split_doc := "<!-- spread: a field -->\n\n" + " ".join(pa) + ".\n\n" + " ".join(pb) + ".\n"
	var tight := SpreadLayout.new(Data.read("spreads", "popup"))
	tight.build(split_doc, func(_k: String) -> Vector2: return Vector2.ZERO)
	var tight_pages := {}
	for w: Variant in tight.words:
		tight_pages[int(w["page"])] = true
	_ok(tight.spreads() == 1 and tight_pages.keys().size() == 2,
		"a scene that fits a spread spills onto another, split where the right page cannot hold the rest (%d spreads)"
			% tight.spreads())
	# control: the novel sets the same chapter's words where the pop-up stands
	var novel := BookLayout.new()
	novel.build(DOC, func(_k: String) -> Vector2: return Vector2.ZERO)
	var novel_above := 0
	for w: Variant in novel.words:
		if (w["rect"] as Rect2).position.y < top - 2.0:
			novel_above += 1
	_ok(novel_above > 0, "control: a novel's layout sets nothing above the pop-up's band, so the check above holds nothing")



## However the words fall into lines (another machine's fonts break them elsewhere): nine lines with a paragraph ending after the
## seventh split within two lines of each other, the paragraph passed over; the control, a paragraph ending after the fifth (a
## line from half), is where the split falls.
## A few lines are split only between their paragraphs (control: one paragraph stays whole on the left page), never under a
## heading.
func _split_balance() -> void:
	var at := func(para_after: int) -> Array:
		var lines: Array = []
		var y := 100.0
		for i in 9:
			lines.append([y, y + 20.0])
			y += 22.0 + (12.0 if i == para_after else 0.0)
		var split: float = SpreadLayout.new(Data.read("spreads", "popup"))._split_at(lines)
		var left := lines.filter(func(l: Array) -> bool: return float(l[1]) <= split).size()
		return [left, lines.size() - left]
	var far: Array = at.call(6)
	var near: Array = at.call(4)
	_ok(absi(int(far[0]) - int(far[1])) <= 2 and int(near[0]) == 5,
		"a paragraph's end far from half is passed over for balance (%s), one a line from it taken (control: %s)"
			% [str(far), str(near)])
	# a few lines: split only between paragraphs, each page holding whole ones; one paragraph stays on the left
	var few := func(lines_n: int, para_after: int, head := false) -> Array:
		var lines: Array = []
		var y := 100.0
		for i in lines_n:
			var h := 34.0 if head and i == 0 else 20.0
			lines.append([y, y + h])
			y += h + (12.0 if i == para_after else 0.0)       # set solid, as the book's lines are
		var split: float = SpreadLayout.new(Data.read("spreads", "popup"))._split_at(lines)
		var left := lines.filter(func(l: Array) -> bool: return float(l[1]) <= split).size()
		return [left, lines.size() - left]
	var two: Array = few.call(5, 2)
	var one: Array = few.call(5, -1)
	_ok(two == [3, 2] and one == [5, 0],
		"five lines in two paragraphs do not take a page each (%s; control: one paragraph stays on the left, %s)"
			% [str(two), str(one)])
	var headed: Array = few.call(4, 0, true)
	_ok(headed == [4, 0], "a short scene is split under its heading, left alone on its page: %s" % str(headed))


## A page block is built under its leaf from the spine to its fore-edge ([method BoundBlock.mesh]): every point of its
## head, tail and fore-edge, and of its dark top and back, lies under the leaf's own line by the block's margin (where the leaf
## lies, a hair past the spine) and over the boards, its two ends closed - under a page that rolls up out of the gutter and one
## that falls to a thin block (control: the block of a page lying flat stands through the page that rolls).
func _gutter() -> void:
	for pair: Vector2 in [Vector2(0.012, 0.047), Vector2(0.03, 0.03), Vector2(0.1, 0.2), Vector2(0.31, 0.02)]:
		var thick := pair.y
		var roll := BoundSection.roll_of(thick, BoundSection.crest_of(pair.x, pair.y))
		var m := _section().mesh(1.0, BoundSection.profile(roll, thick))
		var ends := {}
		var span := Vector2(INF, -INF)
		for v in (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			span = Vector2(minf(span.x, v.x), maxf(span.y, v.x))
			ends[snappedf(v.z, 0.001)] = true
		_ok(m.get_surface_count() == 2 and _over_leaf(m, 0, roll, thick) < -_section().under + 1e-4
			and _over_leaf(m, 1, roll, thick) < -_section().under + 1e-4,
			"a block %.3f thick beside one %.3f does not lie under its leaf by its margin (%.4f, its dark top and back %.4f)"
				% [thick, pair.x, _over_leaf(m, 0, roll, thick), _over_leaf(m, 1, roll, thick)])
		_ok(absf(span.x) < 1e-5 and span.y > 0.9 and ends.size() == 2,
			"a block %.3f thick does not reach from the spine to its fore-edge, closed at its two ends (%s, %s)"
				% [thick, str(span), str(ends.keys())])
	var rolled := BoundSection.roll_of(0.047, BoundSection.crest_of(0.012, 0.047))
	var flat := _section().mesh(1.0, BoundSection.profile(Vector4.ZERO, 0.047))
	_ok(_over_leaf(flat, 0, rolled, 0.047) > 0.01,
		"the control is wrong - the block of a page lying flat keeps under a page that rolls (%.4f)"
			% _over_leaf(flat, 0, rolled, 0.047))


## A page block's faces are flat and it casts through a caster cut fine ([method BoundBlock.caster]): every normal of its ends and
## fore-edge is an end's or lies across the page (none between the two, a corner shaded round), and what casts its shadow has the
## block's own bounds and no edge longer than a candle's shadow draws true on a desk ([constant ShadowCasters.MOST], a page as
## wide as its leaves are, [OpenLeaves]) - a thin block's and a thick one's. Control: the block as it is drawn has edges far
## longer.
func _block_casts() -> void:
	for pair: Vector2 in [Vector2(0.03, 0.03), Vector2(0.1, 0.2), Vector2(0.02, 0.31)]:
		var thick := pair.y
		var prof := BoundSection.profile(BoundSection.roll_of(thick, BoundSection.crest_of(pair.x, pair.y)), thick)
		var m := _section().mesh(1.0, prof)
		var flat := true
		var across := 0
		for nrm in (m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] as PackedVector3Array):
			flat = flat and (absf(nrm.z) > 0.999 or absf(nrm.z) < 1e-3)
			across += 1 if absf(nrm.z) < 1e-3 else 0
		_ok(flat and across > 0, "a block %.3f thick has a face shaded round a corner (%d normals across the page)"
			% [thick, across])
		var caster := _section().caster(1.0, prof)
		var box := caster.get_aabb()
		var want := m.get_aabb()
		_ok(_longest_edge(caster) * _leaf_width() <= ShadowCasters.MOST
			and box.position.distance_to(want.position) < 2e-3 and box.end.distance_to(want.end) < 2e-3,
			"a block %.3f thick casts by edges %.4f m long, or by another shape than its own (%s for %s)"
				% [thick, _longest_edge(caster) * _leaf_width(), str(box), str(want)])
		_ok(_longest_edge(m) * _leaf_width() > ShadowCasters.MOST * 4.0,
			"the control is wrong - the block as it is drawn has no long edge (%.4f m)" % (_longest_edge(m) * _leaf_width()))


## A bound book's page blocks, in section.
static func _section() -> BoundBlock:
	return BoundBlock.new({}, BoundBookPart.BLOCK.z, BoundBookPart.FLOOR_Y, LeafLeap.PAST_SPINE)


## The longest triangle edge of [param m] (its own units).
func _longest_edge(m: ArrayMesh) -> float:
	var f := MeshFaces.of(m)
	var most := 0.0
	for i in range(0, f.size() - 2, 3):
		most = maxf(most, maxf(f[i].distance_to(f[i + 1]), maxf(f[i + 1].distance_to(f[i + 2]), f[i + 2].distance_to(f[i]))))
	return most


## How far over its leaf the highest point of surface [param surface] of block [param m] stands (under it, below zero): the
## leaf rolled as [param roll] onto a block [param thick] thick, as it lies. Never
## under the boards.
func _over_leaf(m: ArrayMesh, surface: int, roll: Vector4, thick: float) -> float:
	var start := BoundBookPart.FLOOR_Y + thick - BoundSection.rise(roll)
	var worst := -INF
	for v in (m.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		var on := BoundSection.line(BoundSection.along(v.x + LeafLeap.PAST_SPINE, roll), roll)
		worst = maxf(worst, v.y - (start + on.y))
		if v.y < BoundBookPart.FLOOR_Y - 1e-5:
			return INF
	return worst


## A leaf's sheet keeps to its roll into the binding ([method BoundBookPart.leaf_cuts]): cut as it is, no stretch of it strays
## from the roll's line by as much as its block lies under it ([member BoundBlock.under]) - the pages of a chapter,
## of a thick book open at its middle and near its end, the thick side's and the thin's - so a page never shows its block
## through it. The control, a sheet cut in a few even strips, strays further.
func _leaf_cut() -> void:
	var cuts := BoundBookPart.leaf_cuts(1.0)
	var even := PackedFloat32Array()
	for i in 9:
		even.append(float(i) / 8.0)
	var worst := 0.0
	var control := 0.0
	for pair: Vector2 in [Vector2(0.012, 0.047), Vector2(0.03, 0.03), Vector2(0.17, 0.17), Vector2(0.1, 0.2),
		Vector2(0.31, 0.02)]:
		var crest := BoundSection.crest_of(pair.x, pair.y)
		for thick: float in [pair.x, pair.y]:
			worst = maxf(worst, _strays(cuts, BoundSection.roll_of(thick, crest)))
			control = maxf(control, _strays(even, BoundSection.roll_of(thick, crest)))
	_ok(cuts.size() > 8 and worst < _section().under * 0.5 and control > _section().under,
		"a leaf's sheet strays from its roll into the binding (%.5f of %.5f allowed over %d cuts), or the control holds nothing (%.5f)"
			% [worst, _section().under * 0.5, cuts.size(), control])


## How far a sheet cut at [param cuts] (page widths along it from the spine) strays from the line of a leaf rolled as [param
## roll]: the most any point of the line lies off the straight stretch between the two cuts round it.
static func _strays(cuts: PackedFloat32Array, roll: Vector4) -> float:
	var worst := 0.0
	for c in cuts.size() - 1:
		var a := BoundSection.line(cuts[c], roll)
		var b := BoundSection.line(cuts[c + 1], roll)
		for k in range(1, 12):
			var p := BoundSection.line(lerpf(cuts[c], cuts[c + 1], float(k) / 12.0), roll)
			worst = maxf(worst, absf((b - a).cross(p - a)) / maxf(a.distance_to(b), 1e-9))
	return worst


## A scene whose words would outrun its spread at the book's size is set smaller and kept on its own spread, never spilling onto
## a spread with nothing standing (its words set below the book's size, as only words that would outrun their spread are).
func _long_scene() -> void:
	var long := ""
	for i in 15:
		long += "The long scene goes on and on with words enough to run past one spread. "
	var doc := "<!-- popup: a lighthouse -->\n\nA short first scene.\n\n<!-- popup: a fishing boat -->\n\n%s" % long
	var lay := SpreadLayout.new(Data.read("spreads", "popup"))
	lay.build(doc, func(_k: String) -> Vector2: return Vector2.ZERO)
	var fs := {}
	var last_spread := -1
	for w: Variant in lay.words:
		last_spread = maxi(last_spread, int(w["page"]) / 2)
		fs[int(w["fs"])] = true
	_ok(lay.spreads() == 2 and last_spread == 1 and fs.keys().any(func(f: int) -> bool: return f < int(Data.read("spreads", "popup")["size"]))
		and fs.keys().all(func(f: int) -> bool: return f >= int(Data.read("spreads", "popup")["least"])),
		"a long scene spills past its own spread or is not set smaller (%d spreads, sizes %s)" % [lay.spreads(), str(fs.keys())])
	# ...and with its citations footnoted, whose notes take the pages' foot that one measured column never shows
	var cited := ""
	for i in 11:
		cited += "The long scene goes on and on with words enough to run past one spread (Plutarch, %d). " % (1900 + i)
	var noted := SpreadLayout.new(Data.read("spreads", "popup"))
	noted.citations = {"citations": "footnotes", "citation_marks": "numbers", "references": "hidden"}
	noted.build("<!-- popup: a lighthouse -->\n\nA short first scene.\n\n<!-- popup: a fishing boat -->\n\n%s" % cited,
		func(_k: String) -> Vector2: return Vector2.ZERO)
	var noted_last := -1
	for w: Variant in noted.words:
		noted_last = maxi(noted_last, int(w["page"]) / 2)
	_ok(noted.spreads() == 2 and noted_last == 1,
		"a long scene with footnotes spills past its own spread (%d spreads, its words to spread %d)" % [noted.spreads(),
			noted_last])

func _crease() -> void:
	var left := Vector3(-1.0, 0.0, 0.0)
	var open := Creased.crease(left, Vector3(1.0, 0.0, 0.0), made.cards.fold)
	_ok(open.distance_to(Vector3.UP) < 1e-4, "open flat, a piece does not stand upright: %s" % str(open))
	var s := sin(deg_to_rad(made.cards.fold))
	var k := cos(deg_to_rad(made.cards.fold))
	var last_lean := -1.0
	var rigid := true
	var leaning := true
	for i in range(1, 18):
		var a := PI * float(i) / 18.0
		var right := Vector3(cos(a), sin(a), 0.0)
		var c := Creased.crease(left, right, made.cards.fold)
		if c == Vector3.ZERO:
			continue
		if absf(c.dot(left * s - Vector3(0.0, 0.0, k))) > 1e-4 or absf(c.dot(right * s - Vector3(0.0, 0.0, k))) > 1e-4:
			rigid = false
		var lean := c.angle_to(Vector3.UP)
		if lean < last_lean - 1e-4 or c.z < -1e-4:
			leaning = false
		last_lean = lean
	_ok(rigid, "a crease is not square to its feet at every opening: the card would stretch")
	_ok(leaning, "as the leaf rises, the pieces do not lean steadily forward (their ridges toward the reader)")
	_ok(Creased.crease(left, Vector3(-1.0, 0.001, 0.0), made.cards.fold) == Vector3.ZERO,
		"a closed spread still stands its pieces")
	# control: feet square to the spine never rise (the crease runs along the spine)
	var square := Creased.crease(left, Vector3(cos(0.3), sin(0.3), 0.0), 90.0)
	_ok(square == Vector3.ZERO or absf(square.z) > 0.99,
		"control: feet square to the spine rise, so the fold angle holds nothing")


## A V's ridge comes toward the reader; a box's front faces the reader; every piece, at any height asked, stands inside the
## page and off the words and folds flat inside the page.
func _footprints() -> void:
	var words_z := made.cards.front
	var v := made.cards.stood(made.cards.one.merged({"z": 0.0, "height": 0.3}), 1.0)
	var feet: PackedVector2Array = v.feet
	_ok(feet.size() == 3 and feet[1].is_equal_approx(Vector2.ZERO) and feet[0].y < 0.0 and feet[2].y < 0.0
		and feet[0].x < 0.0 and feet[2].x > 0.0, "a V's ridge is not toward the reader: %s" % str(feet))
	var box := made.cards.stood({"z": 0.0, "height": 0.3, "folds": [0.25, 0.75], "turns": [-80.0, 0.0, 80.0], "at": 1}, 2.0,
		)
	var bf: PackedVector2Array = box.feet
	_ok(bf.size() == 4 and absf(bf[1].y - bf[2].y) < 1e-4 and bf[0].y < bf[1].y and bf[3].y < bf[2].y,
		"a box's front does not face the reader, its sides running back: %s" % str(bf))
	var s := sin(deg_to_rad(made.cards.fold))
	var k := cos(deg_to_rad(made.cards.fold))
	var shapes := [made.cards.one, {"folds": [0.25, 0.75], "turns": [-80.0, 0.0, 80.0], "at": 1},
		{"folds": [0.2, 0.4, 0.6, 0.8], "turns": [30.0, -30.0, 30.0, -30.0, 30.0], "at": 2},
			{"folds": [0.5], "turns": [-6.0, 6.0], "at": 1}]
	var bad := 0
	for shape: Variant in shapes:
		for z: Variant in [-0.4, -0.1, 0.12]:
			var fp := made.cards.stood((shape as Dictionary).merged({"z": z, "height": 5.0}), 1.6)
			var h := fp.height
			for p in fp.feet:
				if absf(p.x) > made.cards.reach + 1e-4 or p.y < made.cards.back - 1e-4 or p.y > words_z + 1e-4 \
						or absf(p.x) + h * k > made.cards.shut.x + 1e-4 or p.y + h * s > made.cards.shut.y + 1e-4:
					bad += 1
	_ok(bad == 0, "%d feet of pieces asked too tall stand outside the page, on the words, or fold out past the page" % bad)
	# every default slot stands its V whole, in front of the scenery
	for n in range(1, 4):
		for i in n:
			var sl := made.cards.place(i, n, 1.0)
			var fp := made.cards.stood(made.cards.one.merged(sl), 1.0)
			_ok(is_equal_approx(fp.height, float(sl["height"])) and fp.feet[0].y
				> float(made.cards.scenery["z"]),
				"slot %s of %d does not stand whole in front of the scenery (%.3f)" % [str(sl), n, fp.height])


func _rests() -> void:
	var said := FormatWalk.new("popup", Callable()).spoken(DOC, "The Paper Town")
	var body := String(said["body"])
	_ok(String(said["title"]).is_empty() and not body.begins_with("The Paper Town"), "the book's title is read aloud")
	var rx := RegEx.create_from_string("<!--\\s*hesitation:\\s*([0-9.]+)\\s*-->\\s*(\\S+)")
	var got: Array = []
	for m in rx.search_all(body):
		got.append([float(m.get_string(1)), m.get_string(2)])
	var turn := BookOpensPart.told("popup", "turn")
	_ok(got.size() == 3 and got[0][1] == "The" and is_equal_approx(float(got[0][0]), OpensShuts.new().rest())
		and is_equal_approx(float(got[1][0]), float(turn["rest"])) and is_equal_approx(float(got[2][0]), float(turn["rest"])),
		"the voice does not rest where each scene opens, longest before the first word: %s" % str(got))
	_ok(not body.contains("Leavitt") and not body.contains("References"), "the sources or a citation are read aloud")


## The cover opens smoothly from its start; the book closes in the outro hold, never before the last word, shut before the show
## fades out, its sound with it.
func _timing() -> void:
	var cover := OpensShuts.new()
	_ok(OpensShuts.eased(9.0, 10.0, 4.0) == 0.0 and OpensShuts.eased(14.5, 10.0, 4.0) == 1.0
		and absf(OpensShuts.eased(12.0, 10.0, 4.0) - 0.5) < 1e-6, "the cover does not open over its time")
	var length := 240.0
	var long_start := cover.shuts_at(length, 220.0, 9.0)
	_ok(is_equal_approx(long_start, length - 9.0)
		and is_equal_approx(cover.shuts_in(length, long_start), cover.closing),
		"a long outro does not begin with the book closing, over its whole time (%.1f, %.1f s)"
			% [long_start, cover.shuts_in(length, long_start)])
	_ok(cover.shuts_at(length, 236.0, 9.0) >= 236.0, "the cover closes before the last word has been said")
	# an outro too short for the whole close: sooner where the words allow, else quicker - shut before the show fades out
	_ok(is_equal_approx(cover.shuts_at(length, 220.0, 5.0), length - ShowFeed.END_FADE - cover.shut_hold
		- cover.closing),
		"a short outro's close does not start early enough to be whole before the fade")
	var late := cover.shuts_at(length, length - 6.0, 6.0)
	var took := cover.shuts_in(length, late)
	_ok(late >= length - 6.0 and took < cover.closing and took >= cover.closing_least
		and late + took <= length - ShowFeed.END_FADE + 1e-4,
		"words to the outro's start: the book is not shut before the show fades out (from %.1f over %.1f s of %.0f)"
			% [late, took, length])
	_ok(is_equal_approx(ShowFeed.end_gain(3.0, 6.0), 1.0) and is_zero_approx(ShowFeed.end_gain(0.0, 6.0))
		and ShowFeed.end_gain(1.2, 6.0) > 0.4 and ShowFeed.end_gain(1.2, 6.0) < 0.6
			and is_equal_approx(ShowFeed.end_gain(0.0, 0.0), 1.0),
		"the show's sound does not go out over its last seconds (control: with no outro hold it is whole)")
	_ok(is_equal_approx(cover.rest(), cover.opening + cover.ready),
		"the voice does not rest past the intro exactly as long as the cover takes to open and settle")
	_turns()


## A leaf's turn is the book's own: as long as its rows say, each turn straying its share of that either way by the session's
## seed - the same in the same session, some quicker than others - and the pop-up's longest fits in the voice's rest for it with
## the camera's pull-out before and the scene stood after (control: a book told no straying turns every leaf alike).
func _turns() -> void:
	var rows := {}
	for p: Variant in (JSON.parse_string(FileAccess.get_file_as_string("res://data/formats/popup.json")) as Dictionary)["parts"]:
		if String((p as Dictionary).get("part", "")) == "bound_book":
			rows = (p as Dictionary).get("settings", {})
	var secs := float(rows.get("turn_secs", 0.0))
	var varies := float(rows.get("turn_varies", 0.0))
	_ok(secs > BookKit.TURN_TIME * 1.3 and varies > 0.1, "a pop-up's leaves turn as a novel's do: %.2f s, straying %.2f"
		% [secs, varies])
	var least := INF
	var most := 0.0
	for spread in 40:
		var t := LeafTurns.secs_of(secs, varies, 7, spread)
		least = minf(least, t)
		most = maxf(most, t)
	_ok(least >= secs * (1.0 - varies) - 1e-4 and most <= secs * (1.0 + varies) + 1e-4 and most - least > secs * varies,
		"a book's turns do not stray within their share, some quicker than others: %.2f to %.2f s" % [least, most])
	_ok(is_equal_approx(LeafTurns.secs_of(secs, varies, 7, 3), LeafTurns.secs_of(secs, varies, 7, 3))
		and not is_equal_approx(LeafTurns.secs_of(secs, varies, 7, 3), LeafTurns.secs_of(secs, varies, 8, 3)),
		"a leaf does not turn the same in the same session, or turns the same in every session")
	_ok(is_equal_approx(LeafTurns.secs_of(secs, 0.0, 7, 3), secs)
		and is_equal_approx(LeafTurns.secs_of(secs, 0.0, 7, 4), secs), "control: told no straying, a book's turns stray")
	var turn := BookOpensPart.told("popup", "turn")
	_ok(secs * (1.0 + varies) + float(turn["settled"]) <= float(turn["early"]) + 1e-4
		and float(turn["early"]) + float(turn["out"]) <= float(turn["rest"]) + 1e-4,
		"the longest leaf does not turn inside the voice's rest for it, the camera out before and the scene stood after: %.2f s"
			% [secs * (1.0 + varies)] + " and %.2f in %.2f of %.2f" % [float(turn["settled"]), float(turn["early"]),
				float(turn["rest"])])


func _guide() -> void:
	var asked := Format.pictures_of("popup", DOC)
	var placements: Array = []
	for im: Variant in asked:
		placements.append(String((im as Dictionary)["placement"]))
	_ok(placements.count("spread") == 1 and placements.count("popup") == 6 and placements.count("cover") == 1
		and placements.count("floor") == 1 and placements.count("brief") == 0,
		"the pop-up book does not ask for its scenery, floor, cover and pop-ups, or paints a brief: %s" % str(placements))
	_ok(Illustrations.placement_guide(Illustrations.SPREAD).contains("middle third"), "the scenery is not kept off its fold")
	_ok(Illustrations.placement_guide(Illustrations.FLOOR).contains("ABOVE"), "a floor is not asked for from above")
	var cg := Illustrations.placement_guide(Illustrations.COVER)
	_ok(cg.contains("PLAIN") and cg.contains("space all round") and cg.contains("whole"),
		"a cover is not asked for as one subject with space round it on a plain ground, to sit whole between its title and author")
	var g := Illustrations.placement_guide(Illustrations.POPUP)
	_ok(g.contains("MAGENTA") and g.contains("cut") and g.contains("EYE LEVEL"),
		"a pop-up is not asked for at eye level on a flat magenta ground")


## Who paints, for a book no picture is painted for: what it is asked, and how each stands.
class Painter extends RefCounted:
	var painted := []
	var states := {}
	var redone := []

	func status(key: String) -> String:
		return String(states.get(key, "missing"))

	func generate(im: Dictionary) -> String:
		painted.append(im)
		states[String(im["key"])] = "queued"
		return ""

	func refine(im: Dictionary, ask: String) -> String:
		redone.append([String(im["key"]), ask])
		return ""

	func error_of(_key: String) -> String:
		return "no paint"


func _engineer() -> void:
	var painter := Painter.new()
	var painted := painter.painted
	var states := painter.states
	var redone := painter.redone
	var tools := DraftTools.of("popup", "", {"body": func() -> String: return DOC, "painter": painter, "live": Callable()})
	var listed := LayeredDesign.told("popup", tools.kept, DOC, painter)
	_ok(listed.contains("SCENE 0") and listed.contains("Brief: a bridge over a river") and listed.contains("Layers: none yet.")
		and listed.contains("The script's own picture (cut-out): \"a lighthouse\"")
			and listed.contains("(floor): \"cobblestones\""),
		"the engineer is not told every scene's words, brief and pictures: %s" % listed.left(500))
	var v := made.cards.one
	var said: Dictionary = await tools.call_tool("stand",
		{"scene": 2, "back": {"picture": "a river and hills", "aspect": 2.4}, "scale": 0.25,
		"sizes": {"Bridge": 40.0, "bird": 1.0},
		"pieces": [v.merged({"picture": "a stone bridge", "z": -0.1, "kind": "bridge"}),
			v.merged({"picture": "a heron", "z": 0.12, "kind": "bird"})]})
	var placed: Array = painted.map(func(im: Dictionary) -> String: return String(im["placement"]))
	_ok(painted.size() == 3 and placed == ["spread", "popup", "popup"] and String(said.get("text", "")).contains("being painted")
		and String(said.get("text", "")).contains("whole spread made") and is_equal_approx(LayeredDesign.size_of(tools.kept,
			{"kind": "bridge"}), 40.0) and LayeredDesign.told("popup", tools.kept, DOC, painter).contains("\"bridge\":40"),
		"standing new layers does not paint each as what it is, keep the book's sizes, or say the spread was made smaller: %s %s"
			% [str(placed), str(said)])
	var pics := made.pictures_of(tools.kept)
	_ok(pics.size() == 3 and LayeredDesign.layered(LayeredDesign.scene_of(tools.kept, 2))
		and not LayeredDesign.layered(LayeredDesign.scene_of(tools.kept, 0))
		and String(pics[1]["key"]) == LayeredDesign.key_of("piece", "a stone bridge"),
			"the design's layers are not its own pictures: %s" % str(pics))
	painted.clear()
	await tools.call_tool("stand", {"scene": 2, "pieces": [v.merged({"picture": "a stone bridge", "z": -0.1, "kind": "bridge"})]})
	_ok(painted.is_empty(), "a picture already asked for is painted again: %s" % str(painted))
	var over := []
	for k in made.most + 1:
		over.append({"picture": "a stone %d" % k})
	_ok((await tools.call_tool("stand", {"scene": 2, "pieces": over})).has("error"), "a spread stands more cut-outs than it may")
	_ok((await tools.call_tool("stand", {"scene": 9})).has("error"), "a scene that is not there is stood")
	_ok((await tools.call_tool("refine", {"scene": 2, "layer": "0", "ask": "seen straight on"})).has("error"),
		"a layer not painted yet is refined")
	states[LayeredDesign.key_of("piece", "a stone bridge")] = "ready"
	var r: Dictionary = await tools.call_tool("refine", {"scene": 2, "layer": "0", "ask": "seen straight on"})
	_ok(not r.has("error") and redone.size() == 1 and String(redone[0][1]) == "seen straight on",
		"a painted layer is not refined with its ask: %s" % str(r))
	_ok(made.cards.place(4, 5, 1.0)["z"] > made.cards.place(0, 5, 1.0)["z"] and float(made.cards.place(4, 5, 1.0)["height"])
		< float(made.cards.place(0, 5, 1.0)["height"]),
		"five cut-outs do not stand back to front, the nearest smallest")
	Rules.clear()
	var vars := {"title": "The Paper Town", "scenes": LayeredDesign.told("popup", tools.kept, DOC, painter),
		"cover": LayeredDesign.cover_told("popup", tools.kept, DOC, painter),
		"most": made.most, "fold": 72, "words_z": "0.16", "style": "carved prints"}
	var sys := Rules.say("popup/engineer.system", vars)
	var ask := Rules.say("popup/engineer.prompt", vars)
	_ok(Rules.missing.is_empty() and not sys.contains("{{") and not ask.contains("{{") and ask.contains("Brief: a bridge")
		and sys.contains("carved prints"),
		"the engineer's prompt does not render whole: %s" % str(Rules.missing))


## Things keep their true sizes to each other ([method StoodFolds.together], [method LayeredDesign.asked_height]): on a spread
## of people, a house and a dog, two people at one depth stand the same height - one of them a wide row whose picture would not
## stand whole at its size, so the whole spread shrinks with it - a dog never outstands a person nor a person a house there, and a
## person farther back stands smaller. The control, which must fail: each cut-out made smaller on its own to fit, as the book
## once stood them, leaves the wide row shorter than the other person. A design written before sizes keeps its shape
## ([method LayeredDesign.migrated]): each cut-out stands as tall as it did, and the migration changes nothing a second time.
func _proportions() -> void:
	var design := {"sizes": {"person": 1.8, "house": 6.0, "dog": 0.6}}
	var entry := {"scale": 0.3}
	var pieces: Array = [made.cards.one.merged({"kind": "person", "z": -0.2, "x": -0.5}),
		made.cards.one.merged({"kind": "person", "z": -0.2, "x": 0.4}),
		made.cards.one.merged({"kind": "house", "z": -0.2, "x": 0.0}),
		made.cards.one.merged({"kind": "dog", "z": -0.2, "x": 0.7}),
		made.cards.one.merged({"kind": "person", "z": -0.55, "x": -0.3})]
	var aspects := PackedFloat32Array([0.4, 3.2, 1.2, 1.5, 0.4])
	var asks := PackedFloat32Array()
	for pc: Variant in pieces:
		asks.append(made.asked_height(design, entry, pc))
	var h := made.cards.together(pieces, asks, aspects)
	_ok(absf(h[0] - h[1]) < 1e-5 and h[3] < h[0] and h[0] < h[2] and h[4] < h[0] and h[1] < asks[1],
		"cut-outs do not keep their true sizes to each other (people %.3f and %.3f, a house %.3f, a dog %.3f, a person farther %.3f)"
			% [h[0], h[1], h[2], h[3], h[4]])
	# the control: each made smaller on its own, the wide row of people shorter than the other person
	var alone := []
	for i in pieces.size():
		alone.append(made.cards.stood((pieces[i] as Dictionary).merged({"height": asks[i]}), aspects[i]).height)
	_ok(float(alone[1]) < float(alone[0]) - 0.01,
		"control: each cut-out shrunk on its own keeps two people alike, so the check holds nothing (%s)" % str(alone))
	# a design of heights read as one of sizes stands as it stood
	var old := {"spreads": [{"pieces": [made.cards.one.merged({"picture": "a man", "z": -0.3, "height": 0.44}),
		made.cards.one.merged({"picture": "a jar", "z": 0.1, "height": 9.0})]}]}
	var now := made.migrated(old)
	var e: Dictionary = now["spreads"][0]
	var stood_then: Array = []
	var stood_now: Array = []
	for i in 2:
		stood_then.append(made.cards.stood(old["spreads"][0]["pieces"][i], made.shape).height)
		stood_now.append(made.asked_height(now, e, e["pieces"][i]))
	_ok(absf(float(stood_then[0]) - float(stood_now[0])) < 1e-3 and absf(float(stood_then[1]) - float(stood_now[1])) < 1e-3
		and not (e["pieces"][0] as Dictionary).has("height") and (old["spreads"][0]["pieces"][0] as Dictionary).has("height")
		and made.migrated(now) == now,
		"a design of heights does not keep its shape read as one of sizes, or is changed in place: %s, %s" % [str(stood_then),
			str(stood_now)])


static func _face(board: Transform3D, at: Vector2, size: Vector2) -> OpenMake.Face:
	var out := OpenMake.Face.new()
	out.xf = board * Transform3D(Basis.IDENTITY, Vector3(at.x, at.y, 0.0))
	out.size = size
	return out


## Where a book's painted cover lies on [param board].
static func _room(board: Transform3D, size: Vector2, faces: Dictionary, margin: float) -> Mounted.Room:
	return Mounted.room_on(board, size, faces, BoundBookPart.PICTURE, BoundBookPart.WORDS, margin)


## The painted cover's plate ([method Mounted.room_on], [method Mounted.plan]): on a board lettered with a
## title above and an author below, the plate is a square between them inside the margin, never under either; on a make with a
## `cover` face it is that face; where the lettering leaves it no room it is the whole board inside the margin. For every shape of
## picture, subject, size and place asked the picture is drawn whole (its shape kept) on its plate; a subject on a plain ground
## takes at most its share of the plate, and a picture painted to its edges fills it one way. A picture is read for its ground
## ([Mounted.Seen]): a tall subject on a plain ground is plain, its subject found narrower than the picture; a scene
## painted to its edges is not plain. The control: a plate over the whole board lies under the title and the author.
func _cover() -> void:
	var fields := {}
	for k: Variant in ["cover_margin", "cover_most"]:
		fields[k] = float(FormatPart.default_of("bound_book", k))
	_ok(float(fields["cover_margin"]) > 0.0 and float(fields["cover_most"]) < 1.0,
		"the cover's settings are not rows of the bound book: %s" % str(fields))
	# the plate's room on a board 1 wide and 1.5 tall, lettered above and below
	var board := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)), Vector3(-0.5, 0.2, 0.0))
	var wide := Vector2(1.0, 1.5)
	var on := func(y: float, tall: float) -> OpenMake.Face: return _face(board, Vector2(0.0, y), Vector2(0.8, tall))
	var faces := {"title": on.call(0.5, 0.3), "author": on.call(-0.6, 0.15)}
	var margin := float(fields["cover_margin"])
	var room := _room(board, wide, faces, margin)
	var at := (board.affine_inverse() * room.xf.origin).y
	var half := room.size.y * 0.5
	_ok(at + half <= 0.35 - margin + 1e-5 and at - half >= -0.525 + margin - 1e-5 and half > 0.2
		and absf(room.size.x - room.size.y) < 1e-5,
		"a cover's plate is not a square between its title and its author: %.3f to %.3f, %s"
			% [at - half, at + half, room.size])
	# ...never a band wider than it is tall, however little the lettering leaves it
	var low := _room(board, wide, {"title": on.call(0.3, 0.5), "author": on.call(-0.5, 0.2)},
		margin)
	_ok(low.size.x <= low.size.y + 1e-5 and low.size.y < 0.45,
		"a low room between a title and an author is a band wider than it is tall: %s" % str(low.size))
	# the control: over the whole board it lies under both
	var whole_board := _room(board, wide, {}, 0.0)
	_ok(absf(whole_board.size.y - 1.5) < 1e-5 and whole_board.size.y * 0.5 > 0.35,
		"control: a plate over the whole board does not reach under the title, so the check holds nothing")
	faces["cover"] = _face(board, Vector2(0.1, -0.1), Vector2(0.4, 0.4))
	var own := _room(board, wide, faces, margin)
	_ok(own.size.is_equal_approx(Vector2(0.4, 0.4))
		and own.xf.origin.is_equal_approx(board * Vector3(0.1, -0.1, 0.0)),
		"a make with a cover face does not show its picture there: %s" % str(own))
	var crowded := _room(board, wide, {"title": on.call(0.2, 0.9), "author": on.call(-0.4, 0.6)},
		margin)
	_ok(absf(crowded.size.y - (1.5 - 2.0 * margin)) < 1e-5,
		"lettering that leaves a plate no room does not leave it the board: %s" % str(crowded.size))
	# the picture on its plate
	var whole := Mounted.Seen.new()
	var small := Mounted.Seen.new()
	small.plain = true
	small.subject = Rect2(0.3, 0.25, 0.4, 0.5)
	var most := float(fields["cover_most"])
	var bad := PackedStringArray()
	var cases := 0
	for size: Variant in [Vector2(1100, 1500), Vector2(1100, 700), Vector2(1100, 1100)]:
		for shape: Variant in [Vector2(1024, 1536), Vector2(1536, 1024), Vector2(1024, 1024), Vector2(400, 2000),
			Vector2(2400, 300)]:
			for seen: Variant in [whole, small]:
				for scale: Variant in [1.0, 0.6, 0.1, 3.0]:
					for shift: Variant in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, 1), Vector2(5, -5)]:
						var p := Mounted.plan(size, shape, seen, most, scale, shift)
						cases += 1
						var why := _cover_wrong(p, size, shape)
						if not why.is_empty() and bad.size() < 4:
							bad.append("%s %s at %s: %s" % [str(shape), str(scale), str(shift), why])
	_ok(bad.is_empty(), "a cover's picture leaves its plate or loses its shape (%d cases): %s" % [cases, "; ".join(bad)])
	var plate := Vector2(1100, 1500)
	var tall := Mounted.plan(plate, Vector2(1024, 1536), whole, most, 1.0, Vector2.ZERO)
	_ok(absf(tall.size.x - plate.x) < 0.5 or absf(tall.size.y - plate.y) < 0.5,
		"a picture painted to its edges does not fill its plate one way: %s on %s" % [tall, plate])
	var free := Mounted.plan(plate, Vector2(1024, 1536), small, most, 1.0, Vector2.ZERO)
	var subject := free.size * small.subject.size
	_ok(subject.x <= plate.x * most + 0.5 and subject.y <= plate.y * most + 0.5
		and absf(free.get_center().x - plate.x * 0.5) < 0.5,
		"a subject on a plain ground does not stand centered inside its share of the plate: %s on %s" % [free, plate])
	# the control: a picture stretched over its plate is found to have lost its shape
	_ok(_cover_wrong(Rect2(Vector2.ZERO, plate), plate, Vector2(2400, 300)).contains("not whole"),
		"control: a picture stretched over its plate is not found, so the check holds nothing")
	# a picture read for its ground
	var feather := Image.create(256, 384, false, Image.FORMAT_RGB8)
	feather.fill(Color(0.92, 0.88, 0.8))
	feather.fill_rect(Rect2i(110, 8, 36, 368), Color(0.25, 0.3, 0.45))
	var got := Mounted.Seen.of(feather)
	_ok(got.plain and absf(got.ground.r - 0.92) < 0.02 and got.subject.size.x < 0.3 and got.subject.size.y > 0.9,
		"a tall subject on a plain ground is not read so: plain %s, ground %s, subject %s" % [got.plain, got.ground, got.subject])
	var scene := Image.create(256, 384, false, Image.FORMAT_RGB8)
	for y in 384:
		scene.fill_rect(Rect2i(0, y, 256, 1), Color(0.2, 0.3 + 0.5 * float(y) / 384.0, 0.7 - 0.5 * float(y) / 384.0))
	scene.fill_rect(Rect2i(0, 250, 128, 134), Color(0.2, 0.45, 0.2))
	_ok(not Mounted.Seen.of(scene).plain, "a scene painted to its edges is read as a plain ground")


## What is wrong with a picture [param shape] standing at [param pic] on a plate [param room]: "" where nothing is.
static func _cover_wrong(pic: Rect2, room: Vector2, shape: Vector2) -> String:
	var out := PackedStringArray()
	if pic.size.x <= 0.0 or pic.size.y <= 0.0:
		out.append("not drawn")
	elif absf(pic.size.x / pic.size.y - shape.x / shape.y) > 0.01 * shape.x / shape.y:
		out.append("not whole (its shape changed)")
	if not Rect2(Vector2.ZERO, room).grow(0.5).encloses(pic):
		out.append("leaves its plate")
	return ", ".join(out)


## The engineer's cover: told its title, author and picture; `cover` sets the picture's size and place in its room (kept to
## them, said when asked past them), asks a new picture painted as a cover, repaints it only once painted; the design keeps it
## and lists its picture; `look_cover` and `cover` are its tools; its rules render whole and begin its rounds with the cover.
func _cover_tools() -> void:
	var painter := Painter.new()
	var painted := painter.painted
	var states := painter.states
	var redone := painter.redone
	var tools := DraftTools.of("popup", "", {"body": func() -> String: return DOC, "painter": painter, "live": Callable()})
	var told := LayeredDesign.cover_told("popup", tools.kept, DOC, painter)
	_ok(told.contains("Title: none") and told.contains("\"a paper town on a hill\"") and told.contains("the script's")
		and told.contains("1.00 of the largest"), "the engineer is not told the cover as it stands: %s" % told)
	var said: Dictionary = await tools.call_tool("cover", {"scale": 0.05, "x": 0.5, "y": -2.0})
	var c := LayeredDesign.cover_of(tools.kept)
	_ok(is_equal_approx(float(c["scale"]), BoundBookPart.COVER_LEAST) and is_equal_approx(float(c["x"]), 0.5)
		and is_equal_approx(float(c["y"]), -1.0) and String(said.get("text", "")).contains("kept to it")
		and String(said.get("text", "")).contains("x 0.50"),
		"the cover's picture is not kept to its room, or the engineer not told: %s %s" % [str(c), str(said)])
	_ok(painted.is_empty(), "setting the cover's place paints a picture")
	_ok((await tools.call_tool("cover", {"ask": "warmer"})).has("error"), "a cover not painted yet is painted again")
	await tools.call_tool("cover", {"picture": "one quill on a plain ground"})
	var ck := LayeredDesign.cover_key(LayeredDesign.cover_of(tools.kept))
	_ok(painted.size() == 1 and String(painted[0]["placement"]) == Illustrations.COVER and String(painted[0]["key"]) == ck
		and LayeredDesign.cover_told("popup", tools.kept, DOC, painter).contains("the cover's own")
			and is_equal_approx(float(LayeredDesign.cover_of(tools.kept)["scale"]),
			BoundBookPart.COVER_LEAST),
		"a new cover picture is not painted as a cover, or the place set before is lost: %s" % str(painted))
	var pics := made.pictures_of(tools.kept)
	_ok(not pics.is_empty() and String(pics[0]["layer"]) == "cover" and String(pics[0]["key"]) == ck,
		"the design does not list the cover's own picture: %s" % str(pics))
	states[ck] = "ready"
	var r: Dictionary = await tools.call_tool("cover", {"ask": "the quill smaller in its picture"})
	_ok(not r.has("error") and redone.size() == 1 and String(redone[0][0]) == ck,
		"a painted cover is not painted again with its ask: %s" % str(r))
	var names: Array = tools.list_tools().map(func(d: Dictionary) -> String: return String(d["name"]))
	_ok(names.has("look_cover") and names.has("cover") and names.has("look"),
		"the engineer has no tools for the cover: %s" % str(names))
	var cover_row: Dictionary = tools.list_tools().filter(func(d: Dictionary) -> bool: return d["name"] == "cover")[0]
	_ok(String(cover_row["description"]).contains("%s to 1" % str(BoundBookPart.COVER_LEAST)),
		"the cover tool does not say how small its picture may be: %s" % String(cover_row["description"]))
	Rules.clear()
	var vars := {"title": "The Paper Town", "scenes": LayeredDesign.told("popup", tools.kept, DOC, painter),
		"cover": LayeredDesign.cover_told("popup", tools.kept, DOC, painter),
		"most": made.most, "fold": 72, "words_z": "0.16", "style": "carved prints"}
	var sys := Rules.say("popup/engineer.system", vars)
	var ask := Rules.say("popup/engineer.prompt", vars)
	_ok(Rules.missing.is_empty() and not ask.contains("{{") and ask.contains("one quill on a plain ground")
		and sys.contains("THE COVER") and sys.contains("`look_cover`") and sys.contains("never under the lettering")
		and sys.find("Begin with the cover") < sys.find("Then the scenes"),
		"the engineer is not told what a good cover is, or to begin with it: %s" % str(Rules.missing))


## A page fitted to each frame binds on the side it should and lies inside; the camera's page over a spread's reading and turn.
func _reading_camera() -> void:
	var z := BookKit.PAGE_H * 0.5
	var page := PackedVector3Array([Vector3(-1.0, 0.0, -z), Vector3(0.0, 0.0, -z), Vector3(-1.0, 0.0, z), Vector3(0.0, 0.0, z),
		Vector3(-1.0, 0.5, -0.4), Vector3(0.0, 0.5, -0.4)])
	var tall := Cameras.lens(20.0, 9.0 / 16.0)
	var wide := Cameras.lens(20.0, 16.0 / 9.0)
	var in_tall := _seen_as(page, FlatShot.fit(page, 50.0, tall, 0.94), 50.0, tall)
	var in_wide := _seen_as(page, FlatShot.fit(page, 50.0, wide, 0.94), 50.0, wide)
	_ok(absf(in_tall.x - 0.94) < 0.01 and in_tall.y <= 0.95, "a page in a portrait frame does not fill its width (%s)" % in_tall)
	_ok(absf(in_wide.y - 0.94) < 0.01 and in_wide.x <= 0.95, "a page in a landscape frame does not fill its height (%s)"
		% in_wide)
	var crossed := _seen_as(page, FlatShot.fit(page, 50.0, tall, 0.94), 50.0, wide)
	_ok(crossed.y > 1.0, "control: a page's portrait look holds it in a landscape frame too, so the fit holds nothing (%s)"
		% crossed)
	# a spread read from 10 s, its right page from 20 s, its leaf lifting at 30 s; looking 1 s ahead, out 3 s before the lift
	var at := func(now: float, lift := 30.0, out := 3.0) -> int:
		return CloseSpell.new().half_at(now, 10.0, 20.0, lift, 9.0, 1.0, out)
	_ok(at.call(8.5) == -1 and at.call(15.0) == 0 and at.call(19.5) == 1 and at.call(26.9) == 1 and at.call(27.1) == -1
		and at.call(30.8) == -1, "the reading camera is not on the spread, then the left page, the right and the spread again: %s"
			% [[at.call(8.5), at.call(15.0), at.call(19.5), at.call(26.9), at.call(27.1), at.call(30.8)]])
	_ok(CloseSpell.new().half_at(15.0, 10.0, 20.0, 30.0, INF, 1.0, 3.0) == -1,
		"the reading camera comes close while the leaf turns")
	_ok(at.call(11.0, 15.0) == -1, "a scene too short to come close for is not seen whole")
	_ok(at.call(29.9, 30.0, 0.0) == 1, "control: a camera given no time to pull out is not close as the leaf lifts")
	# a tall scene eases the pitch: none at or under its height, 30 degrees a unit past it, never under the least
	var over := LookOver.new({"tall_from": 0.5, "tall_ease": 30.0, "least_pitch": 32.0})
	var eased := [over.eased(50.0, 0.5), over.eased(50.0, 0.8),
		over.eased(50.0, 1.5), over.eased(28.0, 1.5)]
	_ok(is_equal_approx(eased[0], 50.0) and is_equal_approx(eased[1], 41.0) and is_equal_approx(eased[2], 32.0)
		and is_equal_approx(eased[3], 28.0), "a tall scene does not ease the pitch as far as it stands past its height: %s"
			% str(eased))
	# a panel's top edge over the spine is cut at it for each page's look; one over the other page gives none
	var cut := PackedVector3Array()
	LookOver.cut_to(Vector3(-0.4, 0.9, -0.6), Vector3(0.6, 0.9, -0.5), -1.0, 0.0, cut)
	var none := PackedVector3Array()
	LookOver.cut_to(Vector3(0.2, 0.9, -0.6), Vector3(0.6, 0.9, -0.5), -1.0, 0.0, none)
	_ok(cut.size() == 2 and cut[0].is_equal_approx(Vector3(-0.4, 0.9, -0.6)) and cut[1].is_equal_approx(Vector3(0.0, 0.9, -0.56))
		and none.is_empty(), "a panel's top edge is not cut to the page it stands over: %s, %s" % [str(cut), str(none)])
	# the drift across a spread of words 10 to 40, its right page from word 25: from a share of the way across before its first
	# word, steadily to the right end at its last - counted in words, whatever the voice has timed yet
	var pan := PanAcross.new()
	var drift := [pan.at(5, 10, 40, 25, 0.0, 1.0), pan.at(20, 10, 40, 25, 0.0, 1.0),
		pan.at(30, 10, 40, 25, 0.0, 1.0), pan.at(45, 10, 40, 25, 0.0, 1.0)]
	_ok(is_equal_approx(drift[0], float(PanAcross.SCHEMA["fields"]["enter"]["default"]))
		and float(PanAcross.SCHEMA["fields"]["enter"]["default"]) > 0.0 and drift[1] > drift[0] and drift[1] < drift[2]
		and drift[2] < 1.0 and drift[3] == 1.0,
		"the close look does not start a share across and drift steadily through the spread's words: %s" % str(drift))
	# one constant speed between its short eases (control: a smoothstep's speed swings from slow ends to a quick middle)
	var speeds := []
	var smooth := []
	for i in 5:
		var a := 0.2 + 0.12 * i
		speeds.append(pan.steady(a + 0.06) - pan.steady(a))
		smooth.append(smoothstep(0.0, 1.0, a + 0.06) - smoothstep(0.0, 1.0, a))
	_ok(speeds.max() - speeds.min() < 1e-4 and smooth.max() - smooth.min() > 0.01 and is_equal_approx(pan.steady(1.0), 1.0)
		and pan.steady(0.0) == 0.0,
		"the drift does not pan at one speed between its eases (%s), or the control (%s) holds nothing"
			% [str(speeds), str(smooth)])
	_ok(pan.at(20, 10, 40, 25, 0.0, 0.0) == 0.0 and pan.at(26, 10, 40, 25, 0.0, 0.0) == 1.0
		and pan.at(20, 10, 40, -1, 0.0, 1.0) == 0.0,
		"held (no drift), the close look does not keep the left page until the right's first word, or drifts to a right page with no words")
	_ok(absf(pan.at(20, 10, 40, 25, 0.9, 1.0) - 0.1 * drift[1]) < 1e-5,
		"a firm drift does not keep all but its share for the crossing")
	# about a turn the look eases out, holds wide and eases in, with no corner where they meet: the spread read from 5 s, out from
	# 20 s to the leaf lifting at 28 s, still again by 32 s (control: the step the reading camera once took, all at once)
	var ks := []
	var jump := 0.0
	var t := 0.0
	while t < 40.0:
		var a := CloseSpell.new().close_at(t, 5.0, 28.0, 32.0 if t >= 30.0 else -INF, 1.2, 8.0)
		var b := CloseSpell.new().close_at(t + 0.05, 5.0, 28.0, 32.0 if t + 0.05 >= 30.0 else -INF, 1.2, 8.0)
		jump = maxf(jump, absf(b - a))
		ks.append(a)
		t += 0.05
	var step_jump := absf(float(CloseSpell.new().half_at(19.99, 5.0, 15.0, 28.0, -INF, 1.2, 8.0) >= 0)
		- float(CloseSpell.new().half_at(20.01, 5.0, 15.0, 28.0, -INF, 1.2, 8.0) >= 0))
	_ok(jump < 0.05 and is_equal_approx(float(ks[int(10.0 / 0.05)]), 1.0) and float(ks[int(29.0 / 0.05)]) == 0.0
		and step_jump == 1.0,
		"the look does not ease out and in about a turn without a jump (%.3f a frame), or the control (%.0f) holds nothing"
			% [jump, step_jump])


## The most of a frame (0 middle, 1 its edge), across and up, that [param pts] reach seen by the look [param f] from
## [param pitch] degrees through a lens of [param half].
static func _seen_as(pts: PackedVector3Array, f: FlatShot.Fit, pitch: float, half: Vector2) -> Vector2:
	var p := deg_to_rad(pitch)
	var back := Vector3(0.0, sin(p), cos(p))
	var up := back.cross(Vector3.RIGHT)
	var eye := f.aim + back * f.dist
	var most := Vector2.ZERO
	for q in pts:
		var r := q - eye
		var d := -r.dot(back)
		most = most.max(Vector2(absf(r.x / (d * half.x)), absf(r.dot(up) / (d * half.y))))
	return most


static func _leaf_width() -> float:
	return OpenLeaves.new(Data.read("leaves", "composition")).width
