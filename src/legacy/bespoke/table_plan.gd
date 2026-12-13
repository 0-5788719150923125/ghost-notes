extends RefCounted
class_name TablePlan

## TablePlan - what an episode decides when it is loaded: everything the table reads to show it, and
## nothing that changes while it plays. A part of [TablePart].
##
## It holds the episode as the panel handed it over and its reading parsed, the look, the seed, how the
## cards come and are shown, where the camera, lamp, deck and every card's place are, and the small
## repeatable differences a hand makes.
##
## A function of the episode ([method make]): the panel's document, the set dresser's table as its file
## said when the episode loaded, and the show's intro hold. Every draw comes from the episode's seed in
## one fixed order, so the order of the statements in [method make] is part of the show (a salt keeps its
## `tarot-` name: renaming one re-rolls every episode already made). The format builds its nodes from the
## plan and decides nothing of its own ([method TablePart._build_episode]); what changes as the show
## plays (the deck's place now, the box, a search, the built meshes) stays with the format.
## tests/legacy/bespoke/table_plan_check.gd holds both. A part that only poses can be handed a plan instead of the
## format.

var pay: Dictionary = {}           # the episode, as the panel handed it over (TableEpisode.document)
var parse: Dictionary = {}
var seed_value := 0
var hold := 0.0                    # the show's intro hold, the past of a mid-way start is replayed after
var start_si := -1                 # a reading started mid-way: the spoken word it starts at (-1: the top)
var since := 0.0                   # ...and how far into the reading that is (seconds, the scrub bar's; 0 from the top)
var look: Dictionary = {}
var foil := 0.6                    # how much foil the deck was printed with
var staging: Dictionary = TableLook.STAGING.duplicate()   # how the cards come and are shown (TableLook.staging_of)
var cards_from := "deck"                 # where they come from: the reading's opening verb's, else the staging's
var alone := false                   # a drawn card with text on either face is held up alone
var table: Dictionary = {}         # the set dresser's table made safe, as its file said when the episode loaded
var pitch := 45.0                  # the camera: how far it looks down (degrees)...
var cam_base := Transform3D.IDENTITY
var fov := 40.0                    # ...and its lens
var lamp_at := Vector3.ZERO        # the lamp, aimed at the middle of the table
var lamp_color := Color.WHITE
var lamp_base := 1.6                 # the lamp's light before a candle takes the key from it
## The dark round a game's table: nearly black, a breath of the lamp's warmth in it.
const GAME_DARK := Color(0.008, 0.007, 0.007)
var background := Color.BLACK      # the room's dark, past the backdrop
var dark_room := false             # no room at all: a game's table in the dark, seen from every side ([constant GAME_DARK])
var fill := Color.WHITE            # the fill light's color
var mid := Vector3.ZERO            # where it is shuffled, in the middle of the table
var deck_base := Vector3.ZERO      # where the deck is drawn from, to one side
var deck_far := Vector3.ZERO       # where it is slid aside to, when the spread crowds it ([method put_aside])
var aside_card := -1               # ...the card it is slid aside for (-1: it stays)
var slots: Array = []              # per card: Transform3D where it lies in the spread
var jump_land := Vector3.ZERO
var deck_n := 0                    # how many cards the deck holds: a mesh each ([method deck_count])
var slot_jit: Array = []           # per deck slot: Vector3(x, z, yaw)
var lay_jit: Array = []            # per shown card: a small, repeatable placement difference
var ambient := {}                  # the room's own ambient, for a table with no light of its own
var wash_held := false             # the shuffle holds its wash back for a jumper ([method hold_wash])
var wash_from := 0.0               # ...when (into the shuffle) it begins - before the first run ends, at once
var wash_until := 0.0              # ...and when it would end, past the jumper reckoned


