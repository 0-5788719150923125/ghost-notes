extends "res://tests/probe_case.gd"

## The test of where things stand on the card table, how bright its candles may be, how they flicker, and that cards go round what
## stands. Over many seeds, on a fixture of its own:
##
##   tests/run_boot_probe.sh tests/world/table_place_check.gd 1800
##   ... 300 --bench    (the bench alone)
## Tier: scenario - tables stood and lit over many seeds; run by `scripts/check.sh --scenario`, or by `--for` when its own folder
## changed.
##
## (1800 s: every episode it loads plans its shuffle, a wash of the whole 78-card deck, some 2 s a plan.) A boot probe (the format
## reaches the Director); no GPU needed - placement is projection arithmetic and the cloth's lightness is read from its file.
##
##   - every candle a look asks for stands, up to the most a look may ask for; a set dresser's table stands nearly whole - on the
##     cloth, off everywhere the cards go, nothing standing in another, no group in front of another in the picture;
##   - no lit thing nearer the reader than the middle of the table, all wholly in the frame; any other thing never cut by the
##     frame's top, mostly in it - and some cut by its side;
##   - A SET UNLIKE IT, from rows alone (tests/fixtures/shows/bench.json: a long narrow bench with no cloth, its own tools, seen
##     from a chair at its end) is stood by the same parts and passes the same counts, nothing of the table's in it;
##   - every thing throws a shadow from every light but its own, and a lit thing is one light however many wicks it has;
##   - candles standing together light the cloth no hotter than it takes, all at once - against each at its own limit as the
##     control, which overheats it;
##   - in a wash no card passes through anything standing, and every card still ends in the deck - against the same washes given
##     the whole room of a bare table, which must cross;
##   - no candle is brighter than the cloth allows ([constant SetLight.HEAT]), the key is a candle only where its cloth can
##     take [constant SetLight.KEY_MIN], and every candle and the lamp throw shadows. Two-sided: on a pale cloth the lamp must
##     be the key, on a dark one a candle at [constant SetLight.KEY_ENERGY];
##   - no two flames keep time: each its own tempo, its drafts its own (control: one tempo for all); the room's out-of-shot
##     candles are out of shot, throw no shadows, and flicker too;
##   - the reader's eye: a tripod unless the Camera card's table camera has a Sway, when it turns about its lens and the eye stays
##     (control: at 0 it is the episode's own camera);
##   - the outro: lit while the voice speaks, fading to black after its last word; opening on its title, the channel's name over
##     the intro and never again; the table out of focus all the while the name is up, the blur lifting as the focus pulls and off
##     for the reading - a box's reading as a deck's, though a box is never shuffled (control: its shuffle time is none); and
##     opening on nothing (a note's default), no name and the table sharp throughout.

const DIR := "user://table_place_check"
const SEEDS := 10
## The cloth the things are judged on (meters).
const CLOTH := Vector2(1.2, 0.72)

## A set table as a set dresser writes one: groups, lone things, two lit candles and a third in a
## holder, things wide and low beside the cards (where a wash reaches them).
const SET_TABLE := {"materials": {"brass": {"kind": "metal", "color": "#b48a43"}, "wax": {"kind": "wax", "color": "#e8dcc0"},
	"quartz": {"kind": "crystal", "color": "#d8c8f0", "clarity": 0.5}, "clay": {"kind": "ceramic", "color": "#8a5a3a"},
	"leather": {"kind": "leather", "color": "#5a3a2a"}, "glass": {"kind": "glass", "color": "#cfe0e0"}},
	"things": [
		{"name": "a taper in a brass stick", "place": "back left", "group": "light", "parts": [
			{"shape": "lathe", "profile": [[0, 0], [3.5, 0], [3.5, 0.6], [1, 1], [0.9, 4], [1.4, 4.4], [0, 4.4]],
				"material": "brass"},
			{"shape": "lathe", "profile": [[0, 0], [1, 0], [1, 7], [0, 7]], "at": [0, 4.4, 0], "material": "wax", "wick": true}]},
		{"name": "a quartz cluster", "place": "back left", "group": "light", "parts": [
			{"shape": "cluster", "count": 7, "radius": 3, "length": [1.5, 4], "material": "quartz"}]},
		{"name": "two pillars", "place": "back right", "group": "pair", "parts": [
			{"shape": "lathe", "profile": [[0, 0], [2.2, 0], [2.2, 6], [0, 6]], "material": "wax", "wick": true,
				"copies": {"line": {"count": 2, "step": [5, 0, 1]}}}]},
		{"name": "a clay bowl", "place": "right", "parts": [
			{"shape": "lathe", "profile": [[0, 0], [3, 0], [6, 3.5], [6.3, 3.7], [5.8, 3.5], [2.8, 0.5], [0, 0.5]],
				"material": "clay"}]},
		{"name": "a leather book", "place": "left", "turn": 20, "parts": [
			{"shape": "box", "size": [14, 3, 10], "round": 0.4, "material": "leather"}]},
		{"name": "a crystal ball on a stand", "place": "back", "parts": [
			{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 1], [2, 1.6], [0, 1.6]], "material": "brass"},
			{"shape": "ball", "size": [6, 6, 6], "at": [0, 1.2, 0], "material": "glass"}]},
		{"name": "scattered coins", "place": "by the deck", "parts": [
			{"shape": "lathe", "profile": [[0, 0], [1.2, 0], [1.2, 0.2], [0, 0.2]], "material": "brass",
				"copies": {"scatter": {"count": 5, "radius": 4}}}]},
	]}
## Three candles in one group, where their pools overlap.
const TOGETHER := {"materials": {"wax": {"kind": "wax", "color": "#e8dcc0"}}, "things": [
	{"name": "a tall pillar", "place": "back left", "group": "c",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [2.4, 0], [2.4, 9], [0, 9]], "material": "wax", "wick": true}]},
	{"name": "a pillar", "place": "back left", "group": "c",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [2.4, 0], [2.4, 7], [0, 7]], "material": "wax", "wick": true}]},
	{"name": "a short pillar", "place": "back left", "group": "c",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [2.4, 0], [2.4, 5], [0, 5]], "material": "wax", "wick": true}]},
	]}

## The words timed as the table look probe times them ([method LookProbe.timeline]).
const LookProbe := preload("res://tests/world/table_look_probe.gd")

