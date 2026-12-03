extends "res://tests/unit_case.gd"

## desk_make_unit - the desk itself is one prop for every desk ([DeskMake]): the Dispatch desk's and a desk format's ([DeskLook]),
## with no tree:
##
## - a desk format's top, unset, is the desk its number draws: its fields ([method DeskMake.own_of]) build the same top again, on
##   60 desks (control: another desk's fields build another top);
## - the Dispatch desk's own top is the one it has always had ([method DeskMake.top_of] against its table as it was written);
## - a property set plays on a desk format: its top made of stone in a color of its own, an inlay laid in it, and nothing else on
##   the desk moved (control: the desk's own is wood);
## - the mat taken off is gone from the desk's layers (control: on, it lies there);
## - what the scene builds is what is listed ([method DeskLook.stood_of]): before its set stands the look's things, after it what
##   stood - nothing under an open book - the mat with them (control: the things the open book's stretch would have held are
##   listed before it stands).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=desk_make_unit`)

var _fails := 0


func _init() -> void:
	_own()
	_dispatch()
	_set_one()
	_mat()
	_listed()
	print("desk_make_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## A desk format's unset desk, rebuilt from its own fields.
func _own() -> void:
	var same := 0
	var other := 0
	for seed in range(1, 61):
		var d := DeskLook._desk(seed, false)
		var size := Vector2(float(d["top"]["size"][0]), float(d["top"]["size"][1]))
		var again := DeskMake.top_of(DeskMake.values_of({}, DeskLook.desk_own(seed)), size, "none",
			(d["materials"] as Dictionary)[DeskMake.MATERIAL])
		same += int(_top(d["top"], d["materials"]) == _top(again["top"], again["materials"]))
		var wrong := DeskMake.top_of(DeskMake.values_of({}, DeskLook.desk_own(seed + 1000)), size)
		other += int(_top(d["top"], d["materials"]) == _top(wrong["top"], wrong["materials"]))
	_ok(same == 60 and other == 0, "a desk's own fields build its drawn top again on %d of 60 desks (control: another's on %d)"
		% [same, other])


## The Dispatch desk's own top, as it was written before it was the shared desk's.
func _dispatch() -> void:
	var w := 160.0
	var d := 75.0
	var v := DeskMake.values_of({})
	var c := Color.html(String(v["wood"]))
	var was := {"shape": "rect", "size": [w, d], "thickness": float(v["thick"]), "edge": String(v["edge"]),
		"material": "the desk",
		"boards": {"width": float(v["boards"]), "turn": 0.0}, "base": "none"}
	var mat := {"kind": "wood", "color": "#" + c.to_html(false), "color2": "#" + c.darkened(0.52).to_html(false),
		"polish": float(v["polish"]), "pattern": 0.6, "grain": float(v["grain"]), "wear": float(v["wear"])}
	var now := DeskMake.top_of(v, Vector2(w, d))
	_ok(_top(was, {"the desk": Props.sanitize_material(mat, "#2a1810")}) == _top(now["top"], now["materials"]),
		"the Dispatch desk's own top is the one it has always had")
	var stone := DeskMake.top_of(DeskMake.values_of({"made": "stone"}), Vector2(w, d))
	_ok(String((stone["materials"]["the desk"] as Dictionary)["kind"]) == "stone",
		"control: set to stone, the Dispatch desk's top is stone")


## A property set on a desk format's desk.
func _set_one() -> void:
	var seed := _seed_of("wood")
	var own := DeskLook.of(seed, {"things": ["mug", "pencil"]})
	var set := DeskLook.of(seed, {"things": ["mug", "pencil"], "top": {"made": "stone", "wood": "#7f8a92", "inlay": "checks"}})
	var m: Dictionary = (set["materials"] as Dictionary)[DeskMake.MATERIAL]
	var top: Dictionary = set["top"]
	_ok(String(m["kind"]) == "stone" and String(m["color"]).to_lower() == "#7f8a92"
		and String((top.get("pattern", {}) as Dictionary).get("kind", "")) == "checks" and top["size"] == own["top"]["size"]
		and str(set["things"]) == str(own["things"]),
		"a desk set to stone in a color of its own, checks inlaid, is that desk, nothing on it moved (%s)" % m["kind"])
	_ok(String(((own["materials"] as Dictionary)[DeskMake.MATERIAL] as Dictionary)["kind"]) == "wood",
		"control: the desk's own top is wood")


## The mat taken off and put on.
func _mat() -> void:
	var seed := 3128
	var on := DeskLook.of(seed, {"things": ["mug", "mat"]})
	var off := DeskLook.of(seed, {"things": ["mug"]})
	_ok((off["layers"] as Array).is_empty() and not ("mat" in DeskLook.kinds(off)),
		"the mat taken off lies nowhere on the desk")
	_ok((on["layers"] as Array).size() == 1 and "mat" in DeskLook.kinds(on), "control: put on, the mat lies under the pad")


## What is listed: the look's things before the set stands, what stood after.
func _listed() -> void:
	var seed := 3128
	var told := {"clear": [0.2452, 0.1958]}
	var look := DeskLook.of(seed, {}, told)
	var before := DeskLook.stood_of(look, seed)
	var got := DeskLook.generate({"look": look, "seed": seed}, told)
	var built: Array = (got["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	(got["root"] as Node).free()
	var after := DeskLook.stood_of(look, seed)
	var want: Array = []
	for k in DeskLook.THINGS:
		if k in built or (k == "mat" and not (look["layers"] as Array).is_empty()):
			want.append(k)
	_ok(after == want and "mat" in after, "once the set stands, what is listed is what it stood, the mat with it (%s)"
		% str(after))
	_ok(before.size() > after.size(), "control: before it stands, the things under the open book are listed too (%s)"
		% str(before))


## A desk number whose own top is made of [param kind].
func _seed_of(kind: String) -> int:
	for seed in range(1, 200):
		if String(((DeskLook._desk(seed, false)["materials"] as Dictionary)[DeskMake.MATERIAL] as Dictionary)["kind"]) == kind:
			return seed
	return 1


## A top and its materials as they are built ([method Tables.sanitize]): what two tops are compared by.
func _top(top: Dictionary, materials: Dictionary) -> String:
	var t: Dictionary = top.duplicate(true)
	t.erase("base")
	var s := Tables.sanitize(t, [], materials, [])
	return str(s["top"])


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1