## The plan of an episode: [param document] as the panel hands it to the format (`table`, `source`,
## `start_words`, `start_index`), [param table_json] the set dresser's `table.json` as read (null when
## there is none yet: the look's candles) and [param intro_hold] the show's. Decided in one fixed
## order: changing it changes every episode already made.
static func make(document: Dictionary, table_json: Variant, intro_hold: float) -> TablePlan:
	var p := TablePlan.new()
	p.pay = document.get("table", {}) if document.get("table") is Dictionary else {}
	p.hold = intro_hold
	var src := String(document.get("source", ""))
	p.parse = MarkedScript.of("table").parse(src) if not src.is_empty() else {}
	var plan: Dictionary = p.pay.get("plan", {}) if p.pay.get("plan") is Dictionary else {}
	p.staging = TableLook.staging_of(plan)
	p.look = TableLook.dealt_look(TableLook.sanitize_look(plan.get("look", {}) if plan.get("look") is Dictionary else {}),
		p.staging)
	p.seed_value = int(p.pay.get("seed", 0))
	p.foil = float(p.look.get("foil", 0.6))
	p.cards_from = String(p.parse.get("source", p.staging["source"])) if not p.parse.is_empty() else String(p.staging["source"])
	p.alone = String(p.staging["text"]) != "booklet"
	p.deck_n = deck_count(p.pay)
	# A reading started mid-way (a scrub) begins where its first words are: everything before them
	# is already down (or up) on the first frame
	var spoken: PackedStringArray = p.parse.get("spoken", PackedStringArray()) if not p.parse.is_empty() \
		else PackedStringArray()
	var sw: Variant = document.get("start_words", PackedStringArray())
	if sw is PackedStringArray and not (sw as PackedStringArray).is_empty() and not spoken.is_empty():
		p.start_si = WordMatch.find_run(spoken, sw, int(document.get("start_index", -1)))
	# A clock on the table keeps the reading's time, not the session's
	p.since = maxf(float(document.get("start_time", 0.0)), 0.0) if p.start_si > 0 else 0.0
	p.table = table_of(table_json, p.look, p.seed_value)
	# Everything sampled from the episode's seed, on one stream: the camera, the lamp, the deck's place,
	# the deck's own small differences, then the spread
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p.seed_value, "tarot-table"])
	var lay := TableLook.sample_layout(rng)
	# A game is seen from higher up ([method TableLook.game_camera]): drawn after the layout's own draws, so they land as they do
	if TableLook.game_of(p.pay.get("plan", {}) if p.pay.get("plan") is Dictionary else {}):
		lay.merge(TableLook.game_camera(p.seed_value), true)
	# The camera: the reader's eye, a little different every episode
	p.pitch = float(lay["pitch"])
	p.cam_base = lay["camera"]
	p.fov = float(lay["fov"])
	# The light: the look's own, from above and to one side
	var light: Dictionary = p.look.get("light", {}) if p.look.get("light") is Dictionary else {}
	var lc := Colors.color(String(light.get("color", "#ffb36b")))
	p.lamp_color = Color(1, 1, 1).lerp(lc, 0.55)
	p.lamp_at = lay["lamp"]
	p.lamp_base = float(lay["lamp_energy"])
	var pal: Array = p.look.get("palette", TableLook.FALLBACK_PALETTE)
	var dark := Colors.color(String(pal[0]))
	p.background = dark.darkened(0.6)
	# ...a game's table is seen from every side, and a room is painted for one side only: it stands in the dark, and none is
	# painted
	if TableLook.game_of(p.pay.get("plan", {}) if p.pay.get("plan") is Dictionary else {}):
		p.background = GAME_DARK
		p.dark_room = true
	p.ambient = {"color": Color(0.5, 0.5, 0.5).lerp(dark.lightened(0.4), 0.35), "energy": 0.18}
	p.fill = Color(0.75, 0.8, 1.0) if String(light.get("warmth", "warm")) == "warm" else lc
	# The deck, squared where the reader keeps it
	p.deck_base = lay["deck"]
	# Shuffled in the middle, in front of the reader, and pushed to its side before the first card
	p.mid = lay["mid"]
	for i in p.deck_n + 1:
		p.slot_jit.append(Vector3(rng.randf_range(-0.0007, 0.0007), rng.randf_range(-0.0007, 0.0007),
			deg_to_rad(rng.randf_range(-1.3, 1.3))))
	# The spread: the given coordinates (a plan's, a dealer's layout - checked on the cloth, in the
	# frame and clear of the deck), else the seeded preset. The preset is drawn either way, so every
	# draw after it lands where it always has.
	var cards: Array = p.pay.get("cards", [])
	var places := cards.map(TableLook.place_of)
	var view := TableLook.layout_of(p.seed_value)
	var seeded := LaidFlat.of("table").piled(places, rng, view, p.kept(), p.box_keep() != Vector2.ZERO,
		p.box_center() != Vector3.ZERO)
	var given := LaidFlat.of("table").given(places, view, p.kept(), p.table["top"])
	p.slots = given if not given.is_empty() else seeded
	var placement := RandomNumberGenerator.new()
	placement.seed = hash([p.seed_value, "lay by hand"])
	for i in cards.size():
		p.lay_jit.append(Vector3(placement.randf_range(-0.0015, 0.0015),
			placement.randf_range(-0.0015, 0.0015), deg_to_rad(placement.randf_range(-1.2, 1.2))))
	p.put_aside(p.table["top"])
	# a jumper flies out of the deck in the middle and lands on the far side from where the deck
	# is about to go
	p.jump_land = p.mid + Vector3(-signf(p.deck_base.x) * 0.16, 0.0, 0.035)
	p.hold_wash()
	return p


