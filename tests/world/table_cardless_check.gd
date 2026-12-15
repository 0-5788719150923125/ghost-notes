extends "res://tests/probe_case.gd"

## A show that draws no cards on a mounted table ([method EpisodePlan.draws_none]): an episode staged from nowhere, built and
## played by the table as the show builds it - its things stood by [LayoutPlacer], its work scheduled from a reading that begins
## and opens each beat with `work K`.
##
##   tests/run_boot_probe.sh tests/world/table_cardless_check.gd 300
##
## - Nothing of a card's stands: no deck, no card, no box, and no room kept clear for a spread - the middle of the table is the
##   work's, so a thing written there stands there, unmoved.
## - The work runs in its beats: every act kept (counted by beats, not cards), beat 1's after `work 1` begins, beat 2's cued act
##   at its word, the close's after the spread.
## - It plays through: posed from the first moment to past the last word, nothing of a card's is shown.
## - The control: the same table and words with two cards drawn from a deck stands a deck, keeps the cards' room clear and moves
##   the thing written in the middle off it.
##
## A boot probe (the format reaches the Director); no GPU - what is checked is where things are, never pixels.

const DIR := "user://table_cardless_check"
const LIVE := preload("res://tests/world/table_work_live_check.gd")

## The words timed as the table look probe times them ([method LookProbe.timeline]).
const LookProbe := preload("res://tests/world/table_look_probe.gd")