var format: EpisodeSetPart
## What the sweep stands things at: the places and the recipe of that name, and the stretch things may lie on (x by z).
var _at := "table"
var _ground := Rect2(-CLOTH.x * 0.5, -0.02 - CLOTH.y * 0.5, CLOTH.x, CLOTH.y)
## The cards dealt on its table ([DealtPart]), beside it in its format.
var cards_part: DealtPart
var subs: Subtitles
var _script := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_fixture()
	var stage := SubViewport.new()
	stage.size = Vector2i(640, 360)
	stage.own_world_3d = true
	add_child(stage)
	Director.detach()
	format = EpisodeSetPart.made("table")
	cards_part = format.format.part_by("dealt") as DealtPart
	format.format.mount(stage)
	Director.attach(stage, format.format)
	Director.hold(true)
	subs = preload("res://src/show/subtitles.gd").new()
	add_child(subs)
	format.format.bind_captions(subs)
	_script = MarkedScript.of("table").compose([{"kind": "shuffle", "card": 0, "text": "Shuffle the deck."},
		{"kind": "draw", "card": 1, "text": "One."}, {"kind": "draw", "card": 2, "text": "Two."},
		{"kind": "draw", "card": 3, "text": "Three."}, {"kind": "spread", "card": 0, "text": "Done."}])

	if OS.get_cmdline_user_args().has("--bench"):
		_bench(stage)
		_end()
		return

	print("where the candles stand (2, a look's usual)")
	var a := _sweep("half", 2)
	_ok(a["candles"] == 2 * SEEDS, "every candle stands (%d/%d)" % [a["candles"], 2 * SEEDS])
	_ok(a["front"] == 0, "none in front of the middle (%d)" % a["front"])
	_ok(a["out"] == 0, "all wholly in the frame (%d)" % a["out"])
	_ok(a["overlap"] == 0, "none in front of another (%d)" % a["overlap"])
	print("where the candles stand (the most a look may ask for)")
	var b := _sweep("half", LayoutPlacer.limits("table").lit)
	_ok(b["candles"] == LayoutPlacer.limits("table").lit * SEEDS, "every candle stands (%d/%d)"
		% [b["candles"], LayoutPlacer.limits("table").lit * SEEDS])
	_ok(b["front"] == 0 and b["out"] == 0 and b["overlap"] == 0,
		"none in front, out of frame or overlapping (%d, %d, %d)" % [b["front"], b["out"], b["overlap"]])

	print("a set table: things in groups, candles among them")
	var set := _sweep("dark", 2, SET_TABLE)
	var wanted := (SET_TABLE["things"] as Array).size() * SEEDS
	_ok(set["things"] >= wanted * 0.9, "nearly every thing finds room (%d of %d)" % [set["things"], wanted])
	_ok(set["flames"] == 3 * SEEDS, "every wick burns (%d of %d)" % [set["flames"], 3 * SEEDS])
	_ok(set["candles"] == 2 * SEEDS, "each lit thing is one light, the pair of pillars too (%d of %d)"
		% [set["candles"], 2 * SEEDS])
	_ok(set["off_cloth"] == 0 and set["on_cards"] == 0, "all on the cloth, none where the cards go (%d off, %d on)"
		% [set["off_cloth"], set["on_cards"]])
	_ok(set["touching"] == 0, "none standing in another (%d)" % set["touching"])
	_ok(set["out"] == 0 and set["overlap"] == 0,
		"lit things wholly in the frame, the rest mostly, no group in front of another (%d, %d)" % [set["out"], set["overlap"]])
	# two-sided: a table pushed out to its sides runs off the frame now and then
	_ok(set["cut"] > 0, "some things run off the frame's side (%d)" % set["cut"])
	_ok(set["front"] == 0, "no lit thing in front of the middle (%d)" % set["front"])
	_ok(set["own_shadow"] == 0 and set["no_shadow"] == 0, "every thing in every flame's shadows but its own (%d own, %d left out)"
		% [set["own_shadow"], set["no_shadow"]])

	print("a bench, from rows alone")
	_bench(stage)

	print("candles standing together")
	var tg := _sweep("half", 0, TOGETHER)
	_ok(tg["candles"] == 3 * SEEDS, "the three stand (%d of %d)" % [tg["candles"], 3 * SEEDS])
	_ok(tg["over_joint"] == 0, "the cloth under all of them at once is never hotter than it takes (%d tables over)"
		% tg["over_joint"])
	_ok(tg["alone_over"] > SEEDS / 2, "control: each at its own limit, candles together overheat it (%d of %d tables)"
		% [tg["alone_over"], SEEDS])

	print("cards go round what stands")
	var w := _cards_go_round(SET_TABLE)
	_ok(w["near"] > 0, "the washes bring cards up to the things (%d samples within 3 cm)" % w["near"])
	_ok(w["through"] == 0, "no card passes through a thing (%d of %d samples)" % [w["through"], w["samples"]])
	_ok(w["through_off"] > 0, "control: given the whole room, cards cross the things (%d samples)" % w["through_off"])
	_ok(w["home"] == w["cards"], "every card still ends in the deck (%d of %d)" % [w["home"], w["cards"]])

	print("the instrument")
	var spot := Vector3(0.25, 0.0, -0.15)
	_ok(not _inside(_box_rect(Vector3(0.0, 0.0, -0.2), 0.8, 0.1)), "a thing wider than the frame is out of it")
	_ok(_box_rect(spot, 0.02, 0.1).intersects(_box_rect(spot + Vector3(0.01, 0, 0), 0.02, 0.1)),
		"two things on one spot overlap in the picture")

	print("how bright a candle may be")
	_ok(a["over_cap"] == 0 and b["over_cap"] == 0, "no candle brighter than its cloth allows (%d, %d)"
		% [a["over_cap"], b["over_cap"]])
	_ok(a["bad_key"] == 0 and b["bad_key"] == 0, "the key stands where its cloth can take it (%d, %d)"
		% [a["bad_key"], b["bad_key"]])
	_ok(a["casters"] == 0 and b["casters"] == 0, "every candle and the lamp throw shadows (%d, %d tables not)"
		% [a["casters"], b["casters"]])
	_ok(b["own_shadow"] == 0, "no candle shadows its own base (%d)" % b["own_shadow"])
	_ok(b["no_shadow"] == 0, "every candle stands in the other flames' light, shadow and all (%d left out)" % b["no_shadow"])
	_ok(a["old_over"] > 0, "control: the retired key (nearest the middle, full light) breaks the cap here (%d seeds)"
		% a["old_over"])
	var pale := _sweep("pale", 2)
	_ok(pale["lamp_keys"] == SEEDS, "a pale cloth: the lamp is the key every time (%d/%d)" % [pale["lamp_keys"], SEEDS])
	var dark := _sweep("dark", 2)
	_ok(dark["full_keys"] == SEEDS, "a dark cloth: a candle is the key at full light every time (%d/%d)"
		% [dark["full_keys"], SEEDS])

	print("a pale stripe behind the candles (the blanket that blew out)")
	var st := _sweep("stripe", 2)
	_ok(st["over_cap"] == 0, "no candle brighter than the stripe allows (%d)" % st["over_cap"])
	_ok(st["heat_at"] < st["heat_aim"] * 0.8 and SEEDS - st["lamp_keys"] >= int(SEEDS * 0.75),
		"candles keep off the stripe: the cloth by them %.2f, at their zones' middles %.2f (a candle the key %d/%d)"
		% [st["heat_at"], st["heat_aim"], SEEDS - st["lamp_keys"], SEEDS])
	# the measure itself, at the stripe's near edge: the hottest spot of the cloth round a candle, not its average
	var edge := Vector3(0.27, 0.0, (0.26 - 0.5) * CLOTH.y + BuiltTop.ORIGIN.y)
	var old_cap := 0.27 / maxf(_mean_lum(edge, 0.1), 0.02)
	var new_cap := SetLight.HEAT / maxf(format._light_part._heat(edge, 0.13), 0.05)
	_ok(old_cap >= SetLight.KEY_ENERGY and new_cap < SetLight.KEY_MIN,
		"control: by the stripe the average allowed a key (%.2f), the hottest spot does not (%.2f)" % [old_cap, new_cap])

	print("how they flicker")
	_flicker()

	print("the room past the table")
	_backdrop()
	print("the camera, held")
	_held()
	print("the outro")
	_outro()
	_end()


