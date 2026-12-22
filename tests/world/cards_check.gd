extends SceneTree

## The table show's test: everything that can be held to a rule without a writer, a painter or a renderer.
##
##   godot --headless --path . --script res://tests/world/cards_check.gd
##
## - The deck is the brief's: a Cards section of 78 (tests/fixture_deck.gd) reads back in order, with numerals, groups and
##   meanings; none is built in (a brief that lists none leaves it to the producer).
## - The shuffle is a pure function of the seed; how many cards come up is the producer's - its spread's positions, cut to
##   its `draw` `most` ([Dealt]) and to a listed deck (the control: no spread lands none).
## - One walk, two readers: the voice's text and the table's actions come from the same parse, and the rest the voice takes for
##   each action is the one the table performs it in. The schedule puts every action in the rest the voice left for it.
## - No cheating: the reader's prompt for card K names cards 1..K and no card after it, on an episode written to disk the way the
##   producer writes one. Two-sided: the same check run on a prompt handed every card fails.
## - A redo deletes the step and exactly what was made from it; a part asked for is the part made, never the whole episode.
## - The helpers agents' replies go through: lenient JSON, spoken-text cleanup, look sanitizing.
## - The queue's lanes run one job at a time, in order, and a rerun starts from a cleared folder.
## - The art director looks at every painting before it is read: kept, or sent back and painted again with its faults told to the
##   painter, up to SENDS times - then the reader is told what the painting gets wrong. A card read before checks
##   were made needs none. Each designer is shown the cards designed before it in the draw.
## - Replies of the wrong shape are reshaped as they land; a step that writes nothing fails.
## - A scrub into a reading that repeats itself finds the repeat nearest where it was asked for.
## - The spread lies clear of the deck. Deleting an episode takes its whole folder and nothing else.
## - The reader sees the painting: a card's passage waits for its picture and is sent it (upside down when reversed) when it is
##   one of the few the reader may stop on, the close is sent them all, and nothing is sent a picture not yet drawn. No passage is
##   asked to announce a move.
## - The table is its own step, set from the plan while looking at the cloth: a new cloth keeps it, a new plan takes it, no card
##   reaches the set dresser, and its prompt names every shape, material, ornament and zone the builder knows, with the headroom
##   of each zone - a shape a scene fills (a face, `Props.SCENE_SHAPES`) told only as words written on a thing
##   (`Props.FACE_WORDS`).
## - What is built is safe whatever was written: junk is dropped or clamped, flames are capped, a thing stands on y = 0 with a
##   foot to go round (every shape, lofts, coils and warps among them), and a candle's flame is lit at its wax's top.
## - Candles of every form: wicks set round a top or placed by hand, a candelabra written once as a group copied round, groups
##   nested only so deep, extruded outlines standing sound - and a table lights no more things, and no thing more flames, than it
##   may.
## - Stones: scattered copies never touch, heaped ones pile up without passing through each other or the floor, and stay in the
##   dish they lie in - a smooth lathe's sloped one too (the control: heaped blind, some coals lie in its iron), a list of
##   materials goes to the copies in turn, a geode keeps its crystals inside it, and a play of light is kept only when the shader
##   knows it.
## - The card stock is the producer's choice, shown earlier decks' stocks; the card's name reads on any stock, and the booklet is
##   printed in the card's colors.
## - What the show has already made reaches each agent in the part it decides (the producer names the show's habits), never the
##   episode being made, and never a card name through a reader's record.
## - The card's frame keeps a border in every bordered style, and every card's name fits the stock below its picture, in every
##   face. A picture still to come is drawn in every window shape with nothing the renderer cannot triangulate.
## - A borderless card is its painting, its type fit to its bands and set on a veil that reads over any painting, every deck's
##   planned to the least, no heavier than allowed, light ink kept light; the foil keys none of its type.
## - The episode's title is written for the line it goes up in: the producer is shown that line with its own part marked and asked
##   for title case; one written in capitals alone lands in sentence case (the control: one with small letters of its own lands as
##   written). With no line, none is spoken of.
## - The title screen: the name as large as the frame's width allows (two lines for a long one), in proportion at any frame size;
##   the set dresser's color kept and junk dropped for the default; a shade round the name that its color always reads against.

const FixtureDeck := preload("res://tests/fixture_deck.gd")

var _fails := 0


