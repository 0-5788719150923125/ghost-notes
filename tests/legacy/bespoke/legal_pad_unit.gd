extends "res://tests/unit_ok_case.gd"

## legal_pad_unit - the page's pad is a prop stood by its page ([method Pad.place], [method DressedTop.generate]'s `pad`), with
## no desk mounted:
##
## - the role's own make (`legal_pad`) is stood with its page's face at y = 0, the canvas's top the row's `binding_over`
##   under the binding's edge, centered across the page, and the desk's face under its foot by the layers' gap at most
##   ([member Pad.Page.under]); its pages are its sheets, the highest the one written on (control: a make with no head over
##   its page has the canvas at the page's own edge);
## - a make with no sheet is handed back as it is (control: the shipped make is moved);
## - the desk's set stands the pad where it is handed one (`pad`), as its role, and none where it is not (control).
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=legal_pad_unit`)


func _init() -> void:
	var ruled := Pad.page("legal")
	var b := Pad.place(PropMakes.made("legal_pad", {}, 1), Data.read("pads", "legal"))
	var g: Dictionary = b.get("page", {})
	var top: Node3D = g.get("page_node")
	var box := Pad._box_in(top, b["node"]) if top != null else AABB()
	var canvas_top := float(g.get("top", 0.0)) + float(g.get("off", 0.0))
	var head_edge := -INF
	for mi: Variant in g.get("head", []):
		head_edge = maxf(head_edge, Pad._box_in(mi, b["node"]).end.z)
	var foot := -float(g.get("thick", 0.0))
	_ok(not g.is_empty() and absf(box.end.y) < 1e-5 and absf(box.get_center().x) < 1e-5
		and is_equal_approx(canvas_top, -ruled.m.y * 0.5)
			and absf(head_edge - float(Data.read("pads", "legal")["binding_over"]) - canvas_top) < 1e-5
		and (g["stack"] as Array).size() == 9 and foot > ruled.under
		and foot - ruled.under <= Tables.LAYERS_UNDER + 0.0002,
		("the shipped pad stands by its page: face at %.5f, canvas top at %.4f under the binding's edge %.4f, %d sheets under it,"
			+ " foot %.4f over the desk's face %.4f")
			% [box.end.y, canvas_top, head_edge, (g.get("stack", []) as Array).size(), foot, ruled.under])
	(b["node"] as Node).free()
	var bare_spec := PropMakes.spec("legal_pad", {}, 1)
	var thing: Dictionary = bare_spec["thing"]
	thing["parts"] = (thing["parts"] as Array).filter(func(p: Dictionary) -> bool:
		return String(p.get("shape", "")) == "sheet" or String(p.get("material", "")) == "chipboard")
	var safe := Props.sanitize({"things": [thing], "materials": bare_spec["materials"]}, ["#888888"])
	var bare := Pad.place(Props.build((safe["things"] as Array)[0], safe["materials"], 1), Data.read("pads", "legal"))
	var bg: Dictionary = bare.get("page", {})
	_ok(not bg.is_empty() and is_zero_approx(float(bg["off"])) and is_equal_approx(float(bg["top"]), -ruled.m.y * 0.5)
		and (bg["head"] as Array).is_empty(),
		"the control: with nothing over its head, the canvas is at the page's own edge (%.4f down it)"
			% float(bg.get("off", -1.0)))
	(bare["node"] as Node).free()
	var block := Props.sanitize({"things": [{"name": "a block", "parts": [{"shape": "box", "size": [5.0, 1.0, 5.0],
		"material": "m"}]}], "materials": {"m": {"color": "#808080"}}}, ["#888888"])
	var none := Props.build((block["things"] as Array)[0], block["materials"], 1)
	var none_at: Vector3 = (none["node"] as Node3D).position
	var placed := Pad.place(none, Data.read("pads", "legal"))
	_ok(not placed.has("page") and (placed["node"] as Node3D).position == none_at and not g.is_empty(),
		"a make with no sheet is handed back as it is (control: the shipped make was moved)")
	(none["node"] as Node).free()
	var look := DressedTop.of("desk", 5, {"things": ["pencil"], "mood": "daylight"})
	var with_pad := DressedTop.generate({"look": look, "seed": 5, "pad": {"role": "legal_pad", "choice": {}}}, {})
	var without := DressedTop.generate({"look": look, "seed": 5}, {})
	var roles := (with_pad["things"] as Array).map(func(t: Dictionary) -> String: return String(t["role"]))
	var roles_none := (without["things"] as Array).map(func(t: Dictionary) -> String: return String(t["role"]))
	_ok(roles.has("legal_pad") and not roles_none.has("legal_pad"),
		"the desk's set stands the pad it is handed (%s; control: handed none, %s)" % [roles, roles_none])
	(with_pad["root"] as Node).free()
	(without["root"] as Node).free()
	print("legal_pad_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
