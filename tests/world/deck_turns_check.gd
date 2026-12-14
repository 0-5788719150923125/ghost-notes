extends "res://tests/probe_case.gd"

## The deck's cards lie the way they lie. Posed from show time, the deck's meshes:
##
##   - Carry their way through a move: for every move (riffle, overhand, cut, a wash that turned cards half way round) each slot's
##     card, just before the move ends, faces the way the slot it goes to faces just after - nothing reverts at the hand-over.
##     Two-sided: asked of the slot itself, not where the card went, the cards disagree (the measure can tell);
##   - Shuffles change the top card's way: over many shuffles, the card on top between moves faces both ways, and a cut now and
##     then brings up a card that faces the other way;
##   - A wash turns cards: planned washes have cards that lie half a turn round when gathered, and the pile is squared to that, a
##     quarter turn at most - and one the first card comes in on hurries, and is in the deck before it;
##   - The shuffle ends on the way the next card is drawn: the top, as the deck settles before the first card, faces as that card
##     does - reversed or upright - whatever the shuffle did;
##   - A move the first card cuts off is finished, not undone: the deck settles along the rest of the move's own path, and no more
##     cards pass each other than the move itself makes them - two-sided: eased back to where each began, they pass by the
##     thousand;
##   - The first card is the deck's own top card until the hand takes it: unseen before, then itself where the top card lay, the
##     deck a card shorter;
##   - The chain planned again is the chain it was, and each move that is as it was keeps the tables it had, worked by nothing
##     again; a wash with another room on the table is worked anew, every other move still as it was (the control).
##
##   tests/run_boot_probe.sh tests/world/deck_turns_check.gd 420
##
## A boot probe (the format reaches the Director); no GPU - poses are transforms.

const SEEDS := 8

## The words timed as the table look probe times them ([method LookProbe.timeline]).
const LookProbe := preload("res://tests/world/table_look_probe.gd")

var format: EpisodeSetPart
## The cards dealt on its table ([DealtPart]), beside it in its format.
var cards_part: DealtPart
var subs: Subtitles


func _ready() -> void:
	_run.call_deferred()


