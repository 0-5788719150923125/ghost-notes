extends "res://tests/unit_ok_case.gd"

## face_words_unit - the words on a prop's face ([FaceWords]), with no tree:
##
## - every hand ([constant FaceWords.HANDS]) has a label, a blurb and a font that loads, and an agent is told each by its key;
## - a face's lettering is made safe as written: only what it says is kept, numbers inside their ranges, a foil only where it
##   names one of the thing's materials (control: one that names none is dropped), an unknown hand dropped;
## - words are laid as large as fit: a long title allowed three lines is broken and stands larger than on one (control: allowed
##   one line it is not broken), a lower `fill` sets it smaller, and what is laid lies inside the face;
## - a `tall` face sets no capital higher than it says (control: a smaller one asked is smaller); a `page`'s words start at its
##   top left, a line too long wrapped once the words are small enough, a long note smaller still and whole inside the page, read
##   back word for word (control: at the size asked it overruns it);
## - words laid over a thing with no face lie flat on its top, in the room its quarter turn leaves them; a thing said words on
##   some of its faces keeps the others' (control: a face given none says nothing);
## - a weight, a spacing or a family makes a font of its own (control: a hand with none is its file's font);
## - printed words are a label in the face's ink with its edge; a foil's are letters cut from its material, standing off the
##   face, the label under them showing only an edge (control: with no edge asked, a foil has no label);
## - a thing built with lettered faces carries their words, a foil's material built from the thing's own; said other words, a
##   face lays them again; a copy keeps its words, its lettering and its foil, and says its own;
## - a lettered face of the material a part beside it is of is lettering on that surface: its panel is never drawn, whether its
##   words were written or said (control: a face of its own material, and a lit one, keep their panels; one not yet lettered too);
## - a face on a mug's round wall lies on it whole, its words and its foil with it, cut once as it is built and kept by a copy
##   (controls: one whose `wrap` is false stands off the wall at its sides, a lit pane is stiff, a block's flat side bends
##   nothing).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=face_words_unit`)


func _init() -> void:
	print("face_words_unit")
	_hands()
	_safe()
	_laid()
	_page()
	_over()
	_nodes()
	_built()
	_lettering()
	_round()
	print("face_words_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _hands() -> void:
	var told := FaceWords.told()
	var bad := PackedStringArray()
	for k: Variant in FaceWords.HANDS:
		var row: Dictionary = FaceWords.HANDS[k]
		var path := String(row.get("font", ""))
		if Registry.label(FaceWords.HANDS, k).is_empty() or Registry.blurb(FaceWords.HANDS, k).is_empty() \
				or (not path.is_empty() and not ResourceLoader.exists(path)) or FaceWords.font_of({"hand": k}) == null \
				or not told.contains("%s (" % k):
			bad.append(String(k))
	_ok(bad.is_empty() and FaceWords.HANDS.size() >= 12, "every hand has a label, a blurb, a font and is told (%s)"
		% ", ".join(bad))
	for k: Variant in FaceWords.NUMBERS:
		_ok(told.contains("`%s`" % k), "an agent is told `%s`" % k)
	for k: Variant in FaceWords.WORDS:
		_ok(told.contains("`%s`" % k), "an agent is told `%s`" % k)
	var plain := FaceWords.font_of({"hand": "fell"})
	_ok(not (plain is FontVariation) and FaceWords.font_of({"hand": "garamond", "weight": 700}) is FontVariation
		and FaceWords.font_of({"hand": "fell", "spacing": 12.0}) is FontVariation
		and FaceWords.font_of({"hand": "system", "family": "Georgia"}) is SystemFont
		and (FaceWords.font_of({"hand": "system", "family": "Georgia"}) as SystemFont).font_names[0] == "Georgia",
		"a weight, a spacing or a family makes a font of its own (control: a hand alone is its file's)")


func _safe() -> void:
	var out := {}
	FaceWords.sanitize({"text": "A Title", "hand": "Roman", "weight": 5000, "spacing": -90, "caps": true, "fill": 0.01,
		"lines": 9, "ink": "#d8b25a", "rim": "#201008", "rim_width": 100, "foil": "gilt", "raised": 4.0, "family": "  "},
		out, {"gilt": {}})
	_ok(out["text"] == "A Title" and out["hand"] == "roman" and is_equal_approx(out["weight"], 900.0)
		and is_equal_approx(out["spacing"], -8.0) and out["caps"] == true and is_equal_approx(out["fill"], 0.15)
		and is_equal_approx(out["lines"], 4.0) and out["ink"] == "#d8b25a" and out["rim"] == "#201008"
		and is_equal_approx(out["rim_width"], 24.0) and out["foil"] == "gilt" and is_equal_approx(out["raised"], 0.3)
		and not out.has("family"), "lettering is kept as written, inside its ranges: %s" % str(out))
	var bare := {}
	FaceWords.sanitize({"hand": "comic", "foil": "gilt", "ink": ""}, bare, {"brass": {}})
	_ok(bare.is_empty(), "control: an unknown hand, a foil the thing has no material for and an empty ink are dropped (%s)"
		% str(bare))


func _laid() -> void:
	var f := FaceWords.font_of({"hand": "garamond"})
	var face := Vector2(0.16, 0.064)
	var title := "The Slow Regard Of Silent Paper Things"
	var one := FaceWords.laid(title, f, face, 0.86, 1)
	var three := FaceWords.laid(title, f, face, 0.86, 3)
	_ok(not String(one["text"]).contains("\n") and String(three["text"]).contains("\n")
		and float(three["pixel"]) > float(one["pixel"]) * 1.3 and String(three["text"]).replace("\n", " ") == title,
		"a long title allowed three lines is broken and stands larger (%.5f, one line %.5f): %s"
			% [three["pixel"], one["pixel"], String(three["text"]).replace("\n", " / ")])
	var bad := PackedStringArray()
	for words: Variant in [title, "Ox", "A\nWritten\nBreak", "Supercalifragilistic"]:
		for lines: Variant in [1, 2, 4]:
			for fill: Variant in [0.3, 0.86, 1.0]:
				var l := FaceWords.laid(words, f, face, fill, lines, 4.0)
				var rows := String(l["text"]).split("\n")
				var wide := 0.0
				for row in rows:
					wide = maxf(wide, f.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, FaceWords.PX).x)
				if (wide + 8.0) * float(l["pixel"]) > face.x * fill + 1e-6 \
						or f.get_height(FaceWords.PX) * rows.size() * float(l["pixel"]) > face.y + 1e-6 or float(l["pixel"]) \
							<= 0.0:
					bad.append("%s on %d at %.2f" % [words, lines, fill])
	_ok(bad.is_empty(), "what is laid lies inside its face (%s)" % ", ".join(bad))
	_ok(float(FaceWords.laid("Ox", f, face, 0.4, 1)["pixel"]) < float(FaceWords.laid("Ox", f, face, 0.86, 1)["pixel"]),
		"a lower fill sets the words smaller")
	_ok(String(FaceWords.laid("A\nWritten\nBreak", f, face, 0.86, 1)["text"]) == "A\nWritten\nBreak",
		"words written with a break keep theirs")


