extends "res://tests/unit_ok_case.gd"

## dealt_part_unit - what a row of `data/dealt/` says of the things dealt ([Dealt], [GroupLaws.Chain], [Listed]), played by two: a
## table's cards (data/dealt/cards.json) and square slips of paper mixed by cuts alone (tests/fixtures/dealt/slips.json).
##
## - A row is whole: each says how big one is, how many its pile holds, and how it is mixed.
## - The mixes are the row's kinds, one of a kind after another with a rest between, never two of the cards' runs alike together -
##   the slips have one kind, and it follows itself. The same number gives the same chain, another number another (control).
## - A mix ends with every one in some slot, none twice, where the pile lies squared; and between two moments none leaps.
## - Over in time: one that spreads is done before the first is taken, or is not done (control: with room enough it is).
## - A brief's list is read and put in order by a number, the same each time; only a row with upsides turns any over (the slips
##   turn none).
##
##     a unit of tests/world/world_units_check.gd (`-- --only=dealt_part_unit`)

const ROWS := ["cards", "res://tests/fixtures/dealt/slips.json"]


func _init() -> void:
	for of: String in ROWS:
		_row(of)
		_chain(of)
		_hands_over(of)
	_spreads()
	_listed()
	print("dealt_part_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _mixed(of: String, seed: int, reckoned := INF) -> GroupLaws.Chain:
	var d := Dealt.of(of)
	d.pile.count = int(d.row["pile"]["many"])
	var m := GroupLaws.Chain.new(d.row["mixes"])
	m.rests = d.pile.slots()
	m.takes = {"thick": d.pile.thick}
	m.foot = d.foot()
	m.seed = seed
	m.plan(reckoned)
	return m


func _row(of: String) -> void:
	var d := Dealt.of(of)
	var square := is_equal_approx(d.foot().x, d.foot().y)
	_ok(d.foot().x > 0.0 and d.thick > 0.0 and int(d.row["pile"]["many"]) > 1 and square == (of != "cards"),
		"%s: %.0f by %.0f mm, %d of them"
			% [d.row["label"], d.foot().x * 1000.0, d.foot().y * 1000.0, int(d.row["pile"]["many"])])
	var bare := String(d.row["kept_in"]["stock"]).is_empty() and String(d.row["page"]["hold"]).is_empty() \
		and String(d.row["flown"]["law"]).is_empty()
	_ok(bare == (of != "cards"), "%s: %s"
		% [d.row["label"], "kept in nothing, nothing beside one, none flies" if bare
		else "kept, shown beside a page, and one may fly"])


func _chain(of: String) -> void:
	var a := _mixed(of, 11)
	var b := _mixed(of, 11)
	var other := _mixed(of, 12)
	var kinds: Dictionary = a.row["kinds"]
	var tell := func(m: GroupLaws.Chain) -> String: return str(m.links.map(func(x: GroupLaws.Link) -> Array: return [x.kind, x.t0, x.dur, x.seed]))
	_ok(a.links.size() > 8 and tell.call(a) == tell.call(b), "%s: the same number, the same %d mixes" % [of, a.links.size()])
	_ok(tell.call(a) != tell.call(other), "control: another number, other mixes")
	var own := true
	var met := {}
	var apart := true
	for i in a.links.size():
		own = own and kinds.has(a.links[i].kind)
		met[a.links[i].kind] = true
		if i > 0:
			apart = apart and a.links[i].t0 >= a.links[i - 1].t0 + a.links[i - 1].dur
			# (a run's end is a rest at least as long as the row's least)
			if a.links[i].kind != a.links[i - 1].kind:
				own = own and a.links[i].t0 - a.links[i - 1].t0 - a.links[i - 1].dur >= float(a.row["rest"]["within"][0]) - 1e-4
	_ok(own and apart, "each of a kind the row has, one after another, a rest between two kinds")
	_ok(met.size() == 1 if kinds.size() == 1 else met.size() >= 3, "%d kinds of the row's %d" % [met.size(), kinds.size()])


func _hands_over(of: String) -> void:
	var m := _mixed(of, 21)
	var seen := {}
	var whole := true
	var home := 0.0
	var leap := 0.0
	var n := m.many()
	for x in m.links:
		if seen.has(x.kind) or m.spreads(x.kind):
			continue
		seen[x.kind] = true
		var to: PackedInt32Array = m.goes(x)["to"]
		var got := {}
		for i in n:
			got[to[i]] = true
			home = maxf(home, m.posed(i, x.dur, x).origin.distance_to(m.rests[to[i]].origin))
			var was := m.posed(i, 0.0, x).origin
			for f in range(1, int(x.dur * 60.0) + 1):
				var at := m.posed(i, float(f) / 60.0, x).origin
				leap = maxf(leap, at.distance_to(was))
				was = at
		whole = whole and got.size() == n
	_ok(whole and not seen.is_empty(), "%s: every one of %d is in some slot after a %s" % [of, n, " and a ".join(seen.keys())])
	_ok(home < 1e-4 and leap < 0.05, "squared as the pile lies, none further than %.0f mm in a sixtieth of a second"
		% (leap * 1000.0))


func _spreads() -> void:
	var m := _mixed("cards", 5)
	var x := GroupLaws.Link.new("wash", 2.0, 20.0)
	m.room = 12.0
	_ok(m.lasts(x) > 0.0 and x.t0 + m.lasts(x) < m.room, "one that spreads is gathered before the first is taken")
	m.room = 8.0
	_ok(m.lasts(x) == 0.0, "with too little room it is not done")
	m.room = INF
	_ok(m.lasts(x) == x.dur, "control: with room enough it is done whole")


func _listed() -> void:
	var body := "# A show\n\n## Cards\n\nPlain ones.\n\n- I. The Kite: it goes up.\n- II. The Well: it goes down.\n  Deeper than it looks.\n- The Gate\n"
	var cards := Dealt.listed("cards")
	var slips := Dealt.listed(ROWS[1])
	var got := cards.of(body)
	_ok(got.size() == 3 and got[1]["numeral"] == "II" and String(got[1]["meaning"]).ends_with("Deeper than it looks."),
		"a brief's list is read")
	_ok(slips.of(body).is_empty() and slips.chooses(body) and slips.strip(body) == body,
		"control: a row with no list of its own reads none there")
	_ok(cards.strip(body).contains("This deck has 3 cards") and not cards.strip(body).contains("goes up"),
		"its place says how many, and none of them")
	var many: Array = range(40).map(func(i: int) -> Dictionary: return {"key": str(i)})
	var turned := func(l: Array) -> int: return l.filter(func(c: Dictionary) -> bool: return c["reversed"]).size()
	_ok(str(cards.shuffled(many, 7, true)) == str(cards.shuffled(many, 7, true)) and str(cards.shuffled(many, 7, true))
		!= str(cards.shuffled(many, 8, true)),
		"put in order by its number, the same each time")
	_ok(turned.call(cards.shuffled(many, 7, true)) > 0 and turned.call(cards.shuffled(many, 7, false)) == 0
		and turned.call(slips.shuffled(many, 7, true)) == 0, "only where any may come upside down do some, and no slip does")
