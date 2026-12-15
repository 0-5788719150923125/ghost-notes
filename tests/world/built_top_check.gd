extends SceneTree

## The table itself ([BuiltTop]): its top and the layers laid on it, as a set dresser writes them, made safe and built.
##
##   godot --headless --path . --script tests/world/built_top_check.gd
##
## - The vocabulary is the registries: every shape, edge, fabric, pattern and relief is in what the set dresser reads, and its
##   prompt carries it.
## - Whatever is written is buildable: junk comes out as the defaults, numbers in range, names it knows - each change said; no
##   `top` and no `layers` is the default table (190 x 85 boards, the painting as a 120 x 72 cloth), `layers: []` a bare top.
## - The top holds the cards: every preset spread, the deck and the shuffle of a thousand seeded layouts lie inside
##   [constant BuiltTop.HOLDS]; a top too small for it is grown until it holds it (two-sided: the same top ungrown does not).
## - The outline is one thing: each shape's edge points lie on its distance field's zero, inside is inside; a card off a round top
##   is refused by [method LaidFlat.given] and the same card kept with no top (two-sided).
## - A layer hangs over the edge: every point of a cloth past the top's edge is below the top and outside its outline; every point
##   on the top lies flat at its layer's height; a layer wholly on the top hangs nowhere (control). Layers stack upward, all under
##   where a card rests.
## - A painted height map is used only where it lies under the painting: a map of the painting's own structure is accepted -
##   shifted (and the shift found), or drawn the other way round - and an unrelated picture refused (two-sided); a flat map, or
##   one whose relief is alike everywhere, fits nothing and is kept all the same, unmoved - against boards drawn somewhere else,
##   which are taken away; the episode lists the step only once the table lays the painting where its depth is read, a new cloth
##   clears it and a new table does not. Fine grain whose map leaves out the painting's broad color is still matched, against
##   unrelated grain and a move beyond the search, which are refused.
## - A top's edge is shaded as it is cut: on a bevel or a round-over every edge vertex faces outward and up, never down (the
##   control: the same profile with its slope taken the other way faces down); a square corner is mitered - two vertices at it,
##   each shaded by its own side, drawn in as far from both sides as the sides are (the control: the corner's own diagonal normal
##   draws it in less).
## - The light reads what lies uppermost: a pale runner over a dark cloth is pale under the runner and dark beside it; past the
##   top, the floor.

var _fails: Array = []


