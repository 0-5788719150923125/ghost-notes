extends Node

## desk_props_check - a desk's Props card ([TopProps]) lists what the scene builds and changes what it builds, on a pop-up
## book's desk rows ([TopRows] on the Format card's [PartRows]) and the desk as the scene draws and stands it ([DressedTop]):
##
##   tests/run_boot_probe.sh tests/legacy/bespoke/desk_props_check.gd 120
##
## - The card lists the desk itself and then every thing the set stood on the desk, the mat among them, and nothing it did not
##   (control: the card drawn for the desk of an untitled note - the number the pop-up's card once read - lists another desk).
##   Its rows hold their look's key for what stood ([method DressedTop.stood_key]) and find by it what the look finds (control: by
##   another look's key, nothing).
## - The mat's × takes it off: the desk the scene then draws has no mat (control: before, it had).
## - A property of the desk set on the card plays on the desk format: its top made of stone in that color, its picture's prop
##   the same desk (control: Desk's own puts the drawn wood back).
## - The desk's Choose… shows the desk's own as the card does: pictured by the same name, built by the scene, and turned in 3D
##   (controls: a shelf not told how the scene builds it pictures nothing; the mug's own is pictured as the prop it is).
## - "+ Add a prop" offers every prop kept in the library, and Use stands one on the desk as itself: kept in the note's rows,
##   built by the scene among the desk's own, on the card with its turn, lit where it has a wick, off again by its × (controls:
##   on the desk, the shelf says so and will not set it out twice; a prop the library does not have is refused).
## - A library prop refined while it stands on the desk (another version used) is what the scene builds, and a playing desk is
##   dressed again, once (control: nothing refined since, it is not).
## - "New prop…" asks a designer for a thing that plays no role: its prompt carries the author's words and names nothing the
##   scene works on it, and its answer is taken with no face or part asked of it (control: a role's prompt names what the scene
##   works, and an answer without it lacks it).
## - A thing is placed and sized by hand on its entry: the scene stands it with its middle where it was put and as large as set,
##   and EVERY OTHER THING STAYS WHERE IT STOOD, turned as it was - put right on top of another, that one does not move (control:
##   the same place written into the rows with nothing held, the packer moves the other out of its way); unset, it is its own size
##   again; a place past the desk is held to its top, the whole of which a hand reaches; placed where the open book lies it stands
##   there all the same (control: under a book that covers the whole desk, only what a hand placed is left); Across and Depth are
##   each set and unset on their own, one unset going back where the thing was held.
## - The desk's number is the Props card's: the Format card draws no control for it (control: it draws the cards' words'),
##   and the desk's own entry holds the desk as one code - a value set by hand changes the code, and the code read into
##   another desk's rows sets the same desk (its number, things, turns, places, sizes and top); a code mistyped is refused
##   and changes nothing. Roll draws another number and keeps everything set (control: the number, and so the code, change).
##
## The library is the test's own ([member Library.root]).

## What a desk told nothing is laid out by ([method DressedTop.told_of]).
static var TOLD: Dictionary = DressedTop.told_of("desk", {})
const SEED := 3128
const ROOT := "user://desk_props_check"
const CANDLE := "a test candle"

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)
	else:
		print("  ok   " + what)