## The set dresser's table made safe - or, before it wrote one ([param table_json] null), the look's
## candles.
static func table_of(table_json: Variant, look: Dictionary, seed: int) -> Dictionary:
	if table_json is Dictionary:
		return TableLook.sanitize_table(table_json as Dictionary, look)
	return TableLook.default_table(look, seed)


## How many cards the deck holds, as the episode says (the table never picks a number): what the draw
## was shuffled from (`deck_n`, [method TableProducer._make_draw]; for an older episode, the deck its
## brief lists, [method EpisodeCard._table_doc]), else the deck the producer chose, else a box's drawn
## and left-in cards - never fewer than the cards drawn. An episode that says none of these holds
## [constant CardsPart.DECK_FALLBACK]. A show that draws no cards ([method TableLook.cardless]) has no deck.
static func deck_count(pay: Dictionary) -> int:
	var drawn: int = (pay.get("cards", []) as Array).size() if pay.get("cards") is Array else 0
	var n := int(pay.get("deck_n", 0))
	var plan: Dictionary = pay.get("plan", {}) if pay.get("plan") is Dictionary else {}
	if TableLook.cardless(plan):
		return 0
	if n <= 0 and plan.get("deck") is Array:
		n = (plan["deck"] as Array).size()
	if n <= 0 and pay.get("left") is Array and not (pay["left"] as Array).is_empty():
		n = drawn + (pay["left"] as Array).size()
	return maxi(n if n > 0 else CardsPart.DECK_FALLBACK, maxi(drawn, 1))


## Each spoken word's time along the reading as a voice would say it - the past a mid-way start
## is replayed in: the intro, then a word every 0.4 s, and each action's own rest.
func estimated_times(n: int) -> PackedFloat32Array:
	var rests := {}
	for a: Variant in parse.get("actions", []):
		var k := int((a as Dictionary)["after"])
		rests[k] = float(rests.get(k, 0.0)) + float((a as Dictionary)["dur"]) + TablePart.LEAD + TablePart.TAIL
	# ...and its silences: unheard words a silence off
	for q: Variant in parse.get("quiets", []):
		var k := int((q as Dictionary)["si"])
		rests[k] = float(rests.get(k, 0.0)) + float((q as Dictionary)["s"])
	var out := PackedFloat32Array()
	out.resize(n)
	# (the intro, and the settle the voice rests after it - [method MarkedScript.parse])
	var t := maxf(hold, 0.0) + float(parse.get("settle", 0.0))
	for j in n:
		t += float(rests.get(j, 0.0))
		out[j] = t
		t += 0.4
	return out