func _end() -> void:
	Director.hold(false)
	Director.detach()
	Files.remove_tree(DIR)
	print("table_place_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## [param text] kept at [param path] in the test's own scratch, its folder made where it is missing ([method Files.write_text]).
func _put(path: String, text: String) -> void:
	var why := Files.write_text(path, text)
	if not why.is_empty():
		_ok(false, "the fixture's %s is kept: %s" % [path.get_file(), why])

## Build the table for [constant SEEDS] seeds on the [param cloth] fixture and count. Its things
## are [param table] (a set dresser's reply), or the look's [param candles] alone when empty.
func _sweep(cloth: String, candles: int, table := {}, staging := {}) -> Dictionary:
	var dir := DIR.path_join(cloth)
	var tf := dir.path_join("table.json")
	if not table.is_empty():
		_put(tf, JSON.stringify(table))
	elif FileAccess.file_exists(tf):
		Files.remove(tf)
	var cards: Array = []
	for i in 3:
		cards.append({"key": "c%d" % i, "name": "Card %d" % i, "numeral": str(i), "reversed": false,
			"jumper": false, "position": {}, "booklet": {}, "art": ""})
	var n := {"candles": 0, "flames": 0, "front": 0, "out": 0, "overlap": 0, "over_cap": 0, "bad_key": 0,
		"casters": 0, "old_over": 0, "lamp_keys": 0, "full_keys": 0, "heat_at": 0.0, "heat_aim": 0.0,
		"own_shadow": 0, "no_shadow": 0, "things": 0, "off_cloth": 0, "on_cards": 0, "touching": 0,
		"over_joint": 0, "alone_over": 0, "behind": 0, "lit_things": 0, "cut": 0}
	for s in range(1, SEEDS + 1):
		var doc := {"show": "place-check", "seed": s, "dir": dir, "images": {"surface": dir.path_join("surface.png")},
			"plan": {"look": {"candles": candles}, "staging": staging}, "cards": cards if staging.is_empty() else []}
		subs.document = {"source": _script if staging.is_empty() else "", "title": "Place Check", "table": doc}
		format._key = ""
		format._ensure_doc()
		var things: Array = format.placer.on_table
		n["things"] += things.size()
		for th: Variant in things:
			var t: Dictionary = th
			var node: Node3D = t["node"]
			var r: Rect2 = t["rect"]
			# a lit thing wholly in the frame; any other never cut by its top, and SEEN_LEAST of it shown
			var shown := r.intersection(Rect2(0.0, 0.0, 1.0, 1.0)).get_area() / maxf(r.get_area(), 1e-9)
			if int(t["lit"]) > 0:
				n["out"] += 0 if _inside(r) else 1
			else:
				n["out"] += 0 if r.position.y >= 0.0 and shown \
					>= float(Layout.recipe(_at)["place"]["zones"]["seen"]["least"]) - 0.001 else 1
				n["cut"] += 0 if _inside(r) else 1
			if int(t["lit"]) > 0:
				n["lit_things"] += 1
				n["front"] += 1 if node.position.z > format._plan.dealt.pile.middle.z + 0.001 else 0
			for q in (t["outline"] as PackedVector2Array):
				if not _ground.has_point(q):
					n["off_cloth"] += 1
					break
			for k: Variant in format.kept_clear(format.placer.apart()):
				if Geo.within(t["outline"], Geo.of_rect(k as Rect2), 0.0):
					n["on_cards"] += 1
		for i in things.size():
			for j in range(i + 1, things.size()):
				var a: Dictionary = things[i]
				var b: Dictionary = things[j]
				if Geo.within(a["outline"], b["outline"], 0.0):
					n["touching"] += 1
				if String(a["group"]) != String(b["group"]) and (a["rect"] as Rect2).intersects(b["rect"] as Rect2):
					n["overlap"] += 1
		n["candles"] += format._lights.size()
		for l: Variant in format._lights:
			n["flames"] += ((l as Dictionary)["flames"] as Array).size()
		# the light: the holder under each wick is left out of its own shadows;
		# separate accessories in that thing still catch and cast its light
		for th: Variant in things:
			var t: Dictionary = th
			for i in format._lights.size():
				var mask: int = ((format._lights[i] as Dictionary)["light"] as OmniLight3D).shadow_caster_mask
				for m: Variant in t["meshes"]:
					var cast := (mask & (m as MeshInstance3D).layers) != 0
					if (t["lights"] as Array).has(i) and cast and (m as MeshInstance3D).layers != SetLight.THINGS:
						n["own_shadow"] += 1
					elif not (t["lights"] as Array).has(i) and not cast:
						n["no_shadow"] += 1
		# how pale the cloth is by each candle, against at the spot its zone aims for
		for th: Variant in things:
			var t: Dictionary = th
			if int(t["lit"]) == 0:
				continue
			var p: Vector3 = (t["node"] as Node3D).position
			var aim := NamedPlaces.of(_at).aim(String(t["place"]), format._plan.dealt.pile.side)
			n["heat_at"] += format._light_part._heat(Vector3(p.x, 0.0, p.z), SetLight.HEAT_H)
			n["heat_aim"] += format._light_part._heat(Vector3(aim.x, 0.0, aim.y), SetLight.HEAT_H)
		# The cloth under all the flames at once, cell by cell - and, as the control, under each alone at its own limit: the key
		# (nearest the middle of those whose cloth can take it) at full light, the rest at the fill, each capped by its own cloth
		var total := {}
		var alone := {}
		var fields: Array = []
		var old_key := -1
		var old_best := INF
		for i in format._lights.size():
			var fd: Dictionary = format._lights[i]
			var base: Vector3 = fd["base"]
			var lb: Vector3 = fd["light_base"]
			var field := format._light_part._heat_field(Vector3(base.x, 0.0, base.z), lb.y)
			fields.append(field)
			var d := (base * Vector3(1, 0, 1)).length()
			if SetLight.HEAT / maxf(SetLight._field_max(field), 0.05) >= SetLight.KEY_MIN and d < old_best:
				old_best = d
				old_key = i
		for i in format._lights.size():
			var field: Dictionary = fields[i]
			var own_cap := minf(SetLight.KEY_ENERGY if i == old_key else SetLight.FILL_ENERGY,
				SetLight.HEAT / maxf(SetLight._field_max(field), 0.05))
			for c: Variant in field:
				total[c] = float(total.get(c, 0.0)) + float((format._lights[i] as Dictionary)["energy"]) * float(field[c])
				alone[c] = float(alone.get(c, 0.0)) + own_cap * float(field[c])
		for c: Variant in total:
			if float(total[c]) > SetLight.HEAT + 0.001:
				n["over_joint"] += 1
				break
		for c: Variant in alone:
			if float(alone[c]) > SetLight.HEAT + 0.001:
				n["alone_over"] += 1
				break
		var casters := 1 if format._lamp.shadow_enabled else 0
		var nearest := -1
		var best := INF
		for i in format._lights.size():
			var f: Dictionary = format._lights[i]
			var base: Vector3 = f["base"]
			var lb: Vector3 = f["light_base"]
			var cap := SetLight.HEAT / maxf(format._light_part._heat(Vector3(base.x, 0.0, base.z), lb.y), 0.05)
			if float(f["energy"]) > cap + 0.0001:
				n["over_cap"] += 1
			var light: OmniLight3D = f["light"]
			if light.shadow_enabled:
				casters += 1
			if i == format._light_part._key_flame:
				if float(f["energy"]) < SetLight.KEY_MIN - 0.0001:
					n["bad_key"] += 1
				if absf(float(f["energy"]) - SetLight.KEY_ENERGY * float((f["flames"] as Array).size())) < 0.0001:
					n["full_keys"] += 1
			var d := (base * Vector3(1, 0, 1)).length()
			if d < best:
				best = d
				nearest = i
		if casters != format._lights.size() + 1:
			n["casters"] += 1
		if format._light_part._key_flame < 0:
			n["lamp_keys"] += 1
		if nearest >= 0:
			var nb: Vector3 = (format._lights[nearest] as Dictionary)["base"]
			var nl: Vector3 = (format._lights[nearest] as Dictionary)["light_base"]
			if SetLight.KEY_ENERGY > SetLight.HEAT / maxf(format._light_part._heat(Vector3(nb.x, 0.0, nb.z), nl.y), 0.05):
				n["old_over"] += 1
	if FileAccess.file_exists(tf):
		Files.remove(tf)
	n["heat_at"] = float(n["heat_at"]) / maxf(float(n["lit_things"]), 1.0)
	n["heat_aim"] = float(n["heat_aim"]) / maxf(float(n["lit_things"]), 1.0)
	return n


const BENCH := "res://tests/fixtures/shows/bench.json"


## The bench ([constant BENCH]) stood by the table's own sweep: its files put where data/'s are read, the table's definition with
## its places, its recipe and nothing to deal. The control: it holds what a table's cloth would not.
func _bench(stage: SubViewport) -> void:
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BENCH))
	var seat: Dictionary = told["draws"]
	_ok(Schema.problems(told["places"], NamedPlaces.SCHEMA, "places", Data.catalogs()).is_empty()
		and Schema.problems(seat, Draws.SCHEMA, "draws", Data.catalogs()).is_empty(), "its files are sound (%s %s)" % [
		Schema.problems(told["places"], NamedPlaces.SCHEMA, "places", Data.catalogs()),
			Schema.problems(seat, Draws.SCHEMA, "draws", Data.catalogs())])
	Data._read[Data.path_of("draws", "bench_seat")] = Schema.filled(seat, Draws.SCHEMA)
	NamedPlaces._read["bench"] = NamedPlaces.new(told["places"])
	Layout._recipes["bench"] = told["layout"]
	var def: Dictionary = (Format.REGISTRY["table"] as Dictionary).duplicate(true)
	for p: Dictionary in def["parts"]:
		match String(p["part"]):
			"episode_set":
				p["settings"] = {"places": "bench"}
			"set":
				p["settings"] = {"generator": "written",
					"generated": {"recipe": "bench", "places": "bench", "salt": "bench-things"}}
	var made := Format.assemble(def, Format.new())
	made.key = "table"
	var was := format
	format = made.part_by("episode_set") as EpisodeSetPart
	made.mount(stage)
	made.bind_captions(subs)
	_at = "bench"
	var set: Dictionary = told["set"]
	var size := Vector2(float(set["top"]["size"][0]), float(set["top"]["size"][1])) * 0.01
	_ground = Rect2(BuiltTop.ORIGIN + BuiltTop.TOP_AT - size * 0.5, size)
	var got := _sweep("dark", 0, set, {"source": "none"})
	var many := (set["things"] as Array).size() * SEEDS
	_ok(got["things"] >= many * 0.9 and got["candles"] == SEEDS,
		"nearly every tool finds room, its candle every time (%d of %d, %d)"
		% [got["things"], many, got["candles"]])
	_ok(got["off_cloth"] == 0 and got["touching"] == 0 and got["on_cards"] == 0,
		"all on the bench, none in another nor where the work goes (%d off, %d touching, %d on)"
			% [got["off_cloth"], got["touching"], got["on_cards"]])
	_ok(got["out"] == 0 and got["overlap"] == 0 and got["front"] == 0,
		"seen from its own chair: none out, none in front (%d, %d, %d)"
		% [got["out"], got["overlap"], got["front"]])
	_ok(got["over_cap"] == 0 and got["no_shadow"] == 0, "lit as a table is (%d over, %d unshadowed)"
		% [got["over_cap"], got["no_shadow"]])
	var wide := 0.0
	for th: Dictionary in format.placer.on_table:
		wide = maxf(wide, absf((th["node"] as Node3D).position.x))
	_ok(wide > CLOTH.x * 0.4 and not format.top.built.is_empty() and (format.top.built["layer_mats"] as Array).is_empty(),
		"...farther along than a cloth's middle (%.2f m), and no cloth on it" % wide)
	_ok(format._plan.dealt.places.is_empty() and not was._plan.cam_base.is_equal_approx(format._plan.cam_base),
		"nothing dealt, and another eye than the table's")
	_at = "table"
	_ground = Rect2(-CLOTH.x * 0.5, -0.02 - CLOTH.y * 0.5, CLOTH.x, CLOTH.y)
	format = was
	made.release()
	made.queue_free()
	NamedPlaces._read.erase("bench")
	Layout._recipes.erase("bench")