func _run() -> void:
	var was_library := Library.root
	Files.remove_tree(ROOT)
	Library.root = ROOT.path_join("library")
	Library.discard = Files.remove_tree
	var rows := PartRows.for_note({"format": "popup"})
	var desk := TopRows.new("letter", func() -> int: return SEED, rows)
	desk.told = DressedTop.told_for("popup")
	var props := desk.props()
	_listed(rows, desk, props)
	_from_library(rows, desk, props)
	await _kept_refined(rows, desk, props)
	_designed()
	_placed(rows, desk, props)
	_coded(rows, desk, props)
	_mat(rows, desk, props)
	_refined(rows, desk, props)
	await _own_shown(desk, props)
	var untitled := TopRows.new("letter", func() -> int: return TopDress.number({}, "", "popup desk"))
	untitled.told = desk.told
	_ok(untitled.standing() != desk.standing(),
		"control: the desk of an untitled note lists another desk (%s against %s)"
			% [str(untitled.standing()), str(desk.standing())])
	# (the pictures the rows asked for taken before anything goes: a worker still building one as the test quits brings it down)
	for p: Variant in [props, untitled.props()]:
		(p as TopProps).settle()
		var frames := 0
		while bool((p as TopProps).library.pictures.get("_pumping")) and frames < 600:
			await get_tree().process_frame
			frames += 1
	untitled.free()
	desk.free()
	rows.free()
	Library.root = was_library
	Library.discard = Callable()
	Files.remove_tree(ROOT)
	print("desk_props_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The desk as the pop-up's scene draws it from the note's rows ([method DressedTop.picks_of], its definition's `told`).
func _scene_look(rows: PartRows, desk: TopRows) -> Dictionary:
	var doc := {}
	for k: Variant in ["things", "makes", "card_text", "top"]:
		var v: Variant = rows.value("desk_look", k)
		if v != null and not (v is Dictionary and (v as Dictionary).is_empty()) and not (v is String and String(v).is_empty()):
			doc[k] = v
	return DressedTop.of("desk", desk.top_seed(), DressedTop.picks_of("desk", doc, {}), desk.told)


## The keys of the card's things, the desk itself left out.
func _listed_keys(props: TopProps) -> Array:
	return props.rows().map(func(r: Dictionary) -> String: return String(r["key"])).filter(func(k: String) -> bool:
		return k != TopProps.ITSELF)


func _listed(rows: PartRows, desk: TopRows, props: TopProps) -> void:
	var look := _scene_look(rows, desk)
	var got := DressedTop.generate({"look": look, "seed": desk.top_seed()}, desk.told)
	var built: Array = (got["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	(got["root"] as Node).free()
	var want: Array = []
	for k: Variant in DressedTop.stock("desk").things:
		if k in built or (k == "mat" and not (look["layers"] as Array).is_empty()):
			want.append(k)
	var keys := _listed_keys(props)
	_ok(keys == want and "mat" in keys and String((props.rows()[0] as Dictionary)["key"]) == TopProps.ITSELF,
		"the card lists the desk itself, then what the set stood, the mat among them (%s; built %s)" % [str(keys), str(built)])
	# the look's key for what stood is worked out with the look, and what it finds is what the look itself finds
	var listed := desk.standing()
	_ok(not desk._on_stood.is_empty() and desk._on_stood == DressedTop.stood_key(desk._on_look, desk.top_seed())
		and listed == DressedTop.stood_of(desk._on_look, desk.top_seed())
		and not DressedTop.placed_of(desk._on_look, desk.top_seed(), desk._on_stood).is_empty()
		and DressedTop.placed_of(desk._on_look, desk.top_seed(), desk._on_stood) == DressedTop.placed_of(desk._on_look,
			desk.top_seed()),
		"the desk's rows hold their look's key for what stood, and find by it what the look finds")
	_ok(DressedTop.placed_of(desk._on_look, desk.top_seed(), "no such look").is_empty(),
		"control: by another look's key, nothing stood")


func _mat(rows: PartRows, desk: TopRows, props: TopProps) -> void:
	var before := _scene_look(rows, desk)
	_ok(props.remove("mat").is_empty(), "the mat's × takes it off")
	var after := _scene_look(rows, desk)
	_ok((after["layers"] as Array).is_empty() and not ("mat" in _listed_keys(props)),
		"the scene's desk has no mat once it is taken off, nor the card")
	_ok(not (before["layers"] as Array).is_empty(), "control: before, the mat lay on the scene's desk")


func _refined(rows: PartRows, desk: TopRows, props: TopProps) -> void:
	_ok(props.set_field(TopProps.ITSELF, "made", "stone").is_empty()
		and props.set_field(TopProps.ITSELF, "wood", "#7f8a92").is_empty(),
		"the desk's top is set to stone, its color too")
	var m: Dictionary = _scene_look(rows, desk)["top"]["material"]
	var row: Dictionary = props.rows()[0]
	_ok(String(m["kind"]) == "stone" and String(m["color"]).to_lower() == "#7f8a92"
		and String(row["line"]).contains("of stone") and String((row["values"] as Dictionary).get("made", "")) == "stone",
		"the desk set on the card plays on the desk format: a stone top in its color (%s, %s)" % [m["kind"], row["line"]])
	_ok(props.act(TopProps.ITSELF, "own").is_empty()
		and String((_scene_look(rows, desk)["top"]["material"] as Dictionary)["kind"]) == "wood",
		"control: Desk's own puts the drawn wood back")


func _own_shown(desk: TopRows, props: TopProps) -> void:
	var shelf := props.choices(TopProps.ITSELF) as MakeShelf
	var own: Array = shelf.offers().filter(func(o: Dictionary) -> bool: return String(o["key"]) == "own")
	var asked := shelf.pictured(["own"])
	var name := Tables.alone_hash(DressedTop.top_alone("desk", desk.top_seed(), desk.own_spec()), 1)
	_ok(own.size() == 1 and asked.size() == 1 and String(asked[0][0]) == name and asked[0][1] is Callable
		and String((own[0] as Dictionary)["line"]) == String((props.rows()[0] as Dictionary)["line"]),
		"the desk's Choose… pictures the desk's own as the card does, built by the scene (%s)" % str(asked.map(
			func(a: Array) -> String: return String(a[0]))))
	var got: Dictionary = await shelf.model_of("own")
	_ok(got.get("node") is Node3D and (got.get("box", AABB()) as AABB).size.x > 0.5,
		"and it is built whole to be turned in 3D (%s)" % got.get("size", ""))
	if got.get("node") is Node:
		(got["node"] as Node).free()
	var bare := MakeShelf.of("desk", desk.top_seed(), props.library, desk,
		func() -> Dictionary: return desk.kept_makes().get("desk", {}) as Dictionary)
	_ok(bare.pictured(["own"]).is_empty() and (await bare.model_of("own")).is_empty(),
		"control: a shelf not told how the scene builds the desk pictures nothing of it")
	var mug := props.choices("mug").pictured(["own"])
	_ok(mug.size() == 1 and mug[0][1] is Dictionary, "control: the mug's own is pictured as the prop it is")


## The things the scene builds from the note's rows, by key.
func _built(rows: PartRows, desk: TopRows) -> Array:
	var got := DressedTop.generate({"look": _scene_look(rows, desk), "seed": desk.top_seed()}, desk.told)
	var built: Array = (got["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	(got["root"] as Node).free()
	return built


func _from_library(rows: PartRows, desk: TopRows, props: TopProps) -> void:
	var key := SetStock.KEPT + CANDLE
	var thing := {"name": CANDLE, "parts": [{"shape": "lathe", "material": "wax", "wick": true,
		"profile": [[0, 0], [3.0, 0, 0.3], [3.0, 16.0, 0.4], [0, 16.0]]}]}
	_ok(ThingLibrary.keep(thing, {"wax": {"kind": "wax", "color": "#f5f2eb"}}, "a candle made for a test").is_empty(),
		"a candle is kept in the test's library")
	props.library.refresh()
	var offered := func() -> Array: return props.offers().map(func(o: Dictionary) -> String: return String(o["key"]))
	var before := _built(rows, desk)
	_ok(key in offered.call() and props.shelves() == [PropSection.SHELF],
		"\"+ Add a prop\" offers the kept candle, on the one props shelf")
	_ok(props.add(key).is_empty() and key in (rows.value("desk_look", "things") as Array), "Use keeps it in the note's desk rows")
	var built := _built(rows, desk)
	_ok(key in built and before.all(func(k: String) -> bool: return k in built),
		"the scene builds it on the desk among the desk's own (%s)" % str(built))
	var tile: Array = props.offers().filter(func(o: Dictionary) -> bool: return String(o["key"]) == key)
	_ok(not (key in before) and tile.size() == 1 and String(tile[0]["line"]).begins_with("Set out already")
		and not props.add(key).is_empty(),
		"control: it was not on the desk before; on it, the library's shelf says so and will not set it out twice")
	var row: Dictionary = {}
	for r: Variant in props.rows():
		if String(r["key"]) == key:
			row = r
	_ok(String(row.get("name", "")) == CANDLE and (row.get("fields", {}) as Dictionary).has("turn"),
		"the card lists it by its name, with its turn")
	_ok(props.lit().any(func(l: Dictionary) -> bool: return String(l["key"]) == key), "its wick is among what burns on the desk")
	_all_that_light(rows, desk, props)
	_ok(props.set_field(key, "turn", 40.0).is_empty() and is_equal_approx(float(desk.thing_turns().get(key, 0.0)), 40.0),
		"its turn is set on the card")
	_ok(not props.add(SetStock.KEPT + "nothing kept").is_empty(), "control: a prop the library does not have is refused")
	_ok(props.remove(key).is_empty() and not (key in _built(rows, desk))
		and not String(props.offers().filter(func(o: Dictionary) -> bool: return String(o["key"]) == key)[0]["line"])
			.begins_with("Set out already"), "its × takes it off the desk, and the shelf offers it as any other")


## EVERYTHING THAT THROWS LIGHT IS ON THE ENVIRONMENT'S LIST, however its prop writes it: a flame as `wick`, as a number of
## `wicks`, as where each of its `wicks` stands, in a group, or a part's own `light` - each set on the desk is listed, what burns
## said to burn, and the scene burns exactly the ones listed as burning. The control: a prop with neither is not listed.
func _all_that_light(rows: PartRows, desk: TopRows, props: TopProps) -> void:
	var jar := [[0, 0], [4.0, 0, 0.3], [4.0, 6.0, 0.4], [0, 6.0]]
	var made := {
		"a test jar of three wicks": [{"shape": "lathe", "material": "wax", "wicks": 3, "profile": jar}],
		"a test jar of placed wicks": [{"shape": "lathe", "material": "wax", "wicks": [[-1.5, 0.0], [1.5, 0.0]], "profile": jar}],
		"a test candle in a group": [{"parts": [{"shape": "lathe", "material": "wax", "wick": true, "profile": jar}]}],
		"a test glow": [{"shape": "lathe", "material": "wax", "profile": jar, "light": {"strength": 0.5}}],
		"a test stone": [{"shape": "lathe", "material": "wax", "profile": jar}]}
	var burns := {"a test jar of three wicks": true, "a test jar of placed wicks": true, "a test candle in a group": true,
		"a test glow": false}
	for name: Variant in made:
		ThingLibrary.keep({"name": name, "parts": made[name]}, {"wax": {"kind": "wax", "color": "#f5f2eb"}}, "made for a test")
	props.library.refresh()
	for name: Variant in made:
		_ok(props.add(SetStock.KEPT + String(name)).is_empty(), "%s is set on the desk" % name)
	var listed := {}
	for l: Variant in props.lit():
		listed[String(l["key"])] = bool((l as Dictionary).get("burns", false))
	for name: Variant in burns:
		var k := SetStock.KEPT + String(name)
		_ok(listed.has(k) and listed[k] == burns[name], "%s is on the Environment's list of lights, %s"
			% [name, "burning" if burns[name] else "shining"])
	_ok(not listed.has(SetStock.KEPT + "a test stone"), "control: a prop with no flame and no light is not listed")
	# the scene: what it burns is what the list says burns, and every prop set out stands on the desk
	var got := DressedTop.generate({"look": _scene_look(rows, desk), "seed": desk.top_seed()}, desk.told)
	var burning := {}
	var set := {"rigs": {}, "roles": {}, "fixtures": got["fixtures"]}
	for t: Dictionary in got["things"]:
		set["rigs"][t["key"]] = PropRig.new(t["made"])
		set["roles"][t["key"]] = t["role"]
	for t: Dictionary in SetPart.burning_of(set):
		burning[String(t["key"])] = true
	var stood: Array = (got["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	(got["root"] as Node).free()
	var agree := true
	for k: Variant in listed:
		agree = agree and (bool(listed[k]) == burning.has(k) or not String(k).begins_with(SetStock.KEPT))
	for k: Variant in burning:
		agree = agree and listed.get(k, false) == true
	_ok(agree, "the scene burns what the list says burns (%s; %s)" % [str(burning.keys()), str(listed)])
	for name: Variant in made:
		_ok(SetStock.KEPT + String(name) in stood, "%s stands on the desk, set where it found room" % name)
	for name: Variant in made:
		props.remove(SetStock.KEPT + String(name))


## How tall the scene builds thing [param key] (m), -1 where it builds none.
func _tall(rows: PartRows, desk: TopRows, key: String) -> float:
	var got := DressedTop.generate({"look": _scene_look(rows, desk), "seed": desk.top_seed()}, desk.told)
	var tall := -1.0
	for t: Variant in got["things"]:
		if String(t["key"]) == key:
			tall = (t["made"]["size"] as AABB).size.y
	(got["root"] as Node).free()
	return tall


func _kept_refined(rows: PartRows, desk: TopRows, props: TopProps) -> void:
	var key := SetStock.KEPT + CANDLE
	props.add(key)
	var asked := [0]
	var count := func() -> void: asked[0] += 1
	desk.redress.connect(count)
	props.rows()
	await get_tree().process_frame
	var quiet := int(asked[0])
	var was := _tall(rows, desk, key)
	var taller := {"name": CANDLE, "parts": [{"shape": "lathe", "material": "wax", "wick": true,
		"profile": [[0, 0], [3.0, 0, 0.3], [3.0, 26.0, 0.4], [0, 26.0]]}]}
	var why: Array = []
	var i := ThingLibrary.add_version(CANDLE, taller, {"wax": {"kind": "wax", "color": "#f5f2eb"}}, "taller", "a test", why)
	_ok(i >= 0 and ThingLibrary.use_version(CANDLE, i).is_empty(), "the kept candle is refined: a taller version, used (%s)"
		% str(why))
	props.rows()
	await get_tree().process_frame
	var now := _tall(rows, desk, key)
	_ok(quiet == 0 and int(asked[0]) == 1 and now > was * 1.3,
		"refined while it stands on the desk, the playing desk is dressed again, once, with the version used (%.3f m from %.3f; asked %d)"
			% [now, was, int(asked[0])])
	props.rows()
	await get_tree().process_frame
	_ok(int(asked[0]) == 1, "control: nothing refined since, the desk is not dressed again")
	desk.redress.disconnect(count)
	props.remove(key)


func _designed() -> void:
	var words := "a brass hourglass"
	var said := DressedTop.said("desk")
	var scene := String(said["scene"])
	var free := RoleDesign.thing_row(words, String(said["thing"]), said["tall"])
	var asked := String(RoleDesign.prompt(words, scene, [], {}, PackedStringArray(), free)["prompt"])
	_ok(words in asked and scene in asked and not ("WHAT THE SCENE WORKS ON IT" in asked),
		"a new prop's designer is told the author's words and the desk, and nothing the scene works on it")
	var answer := JSON.stringify({"name": "an hourglass", "line": "A brass hourglass.",
		"thing": {"parts": [{"shape": "box", "size": [4, 9, 4], "material": "brass"}]},
		"materials": {"brass": {"kind": "metal", "color": "#b08d3c"}}})
	var got := RoleDesign.answer(words, answer, free)
	_ok(String(got.get("name", "")) == "an hourglass" and got.get("thing") is Dictionary, "its answer is taken as a prop (%s)"
		% str(got.keys()))
	var role := "bound_book"
	_ok("WHAT THE SCENE WORKS ON IT" in String(RoleDesign.prompt(role, scene)["prompt"])
		and RoleDesign.answer(role, answer).has("lacks"),
		"control: a role's designer is told what the scene works, and the same answer lacks it")


## Where the scene stands each thing of the note's rows, and how large: kind -> `[its middle and turn (x, z, radians), its
## node's scale]`.
func _stood(rows: PartRows, desk: TopRows) -> Dictionary:
	var doc := {}
	for k: Variant in ["things", "makes", "card_text", "top"]:
		var v: Variant = rows.value("desk_look", k)
		if v != null and not (v is Dictionary and (v as Dictionary).is_empty()) and not (v is String and String(v).is_empty()):
			doc[k] = v
	# (each thing's turn, place and size its own, handed by name as a show's document has them, [method TopRows.picks])
	var picks := desk.picks()
	for k: Variant in ["turns", "places", "sizes"]:
		if picks.has(k):
			doc[k] = picks[k]
	var look := DressedTop.of("desk", desk.top_seed(), DressedTop.picks_of("desk", doc, {}), desk.told)
	var got := DressedTop.generate({"look": look, "seed": desk.top_seed()}, desk.told)
	var out := {}
	for t: Variant in got["things"]:
		var n: Node3D = t["made"]["node"]
		if n.has_meta("at"):
			out[String(t["key"])] = [n.get_meta("at"), n.scale.x]
	(got["root"] as Node).free()
	return out


## Whether every thing of [param was] but [param but] stands in [param now] where it stood, turned as it was.
func _same(was: Dictionary, now: Dictionary, but: String) -> bool:
	for k: Variant in was:
		if k == but:
			continue
		if not now.has(k):
			return false
		var a: Vector3 = was[k][0]
		var b: Vector3 = now[k][0]
		if Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) > 0.0005 or absf(angle_difference(a.z, b.z)) > 0.001:
			return false
	return true


func _placed(rows: PartRows, desk: TopRows, props: TopProps) -> void:
	var key := "mug"
	var was := _stood(rows, desk)
	var other := ""
	for k: Variant in was:
		if k != key and other.is_empty() and not bool(DressedTop.stock("desk").row_of(k).get("aims", false)):
			other = k
	# right on top of another thing: the packer, asked, would move that one away
	var on: Vector3 = was[other][0]
	var want := Vector2(on.x, on.y)
	_ok(props.set_field(key, "x", want.x).is_empty() and props.set_field(key, "z", want.y).is_empty()
		and props.set_field(key, "size", 1.5).is_empty(), "the mug is placed and sized on its entry")
	var now := _stood(rows, desk)
	var at_now: Vector3 = now[key][0]
	_ok(Vector2(at_now.x, at_now.y).distance_to(want) < 0.0005 and is_equal_approx(float(now[key][1]), float(was[key][1]) * 1.5)
		and absf(angle_difference(at_now.z, (was[key][0] as Vector3).z)) < 0.001,
		"the scene stands it where it was put, as large as set, turned as it was (%s, %.2f times)"
			% [str(want), float(now[key][1]) / float(was[key][1])])
	_ok(_same(was, now, key), "every other thing stays where it stood, turned as it was - the %s it was put on too" % other)
	# the control, on rows of its own: the same place written with nothing held
	var raw := TopRows.new("letter", func() -> int: return desk.top_seed())
	raw.told = desk.told
	raw.apply({"seed": desk.top_seed(), "things": desk.things_on()})
	raw._place([[key, "at", [want.x, want.y]]])
	var raw_look := DressedTop.of("desk", raw.top_seed(),
		DressedTop.picks_of("desk", raw.picks().merged({"things": raw.things_on()}), {}),
		desk.told)
	var raw_got := DressedTop.generate({"look": raw_look, "seed": raw.top_seed()}, desk.told)
	var raw_moved := true
	for t: Variant in raw_got["things"]:
		if String(t["key"]) == other:
			var at: Vector3 = (t["made"]["node"] as Node3D).get_meta("at")
			raw_moved = Vector2(at.x, at.y).distance_to(want) > 0.005
	(raw_got["root"] as Node).free()
	raw.free()
	_ok(raw_moved, "control: the same place written with nothing held, the packer moves the %s out of its way" % other)
	# (what stood is the note's desk again, not the control's)
	_stood(rows, desk)
	var row: Dictionary = props.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == key)[0]
	_ok((row["values"] as Dictionary).has("x") and (row["values"] as Dictionary).has("z")
		and is_equal_approx(float(row["values"]["size"]), 1.5) and (row["fields"] as Dictionary).has("size"),
		"its entry says where and how large")
	var reach := desk.reach()
	_ok(props.set_field(key, "x", 50.0).is_empty() and (_stood(rows, desk)[key][0] as Vector3).x <= reach.end.x + 1e-4,
		"a place past the desk is held to where things may lie")
	var far := reach.position.y
	_ok(far < (TOLD["reach"] as Rect2).position.y - 0.05 and props.set_field(key, "z", far).is_empty()
		and absf((_stood(rows, desk)[key][0] as Vector3).y - far) < 0.0005,
		"a hand reaches the whole top, past where the desk's number lays things (%.2f m back, the packer's %.2f)"
			% [far, (TOLD["reach"] as Rect2).position.y])
	_ok(props.set_field(key, "size", null).is_empty() and is_equal_approx(float(_stood(rows, desk)[key][1]), float(was[key][1]))
		and _same(was, _stood(rows, desk), key), "unset, it is its own size again, the rest still where they stood")
	# put where the open book lies, it stands there all the same (control: on a desk whose book covers everything, what the
	# desk's number laid is taken off and what a hand placed is not)
	props.set_field(key, "x", 0.0)
	props.set_field(key, "z", 0.0)
	var under := _stood(rows, desk)
	_ok(under.has(key) and Vector2((under[key][0] as Vector3).x, (under[key][0] as Vector3).y).length() < 0.0005,
		"placed where the open book lies, it stands where it was put")
	var all := TopRows.new("letter", func() -> int: return desk.top_seed())
	all.told = desk.told.merged({"clear": [10.0, 10.0]}, true)
	all.apply({"seed": desk.top_seed(), "things": desk.things_on()})
	all._place([[key, "at", [0.0, 0.0]]])
	var all_look := DressedTop.of("desk", all.top_seed(),
		DressedTop.picks_of("desk", all.picks().merged({"things": all.things_on()}), {}),
		all.told)
	var all_got := DressedTop.generate({"look": all_look, "seed": all.top_seed()}, all.told)
	var left: Array = (all_got["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	(all_got["root"] as Node).free()
	all.free()
	_ok(left == [key], "control: under a book that covers the whole desk, only what a hand placed is left (%s)" % str(left))
	_stood(rows, desk)
	# each way is set and unset on its own: Depth unset goes back where the thing was held, Across staying the hand's
	props.set_field(key, "x", want.x)
	props.set_field(key, "z", want.y)
	var both: Dictionary = props.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == key)[0]["values"]
	props.set_field(key, "z", null)
	var one: Dictionary = props.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == key)[0]["values"]
	var half: Vector3 = _stood(rows, desk)[key][0]
	_ok(both.has("x") and both.has("z") and one.has("x") and not one.has("z") and absf(half.x - want.x) < 0.0005
		and absf(half.y - (was[key][0] as Vector3).y) < 0.0005,
		"Depth unset, it goes back in depth where it stood and stays across where it was put (%s)" % str(Vector2(half.x, half.y)))
	props.set_field(key, "x", null)
	var none: Dictionary = props.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == key)[0]["values"]
	var home := _stood(rows, desk)
	_ok(not none.has("x") and not none.has("z") and _same(was, home, "") and desk.thing_places().has(key),
		"Across unset too, every thing stands where it first stood, still held there")
	# (the desk as its number lays it again, for the checks after)
	for k: Variant in desk.thing_places().keys():
		desk.set_thing_place(String(k), null)
	for k: Variant in desk.thing_turns().keys():
		desk.set_turn(String(k), null)


func _coded(rows: PartRows, desk: TopRows, props: TopProps) -> void:
	_ok(not rows.drawn("desk_look", "seed") and rows.drawn("desk_look", "card_text"),
		"the Format card draws no control for the desk's number (control: it draws the cards' words')")
	var plain := desk.code()
	props.set_field("mug", "turn", 35.0)
	props.set_field("mug", "z", desk.reach().position.y + 0.08)
	props.set_field("mug", "size", 0.8)
	props.set_field(TopProps.ITSELF, "made", "stone")
	var code := desk.code()
	var desk_row: Dictionary = props.rows()[0]
	_ok(code != plain and String((desk_row["values"] as Dictionary).get("code", "")) == code
		and (desk_row["fields"] as Dictionary).has("code"), "a value set by hand changes the code on the desk's own entry (%s)"
			% code)
	# the code read into another desk's rows sets the same desk
	var other := TopRows.new("letter", func() -> int: return 7)
	other.told = desk.told
	var why := other.props().set_field(TopProps.ITSELF, "code", code)
	var a := desk.picks()
	var b := other.picks()
	_ok(why.is_empty() and other.code() == code and int(b["desk"]) == int(a["desk"]) and b["things"] == a["things"]
		and b.get("turns") == a.get("turns") and b.get("places") == a.get("places") and b.get("sizes") == a.get("sizes")
		and b.get("top") == a.get("top"),
		"the code read into another desk sets the same desk: number, things, turns, places, sizes, top (%s)" % why)
	var bad := code.substr(0, code.length() - 2) + ("0" if not code.ends_with("0") else "1") + code.substr(code.length() - 1)
	_ok(not other.set_code(bad).is_empty() and not other.set_code("hello").is_empty() and other.code() == code,
		"control: a code mistyped is refused and changes nothing")
	# Roll: another number, everything set kept
	var number := desk.top_seed()
	var things := desk.things_on()
	_ok(props.act(TopProps.ITSELF, "roll").is_empty() and desk.top_seed() != number and desk.things_on() == things
		and is_equal_approx(float(desk.thing_turns()["mug"]), 35.0) and is_equal_approx(float(desk.thing_sizes()["mug"]), 0.8)
		and desk.thing_places().has("mug") and String(desk.own_spec().get("made", "")) == "stone" and desk.code() != code,
		"Roll draws another number and keeps what is on the desk and everything set (%d from %d)" % [desk.top_seed(), number])
	other.props().settle()
	other.free()
	# (the desk as it was, for the checks after: its number, and nothing set)
	desk.set_seed(number)
	for k: Variant in desk.thing_places().keys():
		desk.set_thing_place(String(k), null)
	for k: Variant in desk.thing_turns().keys():
		desk.set_turn(String(k), null)
	props.set_field("mug", "size", null)
	props.act(TopProps.ITSELF, "own")