## Each spoken word's time from a kept take: [param words], the take's timed
## words (its sidecar's), aligned to [param spoken] as a render's follower aligns them ([ReadingFollower]);
## a word the take does not place keeps its [param est]'s spacing from the nearest it does. The live
## table plans on these where its episode keeps a take made from its script, so the plan, the live show
## and the export read the same times.
## the plan, the live show and the export read the same times.
static func take_times(spoken: PackedStringArray, est: PackedFloat32Array, words: Array) -> PackedFloat32Array:
	var out := est.duplicate()
	if words.is_empty():
		return out
	var f := ReadingFollower.new()
	f.reset(spoken, -1, est)
	f.extend(words)
	# ...a word it does not place moves with the nearest it does: before the first placed, by the first's
	# offset; after one, by that one's
	var n := mini(out.size(), f.st0.size())
	var offset := 0.0
	for j in n:
		if f.st0[j] != ReadingFollower.NO_TIME:
			offset = f.st0[j] - est[j]
			break
	for j in n:
		if f.st0[j] != ReadingFollower.NO_TIME:
			out[j] = f.st0[j]
			offset = f.st0[j] - est[j]
		else:
			out[j] = est[j] + offset
	return out


## Where the box the cards are kept in may stand, across and deep - kept clear by the spread - or zero
## when they come from a deck.
func box_keep() -> Vector2:
	var most := TableLook.box_most(look, String(staging.get("box_style", "open")) == "shoebox")
	return Vector2(most.x, most.z) if cards_from == "box" else Vector2.ZERO


## The rectangle no card lies in: round the deck, or the box they are kept in ([method TableLook.deck_keep]).
func kept() -> Rect2:
	return TableLook.deck_keep(deck_base, box_keep(), box_center())


## Where the box the cards are kept in stands: an open box at its written center (in the same centimeters as the other things), a
## shoebox in the middle of the table, where it settles; Vector3.ZERO for an open box not placed.
func box_center() -> Vector3:
	if cards_from == "box" and String(staging.get("box_style", "open")) != "shoebox":
		for t: Variant in table.get("things", []):
			if bool((t as Dictionary).get("holds_cards", false)) and (t as Dictionary).has("at"):
				var at: Array = t["at"]
				return Vector3(Tables.ORIGIN.x + float(at[0]) * 0.01, 0.0, Tables.ORIGIN.y + float(at[1]) * 0.01)
	return TableLook.SHOEBOX_AT if cards_from == "box" and String(staging.get("box_style", "open")) == "shoebox" \
		else Vector3.ZERO


## Where the work is done: the spot a thing is brought to while it is worked - the middle of the
## picture, [constant WORK_AHEAD] toward the reader, where it is seen large and whole - the nearest to
## that which keeps [constant WORK_CLEAR] from the cards' places, the deck and the box, and from
## [param feet] (rectangles x by z: what stands on the table), on the top whose outline is [param top_o]
## ([method Tables.top_outline]). Meters, the table's space, on its top. A pure function of the plan and
## the table. Nothing keeps it clear: a show whose work is all done on one thing stands that thing in the
## middle, and the spot is then beside it.
func work_spot(top_o: Dictionary, feet: Array = []) -> Vector3:
	var fwd := -cam_base.basis.z
	var aim := cam_base.origin + fwd * (-cam_base.origin.y / minf(fwd.y, -0.05))
	var goal := Vector2(aim.x, aim.z + WORK_AHEAD)
	var keep: Array = feet.duplicate()
	var card := TableLook.card_size(look)
	for sl: Variant in slots:
		keep.append(FlatLay.foot((sl as Dictionary)["pos"], float((sl as Dictionary)["yaw"]), card))
	if cards_from == "deck" or cards_from == "box":
		keep.append(kept())
	for clear: Variant in WORK_CLEAR:
		var best := Vector2.INF
		var best_d := INF
		for gz in range(-10, 13):
			for gx in range(-20, 21):
				var p := goal + Vector2(float(gx), float(gz)) * 0.01
				if Tables.sdf(top_o, p) > -float(clear) * 0.5:
					continue
				var free := true
				for b: Rect2 in keep:
					if Vector2(maxf(0.0, maxf(b.position.x - p.x, p.x - b.end.x)),
						maxf(0.0, maxf(b.position.y - p.y, p.y - b.end.y))).length() < float(clear):
						free = false
						break
				if free and p.distance_to(goal) < best_d:
					best_d = p.distance_to(goal)
					best = p
		if best != Vector2.INF:
			return Vector3(best.x, 0.0, best.y)
	return Vector3(goal.x, 0.0, goal.y)