## Whether a deck mesh lies upright (its top edge away from the reader) or turned about.
static func _upright(xf: Transform3D) -> bool:
	return xf.basis.z.z > 0.0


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
	_control()
	_turned_washes()
	_hurried()
	_chains()
	_ends_on_the_next_card()
	_finished()
	_handed_off()
	_planned_again()
	Director.hold(false)
	Director.detach()
	print("deck_turns_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## A reading that shuffles for a long while (a hundred and fifty words, so the first card is a
## minute away) and draws one card, [param reversed] or not; the format made ready for it.
func _ready_reading(seed: int, reversed: bool) -> Dictionary:
	var words := ""
	for i in 150:
		words += "slow "
	var script := MarkedScript.of("table").compose([{"kind": "shuffle", "card": 0, "text": "Shuffle the deck, " + words
		+ "slowly."},
		{"kind": "draw", "card": 1, "text": "One."}, {"kind": "spread", "card": 0, "text": "Done."}])
	var cards: Array = [{"key": "c0", "name": "Card", "numeral": "0", "reversed": reversed, "jumper": false,
		"position": {}, "booklet": {}, "art": ""}]
	var doc := {"show": "turns-check", "seed": seed, "dir": "", "plan": {"look": {"candles": 2}}, "cards": cards}
	subs.words = LookProbe.timeline(MarkedScript.of("table").parse(script), 0.36, Director.intro_hold)
	subs.document = {"source": script, "title": "Turns Check", "table": doc}
	format._ensure_doc()
	format._follow.extend(subs.words)
	format._sched = format._follow.place(format._plan.parse["actions"], maxf(Director.intro_hold, 0.6), ReadingFollower.GAP_LEAD,
		ReadingFollower.GAP_TAIL)
	var d := cards_part.dealing()
	return {"ts": d.mixes_at, "te": d.first.begun}


## The deck's meshes posed at show time [param t]: whether each lies upright.
func _facing(t: float) -> Array:
	format._now = t
	cards_part.pose_dealt(t)
	var out: Array = []
	for i in format._plan.dealt.pile.count:
		out.append(_upright(cards_part.pile[i].transform))
	return out


## The measure can tell a turned card from an upright one, and a cut's cards from each other.
func _control() -> void:
	var xf := Transform3D(Basis(Vector3.UP, 0.02), Vector3.ZERO)
	_ok(_upright(xf) and not _upright(Transform3D(xf.basis * Basis(Vector3.UP, PI), Vector3.ZERO)),
		"control: the measure tells a card turned half way round from an upright one")


## Washes turn cards - and gather them turned.
func _turned_washes() -> void:
	_ready_reading(1, false)
	var deck := cards_part.dealt.mixes
	var turned_n := 0
	var worst := 0.0
	for s in 6:
		var m := GroupLaws.Link.new("wash", 0.0, 26.0 + float(s), 0.0, 900 + s)
		deck.room = INF
		var goes := deck.goes(m)
		var turned: PackedByteArray = goes["turned"]
		var to: PackedInt32Array = goes["to"]
		for i in to.size():
			turned_n += int(turned[i])
			# squared: the card's last turn is its slot's own, or half a turn from it
			var off := deck.posed(i, m.dur, m).basis.get_euler().y - cards_part.dealt.pile.rest(to[i]).basis.get_euler().y
			var want := PI if int(turned[i]) == 1 else 0.0
			worst = maxf(worst, absf(wrapf(off - want, -PI, PI)))
	_ok(turned_n > 0, "washes turn cards half way round, and gather them turned (%d of %d)"
		% [turned_n, 6 * format._plan.dealt.pile.count])
	_ok(worst < 0.01, "and the pile is squared to the way each lies (%.3f rad at most)" % worst)


## A wash the first card leaves less than its length: the same wash until it hurries, every card in its slot before the card is
## taken, none further in a step than three times the wash's own; too little room and the deck is not washed.
func _hurried() -> void:
	_ready_reading(1, false)
	var deck := cards_part.dealt.mixes
	var m := GroupLaws.Link.new("wash", 0.0, 28.0, 0.0, 77)
	var n: int = format._plan.dealt.pile.count
	deck.room = INF
	var whole := _walked(deck, m, 28.0)
	for room: float in [12.0, 18.0, 25.0]:
		deck.room = room
		var most := deck.lasts(m)
		var cut := _walked(deck, m, most)
		var same := true
		var step := 0.0
		for f in cut.size():
			for i in n:
				if float(f) / 30.0 < most - float(deck.row["spread"]["least"]):
					same = same and (cut[f][i] as Vector3).distance_to(whole[f][i]) < 1e-5
				if f > 0:
					step = maxf(step, (cut[f][i] as Vector3).distance_to(cut[f - 1][i]))
		var own := 0.0
		for f in range(1, whole.size()):
			for i in n:
				own = maxf(own, (whole[f][i] as Vector3).distance_to(whole[f - 1][i]))
		var home := true
		for i in n:
			home = home and deck.posed(i, most, m).origin.distance_to(cards_part.dealt.pile.rest(deck.tracks(m).to[i]).origin) \
				< 1e-4
		_ok(most < room and same and home and step < own * 4.5,
			"a wash with %.0f s is itself until it hurries, and in the deck by %.2f s (a step of %.0f mm, its own %.0f)"
				% [room, most,
			step * 1000.0, own * 1000.0])
	deck.room = 8.0
	_ok(deck.lasts(m) == 0.0, "with 8 s there is no wash")
	deck.room = INF


## Where every card is at each thirtieth of a second of wash [param m], [param secs] long.
func _walked(deck: GroupLaws.Chain, m: GroupLaws.Link, secs: float) -> Array:
	var out: Array = []
	for f in int(secs * 30.0) + 1:
		var row: Array[Vector3] = []
		for i in format._plan.dealt.pile.count:
			row.append(deck.posed(i, float(f) / 30.0, m).origin)
		out.append(row)
	return out


## Every move hands its cards over the way they lie, and the top card's way changes over a shuffle.
func _chains() -> void:
	var same_slot_differs := 0
	var handed := 0
	var checked := 0
	var tops := {}
	var changed := 0
	var by_kind := {}
	for s in range(1, SEEDS + 1):
		var r := _ready_reading(s, s % 2 == 0)
		var ts: float = r["ts"]
		var te: float = r["te"]
		var moves: Array[GroupLaws.Link]
		if s == 1:
			# a wash in the chain: spread, mixed and gathered, then a cut, an overhand pass, a riffle
			cards_part.dealt.mixes.links = [
				GroupLaws.Link.new("wash", 0.3, 26.0, 3.0, 4321),
				GroupLaws.Link.new("cut", 29.3, 1.7, 3.0, 5),
				GroupLaws.Link.new("overhand", 34.0, 2.6, 3.0, 9),
				GroupLaws.Link.new("riffle", 39.6, 2.4, 3.0, 3),
				GroupLaws.Link.new("cut", 45.0, 1.7, 1000.0, 11)]
		else:
			format._deal_round()
		moves = cards_part.dealt.mixes.links
		format._now = te - 0.5
		cards_part.pose_dealt(te - 0.5)     # the room the shuffle has
		var last_top := -1
		for d in moves:
			var end := d.t0 + d.dur
			if end + 0.1 > te - ts - 3.0:
				break
			var goes: Dictionary = cards_part.dealt.mixes.goes(d)
			var to: PackedInt32Array = goes["to"]
			var before := _facing(ts + end - 0.002)
			var after := _facing(ts + end + 0.1)
			var kind := d.kind
			if not by_kind.has(kind):
				by_kind[kind] = [0, 0]
			for i in format._plan.dealt.pile.count:
				checked += 1
				(by_kind[kind] as Array)[1] += 1
				if before[i] == after[to[i]]:
					handed += 1
					(by_kind[kind] as Array)[0] += 1
				if before[i] != after[i]:
					same_slot_differs += 1
			var top: int = 1 if after[format._plan.dealt.pile.count - 1] else 0
			tops[top] = true
			if last_top >= 0 and top != last_top:
				changed += 1
			last_top = top
	for k: Variant in by_kind:
		var v: Array = by_kind[k]
		_ok(v[0] == v[1], "a %s hands every card over the way it lies (%d of %d)" % [k, v[0], v[1]])
	_ok(checked > 0 and handed == checked, "no card reverts as a move ends (%d of %d hand-overs)" % [handed, checked])
	_ok(same_slot_differs > 0, "control: asked of the slot, not where the card went, the cards disagree (%d)" % same_slot_differs)
	_ok(tops.size() == 2, "the card on top faces both ways over the shuffles (%d ways)" % tops.size())
	_ok(changed > 0, "and a move now and then brings up a card that faces the other way (%d times)" % changed)


## As the shuffle settles, the card on top faces as the first card does - the one a move cut off by the
## first card leaves there ([method _finished]).
func _ends_on_the_next_card() -> void:
	var worst := 0
	var n := 0
	for s in range(1, SEEDS + 1):
		for reversed: Variant in [false, true]:
			# (a seed of its own: the format keeps the doc it has for the same show and seed)
			var r := _ready_reading(100 + s + (1000 if reversed else 0), reversed)
			var te: float = r["te"]
			format._deal_round()
			var face := _facing(te + cards_part.dealt.finds() - 0.01)
			var hi := 0
			for i in format._plan.dealt.pile.count:
				if cards_part.pile[i].transform.origin.y \
					> cards_part.pile[hi].transform.origin.y:
					hi = i
			n += 1
			if bool(face[hi]) == reversed:
				worst += 1
	_ok(worst == 0, "the shuffle ends on the way the next card is drawn, reversed or not (%d of %d wrong)" % [worst, n])


## How many times two of the deck's cards lying over each other change places in the stack between
## [param a] and [param b] (each deck mesh's transform, a frame apart): one rising past the other.
func _passes(a: Array, b: Array) -> int:
	var n := 0
	var reach := Dealt.foot_of("cards").x * 0.8
	for i in a.size():
		for j in range(i + 1, a.size()):
			var pa: Vector3 = (a[i] as Transform3D).origin
			var pb: Vector3 = (a[j] as Transform3D).origin
			var qa: Vector3 = (b[i] as Transform3D).origin
			var qb: Vector3 = (b[j] as Transform3D).origin
			if Vector2(pa.x - pb.x, pa.z - pb.z).length() > reach or Vector2(qa.x - qb.x, qa.z - qb.z).length() > reach:
				continue
			if signf(pa.y - pb.y) != signf(qa.y - qb.y):
				n += 1
	return n


func _deck_now() -> Array:
	var out: Array = []
	for i in format._plan.dealt.pile.count:
		out.append(cards_part.pile[i].transform)
	return out


## A move the first card cuts off is finished, not undone: with a riffle, an overhand pass or a cut under way as the first card
## comes, the deck settles along the rest of the move's own path - no card passes another that the move itself, played on at its
## own pace, would not. Two-sided: each card eased straight back to the slot it began the move in carries cards up past the cards
## over them by the thousand. (The moves' own paths are not clean: an overhand's packets drop through the edges of the cards still
## held, and a riffle's halves lift through each other - measured here, and not this check's to hold.)
func _finished() -> void:
	var dt := 1.0 / 60.0
	var passes := {}
	var own := {}
	var old := {}
	var tops_ok := 0
	var n := 0
	for kind: Variant in ["overhand", "cut", "riffle"]:
		passes[kind] = 0
		own[kind] = 0
		old[kind] = 0
		for into: Variant in [0.3, 0.55, 0.8]:
			var r := _ready_reading(300 + n, n % 2 == 1)
			var ts: float = r["ts"]
			var te: float = r["te"]
			var dur := 2.4
			cards_part.dealt.mixes.links = [GroupLaws.Link.new(kind, te - ts - dur * into, dur, 1000.0, 17 + n)]
			n += 1
			var t := te - 0.05
			format._now = t
			cards_part.pose_dealt(t)
			var prev := _deck_now()
			var was := prev
			# (as it settles the deck is posed slot by slot again - its cards alike, the hand-over unseen)
			while t < te + cards_part.dealt.finds() - dt * 1.5:
				t += dt
				format._now = t
				cards_part.pose_dealt(t)
				var now := _deck_now()
				passes[kind] = int(passes[kind]) + _passes(prev, now)
				prev = now
			# the rest of the move at its own pace
			var m := cards_part.dealt.mixes.links[0]
			var v := te - ts - m.t0
			var walked: Array = []
			while v < dur - dt * 1.5:
				var row: Array = []
				for i in format._plan.dealt.pile.count:
					row.append(cards_part.dealt.mixes.posed(i, v, m))
				if not walked.is_empty():
					own[kind] = int(own[kind]) + _passes(walked, row)
				walked = row
				v += dt * 0.25
			# the old squaring: from the move as it was cut off, eased straight back to each card's slot
			var tc := te
			var before: Array = []
			for i in format._plan.dealt.pile.count:
				before.append(cards_part.dealt.mixes.pose(i, te - ts))
			while tc < te + cards_part.dealt.finds():
				tc += dt
				var f := smoothstep(0.0, 1.0, clampf((tc - te) / cards_part.dealt.finds(), 0.0, 1.0))
				var eased: Array = []
				for i in format._plan.dealt.pile.count:
					eased.append(cards_part.dealt.mixes.pose(i, te - ts).interpolate_with(cards_part.dealt.pile.rest(i), f))
				old[kind] = int(old[kind]) + _passes(before, eased)
				before = eased
			# the top, settled, faces the way the first card comes up - and did on its way there
			var face_end := _facing(te + cards_part.dealt.finds() - 0.01)
			var hi := -1
			var hy := -INF
			for i in format._plan.dealt.pile.count:
				var y := cards_part.pile[i].transform.origin.y
				if y > hy:
					hy = y
					hi = i
			var settled := _facing(te + cards_part.dealt.finds() + 0.05)
			if bool(face_end[hi]) != cards_part.dealt.things[0].reversed and bool(settled[format._plan.dealt.pile.count - 1]) \
				!= cards_part.dealt.things[0].reversed:
				tops_ok += 1
	for kind: Variant in passes:
		_ok(int(passes[kind]) <= int(own[kind]),
			"a %s the first card cuts off is finished along its own path: cards pass each other %d times, the move itself %d" % [
			kind, int(passes[kind]), int(own[kind])])
		_ok(int(old[kind]) > 3 * maxi(int(own[kind]), 1),
			"control: each card eased back to where it began the %s, cards pass each other %d times" % [kind, int(old[kind])])
	_ok(tops_ok == n, "and the card it leaves on top faces as the first card comes up, before it settles and after (%d of %d)"
		% [tops_ok, n])


## The chain planned again round what stands: tables kept where nothing they were worked from changed.
func _planned_again() -> void:
	_ready_reading(700, false)
	var sh := cards_part.dealt.mixes
	var wash := GroupLaws.Link.new("wash", 0.3, 9.0, 3.0, 77)
	format._deal_round()
	var first := sh.links
	var of := first.slice(0, 6)
	var tables: Array = of.map(func(m: GroupLaws.Link) -> GroupLaws.Tracks: return sh.tracks(m))
	var washed := sh.tracks(wash)
	format._deal_round()
	var kept := 0
	for i in of.size():
		kept += int(is_same(sh.tracks(sh.links[i]), tables[i]))
	_ok(not is_same(sh.links, first) and kept == of.size()
		and is_same(sh.tracks(GroupLaws.Link.new("wash", 0.0, 9.0, 0.0, 77)), washed),
		"the chain planned again works no move again that is as it was (%d of %d kept)" % [kept, of.size()])
	# a wash is fitted to what stands: something set down by the deck leaves it less room
	var things := format.placer
	things.standing.append(Rect2())
	things.standing_c.append(Vector2(format._plan.dealt.pile.middle.x + 0.22, format._plan.dealt.pile.middle.z))
	things.standing_r.append(0.02)
	var fresh := GroupLaws.Link.new("wash", 0.3, 9.0, 3.0, 77)
	var again := sh.tracks(fresh)
	var still := is_same(sh.tracks(GroupLaws.Link.new(of[0].kind, 0.0, of[0].dur, 0.0, of[0].seed)), tables[0])
	things.standing.pop_back()
	things.standing_c.resize(things.standing_c.size() - 1)
	things.standing_r.resize(things.standing_r.size() - 1)
	_ok(not is_same(again, washed) and still, "the control: a wash with less room is worked anew, the rest still as they were")


## The first card is the deck's own top card until the hand takes it: not to be seen before, the deck's top card in its place;
## then the card itself, where that card lay and turned as it was, and the deck a card shorter.
func _handed_off() -> void:
	var good := 0
	var n := 0
	for s in 6:
		var r := _ready_reading(400 + s, s % 2 == 1)
		var te: float = r["te"]
		format._deal_round()
		var leave := cards_part.dealing().leaves(0)
		n += 1
		var hidden := true
		var t := te - 0.1
		while t < leave - 0.02:
			format._now = t
			cards_part.pose_dealt(t)
			hidden = hidden and not (cards_part.things[0] as MeshInstance3D).visible
			t += 0.05
		format._now = leave - 0.001
		cards_part.pose_dealt(leave - 0.001)
		var top: MeshInstance3D = cards_part.pile[format._plan.dealt.pile.count - 1]
		var was := top.transform
		var shown_before := top.visible
		format._now = leave + 0.001
		cards_part.pose_dealt(leave + 0.001)
		var card: MeshInstance3D = cards_part.things[0]
		var at := card.transform
		var same := Vector2(at.origin.x - was.origin.x, at.origin.z - was.origin.z).length() < 0.0005 \
			and absf(at.origin.y - was.origin.y) < Dealt.thick_of("cards") \
			and (at.basis.z.normalized()).dot(was.basis.z.normalized()) > 0.999
		if hidden and shown_before and card.visible and not top.visible and same:
			good += 1
		else:
			print("    seed %d: hidden before %s, top shown before %s, card shown %s, top hidden after %s, same place %s" % [
				400 + s, hidden, shown_before, card.visible, not top.visible, same])
	_ok(good == n, "the first card is the deck's top card until it is taken, then itself where that card lay (%d of %d)"
		% [good, n])