func _page() -> void:
	var f := FaceWords.font_of({"hand": "brush"})
	var page := Vector2(0.127, 0.075)
	var most := 0.004 / FaceWords.capital(f)
	var free := FaceWords.laid("Ox", f, page, 0.86, 1)
	var held := FaceWords.laid("Ox", f, page, 0.86, 1, 0.0, most)
	_ok(is_equal_approx(float(held["pixel"]) * FaceWords.capital(f), 0.004) and float(free["pixel"]) > most * 2.0
		and float(FaceWords.laid("Ox", f, page, 0.86, 1, 0.0, most * 0.5)["pixel"]) < most * 0.6,
		"a capital stands no higher than asked (free, %.1f cm)" % (float(free["pixel"]) * FaceWords.capital(f) * 100.0))
	var note := "Milk, eggs\nand bread"
	var small := FaceWords.paged(note, f, page, 0.86, most)
	_ok(String(small["text"]) == note and is_equal_approx(float(small["pixel"]), most)
		and is_equal_approx((small["at"] as Vector2).x, -page.x * 0.5 + page.y * 0.07) and (small["at"] as Vector2).y > 0.0,
		"a short note is written as it is at the size asked, from the top left (%s)" % str(small["at"]))
	var close := FaceWords.paged(note, f, page, 0.86, most, 0.0, 0.6)
	var top := page.y * 0.5 - (close["at"] as Vector2).y - f.get_height(FaceWords.PX) * 1.6 * most * 0.5
	_ok(is_equal_approx(top, page.y * 0.07) and (close["at"] as Vector2).y > (small["at"] as Vector2).y,
		"its lines closer together still begin at the page's margin (%.2f cm down; control: a line height apart, its middle lower)"
			% (top * 100.0))
	var long := "Remember the man at the corner who sold the two of us the same umbrella twice, and the rain."
	var all := PackedStringArray()
	for _i in 6:
		all.append(long)
	var l := FaceWords.paged("\n".join(all), f, page, 0.86, most)
	var rows := String(l["text"]).split("\n")
	var wide := 0.0
	for row in rows:
		wide = maxf(wide, f.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, FaceWords.PX).x)
	var px := float(l["pixel"])
	var high := f.get_height(FaceWords.PX) * float(rows.size())
	_ok(rows.size() > 6 and px < most and wide * px <= page.x - page.y * 0.14 + 1e-6 and high * px <= page.y * 0.86 + 1e-6
		and String(l["text"]).replace("\n", " ") == " ".join(all) and high * most > page.y,
		"a long one is wrapped and smaller, whole inside the page (%d lines, %.2f of the size asked; at that size %.1f cm of %.1f)"
			% [rows.size(), px / most, high * most * 100.0, page.y * 100.0])