var format: EpisodeSetPart
## The cards dealt on its table ([DealtPart]), beside it in its format.
var cards_part: DealtPart
var subs: Subtitles


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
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
	_bare()
	_control()
	print("table_cardless_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(0 if _fails == 0 else 1)


## The bench of the work probe with a thing written in the very middle - a mask's stand, where a spread would lie.
static func _table() -> Dictionary:
	var t: Dictionary = LIVE._table().duplicate(true)
	(t["materials"] as Dictionary)["bisque"] = {"kind": "ceramic", "color": "#e8e2d6"}
	(t["things"] as Array).append({"name": "the mask", "at": [0, -6], "parts": [
		{"shape": "lathe", "profile": [[0, 0], [5, 0], [5, 1], [1.2, 2], [1.2, 18], [0, 18]], "material": "bisque"}]})
	return t


## The episode built over the bench with the work probe's acts: staged from nowhere when [param bare] (its two
## beats with work), else two cards drawn from a deck.
func _build(bare: bool) -> void:
	var f := FileAccess.open(DIR.path_join("table.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_table()))
	f.close()
	var a := FileAccess.open(DIR.path_join("acts.json"), FileAccess.WRITE)
	a.store_string(JSON.stringify(LIVE._acts()))
	a.close()
	var positions := [{"name": "the base", "asks": "x", "work": "the ink is poured in"},
		{"name": "the heart", "asks": "y", "work": "the herbs are ground"}]
	var plan := {"look": {"candles": 0}, "spread": {"positions": positions}, "work_close": "the brew glows",
		"staging": {"source": "none" if bare else "deck"}}
	var cards: Array = []
	if not bare:
		for i in 2:
			cards.append({"key": "c%d" % i, "name": "Card %d" % i, "numeral": str(i), "reversed": false, "jumper": false,
				"position": positions[i], "booklet": {}, "art": ""})
	var passages: Array = []
	for m: Dictionary in PaperEpisode.moves(plan, cards):
		var say := String(m.get("say", ""))
		var text := "Some words said about it at an easy pace for a while, and then a few more words after that."
		if say == ("say:2" if bare else "say:work:2"):
			text = "Into the mortar they go and now we <!-- act: grind --> grind them slowly round and round, a little more, until they are fine."
		passages.append({"kind": m["kind"], "card": m.get("card", 0), "text": text if not say.is_empty() else ""})
	var script := MarkedScript.of("table").compose(passages)
	var doc := {"show": "table-cardless-check", "seed": 5, "dir": DIR, "plan": plan, "cards": cards, "deck_n": 0 if bare else 12}
	subs.words = LookProbe.timeline(MarkedScript.of("table").parse(script), 0.36, Director.intro_hold)
	subs.document = {"source": script, "title": "Bare Check", "table": doc}
	format._key = ""
	format._ensure_doc()
	format._follow.extend(subs.words)
	format._sched = format._follow.place(format._plan.parse["actions"], maxf(Director.intro_hold, 0.6), ReadingFollower.GAP_LEAD,
		ReadingFollower.GAP_TAIL)
	(format.format.part_by("beats") as BeatsPart).place(format._work, format._sched, format._plan.parse, format._follow.said0,
		format._follow.said1, format._est, 0.0)


func _posed(t: float) -> void:
	format._now = t
	cards_part.pose_dealt(t)
	format._work.tick(t)
	format._tick_air(t)


func _run_of(name: String) -> Dictionary:
	for r: Variant in format._work.runs:
		if format._work.acts[int((r as Dictionary)["i"])].name == name:
			return r
	return {}


func _action_t0(kind: String, card := 0) -> float:
	for e: Variant in format._sched:
		var a: Dictionary = (e as Dictionary)["a"]
		if String(a["kind"]) == kind and (card == 0 or int(a.get("card", 0)) == card):
			return float((e as Dictionary)["t0"])
	return INF


## Where the thing called [param name] stands on the table (meters, x z), or none.
func _stood(name: String) -> Variant:
	for th: Variant in format.placer.on_table:
		if String((th as Dictionary)["name"]) == name:
			var n: Node3D = (th as Dictionary)["node"]
			return Vector2(n.position.x, n.position.z)
	return null


func _bare() -> void:
	_build(true)
	_ok(format._plan.dealt.source == "none" and format._plan.dealt.pile.count == 0,
		"it comes from nowhere and holds no deck (%s, %d)"
		% [format._plan.dealt.source, format._plan.dealt.pile.count])
	_ok((cards_part.pile as Array).is_empty() and (cards_part.things as Array).is_empty()
		and cards_part.kept_in == null,
		"no deck, card or box stands: %d, %d, %s"
			% [(cards_part.pile as Array).size(), (cards_part.things as Array).size(), cards_part.kept_in])
	_ok(format.kept_clear(format.placer.apart()).is_empty() and not format._plan.dealt.mixed_over().has_area(),
		"no room is kept clear for cards")
	_ok(not (format.plan_of()["laid"] as Array).any(func(l: Dictionary) -> bool: return l.has("full")), "its blueprint draws no deck")
	var mask: Variant = _stood("the mask")
	var written := BuiltTop.ORIGIN + Vector2(0.0, -0.06)
	_ok(mask is Vector2 and (mask as Vector2).distance_to(written) < 0.005,
		"the thing written in the middle stands there: %s (written %s)" % [str(mask), str(written)])
	var w: Work = format._work
	_ok(w.acts.size() == 4 and (w.notes as PackedStringArray).is_empty(),
		"every act is kept by its beat: %d, said against them: %s" % [w.acts.size(), "; ".join(w.notes)])
	_ok((w.runs as Array).size() == 4, "every act is scheduled: %d" % (w.runs as Array).size())
	var fetch := _run_of("fetch-jar")
	var grind := _run_of("grind")
	var close := _run_of("light-brew")
	_ok(not fetch.is_empty() and float(fetch["t0"]) >= _action_t0("work", 1) and float(fetch["t0"]) < INF,
		"beat 1's work begins after its `work 1`: %s, the mark %s" % [fetch.get("t0"), _action_t0("work", 1)])
	_ok(not close.is_empty() and float(close["t0"]) >= _action_t0("spread"), "the close's work begins after the spread")
	var cue_si := -1
	for c: Variant in format._plan.parse.get("cues", []):
		if String((c as Dictionary)["name"]) == "grind":
			cue_si = int((c as Dictionary)["si"])
	_ok(cue_si >= 0 and not grind.is_empty() and absf(float(grind["t0"]) - float((subs.words[cue_si] as Dictionary)["t0"]))
		< 0.05,
		"beat 2's cued act starts at its word: %s" % grind.get("t0"))
	# Played through: from the first moment past the last word, nothing of a card's is ever shown
	var end := float((subs.words[subs.words.size() - 1] as Dictionary)["t1"]) + 5.0
	var shown := 0
	var t := 0.0
	while t < end:
		_posed(t)
		for m: Variant in cards_part.things:
			if (m as MeshInstance3D).visible:
				shown += 1
		if cards_part.page != null and (cards_part.page as Node3D).visible:
			shown += 1
		t += 1.7
	_ok(shown == 0, "played through to %.0f s, nothing of a card's is shown (%d)" % [end, shown])


func _control() -> void:
	_build(false)
	_ok(format._plan.dealt.source == "deck" and (cards_part.pile as Array).size() == 12 and (cards_part.things as Array).size()
		== 2,
		"the control: two cards from a deck stand a deck of 12 and their cards (%s, %d, %d)"
			% [format._plan.dealt.source, (cards_part.pile as Array).size(), (cards_part.things as Array).size()])
	_ok(not format.kept_clear(format.placer.apart()).is_empty(), "the control: a deck's table keeps its cards' room clear")
	var mask: Variant = _stood("the mask")
	var written := BuiltTop.ORIGIN + Vector2(0.0, -0.06)
	_ok(mask == null or (mask as Vector2).distance_to(written) > 0.01,
		"the control: the thing written in the cards' room is moved off it or left off: %s" % str(mask))
