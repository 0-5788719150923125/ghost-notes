extends SceneTree

## table_positions_check - where cards lie, as data, on a fixture
## episode of its own.
##
##   godot --headless --path . --script tests/world/table_positions_check.gd
##
## The presets are the spreads of the original algorithm: over four thousand seeded spreads, each identical to that algorithm's
## (kept below, verbatim, as the oracle) unless that one had a card partly outside the camera's frame - and every spread, after,
## lies on the cloth, in the frame and clear of the deck. Two-sided: the oracle itself must have cut some card off, or the
## fallback is tested by nothing.
##
## Given positions are used only whole and sound: a plan's coordinates for every card are used; one card off the cloth, or one
## card without coordinates, and the table lays its preset instead.
##
## The deck put aside: a long spread that crowds the deck has it slid further out now and then - always into the frame and clear
## of every card; a lone card, which crowds nothing, never.

const DIR := "user://table_positions_check"
const CARD := Vector2(0.07, 0.12)
const DECK_CLEAR := 0.012

var _fails: Array = []


func _initialize() -> void:
	_presets()
	_aside()
	_given()
	Files.remove_tree(DIR)
	if _fails.is_empty():
		print("table_positions_check: ALL OK")
		quit(0)
		return
	print("table_positions_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	quit(1)


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _presets() -> void:
	print("-- the presets are the old spreads")
	var same := 0
	var relaid := 0
	var relaid_sound := 0
	var troubled := 0
	var drift := 0
	for seed in range(1, 401):
		for n in range(1, 11):
			var lay := NamedPlaces.of("table").seated(seed)
			var r1 := RandomNumberGenerator.new()
			r1.seed = hash([seed, "positions-check"])
			var r2 := RandomNumberGenerator.new()
			r2.seed = r1.seed
			var new := LaidFlat.of("table").drawn(n, r1, lay, Dealt.clear_of(EpisodePlan.DEALT, lay["deck"]))
			var old := _old(n, r2, lay["deck"])
			if r1.state != r2.state:
				drift += 1
			var eq := true
			for i in n:
				if not (new[i]["pos"] as Vector3).is_equal_approx(old[i]["pos"]) \
					or not is_equal_approx(float(new[i]["yaw"]), float(old[i]["yaw"])):
					eq = false
			if eq:
				same += 1
			else:
				relaid += 1
				if LaidFlat.of("table").troubles(old, lay, Dealt.clear_of(EpisodePlan.DEALT, lay["deck"])).is_empty():
					relaid_sound += 1
			if not LaidFlat.of("table").troubles(new, lay, Dealt.clear_of(EpisodePlan.DEALT, lay["deck"])).is_empty():
				troubled += 1
	_ok(drift == 0, "the presets draw exactly what the old spread drew (%d drifted)" % drift)
	_ok(relaid_sound == 0, "a spread is re-laid only when the old one had a card cut off (%d re-laid, %d of them sound)"
		% [relaid, relaid_sound])
	_ok(relaid > 0, "the control: the old algorithm did cut some card off (%d of %d), so the fallback is exercised"
		% [relaid, same + relaid])
	_ok(troubled == 0, "every spread lies on the cloth, in the frame and clear of the deck (%d not)" % troubled)


func _aside() -> void:
	print("-- the deck put aside")
	var moved := 0
	var bad := 0
	var lone := 0
	for seed in range(1, 101):
		for n: Variant in [1, 5, 6, 7, 8]:
			var lay := NamedPlaces.of("table").seated(seed)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([seed, "aside-check"])
			var d := Dealt.of(EpisodePlan.DEALT)
			d.seed = seed
			d.pile.side = lay["deck"]
			d.places = LaidFlat.of("table").drawn(n, rng, lay, Dealt.clear_of(EpisodePlan.DEALT, lay["deck"]))
			d.put_aside({}, lay)
			if d.pile.aside_for < 0 and d.pile.far == lay["deck"]:
				continue
			moved += 1
			lone += 1 if n == 1 else 0
			var r := Dealt.clear_of(EpisodePlan.DEALT, d.pile.far)
			bad += 0 if LaidFlat.seen_whole(r, lay) else 1
			for sl: Variant in d.places:
				bad += 1 if FlatLay.foot(sl["pos"], float(sl["yaw"]), CARD).intersects(r) else 0
	_ok(moved > 0, "a crowded deck is put aside now and then (%d of 400 long spreads)" % (moved - lone))
	_ok(bad == 0, "always in the frame and clear of every card (%d not)" % bad)
	_ok(lone == 0, "the control: a lone card never moves it (%d)" % lone)


func _given() -> void:
	print("-- given positions")
	var seed := 7
	var cards := [{"position": {"name": "Past", "x": -0.1, "z": -0.1, "yaw": 2.0}},
		{"position": {"name": "Present", "x": 0.0, "z": -0.1, "yaw": 0.0}},
		{"position": {"name": "Future", "x": 0.1, "z": -0.1, "yaw": -2.0}}]
	var got := _laid(cards, seed)
	_ok(got.size() == 3 and is_equal_approx((got[0]["pos"] as Vector3).x, -0.1), "a plan's coordinates for every card are used")
	var off := cards.duplicate(true)
	off[2]["position"]["x"] = 0.9
	_ok(_laid(off, seed).is_empty(), "one card off the cloth, and the table lays its preset")
	var bare := cards.duplicate(true)
	(bare[1]["position"] as Dictionary).erase("x")
	_ok(_laid(bare, seed).is_empty(), "one card without coordinates, and the table lays its preset")


func _old(n: int, rng: RandomNumberGenerator, deck_base: Vector3) -> Array:
	var out: Array = []
	if n <= 0:
		return out
	var gap := CARD.x * rng.randf_range(1.12, 1.3)
	var kinds := ["row", "arc"]
	if n >= 5:
		kinds.append("rows")
	if n == 3 or n == 6:
		kinds.append("pyramid")
	var kind := String(kinds[rng.randi_range(0, kinds.size() - 1)])
	if n * gap > 0.66:
		kind = "rows"
	# ...and a long row or arc split in two on a die of its own (no draw moves)
	elif kind in ["row", "arc"] and n >= 5:
		var split := RandomNumberGenerator.new()
		split.seed = hash([rng.seed, "tarot-long-row"])
		if split.randf() < 0.5 * (0.5 if n == 5 else 1.0):
			kind = "rows"
	var pos: Array = []
	match kind:
		"rows":
			var top := int(ceil(n / 2.0))
			for i in n:
				var row := 0 if i < top else 1
				var k: int = i if row == 0 else i - top
				var cnt: int = top if row == 0 else n - top
				pos.append(Vector3((float(k) - float(cnt - 1) * 0.5) * gap, 0.0, -0.165 + float(row) * CARD.y * 1.12))
		"pyramid":
			var rows := [[0], [1, 2]] if n == 3 else [[0], [1, 2], [3, 4, 5]]
			var z0 := -0.21 if n == 6 else -0.15
			for r in rows.size():
				var row: Array = rows[r]
				for k in row.size():
					pos.append(Vector3((float(k) - float(row.size() - 1) * 0.5) * gap, 0.0, z0 + float(r) * CARD.y * 0.92))
		"arc":
			var bend := rng.randf_range(0.18, 0.32)
			for i in n:
				var x := (float(i) - float(n - 1) * 0.5) * gap
				pos.append(Vector3(x, 0.0, -0.08 + bend * x * x * 3.0 - 0.02))
		_:
			for i in n:
				pos.append(Vector3((float(i) - float(n - 1) * 0.5) * gap, 0.0, -0.085))
	for i in n:
		var p: Vector3 = pos[i]
		p += Vector3(rng.randf_range(-0.003, 0.003), (float(i) + 1.0) * 0.0002, rng.randf_range(-0.003, 0.003))
		var yaw := deg_to_rad(rng.randf_range(-2.5, 2.5))
		if kind == "arc":
			yaw += -p.x * 0.6
		out.append({"pos": p, "yaw": yaw})
	var keep := Rect2(deck_base.x - CARD.x * 0.5 - DECK_CLEAR, deck_base.z - CARD.y * 0.5 - DECK_CLEAR,
		CARD.x + DECK_CLEAR * 2.0, CARD.y + DECK_CLEAR * 2.0)
	var off := FlatLay.clear_of(out, CARD, keep)
	for sl: Variant in out:
		sl["pos"] = sl["pos"] + Vector3(off.x, 0.0, off.y)
	return out


static func _laid(cards: Array, seed: int) -> Array:
	var lay := NamedPlaces.of("table").seated(seed)
	return LaidFlat.of("table").given(cards.map(LaidFlat.place_of), lay, Dealt.clear_of(EpisodePlan.DEALT, lay["deck"]))