## Nothing passes through what stands on the table: washes planned over [constant SEEDS] tables of [param table]'s things - every
## card at every sample, its real turned rectangle against every thing's foot - none may cross one (a hair of tolerance), and
## every card still ends in the deck. The control is the same washes given the whole room of a bare table: they must cross, or the
## fixture holds nothing.
func _cards_go_round(table: Dictionary) -> Dictionary:
	var dir := DIR.path_join("dark")
	var tf := dir.path_join("table.json")
	_put(tf, JSON.stringify(table))
	var out := {"samples": 0, "through": 0, "through_off": 0, "home": 0, "cards": 0, "near": 0}
	for s in range(1, SEEDS + 1):
		var doc := {"show": "place-check", "seed": s, "dir": dir, "plan": {"look": {"candles": 2}}, "cards": []}
		subs.document = {"source": _script, "title": "Place Check", "table": doc}
		format._key = ""
		format._ensure_doc()
		for collide: Variant in [true, false]:
			var deck := cards_part.dealt.mixes
			var move := GroupLaws.Link.new("wash", 0.0, 14.0, 0.0, s * 7919)
			deck.room = INF
			if not collide:
				move.tracks = GroupLaws.baked(Data.read("laws", "wash"), format._plan.dealt.pile.count, 14.0, s * 7919,
					{"thick": float(Dealt.row_of(EpisodePlan.DEALT)["pile"]["thick"]), "wide": Dealt.foot_of("cards").x,
						"long": Dealt.foot_of("cards").y, "room_x": 0.5, "room_z": 0.3})
			for i in format._plan.dealt.pile.count:
				for f in 14 * 20 + 1:
					var q := deck.posed(i, float(f) / 20.0, move)
					var card := Layout.footprint(Vector2(q.origin.x, q.origin.z), Dealt.foot_of("cards") * 0.5,
						q.basis.get_euler().y)
					var hit := false
					for st: Variant in format.placer.standing:
						# the foot as it stands, without the margin a card keeps from it, less a hair
						if _sat_strict(card, Geo.grown(st as PackedVector2Array, -LayoutPlacer.FOOT_MARGIN - 0.001)):
							hit = true
							break
					if collide:
						out["samples"] += 1
						out["through"] += 1 if hit else 0
						for st: Variant in format.placer.standing:
							if Geo.within(card, st as PackedVector2Array, 0.03):
								out["near"] += 1
								break
					else:
						out["through_off"] += 1 if hit else 0
				if collide:
					out["cards"] += 1
					var slot := cards_part.dealt.pile.rest(deck.tracks(move).to[i])
					out["home"] += 1 if deck.posed(i, 14.0, move).origin.distance_to(slot.origin) < 0.002 else 0
	Files.remove(tf)
	return out


