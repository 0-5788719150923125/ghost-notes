extends "res://tests/probe_case.gd"

## The table's plan is a function of the episode ([EpisodePlan]), on fixture episodes of its own: a
## deck's reading, a jumper's, a long spread that crowds the deck, a box's and a shoebox's, a spread whose places are given, and a
## set dresser's table with things written where they stand.
##
##   tests/run_boot_probe.sh tests/world/table_plan_check.gd 600
##
##   - Pure: [method EpisodePlan.make] on the same (document, table, intro hold) twice gives the same plan, field for field - and
##     on another seed another one, or the comparison sees nothing (the control);
##   - its inputs are all it reads: the intro hold moves the reckoned time of every word (the past a mid-way start is replayed in)
##     and nothing the plan decides, nor how long the deck is reckoned to be shuffled (from word to word, so the hold cancels);
##     and the same episode in another folder with the same table is the same plan, the folder aside;
##   - the format decides nothing of its own: the plan [method EpisodeSetPart._ensure_doc] makes is [method EpisodePlan.make]'s
##     for the document it was handed, and its camera and the deck's place are the plan's;
##   - playing never writes it: the table posed across the whole show (the shuffle, every draw and lay, the spread) leaves the
##     plan as it was - against the control, one field written, which the comparison must see.
##
## The plan's draws keep their order (every episode already made plays the show it played): a salt renamed or a draw moved
## re-rolls them, and no test can tell that from an intended change.

const DIR := "user://table_plan_check"
const SEEDS := 8

const WRITTEN := {"materials": {"wax": {"kind": "wax", "color": "#e8dcc0"}, "brass": {"kind": "metal", "color": "#b48a43"}},
	"things": [
		{"name": "a written pillar", "at": [-40, -20], "turn": 10,
			"parts": [{"shape": "lathe", "profile": [[0, 0], [2.2, 0], [2.2, 7], [0, 7]], "material": "wax", "wick": true}]},
		{"name": "a zoned book", "place": "left", "turn": 20,
			"parts": [{"shape": "box", "size": [14, 3, 10], "round": 0.4, "material": "brass"}]},
	]}

