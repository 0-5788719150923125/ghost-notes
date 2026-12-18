extends "res://tests/check_case.gd"

## Episode budgets and content history, without a writer or renderer. New plans default to [constant EpisodePlan.MINUTES]; a
## brief's explicit range survives. The word budget covers the whole show at the selected voice's pace, including a card's
## separate work passage. Controls: legacy passage sizes remain unchanged; short replies and voice marks do not satisfy a budget.
## A refused reply says it did not land, and the passage before keeps its record (never made from what stands now). Written cards
## with no art reach the producer's history with their contents, and never leak into an opening reader's prompt.
##
##   godot --headless --path . --script tests/world/episode_budget_check.gd

const ROOT := "user://episode_budget_check"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Episode.root = ROOT
	Files.remove_tree(ROOT)
	Rules.clear()
	for check: Callable in [_budgets, _landed, _history]:
		var done: Variant = check.call()
		_ok(done == true, "%s completes" % check.get_method())
	_ok(Rules.missing.is_empty(), "every prompt renders whole: %s" % str(Rules.missing))
	Files.remove_tree(ROOT)
	Episode.root = Episode.ROOT
	print("episode_budget_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _plan(n: int, work := false, bare := false) -> Dictionary:
	var positions: Array = []
	for i in n:
		var p := {"name": "Part %d" % (i + 1), "asks": "what happens"}
		if work:
			p["work"] = "something is prepared and used"
		positions.append(p)
	return {"minutes": [10, 15], "episode_title": "A Show", "spread": {"positions": positions},
		"staging": {"source": "none" if bare else "box", "pace": "reflective"}, "look": {}}


func _budgets() -> bool:
	for n: int in [1, 3, 10]:
		for work: bool in [false, true]:
			for bare: bool in [false, true]:
				for pace: float in [0.36, 0.52, 0.75]:
					var plan := _plan(n, work, bare)
					var ranges := _lengths(plan, pace)
					var total := Vector2.ZERO
					for span: Vector2i in ranges.values():
						total += Vector2(span) * pace
					_ok(absf(total.x - 600.0) < 5.0 and absf(total.y - 900.0) < 5.0,
						"%d parts, work %s, bare %s, %.2fs/word: %.1f-%.1fs" % [n, work, bare, pace, total.x, total.y])
	var plan := _plan(1, true)
	var draw := [{"name": "Today's Card", "meaning": "a story", "writing": {"title": "A Card", "lines": ["some work"]}}]
	var act := [{"name": "prepare", "about": "the work is prepared", "length": 67.0}]
	var passage := _asked(PaperEpisode.passage("Show", "A brief", plan, "work:1", [], draw, 1, false, [], [], [], true, false, [],
		act))
	var words: Vector2i = passage["words"]
	_ok(words.x > 700 and String(passage["prompt"]).contains("whole episode is planned for 10 to 15 minutes"),
		"a short animation gets a full story budget (%s words): %s"
			% [str(words), String(passage["prompt"]).substr(String(passage["prompt"]).find("The whole episode"), 100)])
	var slower := _asked(PaperEpisode.passage("Show", "A brief", plan, "work:1", [], draw, 1, false, [], [], [], true, false, [],
		act, 0.75))
	_ok((slower["words"] as Vector2i).x < words.x, "a slower voice needs fewer words")
	var long_act := act.duplicate(true)
	long_act[0]["length"] = 1200.0
	var long_work := _asked(PaperEpisode.passage("Show", "A brief", plan, "work:1", [], draw, 1, false, [], [], [], true, false,
		[], long_act))
	_ok((long_work["words"] as Vector2i).x >= floori(1200.0 / Manuscript.SAID_WORD),
		"a runtime budget never shortens work that needs longer")
	plan.erase("minutes")
	var legacy := _asked(PaperEpisode.passage("Show", "A brief", plan, "work:1", [], draw, 1, false, [], [], [], true, false, [],
		act))
	_ok((legacy["words"] as Vector2i).y < 300 and (_lengths(plan)["work:1"] as Vector2i) == Vector2i(110, 170),
		"control: an existing plan keeps its original passage sizes")
	plan["minutes"] = [2, 3]
	var small := _lengths(plan)
	var small_total := Vector2.ZERO
	for span: Vector2i in small.values():
		small_total += Vector2(span) * Manuscript.SAID_WORD
	_ok((small["work:1"] as Vector2i).x >= (small["close"] as Vector2i).x, "a short show's story is as long as its close (%s)"
		% str(small))
	_ok(absf(small_total.x - 120.0) < 3.0 and absf(small_total.y - 180.0) < 3.0, "an explicitly short show keeps its duration")
	var held: Array = EpisodePlan.minutes_held([2, 5], 169.0)
	_ok(float(held[1]) * 60.0 < 169.0 and float(held[0]) < float(held[1]), "a Length holds the writers inside it (%s)"
		% str(held))
	_ok(EpisodePlan.minutes_held([2, 5], 0.0) == [2, 5] and EpisodePlan.minutes_held([1, 2], 600.0) == [1.0, 2.0]
		and EpisodePlan.minutes_held(null, 169.0) == null,
			"control: no Length, or one with room to spare, leaves a plan's minutes")
	plan["minutes"] = [10, 15]
	plan["quiet"] = 0.5
	var quiet := _lengths(plan)
	var quiet_total := Vector2.ZERO
	for key: String in quiet:
		quiet_total += Vector2(quiet[key]) * Manuscript.SAID_WORD / (0.5 if key == "work:1" else 1.0)
	_ok(absf(quiet_total.x - 600.0) < 5.0 and absf(quiet_total.y - 900.0) < 5.0, "quiet time counts toward the episode budget")
	var quiet_passage := _asked(PaperEpisode.passage("Show", "A brief", plan, "work:1", [], draw, 1, false, [], [], [], true,
		false, [], act))
	var silence := Manuscript._rx("About (\\d+) of those seconds").search(String(quiet_passage["prompt"]))
	_ok((quiet_passage["words"] as Vector2i).x < words.x and silence != null and int(silence.get_string(1)) > 100,
		"a quiet passage's prompt budgets actual silence beside its reduced word count")
	_ok(EpisodePlan.minutes_of({"minutes": [-1, 0]}) == EpisodePlan.MINUTES
		and EpisodePlan.minutes_of({"minutes": [15, 10]}) == EpisodePlan.MINUTES
		and EpisodePlan.minutes_of({"minutes": "ten minutes"}) == EpisodePlan.MINUTES, "invalid ranges use the default")
	return true


func _landed() -> bool:
	var ep := Episode.open("budget", 1)
	var producer := ShowProducer.new(ep, {"title": "Show", "brief": "A brief", "deck": [{"name": "A"}]})
	var plan := _plan(1)
	plan.erase("minutes")
	_ok(producer._lands("plan", JSON.stringify(plan)).is_empty(), "a plan without a duration lands")
	var dflt := [EpisodePlan.MINUTES.x, EpisodePlan.MINUTES.y]
	_ok((ep.read_json("plan") as Dictionary).get("minutes") == dflt, "new plans default to the default range (%s)"
		% str((ep.read_json("plan") as Dictionary).get("minutes")))
	plan["minutes"] = [2, 3]
	_ok(producer._lands("plan", JSON.stringify(plan)).is_empty() and (ep.read_json("plan") as Dictionary).get("minutes")
		== [2.0, 3.0],
		"a requested range survives landing")
	var beats := {"beats": [{"name": "First", "asks": "what happens"}], "look": {}}
	_ok(producer._lands("plan", JSON.stringify(beats)).is_empty() and (ep.read_json("plan") as Dictionary).get("minutes") == dflt,
		"a plan of beats gets the same default")
	AskedSteps.of(producer).question("say:1")
	var requested := Vector2i(int(ep.fact("lo", 1)), int(ep.fact("hi", 1)))
	_ok(PassageText.falls_short("A tiny story.", requested.x), "a tiny story fails its requested budget")
	_ok(PassageText.falls_short("<!-- delivery: " + "many words ".repeat(1000) + "--> Tiny.", requested.x),
		"voice marks do not count as spoken words")
	producer._tries["say:1"] = ShowProducer.RETRIES + 1
	AskedSteps.of(producer).land("say:1", {"ok": true, "text": "A tiny story."})
	_ok(not ep.has("say:1") and not producer.error_of("say:1").is_empty(),
		"an undersized reply stays failed instead of making a short episode")
	var full := AskedSteps.of(producer).land("say:1", {"ok": true, "text": "word ".repeat(requested.x)})
	_ok(full and ep.has("say:1") and producer.error_of("say:1").is_empty(),
		"control: a full passage is accepted, and says it landed")
	# a passage made again whose new reply is refused, to be asked again: the one before stands, never recorded as made from now
	ep.note_made("say:1", "reader", {"plan": "an older plan"})
	producer._tries["say:1"] = 1
	producer._jobs["say:1"] = "episode_budget_check_refused"
	var landed := AskedSteps.of(producer).land("say:1", {"ok": true, "text": "A tiny story."})
	_ok(not landed and ep.has("say:1") and String((ep.record("say:1").get("from", {}) as Dictionary).get("plan", ""))
		== "an older plan",
		"a passage made again whose reply is refused says so, and the one before keeps its record (control above: a full one lands)")
	producer._jobs.erase("say:1")
	return true


func _history() -> bool:
	var old := Episode.open("history", 1)
	old.write_json("plan", _plan(1))
	old.write_json("draw", {"cards": [{"name": "Previous Card", "meaning": "OLD-CONTENTS ingredient-a and ingredient-b"}]})
	old.write_json("design:1",
		{"writing": {"title": "Previous Card", "lines": ["OLD-WRITING prepare ingredient-a", "use ingredient-b"]}})
	var history := (Episode.open("history", 2).fact("nights") as Array)
	var prompt := PaperEpisode.of("table", {}, {"seed": 2, "nights": history, "chooses": true}).asked("plan")
	_ok(prompt.contains("OLD-CONTENTS") and prompt.contains("OLD-WRITING") and prompt.contains("THE CONTENT MATTERS TOO"),
		"a written card with no art reaches the producer with its contents")
	var long_ago: Array = range(10).map(func(_i: int) -> Dictionary: return {}) + history
	_ok(PaperEpisode.of("table", {}, {"seed": 2, "nights": long_ago, "chooses": true}).asked("plan").contains("OLD-CONTENTS"),
		"compact history also retains drawn contents")
	_ok((Episode.open("history", 1).fact("nights") as Array).is_empty(), "control: the episode never sees itself as history")
	var intro := String(PaperEpisode.passage("Show", "A brief", _plan(1), "intro", [], [], 1, false, history).prompt_of())
	_ok(not intro.contains("OLD-CONTENTS") and not intro.contains("OLD-WRITING"),
		"producer content history never leaks through the opening reader")
	return true


## A passage's question, and how many words it is asked for.
static func _asked(ep: PaperEpisode) -> Dictionary:
	return {"prompt": ep.prompt_of(), "words": Vector2i(ep.words()[0], ep.words()[1])}


## How many words each passage of [param plan] has, by its step.
static func _lengths(plan: Dictionary, said_word := Manuscript.SAID_WORD) -> Dictionary:
	var got: Dictionary = PaperEpisode.of("table", {"plan": plan}, {"said_word": said_word}).fact("spans")
	var out := {}
	for step: String in got:
		out[step.trim_prefix("say:")] = Vector2i(got[step][0], got[step][1])
	return out