## How far in front of the picture's middle the work is done (meters, toward the reader), and how clear
## of everything its spot is kept - each tried in turn until one is found (meters).
const WORK_AHEAD := 0.06
const WORK_CLEAR := [0.1, 0.075, 0.05, 0.0]


## The deck put aside ([constant CardsPart.DECK_CROWD]): the first card of the spread that would lie
## that near the deck, and the spot further out - in the frame, on [param top], as far from the spread
## as it can be, by the least slide - the deck is moved to before that card is drawn. None when nothing
## crowds it, the die says it stays, the cards come from a box, or there is nowhere better; the first
## card itself crowding it puts the deck there from the start.
func put_aside(top: Dictionary) -> void:
	aside_card = -1
	deck_far = deck_base
	if cards_from == "box" or slots.is_empty():
		return
	var gap := func(a: Rect2, b: Rect2) -> float:
		return Vector2(maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x)),
			maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))).length()
	var feet: Array = []
	for sl: Variant in slots:
		feet.append(FlatLay.foot((sl as Dictionary)["pos"], float((sl as Dictionary)["yaw"]), TableLook.card_size(look)))
	var keep := TableLook.deck_keep(deck_base)
	var crowd := -1
	for i in feet.size():
		if float(gap.call(keep, feet[i])) < CardsPart.DECK_CROWD:
			crowd = i
			break
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "tarot-deck-aside"])
	if crowd < 0 or rng.randf() >= CardsPart.DECK_ASIDE:
		return
	var lay := TableLook.layout_of(seed_value)
	var side := signf(deck_base.x)
	var best := -INF
	for dx in range(4, 17):
		for dz in range(-3, 3):
			var at := deck_base + Vector3(side * float(dx) * 0.01, 0.0, float(dz) * 0.02)
			var r := TableLook.deck_keep(at)
			if not LaidFlat.seen_whole(r, lay):
				continue
			if not (Tables.inside(top, r.position, Tables.EDGE) and Tables.inside(top, r.end, Tables.EDGE)
					and Tables.inside(top, Vector2(r.position.x, r.end.y), Tables.EDGE)
						and Tables.inside(top, Vector2(r.end.x, r.position.y), Tables.EDGE)):
				continue
			var near := INF
			for f: Variant in feet:
				near = minf(near, float(gap.call(r, f)))
			# room enough wins; past it, the shorter slide
			var score := minf(near, CardsPart.DECK_CROWD + 0.03) - at.distance_to(deck_base) * 0.1
			if near > float(gap.call(keep, feet[crowd])) + 0.02 and score > best:
				best = score
				deck_far = at
	if best == -INF:
		return
	if crowd == 0:
		deck_base = deck_far
	else:
		aside_card = crowd


## The first action that shows a card ({} for none): a jumper's, where the first card jumps.
func first_shown() -> Dictionary:
	for a: Variant in parse.get("actions", []):
		if Moves.of("table").move(String((a as Dictionary)["kind"])).shows:
			return a
	return {}


## A jumper's wash, held back for it: an episode whose first card is a jumper washes the deck into it
## now and then ([constant CardsPart.JUMPER_WASH], its own die) - its one wash begins
## [constant CardsPart.JUMPER_WASH_LEAD] before the jumper is reckoned to come (the script's words at
## the follower's steady pace, [method estimated_times]) and runs [constant CardsPart.JUMPER_WASH_SLACK]
## past it, so the jumper comes while it mixes whatever the voice's real pace.
func hold_wash() -> void:
	wash_held = false
	var first := first_shown()
	if first.is_empty() or String(first["kind"]) != "jumper":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "jumper-wash"])
	var spoken: PackedStringArray = parse.get("spoken", PackedStringArray())
	var k := mini(int(first["after"]), spoken.size())
	if rng.randf() >= CardsPart.JUMPER_WASH or k <= 0:
		return
	# the shuffle starts its lead before the first word; the jumper a beat after the intro's last
	var est := estimated_times(spoken.size())
	var at := est[k - 1] + 0.4 + TablePart.LEAD - (est[0] - Moves.of("table").move("shuffle").rest - TablePart.TAIL)
	wash_held = true
	wash_from = at - CardsPart.JUMPER_WASH_LEAD
	wash_until = at + CardsPart.JUMPER_WASH_SLACK