var format: EpisodeSetPart
## The cards dealt on its table ([DealtPart]), beside it in its format.
var cards_part: DealtPart
var subs: Subtitles


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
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
	var configs := _configs()

	print("pure: the same episode, the same plan")
	var unequal := 0
	var reseeded_same := 0
	var made := 0
	for c: Variant in configs:
		for s in range(1, SEEDS + 1):
			var doc := _doc(c, s)
			var json: Variant = c["table"] if c["table"] is Dictionary else null
			var a := _snap(EpisodePlan.make(doc, json, 0.6, EpisodePlan.told_of("table")))
			var b := _snap(EpisodePlan.make(doc.duplicate(true), json, 0.6, EpisodePlan.told_of("table")))
			unequal += 0 if a == b else 1
			reseeded_same += 1 if a == _snap(EpisodePlan.make(_doc(c, s + 100), json, 0.6, EpisodePlan.told_of("table"))) else 0
			made += 1
	_ok(unequal == 0, "made twice, every plan the same (%d of %d not)" % [unequal, made])
	_ok(reseeded_same == 0, "the control: another seed, another plan (%d of %d the same)" % [reseeded_same, made])

	print("its inputs are all it reads")
	var jumper: Dictionary = configs[1]
	var held := 0
	var shifted := 0
	var others := 0
	for s in range(1, 41):
		var doc := _doc(jumper, s)
		var p := EpisodePlan.make(doc, null, 0.6, EpisodePlan.told_of("table"))
		var q := EpisodePlan.make(doc, null, 3.6, EpisodePlan.told_of("table"))
		# the hold is when the past of a mid-way start is replayed: every word's time moves by it
		var n: int = (p.parse["spoken"] as PackedStringArray).size()
		var a := ReadingFollower.guessed(p.parse, n, p.hold)
		var b := ReadingFollower.guessed(q.parse, n, q.hold)
		var room := p.dealt.mixing_room(p.parse, a)
		held += 1 if room < INF and is_equal_approx(room, q.dealt.mixing_room(q.parse, b)) else 0
		var by := true
		for j in n:
			by = by and is_equal_approx(b[j] - a[j], 3.0)
		shifted += 1 if by and n > 0 else 0
		var pa := _snap(p)
		var qa := _snap(q)
		pa.erase("hold")
		qa.erase("hold")
		others += 0 if pa == qa else 1
	_ok(shifted == 40, "the intro hold moves every word's reckoned time by itself (%d of 40)" % shifted)
	_ok(others == 0, "...and nothing the plan decides (%d of 40 changed)" % others)
	_ok(held == 40, "nor how long the deck is reckoned to be shuffled (%d of 40)" % held)
	var elsewhere := 0
	for c: Variant in configs:
		var doc := _doc(c, 3)
		var there := doc.duplicate(true)
		(there["table"] as Dictionary)["dir"] = DIR.path_join("elsewhere")
		var a := _snap(EpisodePlan.make(doc, c["table"] if c["table"] is Dictionary else null, 0.6, EpisodePlan.told_of("table")))
		var b := _snap(EpisodePlan.make(there, c["table"] if c["table"] is Dictionary else null, 0.6,
			EpisodePlan.told_of("table")))
		a.erase("pay")
		b.erase("pay")
		elsewhere += 0 if a == b else 1
	_ok(elsewhere == 0, "the same episode in another folder is the same plan (%d not)" % elsewhere)

	print("the format decides nothing of its own; playing never writes the plan")
	var differs := 0
	var off_plan := 0
	var written := 0
	var poses := 0
	for c: Variant in configs:
		for s: Variant in [2, 5]:
			_write_table(c)
			subs.document = {"source": c["script"], "title": "Plan Check", "table": _doc(c, s)["table"]}
			format._key = ""
			format._ensure_doc()
			if c["label"] == "placed_box":
				var center := Vector3(BuiltTop.ORIGIN.x + 0.3, 0.0, BuiltTop.ORIGIN.y - 0.3)
				_ok(format._plan.dealt.center().is_equal_approx(center), "a written box reserves its own place")
				var world: AABB = cards_part.dealt.out.world
				_ok(Vector2(world.get_center().x, world.get_center().z).distance_to(Vector2(center.x, center.z)) < 0.0001,
					"the built box stands at its written center")
			var json: Variant = c["table"] if c["table"] is Dictionary else null
			var want := _snap(EpisodePlan.make(subs.document, json, Director.intro_hold, EpisodePlan.told_of("table")))
			var have := _snap(format._plan)
			if have != want:
				differs += 1
				for k: Variant in want:
					if have.get(k) != want[k]:
						print("    %s seed %d: %s differs" % [c["label"], s, k])
			off_plan += 0 if format._cam.transform.is_equal_approx(format._plan.cam_base) \
				and is_equal_approx(format._cam.fov, format._plan.fov) \
				and cards_part.dealt.pile.base.is_equal_approx(format._plan.dealt.pile.middle) else 1
			# the whole show: the shuffle, each draw and lay, the spread, as the voice's words land
			format._sched = format._follow.place(format._plan.parse["actions"], maxf(Director.intro_hold, 0.6),
				ReadingFollower.GAP_LEAD,
				ReadingFollower.GAP_TAIL)
			var t := 0.0
			while t < 90.0:
				cards_part.pose_dealt(t)
				poses += 1
				t += 1.7
			written += 0 if _snap(format._plan) == have else 1
	_ok(differs == 0, "the format's plan is EpisodePlan.make's for the document it was handed (%d not)" % differs)
	_ok(off_plan == 0, "its camera and the deck's place are the plan's (%d not)" % off_plan)
	_ok(written == 0, "posed %d times across the show, no plan written (%d were)" % [poses, written])
	var control := _snap(format._plan)
	format._plan.dealt.places[0] = {"pos": Vector3(9, 9, 9), "yaw": 0.0}
	_ok(_snap(format._plan) != control, "the control: one field written, and the comparison sees it")

	Files.remove_tree(DIR)
	print("table_plan_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The fixture episodes: a label, a reading, how many cards, the plan's staging, and the set dresser's
## table (a Dictionary), the spread's places given ("given"), or none.
func _configs() -> Array:
	var plain := MarkedScript.of("table").compose([{"kind": "shuffle", "card": 0, "text": "Shuffle the deck."},
		{"kind": "draw", "card": 1, "text": "One."}, {"kind": "draw", "card": 2, "text": "Two."},
		{"kind": "draw", "card": 3, "text": "Three."}, {"kind": "spread", "card": 0, "text": "Done."}])
	var jumper := MarkedScript.of("table").compose([{"kind": "shuffle", "card": 0,
		"text": "Shuffle the deck, and shuffle it for a long while, as the voice goes on and on."},
		{"kind": "jumper", "card": 1, "text": "One jumped."}, {"kind": "draw", "card": 2, "text": "Two."},
		{"kind": "draw", "card": 3, "text": "Three."}, {"kind": "spread", "card": 0, "text": "Done."}])
	var boxed := MarkedScript.of("table").compose([{"kind": "open", "card": 0, "text": "Open the box."},
		{"kind": "draw", "card": 1, "text": "One."}, {"kind": "draw", "card": 2, "text": "Two."},
		{"kind": "draw", "card": 3, "text": "Three."}, {"kind": "spread", "card": 0, "text": "Done."}])
	var long := [{"kind": "shuffle", "card": 0, "text": "Shuffle."}]
	for i in 7:
		long.append({"kind": "draw", "card": i + 1, "text": "Card %d." % (i + 1)})
	long.append({"kind": "spread", "card": 0, "text": "Done."})
	return [
		{"label": "deck", "script": plain, "n": 3, "plan": {}, "table": null},
		{"label": "jumper", "script": jumper, "n": 3, "plan": {}, "table": null},
		{"label": "seven", "script": MarkedScript.of("table").compose(long), "n": 7, "plan": {}, "table": null},
		{"label": "box", "script": boxed, "n": 3, "plan": {"staging": {"source": "box"}}, "table": null},
		{"label": "placed_box", "script": boxed, "n": 3, "plan": {"staging": {"source": "box"}}, "table": {
			"materials": {"wood": {"kind": "wood"}}, "things": [{"name": "chest", "holds_cards": true, "at": [30, -30],
			"parts": [{"shape": "extrude", "outline": "rect", "size": [17, 20], "height": 8, "wall": 0.6,
				"material": "wood"}]}]}},
		{"label": "shoebox", "script": boxed, "n": 3,
			"plan": {"staging": {"source": "box", "box_style": "shoebox", "contents": "piles"}}, "table": null},
		{"label": "given", "script": plain, "n": 3, "plan": {}, "table": "given"},
		{"label": "written", "script": plain, "n": 3, "plan": {}, "table": WRITTEN},
	]


## The document the panel would hand the format for fixture [param c] on seed [param seed].
func _doc(c: Dictionary, seed: int) -> Dictionary:
	var cards: Array = []
	for i in int(c["n"]):
		var pos := {}
		if c["table"] is String and c["table"] == "given":
			pos = {"name": "P%d" % i, "x": -0.12 + 0.12 * i, "z": -0.1, "yaw": 3.0 * i}
		cards.append({"key": "c%d" % i, "name": "Card %d" % i, "numeral": str(i), "reversed": i == 1,
			"jumper": false, "position": pos, "booklet": {}, "art": ""})
	return {"source": c["script"], "title": "Plan Check", "table": {"show": "plan-check", "seed": seed,
		"dir": DIR.path_join(String(c["label"])), "plan": (c["plan"] as Dictionary).duplicate(true), "cards": cards}}


## Fixture [param c]'s `table.json`, where the format reads it - or none.
func _write_table(c: Dictionary) -> void:
	var dir := DIR.path_join(String(c["label"]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var tf := dir.path_join("table.json")
	if c["table"] is Dictionary:
		var f := FileAccess.open(tf, FileAccess.WRITE)
		f.store_string(JSON.stringify(c["table"]))
		f.close()
	elif FileAccess.file_exists(tf):
		Files.remove(tf)


## A plan, field by field, as text: what two plans are compared by.
func _snap(p: EpisodePlan) -> Dictionary:
	var out := {}
	for prop in p.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and String(prop["name"]) != "dealt":
			out[String(prop["name"])] = var_to_str(p.get(String(prop["name"])))
	# ...and what is planned of what is dealt: where the pile and each place are, and the hand's small differences
	var g := p.dealt
	out["dealt"] = var_to_str([g.source, g.alone, g.foil, g.places, g.lands, g.keep, g.pile.count, g.pile.off_true, g.pile.middle,
		g.pile.side,
		g.pile.far, g.pile.aside_for, g.things.map(func(th: Dealt.Thing) -> Array: return [th.hand, th.print, th.sideways, th.back])])
	return out