func _initialize() -> void:
	AgentsHere.register()
	_vocabulary()
	_made_safe()
	_holds_cards()
	_outlines()
	_drape()
	_lightness()
	_height_map()
	_edge_shading()
	if _fails.is_empty():
		print("built_top_check: ALL OK")
		quit(0)
		return
	print("built_top_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	quit(1)


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _vocabulary() -> void:
	print("-- the vocabulary is the registries")
	var d := BuiltTop.describe()
	var missing := PackedStringArray()
	for reg: Variant in [BuiltTop.SHAPES, BuiltTop.EDGES, BuiltTop.FABRICS, BuiltTop.PATTERNS, BuiltTop.RELIEFS]:
		for k: Variant in reg:
			if not d.contains("- %s:" % k) and not d.contains("  - %s:" % k):
				missing.append(String(k))
	_ok(missing.is_empty(), "every registry word is described (missing: %s)" % ", ".join(missing))
	# A mat under the cards holds them: the set dresser is told the top's own stretch, and a diamond's side that covers it - a
	# square turned 45 degrees covers a w x h stretch when its half diagonal reaches (w + h) / 2. The control: a side 5% shorter
	# does not.
	var under := RegEx.create_from_string("UNDER THE CARDS: .* about (\\d+) x (\\d+) cm in the middle .* sides of about (\\d+) cm").search(d)
	_ok(under != null and d.contains("stretch about %s x %s cm in the middle" % [under.get_string(1), under.get_string(2)]),
		"the set dresser is not told that a mat under the cards holds the top's own stretch")
	if under != null:
		var reach := func(side: float) -> bool:
			return side / sqrt(2.0) >= (float(under.get_string(1)) + float(under.get_string(2))) * 0.5 - 0.5
		_ok(reach.call(float(under.get_string(3))), "a diamond of the side told does not cover the cards' stretch")
		_ok(not reach.call(float(under.get_string(3)) * 0.95), "control: a diamond 5% smaller covers the stretch too")
	var prompt := PaperEpisode.dressed({"look": {"candles": 1}}, 7, true,
		{"nights": [{"things": [], "furniture": "a round top of oak, 120 cm across"}]})
	_ok(prompt.contains(BuiltTop.describe()), "the set dresser is told the table's vocabulary")
	_ok(prompt.contains("a round top of oak"), "the set dresser is told the earlier tables")
	_ok(prompt.contains("`overhead`"), "the set dresser is told it can look from above")
	var ex: Variant = JSON.parse_string("{" + Rules.say("table/set_dresser.table_example") + "}")
	_ok(ex is Dictionary, "the table's example is JSON")
	if ex is Dictionary:
		var notes := PackedStringArray()
		var safe := BuiltTop.sanitize((ex as Dictionary)["top"], (ex as Dictionary)["layers"],
			{"slate": Props.sanitize_material({"kind": "stone", "color": "#2f3336"}, "#808080")}, [], notes)
		_ok(String((safe["top"] as Dictionary)["material"]) == "slate" and (safe["layers"] as Array).size() == 2,
			"the example builds as written (%s)" % "; ".join(notes))


func _made_safe() -> void:
	print("-- whatever is written is buildable")
	var notes := PackedStringArray()
	var junk := BuiltTop.sanitize({"shape": "blob", "size": "big", "thickness": 900, "edge": "wavy", "material": "unobtainium"},
		[{"outline": "star", "fabric": "chainmail", "pattern": {"kind": "paisley", "colors": ["red", "#zzzzzz"]},
			"relief": {"kind": "spiky", "depth": 99}},
		"not a layer", {}, {}, {}, {}], {}, ["#112233", "#445566"], notes)
	var top: Dictionary = junk["top"]
	_ok(top["shape"] == "rect" and top["edge"] == "eased" and float(top["thickness"]) == BuiltTop.THICK.y,
		"a junk top is a rect, eased, its thickness held (%s)" % str([top["shape"], top["edge"], top["thickness"]]))
	_ok(String((top["look"] as Dictionary)["kind"]) == "wood", "an unknown material is the dark wood")
	var layers: Array = junk["layers"]
	_ok(layers.size() == BuiltTop.MAX_LAYERS, "at most %d layers (%d)" % [BuiltTop.MAX_LAYERS, layers.size()])
	var l0: Dictionary = layers[0]
	_ok(l0["outline"] == "rect" and l0["fabric"] == "cotton" and (l0["pattern"] as Dictionary)["kind"] == "plain",
		"a junk layer is a plain cotton rect")
	_ok((l0["pattern"] as Dictionary)["colors"] == ["#112233", "#445566"], "junk colors are the palette's")
	_ok((l0["relief"] as Dictionary)["kind"] == "natural", "an unknown relief is the fabric's own")
	_ok(notes.size() >= 4, "every change is said (%d notes: %s)" % [notes.size(), "; ".join(notes)])
	var deep := BuiltTop.sanitize(null, [{"relief": {"kind": "quilted", "depth": 99}}], {}, [])
	_ok(float(((deep["layers"] as Array)[0]["relief"] as Dictionary)["depth"]) == BuiltTop.RELIEF_MOST,
		"a relief is no deeper than %d mm" % int(BuiltTop.RELIEF_MOST))
	# the default table when the set dresser wrote neither
	var old := SetPart.described({"things": []}, PrintedFace.palette_of({}), "table")
	var ot: Dictionary = old["top"]
	_ok(ot["shape"] == "rect" and ot["size"] == [190.0, 85.0], "no top is the old 190 x 85 table (%s)" % str(ot["size"]))
	var ol: Array = old["layers"]
	_ok(ol.size() == 1 and (ol[0] as Dictionary)["size"] == [120.0, 72.0]
		and ((ol[0] as Dictionary)["pattern"] as Dictionary)["kind"] == "painting"
		and (ol[0] as Dictionary)["at"] == [0.0, 0.0], "no layers is the painting as a 120 x 72 cloth under the reading")
	var o := BuiltTop.layer_outline(ol[0], ot)
	_ok(((o["center"] as Vector2) - LaidFlat.of("table").top.get_center()).length() < 1e-6
		and (o["half"] as Vector2).is_equal_approx(LaidFlat.of("table").top.size * 0.5),
		"...lying exactly where the old cloth lay")
	_ok((SetPart.described({"layers": []}, PrintedFace.palette_of({}), "table")["layers"] as Array).is_empty(),
		"`layers: []` is a bare top")
	var painted := SetPart.described({"top": {"material": "painting"}, "layers": []}, PrintedFace.palette_of({}), "table")
	_ok(String((painted["top"] as Dictionary)["material"]) == "painting"
		and String(((painted["top"] as Dictionary)["relief"] as Dictionary)["kind"]) == "painting",
			"the painting can be the top, its detail its relief")


## The top holds the cards: everywhere the cards go, over a thousand layouts, lies in HOLDS - and a top too small for HOLDS is
## grown until it holds it.
func _holds_cards() -> void:
	print("-- the top holds the cards")
	var holds := Rect2(BuiltTop.ORIGIN + BuiltTop.HOLDS.position, BuiltTop.HOLDS.size)
	var out := 0
	var worst := 0.0
	for seed in range(1, 301):
		var lay := NamedPlaces.of("table").seated(seed)
		for n in range(1, 11):
			var rng := RandomNumberGenerator.new()
			rng.seed = seed * 31 + n
			for sl: Variant in LaidFlat.of("table").drawn(n, rng, lay, Dealt.clear_of(EpisodePlan.DEALT, lay["deck"])):
				for c in FlatLay.corners(sl, Dealt.foot_of("cards")):
					if not holds.has_point(c):
						out += 1
						worst = maxf(worst, maxf(holds.position.y - c.y, c.y - holds.end.y))
		var deck: Rect2 = Dealt.clear_of(EpisodePlan.DEALT, lay["deck"])
		for c: Variant in [deck.position, deck.end]:
			if not holds.grow(0.001).has_point(c):
				out += 1
		# the shuffle and the wash: an ellipse round the middle, a card's half-diagonal past it
		var mid: Vector3 = lay["mid"]
		var reach := Vector2(0.29, 0.15) + Vector2.ONE * Vector2(0.035, 0.06).length()
		for c: Variant in [Vector2(mid.x - reach.x, mid.z - 0.01), Vector2(mid.x + reach.x, mid.z - 0.01),
			Vector2(mid.x, mid.z - 0.01 - reach.y),
				Vector2(mid.x, mid.z - 0.01 + reach.y)]:
			if not holds.has_point(c):
				out += 1
	_ok(out == 0, "every preset card, the deck and the wash lie where every top holds (%d out, worst %.3f m)" % [out, worst])
	for shape: Variant in ["round", "oval", "rect", "polygon"]:
		var small := {"shape": shape, "size": [70, 60], "sides": 8}
		var raw := BuiltTop._sanitize_top(small, {}, [], PackedStringArray())
		raw["size"] = [70.0, 60.0] if shape != "round" else [70.0, 70.0]
		var notes := PackedStringArray()
		var safe := BuiltTop._sanitize_top(small, {}, [], notes)
		_ok(not BuiltTop.holds_cards(raw) and BuiltTop.holds_cards(safe) and float(safe.get("grown", 1.0)) > 1.0,
			"a %s top too small for the cards is grown to %s cm and holds them (ungrown it does not)"
				% [shape, str(safe["size"])])
	var round := BuiltTop._sanitize_top({"shape": "round", "size": [10]}, {}, [], PackedStringArray())
	_ok(absf(float(round["size"][0]) * 0.01 - BuiltTop._least_round()) < 0.06,
		"a round top comes out about the least that holds the cards (%.2f m against %.2f)" %
		[float(round["size"][0]) * 0.01, BuiltTop._least_round()])


func _outlines() -> void:
	print("-- the outline is one thing")
	var tops := [{"shape": "rect", "size": [190, 85], "corner": 0}, {"shape": "rect", "size": [150, 100], "corner": 12},
		{"shape": "round", "size": [130]}, {"shape": "oval", "size": [180, 120]},
			{"shape": "polygon", "size": [140, 140], "sides": 8},
		{"shape": "round", "size": [140], "scallops": 24}]
	for t: Variant in tops:
		var top := BuiltTop._sanitize_top(t, {}, [], PackedStringArray())
		var o := BuiltTop.top_outline(top)
		var worst := 0.0
		for q in BuiltTop.edge_points(o):
			worst = maxf(worst, absf(BuiltTop.sdf_local(o, q)))
		var c: Vector2 = o["center"]
		_ok(worst < 0.0005 and BuiltTop.inside(top, c, 0.1) and not BuiltTop.inside(top, c + Vector2(3.0, 0.0)),
			"a %s's edge lies on its outline (%.5f m off at worst), its middle inside, far off outside"
				% [String(top["shape"]), worst])
	# a card off a round top is refused once the top is known, and kept without it
	var round := BuiltTop._sanitize_top({"shape": "round", "size": [10]}, {}, [], PackedStringArray())
	var seed := 11
	var lay := NamedPlaces.of("table").seated(seed)
	# a card at the back left, inside the cloth and the frame but past a round top's curve
	var probe := {}
	for x in range(-50, 0, 2):
		for z in range(-34, -10, 2):
			var cards := [{"position": {"x": x / 100.0, "z": z / 100.0, "yaw": 0.0}}]
			if not _given(cards, lay).is_empty() and _given(cards, lay, round).is_empty():
				probe = cards[0]
	_ok(not probe.is_empty(), "a card off a round top's edge but on the cloth is refused with the top, kept without it (%s)"
		% str(probe.get("position", {})))


func _drape() -> void:
	print("-- a layer hangs over the edge")
	var top := BuiltTop._sanitize_top({"shape": "round", "size": [120], "thickness": 4, "edge": "bullnose"}, {}, [],
		PackedStringArray())
	var o := BuiltTop.top_outline(top)
	var spec := {"top": top, "layers": [
		BuiltTop._sanitize_layer({"name": "cloth", "outline": "top", "drop": 25, "fabric": "linen"}, 0, [], PackedStringArray()),
		BuiltTop._sanitize_layer({"name": "runner", "outline": "rect", "size": [40, 200], "turn": 90, "fringe": 6}, 1, [],
			PackedStringArray()),
		BuiltTop._sanitize_layer({"name": "mat", "outline": "round", "size": [50]}, 2, [], PackedStringArray())]}
	var built := BuiltTop.build(spec, 5)
	var node: Node3D = built["node"]
	var heights: Array = []
	for i in 3:
		var mi: MeshInstance3D = node.get_child(i + 1)
		var arrays := (mi.mesh as ArrayMesh).surface_get_arrays(0)
		var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var flat_y := BuiltTop.LAYER_FLOOR + BuiltTop.LAYER_GAP * i
		heights.append(flat_y)
		var hung := 0
		var bad := 0
		var bend := BuiltTop.profile_inset("bullnose", 0.0, 0.04)
		for p in pos:
			var past := BuiltTop.sdf(o, Vector2(p.x, p.z))
			if p.y < flat_y - 1e-6:
				if p.y < flat_y - 0.0005:
					hung += 1
				# going down only where the top's face has ended - rolling over its edge, or past it
				if past < -bend - 0.001:
					bad += 1
		if i < 2:
			_ok(hung > 20 and bad == 0, "%s hangs over the edge (%d points hanging, %d through the top or off its height)"
				% [["the cloth", "the runner"][i], hung, bad])
		else:
			_ok(hung == 0 and bad == 0, "a mat wholly on the top hangs nowhere (the control: %d hanging)" % hung)
	var deepest := 0.0
	for i in 2:
		var arrays := ((node.get_child(i + 1) as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
		for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			deepest = minf(deepest, p.y)
	_ok(deepest < -0.2 and deepest >= -BuiltTop.DROP_MOST - 0.01, "the tablecloth falls its drop and no further (%.2f m)"
		% deepest)
	_ok(heights[0] < heights[1] and heights[1] < heights[2] and float(heights[2]) + BuiltTop.LAYER_GAP
		* float(BuiltTop.MAX_LAYERS - 3) < BuiltTop.LAYERS_UNDER,
		"layers stack upward, all under where a card rests")
	_ok((built["painted"] as Array).is_empty(), "no surface takes the painting when none asks for it")
	var with_painting := BuiltTop.build(SetPart.described({}, PrintedFace.palette_of({}), "table"), 5)
	_ok((with_painting["painted"] as Array).size() == 1, "the old table's cloth takes the painting")
	node.free()
	(with_painting["node"] as Node).free()


func _lightness() -> void:
	print("-- the light reads what lies uppermost")
	var top := BuiltTop._sanitize_top({"shape": "round", "size": [120], "material": "oak"},
		{"oak": Props.sanitize_material({"kind": "wood", "color": "#3a2a1a"}, "#808080")}, [], PackedStringArray())
	var layers := [BuiltTop._sanitize_layer({"name": "dark", "outline": "top", "drop": 10,
		"pattern": {"kind": "plain", "colors": ["#101010"]}}, 0, [], PackedStringArray()),
		BuiltTop._sanitize_layer({"name": "pale runner", "outline": "rect", "size": [200, 30], "turn": 90,
			"pattern": {"kind": "plain", "colors": ["#f0ece0"]}}, 1, [], PackedStringArray())]
	var rect := Rect2(-0.7, -0.8, 1.4, 1.24)
	var grid := Vector2i(35, 31)
	var lum := BuiltTop.surface_lum({"top": top, "layers": layers}, null, rect, grid, Color.GRAY)
	var at := func(x: float, z: float) -> float:
		var gx := int((x - rect.position.x) / rect.size.x * grid.x)
		var gy := int((z - rect.position.y) / rect.size.y * grid.y)
		return lum[gy * grid.x + gx]
	var under := float(at.call(0.0, -0.1))
	var beside := float(at.call(0.3, -0.1))
	var past := float(at.call(-0.68, -0.78))
	_ok(under > 0.6 and beside < 0.02 and past <= 0.02,
		"pale under the runner (%.2f), dark beside it (%.3f), the floor past the top (%.2f)" % [under, beside, past])
	var bare := BuiltTop.surface_lum({"top": top, "layers": []}, null, rect, grid, Color.GRAY)
	_ok(absf(bare[int((-0.1 - rect.position.y) / rect.size.y * grid.y) * grid.x
		+ int((0.0 - rect.position.x) / rect.size.x * grid.x)] - beside) > 0.005,
		"a bare top is its wood's lightness, not a cloth's")


## A surface photographed from above, made: boards with a grain and knots, from [param seed].
func _edge_shading() -> void:
	for edge: Variant in ["bevel", "eased", "bullnose"]:
		var spec := BuiltTop.sanitize({"shape": "rect", "size": [120.0, 60.0], "thickness": 4.5, "edge": edge, "material": "x"},
			[],
			{"x": Props.sanitize_material({"kind": "wood"}, "#2a1810")}, [])
		var o := BuiltTop.top_outline(spec["top"])
		var arr := BuiltTop._top_mesh(o, edge, 0.045).surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var down := 0
		var up := 0
		for i in vs.size():
			# the edge's upper part, where every profile here steps outward as it goes down
			if vs[i].y < -0.0005 and vs[i].y > -0.008:
				if ns[i].y < -0.05:
					down += 1
				elif ns[i].y > 0.05:
					up += 1
		_ok(down == 0 and up > 0, "a %s edge's upper part faces up and out, never down (%d up, %d down)" % [edge, up, down])
	# the control: the slope taken the other way faces it down
	var th := 0.045
	var t := 0.1
	var slope := (BuiltTop.profile_inset("bevel", t + 0.01, th) - BuiltTop.profile_inset("bevel", t - 0.01, th)) / (0.02 * th)
	_ok((Vector3(1, 0, 0) + Vector3.UP * slope).normalized().y < 0.0,
		"the control: a bevel's slope added, not taken, faces it down")
	var sq := BuiltTop.sanitize({"shape": "rect", "size": [120.0, 60.0], "thickness": 4.5, "edge": "eased", "material": "x"}, [],
		{"x": Props.sanitize_material({"kind": "wood"}, "#2a1810")}, [])
	var ro := BuiltTop.top_outline(sq["top"])
	var m := BuiltTop._mitered(ro, BuiltTop.edge_points(ro))
	var pts: PackedVector2Array = m["points"]
	var h: Vector2 = ro["half"]
	var at := []
	for i in pts.size():
		if pts[i].distance_to(Vector2(h.x, h.y)) < 1e-4:
			at.append(i)
	var inset := 0.008
	var drawn := Vector2.ZERO
	var sides := []
	for i: Variant in at:
		drawn = pts[i] - (m["offsets"] as PackedVector2Array)[i] * inset
		sides.append((m["normals"] as PackedVector2Array)[i])
	var diag := Vector2(h.x, h.y) - BuiltTop._grad_local(ro, Vector2(h.x, h.y)) * inset
	_ok(at.size() == 2 and sides.has(Vector2(1, 0)) and sides.has(Vector2(0, 1))
		and drawn.distance_to(Vector2(h.x - inset, h.y - inset)) < 1e-4
		and diag.distance_to(Vector2(h.x - inset, h.y - inset)) > 0.002,
		"a square corner is mitered: two vertices, each its side's normal, drawn in %s (the control, its diagonal: %s)"
			% [str(drawn), str(diag)])


func _boards(seed: int, w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = 0.02
	for y in h:
		for x in w:
			var board := float(int(y / 64) % 2) * 0.12
			var seam := 0.35 if y % 64 < 3 else 0.0
			var grain := 0.5 + 0.5 * sin(float(x) * 0.05 + n.get_noise_2d(x, y) * 6.0)
			var v := clampf(0.35 + board + grain * 0.3 - seam, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.8, v * 0.6))
	return img


## A felted nap: gray grain alike everywhere, a few pixels to the fleck.
func _nap(seed: int, w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n.frequency = 0.09
	for y in h:
		for x in w:
			var v := clampf(0.5 + n.get_noise_2d(x, y) * 0.35, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	return img


## The height map of [param img]: its lightness as gray, moved [param shift] pixels, [param flip]
## drawn the other way round.
func _gray_of(img: Image, shift: Vector2i, flip: bool) -> Image:
	var out := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8)
	for y in img.get_height():
		for x in img.get_width():
			var sx := clampi(x - shift.x, 0, img.get_width() - 1)
			var sy := clampi(y - shift.y, 0, img.get_height() - 1)
			var v := img.get_pixel(sx, sy).get_luminance()
			v = 1.0 - v if flip else v
			out.set_pixel(x, y, Color(v, v, v))
	return out


## The same fine relief under a broad stain, and without it. Shrinking the picture before measuring
## its gradient erases this grain and compares the stain to a map that rightly leaves the stain out.
func _fine_grain(seed: int) -> Array:
	var paint := Image.create(768, 512, false, Image.FORMAT_RGB8)
	var height := Image.create(768, 512, false, Image.FORMAT_RGB8)
	var grain := FastNoiseLite.new()
	grain.seed = seed
	grain.frequency = 0.025
	var stain := FastNoiseLite.new()
	stain.seed = seed + 91
	stain.frequency = 0.008
	for y in 512:
		for x in 768:
			var relief := (0.5 + grain.get_noise_2d(x, y) * 0.45) * sin(float(y) * TAU / 6.0 + float(x) * 0.02)
			var h := 0.5 + relief * 0.14
			var p := 0.5 + relief * 0.14 + stain.get_noise_2d(x, y) * 0.4
			paint.set_pixel(x, y, Color(p, p * 0.8, p * 0.6))
			height.set_pixel(x, y, Color(h, h, h))
	return [paint, height]


func _height_map() -> void:
	print("-- a painted height map is used only where it lies under the painting")
	var paint := _boards(3, 768, 512)
	var same := BuiltTop.height_fit(paint, _gray_of(paint, Vector2i(16, -8), false))
	var flipped := BuiltTop.height_fit(paint, _gray_of(paint, Vector2i.ZERO, true))
	var other := BuiltTop.height_fit(paint, _gray_of(_boards(91, 768, 512), Vector2i(5, 9), false))
	var want := Vector2(16.0 / 768.0, -8.0 / 512.0)
	_ok(float(same["score"]) >= BuiltTop.FIT_LEAST and (same["shift"] as Vector2).distance_to(want) < 0.012,
		"its own height map, moved, is accepted (%.2f) and the move found (%s against %s)"
			% [float(same["score"]), str(same["shift"]), str(want)])
	_ok(float(flipped["score"]) >= BuiltTop.FIT_LEAST, "drawn the other way round it is accepted too (%.2f)"
		% float(flipped["score"]))
	_ok(float(other["score"]) < BuiltTop.FIT_LEAST, "an unrelated picture is refused (%.2f)" % float(other["score"]))
	var vertical_paint := paint.duplicate() as Image
	var vertical_wrong := _gray_of(_boards(91, 768, 512), Vector2i(5, 9), false)
	vertical_paint.rotate_90(CLOCKWISE)
	vertical_wrong.rotate_90(CLOCKWISE)
	var vertical := BuiltTop.height_fit(vertical_paint, vertical_wrong)
	_ok(float(vertical["score"]) < BuiltTop.FIT_LEAST,
		"unrelated boards with shared vertical seams are refused too (%.2f)" % float(vertical["score"]))
	# An aligned map can share the grain without sharing the broad color. Check the old measurement
	# really loses it, and that the fine measurement still finds a move in UV, with two wrong maps.
	var fine := _fine_grain(17)
	var coarse := BuiltTop._height_fit(BuiltTop._structure(fine[0], 96, 64), BuiltTop._structure(fine[1], 96, 64), 96, 64)
	var detailed := BuiltTop.height_fit(fine[0], _gray_of(fine[1], Vector2i(16, -8), true))
	var unrelated := BuiltTop.height_fit(fine[0], _fine_grain(73)[1])
	var misplaced := BuiltTop.height_fit(fine[0], _gray_of(fine[1], Vector2i(160, 0), false))
	_ok(float(coarse["score"]) < BuiltTop.FIT_LEAST, "control: shrinking first loses fine relief under a stain (%.2f)"
		% float(coarse["score"]))
	_ok(float(detailed["score"]) >= BuiltTop.FIT_LEAST and (detailed["shift"] as Vector2).distance_to(want) < 0.012,
		"fine relief is matched through a stain, inverted and shifted (%.2f, %s)"
			% [float(detailed["score"]), str(detailed["shift"])])
	_ok(float(unrelated["score"]) < BuiltTop.FIT_LEAST and float(misplaced["score"]) < BuiltTop.FIT_LEAST,
		"control: unrelated fine relief (%.2f) and relief moved too far (%.2f) are refused"
			% [float(unrelated["score"]), float(misplaced["score"])])
	# a flat map (a cutting mat's: one gray and a few faint scratches) is the right answer for a surface with no relief - it
	# correlates with nothing, and is kept by its span; a real map is not flat
	var mat := Image.create(768, 512, false, Image.FORMAT_RGB8)
	mat.fill(Color(0.5, 0.5, 0.5))
	for k in 6:
		for t in 120:
			mat.set_pixel(100 + k * 90 + t, 80 + k * 50 + t / 3, Color(0.53, 0.53, 0.53))
	var mat_fit := BuiltTop.height_fit(paint, mat)
	_ok(float(mat_fit["score"]) < BuiltTop.FIT_LEAST and BuiltTop.height_span(mat) < BuiltTop.FLAT_SPAN,
		"a flat map fits nothing (%.2f) and is known flat (%.3f)" % [float(mat_fit["score"]), BuiltTop.height_span(mat)])
	_ok(BuiltTop.height_span(_gray_of(paint, Vector2i.ZERO, false)) > BuiltTop.FLAT_SPAN * 2.0,
		"control: a real height map is not flat (%.3f)" % BuiltTop.height_span(_gray_of(paint, Vector2i.ZERO, false)))
	# An independent even nap under a dyed stripe fits nothing, and is known by its relief being alike
	# everywhere. Use a different nap in the painting: the fine pass CAN match the same nap through dye.
	# Boards are not even - their seams, one to a block, are caught by rows.
	var nap := _nap(5, 768, 512)
	var striped := _gray_of(_nap(23, 768, 512), Vector2i.ZERO, false)
	striped.fill_rect(Rect2i(0, 200, 768, 90), Color(0.08, 0.08, 0.12))
	var nap_fit := BuiltTop.height_fit(striped, nap)
	_ok(float(nap_fit["score"]) < BuiltTop.FIT_LEAST and BuiltTop.height_span(nap) > BuiltTop.FLAT_SPAN
		and BuiltTop.relief_spread(nap) < BuiltTop.EVEN_SPREAD,
		"an independent even map fits nothing (%.2f), is not flat (%.3f) and is known even (%.2f)" % [float(nap_fit["score"]),
			BuiltTop.height_span(nap), BuiltTop.relief_spread(nap)])
	var seams := _gray_of(_boards(91, 768, 512), Vector2i(5, 9), false)
	_ok(BuiltTop.relief_spread(seams) > BuiltTop.EVEN_SPREAD,
		"control: a map of boards is not even (%.2f)" % BuiltTop.relief_spread(seams))
	# the step, on an episode of the test's own
	Episode.root = "user://built_top_check"
	var ep := Episode.open("tables-check", 7)
	DirAccess.make_dir_recursive_absolute(ep.dir)
	ep.write_json("plan", {"look": {}, "spread": {"positions": [{}]}})
	_ok(not ep.steps().has("image:height"), "no height map before the table is set")
	ep.write_json("table",
		{"things": [], "layers": [{"name": "cloth", "pattern": {"kind": "painting"}, "relief": {"kind": "quilted"}}]})
	_ok(not ep.steps().has("image:height"), "nor where the painting's relief is not its own (quilted)")
	ep.write_json("table", {"things": [], "top": {"material": "painting"}, "layers": []})
	_ok(ep.steps().has("image:height") and ep.needs("image:height").has("image:surface"),
		"a painted top wants it, from the painting")
	paint.save_png(ep.file_of("image:surface"))
	paint.save_png(ep.file_of("image:height"))
	var f := FileAccess.open(ep.dir.path_join("height.json"), FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	ep.invalidate("table")
	_ok(ep.has("image:height"), "a new table keeps the height map")
	ep.write_json("table", {"things": [], "top": {"material": "painting"}, "layers": []})
	ep.invalidate("image:surface")
	_ok(not ep.has("image:height") and not FileAccess.file_exists(ep.dir.path_join("height.json")),
		"a new cloth clears it and its fit")
	# landing it: the even map is kept under the striped painting, unmoved; the boards' is taken away
	var prod := ShowProducer.new(ep, {"title": "T", "brief": "B"})
	striped.save_png(ep.file_of("image:surface"))
	nap.save_png(ep.file_of("image:height"))
	var landed := AskedSteps.of(prod).land("image:height", {"ok": true})
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(ep.dir.path_join("height.json")))
	_ok(landed and ep.has("image:height") and kept is Dictionary and (kept as Dictionary).get("even") == true
		and (kept as Dictionary).get("shift") == [0.0, 0.0], "an even map was not kept, unmoved: %s %s" % [landed, str(kept)])
	Files.remove(ep.dir.path_join("height.json"))
	seams.save_png(ep.file_of("image:height"))
	var why := String(BuiltTop.height_landed(ep.file_of("image:surface"), ep.file_of("image:height")).get("error", ""))
	landed = AskedSteps.of(prod).land("image:height", {"ok": true})
	_ok(not landed and why.contains("did not line up") and not ep.has("image:height")
		and not FileAccess.file_exists(ep.dir.path_join("height.json")),
		"control: boards drawn somewhere else were kept under the painting (%s)" % why)
	for fn in DirAccess.get_files_at(ep.dir):
		Files.remove(ep.dir.path_join(fn))
	Episode.root = Episode.ROOT


static func _given(cards: Array, lay: Dictionary, top := {}) -> Array:
	return LaidFlat.of("table").given(cards.map(LaidFlat.place_of), lay, Dealt.clear_of(EpisodePlan.DEALT, lay["deck"]), top)