## Two convex shapes truly overlapping (no gap at all on any axis).
func _sat_strict(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly: Variant in [a, b]:
		var p: PackedVector2Array = poly
		for i in p.size():
			var e := p[(i + 1) % p.size()] - p[i]
			if e.length_squared() < 1e-12:
				continue
			var ax := Vector2(-e.y, e.x).normalized()
			var ra := Geo.span(a, ax)
			var rb := Geo.span(b, ax)
			if ra.x >= rb.y or rb.x >= ra.y:
				return false
	return true


## No two flames keep time: over a minute at 30 frames a second, on [constant SEEDS] tables of four candles, each flame's tempo
## (how often its brightness crosses its own mean) must differ from the others', and their drafts must not come together more than
## chance would bring them. The control is one tempo for all, which must fail.
func _flicker() -> void:
	var dir := DIR.path_join("dark")
	var ratios := PackedFloat32Array()
	var old_ratios := PackedFloat32Array()
	var drafted := 0.0
	var both := 0.0
	var expected := 0.0
	var glows := 0
	var glows_seen := 0
	var glow_shadows := 0
	var glow_moves := 0
	for s in range(1, 13):
		var doc := {"show": "place-check", "seed": s, "dir": dir, "plan": {"look": {"candles": 4}}, "cards": []}
		subs.document = {"source": _script, "title": "Place Check", "table": doc}
		format._ensure_doc()
		var tempos := PackedFloat32Array()
		var old_tempos := PackedFloat32Array()
		var dips: Array = []
		var flames: Array = []
		for l: Variant in format._lights:
			flames.append_array((l as Dictionary)["flames"])
		for f: Variant in flames:
			var fk: Dictionary = (f as Dictionary)["flicker"]
			var series := PackedFloat32Array()
			var old := PackedFloat32Array()
			var dip := PackedByteArray()
			for i in 1800:
				var t := float(i) / 30.0
				var b := format._light_part._flame_at(fk, t).x
				series.append(b)
				dip.append(1 if b < 0.9 else 0)
				var sd := float(fk["seed"])
				old.append(0.7 + 0.45 * (0.5 + 0.5 * format._noise.get_noise_2d(t * 2.3, sd))
					+ 0.18 * (0.5 + 0.5 * format._noise.get_noise_2d(t * 9.0, sd + 31.0)))
			tempos.append(_crossings(series))
			old_tempos.append(_crossings(old))
			dips.append(dip)
		ratios.append(_spread(tempos))
		old_ratios.append(_spread(old_tempos))
		for i in dips.size():
			for j in range(i + 1, dips.size()):
				var pi_ := 0.0
				var pj := 0.0
				var pij := 0.0
				for k in 1800:
					pi_ += (dips[i] as PackedByteArray)[k]
					pj += (dips[j] as PackedByteArray)[k]
					pij += 1.0 if (dips[i] as PackedByteArray)[k] == 1 and (dips[j] as PackedByteArray)[k] == 1 else 0.0
				drafted += (pi_ + pj) / 3600.0
				both += pij / 1800.0
				expected += (pi_ / 1800.0) * (pj / 1800.0)
		for g: Variant in format._light_part._glows:
			glows += 1
			glows_seen += 1 if format._light_part._in_shot((g as Dictionary)["base"]) else 0
			glow_shadows += 1 if ((g as Dictionary)["light"] as OmniLight3D).shadow_enabled else 0
			var e0 := format._light_part._flame_at((g as Dictionary)["flicker"], 3.0).x
			var moved := false
			for i in 60:
				if absf(format._light_part._flame_at((g as Dictionary)["flicker"], 3.0 + float(i) * 0.5).x - e0) > 0.02:
					moved = true
			glow_moves += 1 if moved else 0
	ratios.sort()
	old_ratios.sort()
	var med := ratios[ratios.size() / 2]
	var old_med := old_ratios[old_ratios.size() / 2]
	_ok(med >= 1.3, "each flame has its own tempo: the fastest of a table's four against the slowest, median %.2fx" % med)
	_ok(old_med < 1.15, "control: the retired flicker keeps one tempo (%.2fx)" % old_med)
	var pairs := 12.0 * 6.0
	_ok(drafted / pairs > 0.01 and drafted / pairs < 0.2, "a flame gutters now and then, not always (%.1f%% of the time)"
		% (drafted / pairs * 100.0))
	_ok(both <= expected * 2.0 + 0.002, "drafts come apart, as chance has them (together %.2f%% of the time, chance %.2f%%)"
		% [both / pairs * 100.0, expected / pairs * 100.0])
	_ok(glows >= 24 and glows_seen == 0, "two or three room candles a table, none in the shot (%d, %d seen)"
		% [glows, glows_seen])
	_ok(glow_shadows == 0, "the room's candles throw no shadows (%d do)" % glow_shadows)
	_ok(glow_moves == glows, "the room's candles flicker (%d of %d)" % [glow_moves, glows])


## The retired measure: the cloth's mean lightness within [param r] meters of [param at].
func _mean_lum(at: Vector3, r: float) -> float:
	var g := NamedPlaces.of("table").seen_by
	var rect := NamedPlaces.of("table").seen
	var cell := rect.size / Vector2(g)
	var sum := 0.0
	var n := 0
	for gy in g.y:
		for gx in g.x:
			var c := Vector2(rect.position.x + (gx + 0.5) * cell.x, rect.position.y + (gy + 0.5) * cell.y)
			if c.distance_to(Vector2(at.x, at.z)) <= r:
				sum += format._ground[gy * g.x + gx]
				n += 1
	return sum / maxf(1.0, float(n))


## The outro, on a reading whose word times are known: the table's brightness from the end fade, and the title's from its own
## curve, sampled across the whole reading. The room is seen from the reader's eye: a picture asked for level (`backdrop.json`
## beside it) stands on an upright plane straight ahead of the camera, its middle at the eye's height and as wide as its lens saw;
## one asked for tilted down ([method RoomPart.asked_for]) stands square to that tilt, its middle on the tilted line from the
## eye - two-sided: with no view beside it, the picture keeps its place, square to the tilted camera.
func _backdrop() -> void:
	var dir := DIR.path_join("dark")
	var vf := dir.path_join("backdrop.json")
	var level := 0
	var tilted := 0
	var old := 0
	for s in range(1, 9):
		var view := RoomPart.asked_for(NamedPlaces.of("table").seated(s))
		_put(vf, JSON.stringify(view))
		var doc2 := {"show": "place-check", "seed": s, "dir": dir, "plan": {"look": {"candles": 1}}, "cards": []}
		subs.document = {"source": _script, "title": "Place Check", "table": doc2}
		format._key = ""
		format._ensure_doc()
		var bx := format._backdrop.global_transform
		var eye2 := format._plan.cam_base.origin
		var to := (bx.origin - eye2).normalized()
		var down := rad_to_deg(asin(-to.y))
		tilted += 1 if absf(down - float(view["tilt"])) < 0.05 and bx.basis.z.normalized().dot(-to) > 0.999 else 0
		for v: Variant in [true, false]:
			if v:
				_put(vf, JSON.stringify({"view": "level", "lens_mm": 20}))
			elif FileAccess.file_exists(vf):
				Files.remove(vf)
			var doc := {"show": "place-check", "seed": s, "dir": dir, "plan": {"look": {"candles": 1}}, "cards": []}
			subs.document = {"source": _script, "title": "Place Check", "table": doc}
			format._key = ""
			format._ensure_doc()
			var xf := format._backdrop.global_transform
			var eye := format._plan.cam_base.origin
			var size := (format._backdrop.mesh as QuadMesh).size
			var ahead := -format._plan.cam_base.basis.z
			if v:
				var upright := absf(xf.basis.y.normalized().dot(Vector3.UP) - 1.0) < 0.001
				var at_eye := absf(xf.origin.y - eye.y) < 0.001
				var facing := xf.basis.z.normalized().dot(-Vector3(ahead.x, 0.0, ahead.z).normalized()) > 0.999
				var lens := size.distance_to(Vector2(36.0, 24.0) * 3.2 / 20.0) < 0.001
				level += 1 if upright and at_eye and facing and lens else 0
			else:
				old += 1 if xf.basis.y.normalized().dot(format._plan.cam_base.basis.y.normalized()) > 0.999 else 0
	if FileAccess.file_exists(vf):
		Files.remove(vf)
	_ok(level == 8, "a level picture stands upright at the eye, straight ahead, as wide as its lens (%d of 8)" % level)
	_ok(tilted == 8, "a picture tilted down stands square to its tilt, on the tilted line from the eye (%d of 8)" % tilted)
	_ok(old == 8, "a picture made before keeps its place, square to the camera (%d of 8)" % old)


## The reader's eye held by a hand ([method Cameras.swayed]): the table camera's Sway turns it about its lens, the eye where it
## was, and none leaves the episode's own camera. (Which cameras a show registers is the episode card's: camera_card_check.)
func _held() -> void:
	var was: Array = Director.cameras.duplicate(true)
	Director.set_cameras([{"sort": "table", "sway": 0.0}])
	format._tick_camera(12.3)
	_ok(format._cam.transform.is_equal_approx(format._plan.cam_base), "control: a table camera with no Sway is the episode's own")
	Director.set_cameras([{"sort": "table", "sway": 2.0}])
	var turned := 0
	for t: Variant in [3.0, 12.3, 40.7]:
		format._tick_camera(t)
		var xf := format._cam.transform
		var a := (-xf.basis.z).angle_to(-format._plan.cam_base.basis.z)
		turned += 1 if xf.origin.is_equal_approx(format._plan.cam_base.origin) and a > 0.0005 and a < 0.05 else 0
	_ok(turned == 3, "with a Sway it turns a little about its lens, the eye where it was (%d of 3)" % turned)
	Director.set_cameras(was)
	format._tick_camera(0.0)


func _outro() -> void:
	var outro_was := Director.outro_hold
	var opening_was := Director.opening
	var intro_was := Director.intro_hold
	Director.outro_hold = 6.0
	Director.opening = "title"
	# (the intro at its default, never the author's own: its moments are timed off it)
	Director.intro_hold = ShowFeed.INTRO_DEFAULT
	var cards: Array = []
	for i in 3:
		cards.append({"key": "c%d" % i, "name": "Card %d" % i, "numeral": str(i), "reversed": false,
			"jumper": false, "position": {}, "booklet": {}, "art": ""})
	var doc := {"show": "place-check", "seed": 7, "dir": DIR.path_join("dark"), "plan": {"look": {"candles": 2}}, "cards": cards}
	subs.words = LookProbe.timeline(MarkedScript.of("table").parse(_script), 0.36, Director.intro_hold)
	subs.document = {"source": _script, "title": "Place Check", "table": doc}
	format._ensure_doc()
	format._follow.extend(subs.words)
	format._sched = format._follow.place(format._plan.parse["actions"], maxf(Director.intro_hold, 0.6), ReadingFollower.GAP_LEAD,
		ReadingFollower.GAP_TAIL)
	var spoken: PackedStringArray = format._plan.parse["spoken"]
	var last := format._follow.known_last()
	_ok(last == spoken.size() - 1, "the last word's time is known (%d of %d)" % [last + 1, spoken.size()])
	var end_t: float = format._follow.st1[last]
	_ok(_fade(end_t - 1.0) == 1.0 and _fade(end_t + 0.1) == 1.0,
		"lit while the voice speaks, and for a beat after its last word")
	var mid := _fade(end_t + 3.0)
	_ok(mid > 0.05 and mid < 0.95, "fading through the outro (%.2f halfway)" % mid)
	_ok(_fade(end_t + 6.01) < 0.001, "black as the outro runs out (%.3f)" % _fade(end_t + 6.01))
	var ts := cards_part.dealing().mixes_at
	var ie: float = format.opening_held_at()
	_ok(ts < INF and _name_up(ie - 1.0) > 0.5, "the channel's name is up over the intro (%.2f)"
		% _name_up(ie - 1.0))
	var shown := 0
	var t := ts + 1.0
	while t < end_t + 9.0:
		shown += 1 if _name_up(t) > 0.001 else 0
		t += 0.25
	_ok(shown == 0, "and never again, the end included (%d moments)" % shown)
	# The intro is a wash of color all the while the name is up - the title screen's moment with it - and lifts as the focus
	# pulls, never widening again, off for the whole reading
	var wide := TitledOver.BLUR
	var full := 0
	var moments := 0
	var t1 := 1.4
	while t1 < ie - ShowOpening.FOCUS_PULL.x:
		_focus(t1)
		full += 1 if _op().blur().visible and is_equal_approx(_blur_sigma(), wide) else 0
		moments += 1
		t1 += 0.25
	_ok(moments > 0 and full == moments, "the table is thrown out of focus all the while the name is up (%d of %d moments)"
		% [full, moments])
	var thumb := Openings.title_moment(Director.intro_hold)
	_focus(thumb)
	_ok(_name_up(thumb) > 0.999 and _op().blur().visible and is_equal_approx(_blur_sigma(), wide),
		"the title screen's moment (%.1f s) has the name fully up over the table out of focus" % thumb)
	var was := wide
	var widened := 0
	t1 = ie - ShowOpening.FOCUS_PULL.x
	while t1 < ie + ShowOpening.FOCUS_PULL.y:
		_focus(t1)
		var sg := _blur_sigma() if _op().blur().visible else 0.0
		widened += 1 if sg > was + 1e-6 else 0
		was = sg
		t1 += 0.05
	_ok(widened == 0 and was == 0.0, "the blur lifts as the focus pulls, never widening (%d steps back; %.4f left)"
		% [widened, was])
	# The table seen first: the voice rests a settle after the intro, and the name is gone and the table sharp through it, before
	# the shuffle and the first word - the control: timed off the shuffle, the name is still up 2.5 s before the first word
	var first_w: float = format._follow.st0[0]
	var sharp_at := ie + ShowOpening.FOCUS_PULL.y
	_ok(String(MarkedScript.of("table").parse(_script)["speakable"]).begins_with(Manuscript.action_hold(Openings.SETTLE)),
		"the voice rests a settle after the intro, before anything is said or done")
	_ok(_name_up(first_w - 2.5) < 0.001 and first_w - sharp_at > 1.2 and ts - ie > 2.0,
		"the name is gone %.1f s and the table sharp %.1f s before the first word, %.1f s before the shuffle"
			% [first_w - (ie + 0.3), first_w - sharp_at, ts - ie])
	_ok(ShowOpening.title_alpha("title", first_w - 2.5, ts, true) > 0.5,
		"THE CONTROL: timed off the shuffle, the name is still up 2.5 s before the first word")
	var on := 0
	t1 = ts + 0.2
	while t1 < end_t:
		_focus(t1)
		on += 1 if _op().blur().visible else 0
		t1 += 0.5
	_ok(on == 0, "and is off for the reading (%d moments on)" % on)
	# A box opens, it is not shuffled: the name and the blur are timed off the opening, not a shuffle a box never has
	var box := MarkedScript.of("table").compose([{"kind": "open", "card": 0, "text": "Open the box."},
		{"kind": "draw", "card": 1, "text": "One."}, {"kind": "draw", "card": 2, "text": "Two."},
		{"kind": "draw", "card": 3, "text": "Three."}, {"kind": "spread", "card": 0, "text": "Done."}])
	subs.words = LookProbe.timeline(MarkedScript.of("table").parse(box), 0.36, Director.intro_hold)
	subs.document = {"source": box, "title": "Place Check", "table": doc}
	format._ensure_doc()
	format._follow.extend(subs.words)
	format._sched = format._follow.place(format._plan.parse["actions"], maxf(Director.intro_hold, 0.6), ReadingFollower.GAP_LEAD,
		ReadingFollower.GAP_TAIL)
	var tb := cards_part.dealing()
	var to := tb.opening
	# control: a box reading has no shuffle, so the old timing had nothing to hold the name up by
	_ok(format._plan.dealt.source == "box" and tb.mixes_at == INF and to < INF,
		"control: a box reading opens (%.2f s) with no shuffle (%s)" % [to, tb.mixes_at])
	_focus(thumb)
	_ok(_name_up(thumb) > 0.999 and _op().blur().visible and is_equal_approx(_blur_sigma(), wide),
		"a box's title screen (%.1f s) has the name fully up over the table out of focus (%.2f)"
			% [thumb, _name_up(thumb)])
	_focus(to + ShowOpening.FOCUS_PULL.y + 0.1)
	_ok(_name_up(to + 1.0) < 0.001 and not _op().blur().visible,
		"and the name is gone and the table sharp once the box is open")
	# Opening on nothing, a note's default: no name and no blur through the intro, the table sharp
	Director.opening = "none"
	var bare := 0
	t1 = 0.0
	while t1 < to + ShowOpening.FOCUS_PULL.y:
		_focus(t1)
		bare += 1 if _name_up(t1) > 0.001 or _op().blur().visible or format._attrs.dof_blur_far_enabled else 0
		t1 += 0.25
	_ok(bare == 0, "opening on nothing, the name never comes up and the table is never out of focus (%d moments)" % bare)
	Director.outro_hold = outro_was
	Director.opening = opening_was
	Director.intro_hold = intro_was


## The intro blur's sigma as the format last set it.
## The table's opening part ([OpeningPart]: its name, blur and fades), and what it draws at show time [param t].
func _op() -> OpeningPart:
	return format.format.part_by("opening") as OpeningPart


func _focus(t: float) -> void:
	ShowOpening.lens(_op().focus_at(t), _op().blur(), format._attrs)


func _name_up(t: float) -> float:
	return _op().title_alpha_at(t)


func _fade(t: float) -> float:
	return _op().brightness_at(t, t)


func _blur_sigma() -> float:
	return float((_op().blur().material as ShaderMaterial).get_shader_parameter("sigma"))


## How often a series crosses its own mean, a second.
func _crossings(v: PackedFloat32Array) -> float:
	var mean := 0.0
	for x in v:
		mean += x
	mean /= float(v.size())
	var n := 0
	for i in range(1, v.size()):
		if (v[i] - mean) * (v[i - 1] - mean) < 0.0:
			n += 1
	return float(n) / (float(v.size()) / 30.0)


## The fastest of [param v] over the slowest.
func _spread(v: PackedFloat32Array) -> float:
	var lo := INF
	var hi := 0.0
	for x in v:
		lo = minf(lo, x)
		hi = maxf(hi, x)
	return hi / maxf(lo, 0.001)


## The picture's rectangle for a box [param r] wide each way of its middle and [param h] tall at
## [param at], as the table's search measures it.
func _box_rect(at: Vector3, r: float, h: float) -> Rect2:
	var corners := PackedVector3Array()
	for cx: Variant in [-r, r]:
		for cy: Variant in [0.0, h]:
			for cz: Variant in [-r, r]:
				corners.append(Vector3(cx, cy, cz))
	var k := tan(deg_to_rad(format._cam.fov * 0.5))
	return Cameras.screen_rect(corners, at, format._plan.cam_base.affine_inverse(), Vector2(k * 16.0 / 9.0, k))


func _inside(r: Rect2) -> bool:
	return r.position.x >= 0.0 and r.position.y >= 0.0 and r.end.x <= 1.0 and r.end.y <= 1.0


## Four cloths: half felt and half pale boards, all pale, all dark, and a near-black blanket with a cream stripe toward its far
## edge. Painted landscape, as the painters make a cloth now, and laid out in the cloth's own fractions through [method
## BuiltTop.cloth_crop] (the picture's top rows are not shown, since its pixels are kept square).
func _fixture() -> void:
	Files.remove_tree(DIR)
	var felt := Color(0.36, 0.5, 0.14)     # the episode's felt: linear luminance 0.18
	var pine := Color(0.92, 0.86, 0.74)    # ...and its boards: 0.7
	var deep := Color(0.3, 0.1, 0.12)      # an oxblood cloth: 0.02
	var spruce := Color(0.22, 0.26, 0.2)   # the blanket: 0.045, with a cream stripe (0.46) near its far edge
	var cream := Color(0.74, 0.7, 0.6)
	var size := Vector2i(384, 256)
	var crop := BuiltTop.cloth_crop(Vector2(size), CLOTH)
	for cloth: Variant in ["half", "pale", "dark", "stripe"]:
		var dir := DIR.path_join(cloth)
		var surf := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
		for y in size.y:
			for x in size.x:
				# where this pixel lies on the cloth, 0..1 across and from the far edge
				var on := (Vector2(x + 0.5, y + 0.5) / Vector2(size) - crop.position) / crop.size
				var c := deep if cloth == "dark" else (felt if cloth == "half" and on.x < 0.5 else pine)
				if cloth == "stripe":
					c = cream if on.y >= 0.0625 and on.y < 0.2 else spruce
				surf.set_pixel(x, y, c.darkened(0.1 * float((x * 7 + y * 13) % 5) / 4.0))
		var why := Files.save_image(surf, dir.path_join("surface.png"))
		if not why.is_empty():
			_ok(false, "the %s cloth's picture is kept: %s" % [cloth, why])