func _over() -> void:
	var box := AABB(Vector3(0.1, 0.0, 0.2), Vector3(0.12, 0.01, 0.08))
	var flat := FaceWords.over(box, {"text": "Ox"})
	var turned := FaceWords.over(box, {"text": "Ox"}, PI * 0.5 + 0.02)
	_ok(flat.position.is_equal_approx(Vector3(0.16, 0.01, 0.24)) and flat.basis.z.is_equal_approx(Vector3.UP)
		and flat.room().is_equal_approx(Vector2(0.12, 0.08)) and turned.room().is_equal_approx(Vector2(0.08, 0.12))
		and turned.basis.x.z < -0.99, "words over a thing lie flat on its top, in the room their quarter turn leaves them")
	flat.free()
	turned.free()
	var thing := {"parts": [{"shape": "face", "name": "a", "text": "old"},
		{"parts": [{"shape": "face", "name": "b", "text": "old"}]},
		{"shape": "face", "name": "c", "text": "old"}]}
	var parts: Array = FaceWords.worded(thing, {"a": "new"}, ["a", "b"])["parts"]
	_ok(String(parts[0]["text"]) == "new" and not (parts[1]["parts"][0] as Dictionary).has("text")
		and String(parts[2]["text"]) == "old" and String(thing["parts"][0]["text"]) == "old",
		"a thing is said words on the faces named, one given none says nothing, and its others and its own copy keep theirs")


func _nodes() -> void:
	var part := {"size": Vector2(16.0, 6.0), "hand": "roman", "ink": "#d8b25a", "rim": "#201008", "caps": true}
	var printed := FaceWords.of(part.merged({"text": "Ox"}), Transform3D.IDENTITY)
	var before := printed.get_child_count()
	printed._enter_tree()
	var label := printed.get_node_or_null("print") as Label3D
	_ok(before == 0 and label != null and label.text == "OX" and label.modulate.is_equal_approx(Color.html("#d8b25a"))
		and label.outline_size > 0 and label.outline_modulate.is_equal_approx(Color.html("#201008"))
		and printed.get_node_or_null("foil") == null,
		"printed words are a label in the face's ink with its edge, set in capitals (control: none before the tree)")
	var size_was := label.pixel_size
	printed.say("A Much Longer Line")
	_ok(label.text == "A MUCH LONGER LINE" and label.pixel_size < size_was, "said other words, it lays them again, smaller")
	printed.free()
	var metal := StandardMaterial3D.new()
	var foil := FaceWords.of({"size": Vector2(16.0, 6.0), "hand": "roman", "text": "Ox", "raised": 0.05},
		Transform3D.IDENTITY, metal)
	foil._enter_tree()
	var type := foil.get_node_or_null("foil") as MeshInstance3D
	_ok(type != null and (type.mesh as TextMesh).text == "Ox" and (type.mesh as TextMesh).material == metal
		and is_equal_approx((type.mesh as TextMesh).depth, 0.0005) and type.position.z > 0.0
		and foil.get_node_or_null("print") == null,
		"a foil's letters are cut from its material and stand off the face (control: with no edge asked, no label)")
	foil.free()
	var edged := FaceWords.of({"size": Vector2(16.0, 6.0), "text": "Ox", "rim": "#201008"}, Transform3D.IDENTITY, metal)
	edged._enter_tree()
	var under := edged.get_node_or_null("print") as Label3D
	_ok(under != null and is_zero_approx(under.modulate.a) and under.outline_size > 0
		and under.position.z < (edged.get_node("foil") as Node3D).position.z,
		"a foil with an edge has it drawn under its letters, the label's own face clear")
	edged.stand_off(0.002)
	_ok(is_equal_approx(under.position.z, 0.002), "stood farther off its face, its nodes go with it")
	edged.free()