func _init() -> void:
	AgentsHere.register()
		# every check must reach its end: a script error inside one stops it part way and returns nothing, so the test would read
		# all OK
	for check: Variant in [_deck, _shuffle, _script, _schedule, _no_cheating, _redo, _helpers, _landing, _printing_inventory,
			_lanes, _rerun_clears, _scrub_near, _clear_of_deck, _trash_episode, _pictures, _only_what_was_asked, _no_objects,
				_moves_after_words,
			_few_remarks, _cards_meet, _art_director, _designed_in_order, _burst_moments, _ways_up,
			_table_step, _things_built, _stones, _card_stock, _candles, _room_prompt, _cloth_prompt, _familiar, _archive,
			_title_screen, _card_frame, _borderless, _episode_title]:
		_ok((check as Callable).call() == true, "%s stopped part way (a script error - see above)"
			% (check as Callable).get_method())
	print("cards_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails,
		"" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _deck() -> bool:
	var cards := FixtureDeck.cards()
	_ok(cards.size() == 78, "a Cards section of 78 read as %d cards" % cards.size())
	var keys := {}
	var by := {}
	for c: Variant in cards:
		keys[String((c as Dictionary)["key"])] = true
		by[String((c as Dictionary)["name"])] = c
	_ok(keys.size() == 78, "card keys are not unique")
	_ok(String((cards[8] as Dictionary)["name"]) == "Strength" and String((cards[11] as Dictionary)["name"]) == "Justice",
		"the deck's order is not the list's")
	_ok(by.has("King of Pentacles") and String((by["King of Pentacles"] as Dictionary)["group"]) == "Pentacles",
		"a card lost its group")
	_ok(String((by["The Fool"] as Dictionary)["numeral"]) == "0", "the Fool's numeral is not 0")
	_ok(String((by["The Sun"] as Dictionary)["numeral"]) == "XIX", "the Sun's numeral is not XIX")
	_ok(String((by["Four of Cups"] as Dictionary)["numeral"]) == "IV", "a pip's numeral was lost")
	_ok(String((by["Queen of Swords"] as Dictionary)["numeral"]).is_empty(), "a card listed with no numeral carries one")
	var missing := 0
	for c: Variant in cards:
		if String((c as Dictionary)["meaning"]).strip_edges().is_empty():
			missing += 1
	_ok(missing == 0, "%d listed cards lost their meaning" % missing)
	# No deck is built in: a brief that lists none leaves the deck to the producer
	_ok(Dealt.listed(EpisodePlan.DEALT).of("No cards here.").is_empty()
		and Dealt.listed(EpisodePlan.DEALT).chooses("No cards here."),
		"a brief that lists no card was given a deck the app keeps")
	_ok(not Dealt.listed(EpisodePlan.DEALT).chooses(FixtureDeck.section()), "control: a listed deck was left to the producer")
	# An alternative deck, defined in a show's brief
	var body := "# A show\n\nSome brief.\n\n## The Cards\n\nRead these upside down too.\n\n### The Feed\n" \
		+ "- 1. The Algorithm: what you were shown, and why it was you\n" \
		+ "- **The Ex** - still there, still not texting\n" \
		+ "- The Pinned Comment \u2014 one in ten thousand\n" \
		+ "  (and nobody pins the other nine thousand)\n\n### The Bed\n" \
		+ "- 12) The Snooze: nine more minutes, forever\n" \
		+ "- The Ex: a second Ex, to test names\n" \
		+ "- Untitled\n\n## After\n\n- not a card\n"
	var own := Dealt.listed(EpisodePlan.DEALT).of(body)
	_ok(own.size() == 6, "an alternative deck of 6 cards parsed as %d" % own.size())
	if own.size() == 6:
		_ok(own[0]["name"] == "The Algorithm" and own[0]["numeral"] == "1" and own[0]["group"] == "The Feed",
			"a numbered card in a group parsed as %s" % str(own[0]))
		_ok(own[1]["name"] == "The Ex" and String(own[1]["meaning"]).begins_with("still there"),
			"a bold name with a spaced dash parsed as %s" % str(own[1]))
		_ok(String(own[2]["meaning"]).contains("nine thousand"), "an indented line did not continue its card")
		_ok(own[3]["numeral"] == "12" and own[3]["group"] == "The Bed", "a `12)` numeral or a second group was lost")
		_ok(own[4]["key"] != own[1]["key"], "two cards with one name share a key")
		_ok(own[5]["name"] == "Untitled" and String(own[5]["meaning"]).is_empty(), "a card with no meaning was lost")
	# A nested bullet says more about its card; it is not a card
	var nested := "## Cards\n\n- The Moon: dreams\n  - Reversed: clarity at last\n- The Sun: plain day\n"
	var nd := Dealt.listed(EpisodePlan.DEALT).of(nested)
	_ok(nd.size() == 2 and String(nd[0]["meaning"]).contains("Reversed: clarity at last"),
		"a nested bullet became a card: %s" % str(nd))
	_ok(Dealt.listed(EpisodePlan.DEALT).strip(nested).contains("This deck has 2 cards")
		and not Dealt.listed(EpisodePlan.DEALT).strip(nested).contains("clarity"),
		"stripping a deck with nested bullets miscounted it or left them in")
	# A section about the deck's look is not a deck
	var looks := "## The Deck\n\n- Style: woodcut\n- Colors: ink and rust\n"
	_ok(Dealt.listed(EpisodePlan.DEALT).of(looks).is_empty() and Dealt.listed(EpisodePlan.DEALT).strip(looks) == looks,
		"a '## The Deck' section of bullets was read as a deck of its bullets")
	_ok(Dealt.listed(EpisodePlan.DEALT).of(body).size() == 6, "a show's own deck is not the deck it reads")
	var stripped := Dealt.listed(EpisodePlan.DEALT).strip(body)
	_ok(not stripped.contains("The Algorithm") and not stripped.contains("nine thousand"),
		"the brief handed to agents still lists the cards")
	_ok(stripped.contains("Read these upside down too.") and stripped.contains("This deck has 6 cards")
		and stripped.contains("## After") and stripped.contains("- not a card"),
		"stripping the cards took the rest of the brief with it")
	_ok(EpisodePlan.staging_of({"staging": {"source": "box"}})["text"] == "front",
		"a boxed collection without a text choice grew a separate booklet")
	_ok(EpisodePlan.staging_of({"staging": {"source": "box", "text": "booklet"}})["text"] == "booklet",
		"an explicitly supplied booklet was ignored")
	print("cards_check: deck - a listed %d, %d without meanings; an alternative deck of %d" % [cards.size(), missing, own.size()])
	return true


func _shuffle() -> bool:
	var deck := FixtureDeck.cards()
	var a := Dealt.listed(EpisodePlan.DEALT).shuffled(deck, 7, true)
	var b := Dealt.listed(EpisodePlan.DEALT).shuffled(deck, 7, true)
	var c := Dealt.listed(EpisodePlan.DEALT).shuffled(deck, 8, true)
	_ok(a == b, "the same seed shuffled differently")
	_ok(a != c, "two seeds shuffled the same")
	_ok(a.size() == 78, "a shuffle lost cards")
	var rev := 0
	for x: Variant in a:
		rev += 1 if bool((x as Dictionary)["reversed"]) else 0
	_ok(rev > 10 and rev < 40, "%d of 78 reversed - far from a third" % rev)
	var none := 0
	for x: Variant in Dealt.listed(EpisodePlan.DEALT).shuffled(deck, 7, false):
		none += 1 if bool((x as Dictionary)["reversed"]) else 0
	_ok(none == 0, "reversals came up with reversals off")
	_ok(not (deck[0] as Dictionary).has("reversed"), "a shuffle wrote into the deck it was given")
	var small := [{"key": "a", "name": "A"}, {"key": "b", "name": "B"}, {"key": "c", "name": "C"}]
	var names := {}
	for x: Variant in Dealt.listed(EpisodePlan.DEALT).shuffled(small, 3, true):
		names[String((x as Dictionary)["name"])] = true
	_ok(names.size() == 3, "an alternative deck lost cards in the shuffle")
	var seeds := {}
	for i in 20:
		var t := Listed.true_seed()
		_ok(t >= 1 and t <= 999999, "a true seed out of range: %d" % t)
		seeds[t] = true
	_ok(seeds.size() >= 18, "twenty true seeds were %d distinct" % seeds.size())
		# how many cards is the producer's: as many as its spread has positions, cut to the most an episode draws and to what the
		# show's own deck holds
	Episode.root = "user://cards_check"
	var counted := Episode.open("check-count", 31)
	var spread_of := func(prod: ShowProducer, n: int) -> int:
		counted.invalidate("plan")
		var named: Array = []
		for i in n:
			named.append({"name": "Position %d" % (i + 1), "asks": "what it asks"})
		var err := prod._lands("plan", JSON.stringify({"episode_title": "T", "spread": {"name": "S", "positions": named},
			"look": {}}))
		return EpisodePlan.beats_of(counted.read_json("plan")) if err.is_empty() else -1
	var listed := ShowProducer.new(counted, {"deck": deck})
	_ok(spread_of.call(listed, 7) == 7 and spread_of.call(listed, 1) == 1,
		"a spread of the producer's own count did not land as planned")
	_ok(spread_of.call(listed, int(Dealt.row_of(EpisodePlan.DEALT)["draw"]["most"]) + 4)
		== int(Dealt.row_of(EpisodePlan.DEALT)["draw"]["most"]),
		"a spread past the most an episode draws was not cut to it")
	_ok(spread_of.call(ShowProducer.new(counted, {"deck": small}), 5) == 3, "a spread of 5 landed for a deck of 3")
	_ok(spread_of.call(listed, 0) == -1, "the control: a plan of no spread and no beats landed")
	counted.invalidate("plan")
	_ok(Draws.of("episode_dice", "dice", 5) == Draws.of("episode_dice", "dice", 5) and Draws.of("episode_dice", "dice", 5)
		!= Draws.of("episode_dice", "dice", 6),
		"the dice are not a function of the seed")
	return true


func _script() -> bool:
	var passages := [
		{"kind": "shuffle", "card": 0, "text": "Hello, my loves. Welcome back.\n\nLet's shuffle."},
		{"kind": "jumper", "card": 1, "text": "Oh, a jumper! The Tower."},
		{"kind": "draw", "card": 2, "text": "The *Star*, reversed. Spirit says: drink water."},
		{"kind": "spread", "card": 0, "text": "Like and subscribe. It won't change your life."},
	]
	var body := MarkedScript.of("table").compose(passages)
	_ok(MarkedScript.of("table").is_marked(body), "a composed reading is not recognized as one")
	_ok(not MarkedScript.of("table").is_marked("Once upon a time."), "a chapter is taken for a card reading")
	var p := MarkedScript.of("table").parse(body)
	_ok((p["passages"] as Array).size() == 4, "the reading has %d passages, not 4" % (p["passages"] as Array).size())
	_ok(int(p["count"]) == 2, "the reading draws %d cards, not 2" % int(p["count"]))
	var actions: Array = p["actions"]
	_ok(actions.size() == 4, "%d actions, not 4" % actions.size())
	var kinds := []
	for a: Variant in actions:
		kinds.append(String((a as Dictionary)["kind"]))
	_ok(kinds == ["shuffle", "jumper", "draw", "spread"], "actions out of order: %s" % str(kinds))
	# The rests agree: what the voice is told to wait, and what the table performs in
	var speak := String(p["speakable"])
	var holds := []
	for m in Manuscript._rx(Manuscript.ACTION_HOLD).search_all(speak):
		holds.append(float(m.get_string(1)))
	# (the first the settle the table is seen in before anything begins - [constant Openings.SETTLE])
	_ok(holds.size() == 5, "the voice is given %d rests for a settle and 4 actions" % holds.size())
	var want := [Openings.SETTLE, Moves.of("table").move("shuffle").rest, Moves.of("table").move("jumper").rest,
		Moves.of("table").lay + Moves.of("table").move("draw").rest,
		Moves.of("table").lay + Moves.of("table").move("spread").rest]
	for i in mini(holds.size(), want.size()):
		_ok(absf(float(holds[i]) - float(want[i])) < 0.011, "rest %d is %.2fs, the table takes %.2fs" % [i, holds[i], want[i]])
	# Every word spoken is a word the table follows, in order
	var words := PackedStringArray()
	for q: Variant in passages:
		for w in String((q as Dictionary)["text"]).split(" ", false):
			for piece in String(w).split("\n", false):
				var n := WordMatch.norm(piece)
				if not n.is_empty():
					words.append(n)
	_ok(words == p["spoken"], "the table's words are not the voice's words")
	# seven words of intro, five of the jumper's passage
	_ok(int((actions[2] as Dictionary)["after"]) == 12, "the draw is anchored after word %d, not 12"
		% int((actions[2] as Dictionary)["after"]))
	_ok(not speak.contains("table:"), "a table mark survives into what the voice reads")
	# The reader's delivery marks reach the voice, and no comment is ever a word the table follows
	var marked := MarkedScript.of("table").parse(MarkedScript.of("table").compose([{"kind": "shuffle",
		"text": "Hello.\n\n<!-- delivery: excited -->\nOh wow. <!-- hesitation: 1.5 --> Look. <!-- a note --> Done."}]))
	var said := String(marked["speakable"])
	_ok(said.contains("<!-- delivery: excited -->") and said.contains("<!-- hesitation: 1.5 -->") and not said.contains("a note"),
		"the voice is not handed the reader's delivery and hesitation, or is handed a note: %s" % said)
	_ok(not (marked["spoken"] as PackedStringArray).has("delivery") and not (marked["spoken"] as PackedStringArray).has("excited")
		and not (marked["spoken"] as PackedStringArray).has("hesitation"), "a mark is counted as a word the table follows")
	# The first card waits for the deck: shuffled in the middle, it is pushed to its side first
	var plain := MarkedScript.of("table").parse(MarkedScript.of("table").compose([{"kind": "shuffle", "text": "one two"},
		{"kind": "draw", "card": 1, "text": "three four"}, {"kind": "draw", "card": 2, "text": "five six"}]))
	var dur: Array = []
	for a: Variant in plain["actions"]:
		dur.append(float((a as Dictionary)["dur"]))
	_ok(dur.size() == 3 and absf(float(dur[1]) - (Moves.of("table").move("push").rest + Moves.of("table").move("draw").rest))
		< 0.01
		and absf(float(dur[2]) - (Moves.of("table").lay + Moves.of("table").move("draw").rest)) < 0.01,
		"the first draw does not wait for the deck to be pushed aside, or a later one does: %s" % str(dur))
	_ok(MarkedScript.of("table").speakable("Plain text.") == "Plain text.", "a text that is no card reading is rewritten")
	return true


func _schedule() -> bool:
	var body := MarkedScript.of("table").compose([
		{"kind": "shuffle", "text": "one two three four"},
		{"kind": "draw", "card": 1, "text": "five six seven"},
		{"kind": "spread", "text": "eight nine"}])
	var p := MarkedScript.of("table").parse(body)
	var f := ReadingFollower.new()
	f.reset(p["spoken"])
	# the voice: words 0.3 s apart from t=5, with each action's rest left before its word
	var words: Array = []
	var t := 5.0
	var rest := {}
	for a: Variant in p["actions"]:
		rest[int((a as Dictionary)["after"])] = float((a as Dictionary)["dur"]) + 0.5
	for i in (p["spoken"] as PackedStringArray).size():
		t += float(rest.get(i, 0.0))
		words.append({"text": (p["spoken"] as PackedStringArray)[i], "t0": t, "t1": t + 0.25})
		t += 0.3
	f.extend(words)
	_ok(f.known_last() == words.size() - 1, "the follower matched %d of %d words" % [f.known_last() + 1, words.size()])
	var sched := f.place(p["actions"], 3.0, 0.25, 0.2)
	_ok(sched.size() == 3, "%d actions placed, not 3" % sched.size())
	for e: Variant in sched:
		var a: Dictionary = e["a"]
		var n := int(a["after"])
		var end := float(e["t0"]) + float(a["dur"]) * float(e["s"])
		if n < words.size():
			_ok(end <= float((words[n] as Dictionary)["t0"]) - 0.19, "%s ends %.2fs, after its next word at %.2fs"
				% [a["kind"], end, (words[n] as Dictionary)["t0"]])
		if n > 0:
			_ok(float(e["t0"]) >= float((words[n - 1] as Dictionary)["t1"]), "%s starts before the word ahead of it ends"
				% a["kind"])
	# A voice that spells a word its own way costs that word, never the pointer
	var g := ReadingFollower.new()
	g.reset(PackedStringArray(["the", "7", "cards", "fell"]))
	g.extend([{"text": "the", "t0": 0.0, "t1": 0.2}, {"text": "seven", "t0": 0.3, "t1": 0.5},
		{"text": "cards", "t0": 0.6, "t1": 0.8}, {"text": "fell", "t0": 0.9, "t1": 1.0}])
	# float32 storage: compared approximately
	_ok(is_equal_approx(g.st0[2], 0.6) and is_equal_approx(g.st0[3], 0.9) and g.st0[1] == ReadingFollower.NO_TIME,
		"the follower lost its place over a number read out")
	return true


## A fake episode on disk, made the way the producer makes one, under a test root.
func _episode(n: int) -> Episode:
	Episode.root = "user://cards_check"
	var ep := Episode.open("check-show", 4242)
	if DirAccess.dir_exists_absolute(ep.dir):
		for f in DirAccess.get_files_at(ep.dir):
			Files.remove(ep.dir.path_join(f))
	var positions: Array = []
	for i in n:
		positions.append({"name": "Position %d" % (i + 1), "asks": "what position %d asks" % (i + 1)})
	ep.write_json("plan", {"episode_title": "A Message Meant To Find You", "audience": "everyone",
		"topic": "waiting", "premise": "the premise", "reader_mood": "calm",
		"spread": {"name": "The Spread", "positions": positions},
		"look": PrintedFace.look_safe({"deck_name": "The Test Deck"})})
	var cards: Array = []
	var deck := Dealt.listed(EpisodePlan.DEALT).shuffled(FixtureDeck.cards(), ep.seed, true)
	for i in n:
		var card := (deck[i] as Dictionary).duplicate()
		card["jumper"] = false
		cards.append(card)
		ep.write_json("design:%d" % (i + 1), {"art": "art for card %d" % (i + 1), "booklet": {
			"keywords": ["kw%d" % (i + 1)], "upright": "booklet text number %d upright" % (i + 1),
			"reversed": "booklet text number %d reversed" % (i + 1)}})
	ep.write_json("draw", {"seed": ep.seed, "cards": cards})
	ep.write_text("say:intro", "Hello, my loves.")
	for i in n:
		ep.write_text("say:%d" % (i + 1), "Passage for card %d." % (i + 1))
	return ep


func _no_cheating() -> bool:
	var n := 5
	var ep := _episode(n)
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	var names: Array = []
	for k in range(1, n + 1):
		names.append(String((prod.made.fact("drawn_k", k) as Dictionary)["name"]))
	var plan: Dictionary = ep.read_json("plan")
	var leaks := 0
	for k in range(0, n + 2):
		var step := "intro" if k == 0 else ("close" if k == n + 1 else str(k))
		var upto := 0 if k == 0 else (n if k == n + 1 else k)
		var said: Array = [] if k == 0 else _said(prod, mini(k - 1, n) if k <= n else n)
		var p := {"prompt": PaperEpisode.passage("Test Tarot", "A brief.", plan, step, said, _drawn(prod, upto), n).prompt_of()}
		var text := String(p["prompt"])
		for j in range(1, n + 1):
			var named := text.contains(String(names[j - 1]))
			var booklet := text.contains("booklet text number %d" % j)
			var art := text.contains("art for card %d" % j)
			var means := text.contains(String((prod.made.fact("drawn_k", j) as Dictionary)["meaning"]))
			if j > upto and (named or booklet or art or means):
				leaks += 1
				print("  card %d (%s) is in the prompt for %s" % [j, names[j - 1], step])
			if j == upto and step.is_valid_int() and not named:
				_ok(false, "the prompt for card %d does not name it" % j)
		if step == "close":
			for j in range(1, n + 1):
				_ok(text.contains(String(names[j - 1])), "the close does not know card %d" % j)
	_ok(leaks == 0, "%d later card(s) reached a reader prompt" % leaks)
	# Two-sided: the same check, run on a prompt handed every card, must see them
	var cheat := {"prompt": PaperEpisode.passage("Test Tarot", "A brief.", plan, "1", _said(prod, 0), _drawn(prod, n),
		n).prompt_of()}
	var seen := 0
	for j in range(2, n + 1):
		seen += 1 if String(cheat["prompt"]).contains(String(names[j - 1])) else 0
	_ok(seen == n - 1, "the leak check is blind: a prompt given every card shows only %d of %d later ones" % [seen, n - 1])
	# And through the producer itself: the prompt it would actually send, for every passage
	var prod_leaks := 0
	for k in range(0, n + 2):
		var step := "intro" if k == 0 else ("close" if k == n + 1 else str(k))
		var upto := 0 if k == 0 else (n if k == n + 1 else k)
		var p := AskedSteps.of(prod).question("say:" + step)
		var text := String(p.get("system", "")) + "\n" + String(p.get("prompt", ""))
		_ok(not text.strip_edges().is_empty(), "the producer built no prompt for %s" % step)
		for j in range(upto + 1, n + 1):
			if text.contains(String(names[j - 1])) or text.contains("booklet text number %d" % j) \
					or text.contains("art for card %d" % j):
				prod_leaks += 1
				print("  card %d (%s) is in the producer's prompt for %s" % [j, names[j - 1], step])
		if step.is_valid_int():
			_ok(text.contains(String(names[upto - 1])), "the producer's prompt for card %d does not name it" % upto)
		# The paintings sent: card K's own for card K when it is one the reader may stop on, all of them for
		# the close, none before
		var sent: Array = []
		for im: Variant in p.get("images", []):
			sent.append(String((im as Dictionary)["path"]).get_file())
		var want: Array = []
		if step == "close":
			for j in range(1, n + 1):
				want.append("card_%d.png" % j)
		elif step.is_valid_int() \
			and bool(Draws.some_of(Dealt.row_of(EpisodePlan.DEALT)["draw"]["remarks"], ep.seed, n)[upto - 1]):
			want = ["card_%d.png" % upto]
		_ok(sent == want, "the reader's prompt for %s is sent the paintings %s, not %s" % [step, str(sent), str(want)])
		_ok(want.is_empty() == not (text.contains("painting above") or text.contains("paintings above")),
			"the reader's prompt for %s %s the paintings it is sent"
				% [step, "is not told about" if not want.is_empty() else "speaks of"])
		# A card read with the cards already down: exactly the ones the seed picks (its row's `links`)
		var linked := step.is_valid_int() \
			and bool(Draws.some_of(Dealt.row_of(EpisodePlan.DEALT)["draw"]["links"], ep.seed, n)[upto - 1])
		_ok(linked == text.contains("READ WITH THE CARDS ALREADY ON THE TABLE"),
			"the reader's prompt for %s is%s told to read it with the cards already down" % [step, " not" if linked else ""])
	_ok(prod_leaks == 0, "%d later card(s) reached a prompt the producer builds" % prod_leaks)
	print("cards_check: no cheating - %d reader prompts, %d leaks (%d through the producer)" % [n + 2, leaks, prod_leaks])
	return true


func _redo() -> bool:
	var n := 4
	var ep := _episode(n)
	for s: Variant in ["image:back", "image:surface", "image:backdrop"]:
		ep.write_text(s, "png")
	for k in range(1, n + 1):
		ep.write_text("image:card:%d" % k, "png")
	ep.write_text("say:close", "Bye.")
	ep.write_text("script", "<!-- table: shuffle -->")
	ep.write_json("table", {"things": []})
	_ok(ep.complete(), "a fully written episode is not complete")
	ep.invalidate("design:2")
	for s: Variant in ["design:2", "image:card:2", "say:2", "say:3", "say:4", "say:close", "script"]:
		_ok(not ep.has(s), "redoing design 2 kept %s" % s)
	for s: Variant in ["design:1", "design:3", "image:card:1", "image:card:3", "image:back", "say:1", "say:intro"]:
		_ok(ep.has(s), "redoing design 2 took %s with it" % s)
	ep.invalidate("image:back")
	_ok(not ep.has("image:back") and ep.has("image:card:3"), "redoing the back took a card's picture with it")
	# A step is kept, never deleted: made, it is recorded from what it was made from; that changed, it is
	# stale and still there; locked, Generate passes it by; changed by a hand it is no lock, and stale it is brought up to date;
	# what is written over or thrown away is a version back, and comes back, kept
	ep.write_text("say:2", "Two.")
	ep.write_text("say:intro", "Hello.")
	ep.note_made("say:intro", "reader")
	ep.note_made("say:1", "reader")
	ep.note_made("say:2", "reader")
	_ok(not ep.stale("say:1"), "a step just made is stale")
	var back := ep.versions("say:intro").size()
	ep.write_text("say:intro", "Hello again.")
	_ok(ep.stale("say:1") and ep.has("say:1"), "a passage made from a changed one is not stale, or is gone")
	_ok(not ep.stale("design:1"), "the control: a step not made from it went stale")
	_ok(ep.versions("say:intro").size() == back + 1, "the passage written over was not kept a version back")
	_ok(not ep.kept("say:1") and ep.set_kept("say:1", true).is_empty() and ep.kept("say:1"), "a step was not kept")
	_ok(ep.set_kept("say:1", false).is_empty() and not ep.kept("say:1"),
		"the control: a step given back to Generate is still kept")
	var hand := FileAccess.open(ep.file_of("say:2"), FileAccess.WRITE)
	hand.store_string("Changed by hand.")
	hand.close()
	_ok(not ep.kept("say:2") and ep.changed_by_hand("say:2"), "a step changed by hand is locked, or not seen changed")
	hand = FileAccess.open(ep.file_of("say:1"), FileAccess.WRITE)
	hand.store_string("One, by hand.")
	hand.close()
	_ok(ep.updates("say:1") and not ep.updates("design:1"),
		"a stale step a hand changed is not brought up to date (control: one no hand changed is)")
	_ok(ep.set_kept("say:1", true).is_empty() and not ep.updates("say:1") and ep.set_kept("say:1", false).is_empty(),
		"a locked one is brought up to date")
	_ok(ep.restore("say:intro", ep.versions("say:intro").size() - 1).is_empty() and ep.read_text("say:intro") == "Hello."
		and ep.kept("say:intro"),
		"a version did not come back, kept: %s" % ep.read_text("say:intro"))
	var moved := ep.invalidate("say:intro")
	_ok(not ep.has("say:intro") and not ep.has("say:1") and not ep.versions("say:intro").is_empty()
		and not ep.versions("say:1").is_empty(),
		"a step thrown away was deleted, not kept a version back: %s" % str(moved))
	ep.write_text("say:intro", "Hello.")
	ep.write_text("say:1", "One.")
	ep.write_text("say:2", "Two.")
	ep.invalidate("say:intro")
	_ok(not ep.has("say:1") and ep.has("design:1"), "redoing the intro did not redo every passage after it")
	ep.invalidate("plan")
	_ok(not ep.has("draw") and not ep.has("design:1") and not ep.has("image:card:1"),
		"redoing the plan left the episode's cards")
	return true


func _helpers() -> bool:
	_ok(WrittenJson.read("```json\n{\"a\": 1}\n```") is Dictionary, "a fenced JSON reply is not read")
	_ok(WrittenJson.read("Sure! {\"a\": {\"b\": 2}} Hope that helps.") is Dictionary,
		"a JSON reply with words around it is not read")
	_ok(WrittenJson.read("no json here") == null, "a reply with no JSON reads as JSON")
	var c := PassageText.clean_spoken("\"# Intro\n*shuffles the deck*\nHello, my loves \u2014 welcome.\n[pause]\n**Truly.**\"")
	_ok(not c.contains("#") and not c.contains("shuffles") and not c.contains("[") and not c.contains("\u2014"),
		"stage directions or markup survive the cleanup: %s" % c)
	_ok(c.contains("Hello, my loves - welcome.") and c.contains("**Truly.**"),
		"the cleanup lost words, or flattened a bold word to an italic one: %s" % c)
	var look := PrintedFace.look_safe({"palette": ["red", "#zzzzzz"], "title_face": "Comic Sans",
		"frame": {"style": "weird"}, "foil": 7})
	var objs := PrintedFace.look_safe({"candles": 9})
	_ok((look["palette"] as Array).size() >= 3, "a bad palette was kept")
	_ok(String(look["title_face"]) == "roman", "an unknown face was kept")
	_ok(look["candles"] is int and look["candles"] == 1, "a look that says no candles has not one: %s" % str(look["candles"]))
	_ok(int(objs["candles"]) == LayoutPlacer.limits("table").lit, "the candles were not clamped: %d" % int(objs["candles"]))
	_ok(PaperEpisode.passage("T", "B", {"look": objs}, "intro", [], [],
		1).prompt_of().contains("four lit candles and the reader's own things"),
		"the reader is not told what is on the table")
	_ok(String((look["frame"] as Dictionary)["style"]) == "line", "an unknown frame was kept")
	_ok(float(look["foil"]) == 1.0, "foil was not clamped")
	_ok(Manuscript.slug("Truthful Tarot!") == "truthful-tarot", "the show's slug is %s" % Manuscript.slug("Truthful Tarot!"))
	return true


## Lanes, on the queue itself, with no subprocess: two text jobs in one lane and one outside it.
func _lanes() -> bool:
	AgentJobs._queue = [
		{"id": "a", "kind": "text", "lane": "L"},
		{"id": "b", "kind": "text", "lane": "L"},
		{"id": "c", "kind": "text"}]
	AgentJobs._running = {}
	_ok(AgentJobs._next_startable() == 0, "the first job in a lane cannot start")
	AgentJobs._running = {"a": AgentJobs._queue.pop_at(0)}
	_ok(AgentJobs._next_startable() == 1, "a job ran beside another in its own lane")
	AgentJobs._running["c"] = AgentJobs._queue.pop_at(1)
	_ok(AgentJobs._next_startable() == -1, "a job started past the kind's limit or its lane")
	AgentJobs._running.erase("a")
	_ok(AgentJobs._next_startable() == 0, "a lane did not move on once its job ended")
	AgentJobs._queue = []
	AgentJobs._running = {}
	return true


## Replies of the wrong shape are reshaped as they land, and still build a reader's prompt; a
## local step that writes nothing is a failure on screen.
func _landing() -> bool:
	Episode.root = "user://cards_check"
	var ep := Episode.open("check-show", 777)
	ep.invalidate("plan")
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	var err := prod._lands("plan", JSON.stringify({"episode_title": "T", "tags": "one, two",
		"spread": {"name": "S", "positions": ["Past", {"name": "Present", "asks": "now"}, 7]},
		"look": {"deck_name": "D"}}))
	_ok(err.is_empty(), "a plan of the wrong shape was refused: %s" % err)
	var plan: Dictionary = ep.read_json("plan") if ep.read_json("plan") is Dictionary else {}
	var pos: Array = ((plan.get("spread", {}) as Dictionary).get("positions", [])) as Array
	_ok(pos.size() == 3 and pos[0] is Dictionary and String((pos[0] as Dictionary)["name"]) == "Past"
		and String((pos[2] as Dictionary)["name"]) == "7", "positions were not reshaped: %s" % str(pos))
	_ok(plan.get("tags") is Array and plan.get("tags") == ["one", "two"], "tags as one string were not split: %s"
		% str(plan.get("tags")))
	var d_err := prod._lands("design:1", JSON.stringify({"art": "a gate", "booklet": {
		"keywords": "love, union", "upright": "together"}}))
	var design: Variant = ep.read_json("design:1")
	_ok(d_err.is_empty() and design is Dictionary
		and ((design as Dictionary)["booklet"] as Dictionary)["keywords"] == ["love", "union"],
		"keywords as one string were not split: %s" % str(design))
	# the draw, then a reader's prompt from what landed
	prod.spec["deck"] = FixtureDeck.cards()
	prod._make_step("draw")
	var p := AskedSteps.of(prod).question("say:1")
	_ok(String(p.get("prompt", "")).contains("Past") and String(p.get("prompt", "")).contains("love, union"),
		"a reader's prompt could not be built from reshaped replies")
	# A step that writes nothing says so - two-sided: one that wrote its file does not
	var quiet := ShowProducer.new(ep, {})
	quiet._finish("script", "")
	_ok(not quiet.error_of("script").is_empty(), "a local step that wrote nothing was taken as done")
	quiet._finish("draw", "")
	_ok(quiet.error_of("draw").is_empty(), "a local step that wrote its file was taken as failed")
	# A deck cut below the spread the plan was made for is an error, not an index past the end
	ep.invalidate("draw")
	var short := ShowProducer.new(ep, {"deck": [{"key": "a", "name": "A"}]})
	short._make_step("draw")
	_ok(not short.error_of("draw").is_empty() and not ep.has("draw"), "a draw ran past the end of a small deck")
	ep.invalidate("plan")
	print("cards_check: landing - reshaped plan, booklet and a reader's prompt from them")
	return true


func _printing_inventory() -> bool:
	Episode.root = "user://cards_check"
	var ep := Episode.open("printing-inventory", 778)
	ep.invalidate("plan")
	var deck: Array = []
	for i in 12:
		deck.append({"name": "Card %d" % i, "series": "First" if i < 8 else "Second"})
	var prod := ShowProducer.new(ep, {"title": "Box", "brief": "A mixed box.", "chooses": true})
	var err := prod._lands("plan", JSON.stringify({"spread": {"positions": [{}, {}, {}]},
		"look": {"series": [{"name": "First", "card_back": "red"}, {"name": "Second", "card_back": "blue"}]},
		"deck": deck}))
	_ok(err.is_empty(), "a mixed box plan did not land: %s" % err)
	if not err.is_empty():
		return true
	var plan: Dictionary = ep.read_json("plan")
	var inventory: Dictionary = plan.get("inventory", {})
	_ok(int(inventory.get("count", 0)) == 12 and int((inventory.get("printings", {}) as Dictionary).get("Second", 0)) == 4,
		"the box's count and printing mix were not kept")
	var cards: Array = (plan["deck"] as Array).slice(0, 3)
	ep.write_json("draw", {"cards": cards})
	_ok(ep.steps().has("image:back:second"), "an undrawn printing's back was not scheduled")
	ep.invalidate("plan")
	return true


## A rerun starts from a cleared folder: the last run's picture or reply would otherwise be taken
## for this run's when it ends without writing one.
func _rerun_clears() -> bool:
	var dir := ProjectSettings.globalize_path("user://cards_check/jobs_rerun")
	DirAccess.make_dir_recursive_absolute(dir)
	for f: Variant in ["image.png", "reply.jsonl", "prompt.txt"]:
		Files.write_text(dir.path_join(f), "old")
	var err := AgentJobs.clear_outputs({"kind": "image", "dir": dir})
	_ok(err.is_empty() and not FileAccess.file_exists(AgentJobs.paint_target(dir)),
		"a painter's rerun starts beside the last run's picture")
	err = AgentJobs.clear_outputs({"kind": "text", "dir": dir})
	_ok(err.is_empty() and not FileAccess.file_exists(dir.path_join("reply.jsonl")),
		"a writer's rerun starts beside the last run's reply")
	_ok(FileAccess.file_exists(dir.path_join("prompt.txt")), "clearing a rerun took the prompt record with it")
	return true


## A scrub into a reading that repeats itself: the same start words at two places, and the one
## nearest where the scrub landed wins - two-sided: with no hint, the first.
func _scrub_near() -> bool:
	var norms := PackedStringArray(["oh", "wow", "okay", "so", "the", "tower", "oh", "wow", "okay", "so", "the", "star"])
	var start := PackedStringArray(["oh", "wow", "okay", "so", "the"])
	_ok(WordMatch.find_run(norms, start) == 0, "with no hint the first match did not win")
	_ok(WordMatch.find_run(norms, start, 7) == 6, "a scrub near the repeat started at the first one")
	_ok(WordMatch.find_run(norms, start, 1) == 0, "a scrub near the first started at the repeat")
	# a better match still beats a nearer one
	var exact := PackedStringArray(["oh", "wow", "okay", "so", "the", "star"])
	_ok(WordMatch.find_run(norms, exact, 0) == 6, "a nearer, worse match beat an exact one")
	return true


## The spread lies clear of the deck: two rows reaching into its corner step back, or aside, by
## the least that clears it; a spread nowhere near it is not moved.
func _clear_of_deck() -> bool:
	var card := Vector2(0.07, 0.12)
	var keep := Rect2(0.17 - 0.035 - 0.012, 0.04 - 0.06 - 0.012, 0.07 + 0.024, 0.12 + 0.024)
	var rows: Array = []
	for i in 10:
		var row := 0 if i < 5 else 1
		var k := i if row == 0 else i - 5
		rows.append({"pos": Vector3((float(k) - 2.0) * 0.085, 0.0, -0.165 + float(row) * 0.1344), "yaw": 0.02})
	var touching := 0
	for sl: Variant in rows:
		touching += 1 if FlatLay.foot(sl["pos"], sl["yaw"], card).intersects(keep) else 0
	_ok(touching > 0, "the control does not reach the deck - the check below proves nothing")
	var off := FlatLay.clear_of(rows, card, keep)
	var still := 0
	for sl: Variant in rows:
		var moved: Vector3 = (sl["pos"] as Vector3) + Vector3(off.x, 0.0, off.y)
		still += 1 if FlatLay.foot(moved, sl["yaw"], card).intersects(keep) else 0
	_ok(still == 0, "%d cards still lie in the deck after the spread moved by %s" % [still, str(off)])
	_ok(off.length() < 0.12, "the spread moved %.3f to clear the deck" % off.length())
	var far: Array = [{"pos": Vector3(-0.1, 0.0, -0.1), "yaw": 0.0}, {"pos": Vector3(0.0, 0.0, -0.1), "yaw": 0.0}]
	_ok(FlatLay.clear_of(far, card, keep) == Vector2.ZERO, "a spread clear of the deck was moved")
	# a card past the deck's far side rules out stepping aside (it would cross the deck)
	var past: Array = [{"pos": Vector3(0.14, 0.0, 0.03), "yaw": 0.0}, {"pos": Vector3(0.3, 0.0, 0.03), "yaw": 0.0}]
	var po := FlatLay.clear_of(past, card, keep)
	_ok(po.x == 0.0 and po.y < 0.0, "a spread was stepped aside through the deck: %s" % str(po))
	return true


## Deleting an episode takes its whole folder - jobs and all - out of the show's history, and
## leaves the show's other episodes as they were. The trash is swapped for a plain delete here,
## so the check never fills the author's trash.
func _trash_episode() -> bool:
	Episode.root = "user://cards_check"
	var eps: Array = []
	for seed: Variant in [5, 6]:
		var ep := Episode.open("trash-show", seed)
		ep.write_json("plan", {"episode_title": "Episode %d" % seed})
		Files.write_text(ep.job_dir("plan").path_join("prompt.txt"), "a prompt")
		eps.append(ep)
	var seeds := func() -> Array:
		var out: Array = []
		for h: Variant in Episode.history("trash-show"):
			out.append(int((h as Dictionary)["seed"]))
		out.sort()
		return out
	_ok(seeds.call() == [5, 6], "the show does not list both episodes before a delete: %s" % str(seeds.call()))
	Episode.discard = Files.remove_tree
	var err := (eps[0] as Episode).trash()
	_ok(err.is_empty(), "deleting an episode failed: %s" % err)
	_ok(not DirAccess.dir_exists_absolute((eps[0] as Episode).dir), "a deleted episode's folder is still there")
	_ok(seeds.call() == [6], "after deleting #5 the show lists %s" % str(seeds.call()))
	_ok((eps[1] as Episode).has("plan"), "deleting one episode touched another")
	_ok(not (eps[0] as Episode).trash().is_empty(), "deleting an episode that is not there succeeded")
	(eps[1] as Episode).trash()
	Episode.discard = Callable()
	return true


## The reader sees the painting. The order: a card's passage waits for its picture, and painting a
## card again rewrites its passage and every one after it (they were written looking at it), but
## not the next card's picture. The prompt: told to talk about the painting, and given no
## designer's plan for it. The picture: no larger than the edge it is sent at, upside down for a
## reversed card - and a picture that cannot be read stops the run rather than going unseen.
func _pictures() -> bool:
	var n := 4
	var ep := _episode(n)
	for k in range(1, n + 1):
		ep.write_text("image:card:%d" % k, "png")
	ep.write_text("say:close", "Bye.")
	ep.write_text("script", "<!-- table: shuffle -->")
	_ok(ep.needs("say:2").has("image:card:2") and not ep.needs("say:intro").has("image:card:1"),
		"a card's passage does not wait for its painting: %s" % str(ep.needs("say:2")))
	ep.invalidate("image:card:3")
	for s: Variant in ["image:card:3", "say:3", "say:4", "say:close", "script"]:
		_ok(not ep.has(s), "painting card 3 again kept %s" % s)
	for s: Variant in ["image:card:4", "say:2", "image:card:2", "design:3"]:
		_ok(ep.has(s), "painting card 3 again took %s with it" % s)
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	var plan: Dictionary = ep.read_json("plan")
	var told := {"prompt": PaperEpisode.passage("T", "B", plan, "2", _said(prod, 1), _drawn(prod, 2), n, true).prompt_of()}
	_ok(String(told["prompt"]).contains("painting above") and not String(told["prompt"]).contains("art for card 2"),
		"a pictured card's prompt still describes the designer's plan, or never mentions the painting")
	var blind := {"prompt": PaperEpisode.passage("T", "B", plan, "2", _said(prod, 1), _drawn(prod, 2), n, false).prompt_of()}
	_ok(String(blind["prompt"]).contains("art for card 2"), "with no painting, the designer's plan is not given either")
	# the picture itself: a tall one, red over blue, sent at the edge, and turned over
	var img := Image.create(1200, 1800, false, Image.FORMAT_RGB8)
	img.fill_rect(Rect2i(0, 0, 1200, 900), Color(0.9, 0.1, 0.1))
	img.fill_rect(Rect2i(0, 900, 1200, 900), Color(0.1, 0.1, 0.9))
	var path := ProjectSettings.globalize_path("user://cards_check/picture.png")
	img.save_png(path)
	for flip: Variant in [false, true]:
		var b := TextGen.image_block(path, flip)
		var raw := Marshalls.base64_to_raw(String(((b.get("source", {}) as Dictionary).get("data", ""))))
		var back := Image.new()
		_ok(back.load_jpg_from_buffer(raw) == OK and maxi(back.get_width(), back.get_height()) == TextGen.PICTURE_EDGE,
			"a picture is not sent as a JPEG at %d px on its long edge" % TextGen.PICTURE_EDGE)
		var top := back.get_pixel(back.get_width() / 2, 10)
		_ok((top.r > top.b) != flip, "a %s picture arrives %s" % ["reversed" if flip else "upright",
			"right way up" if top.r > top.b else "upside down"])
	var m := TextGen.Claude.compose({"prompt": "Read it.", "images": [{"path": path, "label": "Card 1:", "flip": true}]})
	var content: Array = (((JSON.parse_string(String(m["input"])) as Dictionary)["message"] as Dictionary)["content"]) as Array
	_ok(content.size() == 3 and String((content[0] as Dictionary)["text"]) == "Card 1:"
		and String((content[1] as Dictionary)["type"]) == "image" and String((content[2] as Dictionary)["text"]) == "Read it.",
		"the message is not the label, the picture, then the prompt")
	_ok(String(m["shown"]).begins_with("[picture: Card 1 (turned over, as it lies) - picture.png]"),
		"the prompt record does not list the picture sent: %s" % String(m["shown"]).substr(0, 80))
	var gone := TextGen.Claude.compose({"prompt": "x", "images": [{"path": path + ".missing"}]})
	_ok(not String(gone["error"]).is_empty(), "a picture that cannot be read did not stop the run")
	# Codex, the other writer: told to work from the message alone, the pictures attached as files
	# in order and named in the message, read-only
	var job := {"dir": "/tmp/job", "system": "The system.", "prompt": "Read it.", "tier": "fast",
		"images": [{"path": path, "label": "Card 1:", "flip": true}, {"path": path, "label": "Card 2:"}]}
	var cm := TextGen.Codex.compose(job)
	var cp := String(cm["prompt"])
	_ok(cp.begins_with(TextGen.Codex.ONLY_THIS) and cp.contains("The system.") and cp.ends_with("Read it.")
		and cp.contains("Attached picture 1 - Card 1") and cp.contains("Attached picture 2 - Card 2"),
		"the Codex writer's message is not the instruction, the system prompt, the pictures, then the prompt")
	var argv := TextGen.Codex.argv(job, cm["pictures"])
	var at := argv.find("--image=/tmp/job/picture_1.jpg")
	_ok(at >= 0 and argv.find("--image=/tmp/job/picture_2.jpg") == at + 1 and argv.find("--") > at + 1
		and argv[argv.find("-s") + 1] == "read-only", "the Codex writer's command line is wrong: %s" % " ".join(argv))
	_ok(bool((cm["pictures"][0] as Dictionary)["flip"]) and not bool((cm["pictures"][1] as Dictionary)["flip"]),
		"a reversed card's picture is not turned over for Codex")
	_ok(TextGen.has("codex") and TextGen.has("claude"), "the writers on offer are not Claude and Codex")
	# The model: the one chosen for a job wins over its tier's; none chosen is the CLI's own
	_ok(TextGen.Claude.model_of({"tier": "fast"}) == "sonnet" and TextGen.Claude.model_of({"tier": "best"}) == "opus"
		and TextGen.Claude.model_of({"tier": "fast", "model": "fable"}) == "fable",
		"a chosen model does not win over the tier's, or the tiers lost their defaults")
	var chosen := TextGen.Codex.argv(dict_with(job, "model", "gpt-test"), [])
	_ok(chosen.find("-m") >= 0 and chosen[chosen.find("-m") + 1] == "gpt-test" and chosen.find("--") > chosen.find("-m"),
		"the Codex writer is not run on the model chosen for it")
	_ok(TextGen.Codex.argv(job, []).find("-m") < 0, "the Codex writer names a model when none was chosen")
	for list: Variant in [TextGen.Claude.models(), TextGen.Codex.models(), ImageGen.Codex.models()]:
		_ok((list as Array).size() >= 1 and String(((list as Array)[0] as Dictionary)["key"]) == "",
			"a model list does not open on the CLI's own default")
	return true


## No painted objects: an older plan that names some makes no step for them, and the planner is not
## asked for any - the things on the table are the set dresser's, modeled (see _table_step).
func _no_objects() -> bool:
	var ep := _episode(3)
	var plan: Dictionary = ep.read_json("plan")
	(plan["look"] as Dictionary)["objects"] = [{"what": "a cup", "size": "small"}, {"what": "a lamp", "size": "large"}]
	ep.write_json("plan", plan)
	var objects := ep.steps().filter(func(st: Variant) -> bool: return String(st).contains("object"))
	_ok(objects.is_empty(), "a plan naming objects still makes steps for them: %s" % str(objects))
	_ok(ep.steps().has("image:card:3") and ep.steps().has("image:surface"), "the plan's other steps went too: %s"
		% str(ep.steps()))
	var p := {"prompt": PaperEpisode.of("table", {}, {"seed": 7, "deck": FixtureDeck.cards()}).asked("plan")}
	_ok(p.has("prompt") and not String(p["prompt"]).contains("\"objects\""), "the planner is still asked for objects")
	return true


## The cards move after the words: every reader prompt says the table acts only between passages, and none is told to end on a
## move.
func _moves_after_words() -> bool:
	var n := 3
	var ep := _episode(n)
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	var plan: Dictionary = ep.read_json("plan")
	for step: Variant in ["intro", "1", str(n), "close"]:
		var upto := 0 if step == "intro" else (n if step == "close" else int(step))
		var said: Array = [] if step == "intro" else _said(prod, n if step == "close" else int(step) - 1)
		var text := String(PaperEpisode.passage("Test Tarot", "A brief.", plan, step, said, _drawn(prod, upto), n).prompt_of())
		_ok(text.contains(Rules.say("table/reader.moves")), "the %s prompt does not say when the cards move" % step)
		_ok(not text.contains("End on the moment"), "the %s prompt asks for a passage that ends ON a move" % step)
	return true


## A reader stops on a few paintings, and announces no move: the share of cards whose painting may be remarked on is seeded and
## never most of them; a card outside it is sent no painting and no description of one, and is told not to describe it. No prompt
## asks the reader to lead into a move. Two-sided: a card inside the share is sent its painting and told it may stop on it.
func _few_remarks() -> bool:
	var total := 0
	var most := 0
	for seed in range(1, 401):
		var r := Draws.some_of(Dealt.row_of(EpisodePlan.DEALT)["draw"]["remarks"], seed, 5)
		var c := r.count(true)
		total += c
		most = maxi(most, c)
		_ok(r == Draws.some_of(Dealt.row_of(EpisodePlan.DEALT)["draw"]["remarks"], seed, 5),
			"the remarks are not a function of the seed")
	_ok(most <= 3, "an episode of five may remark on %d paintings" % most)
	var mean := float(total) / 400.0
	_ok(mean > 0.6 and mean < 2.2, "the paintings remarked on average %.2f of five" % mean)
	var n := 3
	var ep := _episode(n)
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	var plan: Dictionary = ep.read_json("plan")
	var drawn := _drawn(prod, 2)
	(drawn[1] as Dictionary)["art"] = "ART-OF-CARD-TWO"
	var quiet := String(PaperEpisode.passage("T", "B", plan, "2", _said(prod, 1), drawn, n, false, [], [], [], false).prompt_of())
	_ok(not quiet.contains("ART-OF-CARD-TWO") and quiet.contains("you do not describe it"),
		"a card outside the share is told what its painting shows, or not told to leave it")
	var free := String(PaperEpisode.passage("T", "B", plan, "2", _said(prod, 1), drawn, n, true, [], [], [], true).prompt_of())
	_ok(free.contains("MAY stop on its picture") and not free.contains("you do not describe it"),
		"control: a card inside the share is not told it may stop on its picture")
	for step: Variant in ["intro", "1", "2", "close"]:
		var text := String(PaperEpisode.passage("T", "B", plan, step, _said(prod, 0 if step == "intro" else 1),
			_drawn(prod, 1 if step == "intro" else 2), n).prompt_of())
		_ok(not text.contains("lead into"), "the %s prompt asks the reader to lead into a move" % step)
	return true


## A reading builds: a seeded share of the cards after the first is told to read the card with the ones already down - at least
## one, never the first, never every card of a long reading - and the cards down reach it with their keywords. Two-sided: a card
## outside the share is not told to, and keywords are only ever of cards already drawn.
func _cards_meet() -> bool:
	var total := 0
	var all := 0
	for seed in range(1, 401):
		var l := Draws.some_of(Dealt.row_of(EpisodePlan.DEALT)["draw"]["links"], seed, 6)
		_ok(l == Draws.some_of(Dealt.row_of(EpisodePlan.DEALT)["draw"]["links"], seed, 6),
			"the links are not a function of the seed")
		_ok(not bool(l[0]), "the first card of %d is read with cards already down, of which there are none" % seed)
		var c := l.count(true)
		_ok(c >= 1, "episode %d of six reads no card with the ones before it" % seed)
		total += c
		all += 1 if c == 5 else 0
	var mean := float(total) / 400.0
	_ok(mean > 1.5 and mean < 3.5, "of five cards after the first, %.2f on average are read with the ones down" % mean)
	_ok(all == 0, "%d readings of six read every card after the first with the ones down" % all)
	_ok(Draws.some_of(Dealt.row_of(EpisodePlan.DEALT)["draw"]["links"], 9, 1) == [false]
		and Draws.some_of(Dealt.row_of(EpisodePlan.DEALT)["draw"]["links"], 9, 2) == [false, true],
		"a reading of one or two cards links wrongly")
	var n := 3
	var ep := _episode(n)
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	var plan: Dictionary = ep.read_json("plan")
	var drawn := _drawn(prod, 2)
	var told := String(PaperEpisode.passage("T", "B", plan, "2", _said(prod, 1), drawn, n, false, [], [], [], false,
		true).prompt_of())
	var not_told := String(PaperEpisode.passage("T", "B", plan, "2", _said(prod, 1), drawn, n, false, [], [], [], false,
		false).prompt_of())
	_ok(told.contains("READ WITH THE CARDS ALREADY ON THE TABLE"),
		"a card in the share is not told to read it with the cards down")
	_ok(not not_told.contains("READ WITH THE CARDS ALREADY ON THE TABLE"), "control: a card outside the share is told to as well")
	var down := PackedStringArray()
	for line in told.split("\n"):
		if line.begins_with("- "):
			down.append(line)
	var listed := "\n".join(down)
	_ok(listed.contains(String((prod.made.fact("drawn_k", 1) as Dictionary)["name"])) and listed.contains(": kw1"),
		"the card already down does not reach the reader with its keywords:\n" + listed)
	_ok(not listed.contains("kw2"), "the card just turned is listed as down, keywords and all")
	_ok(not told.contains("kw3"), "a card not yet drawn reached the reader by its keywords")
	var first := String(PaperEpisode.passage("T", "B", plan, "1", _said(prod, 0), _drawn(prod, 1), n, false, [], [], [], false,
		true).prompt_of())
	_ok(not first.contains("READ WITH THE CARDS ALREADY ON THE TABLE"),
		"the first card, with nothing down, is told to read it with the cards down")
	return true


## The art director. On an episode mid-way, driven through the producer's own landing with the verdicts an agent would give:
## - a card not read yet waits for its check, and one already read (an episode made before checks) has none - the control: the
##   same card unread asks for one again;
## - "keep" writes the check and leaves the painting; "repaint" deletes the painting and what was made from it, keeps its faults,
##   and the painter of the next is told them - and after repaints sends back, the last painting stands and the reader is told
##   what it gets wrong (the control: a kept card's reader is told nothing of the kind); a reply that is no verdict is a failure,
##   not a pass;
## - a person painting a card again by hand starts it with nothing sent back.
func _art_director() -> bool:
	var n := 3
	var ep := _episode(n)
	for s: Variant in ["image:back", "image:surface", "image:backdrop"]:
		ep.write_text(s, "png")
	ep.write_json("table", {"things": []})
	ep.write_text("say:close", "Bye.")
	ep.write_text("script", "<!-- table: shuffle -->")
	for k in range(1, n + 1):
		ep.write_text("image:card:%d" % k, "png")
	_ok(not ep.steps().has("check:2") and ep.complete(), "a card read before checks were made asks for one")
	for k in range(2, n + 1):
		Files.remove(ep.file_of("say:%d" % k))
	_ok(ep.steps().has("check:2") and ep.needs("say:2").has("check:2") and not ep.complete(),
		"control: a card not read yet does not wait for its check")
	_ok(ep.needs("check:2").has("image:card:2") and ep.needs("check:2").has("design:2"), "a check does not wait for its painting")
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	_ok(not prod._lands("check:2", "I like it.").is_empty(), "a reply that is no verdict landed as one")
	const SENDS := 2
	# KEEP
	_ok(prod._lands("check:2", '{"verdict": "keep", "faults": []}').is_empty() and ep.has("check:2")
		and bool((ep.read_json("check:2") as Dictionary).get("kept", false)) and ep.has("image:card:2"),
		"a kept painting was not kept")
	# Sent back, and painted again with its faults told
	var fault := "the clasp reads as two right hands; he offers his LEFT hand, his right hangs taped"
	_ok(prod._lands("check:3", '{"verdict": "repaint", "faults": ["%s"]}' % fault).is_empty(), "a send-back failed")
	_ok(not ep.has("check:3") and not ep.has("image:card:3") and ep.has("design:3") and ep.has("image:card:2"),
		"a painting sent back was not taken away alone (and its design kept)")
	_ok(ep.sent_back("image:card:3") == [[fault]], "the faults sent back were not kept: %s" % str(ep.sent_back("image:card:3")))
	var look: Dictionary = PrintedFace.look_of((prod.made.fact("look") as Dictionary),
		(prod.made.fact("drawn_k", 3) as Dictionary))
	var told := PaperEpisode.card_drawn(look, (prod.made.fact("drawn_k", 3) as Dictionary), "art", true, 1, [fault])
	_ok(told.contains("sent it back for") and told.contains(fault), "the painter of the next painting is not told its faults")
	_ok(not PaperEpisode.card_drawn(look, (prod.made.fact("drawn_k", 3) as Dictionary), "art", true, 1).contains("sent it back"),
		"control: a first painting is told of faults")
	# ...up to repaints times: then the painting stands, and the reader is told what it gets wrong
	for r in range(1, SENDS):
		ep.write_text("image:card:3", "png")
		prod._lands("check:3", '{"verdict": "repaint", "faults": ["round %d"]}' % r)
	_ok(ep.sent_back("image:card:3").size() == SENDS, "sent back %d times, not %d"
		% [ep.sent_back("image:card:3").size(), SENDS])
	ep.write_text("image:card:3", "png")
	_ok(prod._lands("check:3", '{"verdict": "repaint", "faults": ["still two right hands"]}').is_empty()
		and ep.has("check:3") and ep.has("image:card:3"), "past its send-backs, the last painting does not stand")
	var stands: Dictionary = ep.read_json("check:3")
	_ok(not bool(stands.get("kept", true)) and Array(stands.get("faults", [])) == ["still two right hands"],
		"a painting that stands with faults does not say so: %s" % str(stands))
	ep.write_text("say:2", "Passage for card 2.")
	var reader := String(AskedSteps.of(prod).question("say:3").get("prompt", ""))
	_ok(reader.contains("DOES NOT QUITE SHOW WHAT THE CARD SAYS") and reader.contains("still two right hands"),
		"the reader of a painting that stands with faults is not told them")
	_ok(not String(AskedSteps.of(prod).question("say:2").get("prompt", "")).contains("DOES NOT QUITE SHOW"),
		"control: the reader of a kept painting is told it falls short")
	# A person painting it again starts it afresh
	ep.invalidate("image:card:3")
	_ok(ep.sent_back("image:card:3").is_empty(), "a card painted again by hand starts with what was sent back of the last one")
	# The prompt: the painting, what it was painted from, what is printed with it, and the cards before it
	var card := (prod.made.fact("drawn_k", 3) as Dictionary)
	var text := PaperEpisode.drawn_in(look, "check:3", {"drawn_k": card, "cards_before": [1, 2]})
	_ok(text.contains(String(card["art"])) and text.contains("booklet text number 3 upright") and text.contains("kw3"),
		"the art director is not shown what the card was painted from and what is printed with it")
	_ok(text.contains("The 2 after it are the cards") and text.contains("A COPY OF AN EARLIER CARD"),
		"the art director is not told of the earlier cards it is shown")
	var first := PaperEpisode.drawn_in(look, "check:1",
		{"drawn_k": (prod.made.fact("drawn_k", 1) as Dictionary), "cards_before": []})
	_ok(not first.contains("A COPY OF AN EARLIER CARD") and first.contains("The attached image is the painting"),
		"control: the first card's art director is told of earlier cards")
	_ok(not text.contains("{{") and not first.contains("{{"), "a name in the art director's prompt was left unfilled")
	return true


## Each designer is shown the cards designed before it: designs are made in drawing order, each shown the earlier ones' pictures -
## never their entries - and a redesign keeps the cards after it. Two-sided: the first card's designer is shown none.
func _designed_in_order() -> bool:
	var ep := _episode(3)
	_ok(ep.needs("design:2").has("design:1") and not ep.needs("design:1").has("design:0"),
		"designs are not made in drawing order")
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	var look: Dictionary = prod.made.fact("look")
	var sib := [{"k": 1, "name": String((prod.made.fact("drawn_k", 1) as Dictionary)["name"]),
		"art": String((prod.made.fact("drawn_k", 1) as Dictionary)["art"])}]
	var told := String(PaperEpisode.designing(look, (prod.made.fact("drawn_k", 2) as Dictionary), true, [], "booklet", sib))
	_ok(told.contains("ALREADY DESIGNED FOR TONIGHT'S DRAW") and told.contains("art for card 1"),
		"a designer is not shown the cards designed before it")
	_ok(not told.contains("booklet text number 1"), "a designer is shown an earlier card's entry")
	var alone := String(PaperEpisode.designing(look, (prod.made.fact("drawn_k", 1) as Dictionary), true, [], "booklet"))
	_ok(not alone.contains("ALREADY DESIGNED"), "control: the first card's designer is told of cards before it")
	_ok(told.contains("WHAT THE PICTURE MUST SHOW, IT SHOWS PLAINLY") and alone.contains("which hand or which side"),
		"a designer is not told what a painting cannot be trusted to show")
	return true


## A burst's moments are ones that happen: the set dresser of a reading with no jumper is not offered the
## jumper's moment, and is told so; one with a jumper is (the control). Whether a card jumps comes from the
## seed alone, as the draw has it.
func _burst_moments() -> bool:
	var ep := _episode(3)
	var plan: Dictionary = ep.read_json("plan")
	var lets := plan.duplicate(true)
	lets["staging"] = {"source": "deck", "jumpers": true}
	var asked := {}
	for seed in range(1, 200):
		var leaps := PaperEpisode.leaps(seed, lets)
		if not asked.has(leaps):
			asked[leaps] = PaperEpisode.dressed(lets, seed, false)
	var without := String(asked[false])
	var with := String(asked[true])
	_ok(not without.contains("- \"jumper\":") and without.contains("no card leaps out of the deck"),
		"a reading with no jumper is offered a burst on one")
	_ok(with.contains("- \"jumper\":") and with.contains("the first card leaps out"),
		"control: a reading with a jumper is not offered its moment")
	_ok(with.contains("\"which\""), "the set dresser is not told a burst can pick which time it marks")
	# A card jumps only where the plan lets one (`staging.jumpers`, the producer's), and out of no box
	var boxed := plan.duplicate(true)
	boxed["staging"] = {"source": "box", "jumpers": true}
	var jumped := 0
	for seed in range(1, 201):
		var j := PaperEpisode.leaps(seed, lets)
		jumped += 1 if j else 0
		_ok(not PaperEpisode.leaps(seed, plan), "a plan that lets no card jump jumps")
		_ok(not PaperEpisode.leaps(seed, boxed), "a card jumps out of a box")
	_ok(jumped > 30 and jumped < 90, "about %d%% of readings jump, not %d of 200"
		% [roundi(float(Dealt.row_of(EpisodePlan.DEALT)["draw"]["jumps"]) * 100.0), jumped])
	return true


## Which way up a card comes, and whether one jumps, are the plan's: the staging keeps the producer's choice - by default no
## reversals and no jumper, and never a jumper out of a box - and the draw turns the seed's cards upside down only when the plan
## lets them come so: read reversed, or righted (`righted`, read the right way up). The same seed turns the same cards either way,
## and a plan of none turns none. The producer is told every choice; a reader is told its card was righted, and only that reader.
func _ways_up() -> bool:
	var bare := EpisodePlan.staging_of({})
	_ok(String(bare["reversals"]) == "none" and not bool(bare["jumpers"]),
		"a plan that says nothing reads reversals or lets a card jump")
	_ok(String(EpisodePlan.staging_of({"staging": {"reversals": "sideways"}})["reversals"]) == "none",
		"a junk reversals was kept")
	_ok(String(EpisodePlan.staging_of({"staging": {"reversals": "Righted"}})["reversals"]) == "righted",
		"control: a righted plan was not kept")
	_ok(bool(EpisodePlan.staging_of({"staging": {"jumpers": true}})["jumpers"]),
		"control: a deck's plan that lets a card jump was refused")
	_ok(not bool(EpisodePlan.staging_of({"staging": {"source": "box", "jumpers": true}})["jumpers"]),
		"a card may jump out of a box")
	_ok(not bool(EpisodePlan.staging_of({"staging": {"jumpers": "yes"}})["jumpers"]),
		"a jumpers that is not true or false was taken")
	Episode.root = "user://cards_check"
	var ep := Episode.open("check-show", 4243)
	var turned := {}
	var prompts := {}
	for way: Variant in ["none", "read", "righted"]:
		ep.invalidate("plan")
		var positions: Array = []
		for i in 10:
			positions.append({"name": "Position %d" % (i + 1), "asks": "a question"})
		ep.write_json("plan", {"episode_title": "T", "spread": {"name": "S", "positions": positions},
			"staging": {"reversals": way}, "look": PrintedFace.look_safe({"deck_name": "D"})})
		var prod := ShowProducer.new(ep, {"title": "T", "brief": "B", "deck": FixtureDeck.cards()})
		prod._make_step("draw")
		var rev: Array = []
		var right: Array = []
		for k in range(1, int(ep.says("cards_n")) + 1):
			var c := (prod.made.fact("drawn_k", k) as Dictionary)
			if bool(c["reversed"]):
				rev.append(k)
			if bool(c["righted"]):
				right.append(k)
		turned[way] = [rev, right]
		if way == "righted" and not right.is_empty():
			var plain := 1
			while right.has(plain):
				plain += 1
			prompts = {"righted": String(AskedSteps.of(prod).question("say:" + str(right[0])).get("prompt", "")),
				"plain": String(AskedSteps.of(prod).question("say:" + str(plain)).get("prompt", ""))}
	ep.invalidate("plan")
	_ok((turned["none"][0] as Array).is_empty() and (turned["none"][1] as Array).is_empty(),
		"a plan of no reversals drew a card upside down")
	_ok(not (turned["read"][0] as Array).is_empty() and (turned["read"][1] as Array).is_empty(),
		"a plan that reads reversals drew none reversed, or righted one: %s" % str(turned["read"]))
	_ok((turned["righted"][0] as Array).is_empty() and turned["righted"][1] == turned["read"][0],
		"a righted plan did not right the cards the seed turns (%s, reversed %s)"
			% [str(turned["righted"][1]), str(turned["read"][0])])
	var said := "you turned it the right way up"
	_ok(String(prompts.get("righted", "")).contains(said) and not String(prompts.get("plain", "x")).contains(said),
		"the reader of a righted card was not told so, or the reader of another was")
	var p := PaperEpisode.of("table", {}, {"seed": 7, "deck": FixtureDeck.cards()}).asked("plan")
	var missing := PackedStringArray()
	for k: Variant in Dealt.turns(EpisodePlan.DEALT):
		if not p.contains("`reversals` \"%s\"" % k):
			missing.append(k)
	_ok(missing.is_empty() and p.contains("`jumpers` true") and not p.contains("This show reads reversals"),
		"the producer is not told every way a card can come up (%s), or whether one jumps" % ", ".join(missing))
	print("cards_check: ways up - read %s, righted %s, of 10" % [str(turned["read"][0]), str(turned["righted"][1])])
	return true


## A part asked for is the part made. Run against a queue that refuses every job (no Settings
## here), so what the producer tried is the record: one step asked for is one step tried - with
## the shuffle, which costs nothing, made on the way - where Generate tries everything ready.
func _only_what_was_asked() -> bool:
	var ep := _episode(3)
	for f in DirAccess.get_files_at(ep.dir):
		if not String(f).begins_with("plan"):
			Files.remove(ep.dir.path_join(f))
	var prod := ShowProducer.new(ep, {"title": "T", "brief": "B", "deck": FixtureDeck.cards()})
	# designs are made in drawing order (each shown the ones before it): card 2's waits for card 1's
	ep.write_json("design:1",
		{"art": "art for card 1", "booklet": {"keywords": ["kw1"], "upright": "booklet text number 1 upright"}})
	prod.begin(["design:2"])
	_ok(prod._tries.keys() == ["design:2"], "asked for design 2, the producer tried %s" % str(prod._tries.keys()))
	_ok(ep.has("draw"), "the shuffle a design needs, which costs nothing, was not made on the way")
	_ok(not prod.running, "a run asked for one step is still running after it")
	var all := ShowProducer.new(ep, {"title": "T", "brief": "B", "deck": FixtureDeck.cards()})
	Files.remove(ep.file_of("design:1"))
	all.begin()
	for s: Variant in ["design:1", "image:back", "image:surface", "say:intro"]:
		_ok(all._tries.has(s), "Generate did not try %s (it tried %s)" % [s, str(all._tries.keys())])
	_ok(not all._tries.has("design:3"), "Generate designed card 3 before the cards before it")
	return true


func dict_with(d: Dictionary, k: String, v: Variant) -> Dictionary:
	var o := d.duplicate()
	o[k] = v
	return o


## The table step: where it sits in the episode, what it is made from and what it takes with it,
## what the set dresser is told - and that it is told no card, two-sided like the reader's.
func _table_step() -> bool:
	var n := 3
	var ep := _episode(n)
	var steps := ep.steps()
	_ok(steps.has("table") and steps.find("table") > steps.find("image:backdrop") and steps.find("table")
		< steps.find("say:intro"),
		"the table is not a step between the room and the reading: %s" % str(steps))
	_ok(ep.needs("table") == ["plan", "image:surface", "image:backdrop"], "the table is made from %s" % str(ep.needs("table")))
	for s: Variant in ["image:back", "image:surface", "image:backdrop"]:
		ep.write_text(s, "png")
	ep.write_json("table",
		{"things": [{"name": "a cup", "parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 5], [0, 5]]}]}]})
	ep.invalidate("image:surface")
	_ok(ep.has("table"), "painting a new cloth took the table with it")
	ep.write_text("image:surface", "png")
	ep.invalidate("image:backdrop")
	_ok(ep.has("table"), "painting a new room took the table with it")
	ep.write_text("image:backdrop", "png")
	ep.invalidate("table")
	_ok(not ep.has("table") and ep.has("say:intro") and ep.has("image:surface"),
		"setting the table again took more than the table")
	ep.write_json("table", {"things": []})
	ep.invalidate("plan")
	_ok(not ep.has("table"), "a new plan kept the old plan's table")
	# No card reaches the set dresser, through the producer itself
	ep = _episode(n)
	ep.write_text("image:surface", "png")
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards()})
	var names: Array = []
	for k in range(1, n + 1):
		names.append(String((prod.made.fact("drawn_k", k) as Dictionary)["name"]))
	var head := NamedPlaces.of("table").headroom(ep.seed)
	var text := PaperEpisode.dressed(ep.read_json("plan"), ep.seed, false, {"nights": [{"things": ["a brass bell"]}]},
		{"title": "Test Tarot"})
	var leaks := 0
	for nm: Variant in names:
		leaks += 1 if text.contains(String(nm)) else 0
	_ok(leaks == 0, "%d drawn card(s) reached the set dresser" % leaks)
	var cheat := {"prompt": PaperEpisode.dressed(ep.read_json("plan"), ep.seed, false, {},
		{"title": "Test Tarot " + " ".join(PackedStringArray(names))})}
	var seen := 0
	for nm: Variant in names:
		seen += 1 if String(cheat["prompt"]).contains(String(nm)) else 0
	_ok(seen == names.size(), "the set dresser's leak check is blind (%d of %d seen in a prompt that holds them)"
		% [seen, names.size()])
	# ...and what it is told: every word the builder knows, the zones with their headroom, the
	# candles, what earlier tables held
	for k: Variant in Props.SHAPES:
		if k in Props.SCENE_SHAPES:
			_ok(text.contains("- %s: %s" % [k, Props.FACE_WORDS]) and not text.contains(String(Props.SHAPES[k])),
				"the set dresser is told %s as words on a thing, never as a scene fills it" % k)
		else:
			_ok(text.contains("- %s:" % k), "the set dresser is not told the shape %s" % k)
	for k: Variant in Props.MATERIALS:
		_ok(text.contains("- %s:" % k), "the set dresser is not told the material %s" % k)
	for k: Variant in Props.ORNAMENTS:
		_ok(text.contains("- %s:" % k), "the set dresser is not told the ornament %s" % k)
	for k: Variant in Props.PLAYS:
		_ok(text.contains("- %s:" % k), "the set dresser is not told the play of light %s" % k)
	for z: Variant in NamedPlaces.of("table").zones:
		_ok(text.contains("\"%s\": %s; up to %d cm"
			% [z, String((NamedPlaces.of("table").zones[z] as Dictionary)["about"]), int(head[z])]),
			"the set dresser is not told the zone %s and its headroom" % z)
	_ok(text.contains("Exactly 1 lit thing -"), "the set dresser is not told how many lit things the look has")
	_ok(text.contains("a brass bell"), "the set dresser is not told what earlier tables held")
		# no bodies: balls and rods may not be written as a creature's body
	_ok(text.contains("cannot make a BODY") and text.contains("it has no body"),
		"the set dresser is not told that the parts cannot make a body")
	_ok(int(head["back"]) < int(head["left"]) and int(head["back"]) > 3, "the back holds less height than the sides: %s"
		% str(head))
	# The example is buildable, and the format it shows is the format read
	var ex: Variant = WrittenJson.read(PaperEpisode.set_example())
	_ok(ex is Dictionary and (SetPart.described(ex as Dictionary, PrintedFace.palette_of({}), "table")["things"] as Array).size()
		== 1,
		"the format the set dresser is shown does not read back as one thing")
	# Landing: junk is refused; a buildable reply is kept as it was written
	_ok(prod._lands("table", "no table here") != "", "a reply with no JSON landed as a table")
	_ok(prod._lands("table", "{\"things\": [{\"name\": \"a hat\", \"parts\": [{\"shape\": \"hat\"}]}]}") != "",
		"a table with nothing buildable on it landed")
	_ok(prod._lands("table", PaperEpisode.set_example()) == "" and ep.has("table")
		and String(((ep.read_json("table") as Dictionary)["things"][0] as Dictionary)["name"]) == "a boxwood chess pawn",
		"a buildable table did not land as written")
	return true


## What is built is safe, whatever was written: shapes the builder does not know and junk numbers
## are dropped or clamped, no more flames than the table allows, every thing on y = 0 with a foot,
## a candle's flame at the top of its wax, an oversize thing scaled down whole. Built headless (no
## renderer: meshes and materials only).
func _things_built() -> bool:
	var junk := {"materials": {"m": {"kind": "unobtainium", "color": "red", "polish": 9}},
		"things": [
			{"name": "nothing at all", "parts": [{"shape": "hat"}, "not a part", {"shape": "lathe", "profile": [[1]]}]},
			{"name": "a giant", "place": "on the ceiling", "group": 3.0, "turn": "sideways",
				"parts": [{"shape": "box", "size": [900, 2, "x"], "material": "m", "wick": "yes"},
					{"shape": "ball", "smooth": "no", "facets": 1, "copies": {"ring": {"count": 2, "face": "no"}}}]},
			{"name": "candles", "parts": [{"shape": "lathe", "profile": [[0, 0], [1, 0], [1, 8], [0, 8]], "wick": true,
				"copies": {"ring": {"count": 3, "radius": 4}}}, {"shape": "lathe", "profile": [[0, 0], [1, 0], [1, 8], [0, 8]],
				"wick": true, "copies": {"line": {"count": 3, "step": [3, 0, 0]}}}]},
			{"name": "every shape", "parts": [
				{"shape": "ball", "radius": 2, "lumpy": 0.7, "at": [10, 0, 0]},
				{"shape": "ball", "size": [3, 2, 3], "facets": true, "at": [-10, 0, 0]},
				{"shape": "point", "radius": 1, "length": 4, "at": [0, 0, 6]},
				{"shape": "cluster", "count": 9, "radius": 3, "length": [1, 4], "base": "nowhere"},
				{"shape": "ring", "radius": 3, "thickness": 0.3, "arc": 200},
				{"shape": "tube", "path": [[0, 0, 0], [2, 3, 0], [4, 1, 1]], "radii": [0.4, 0.2]},
				{"shape": "sheet", "outline": "feather", "size": [2, 9], "bend": 0.5, "fold": 0.4},
				{"shape": "sheet", "points": [[0, 0], [4, 0], [5, 3], [1, 4]]},
				{"shape": "bloom", "petals": 7, "layers": 3, "radius": 3, "cup": 0.6},
				{"shape": "geode", "radius": 5, "at": [0, 0, -12]},
				{"shape": "ball", "size": [2, 1.2, 1.6], "lumpy": 0.5,
					"material": ["crystal", "stone", {"kind": "metal", "play": "rainbow"}],
					"copies": {"heap": {"count": 9, "radius": 1.5}, "jitter": 0.8}, "at": [0, 0, 12]},
				{"shape": "lathe", "profile": [[0, 0], [3, 0], [3.5, 5], [0, 5]], "sides": 6, "lobes": 5, "twist": 90,
					"ornament": {"kind": "stars", "count": 6, "color": "#ffcc00"},
						"copies": {"scatter": {"count": 4, "radius": 5}, "jitter": 1}}]},
			{"name": "every new shape", "parts": [
				{"shape": "loft", "path": [[0, 0, 0], [2, 4, 0, 1], [3, 8, 1]], "wall": 0.2,
					"sections": [{"size": 2}, {"outline": "lens", "size": [3, 1], "turn": 30}, {"size": 0}]},
				{"shape": "loft", "height": 6, "outline": "drop", "sections": [3, {"size": [2, 4], "turn": 90}], "at": [8, 0, 0]},
				{"shape": "coil", "turns": 3, "radius": 1, "radius2": 3, "thickness": 0.2, "at": [-8, 0, 0]},
				{"shape": "tube", "path": [[0, 0, 0], [3, 0, 0, 1], [3, 3, 0, 0], [5, 4, 0]], "smooth": false, "wall": 0.1,
					"warp": {"wobble": 0.3}, "at": [0, 0, 8]},
				{"shape": "box", "size": [2, 8, 2], "at": [0, 0, -8],
					"warp": {"bend": 45, "bend_to": 270, "twist": 30, "lean": [1, 0], "taper": 0.2, "scale": [1, 1, 0.5]}},
				{"shape": "extrude", "outline": "lens", "size": [4, 2], "height": 3, "warp": {"twist": 60}, "at": [8, 0, 8]}]},
		]}
	var safe := SetPart.described(junk, PrintedFace.palette_of({"palette": ["#112233", "#445566", "#778899"]}), "table")
	var things: Array = safe["things"]
	_ok(things.size() == 4, "junk did not lose exactly the thing with nothing buildable (%d things left)" % things.size())
	var mats: Dictionary = safe["materials"]
	_ok(String((mats["m"] as Dictionary)["kind"]) == "painted" and String((mats["m"] as Dictionary)["color"]).begins_with("#")
		and float((mats["m"] as Dictionary)["polish"]) <= 1.0, "a junk material was kept as written: %s" % str(mats["m"]))
	var giant: Dictionary = things[0]
	_ok(String(giant["place"]) == "back" and String(giant["group"]) == "3" and float(giant["turn"]) == 0.0,
		"a junk place, group or turn was kept: %s, %s, %s" % [giant["place"], giant["group"], giant["turn"]])
	var flames := 0
	for p: Variant in (things[1] as Dictionary)["parts"]:
		flames += Props.flames_of(p as Dictionary)
	_ok(flames == 6, "a candle's six flames (two parts of three copies) did not all survive: %d" % flames)
	for i in things.size():
		var b := Props.build(things[i], mats, 7 + i)
		var box: AABB = b["size"]
		_ok(absf(box.position.y) < 0.0005, "%s does not stand on the cloth (its lowest point at %.4f)"
			% [(things[i] as Dictionary)["name"], box.position.y])
		_ok(maxf(box.size.x, maxf(box.size.y, box.size.z)) <= Props.MAX_SIZE * 0.01 + 0.0005,
			"%s is bigger than anything may be (%s)" % [(things[i] as Dictionary)["name"], str(box.size)])
		_ok((b["foot"] as PackedVector2Array).size() >= 3 and (b["outline"] as PackedVector2Array).size() >= 3,
			"%s has no foot or outline" % (things[i] as Dictionary)["name"])
		_ok(not (b["meshes"] as Array).is_empty(), "%s built no meshes" % (things[i] as Dictionary)["name"])
		var verts := 0
		for m: Variant in b["meshes"]:
			var arr := ((m as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			verts += v.size()
			var bad := 0
			for j in v.size():
				if not v[j].is_finite() or not nn[j].is_finite() or absf(nn[j].length() - 1.0) > 0.01:
					bad += 1
			_ok(bad == 0 and v.size() % 3 == 0, "%s has %d bad vertices or normals" % [(things[i] as Dictionary)["name"], bad])
		(b["node"] as Node).free()
	# A candle's flame at the top of its wax: a 9 cm candle on a 2 cm holder is lit at 11 cm, less its pool
	var cand := SetPart.described({"things": [{"name": "a candle", "parts": [
		{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 2], [0, 2]]},
		{"shape": "lathe", "profile": [[0, 0], [1.2, 0], [1.2, 9], [0, 9]], "at": [0, 2, 0], "wick": true}]}]},
			PrintedFace.palette_of({}), "table")
	var cb := Props.build(cand["things"][0], cand["materials"], 1)
	var w: Array = cb["wicks"]
	_ok(w.size() == 1 and absf((w[0] as Vector3).y - 0.11) < 0.005 and (w[0] as Vector3).y < 0.11
		and Vector2((w[0] as Vector3).x, (w[0] as Vector3).z).length() < 0.001,
		"the flame is not lit at the top of the wax: %s" % str(w))
	(cb["node"] as Node).free()
	# The table before the set dresser: the look's candles, lit
	var dt := EpisodePlan.set_of(null, {"candles": 3, "palette": ["#112233", "#445566", "#778899"]}, 5,
		EpisodePlan.told_of("table"))
	var lit := 0
	for t: Variant in dt["things"]:
		var b := Props.build(t, dt["materials"], 2)
		lit += (b["wicks"] as Array).size()
		(b["node"] as Node).free()
	_ok(lit == 3, "the table before the set dresser lights %d candles, not the look's 3" % lit)
	return true


## Stones, as a handful is set out. Scattered copies never touch, however crowded the handful;
## heaped ones pile up - some resting on others, none through another or the floor; a part's list
## of materials goes to its copies in turn, a mesh for each; every vertex knows its copy's middle,
## for a pattern to center on; a geode keeps its crystals inside it; a play of light is kept only
## when it is one the shader knows.
func _stones() -> bool:
	var spec := Props.sanitize({"materials": {
			"agate": {"kind": "crystal", "color": "#a0522d", "rings": true, "play": "Flash"},
			"glass": {"kind": "stone", "color": "#336633", "play": "sparkle", "rings": "yes"}},
		"things": [
			{"name": "a crowded handful", "parts": [{"shape": "ball", "size": [2, 1.2, 1.6], "lumpy": 0.5, "material": "agate",
				"copies": {"scatter": {"count": 16, "radius": 1}, "jitter": 1}}]},
			{"name": "a heap", "parts": [{"shape": "ball", "size": [2, 1.2, 1.6], "lumpy": 0.5,
				"material": ["agate", "glass", "crystal"], "copies": {"heap": {"count": 18, "radius": 1.5}, "jitter": 0.6}}]},
			{"name": "a geode", "parts": [{"shape": "geode", "radius": 7, "rind": 1.2, "length": 2.5, "material": "agate"}]}]},
		["#112233"])
		# a repeat written beside the part is read as its copies - and one under `copies` still wins
	var beside := Props.sanitize({"things": [{"name": "a skein", "parts": [
		{"shape": "ring", "radius": 3.5, "thickness": 0.8, "line": {"count": 4, "step": [0, 0.7, 0]}, "jitter": 0.3},
		{"shape": "ring", "radius": 3.5, "thickness": 0.8, "line": {"count": 4, "step": [0, 0.7, 0]},
			"copies": {"line": {"count": 2, "step": [0, 0.7, 0]}}}]}]}, ["#112233"])
	var bp: Array = (beside["things"][0] as Dictionary)["parts"]
	_ok(String(((bp[0] as Dictionary)["copies"] as Dictionary).get("kind", "")) == "line"
		and int(((bp[0] as Dictionary)["copies"] as Dictionary).get("count", 0)) == 4
		and float(((bp[0] as Dictionary)["copies"] as Dictionary).get("jitter", 0.0)) == 0.3,
		"a repeat written beside the part was not read as its copies: %s" % str((bp[0] as Dictionary)["copies"]))
	_ok(int(((bp[1] as Dictionary)["copies"] as Dictionary).get("count", 0)) == 2,
		"a repeat beside the part overrode the one under `copies`")
	var mats: Dictionary = spec["materials"]
	_ok(String((mats["agate"] as Dictionary).get("play", "")) == "flash" and (mats["agate"] as Dictionary)["rings"] == true,
		"a known play or rings was not kept: %s" % str(mats["agate"]))
	_ok(not (mats["glass"] as Dictionary).has("play") and (mats["glass"] as Dictionary)["rings"] == false,
		"an unknown play, or rings that are not true, was kept: %s" % str(mats["glass"]))
	var things: Array = spec["things"]
	_ok(things.size() == 3, "%d of 3 stone things survived sanitizing" % things.size())
	if things.size() != 3:
		return true
	# Scattered, never touching; heaped, piled without passing through
	for t: Variant in [things[0], things[1]]:
		var part: Dictionary = (t as Dictionary)["parts"][0]
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		var geos := Props._geometry(PropPart.of(part), rng)
		var xforms := Props._placements(PropPart.of(part), rng, geos)
		var bounds := Props._bounds(geos, Transform3D.IDENTITY)
		var reach := float(bounds["reach"])
		var tall := float(bounds["high"])
		_ok(xforms.size() == int((part["copies"] as Dictionary)["count"]), "%s laid out %d copies, not %d"
			% [t["name"], xforms.size(), part["copies"]["count"]])
		var touching := 0
		var through := 0
		var stacked := 0
		var below := 0
		for i in xforms.size():
			var a: Transform3D = xforms[i]
			var sa := a.basis.get_scale().x
			if a.origin.y < -0.0005:
				below += 1
			if a.origin.y > tall * 0.4:
				stacked += 1
			for j in range(i + 1, xforms.size()):
				var b: Transform3D = xforms[j]
				var sb := b.basis.get_scale().x
				var d := Vector2(a.origin.x - b.origin.x, a.origin.z - b.origin.z).length()
				if d < (sa + sb) * reach - 0.0002:
					touching += 1
				# two in the same place: near in plan and at the same height
				if d < (sa + sb) * reach * 0.4 and absf(a.origin.y - b.origin.y) < tall * 0.4:
					through += 1
		if String((part["copies"] as Dictionary)["kind"]) == "scatter":
			_ok(touching == 0, "%d pairs of scattered copies touch" % touching)
		else:
			_ok(stacked > 0, "a heap of %d in a 1.5 cm circle did not pile up (none above the floor)" % xforms.size())
			_ok(through == 0, "%d pairs of heaped copies pass through each other" % through)
		_ok(below == 0, "%d copies of %s sink below the floor" % [below, t["name"]])
		# no lump balanced on another: every heaped lump off the floor lies in a pocket - three or more lumps touching it from
		# below, its middle inside them - unless it is flat. Over handfuls of every crowding; two-sided against the earlier rule
		# (a lump may rest over one lump's middle), which stacks columns on the same handfuls.
	var perched := 0
	var piled := 0
	var crossed := 0
	var old_perched := 0
	var slowest := 0
	for c: Variant in [[18, 1.5, [2, 1.2, 1.6], 0.6], [7, 2.6, [1.8, 1.4, 2.2], 0.5], [12, 3.0, [2.2, 1.6, 2.0], 0.3],
			[24, 2.0, [1.4, 1.0, 1.6], 1.0], [16, 5.5, [2.2, 1.2, 2.4], 0.6]]:
		var hp: Dictionary = (Props.sanitize({"things": [{"name": "h", "parts": [{"shape": "ball", "size": c[2], "lumpy": 0.4,
			"copies": {"heap": {"count": c[0], "radius": c[1]}, "jitter": c[3]}}]}]},
				["#112233"])["things"][0] as Dictionary)["parts"][0]
		for sd in 5:
			var rng := RandomNumberGenerator.new()
			rng.seed = sd
			var geos := Props._geometry(PropPart.of(hp), rng)
			var bounds := Props._bounds(geos, Transform3D.IDENTITY)
			var t0 := Time.get_ticks_msec()
			var xforms := Props._placements(PropPart.of(hp), rng, geos)
			slowest = maxi(slowest, Time.get_ticks_msec() - t0)
			var lumps := _lumps(xforms, bounds)
			perched += _perched(lumps)
			crossed += _crossed(lumps)
			for l: Variant in lumps:
				piled += 1 if (l[0] as Vector3).y > float(l[2]) * 1.05 else 0
			var old := RandomNumberGenerator.new()
			old.seed = sd
			old_perched += _perched(_retired_heap(int(c[0]), float(c[3]), float(c[1]) * 0.01, bounds, old))
	_ok(perched == 0, "%d heaped lumps balance on fewer than three (of %d off the floor)" % [perched, piled])
	_ok(piled > 20, "the heaps hardly pile at all (%d lumps off the floor)" % piled)
	_ok(crossed == 0, "%d pairs of heaped lumps pass through each other" % crossed)
	_ok(old_perched > 0, "control: the retired rule balanced no lump on another")
	print("  heaps: %d lumps off the floor, every one in a pocket (the retired rule balanced %d); slowest heap %d ms"
		% [piled, old_perched, slowest])
	# A heap in a dish stays in it: a handful too big for the dish's floor piles against its wall -
	# never through it - and what has no room is left out. Two-sided: the same heap laid with no
	# wall to know of spills through the dish.
	var dish := Props.sanitize({"things": [{"name": "a crowded dish", "parts": [
		{"shape": "extrude", "outline": "circle", "size": [9, 9], "height": 1.5, "wall": 0.35},
		{"at": [0, 0.35, 0], "shape": "ball", "size": [1.8, 1.4, 2.2], "lumpy": 0.4,
			"copies": {"heap": {"count": 20, "radius": 2.6}, "jitter": 0.5}}]}]}, ["#112233"])
	var dparts: Array = (dish["things"][0] as Dictionary)["parts"]
	var through_wall := 0
	var blind_through := 0
	var laid_in := 0
	for sd in 4:
		var leaves := Props._assemble(PropPart.list(dparts), sd, [])
		var walls := Props._walls(leaves, 1, Vector3(0.0, 0.0035, 0.0))
		_ok(absf(float(walls.get("radius", 0.0)) - 0.0415) < 0.001 and absf(float(walls.get("top", 0.0)) - 0.0115) < 0.001,
			"the dish's wall was not found 4.15 cm out and 1.15 cm high: %s" % str(walls))
		var bounds := Props._bounds((leaves[1] as Dictionary)["geos"], Transform3D.IDENTITY)
		laid_in += ((leaves[1] as Dictionary)["xforms"] as Array).size()
		through_wall += _through_wall(_lumps((leaves[1] as Dictionary)["xforms"], bounds), 0.0035, walls)
		var blind := RandomNumberGenerator.new()
		blind.seed = sd
		var bgeos := Props._geometry(PropPart.of(dparts[1]), blind)
		blind_through += _through_wall(_lumps(Props._placements(PropPart.of(dparts[1]), blind, bgeos), bounds), 0.0035, walls)
	_ok(through_wall == 0, "%d heaped stones pass through the wall of the dish they lie in" % through_wall)
	_ok(laid_in > 60, "a dish of 20 kept only %d of 80 stones over four handfuls" % laid_in)
	_ok(blind_through > 0, "control: a heap laid with no wall to know of stayed inside the dish anyway")
	var open := Props._walls(Props._assemble(PropPart.list([dparts[1]]), 1, []), 0, Vector3(0.0, 0.0035, 0.0))
	_ok(open.is_empty(), "a heap on the open cloth found a wall: %s" % str(open))
		# a heap in a smooth dish stays in it (a lathe's sloped wall is many short faces, none reaching from the floor past the
		# cut): no coal's side or foot lies in the dish's iron. Two-sided: heaped with no wall to know of, some do.
	var brazier := Props.sanitize({"things": [{"name": "a brazier", "parts": [
		{"shape": "lathe", "smooth": true, "profile": [[0.0, 0.0], [8.0, 0.0], [8.3, 0.5, 0.2], [10.8, 2.6], [11.2, 3.0, 0.0],
			[10.6, 3.0, 0.0], [10.2, 2.5], [7.8, 0.8], [0.0, 0.7]]},
		{"at": [0.0, 0.7, 0.0], "shape": "ball", "size": [3.2, 1.7, 3.2], "lumpy": 0.7, "facets": true,
			"copies": {"heap": {"count": 18, "radius": 9.2}, "jitter": 0.5}}]}]}, ["#112233"])
	var bparts: Array = (brazier["things"][0] as Dictionary)["parts"]
	var in_iron := 0
	var blind_iron := 0
	var bwalls := {}
	for sd in 4:
		var leaves := Props._assemble(PropPart.list(bparts), sd, [])
		bwalls = Props._walls(leaves, 1, Vector3(0.0, 0.007, 0.0))
		var faces := PackedVector3Array()
		for e: Variant in (leaves[0] as Dictionary)["geos"]:
			for xf: Variant in (leaves[0] as Dictionary)["xforms"]:
				faces.append_array((xf as Transform3D) * ((e as Dictionary)["geo"] as Props.Tris).v)
		# cast on as the work casts ([method Work._ray_mesh]: in centimeters)
		var iron := Work._ray_mesh(faces)
		var bounds := Props._bounds((leaves[1] as Dictionary)["geos"], Transform3D.IDENTITY)
		in_iron += _in_solid(_lumps((leaves[1] as Dictionary)["xforms"], bounds), iron)
		var blind := RandomNumberGenerator.new()
		blind.seed = sd
		var blind_part := PropPart.of(bparts[1])
		blind_iron += _in_solid(_lumps(Props._placements(blind_part, blind, Props._geometry(blind_part, blind)), bounds), iron)
	_ok(not bwalls.is_empty() and in_iron == 0, "%d heaped coals lie in the iron of the smooth dish they lie in (its wall %s)"
		% [in_iron, str(bwalls)])
	_ok(blind_iron > 0, "control: coals heaped with no wall to know of stayed out of the dish's iron anyway")
	print("  a smooth dish: its wall %.1f cm out, %.1f cm high; %d coals in its iron when heaped blind" % [
		float(bwalls.get("radius", 0.0)) * 100.0, float(bwalls.get("top", 0.0)) * 100.0, blind_iron])
	# A list of materials: its copies take them in turn; every vertex knows its copy. A heap's copies are loose (each its own
	# body), so each is a mesh of its own; written not loose, one mesh a material holds them all
	var heap := Props.build(things[1], mats, 3)
	var colors := {}
	var stray := 0
	for m: Variant in heap["meshes"]:
		var mi: MeshInstance3D = m
		var col := str((mi.material_override as ShaderMaterial).get_shader_parameter("color"))
		var arr := (mi.mesh as ArrayMesh).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0] if arr[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array \
			else PackedFloat32Array()
		colors[col] = int(colors.get(col, 0)) + v.size()
		if c.size() != v.size() * 4:
			stray += v.size()
			continue
		for i in range(0, v.size(), 37):
			# a vertex's copy middle is near it: within the reach of one stone
			if Vector3(c[i * 4], c[i * 4 + 1], c[i * 4 + 2]).distance_to(v[i]) > 0.02:
				stray += 1
	var counts: Array = colors.values()
	_ok((heap["meshes"] as Array).size() == 18 and colors.size() == 3,
		"a loose heap of 18 in 3 materials built %d meshes in %d colors" % [(heap["meshes"] as Array).size(), colors.size()])
	_ok(counts.size() == 3 and counts[0] == counts[1] and counts[1] == counts[2],
		"18 copies in 3 materials did not go 6 to each: %s vertices" % str(counts))
	_ok(stray == 0, "%d vertices do not know their copy's middle" % stray)
	(heap["node"] as Node).free()
	var fixed_thing: Dictionary = (things[1] as Dictionary).duplicate(true)
	for fp: Variant in fixed_thing["parts"]:
		if (fp as Dictionary).get("work") is Dictionary and bool(((fp as Dictionary)["work"] as Dictionary).get("loose", false)):
			(fp as Dictionary).erase("work")
	var fixed := Props.build(fixed_thing, mats, 3)
	_ok((fixed["meshes"] as Array).size() == 3,
		"the control: a heap of 18 in 3 materials, not loose, built %d meshes, not one a material"
		% (fixed["meshes"] as Array).size())
	(fixed["node"] as Node).free()
	# The geode: its lining in the part's material, its rock in plain stone, the crystals inside
	var geo := Props.build(things[2], mats, 5)
	var meshes: Array = geo["meshes"]
	_ok(meshes.size() == 2, "a geode built %d meshes, not its lining and its rock" % meshes.size())
	if meshes.size() == 2:
		var top := [-INF, -INF]
		var wide := [0.0, 0.0]
		for k in 2:
			var v: PackedVector3Array = ((meshes[k] as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for q in v:
				top[k] = maxf(top[k], q.y)
				wide[k] = maxf(wide[k], Vector2(q.x, q.z).length())
		var rock_kind := int(((meshes[1] as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("kind"))
		_ok(rock_kind == int((Props.MATERIALS["stone"] as Dictionary)["code"]), "a geode's rock is not plain stone (kind %d)"
			% rock_kind)
		_ok(float(top[0]) <= float(top[1]) + 0.002 and float(wide[0]) < float(wide[1]),
			"a geode's crystals stand out of it (lining to %.3f m high, %.3f wide; rock %.3f, %.3f)"
				% [top[0], wide[0], top[1], wide[1]])
	_ok(absf((geo["size"] as AABB).position.y) < 0.0005, "a geode does not rest on the cloth")
	(geo["node"] as Node).free()
	return true


## Heaped copies as lumps: `[middle, half-width, half height]`, read back off their transforms.
func _lumps(xforms: Array, bounds: Dictionary) -> Array:
	var tall := float(bounds["high"]) - float(bounds["low"])
	var out: Array = []
	for x: Variant in xforms:
		var xf: Transform3D = x
		var s := xf.basis.get_scale().x
		out.append([xf * Vector3(0.0, float(bounds["low"]) + tall * 0.5, 0.0), float(bounds["girth"]) * s, tall * s * 0.5])
	return out


## How many lumps off the floor are held by fewer than three lumps under them, or stand outside
## the ones holding them - a flat lump across the middle of one excepted.
func _perched(lumps: Array) -> int:
	var n := 0
	for i in lumps.size():
		var p: Vector3 = lumps[i][0]
		var a := float(lumps[i][1])
		var b := float(lumps[i][2])
		if p.y <= b * 1.05:
			continue
		var under := PackedVector2Array()
		var across := false
		for j in lumps.size():
			var q: Vector3 = lumps[j][0]
			if j == i or q.y >= p.y:
				continue
			var A := (a + float(lumps[j][1])) * Props.NESTLE
			var B := (b + float(lumps[j][2])) * Props.NESTLE
			var d := p - q
			if (d.x * d.x + d.z * d.z) / (A * A) + d.y * d.y / (B * B) <= 1.03:
				under.append(Vector2(q.x, q.z))
				across = across or (a >= b * Props.FLAT and Vector2(d.x, d.z).length() <= A * 0.5)
		if across:
			continue
		if under.size() < 3 or not Geo.has_point(Geometry2D.convex_hull(under), Vector2(p.x, p.z)):
			n += 1
	return n


## How many lumps below a dish's rim reach past its wall (a millimeter's grace); [param floor] is
## the dish's floor height, meters.
func _through_wall(lumps: Array, floor: float, walls: Dictionary) -> int:
	var n := 0
	for l: Variant in lumps:
		var p: Vector3 = l[0]
		if p.y - floor - float(l[2]) < float(walls["top"]) and Vector2(p.x, p.z).length() + float(l[1]) > float(walls["radius"]) \
			+ 0.001:
			n += 1
	return n


## How many [param lumps] have a point of their side or foot inside [param solid] (a [method Work._ray_mesh]) - an
## odd count of its surfaces above the point ([method Work._inside]).
func _in_solid(lumps: Array, solid: TriangleMesh) -> int:
	var n := 0
	for l: Variant in lumps:
		var p: Vector3 = l[0]
		var a := float(l[1]) * 0.9
		var pts: Array = [p + Vector3(0.0, -float(l[2]) * 0.8, 0.0)]
		for k in 8:
			var d := Vector2.from_angle(TAU * k / 8.0) * a
			pts.append(p + Vector3(d.x, 0.0, d.y))
		for q: Variant in pts:
			if Work._inside(solid, q):
				n += 1
				break
	return n


## How many pairs of lumps pass through each other (beyond the nestle).
func _crossed(lumps: Array) -> int:
	var n := 0
	for i in lumps.size():
		for j in range(i + 1, lumps.size()):
			var A := (float(lumps[i][1]) + float(lumps[j][1])) * Props.NESTLE
			var B := (float(lumps[i][2]) + float(lumps[j][2])) * Props.NESTLE
			var d: Vector3 = lumps[i][0] - lumps[j][0]
			if (d.x * d.x + d.z * d.z) / (A * A) + d.y * d.y / (B * B) < 0.97:
				n += 1
	return n


## The earlier heap rule, kept as the control: the lowest of a few drops, resting over the middle of whichever lump holds it up.
func _retired_heap(n: int, jit: float, radius: float, bounds: Dictionary, rng: RandomNumberGenerator) -> Array:
	var girth := float(bounds["girth"])
	var tall := float(bounds["high"]) - float(bounds["low"])
	var laid: Array = []
	for i in n:
		var s := 1.0 + rng.randf_range(-0.15, 0.15) * jit
		var hh := tall * s * 0.5
		var lowest := INF
		var spot := Vector2.ZERO
		for k in 30:
			var q := Vector2.from_angle(rng.randf() * TAU) * radius * sqrt(rng.randf())
			var y := hh
			var held := 0.0
			for e: Variant in laid:
				var touch := (girth * s + float(e[2])) * 0.9
				var d := q.distance_to(Vector2(e[0].x, e[0].z))
				if d < touch:
					var up: float = e[0].y + (hh + float(e[3])) * sqrt(1.0 - pow(d / touch, 2.0)) * 0.9
					if up > y:
						y = up
						held = d / touch
			if held > 0.5 and y > hh * 1.05:
				continue
			if y < lowest:
				lowest = y
				spot = q
			if k >= 5 and lowest < INF:
				break
		if lowest == INF:
			lowest = hh
			spot = Vector2.from_angle(rng.randf() * TAU) * radius * 1.3
		laid.append([Vector3(spot.x, lowest, spot.y), 0.0, girth * s, hh])
	return laid.map(func(e: Array) -> Array: return [e[0], e[2], e[3]])


## The episode's title: the producer is shown the line its title goes up in and asked for title case, and no code recases what it
## writes - but a title in capitals alone is set in sentence case.
func _episode_title() -> bool:
	var line := "Test Tarot: " \
		+ String((load("res://src/export/youtube.gd") as GDScript).get_script_constant_map()["EPISODE_MARK"])
	var told := PaperEpisode.of("table", {}, {"seed": 7, "deck": FixtureDeck.cards(), "uploads_as": line}).asked("plan")
	_ok(told.contains("The video goes up as \"%s\"" % line), "the producer is not shown the line its title goes up in")
	_ok(told.contains("its own part of the line the video goes up as"),
		"the reply's title is not said to be one part of that line")
	_ok(told.contains("THE TITLE, `episode_title`, is set in title case"), "the producer is not asked for title case")
	_ok(not told.contains("as it appears on YouTube"), "the reply's title is still called the whole of the video's")
	var bare := PaperEpisode.of("table", {}, {"seed": 7, "deck": FixtureDeck.cards()}).asked("plan")
	_ok(not bare.contains("The video goes up as \"") and not bare.contains("its own part of the line")
		and bare.contains("is set in title case"),
		"control: with no line to show, the producer is still told of one (or not of title case)")
	_ok(not told.contains("{{") and not bare.contains("{{"), "a name in the title's rule was left unfilled")
	# As written: the plan keeps the title's own capitals
	Episode.root = "user://cards_check"
	var ep := Episode.open("title-check", 5)
	ep.invalidate("plan")
	var prod := ShowProducer.new(ep, {"title": "T", "brief": "B", "deck": FixtureDeck.cards()})
	var err := prod._lands("plan", JSON.stringify({"episode_title": " ask as Many times as it takes ",
		"spread": {"name": "S", "positions": ["a", "b", "c"]}, "look": {"deck_name": "D"}}))
	var plan: Variant = ep.read_json("plan")
	_ok(err.is_empty() and plan is Dictionary and String((plan as Dictionary).get("episode_title", ""))
		== "ask as Many times as it takes",
		"a title did not land as written: %s %s"
			% [err, str((plan as Dictionary).get("episode_title", "") if plan is Dictionary else plan)])
		# ...but never shouted: one with no small letter lands in sentence case
	ep.invalidate("plan")
	err = prod._lands("plan", JSON.stringify({"episode_title": "THEY SAID I'D DRIFT, AND I DID",
		"spread": {"name": "S", "positions": ["a", "b", "c"]}, "look": {"deck_name": "D"}}))
	plan = ep.read_json("plan")
	_ok(err.is_empty() and plan is Dictionary and String((plan as Dictionary).get("episode_title", ""))
		== "They said I'd drift, and I did",
		"a title in capitals was kept shouted: %s"
			% str((plan as Dictionary).get("episode_title", "") if plan is Dictionary else plan))
	_ok(DataPath.not_shouted("Get Ready With Me: NASA Edition") == "Get Ready With Me: NASA Edition"
		and DataPath.not_shouted("OK") == "OK",
		"control: a title with its own small letters, or too short to be shouting, was recased")
	return true


## The card stock is the producer's choice: it is told what the stock is and shown the stocks earlier decks used; the name reads
## on any stock; and the booklet is printed in the card's colors.
func _card_stock() -> bool:
	# shown an earlier deck's stock - two-sided: with no history that color is nowhere in the prompt
	var past := [{"seed": 5, "plan": {"episode_title": "E", "look": {"frame": {"stock": "#2b1d3c"}}}}]
	var p := PaperEpisode.of("table", {}, {"seed": 1, "nights": past}).asked("plan")
	_ok(p.contains("THE CARD STOCK"), "the producer is not told what the card stock is")
	_ok(p.contains("Card stock #2b1d3c"), "the producer is not shown an earlier deck's stock")
	var fresh := PaperEpisode.of("table", {}, {"seed": 1}).asked("plan")
	_ok(not fresh.contains("#2b1d3c"), "control: a stock no earlier episode used is in the prompt")
	_ok(not (Draws.of("episode_dice", "dice", 1) as Dictionary).has("stock"), "a die still decides the card stock")
	# The name reads on any stock: an ink that does not is moved until it does, either way round...
	for pair: Variant in [["#14121a", "#1d1a2b"], ["#efe6d2", "#f2e4c4"], ["#7a7a7a", "#808080"]]:
		_ok(Colors.contrast(Color.html(pair[1]), Color.html(pair[0])) < Legible.LARGE,
			"control: %s on %s already reads" % [pair[1], pair[0]])
		var f: Dictionary = PrintedFace.look_safe({"frame": {"stock": pair[0], "ink": pair[1]}})["frame"]
		_ok(Colors.contrast(Colors.color(String(f["ink"])), Colors.color(String(f["stock"])))
			>= Legible.LARGE, "ink %s on stock %s was left unreadable (now %s)" % [pair[1], pair[0], f["ink"]])
	# ...and one that already reads is the producer's own, untouched
	var kept: Dictionary = PrintedFace.look_safe({"frame": {"stock": "#e6d8bb", "ink": "#3A2A20"}})["frame"]
	_ok(String(kept["ink"]) == "#3A2A20", "a readable ink was changed: %s" % kept["ink"])
	# The booklet is printed in the card's colors: its page is the stock, a dark one included, and its
	# type reads on it (the last look's ink and accent do not, as written)
	for look: Variant in [{"frame": {"stock": "#1b2a3f", "ink": "#e9dcc0", "accent": "#c9a227"}},
			{"frame": {"stock": "#efe6d2", "ink": "#3a2a20", "accent": "#7a2e3a"}},
			{"frame": {"stock": "#16131c", "ink": "#2a2433", "accent": "#3a2f45"}}]:
		var stock := Colors.color(String((look["frame"] as Dictionary)["stock"]))
		for shade: Variant in [0.0, 1.0]:
			var col := PrintedFace.of(look).page_colors(shade)
			var paper: Color = col["paper"]
			_ok(Colors.contrast(paper, stock) < 1.15, "the booklet page %s is not the card's stock %s"
				% [paper.to_html(false), stock.to_html(false)])
			_ok(Colors.contrast(col["ink"], paper) >= Legible.BODY,
				"the booklet's text does not read on its page: %s" % str(look))
			_ok(Colors.contrast(col["accent"], paper) >= Legible.LARGE,
				"the booklet's accent does not read on its page: %s" % str(look))
	# control: the fixed cream page the booklet had is nothing like a dark stock
	_ok(Colors.contrast(Color(0.955, 0.935, 0.885), Color.html("#1b2a3f")) > 3.0,
		"control: the old cream page passes for a dark stock")
	print("cards_check: card stock - the producer's choice, ink readable, booklet in the card's colors")
	return true


## The card's frame: every style keeps a border of stock, a look naming the old style (`bleed`) is drawn as `line`, the picture's
## window leaves a band above it and below it, and every name of the fixture deck's 78 fits the band below at a readable size in
## every face.
func _card_frame() -> bool:
	_ok(not (PrintedFace.offered()["styles"] as Dictionary).has("bleed"),
		"the old `bleed` style, which set the name on a plate too narrow for it, is offered again")
	_ok(String((PrintedFace.look_safe({"frame": {"style": "bleed"}})["frame"] as Dictionary)["style"]) == "line",
		"a look naming the old `bleed` style is not drawn with a border")
	var sz := Vector2(Vector2i(560, 960))
	var win := PrintedFace.of({}).window()
	_ok(win.position.x > 0.0 and win.end.x < sz.x and win.position.y >= sz.y * 0.075 and sz.y - win.end.y >= sz.y * 0.105,
		"the picture's window leaves no border or no band for the numeral and the name: %s" % str(win))
		# the ornament's room: with every frame style, the window leaves the ornament's line, its own band and the frame's
		# outermost rule - the picture's rules never touch the ornament
	for style: Variant in (PrintedFace.offered()["styles"] as Dictionary):
		if style in ["borderless", "written"]:
			continue  # no border to keep: _borderless, and written_card_check
		var orn := {"frame": {"style": style, "ornament": "beads"}}
		var ow := PrintedFace.of(orn).window()
		var need := sz.x * (0.045 + 0.04 + PrintedFace.of(orn).frame_reach())
		_ok(ow.position.x >= need - 0.01 and sz.x - ow.end.x >= need - 0.01,
			"%s: the window keeps %.1f px from the card's edge, the ornament and its rules need %.1f"
				% [style, ow.position.x, need])
		_ok(ow.position.x > PrintedFace.of({}).window().position.x,
			"%s: an ornament leaves the window no narrower than a plain border"
			% style)
	_ok(PrintedFace.of({"frame": {"style": "deco", "ornament": "beads"}}).window().position.x
		> PrintedFace.of({"frame": {"style": "line", "ornament": "beads"}}).window().position.x,
		"control: a wider frame keeps no more room than a thin one")
	var room := win.size.x - sz.x * 0.06 * 2.0
	var worst := {"size": 999, "name": "", "face": ""}
	for f: Variant in Fonts.FACES:
		var face := Fonts.face(String(f))
		for c: Variant in FixtureDeck.cards():
			# set as the card sets it: the capital faces in capitals
			var name := String((c as Dictionary)["name"])
			if String(f) in ["roman", "deco", "sign", "typed"]:
				name = name.to_upper()
			var size := TypeColumn.fit(face, name, int(sz.y * 0.052), room)
			if size < int(worst["size"]):
				worst = {"size": size, "name": name, "face": f}
			_ok(face.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room, "%s in %s runs past the band"
				% [name, f])
	_ok(int(worst["size"]) >= int(sz.y * 0.035), "%s in %s is set at %d px on a %d px card - too small to read"
		% [worst["name"], worst["face"], worst["size"], int(sz.y)])
		# a picture still to come, in every window: nothing the renderer cannot triangulate
		# the control: a disc that grazes an oval window leaves a sliver no renderer can fill, and it is refused
	var oval_r := Rect2(56, 128, 448, 675.2)
	var oval := Outlines.of("oval", oval_r)
	var disc := PackedVector2Array()
	for j in 24:
		disc.append(Vector2(497.28116, 634.99677) + Vector2.from_angle(TAU * float(j) / 24.0) * 69.68580055236816
			* (1.0 - 4.0 * 0.17))
	var slivers := Geometry2D.intersect_polygons(disc, oval).filter(func(q: PackedVector2Array) -> bool:
		return Geometry2D.triangulate_polygon(q).is_empty())
	_ok(not slivers.is_empty(), "the control: the grazing disc no longer leaves a sliver - find another")
	for q: Variant in slivers:
		_ok(not Outlines.drawable(q), "the sliver an oval window left is called drawable")
	_ok(PrintedFace.of({}).placeholder_pieces(oval_r, 253, oval).all(func(e: Array) -> bool: return Outlines.drawable(e[0])),
		"the picture still to come on that oval draws the sliver")
	_ok(Outlines.drawable(PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(0, 10)])),
		"a plain triangle is not drawable")
	var undrawable := 0
	for shape: Variant in Outlines.SHAPES:
		var look := PrintedFace.look_safe({"window": shape})
		for back: Variant in [false, true]:
			var r := PrintedFace.of(look).window(back)
			for seed in 200:
				for piece: Variant in PrintedFace.of({}).placeholder_pieces(r, seed, Outlines.of(String(shape), r)):
					undrawable += 0 if Outlines.drawable(piece[0]) else 1
	_ok(undrawable == 0, "%d pieces of a picture still to come cannot be drawn" % undrawable)
	print("cards_check: card frame - a border round every bordered style; the smallest name %s in %s at %d px"
		% [worst["name"], worst["face"], worst["size"]])
	return true


## A borderless card: offered to the producer; its painting the whole card, face and back, with no window shape or ornament left
## on it; its name and numeral fit the bands they are set in, in every face, at a size that reads; its type reads over any
## painting - the veil's bound holds against paintings of every color, and every deck's veil, planned on its own stock and ink,
## reaches the contrast at no more than the veil allowed, a light ink kept light and a dark one dark; and the foil keys none of
## its type. Two-sided: a veil a little lighter than planned fails the bound, the stock and ink as they were need a band all but
## opaque (a border again), and the bound is broken by a painting of the ink's own color under no veil at all. The pixels are
## tests/world/card_veil_check.gd's.
func _borderless() -> bool:
	_ok((PrintedFace.offered()["styles"] as Dictionary).has("borderless"), "the producer is not offered a borderless card")
	var look := PrintedFace.look_safe({"frame": {"style": "borderless", "window": "gothic", "ornament": "serpent",
		"corners": "round"}})
	var f: Dictionary = look["frame"]
	_ok(String(f["style"]) == "borderless" and String(f["window"]) == "rect" and String(f["ornament"]) == "none"
		and String(f["corners"]) == "round",
		"a borderless look keeps a window shape or an ornament, or loses its corners: %s" % str(f))
	var sz := Vector2(PrintedFace.of(look).px)
	for back: Variant in [false, true]:
		_ok(PrintedFace.of(look).window(back) == Rect2(Vector2.ZERO, sz), "a borderless %s's painting is not the whole card"
			% ("back" if back else "face"))
	_ok(PrintedFace.of(look).front_window(true) == Rect2(Vector2.ZERO, sz),
		"a borderless card with details cuts its painting short")
	_ok(PrintedFace.of({}).front_window(true).size.y < PrintedFace.of({}).window().size.y,
		"control: a bordered card with details keeps its painting whole")
	# The type fits its bands, every name in every face: set as the card sets it, keyline and all
	var boxes := PrintedFace.of(look).type_boxes()
	var band: Rect2 = boxes["name"]
	var worst := {"size": 999, "name": "", "face": ""}
	for fk: Variant in Fonts.FACES:
		var face := Fonts.face(String(fk))
		for c: Variant in FixtureDeck.cards():
			var name := String((c as Dictionary)["name"])
			if String(fk) in ["roman", "deco", "sign", "typed"]:
				name = name.to_upper()
			var size := PrintedFace.of(look).fit_box(face, name, int(sz.y * 0.052), band)
			if size < int(worst["size"]):
				worst = {"size": size, "name": name, "face": fk}
			var ring := PrintedFace.of(look).keyline(size)
			_ok(face.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + ring <= band.size.x
				and face.get_ascent(size) + face.get_descent(size) + ring <= band.size.y, "%s in %s runs out of its band"
					% [name, fk])
	_ok(int(worst["size"]) >= int(sz.y * 0.035), "%s in %s is set at %d px on a %d px card - too small to read"
		% [worst["name"], worst["face"], worst["size"], int(sz.y)])
	_ok(band.position.x > 0.0 and band.end.x < sz.x and band.end.y < sz.y and (boxes["numeral"] as Rect2).position.y > 0.0,
		"a band of type runs to the card's edge: %s" % str(boxes))
	# The veil's bound: over paintings of every color the type stands at least as far from its ground as
	# veil_contrast says - and a painting of the ink's own color under no veil hides it
	var rng := RandomNumberGenerator.new()
	rng.seed = 1014
	var under := 0
	for i in 200:
		var ink := Color(rng.randf(), rng.randf(), rng.randf())
		var stock := Color(rng.randf(), rng.randf(), rng.randf())
		var a := rng.randf()
		var bound := Legible.over_any(ink, stock, a)
		for j in 30:
			var paint := Color(rng.randf(), rng.randf(), rng.randf()) if j > 1 else (Color.BLACK if j == 0 else Color.WHITE)
			if Colors.contrast(ink, paint.lerp(stock, a)) < bound - 1e-4:
				under += 1
	_ok(under == 0, "%d paintings left the type less contrast than the veil's bound" % under)
	_ok(Legible.over_any(Color("#e8dcc0"), Color("#2f5d62"), 0.0) == 1.0
		and Colors.contrast(Color("#e8dcc0"), Color("#e8dcc0").lerp(Color("#2f5d62"), 0.0)) < 1.01,
		"control: with no veil, a painting the ink's own color does not hide the type")
	# Every deck's veil: random decks, printed as sanitize_look leaves them (the ink readable on the stock)
	var heavy := 0
	var weak := 0
	var turned := 0
	var stock_only := 0
	for i in 300:
		var d := PrintedFace.look_safe({"frame": {"style": "borderless", "stock": "#"
			+ Color(rng.randf(), rng.randf(), rng.randf()).to_html(false),
			"ink": "#" + Color(rng.randf(), rng.randf(), rng.randf()).to_html(false)}})
		var stock := Colors.color(String(d["frame"]["stock"]))
		var ink := Colors.color(String(d["frame"]["ink"]))
		for want: Variant in [[Legible.BODY, 0.6],
			[Legible.CLEAR, 0.8]]:
			var v := Legible.veil_under(ink, stock, want[0], want[1])
			var a := v.alpha
			heavy += 1 if a > float(want[1]) + 1e-6 else 0
			weak += 1 if Legible.over_any(v.ink, v.color, a) < float(want[0]) - 1e-4 else 0
			# planned to the least: a little less veil and the type no longer reads over every painting
			weak += 1 if a > 0.01 and Legible.over_any(v.ink, v.color, a - 0.01) >= float(want[0]) else 0
			var was_lighter := Colors.luminance(ink) > Colors.luminance(stock)
			turned += 1 if (Colors.luminance(v.ink) > Colors.luminance(v.color)) != was_lighter else 0
			stock_only += 1 if Legible.alpha_for(ink, stock, want[0]) > float(want[1]) else 0
	_ok(heavy == 0, "%d decks' veils are heavier than allowed" % heavy)
	_ok(weak == 0, "%d decks' veils are not planned to the least that reads over every painting" % weak)
	_ok(turned == 0, "%d decks' type was turned light for dark or dark for light" % turned)
	_ok(stock_only > 100, "control: planned on the stock and ink as they were, only %d of 600 veils needed more than allowed"
		% stock_only)
	var teal := Legible.alpha_for(Color("#e8dcc0"), Color("#2f5d62"), Legible.BODY)
	_ok(teal > 0.9, "control: cream on teal, planned on its stock alone, no longer needs a band all but opaque (%.2f)" % teal)
	# The foil keys none of the type: the painting clear of the veils' full strength
	var named := PrintedFace.of(look).clear_window(false, true, true)
	_ok(named.position.y >= (boxes["numeral"] as Rect2).end.y and named.end.y <= band.position.y,
		"the foil may key a borderless card's name or numeral: %s" % str(named))
	_ok(PrintedFace.of(look).clear_window(true, false, true).end.y <= (boxes["facts"] as Rect2).position.y,
		"the foil may key a borderless card's details")
	_ok(PrintedFace.of(look).clear_window(false, false, false) == Rect2(Vector2.ZERO, sz),
		"a borderless card with no type keeps no foil off its painting")
	_ok(PrintedFace.of({}).clear_window(false, true, true) == PrintedFace.of({}).front_window(),
		"control: a bordered card's foil is not its window")
	print("cards_check: borderless - smallest name %s in %s at %d px; %d of 600 stock-only veils too heavy"
		% [worst["name"], worst["face"], worst["size"], stock_only])
	return true


## The title screen: the name as large as fits the frame's width, up to its cap, on two lines where one would set it small, and
## the byline under it, smaller; the same layout at any frame size, in proportion; the set dresser's color kept as written and
## anything else read as the default; and a shade round the name - dark round a light one, light round a dark one - that every
## color reads against.
func _title_screen() -> bool:
	var face := Fonts.face("roman")
	var italic := Fonts.face(Fonts.BOOK_ITALIC)
	var hd := Vector2(1920, 1080)
	var cap := int(hd.y * TitledOver.SIZE)
	var room := hd.x * TitledOver.WIDTH
	var lay := TitledOver.layout(face, italic, "Trustworthy Tarot", "with Pen & Ink", hd)
	var lines: Array = lay["lines"]
	_ok(lines.size() == 2 and not bool(lines[0]["italic"]) and bool(lines[1]["italic"]),
		"the name and its byline are not set as two lines, the name first: %s" % str(lines))
	var size := int(lines[0]["size"])
		# large enough to read on a phone, short of the frame's sides
	_ok(size >= int(84 * 1.5), "the name is set at %d px on a 1080 frame - hardly over the old 84" % size)
	_ok(face.get_string_size(String(lines[0]["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= hd.x * 0.8,
		"the name runs within a tenth of the frame's sides")
	_ok(face.get_string_size("Trustworthy Tarot", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room,
		"the name runs wider than the frame allows")
	_ok(size == cap or face.get_string_size("Trustworthy Tarot", HORIZONTAL_ALIGNMENT_LEFT, -1, size + 1).x > room,
		"the name is set smaller than fits (%d px)" % size)
	_ok(int(lines[1]["size"]) < size and float(lines[1]["y"]) > float(lines[0]["y"]),
		"the byline is not smaller and under the name")
	_ok(absf((lay["box"] as Rect2).get_center().y - hd.y * TitledOver.MIDDLE) < 1.0, "the title is not centered where it is set")
	var small: Array = TitledOver.layout(face, italic, "Trustworthy Tarot", "with Pen & Ink", Vector2(1280, 720))["lines"]
	_ok(absf(float(small[0]["size"]) - size * 720.0 / 1080.0) <= 2.0,
		"the name is not set in proportion on a 720 frame: %d against %d" % [int(small[0]["size"]), size])
	var short: Array = TitledOver.layout(face, italic, "Tarot", "", hd)["lines"]
	_ok(short.size() == 1 and int(short[0]["size"]) == cap, "a short name is not set at the cap: %s" % str(short))
	# A long name goes on two lines, larger than one line would set it - two-sided: on one, it is small
	var long_name := "The Extremely Honest Tarot Hour With Friends"
	var one := TitledOver.fit_rows(face, PackedStringArray([long_name]), cap, room)
	_ok(one < cap * TitledOver.TWO_LINES, "control: the long name sets large enough on one line (%d px)" % one)
	var two: Array = TitledOver.layout(face, italic, long_name, "", hd)["lines"]
	_ok(two.size() == 2 and int(two[0]["size"]) > one, "a long name was not set on two lines, larger than one would: %s"
		% str(two))
	if two.size() == 2:
		_ok(String(two[0]["text"]) + " " + String(two[1]["text"]) == long_name, "the two lines are not the name")
		for l: Variant in two:
			_ok(face.get_string_size(String(l["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(l["size"])).x <= room,
				"a line of the long name runs wider than the frame allows")
	# The color is the set dresser's, kept as written; anything else reads as the default
	var spec := SetPart.described({"things": [], "title": {"color": "#1d2f5c", "why": "deep ink on pale straw"}},
		PrintedFace.palette_of({}), "table")
	_ok(TitledOver.ink_of(spec).to_html(false) == "1d2f5c" and String((spec["title"] as Dictionary)["why"])
		== "deep ink on pale straw",
		"the set dresser's color was not kept: %s" % str(spec["title"]))
	var cream := Colors.color(TitledOver.INK)
	for junk: Variant in [{"color": "red"}, {"color": "#12345"}, {"color": 7}, {"colour": "#1d2f5c"}, "#1d2f5c", null]:
		var j := SetPart.described({"title": junk}, PrintedFace.palette_of({}), "table")
		_ok((j["title"] as Dictionary).is_empty() and TitledOver.ink_of(j) == cream, "a title of %s was kept" % str(junk))
	_ok(TitledOver.ink_of(EpisodePlan.set_of(null, {"candles": 1}, 3, EpisodePlan.told_of("table"))) == cream,
		"a table with no title is not printed in the default")
	# The shade: every color reads against its own - two-sided, the ink itself as its shade reads against nothing
	var worst := INF
	for h in 12:
		for v: Variant in [0.05, 0.3, 0.45, 0.5, 0.55, 0.7, 0.95]:
			for sat: Variant in [0.0, 0.6, 1.0]:
				var ink := Color.from_hsv(h / 12.0, sat, v)
				worst = minf(worst, Colors.contrast(ink, TitledOver.shade(ink)))
	_ok(worst >= Legible.LARGE, "a name's shade reads against it at only %.2f" % worst)
	_ok(Colors.contrast(cream, cream.lerp(Color.BLACK, 0.2)) < Legible.LARGE, "control: a shade barely pushed reads")
	_ok(TitledOver.shade(cream).get_luminance() < 0.15 and TitledOver.shade(Color.html("#1d2f5c")).get_luminance() > 0.8,
		"the shade is not dark round a light name and light round a dark one")
	print("cards_check: title screen - the name as large as fits, the set dresser's color, a shade it reads against")
	return true


## Candles of every form, and what a table allows. A pillar's three wicks stand on its pool, apart and
## inside its top; wicks placed by hand stand where they were put; a tea light in its tin lights one
## flame; a candelabra written once as a group - arm, cup and taper, copied round a ring - holds a
## flame in every cup; groups nest only so deep and their parts count toward a thing's; a thing makes
## no more parts in all than it may; an extruded outline (a star tray, a heart, a hexagonal candle,
## an outline of its own going in and out) stands on the cloth, sound; and a table lights no more
## things than it may, none with more flames than it may.
func _candles() -> bool:
	var mats := {"wax": {"kind": "wax", "color": "#e8dcc0"}, "tin": {"kind": "metal", "color": "#c0c0c0"},
		"brass": {"kind": "metal", "color": "#b48a43"}, "slate": {"kind": "stone", "color": "#444a50"}}
	var arm := {"parts": [
		{"shape": "tube", "path": [[0, 12, 0], [5, 13, 0], [8, 15, 0]], "radius": 0.4, "material": "brass"},
		{"shape": "lathe", "profile": [[0, 0], [1.4, 0.2], [1.6, 1.2], [1.4, 1.2], [1.2, 0.4], [0, 0.4]], "at": [8, 15, 0],
			"material": "brass"},
		{"shape": "lathe", "profile": [[0, 0], [0.9, 0], [0.9, 9], [0, 9]], "at": [8, 15.4, 0], "material": "wax", "wick": true}],
		"copies": {"ring": {"count": 5, "radius": 0}}}
	var spec := SetPart.described({"materials": mats, "things": [
		{"name": "a three-wick pillar",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [5, 0], [5, 6], [0, 6]], "material": "wax", "wicks": 3}]},
		{"name": "two wicks by hand",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [4, 0], [4, 5], [0, 5]], "material": "wax",
			"wicks": [[-2, 0], [2, 0]]}]},
		{"name": "a tea light", "parts": [
			{"shape": "lathe", "profile": [[0, 0], [1.9, 0], [1.9, 1.6], [1.8, 1.6], [1.8, 0.1], [0, 0.1]], "material": "tin"},
			{"shape": "lathe", "profile": [[0, 0], [1.8, 0], [1.8, 1.3], [0, 1.3]], "at": [0, 0.1, 0], "material": "wax",
				"wick": true}]},
		{"name": "a candelabra", "parts": [
			{"shape": "lathe", "profile": [[0, 0], [5, 0], [4, 1], [1, 2], [0.8, 14], [0, 14]], "material": "brass"}, arm]},
		{"name": "a hexagonal candle",
			"parts": [{"shape": "extrude", "outline": "polygon", "sides": 6, "size": [6, 6], "height": 8,
			"taper": 0.1, "material": "wax", "wicks": 2}]},
		{"name": "a star tray",
			"parts": [{"shape": "extrude", "outline": "star", "sides": 5, "size": [12, 12], "height": 1.5, "wall": 0.4,
			"material": "brass"}]},
		{"name": "a slate heart",
			"parts": [{"shape": "extrude", "outline": "heart", "size": [8, 7], "height": 1, "bevel": 0.3, "material": "slate"}]},
		{"name": "an outline of its own",
			"parts": [{"shape": "extrude", "points": [[0, 0], [6, 0], [6, 4], [3, 1.5], [0, 4]], "height": 2,
			"material": "slate"}]},
		]}, PrintedFace.palette_of({}), "table")
	var things: Array = spec["things"]
	_ok(things.size() == 8, "%d of 8 candles and extrudes survived sanitizing" % things.size())
	if things.size() != 8:
		return true
	var built: Array = []
	for i in things.size():
		var b := Props.build(things[i], spec["materials"], 11 + i)
		built.append(b)
		var box: AABB = b["size"]
		_ok(absf(box.position.y) < 0.0005, "%s does not stand on the cloth (%.4f)" % [things[i]["name"], box.position.y])
		var bad := 0
		for m: Variant in b["meshes"]:
			var arr := ((m as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for j in v.size():
				if not v[j].is_finite() or not nn[j].is_finite() or absf(nn[j].length() - 1.0) > 0.01:
					bad += 1
			bad += 0 if v.size() % 3 == 0 else 1
		_ok(bad == 0 and not (b["meshes"] as Array).is_empty(), "%s has %d bad vertices or no mesh" % [things[i]["name"], bad])
	# Three wicks on the pillar's pool: apart, inside its 5 cm top, a hair under its 6 cm
	var w3: Array = (built[0] as Dictionary)["wicks"]
	var apart := INF
	var out := 0.0
	var low := INF
	var high := -INF
	for i in w3.size():
		var a: Vector3 = w3[i]
		out = maxf(out, Vector2(a.x, a.z).length())
		low = minf(low, a.y)
		high = maxf(high, a.y)
		for j in range(i + 1, w3.size()):
			apart = minf(apart, a.distance_to(w3[j]))
	_ok(w3.size() == 3 and apart > 0.03 and out < 0.045 and low > 0.054 and high <= 0.0601,
		"a pillar's three wicks do not stand apart on its pool: %d, %.3f apart, %.3f out, %.4f-%.4f high"
			% [w3.size(), apart, out, low, high])
	var w2: Array = (built[1] as Dictionary)["wicks"]
	_ok(w2.size() == 2 and absf(absf((w2[0] as Vector3).x) - 0.02) < 0.001 and absf((w2[0] as Vector3).z) < 0.001
		and (w2[0] as Vector3).x * (w2[1] as Vector3).x < 0.0, "wicks placed by hand are not where they were put: %s" % str(w2))
	_ok(((built[2] as Dictionary)["wicks"] as Array).size() == 1, "a tea light does not light one flame")
	# The candelabra: a flame in every cup, round the stem, as high as its tapers
	var w5: Array = (built[3] as Dictionary)["wicks"]
	var axis := Vector2.ZERO           # the stem: the flames' middle (a five-armed thing's box is not)
	for w: Variant in w5:
		axis += Vector2((w as Vector3).x, (w as Vector3).z) / float(maxi(w5.size(), 1))
	var placed := 0
	for w: Variant in w5:
		var q: Vector3 = w
		placed += 1 if absf(Vector2(q.x, q.z).distance_to(axis) - 0.08) < 0.006 and absf(q.y - 0.244) < 0.006 else 0
	_ok(w5.size() == 5 and placed == 5,
		"a candelabra written once does not hold a flame in each of its 5 cups (%d flames, %d in place)" % [w5.size(), placed])
	# The table's caps: four lit things at most - the hexagonal candle, the fifth, stands unlit - and
	# a part past the flames one thing may have is put out, alone
	_ok(Props.flames_of((things[4] as Dictionary)["parts"][0]) == 0, "a fifth lit thing was left burning (the table allows %d)"
		% LayoutPlacer.limits("table").lit)
	var crowd := SetPart.described({"materials": mats, "things": [{"name": "a wall of candles", "parts": [
		{"shape": "lathe", "profile": [[0, 0], [2, 0], [2, 6], [0, 6]], "material": "wax", "wicks": 3,
			"copies": {"ring": {"count": 6, "radius": 6}}},
		{"shape": "lathe", "profile": [[0, 0], [2, 0], [2, 6], [0, 6]], "material": "wax", "wick": true}]}]},
			PrintedFace.palette_of({}), "table")
	var wall_parts: Array = (crowd["things"][0] as Dictionary)["parts"]
	_ok(Props.flames_of(wall_parts[0]) == 0 and Props.flames_of(wall_parts[1]) == 1,
		"a part past the flames one thing may have (%d) was not put out alone" % Props.MAX_FLAMES)
	# Groups nest three deep, their parts count toward a thing's, and a thing makes no more parts in
	# all than it may
	var nest := {"shape": "ball", "radius": 1}
	for k in 5:
		nest = {"parts": [{"shape": "ball", "radius": 1}, nest]}
	var many: Array = []
	for k in Props.MAX_PARTS + 4:
		many.append({"shape": "ball", "radius": 1, "at": [k % 30, 0, k / 30]})
	var deep := Props.sanitize({"things": [{"name": "nested", "parts": [nest]}, {"name": "crowded", "parts": [{"parts": many}]},
		{"name": "repeated",
			"parts": [{"parts": [{"shape": "box", "size": [0.5, 0.5, 0.5], "copies": {"line": {"count": 40, "step": [1, 0, 0]}}}],
			"copies": {"ring": {"count": 40, "radius": 40}}}]}]}, ["#112233"])
	var leaves := func(parts: Array, f: Callable) -> int:
		var c := 0
		for q: Variant in parts:
			c += int(f.call((q as Dictionary)["parts"], f)) if (q as Dictionary).has("parts") else 1
		return c
	var nested := int(leaves.call((deep["things"][0] as Dictionary)["parts"], leaves))
	_ok(nested == 3, "groups nested past %d deep were kept (%d parts)" % [Props.MAX_DEPTH, nested])
	_ok(int(leaves.call((deep["things"][1] as Dictionary)["parts"], leaves)) == Props.MAX_PARTS,
		"a group's parts did not count toward the %d" % Props.MAX_PARTS)
	var rep := Props.build(deep["things"][2], deep["materials"], 5)
	var one := Props.build(Props.sanitize({"things": [{"name": "one", "parts": [{"shape": "box", "size": [0.5, 0.5, 0.5]}]}]},
		["#112233"])["things"][0],
		deep["materials"], 5)
	var per := ((one["meshes"][0] as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(0)
	var total := 0
	for m: Variant in rep["meshes"]:
		total += ((m as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(0)
	_ok(total <= per * Props.MAX_INSTANCES and int(rep["cut"]) == 40 * 40 - Props.MAX_INSTANCES
		and Props.adrift(rep)[0].contains("copies"),
			"40 copies of 40 copies made %d boxes, the rest said (a thing makes %d at most)"
		% [total / maxi(per, 1), Props.MAX_INSTANCES])
	for b: Variant in built + [rep, one]:
		((b as Dictionary)["node"] as Node).free()
	# the set dresser is told all of it
	var words := Props.describe()
	_ok(words.contains("- extrude:") and words.contains("GROUPS:") and words.contains("`wicks`") and words.contains("FLAMES:")
		and words.contains("WARP:"), "the set dresser is not told of extrudes, groups, wicks, one light a thing and the warp")
	return true


## The room's picture is asked for as the table projects it: from the reader's eye, tilted down to the middle of the band the
## camera sees past the table ([method RoomPart.asked_for]), through the lens the table assumes ([constant
## RoomPart.LENS]) - so that band lies across the picture's middle, where its place is painted - with where the horizon
## and the band fall said in the numbers the view gives. Control: a level picture puts that band in its bottom quarter.
func _room_prompt() -> bool:
	var lying := true
	for seed: Variant in [1, 77, 1234, 98765]:
		var v := RoomPart.asked_for(NamedPlaces.of("table").seated(seed))
		var b: Array = v["band"]
		var a0 := TopView.down_picture(v, float(b[0]))
		var a1 := TopView.down_picture(v, float(b[1]))
		if not (float(b[0]) < float(b[1]) and float(v["tilt"]) >= float(b[0]) - 0.5 and float(v["tilt"]) <= float(b[1]) + 0.5
				and a0 > 0.35 and a1 < 0.65 and TopView.down_picture(v, 0.0) < a0 and int(v["eye_cm"]) > 95
					and int(v["eye_cm"]) < 125):
			lying = false
			print("  view of %d: %s, band %.2f-%.2f" % [seed, v, a0, a1])
	_ok(lying, "the band the camera sees past the table does not lie across the room picture's middle")
	var view := RoomPart.asked_for(NamedPlaces.of("table").seated(1234))
	var level := view.duplicate()
	level["tilt"] = 0.0
	_ok(TopView.down_picture(level, float((view["band"] as Array)[0])) > 0.7,
		"control: a level picture's band is not in its bottom part")
	var band: Array = view["band"]
	var from := roundi(TopView.down_picture(view, float(band[0])) * 100.0)
	var to := roundi(TopView.down_picture(view, float(band[1])) * 100.0)
	var p := PaperEpisode.drawn_in({"setting": "a quiet room", "palette": ["#112233"]}, "image:backdrop", {}, {"seed": 1234})
	_ok(p.contains("TILTED DOWN %d degrees" % roundi(float(view["tilt"])))
		and p.contains("%d mm lens" % int(RoomPart.LENS))
		and p.contains("%d cm above the floor" % int(view["eye_cm"])) and p.contains("below about %d%%" % to)
		and p.contains("cuts it at about %d%%" % from) and p.contains("ONLY A BAND"),
		"the room's picture is not asked for tilted to the band the camera sees, through the table's lens, the band said where it falls")
	return true


## The cloth is a texture: asked for dry, bare and flat-lit at its true scale, landscape - and laid on the cloth with its pixels
## square.
func _cloth_prompt() -> bool:
	var p := PaperEpisode.drawn_in({"surface": "a wet steel table beaded with seawater", "palette": ["#112233"]}, "image:surface")
	_ok(p.contains("DRY AND BARE, whatever the description says") and p.contains("IT IS A TEXTURE")
		and p.contains("no reflections") and p.contains("LANDSCAPE 3:2"),
		"the cloth's picture is not asked for dry, bare, flat-lit and landscape")
	_ok(p.contains("%d cm of the surface from side to side" % int(BuiltTop.CLOTH_PICTURE.x)),
		"the cloth's picture is not told its scale")
	var plan := PaperEpisode.of("table", {}, {"seed": 7, "deck": FixtureDeck.cards()}).asked("plan")
	_ok(plan.contains("the bare material, dry"), "the producer is not told the surface is the bare material, dry")
	var cloth := Vector2(1.2, 0.72)
	for pic: Variant in [Vector2(1024, 1024), Vector2(1536, 1024), Vector2(1024, 1536), Vector2(2048, 800)]:
		var crop := BuiltTop.cloth_crop(pic, cloth)
		# meters a pixel across and down: equal, and the crop inside the picture
		var across: float = cloth.x / (crop.size.x * pic.x)
		var down: float = cloth.y / (crop.size.y * pic.y)
		_ok(absf(across / down - 1.0) < 0.001 and crop.position.x >= 0.0 and crop.position.y >= 0.0
			and crop.end.x <= 1.0001 and crop.end.y <= 1.0001, "a %s picture is laid on the cloth unevenly: %s"
				% [str(pic), str(crop)])
	var stretched := (cloth.x / 1024.0) / (cloth.y / 1024.0)
	_ok(absf(stretched - 1.0) > 0.5, "control: a square picture stretched over the cloth is already even")
	var wide := BuiltTop.cloth_crop(Vector2(BuiltTop.CLOTH_PICTURE.x, BuiltTop.CLOTH_PICTURE.y), cloth)
	_ok(wide.size.x == 1.0 and wide.size.y > 0.85, "the picture asked for does not cover the cloth nearly whole: %s" % str(wide))
	return true


## More than one voice: the reader is told the show's other voices and how to hand one a line - and a show with one voice is told
## nothing of it (two-sided); the cues a writer sends are held to the show's own names (any spelling of one; anyone else's cue
## taken out, its words kept); and the script keeps them for the voice, on lines of their own, never as words the table follows,
## every passage opening in the reader's voice - two-sided against the passages simply joined.
func _familiar() -> bool:
	var ep := _episode(2)
	var prod := ShowProducer.new(ep,
		{"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards(), "voices": ["Narrator", "Familiar"]})
	var told := String(AskedSteps.of(prod).question("say:1")["prompt"])
	_ok(told.contains("OTHER VOICES: Familiar.") and told.contains("<!-- speaker: Familiar -->")
		and told.contains("<!-- speaker: %s -->" % Manuscript.NARRATOR) and told.contains("write every word of it - your own"),
		"the reader is not told the show's other voice and how to hand it a line")
	var alone := ShowProducer.new(ep,
		{"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards(), "voices": ["Narrator"]})
	_ok(not String(AskedSteps.of(alone).question("say:1")["prompt"]).contains("speaker:"),
		"control: a show with one voice is told about speaker cues")
	# Landing: the show's own spelling, and no voice the show does not have
	var landed := PassageText.own_voices("Hello.\n<!-- speaker: familiar -->\nOh no.\n<!-- speaker: Spirit -->\nBoo. <!-- speaker: NARRATOR --> Hush.", ["Familiar"])
	_ok(landed.contains("<!-- speaker: Familiar -->") and landed.contains("<!-- speaker: %s -->" % Manuscript.NARRATOR)
		and not landed.contains("Spirit") and landed.contains("Boo.") and landed.contains("Oh no."),
		"a writer's cues are not held to the show's voices: %s" % landed.c_escape())
		# the reader is the show's first voice, whatever its name: a show reading as "Ryan" is told of its familiar alone, and a
		# cue naming Ryan hands the line back to the reader
	var ryan := ShowProducer.new(ep,
		{"title": "Test Tarot", "brief": "A brief.", "deck": FixtureDeck.cards(), "voices": ["Ryan", "Familiar"]})
	var told_ryan := String(AskedSteps.of(ryan).question("say:1")["prompt"])
	_ok(told_ryan.contains("OTHER VOICES: Familiar.") and not told_ryan.contains("<!-- speaker: Ryan -->"),
		"a show whose reader is named Ryan is told Ryan is another voice")
	var back := PassageText.own_voices("Hi.\n<!-- speaker: Familiar -->\nBoo.\n<!-- speaker: ryan -->\nBack.", ["Familiar"],
		"Ryan")
	_ok(back.contains("<!-- speaker: %s -->" % Manuscript.NARRATOR) and not back.contains("ryan") and back.contains("Back."),
		"a cue naming the reader by its own name did not hand the line back to the reader: %s" % back.c_escape())
	# The script: a card ends on the familiar's quip (written inline, as a writer may); the next opens in the reader's
	var texts := ["Hello, my loves. Welcome back.\n<!-- speaker: Familiar -->\nHere we go again.\n<!-- speaker: Narrator -->\nShush. Let's shuffle.",
		"The Tower. Big changes for you. <!-- speaker: Familiar --> There is always a tower.",
		"The Star. Hope, my loves, hope.", "That is the reading. Go and do the thing."]
	var script := MarkedScript.of("table").compose([{"kind": "shuffle", "card": 0, "text": texts[0]},
		{"kind": "draw", "card": 1, "text": texts[1]},
		{"kind": "draw", "card": 2, "text": texts[2]}, {"kind": "spread", "card": 0, "text": texts[3]}])
	var p := MarkedScript.of("table").parse(script)
	var who: Array = []
	var star := ""
	for q: Variant in Manuscript.passages(String(p["speakable"])):
		if not Manuscript.unspoken(String((q as Dictionary)["text"])).strip_edges().is_empty():
			who.append(String((q as Dictionary)["speaker"]))
			if String((q as Dictionary)["text"]).contains("The Star"):
				star = String((q as Dictionary)["speaker"])
	var n := Manuscript.NARRATOR
	_ok(who == [n, "Familiar", n, "Familiar", n], "the reading's voices go %s" % str(who))
	_ok(star == n, "the card after the familiar's quip is read by %s, not the reader" % star)
	_ok(not (p["spoken"] as PackedStringArray).has("speaker") and not (p["spoken"] as PackedStringArray).has("familiar"),
		"a cue's words are among the words the table follows")
	_ok(String(p["speakable"]).count("action-hold") == 5, "a table's rest was lost among the cues (its settle and 4 actions)")
	var naive := ""
	for q: Variant in Manuscript.passages("\n\n".join(PackedStringArray(texts)).replace(" <!-- speaker: Familiar --> ",
		"\n<!-- speaker: Familiar -->\n")):
		if String((q as Dictionary)["text"]).contains("The Star"):
			naive = String((q as Dictionary)["speaker"])
	_ok(naive == "Familiar", "control: passages simply joined still gave the next card to the reader (%s)" % naive)
	# What earlier episodes said keeps who said it
	_ok(PassageText.heard("Hi.\n<!-- speaker: Familiar -->\nNo.").contains("(Familiar:) No."),
		"an earlier episode's quip is not marked as the familiar's")
	return true


## What the show has already made reaches each agent in the part it decides: the producer sees an
## earlier episode's angle, running bit, what its cards pictured, its stock, cloth and room, and is
## asked to name the show's habits; the designer, how an earlier deck pictured the same card; a
## reader passage, how earlier episodes opened, met a card (a jumper apart) and closed - without
## the words the brief gives every episode, and with every card name masked, so no later card
## reaches a reader through another episode. Two-sided: an episode alone in its show is told none
## of it, and no episode is its own history.
func _archive() -> bool:
	Episode.root = "user://cards_check"
	var show := "archive-show"
	var base := ProjectSettings.globalize_path(Episode.root.path_join(show))
	if DirAccess.dir_exists_absolute(base):
		Files.remove_tree(base)
	var brief := "A brief. \"Hello, my loves\" opens every episode. Its last words are \"Go and do the thing.\""
	var deck := FixtureDeck.cards()
	var names: Array = []
	for c: Variant in deck:
		names.append(String((c as Dictionary)["name"]))
	var plan := {"episode_title": "THIS-TITLE", "audience": "everyone", "topic": "waiting",
		"premise": "THIS-PREMISE", "reader_mood": "calm", "running_bit": "THIS-BIT",
		"spread": {"name": "The Spread", "positions": [{"name": "One", "asks": "a"}, {"name": "Two", "asks": "b"},
			{"name": "Three", "asks": "c"}]},
		"look": PrintedFace.look_safe({"deck_name": "This Deck", "deck_style": "THIS-STYLE"})}
	# this episode draws the Tower, the Star, the Moon; the earlier one drew the Tower, the Fool
	# (a jumper) and the Sun, and its reader named the MOON - a card this episode has not drawn yet
	var ep := Episode.open(show, 4242)
	ep.write_json("plan", plan)
	var drawn: Array = []
	for nm: Variant in ["The Tower", "The Star", "The Moon"]:
		drawn.append({"name": nm, "reversed": false, "jumper": false, "meaning": "m"})
	ep.write_json("draw", {"seed": 4242, "cards": drawn})
	for k in range(1, 4):
		ep.write_json("design:%d" % k, {"art": "this art %d" % k, "booklet": {"keywords": ["k"], "upright": "u"}})
		ep.write_text("say:%d" % k, "Passage for card %d." % k)
	ep.write_text("say:intro", "Opening of this episode.")
	var prod := ShowProducer.new(ep, {"title": "Test Tarot", "brief": brief, "deck": deck})
	var producer := func() -> String:
		return PaperEpisode.of("table", {},
			{"seed": 4242, "nights": (Episode.open(show, 4242).fact("nights") as Array), "deck": deck}).asked("plan")
	var designer := func(k: int) -> String:
		return String(PaperEpisode.designing((prod.made.fact("look") as Dictionary), (prod.made.fact("drawn_k", k) as Dictionary),
			true, (Episode.open(show, 4242).fact("nights") as Array)))
	# Alone in its show: told nothing of other episodes
	_ok((Episode.open(show, 4242).fact("nights") as Array).is_empty(), "an episode alone in its show has a history")
	var alone := producer.call() as String
	_ok(not alone.contains("EARLIER EPISODES") and not alone.contains("\"habits\""),
		"a producer with no earlier episodes is shown some, or asked for their habits")
	_ok(not (designer.call(1) as String).contains("EARLIER DECKS"), "a designer with no earlier decks is shown one")
	for who: Variant in ["intro", "1", "close"]:
		_ok(not String(AskedSteps.of(prod).question("say:" + who)["prompt"]).contains("HOW EARLIER"),
			"a reader alone in its show is told what earlier ones said (%s)" % who)
	# An earlier episode beside it
	var old := Episode.open(show, 1111)
	old.write_json("plan", {"episode_title": "OLD-TITLE", "audience": "OLD-AUDIENCE", "topic": "OLD-TOPIC",
		"premise": "OLD-PREMISE", "reader_mood": "OLD-MOOD", "running_bit": "OLD-BIT",
		"spread": {"name": "OLD-SPREAD", "positions": []},
		"look": {"deck_name": "Old Deck", "deck_style": "OLD-STYLE", "frame": {"stock": "#123456"},
			"surface": "OLD-CLOTH", "setting": "OLD-ROOM", "light": {"kind": "OLD-LIGHT"}}})
	old.write_json("draw",
		{"seed": 1111, "cards": [{"name": "The Tower"}, {"name": "The Fool", "jumper": true}, {"name": "The Sun"}]})
	for k in range(1, 4):
		old.write_json("design:%d" % k, {"art": "OLD-ART-%d of the old deck" % k, "booklet": {"upright": "u"}})
	old.write_text("say:intro", "Hello, my loves. OLD-OPENING, welcome.")
	old.write_text("say:1", "Oh. The Tower. OLD-REACTION, and it is not the Moon either.")
	old.write_text("say:2", "OLD-JUMPER, it flew right out.")
	old.write_text("say:3", "The Sun. OLD-REACTION again.")
	old.write_text("say:close", "So overall, OLD-CLOSING. <!-- hesitation --> Go and do the thing.")
	old.write_json("table", {"things": [{"name": "OLD-THING"}], "light": {"sun": {"look": "sun", "from": "left", "height": 20},
		"through": [{"name": "OLD-BLINDS", "kind": "blinds"}]}})
	var past := (Episode.open(show, 4242).fact("nights") as Array)
	_ok(past.size() == 1 and int((past[0] as Dictionary)["seed"]) == 1111, "the archive is not the other episode alone: %s"
		% str(past))
	_ok(((past[0] as Dictionary)["things"] as Array) == ["OLD-THING"], "the archive does not hold the earlier table's things")
	_ok(String((past[0] as Dictionary)["light"]).contains("OLD-BLINDS")
		and String((past[0] as Dictionary)["light"]).contains("from the left"),
		"the archive does not hold the earlier table's light: %s" % String((past[0] as Dictionary)["light"]))
	ep.write_json("table", {"things": [{"name": "THIS-THING"}]})
	_ok(String(((Episode.open(show, 1111).fact("nights") as Array)[0] as Dictionary)["light"]).is_empty(),
		"a table with no light of its own is archived with one")
	_ok((Episode.open(show, 1111).fact("nights") as Array).size() == 1
		and int(((Episode.open(show, 1111).fact("nights") as Array)[0] as Dictionary)["seed"]) == 4242,
		"an episode is its own history")
	# The producer: every choice the earlier one made, and the habits asked for
	var pp := producer.call() as String
	for mark: Variant in ["OLD-TITLE", "OLD-PREMISE", "OLD-MOOD", "OLD-BIT", "OLD-STYLE", "OLD-ART-1", "OLD-ART-3", "#123456",
		"OLD-CLOTH",
		"OLD-ROOM", "OLD-LIGHT", "OLD-SPREAD"]:
		_ok(pp.contains(mark), "the producer is not shown the earlier episode's %s" % mark)
	_ok(pp.contains("\"habits\"") and pp.contains("THE SHOW'S HABITS"), "the producer is not asked to name the show's habits")
	_ok(not pp.contains("THIS-TITLE") and not pp.contains("THIS-PREMISE"), "the producer is shown the episode it is planning")
	# The designer: the same card as an earlier deck pictured it, and only that card
	var d1 := designer.call(1) as String
	_ok(d1.contains("EARLIER DECKS") and d1.contains("OLD-ART-1") and d1.contains("Old Deck"),
		"the designer of the Tower is not shown how an earlier deck pictured it")
	_ok(not d1.contains("OLD-ART-2") and not d1.contains("OLD-ART-3"), "the designer is shown earlier decks' other cards")
	_ok(not (designer.call(2) as String).contains("EARLIER DECKS"), "the designer of a card no earlier deck drew is shown one")
	# The reader, through the producer itself: what was heard at the same point, the brief's own words
	# left out, card names masked
	var intro := String(AskedSteps.of(prod).question("say:intro")["prompt"])
	_ok(intro.contains("HOW EARLIER EPISODES OPENED") and intro.contains("OLD-OPENING"),
		"the intro is not shown how earlier episodes opened")
	_ok(not intro.contains("Hello, my loves"), "the intro's record keeps the greeting the brief gives every episode")
	var one := String(AskedSteps.of(prod).question("say:1")["prompt"])
	_ok(one.contains("HOW EARLIER EPISODES MET A CARD") and one.contains("OLD-REACTION"),
		"a card's passage is not shown how earlier ones met a card")
	_ok(not one.contains("OLD-JUMPER"), "a card's passage is shown how a jumper was met")
	_ok(not one.contains("The Moon") and not one.contains("the Moon") and one.contains("[card]"),
		"a later card reached a reader through an earlier episode's words")
	_ok(one.contains("Your running bit: THIS-BIT"), "the reader is not told the episode's running bit")
	var close := String(AskedSteps.of(prod).question("say:close")["prompt"])
	_ok(close.contains("HOW EARLIER EPISODES CLOSED") and close.contains("OLD-CLOSING"),
		"the close is not shown how earlier episodes closed")
	_ok(close.contains("- \"So overall, OLD-CLOSING.\"\n") and not close.contains("Go and do the thing"),
		"the close's record keeps the sign-off the brief gives every episode, or a mark")
	var jumper: Dictionary = (drawn[0] as Dictionary).duplicate()
	jumper["jumper"] = true
	var jp := String(PaperEpisode.passage("Test Tarot", brief, plan, "1", _said(prod, 0), [jumper], 3, false, past,
		names).prompt_of())
	_ok(jp.contains("HOW EARLIER EPISODES MET A JUMPER") and jp.contains("OLD-JUMPER") and not jp.contains("OLD-REACTION"),
		"a jumper's passage is not shown how earlier jumpers were met, and only that")
	# Controls: unmasked, the later card is there; with no brief, the greeting stays
	var bare := String(PaperEpisode.passage("Test Tarot", brief, plan, "1", _said(prod, 0), _drawn(prod, 1), 3, false, past,
		[]).prompt_of())
	_ok(bare.contains("the Moon"), "control: the mask check is blind - unmasked, the earlier reader's Moon is not there")
	_ok(PassageText.unfixed("Hello, my loves. Okay.", "").contains("Hello, my loves"),
		"control: a greeting the brief does not give is dropped")
	_ok(PassageText.masked("Oh. The Tower, and the Ace of Cups.", ["The Tower", "Ace of Cups", "Ace"])
		== "Oh. [card], and [card].",
		"card names are not masked whole: %s"
			% PassageText.masked("Oh. The Tower, and the Ace of Cups.", ["The Tower", "Ace of Cups", "Ace"]))
	# A plan lands with its habits and its running bit in the shape their readers expect
	var fresh := Episode.open(show, 2222)
	var lp := ShowProducer.new(fresh, {"title": "T", "brief": brief, "deck": FixtureDeck.cards()})
	_ok(lp._lands("plan", JSON.stringify({"episode_title": "T", "habits": "titles end in brackets, decks show people",
		"running_bit": 7, "spread": {"positions": ["a", "b", "c"]}, "look": {}})).is_empty(), "a plan with habits did not land")
	var landed: Dictionary = fresh.read_json("plan")
	_ok(landed.get("habits") == ["titles end in brackets", "decks show people"] and String(landed.get("running_bit")) == "7",
		"habits and the running bit did not land reshaped: %s / %s" % [str(landed.get("habits")), str(landed.get("running_bit"))])
	Files.remove_tree(base)
	print("cards_check: archive - each agent shown what earlier episodes made in its own part; card names masked")
	return true


## What was said before: the opening and the passages up to [param upto].
static func _said(prod: ShowProducer, upto: int) -> Array:
	return [prod.made.read_text("say:intro")] + range(1, upto + 1).map(func(k: int) -> String: return prod.made.read_text("say:%d" % k))


## Those turned over up to [param upto].
static func _drawn(prod: ShowProducer, upto: int) -> Array:
	return range(1, mini(upto, int(prod.made.says("cards_n"))) + 1).map(func(k: int) -> Dictionary: return (prod.made.fact("drawn_k", k) as Dictionary))