func _built() -> void:
	var safe := Props.sanitize({"things": [{"name": "a sign", "parts": [
		{"shape": "box", "size": [20.0, 1.0, 12.0], "material": "board"},
		{"shape": "face", "name": "title", "size": [16.0, 6.0], "at": [0.0, 1.0, 0.0], "turn": [-90.0, 0.0, 0.0],
			"material": "board", "text": "Title", "hand": "roman", "foil": "gilt", "raised": 0.03},
		{"shape": "face", "name": "author", "size": [16.0, 2.0], "at": [0.0, 1.0, 4.0], "turn": [-90.0, 0.0, 0.0],
			"material": "board", "foil": "no such metal", "ink": "#101010"}]}],
		"materials": {"board": {"kind": "leather", "color": "#40201a"}, "gilt": {"kind": "metal", "color": "#d8b25a"}}},
		["#888888"])
	var thing: Dictionary = (safe["things"] as Array)[0]
	var faces := (thing["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p["shape"]) == "face")
	_ok(String(faces[0]["foil"]) == "gilt" and not (faces[1] as Dictionary).has("foil")
		and not (faces[1] as Dictionary).has("hand")
		and ThingLibrary.materials_used(thing).has("gilt"),
		"a thing keeps its faces' lettering and the material its letters are cut from (control: a foil of no material is dropped)")
	var b := Props.build(thing, safe["materials"], 7)
	var rig := PropRig.new(b)
	var title := rig.say("title", "Cut It Out")
	var author := rig.say("author", "A. Writer")
	_ok(title != null and title.foil is ShaderMaterial and title.text == "Cut It Out" and author != null and author.foil == null
		and author.get_parent() == rig.face("author"),
		"built, a lettered face carries its words, a foil's material the thing's own; a face written with none is made to say")
	title._enter_tree()
	var twin := rig.copy()
	var twin_title := twin.say("title", "Another")
	twin_title._enter_tree()
	_ok(twin_title != title and twin_title.foil == title.foil and String(twin_title.part.get("hand", "")) == "roman"
		and (twin_title.get_node("foil") as MeshInstance3D).mesh != (title.get_node("foil") as MeshInstance3D).mesh
		and ((twin_title.get_node("foil") as MeshInstance3D).mesh as TextMesh).text == "Another"
		and ((title.get_node("foil") as MeshInstance3D).mesh as TextMesh).text == "Cut It Out" and twin_title.get_child_count()
			== 1,
		"a copy keeps its lettering and its foil, and says its own words")
	(twin.node as Node).free()
	(b["node"] as Node).free()


func _lettering() -> void:
	var safe := Props.sanitize({"things": [{"name": "a book", "parts": [
		{"shape": "box", "size": [20.0, 1.0, 30.0], "material": "cloth"},
		{"shape": "face", "name": "title", "size": [16.0, 6.0], "at": [0.0, 1.0, -5.0], "turn": [-90.0, 0.0, 0.0],
			"material": "cloth", "text": "Title"},
		{"shape": "face", "name": "author", "size": [16.0, 2.0], "at": [0.0, 1.0, 10.0], "turn": [-90.0, 0.0, 0.0],
			"material": "cloth"},
		{"shape": "face", "name": "label", "size": [8.0, 3.0], "at": [0.0, 1.0, 3.0], "turn": [-90.0, 0.0, 0.0],
			"material": "paper", "text": "Label"},
		{"shape": "face", "name": "lamp", "size": [4.0, 2.0], "at": [0.0, 1.0, 6.0], "turn": [-90.0, 0.0, 0.0],
			"material": "cloth", "lit": 0.5, "text": "On"},
		{"shape": "face", "name": "blank", "size": [4.0, 2.0], "at": [5.0, 1.0, 6.0], "turn": [-90.0, 0.0, 0.0],
			"material": "cloth"}]}],
		"materials": {"cloth": {"kind": "fabric", "color": "#6a2620", "mottle": 0.6},
			"paper": {"kind": "paper", "color": "#f0e8d8"}}},
		["#888888"])
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 7)
	var rig := PropRig.new(b)
	rig.say("author", "A. Writer")
	var bare := func(n: String) -> bool:
		var f := rig.face(n)
		return f != null and f.visibility_range_begin >= Props.UNSEEN \
			and f.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ok(bare.call("title") and bare.call("author"),
		"a face of the cloth it lies on draws no panel, its words written or said")
	_ok(not bare.call("label") and not bare.call("lamp") and not bare.call("blank"),
		"a face of its own material, a lit one and one not yet lettered keep their panels (control)")
	var twin := rig.copy()
	_ok(twin.face("title").visibility_range_begin >= Props.UNSEEN, "a copy's lettering draws no panel either")
	(twin.node as Node).free()
	(b["node"] as Node).free()


## A mug with words on its wall, a wide pane lit on it, a card kept stiff, and the same words on a block's flat side.
func _round() -> void:
	var words := {"shape": "face", "name": "said", "size": [4.6, 3.8], "at": [0.0, 5.0, 4.03], "material": "glaze",
		"text": "Be good, and go", "hand": "script", "lines": 2, "ink": "#1b2a4e"}
	var parts: Array = [{"shape": "lathe", "material": "glaze", "profile": [[0.0, 0.0], [4.0, 0.0], [4.0, 9.5], [0.0, 9.5]]},
		words,
		words.merged({"name": "stiff", "wrap": false}, true), words.merged({"name": "lit", "lit": 0.5}, true),
		words.merged({"name": "lit round", "lit": 0.5, "wrap": true}, true),
		words.merged({"name": "gilt", "foil": "gilt", "raised": 0.05, "rim": "#201008"}, true)]
	var block: Array = [{"shape": "box", "material": "glaze", "size": [8.0, 9.5, 8.0]}, words]
	var safe := Props.sanitize({"things": [{"name": "a mug", "parts": parts}, {"name": "a block", "parts": block}],
		"materials": {"glaze": {"kind": "ceramic", "color": "#f4f2ec"}, "gilt": {"kind": "metal", "color": "#d8b25a"}}},
			["#888888"])
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 7)
	var rig := PropRig.new(b)
	var off := func(mesh: Mesh, by: Transform3D) -> Vector2:
		var out := Vector2(INF, -INF)
		for s in mesh.get_surface_count():
			for p: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var q := by * p
				var r := Vector2(q.x, q.z).length() - 0.04
				out = Vector2(minf(out.x, r), maxf(out.y, r))
		return out
	var of_face := func(n: String) -> Array:
		var rec: Dictionary = (b["faces"] as Array).filter(func(f: Dictionary) -> bool: return f["name"] == n)[0]
		return [rec["sheet"], rec["node"], rec["words"]]
	var said: Array = of_face.call("said")
	var stands: Transform3D = (said[1] as Node3D).transform
	var label := (said[2] as FaceWords).get_node_or_null("worn") as MeshInstance3D
	var panel: Vector2 = off.call((said[1] as MeshInstance3D).mesh, stands)
	var ink: Vector2 = off.call(label.mesh, stands) if label != null else Vector2(INF, INF)
	_ok(said[0] != null and panel.x > 0.0 and panel.y < 0.0006 and ink.x > panel.x and ink.y < 0.001,
		"a face on a round wall lies on it whole, and its words on it (panel %.5f to %.5f m off, ink %.5f to %.5f)"
			% [panel.x, panel.y, ink.x, ink.y])
	var stiff: Array = of_face.call("stiff")
	var flat: Vector2 = off.call((stiff[1] as MeshInstance3D).mesh, (stiff[1] as Node3D).transform)
	_ok(stiff[0] == null and flat.y > 0.004 and (stiff[2] as FaceWords).get_node_or_null("worn") == null,
		"control: kept stiff by its `wrap`, its side stands %.4f m off the wall" % flat.y)
	_ok((of_face.call("lit") as Array)[0] == null and (of_face.call("lit round") as Array)[0] != null,
		"a lit pane is stiff, unless its `wrap` is true")
	var gilt := ((of_face.call("gilt") as Array)[2] as FaceWords).get_node("worn") as MeshInstance3D
	var raised: Vector2 = off.call(gilt.mesh, stands)
	_ok(gilt.mesh.get_surface_count() == 2 and gilt.mesh.surface_get_material(1) is ShaderMaterial and raised.y > 0.0007
		and raised.y < 0.0015, "a foil is bent standing off the wall, its edge under it (to %.5f m)" % raised.y)
	var cut := label.mesh
	(said[2] as FaceWords)._enter_tree()
	_ok(label.mesh == cut and (said[2] as FaceWords).get_child_count() == 1,
		"cut as it is built, it is not cut again in the tree")
	var twin := rig.copy()
	var again := twin.say("said", "Be good, and go").get_node("worn") as MeshInstance3D
	_ok(again != label and again.mesh == cut, "a copy saying the same keeps the same letters")
	twin.say("said", "Other")
	_ok(again.mesh != cut and label.mesh == cut, "...and cuts its own for other words")
	var blocky := Props.build((safe["things"] as Array)[1], safe["materials"], 7)
	_ok(((blocky["faces"] as Array)[0] as Dictionary)["sheet"] == null, "on a flat side it stays the flat label it was (control)")
	for n: Variant in [twin.node, b["node"], blocky["node"]]:
		(n as Node).free()
