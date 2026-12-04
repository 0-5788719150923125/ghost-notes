extends RefCounted
class_name TablePrompts

## TablePrompts - what each agent behind a card episode is told. Pure: strings in, strings out, so a test can hold every prompt to
## the rules (see tests/table/cards_check.gd). The words are in rules/table/ (producer, designer, set_dresser, reader,
## painter, show - read by [Rules]); here is what decides which of them apply and what fills them in: who knows what, when, and
## how much of what the show has already made.
##
## The recipe is here; the show is the brief. Here is how a show of cards at a table is made, the same for every show: who knows
## what when, what a spoken line may contain, what the painter must leave off a card. What this show is - its kind of cards, its
## premise, its humor, its rules, its catchphrases - is the brief, the body of the show's document, handed to every writer
## verbatim; the producer names the deck's `kind` from it, which is how the painter, who never reads the brief, learns it. Nothing
## here knows tarot: a tarot show is a brief that says it is one, and lists its 78.
##
## Five roles, each told only what its job needs:
##
##   producer - plans the episode before the shuffle: its title and angle, the spread, and a
##              whole deck's look. It knows no card, because no card has been drawn.
##   designer - the deck's creator, once per drawn card: that card's illustration and its entry in
##              the deck's little booklet. One card per run - it never learns what else was drawn.
##   reader   - the voice of the video, one passage at a time, in drawing order: each run is shown
##              the reading so far and the cards turned over so far, and nothing else. The next
##              card does not exist anywhere in its input until it has been drawn ("no cheating"):
##              [method reader] is handed the cards drawn so far, and has no other way to learn one.
##   painter  - the deck's pictures; never shown the reading.
##   set dresser - the reader's table: what stands on it, described to be built; knows no card.
##
## What the show has already made ([method TableEpisode.archive]) reaches each role in the part it decides, cut short: the
## producer sees every earlier episode's angle, running bit, drawn contents and writing, deck (what its cards pictured, and how),
## cloth and room, and names the habits they share before it plans; the designer sees how earlier decks pictured the same card;
## the set dresser, what earlier tables held; a reader passage, how earlier episodes opened, met a card or closed. An agent told
## only to vary drifts back to the likeliest choice, because it cannot steer away from choices it has never seen - and the habits
## are in the form (every deck a human figure on every card, every running bit a status revised at each card), not in the
## subjects.

## How many cards a producer who chooses the deck puts in the box, at least, and at most; never fewer
## than twice the cards drawn, so the seed, not the producer, decides which come out.
const BOX := [12, 30]

## Passage sizes for plans without a runtime, and the minimum room for a work's own passage at the voice's pace.
const WORDS := {"intro": [130, 190], "card": [110, 170], "close": [90, 140]}
const WORK_WORDS := Vector2(1.0, 1.8)
## An episode's runtime in minutes unless the brief specifies another range: room, which the producer fills only as far as the
## episode's substance holds. New plans keep it as `minutes`.
const MINUTES := Vector2(6.0, 12.0)

## How many earlier episodes the producer reads in full, and how many more in a line each.
const PAST_FULL := 10
const PAST_LINES := 30
## How many earlier decks' pictures of the same card the designer is shown.
const SAME_CARD := 6
## What stands for the episode's title in the line a producer is shown it goes up in
## ([method producer]'s `uploads_as`): the reply's own key - the one mark every show's namer is
## shown ([constant YouTube.EPISODE_MARK]).
const TITLE_MARK := preload("res://src/export/youtube.gd").EPISODE_MARK
## How many earlier openings, card reactions and closes a reader passage is shown, and how many
## words of each.
const HEARD := {"intro": [6, 40], "card": [10, 14], "jumper": [6, 24], "close": [6, 60], "beat": [8, 14]}

## The paintings a reader stops on: a share of an episode's cards, at least none and at most this many of every card drawn. A card
## left out of this share reaches the reader without its painting or its description (told only that the art was optional, a
## reader still walked into most of the pictures).
const REMARKS := Vector2(0.15, 0.4)
## The cards a reader reads with the ones already down: a share of an episode's cards after the first. Only a share, or a link on
## every card is the tic the next passage meets.
const LINKS := Vector2(0.35, 0.65)
## How full a reader keeps the table, besides its lit things, drawn per episode ([method table_size]): each row a habit (`things`,
## fewest and most) and its share of episodes. A real reader's table is crowded - things packed close, small ones in the gaps,
## some resting on others - so every habit is a full table and the fullest are packed. A place crowded by nature may go past its
## habit, up to [constant CardsLook.MAX_THINGS].
const FILLS := [
	{"things": Vector2i(8, 14), "share": 0.2},
	{"things": Vector2i(14, 22), "share": 0.35},
	{"things": Vector2i(22, 34), "share": 0.3},
	{"things": Vector2i(32, 48), "share": 0.15},
]

## What the producer is told about the show's own deck: its cards by name (their meanings reach a
## writer only as each is drawn).
static func deck_line(deck: Array) -> String:
	return Rules.say("table/producer.own_deck", _deck_vars(deck))


static func _deck_vars(deck: Array) -> Dictionary:
	var names := PackedStringArray()
	for c in deck:
		names.append(String((c as Dictionary).get("name", "")))
	return {"deck_size": deck.size(), "deck_names": ", ".join(names)}


## The producer makes the deck ([method CardDeck.chooses]): what it is told - at least twice the spread it
static func chosen_deck_line() -> String:
	return Rules.say("table/producer.chosen_deck", _box_vars())


static func _box_vars() -> Dictionary:
	return {"box_lo": int(BOX[0]), "box_hi": int(BOX[1])}


## How many cards a chosen deck holds for a spread of [param n]: `[least, most]`.
static func box_range(n: int) -> Array:
	var lo := maxi(int(BOX[0]), 2 * n)
	return [lo, maxi(lo, int(BOX[1]))]


## How an episode's cards are staged, for the producer: where they come from, where their text is, which
## way up they come, and how each position's card comes and lies - the registries' own words
## ([constant CardActions.SOURCES], [constant CardsLook.TEXTS], [constant CardsLook.REVERSALS],
## [constant CardPositions.COMES]).
static func staging_rule() -> String:
	return Rules.say("table/producer.staging", _staging_vars())


static func _staging_vars() -> Dictionary:
	var sources: Array = []
	for k in CardActions.SOURCES:
		# (a show that draws no cards is the draw's to say, never the staging's)
		if k == "none":
			continue
		sources.append({"key": k, "about": String((CardActions.SOURCES[k] as Dictionary)["about"])})
	var texts: Array = []
	for k in CardsLook.TEXTS:
		texts.append({"key": k, "about": String(CardsLook.TEXTS[k])})
	var reversals: Array = []
	for k in CardsLook.REVERSALS:
		reversals.append({"key": k, "about": String((CardsLook.REVERSALS[k] as Dictionary)["about"])})
	return {"sources": sources, "texts": texts, "reversals": reversals}


## The printed card, for the producer: what a deck's printer chooses beyond its painting - the frame's
## rules, the window's shape, the corners, an ornament round the edge, the booklet's page - each registry's
## own words ([constant CardsLook.FRAMES], [constant CardsLook.WINDOWS], [constant CardsLook.CORNERS],
## [constant CardsLook.ORNAMENTS], [constant CardsLook.PAGES]).
static func printed_card_rule() -> String:
	return Rules.say("table/producer.printed_card", _printed_vars())


static func _printed_vars() -> Dictionary:
	var printed: Array = []
	for reg in [["`frame.style`, the rules round the picture", CardsLook.FRAMES],
		["`frame.window`, the picture's shape", CardsLook.WINDOWS],
			["`frame.ornament`, printed round the card's edge", CardsLook.ORNAMENTS],
				["`page`, how the booklet's page is set", CardsLook.PAGES]]:
		var opts := PackedStringArray()
		for k in reg[1]:
			opts.append("\"%s\" (%s)" % [k, String((reg[1] as Dictionary)[k])])
		printed.append({"what": reg[0], "options": "; ".join(opts)})
	# A written CARD's own choices ([constant CardsLook.FRAMES] `written`), each with its words
	for reg in [["`frame.hand`, a written card's hand", SheetWriting.HANDS],
		["`frame.ruling`, a written card's stock", CardsLook.RULINGS]]:
		var opts := PackedStringArray()
		for k in reg[1]:
			var v: Variant = (reg[1] as Dictionary)[k]
			opts.append("\"%s\" (%s)" % [k, String((v as Dictionary)["about"]) if v is Dictionary else String(v)])
		printed.append({"what": reg[0], "options": "; ".join(opts)})
	var corners := PackedStringArray()
	for k in CardsLook.CORNERS:
		corners.append("\"%s\" (%s)" % [k, String((CardsLook.CORNERS[k] as Dictionary)["about"])])
	var sizes := PackedStringArray()
	for k in CardsLook.CARD_SIZES:
		sizes.append("\"%s\" (%s)" % [k, String((CardsLook.CARD_SIZES[k] as Dictionary)["about"])])
	return {"printed": printed, "corner_options": "; ".join(corners), "card_sizes": ", ".join(CardsLook.CARD_SIZES.keys()),
		"card_size_options": "; ".join(sizes), "hands": ", ".join(SheetWriting.HANDS.keys()),
			"rulings": ", ".join(CardsLook.RULINGS.keys())}


## About how many letters a line of a written card holds, as its designer is told it ([method CardFaces.written_layout]
## sets them as large as fits).
const WRITTEN_LETTERS := 40


## What the deck is, for a picture or a role: the kind the producer named from the brief ("tarot deck",
## "baseball card set"), or a plain "deck" for a look that names none.
static func deck_noun(look: Dictionary) -> String:
	var kind := _s(look.get("kind", ""))
	return kind if not kind.is_empty() else "deck"


## The brief as the agents are handed it, from the body of the show's document: the deck's list taken out ([method
## CardDeck.strip]), every `${MACRO:default}` read as its default ([TextNorm]), and every comment that is not a voice's mark taken
## out - a note to self is the author's, and a speaker cue, a hesitation and a delivery stay ([method
## TableProducer.voice_marks_only]). What the editor's palette promises of a brief ([ScriptMarks], "cards") is kept here.
static func brief(body: String) -> String:
	return TableProducer.voice_marks_only(TextNorm._expand_macros(CardDeck.strip(FixedTable.strip(body))))


## The heading of a brief's own hand: how every picture of a game is painted, word for word, in every episode ([method hand_of]).
const HAND := "^(#{1,6})\\s+(?i:the hand)\\s*$"


## The hand brief [param body] fixes for its pictures (the text under [constant HAND]), "" where it fixes none: a game's figures
## and pages are painted in it, in place of the hand each episode's plan chooses.
static func hand_of(body: String) -> String:
	var sec := Manuscript.section(body, HAND)
	if sec.is_empty():
		return ""
	return " ".join(PackedStringArray(sec["lines"])).strip_edges()


## The context every agent shares: which show, and its brief - the same words for every show.
static func show_context(title: String, brief: String) -> String:
	return Rules.say("table/show.context", {"title": title, "brief": brief.strip_edges()})


## The dice: numbers drawn from the seed that push an episode somewhere the show has not been.
## Numbers, not word lists - a place, a year, a hue, an hour - so the space they draw from is
## the whole world rather than a list someone typed.
static func dice(seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "tarot-dice"])
	var lat := snappedf(rng.randf_range(-55.0, 70.0), 0.1)
	var lon := snappedf(rng.randf_range(-180.0, 180.0), 0.1)
	return {
		"place": "%.1f°%s %.1f°%s" % [absf(lat), "N" if lat >= 0.0 else "S", absf(lon),
			"E" if lon >= 0.0 else "W"],
		"year": rng.randi_range(-2400, 2150),
		"hue": rng.randi_range(0, 359),
		"hour": rng.randi_range(0, 23),
		"direction": rng.randi_range(1, 12),
	}


## Which cards' paintings the reader may stop on in episode [param seed]'s reading of [param n]: one bool per
## card, in drawing order - a [constant REMARKS] share of them, seeded, and never most of them.
static func remarks(seed: int, n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "cards-remarks"])
	var count := clampi(roundi(float(n) * rng.randf_range(REMARKS.x, REMARKS.y)), 0, (n + 1) / 2)
	return _share(rng, range(n), count, n)


## Which cards the reader reads with the cards already down in episode [param seed]'s reading of
## [param n]: one bool per card, in drawing order - a [constant LINKS] share of cards 2..n, seeded, and
## at least one where there is a second card. The first card has nothing down to meet.
static func links(seed: int, n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "cards-links"])
	var count := clampi(roundi(float(n - 1) * rng.randf_range(LINKS.x, LINKS.y)), mini(1, maxi(n - 1, 0)), maxi(n - 1, 0))
	return _share(rng, range(1, maxi(n, 1)), count, n)


## [param count] of [param slots] (indices of [param n] cards), shuffled by [param rng]: one bool per card.
static func _share(rng: RandomNumberGenerator, slots: Array, count: int, n: int) -> Array:
	var order := slots.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = order[i]
		order[i] = order[j]
		order[j] = tmp
	var out: Array = []
	out.resize(n)
	out.fill(false)
	for i in mini(count, order.size()):
		out[int(order[i])] = true
	return out


## The registry keys a look may name, for the producer to choose from: the faces the card titles
## are set in and the frames round them. Passed in by the caller so this file names no asset.
## [param history] is the show's other episodes, newest first ([method TableEpisode.archive]).
## [param uploads_as] is the line the episode's title goes up in, [constant TITLE_MARK] where the title
## will stand ("Truthful Tarot: [episode_title]") - or "", and the producer is told of no line.
## How many cards are drawn, and whether any, are the producer's, from the brief: its spread's positions, at
## most [param spread_most] ([method TableProducer._land_plan]) - or, for a show that draws none, its beats, with
## no staging, deck or printing.
static func producer(title: String, brief: String, seed: int,
		faces: Dictionary, frames: Dictionary, history: Array, deck: Array = [], chooses := false,
		uploads_as := "", spread_most := TableProducer.SPREAD_MOST) -> Dictionary:
	var d := dice(seed)
	var past := PackedStringArray()
	for i in mini(history.size(), PAST_FULL + PAST_LINES):
		past.append(_past(_d(history[i])) if i < PAST_FULL else _past_line(_d(history[i])))
	var vars := {"seed": seed, "chooses": chooses, "spread_most": spread_most, "run": SolverTools.can_run(),
		"minutes_lo": _s(MINUTES.x), "minutes_hi": _s(MINUTES.y),
		"beats_most": TableProducer.BEATS_MOST, "habits": not past.is_empty(), "past": "\n".join(past),
			"uploads_as": uploads_as.strip_edges(),
		"place": String(d["place"]), "year": int(d["year"]), "hue": int(d["hue"]), "hour": int(d["hour"]),
			"direction": int(d["direction"]),
		"frame_styles": ", ".join(frames.keys()), "windows": ", ".join(CardsLook.WINDOWS.keys()),
			"corners": ", ".join(CardsLook.CORNERS.keys()),
		"ornaments": ", ".join(CardsLook.ORNAMENTS.keys()), "pages": ", ".join(CardsLook.PAGES.keys()),
			"faces": ", ".join(faces.keys())}
	for part in [_deck_vars(deck), _box_vars(), _staging_vars(), _printed_vars()]:
		vars.merge(part, true)
	return {"system": show_context(title, brief), "prompt": Rules.say("table/producer.prompt", vars), "dice": d}


## The deck's creator, for one card: its illustration and its booklet entry. [param history] is
## the show's other episodes ([method TableEpisode.archive]), for how their decks pictured it.
static func designer(title: String, brief: String, look: Dictionary, card: Dictionary,
		reversals: bool, history: Array = [], text := "booklet", siblings: Array = []) -> Dictionary:
	var group := String(card.get("group", ""))
	var on_back := text == "back"
	# A written card writes its face ([constant CardsLook.FRAMES] `written`), in place of an entry printed under a picture
	var written := CardsLook.written(look)
	var on_front := text == "front" and not written
	var ledger := String(look.get("page", "")) == "ledger"
	var vars := {"deck_noun": deck_noun(look), "deck_name": String(look.get("deck_name", "")),
		"deck_style": String(look.get("deck_style", "")),
		"palette": ", ".join(PackedStringArray(look.get("palette", []))), "name": String(card.get("name", "")), "group": group,
		"meaning": String(card.get("meaning", "")).strip_edges(), "on_back": on_back, "on_front": on_front,
		"in_booklet": not on_back and not on_front and not written, "ledger": ledger, "ledger_booklet": ledger and not on_back
			and not on_front and not written,
		"plain_booklet": not ledger and not on_back and not on_front and not written, "reversals": reversals and not written,
		"written": written, "lines_most": TableProducer.WRITING_MOST, "line_letters": WRITTEN_LETTERS,
		"before": "\n".join(_pictured_before(history, String(card.get("name", ""))))}
	# The cards designed before it in this draw, their pictures only, each cut short - none, for a card with no picture
	var sib: Array = []
	for c in siblings if not written else []:
		sib.append({"k": int((c as Dictionary).get("k", 0)), "name": String((c as Dictionary).get("name", "")),
			"art": clip(String((c as Dictionary).get("art", "")), 60)})
	vars["siblings"] = sib
	return {"system": show_context(title, brief), "prompt": Rules.say("table/designer.prompt", vars)}


## The set dresser: sets the reader's table before the camera rolls - every thing that stands on it, described in parts exactly
## enough to be built ([Props]), and where it stands. It knows the episode's plan and look, and no card. [param headroom] is how
## tall a thing can stand in each zone and be seen whole (centimeters, [method CardsLook.headroom]); [param seen] are the things
## earlier episodes' tables held; [param cloth] says the cloth's picture goes with the prompt. [param looks] > 0: the set dresser
## works with tools and sees what it builds ([SetDresserTools], that many pictures) - it hands the table in with a tool instead of
## replying with it. [param airs]: earlier episodes' effects, to vary from. [param byline]: the show's, under its name at the
## opening ([method title_rule]). [param tables]: earlier episodes' tables themselves ([method Tables.summary]), to build
## otherwise. [param lights]: earlier episodes' light ([method Lights.summary]); [param room] says the room's painting goes with
## the prompt. [param jumps]: a card leaps out of this episode's shuffle ([method TableProducer.jumps]) - without one, a burst has
## no `jumper` moment to mark, and is not offered it.
static func set_dresser(title: String, brief: String, plan: Dictionary, seed: int, headroom: Dictionary,
		seen: Array, cloth: bool, looks := 0, airs: Array = [], byline := "", tables: Array = [], lights: Array = [],
		room := false, jumps := true) -> Dictionary:
	var look: Dictionary = plan.get("look", {}) if plan.get("look") is Dictionary else {}
	var light: Dictionary = look.get("light", {}) if look.get("light") is Dictionary else {}
	var candles := clampi(int(look.get("candles", 1)), 0, CardsLook.MAX_CANDLES)
	var size := table_size(seed)
	var zones: Array = []
	for z in CardsLook.ZONES:
		zones.append({"zone": z, "about": String((CardsLook.ZONES[z] as Dictionary)["about"]), "cm": int(headroom.get(z, 12))})
	var moments := CardsLook.MOMENTS.duplicate()
	if not jumps:
		moments.erase("jumper")
	# A show that draws no cards has none of a card's moments for a burst to mark: its bursts are the work's own
	var bare := CardsLook.cardless(plan)
	if bare:
		moments = {}
	var vars := {
		"seed": seed, "episode_title": String(plan.get("episode_title", "")), "audience": String(plan.get("audience", "")),
		"topic": String(plan.get("topic", "")), "premise": String(plan.get("premise", "")),
		"deck_name": String(look.get("deck_name", "")), "deck_style": String(look.get("deck_style", "")),
		"palette": ", ".join(PackedStringArray(look.get("palette", []))), "surface": String(look.get("surface", "")),
		"setting": String(look.get("setting", "")), "light_kind": String(light.get("kind", "candlelight")),
		"cloth": cloth, "room": room, "jumps": jumps and not bare, "by_hand": not jumps and not bare, "cardless": bare,
		"tools": looks > 0, "looks": looks,
		"box": String(CardsLook.staging_of(plan)["source"]) == "box",
		# The cards the producer put in its box, where the work is made of what one of them brings (a recipe box): the
		# table is set before any comes up, so it stands what they call for - every one of them listed, none drawn
		"box_cards": _box_cards(plan) if not TableEpisode.work_of(plan).is_empty() else [],
		# the deck's own card, as big as it is printed - a recipe card is no tarot card
		"card_w": snappedf(CardsLook.card_size(CardsLook.sanitize_look(look)).x * 100.0, 0.1),
		"card_h": snappedf(CardsLook.card_size(CardsLook.sanitize_look(look)).y * 100.0, 0.1),
		"candles": candles, "one_candle": candles == 1, "lo": size.x, "hi": size.y, "zones": zones,
		"most": CardsLook.MAX_THINGS - candles, "stack": CardsLook.STACK_MOST,
		"max_parts": Props.MAX_PARTS, "check": Rules.say("table/set_dresser.check"), "ornaments": OrnamentLibrary.listing(),
			"textures": OrnamentLibrary.listing(OrnamentLibrary.TEXTURE),
		"tables": Tables.describe(), "props": Props.describe(), "air": Effects.describe(air_regions(), moments),
		"lights": Lights.describe(), "sounds": Soundscape.describe(), "rides": Rides.describe(),
		"title": title.strip_edges(), "byline": byline.strip_edges(),
		"seen": ", ".join(PackedStringArray(seen)), "airs": ", ".join(PackedStringArray(airs)),
		"assembly": plan.get("assembly") == true, "assembly_stock": Assembly.describe_stock(),
			"model_words": String(plan.get("model_words", "")),
		"painted": String(plan.get("painted", "")), "fixed": String(plan.get("fixed_things", "")),
			"to_place": String(plan.get("fixed_to_place", "")),
		"game": CardsLook.game_of(plan), "game_top_x": roundi(GameBoard.TOP_LEAST.x), "game_top_z": roundi(GameBoard.TOP_LEAST.y),
		"game_keep_x": roundi(GameBoard.MAP_MOST.x * 100.0), "game_keep_z": roundi(GameBoard.MAP_MOST.y * 100.0),
			"game_mid_z": roundi((GameBoard.MIDDLE.y - Tables.ORIGIN.y) * 100.0),
	}
	vars.merge(_box_size(String(CardsLook.staging_of(plan)["box_style"]) == "shoebox",
		String(CardsLook.staging_of(plan)["contents"]), plan.get("look", {}) if plan.get("look") is Dictionary else {}))
	# earlier episodes' tables and lights, each cut short
	var earlier_tables: Array = []
	for t in tables:
		earlier_tables.append(clip(String(t), 60))
	var earlier_lights: Array = []
	for l in lights:
		earlier_lights.append(clip(String(l), 50))
	vars["earlier_tables"] = earlier_tables
	vars["earlier_lights"] = earlier_lights
	# The work the plan has done at the table (next/table_work.md), beat by beat - no card named: none is drawn
	vars["work"] = work_lines(plan)
	return {"system": show_context(title, brief), "prompt": Rules.say("table/set_dresser.prompt", vars)}


## The plan's work beat by beat, as an agent is told it: `[{beat, when, what}]` - the intro's, each position's
## (by its place, never a card's name - or, in a show that draws none, by the beat's own name) and the close's,
## in the reading's order ([method TableEpisode.work_of]).
static func work_lines(plan: Dictionary) -> Array:
	var works := TableEpisode.work_of(plan)
	var out: Array = []
	if works.has("intro"):
		out.append({"beat": "intro", "when": "while the intro is said", "what": String(works["intro"])})
	var keys: Array = works.keys().filter(func(k: Variant) -> bool: return String(k).is_valid_int())
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	var bare := CardsLook.cardless(plan)
	var pos: Array = ((plan.get("spread", {}) as Dictionary).get("positions", [])) as Array if plan.get("spread") is Dictionary \
		else []
	for k in keys:
		var name := String((pos[int(k) - 1] as Dictionary).get("name", "")) if bare and int(k) - 1 < pos.size() \
			and pos[int(k) - 1] is Dictionary else ""
		out.append({"beat": String(k), "what": String(works[k]),
			"when": ("during beat %s%s" % [String(k), (", \"%s\"" % name) if not name.is_empty() else ""])
			if bare else "after card %s is shown" % String(k)})
	if works.has("close"):
		out.append({"beat": "close", "when": "during the close", "what": String(works["close"])})
	return out


## How long a word takes a voice to say, seconds - the pace measured on real exports for Proof's lessons: the
## words a passage needs to cover its work.
const SAID_WORD := 0.52
## The most characters of the runs of code a later role is shown whole ([method runs_text]); past it, a line each.
const RUNS_SHOWN := 40000
## A game's session at its longest (minutes), and how many words its opening and its close each run to, where its plan gives no
## `minutes` of its own ([method game_words]).
const GAME_MINUTES := 40
const GAME_END_WORDS := Vector2i(350, 700)
## A game whose plan gives its `minutes` (the brief's length): the share of that time that is talk - the rest is dice in the air,
## figures walking and a beat of nobody saying anything - and how it is shared: the opening's and the close's, the stretches the
## rest. The fewest words any stretch runs to.
const GAME_TALK := 0.85
const GAME_INTRO_SHARE := 0.1
const GAME_CLOSE_SHARE := 0.1
const GAME_WORDS_LEAST := 40
## The longest and shortest a page of a game's book may be held, by the plan's `picture_seconds` ([method picture_words]).
const PICTURE_SECONDS := Vector2(3.0, 120.0)
## The fewest words a passage over work runs to, however quiet the show: it still has to say something. And the most of the work
## that may pass in silence.
const QUIET_WORDS_LEAST := 15
const QUIET_OPENING_WORDS := 150.0
const QUIET_MOST := 0.85


## How much of the work passes with nobody talking, 0 to [constant QUIET_MOST]: the plan's `quiet`, the producer's from the brief.
static func quiet_of(plan: Dictionary) -> float:
	var q: Variant = plan.get("quiet", 0.0)
	return clampf(float(q), 0.0, QUIET_MOST) if q is float or q is int else 0.0


## A plan's finite, positive runtime range, or the default. A game's length belongs to its session rules.
static func minutes_of(plan: Dictionary) -> Vector2:
	var raw: Variant = plan.get("minutes")
	if raw is Array and raw.size() == 2 and (raw[0] is float or raw[0] is int) and (raw[1] is float or raw[1] is int):
		var span := Vector2(float(raw[0]), float(raw[1]))
		if span.is_finite() and span.x > 0.0 and span.y >= span.x:
			return span
	return MINUTES


## The episode's spoken-word budget, shared across its passages at this voice's pace. Openings, closes and short card
## comments keep their size; the story passages share the remaining time. Work gets its own story passage after its card.
## Plans without `minutes` keep their passage sizes until replanned. Quiet time counts toward the runtime, not the word count.
static func passage_words(plan: Dictionary, said_word := SAID_WORD) -> Dictionary:
	if not plan.has("minutes") or plan.get("game") == true:
		return {}
	var fixed := {"intro": Vector2i(WORDS["intro"][0], WORDS["intro"][1]),
		"close": Vector2i(WORDS["close"][0], WORDS["close"][1])}
	var stories := PackedStringArray()
	var quiet_stories := PackedStringArray()
	var bare := CardsLook.cardless(plan)
	var staging := CardsLook.staging_of(plan)
	var positions: Array = _d(plan.get("spread")).get("positions", [])
	for i in positions.size():
		var p := _d(positions[i])
		var key := str(i + 1)
		var comment := _s(p.get("comment", ""))
		var work := not bare and not _s(p.get("work", "")).is_empty()
		if bare:
			stories.append(key)
			if not _s(p.get("work", "")).is_empty():
				quiet_stories.append(key)
		elif comment == "none":
			fixed[key] = Vector2i.ZERO
		elif comment == "aside":
			fixed[key] = Vector2i(45, 75)
		elif comment == "brief" or (String(staging["source"]) == "box" and TableProducer.passed(p, positions)):
			fixed[key] = Vector2i(15, 40)
		elif comment.is_empty() and String(staging["pace"]) in ["quick", "mixed"]:
			fixed[key] = Vector2i(90, 140) if String(staging["pace"]) == "mixed" and (i + 1) % 3 == 0 else Vector2i(35, 75)
		elif work:
			fixed[key] = Vector2i(WORDS["card"][0], WORDS["card"][1])
		else:
			stories.append(key)
		if work:
			stories.append("work:" + key)
			quiet_stories.append("work:" + key)
	# A show made only of brief looks still needs room to tell its story.
	if stories.is_empty():
		fixed.erase("close")
		stories.append("close")
	var total := Vector2.ZERO
	for span: Vector2i in fixed.values():
		total += Vector2(span)
	var target := minutes_of(plan) * (60.0 / maxf(said_word, 0.01))
	var scale := minf(1.0, target.x / maxf(total.x + 30.0 * stories.size(), 1.0))
	var used := Vector2.ZERO
	for key in fixed:
		var span := Vector2(fixed[key]) * scale
		fixed[key] = Vector2i(roundi(span.x), roundi(span.y))
		used += Vector2(fixed[key])
	var share := (target - used) / float(stories.size())
	for key in stories:
		var talk := share * (1.0 - quiet_of(plan)) if key in quiet_stories else share
		fixed[key] = Vector2i(maxi(1, roundi(talk.x)), maxi(1, roundi(maxf(talk.x, talk.y))))
	return fixed


## The puppeteer, blocking the episode's work on its set table ([PuppeteerTools]): the plan's work, the cards
## [param drawn] as they came (the work is made of them), the table's working parts in words ([param parts],
## [method Work.parts_report]), the laws, and - with [param looks] - its tools.
static func puppeteer(title: String, brief: String, plan: Dictionary, seed: int, drawn: Array, parts: String,
	looks := 0) -> Dictionary:
	# (a show that draws no cards has no `cards`: its work is made of what stands on the table)
	var cards: Array = []
	for i in drawn.size():
		var c: Dictionary = drawn[i]
		# a written card's writing, in full: its work is what it says (a recipe's steps, in its order)
		var w: Dictionary = c.get("writing", {}) if c.get("writing") is Dictionary else {}
		cards.append({"n": i + 1, "name": String(c.get("name", "")), "meaning": String(c.get("meaning", "")).strip_edges(),
			"writing": " / ".join(DataPath.strings(w.get("lines", [])))})
	var vars := {"seed": seed, "episode_title": String(plan.get("episode_title", "")), "premise": String(plan.get("premise", "")),
		"sheets": parts.contains("sheet"),
		"work": work_lines(plan), "cards": cards, "parts": parts if not parts.strip_edges().is_empty()
			else "(nothing on the table works yet)",
		"laws": Motions.describe_laws(), "bursts": ", ".join(PackedStringArray(Effects.BURSTS.keys())),
		"tools": looks > 0, "looks": looks, "cardless": CardsLook.cardless(plan), "beats": CardsLook.beats(plan),
		"assembly": plan.get("assembly") == true, "assembly_steps": Assembly.describe(plan.has("model_words")),
			"model_words": String(plan.get("model_words", "")), "designed": plan.has("model_words"),
		"painted_design": String(plan.get("painted_design", ""))}
	vars.merge(worked_vars(plan.get("worked", {}) if plan.get("worked") is Dictionary else {}))
	return {"system": show_context(title, brief), "prompt": Rules.say("table/puppeteer.prompt", vars)}


## The solver, working the problem the plan fixed ([SolverTools]): the problem, how it is checked, and its tools - [param run],
## code can run here.
static func solver(title: String, brief: String, plan: Dictionary, problem: Dictionary, run := false) -> Dictionary:
	return {"system": Rules.say("table/solver.system", {}) + "\n\n" + show_context(title, brief),
		"prompt": Rules.say("table/solver.prompt", {
			"episode_title": String(plan.get("episode_title", "")), "premise": String(plan.get("premise", "")),
			"statement": str(problem.get("statement", "")), "latex": str(problem.get("latex", "")),
			"lean": str(problem.get("lean", "")), "proof": SolverTools.kind_of(problem) == "proof", "run": run,
			"computation": str(problem.get("computation", "")),
			"forbidden": ", ".join(PackedStringArray(problem.get("forbidden", [])))})}


## What the work came to, as the roles after the solver are told it (table/solver.worked): [param worked] is the plan's `worked`
## ([method TableProducer._plan]) - `{problem, solve, notebook, proof, runs, data}` - or `{}` where the plan fixed no problem or
## it is not worked yet, when `worked` is false and nothing else is said.
static func worked_vars(worked: Dictionary) -> Dictionary:
	var problem: Dictionary = worked.get("problem", {}) if worked.get("problem") is Dictionary else {}
	if problem.is_empty() or not (worked.get("solve") is Dictionary):
		return {"worked": false, "data_kept": false}
	var solve: Dictionary = worked["solve"]
	var is_proof := SolverTools.kind_of(problem) == "proof"
	var notebook := String(worked.get("notebook", "")).strip_edges()
	var lean := String(worked.get("proof", "")).strip_edges()
	var runs: Array = worked.get("runs", []) if worked.get("runs") is Array else []
	var data: Dictionary = worked.get("data", {}) if worked.get("data") is Dictionary else {}
	return {"worked": true, "statement": str(problem.get("statement", "")), "latex": str(problem.get("latex", "")),
		"history": str(problem.get("history", "")), "computation": str(problem.get("computation", "")),
		"notebook": notebook if not notebook.is_empty() else "(the solver left no notes)",
		"lean": lean if not lean.is_empty() else "(no Lean file)",
		"proof": is_proof, "verified": is_proof and bool(solve.get("verified", false)),
		"computed": not is_proof and bool(solve.get("computed", false)), "result": str(solve.get("result", "")),
		"runs_made": not runs.is_empty(),
			"runs": runs_text(runs, solve.get("evidence", []) if solve.get("evidence") is Array else []),
		"data_kept": not data.is_empty(), "data": data_text(data)}


## The runs as a later role reads them: the ones the result names ([param evidence]) first, then the others that ran to their end,
## each with its code and what it printed, while [constant RUNS_SHOWN] lasts; every other run a line. "" for none.
static func runs_text(runs: Array, evidence: Array) -> String:
	var named: Array = []
	for v in evidence:
		named.append(int(v))
	var order: Array = []
	for r in runs:
		if r is Dictionary and named.has(int((r as Dictionary).get("n", 0))):
			order.append(r)
	for r in runs:
		if r is Dictionary and not order.has(r):
			order.append(r)
	var full := PackedStringArray()
	var short := PackedStringArray()
	var used := 0
	for r in order:
		var d: Dictionary = r
		var ran := int(d.get("exit", -1)) == 0 and not bool(d.get("timed_out", false))
		var out := str(d.get("stdout", "")).strip_edges()
		var block := "Run %d%s:\n```python\n%s\n```\nIt printed:\n%s" % [int(d.get("n", 0)),
			" (the result names it)" if named.has(int(d.get("n", 0))) else "", str(d.get("code", "")).strip_edges(),
			out if not out.is_empty() else "(nothing)"]
		if ran and used + block.length() <= RUNS_SHOWN:
			full.append(block)
			used += block.length()
			continue
		var last := out.get_slice("\n", out.count("\n")) if not out.is_empty() else ""
		var why := str(d.get("error", "")) if not str(d.get("error", "")).is_empty() else \
			("exit %d" % int(d.get("exit", -1)) if not ran else "")
		short.append("- run %d: %s%s" % [int(d.get("n", 0)), ("did not finish (%s)" % why) if not ran else "ran",
			(", last printed: " + last.substr(0, 200)) if not last.is_empty() else ""])
	var text := "\n\n".join(full)
	if not short.is_empty():
		text += ("\n\n" if not text.is_empty() else "") + "Other runs:\n" + "\n".join(short)
	return text


## The series the runs kept, as a later role reads them: a line per series - its name, its size and range, what it is, and the run
## that kept it. "" for none.
static func data_text(data: Dictionary) -> String:
	var lines := PackedStringArray()
	var names := data.keys()
	names.sort()
	for k in names:
		var d: Dictionary = data[k] if data[k] is Dictionary else {}
		var about := str(d.get("about", "")).strip_edges()
		lines.append("- %s: %s%s (run %d)" % [k, SolverTools.series_summary(d.get("points", [])),
			(" - " + about) if not about.is_empty() else "", int(d.get("run", 0))])
	return "\n".join(lines)


## What an act writes on a page, as the reader is told it so the words are said as they are written: each `write`'s words or
## formula, and "a drawing" for a drawing - "" for an act that writes nothing.
static func writes_of(act: Dictionary) -> String:
	var out := PackedStringArray()
	for t in (act.get("tracks", []) if act.get("tracks") is Array else []):
		if not (t is Dictionary) or String((t as Dictionary).get("law", "")) != "write":
			continue
		var d: Dictionary = t
		if not String(d.get("strike", "")).strip_edges().is_empty():
			out.append("a line through what `%s` wrote - it is crossed out" % String(d["strike"]).strip_edges())
		elif not String(d.get("draw", "")).strip_edges().is_empty():
			out.append("a drawing (say what each part of it is as it is drawn)")
		elif not String(d.get("tex", "")).strip_edges().is_empty():
			out.append("the formula %s" % String(d["tex"]).strip_edges())
		elif not String(d.get("text", "")).strip_edges().is_empty():
			out.append("\"%s\"" % String(d["text"]).strip_edges().replace("\n", " / "))
	return "; ".join(out)


## The modeler, designing what this episode builds ([AssemblyModel], [ModelTools]): what the plan says it is, what earlier
## episodes built, how it is written, and - with [param looks] - its tools.
static func modeler(title: String, brief: String, plan: Dictionary, seed: int, earlier: Array, looks := 0) -> Dictionary:
	var vars := {"seed": seed, "episode_title": String(plan.get("episode_title", "")), "premise": String(plan.get("premise", "")),
		"build": String(plan.get("build", "")),
		"language": AssemblyModel.describe(), "earlier": ", ".join(PackedStringArray(earlier)),
			"has_earlier": not earlier.is_empty(), "tools": looks > 0, "looks": looks,
		"lo": AssemblyModel.PARTS_AIM.x, "hi": AssemblyModel.PARTS_AIM.y}
	# ...how tall this episode's lens sees, at a plate in the middle of the picture: what is cut off by the frame is no model
	var lay := CardsLook.layout_of(seed)
	var seen := CardsLook.headroom_at(lay["camera"], float(lay["fov"]), CardsThings.base_center_under({}, lay["camera"]))
	vars["tall_cm"] = roundi(minf(seen, float(AssemblyModel.TALL_MOST) * Assembly.PLATE) * 100.0)
	vars["tall_levels"] = int(minf(seen, float(AssemblyModel.TALL_MOST) * Assembly.PLATE) / Assembly.PLATE)
	return {"system": show_context(title, brief), "prompt": Rules.say("table/modeler.prompt", vars)}


## The decorator designs what is painted at the table ([DecoratorTools], [Skins]; next/painted_surface.md): told the plan's words
## for it, each surface the table has to paint, the language a design is written in, and what earlier episodes painted.
static func decorator(title: String, brief: String, plan: Dictionary, seed: int, surfaces: Array, earlier: Array, looks := 0,
		palette: Array = []) -> Dictionary:
	var vars := {"seed": seed, "episode_title": String(plan.get("episode_title", "")), "premise": String(plan.get("premise", "")),
		"painted": String(plan.get("painted", "")), "language": Skins.describe(),
			"earlier": "; ".join(PackedStringArray(earlier)),
		"has_earlier": not earlier.is_empty(), "tools": looks > 0, "looks": looks,
		"surfaces": surfaces.map(func(s: Dictionary) -> Dictionary: return {"told": Skins.told(s)}),
		# ...the face painted first, to copy: its colors, most of it first
		"copies": not palette.is_empty(), "px": int(Skins.FACE_PX),
		"palette": palette.map(func(c: Dictionary) -> Dictionary: return {"hex": String(c["hex"]), "percent": maxi(roundi(float(c["share"]) * 100.0), 1)})}
	return {"system": show_context(title, brief), "prompt": Rules.say("table/decorator.prompt", vars)}


## The painter at the table ([PainterTools]): the picture painted first painted again with the table's tools, an operation at a
## time, told the episode's [param beats] (`[{key, name, work}]`), the [param seconds] its painting has and its [param looks].
static func painting(title: String, brief: String, plan: Dictionary, beats: Array, seconds: float, looks: int) -> Dictionary:
	var vars := {"episode_title": String(plan.get("episode_title", "")), "premise": String(plan.get("premise", "")),
		"painted": String(plan.get("painted", "")), "seconds": roundi(seconds), "looks": looks, "tools": looks > 0,
		"beats": beats.map(func(b: Dictionary) -> Dictionary: return {"key": String(b["key"]), "name": String(b["name"]),
			"work": String(b["work"]) if not String(b["work"]).is_empty() else "-"})}
	return {"system": show_context(title, brief), "prompt": Rules.say("table/painting.prompt", vars)}


## The deliveries a reader or the game master may write, as the note's Voice card has them where the plan carries them
## (`deliveries_told`), else the bank's ([method DeliveryBank.listed]).
static func told_deliveries(plan: Dictionary) -> String:
	var told := String(plan.get("deliveries_told", ""))
	return told if not told.is_empty() else DeliveryBank.listed()


## The game master's preparation (next/tabletop.md): tonight's world and every player's sheet, made alone, secret from everyone
## else at the table.
static func game_prep(title: String, brief: String, plan: Dictionary, people: PackedStringArray, past: Array) -> Dictionary:
	var vars := _game_vars(title, plan, people)
	var earlier := PackedStringArray()
	for e in past:
		var d: Dictionary = e if e is Dictionary else {}
		var line := String(d.get("episode_title", d.get("title", "")))
		if not line.is_empty():
			earlier.append(line)
	vars.merge({"premise": String(plan.get("premise", "")), "has_past": not earlier.is_empty(), "past": "; ".join(earlier),
		"submit_format": Rules.say("table/game_master.prep_format",
			{"materials": " | ".join(PackedStringArray(Dice.MATERIALS.keys())), "gm": String(vars["gm"])})})
	return {"system": show_context(title, brief), "prompt": Rules.say("table/game_master.prep", vars)}


## One stretch of the game, as its master is told it: everything said so far, its own preparation and the table as it stands.
## [param step] is "intro", "close" or a number. [param diorama]: the model's board it is played on ([GameDiorama]), or {} for
## maps laid as it goes. [param tall]: its pages are painted for a portrait show ([method TableEpisode.tall]), so each is told as
## one subject seen close.
static func game_master(title: String, brief: String, plan: Dictionary, people: PackedStringArray, step: String, n: int,
	prep: Dictionary, ledger: GameLedger, before: String, aim: Vector2i, diorama := {}, tall := false) -> Dictionary:
	var vars := _game_vars(title, plan, people)
	vars["tall"] = tall
	vars.merge({"model": not diorama.is_empty(), "board_told": GameDiorama.told(diorama) if not diorama.is_empty() else ""})
	vars.merge({"prep": JSON.stringify(prep, "  "), "state": ledger.describe(), "said": not before.is_empty(), "before": before,
		"intro": step == "intro", "close": step == "close", "scene": step != "intro" and step != "close", "k": step, "n": n,
		"lo": aim.x, "hi": aim.y, "minutes": _said_minutes(aim), "hidden": true,
		"paced": plan.has("picture_seconds") and picture_words(plan) != GameTools.PICTURE_EVERY,
		"picture_seconds": roundi(float(picture_words(plan)) * SAID_WORD),
		"previously": String(plan.get("previously", "")).strip_edges(), "deliveries": told_deliveries(plan)})
	return {"system": show_context(title, brief), "prompt": Rules.say("table/game_master.prompt", vars)}


## How long [param aim]'s words take to say, in minutes, as a stretch is told it: a stretch under a minute and a half is told in
## halves of one, so a short show's opening is not told it lasts no time at all.
static func _said_minutes(aim: Vector2i) -> String:
	var m := float(aim.y + aim.x) * 0.5 * SAID_WORD / 60.0
	return str(roundi(m)) if m >= 1.5 else String.num(maxf(snappedf(m, 0.5), 0.5), 1)


## The model maker, modeling the land of tonight's game ([DioramaTools] `land`): the preparation's world, places and land.
static func diorama(title: String, brief: String, plan: Dictionary, prep: Dictionary) -> Dictionary:
	var world := PackedStringArray()
	for k in ["world", "land", "starts"]:
		if not String(prep.get(k, "")).strip_edges().is_empty():
			world.append("%s: %s" % [k.capitalize(), String(prep[k])])
	for p in (prep.get("places", []) if prep.get("places") is Array else []):
		if p is Dictionary:
			world.append("- %s: %s" % [String((p as Dictionary).get("name", "")), String((p as Dictionary).get("what", ""))])
	var vars := _game_vars(title, plan, PackedStringArray())
	vars.merge({"world": "\n".join(world), "board": GameDiorama.describe(), "shapes": Props.describe()})
	return {"system": show_context(title, brief), "prompt": Rules.say("table/diorama.land", vars)}


## The model maker, modeling the night's figures ([DioramaTools] `figures`): each as it was described when it was set down, and
## those modeled on earlier nights.
static func miniatures(title: String, brief: String, plan: Dictionary, figures: Array, kept: Array) -> Dictionary:
	var lines := PackedStringArray()
	for f in figures:
		var d: Dictionary = f
		lines.append("- %s: %s%s"
			% [String(d["name"]), String(d.get("looks", "")), (" (played by %s)" % String(d["owner"]))
			if not String(d.get("owner", "")).is_empty() else ""])
	var vars := _game_vars(title, plan, PackedStringArray())
	vars.merge({"figures": "\n".join(lines), "has_kept": not kept.is_empty(), "kept": ", ".join(PackedStringArray(kept)),
		"shapes": Props.describe(),
		"tall": str(DioramaTools.FIGURE_TALL), "most": str(DioramaTools.FIGURE_MOST)})
	return {"system": show_context(title, brief), "prompt": Rules.say("table/diorama.figures", vars)}


## A player, asked ([GameTools]): only who they are playing (the preparation's line for them, and their sheet), their want, what
## was said aloud and what they were just asked.
static func game_player(title: String, brief: String, plan: Dictionary, who: String, people: PackedStringArray, sheet: Dictionary,
	want: String, heard_so_far: String, asked: Array, question: String, character := "") -> Dictionary:
	var others := PackedStringArray()
	for p in people.slice(1):
		if p != who:
			others.append(p)
	var fields := PackedStringArray()
	for k in sheet:
		fields.append("%s: %s" % [k, GameLedger._plain(sheet[k])])
	var vars := {"name": who, "gm": people[0] if not people.is_empty() else "", "others": ", ".join(others),
		"sheet": "\n".join(fields),
		"has_character": not character.strip_edges().is_empty(), "character": character.strip_edges(),
		"has_want": not want.is_empty(), "want": want, "heard_any": not heard_so_far.is_empty(), "heard": heard_so_far,
		"asked_any": not asked.is_empty(), "asked": asked, "question": question, "table_note": String(plan.get("table_note", ""))}
	return {"system": show_context(title, brief), "prompt": Rules.say("table/game_player.prompt", vars)}


## How many words a stretch of the session runs to: an opening and a close are shorter than the night's middle, and a night is as
## long as its parts make it. Where the [param plan] gives `minutes` (the producer's, from the brief: a short show is short), the
## night's talk is shared out of it - the opening [constant GAME_INTRO_SHARE] of it, the close [constant GAME_CLOSE_SHARE], each
## of at most [param scenes] stretches an even share of the rest - and never past what a plan with none is given. A plan with
## none: [constant GAME_MINUTES] at most, the opening and close [constant GAME_END_WORDS].
static func game_words(step: String, scenes: int, plan := {}) -> Vector2i:
	var end := step == "intro" or step == "close"
	var share := roundi(float(GAME_MINUTES) * 60.0 / SAID_WORD / float(maxi(scenes, 1)))
	var most := GAME_END_WORDS if end else Vector2i(roundi(float(share) * 0.6), share)
	var raw: Variant = plan.get("minutes")
	if not (raw is Array and (raw as Array).size() == 2):
		return most
	var span := minutes_of(plan)
	var words := span * 60.0 / SAID_WORD * GAME_TALK
	var part := GAME_INTRO_SHARE if step == "intro" \
		else (GAME_CLOSE_SHARE if step == "close" else (1.0 - GAME_INTRO_SHARE - GAME_CLOSE_SHARE) / float(maxi(scenes, 1)))
	var hi := clampi(roundi(words.y * part), GAME_WORDS_LEAST, most.y)
	var lo := clampi(roundi(words.x * part), mini(GAME_WORDS_LEAST, hi), hi)
	return Vector2i(lo, hi)


## The most words a page of a game's book is held over before the game master is told to show the next ([GameTools]): the plan's
## `picture_seconds` (the producer's, from the brief), at a voice's pace, else [constant GameTools.PICTURE_EVERY].
static func picture_words(plan: Dictionary) -> int:
	var raw: Variant = plan.get("picture_seconds")
	if not (raw is float or raw is int) or not is_finite(float(raw)) or float(raw) <= 0.0:
		return GameTools.PICTURE_EVERY
	return maxi(roundi(clampf(float(raw), PICTURE_SECONDS.x, PICTURE_SECONDS.y) / SAID_WORD), 4)


## What a game's session asked to have painted: a map seen from straight above, a figure on the card it stands on, or a picture
## handed across a table. [param refs]: whether references go with it (a page's earlier pages and figures). A page's [param
## attached] are its references in the order they go, each told what it is for ([method TableProducer._page_refs]); [param story],
## what is said round it ([method TableProducer.page_story]), context the painter is told is not to be painted. [param tall]: a
## page painted for a portrait show, 2:3 and composed for a phone held upright ([method TableEpisode.tall]).
static func game_image(look: Dictionary, kind: String, thing: Dictionary, target: String, refs := false, attached: Array = [],
	story := {}, tall := false) -> String:
	var vars := _look_vars(look, target)
	vars["tall"] = tall
	var shows: Array = thing.get("shows", []) if thing.get("shows") is Array else []
	vars.merge({"name": String(thing.get("name", "")), "looks": String(thing.get("looks", "")),
		"art": String(look.get("art", "")), "own_hand": bool(look.get("own_hand", false)),
		"has_shows": not shows.is_empty(), "shows": ", ".join(PackedStringArray(shows)), "refs": refs,
		"attached": attached, "has_attached": not attached.is_empty(), "attached_n": attached.size(),
		"story_before": String(story.get("before", "")), "story_over": String(story.get("over", "")),
		"has_story": not String(story.get("before", "")).is_empty() or not String(story.get("over", "")).is_empty()}, true)
	return Rules.say("table/painter.game_%s" % kind, vars)


## What the painter is told for a sticker book's picture (next/tabletop.md, rules/table/painter.yaml `game_set`, `game_model`,
## `game_pose`, `game_thing`, `game_angle`): [param kind] one of those words, [param entry] its entry in the session (a set or
## thing `{name, looks}`, a character `{name, looks, height}`), [param who] the character a pose is of or the set an angle is of,
## [param pose] a pose's key or an angle's ([StickerPoses]), [param model] whether the character's model drawing (or the set's
## first painting) goes with it.
static func sticker_image(look: Dictionary, kind: String, entry: Dictionary, target: String, who := {}, pose := "",
	model := false) -> String:
	var vars := _look_vars(look, target)
	var of: Dictionary = who if kind in ["pose", "angle"] else entry
	vars["angle"] = String(Registry.field(StickerPoses.ANGLES, pose, "ask", "")) if kind == "angle" else ""
	vars.merge({"name": String(of.get("name", "")), "looks": String(of.get("looks", "")),
		"height": str(roundi(float(of.get("height", 170.0)))),
		"art": String(look.get("art", "")), "own_hand": bool(look.get("own_hand", false)), "pose": StickerPoses.ask(pose),
		"close": StickerPoses.close(pose), "same": StickerPoses.same(pose), "has_model": model}, true)
	return Rules.say("table/painter.game_%s" % kind, vars)


static func _game_vars(title: String, plan: Dictionary, people: PackedStringArray) -> Dictionary:
	return {"show_title": title.strip_edges(), "episode_title": String(plan.get("episode_title", "")),
		"table_note": String(plan.get("table_note", "")),
		"gm": people[0] if not people.is_empty() else "", "players": ", ".join(people.slice(1))}


## The thing a set dresser is shown as the shape to copy ([method set_dresser]) - written where it stands
## when it works with [param tools], in a zone when it replies at once.
static func set_example(tools := false) -> String:
	return Rules.say("table/set_dresser.thing_example", {"tools": tools})


## The title, as the set dresser is told it: the show's [param title] (and [param byline]) over its
## table at the opening, and the color it chooses for it ([method CardsLook.title_ink]).
static func title_rule(title: String, byline: String) -> String:
	return Rules.say("table/set_dresser.title", {"title": title.strip_edges(), "byline": byline.strip_edges()})


## The table's [constant CardsLook.AIR] as the set dresser reads it: each place, and what it is.
static func air_regions() -> Dictionary:
	var out := {}
	for r in CardsLook.AIR:
		out[r] = String((CardsLook.AIR[r] as Dictionary)["about"])
	return out


## How many things besides its lit ones a set dresser is asked for on episode [param seed]'s table:
## (fewest, most).
static func table_size(seed: int) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "tarot-table-size"])
	var u := rng.randf()
	for f in FILLS:
		u -= float((f as Dictionary)["share"])
		if u < 0.0 or f == FILLS[FILLS.size() - 1]:
			var r: Vector2i = (f as Dictionary)["things"]
			var lo := rng.randi_range(r.x, r.y - 2)
			return Vector2i(lo, mini(r.y, lo + maxi(2, floori((r.y - r.x) * 0.5))))
	return Vector2i(8, 12)


## The box the cards are kept in, for the set dresser of an episode whose cards come out of one: one of
## its things, marked `holds_cards`, open, big enough to file the cards upright in, stood at its written
## center or where the deck would be ([method DeckBox.build]).
static func box_rule() -> String:
	return Rules.say("table/set_dresser.box", _box_size())


## The box's largest, in centimeters ([method CardsLook.box_most], for [param look]'s cards), as the rules say it.
static func _box_size(shoebox := false, contents := "file", look := {}) -> Dictionary:
	var most := CardsLook.box_most(look, shoebox) * 100.0
	return {"box_x": roundi(most.x), "box_z": roundi(most.z), "box_y": roundi(most.y),
		"shoebox": shoebox, "filed": contents == "file", "piled": contents == "piles", "loose": contents == "loose"}


## The reader, one passage. [param step] is "intro", "close", or a card's place in the reading ("1", "2", ...). [param said] is
## every passage read so far, in order; [param drawn] is every card turned over so far - for a card step, ending with the card
## just turned. Nothing in here knows the deck's order: a card not in [param drawn] has not been drawn, so it is nowhere in the
## prompt. That is the property the test checks.
##
## [param pictured]: the paintings go with this prompt (see [method TableProducer.say_prompt]) - the card's own for a card, every
## card's for the close - so the words are told to be about what is painted, and the designer's plan for the painting is left out.
##
## [param history] is the show's other episodes ([method TableEpisode.archive]): what the audience has already heard at this point
## of an episode. Every name in [param names] (the show's deck) is masked out of it, so no card reaches a reader through another
## episode either.
##
## [param voices] are the show's other voices (a familiar on the reader's shoulder), by the names its document gives them: the
## reader writes their lines too and hands each one over with a speaker cue ([method voices_rule]).
##
## [param remark]: this card is one of the few whose painting the reader may stop on ([method remarks]). A card that is not
## reaches it by name and meaning only.
##
## [param link]: this card is one the reader reads with the cards already on the table ([method links]), each of which reaches it
## with its keywords - never a card put back with a few words, or one set aside.
##
## [param misses]: what this card's painting gets wrong, where the art director could not have it put right
## ([method TableProducer._land_check]) - the viewer sees the painting, so the reader is told.
##
## [param work]: the acts done at the table while this passage is said ([CardsWork], next/table_work.md) -
## `[{name, about, length, under}]`, its beat's alone; a step "work:K" is card K's work passage.
##
## A show that draws no cards ([method CardsLook.cardless]): a step "K" is beat K, said while its work is done - its name, what it
## does, the passages before it, its acts, and no card anywhere. [param said_word]: how long a word takes the show's reader to say
## (ReadingCast.said_word) - what its words are counted to cover.
static func reader(title: String, brief: String, plan: Dictionary, step: String, said: Array,
		drawn: Array, spread_size: int, pictured := false, history: Array = [],
		names: Array = [], voices: Array = [], remark := true, link := false, misses: Array = [], work: Array = [],
		said_word := SAID_WORD) -> Dictionary:
	# Card k's work passage: told as card K is, with no card of its own turning over
	var work_k := int(step.trim_prefix("work:")) if step.begins_with("work:") else 0
	if work_k > 0:
		step = str(work_k)
	var positions: Array = ((plan.get("spread", {}) as Dictionary).get("positions", [])) as Array
	var look: Dictionary = plan.get("look", {})
	var staging := CardsLook.staging_of(plan)
	var boxed := String(staging["source"]) == "box"
	var inventory: Dictionary = plan.get("inventory", {}) if plan.get("inventory") is Dictionary else {}
	var box_count := int(inventory.get("count", 0)) if not inventory.is_empty() else \
		((plan.get("deck", []) as Array).size() if plan.get("deck") is Array else 0)
	var listed: Array = []
	for i in positions.size():
		var pos: Dictionary = positions[i] if positions[i] is Dictionary else {"name": str(positions[i])}
		listed.append({"n": i + 1, "name": String(pos.get("name", "")), "asks": String(pos.get("asks", "")),
			"how": _how_note(pos, i + 1)})
	var spoken: Array = []
	for t in said:
		spoken.append(String(t).strip_edges())
	# This card, and the others on the table - before it, and any swept out with it in one waterfall
	var at := int(step) if step.is_valid_int() else 0
	var on_table: Array = []
	for i in drawn.size():
		var where: Dictionary = positions[i] if i < positions.size() and positions[i] is Dictionary else {}
		if i + 1 != at and String(where.get("destination", "")) != "box":
			var b: Dictionary = (drawn[i] as Dictionary).get("booklet", {}) \
				if (drawn[i] as Dictionary).get("booklet") is Dictionary else {}
			on_table.append({"line": _card_line(drawn[i] as Dictionary),
				"keys": ", ".join(DataPath.strings(b.get("keywords", []))),
				"swept": at > 0 and i + 1 > at})
	var vars := {"title": title, "episode_title": String(plan.get("episode_title", "")),
		"audience": String(plan.get("audience", "")),
		"topic": String(plan.get("topic", "")), "premise": String(plan.get("premise", "")),
			"reader_mood": String(plan.get("reader_mood", "")),
		"running_bit": _s(plan.get("running_bit", "")),
			"spread_name": String((plan.get("spread", {}) as Dictionary).get("name", "")),
		"spread_size": spread_size, "positions": listed, "deck_name": String(look.get("deck_name", "")),
			"surface": String(look.get("surface", "")),
		"on_the_table": CardsLook.on_the_table(look), "said": spoken, "on_table": on_table, "box": boxed, "pictured": pictured,
		"intro": step == "intro", "close": step == "close", "card": step != "intro" and step != "close",
			"voices": not voices.is_empty(),
		"box_count": box_count if boxed else 0, "deliveries": told_deliveries(plan)}
	# ...and the work really done, where the plan fixed a problem (table/solver.worked): every passage is written from it
	vars.merge(worked_vars(plan.get("worked", {}) if plan.get("worked") is Dictionary else {}))
	var bare := CardsLook.cardless(plan)
	vars["cardless"] = bare
	var lo_hi: Array = WORDS["card"]
	if step == "intro":
		lo_hi = WORDS["intro"]
		vars["after"] = after(plan, 0, spread_size)
	elif step == "close":
		lo_hi = WORDS["close"]
	elif bare:
		# A beat: its place, its name and what it does - and no card
		var b: Dictionary = positions[int(step) - 1] if int(step) - 1 < positions.size() \
			and positions[int(step) - 1] is Dictionary else {}
		vars["card"] = false
		vars["beat"] = true
		vars.merge({"k": int(step), "position": String(b.get("name", "")), "asks": String(b.get("asks", "")),
			"after": after(plan, int(step), spread_size), "not_first": int(step) > 1})
	else:
		vars.merge(_card_now(plan, positions, drawn, int(step), spread_size, boxed, pictured, remark, String(staging["text"])))
		var p: Dictionary = positions[int(step) - 1] if int(step) - 1 < positions.size() \
			and positions[int(step) - 1] is Dictionary else {}
		var comment := String(p.get("comment", ""))
		if comment == "aside" and boxed:
			vars["card"] = false
			vars["aside"] = true
		var pace := String(staging.get("pace", "reflective"))
		# A card passed over ([method TableProducer.passed]) is put back while others stay out: a few
		# words, and they say what makes it one to put back
		var passed := boxed and TableProducer.passed(p, positions)
		vars["passed"] = passed
		vars["link"] = link and not passed and comment != "aside" and comment != "none" and not on_table.is_empty()
		vars["handled"] = _handled(p, int(step))
		vars["misses"] = misses
		if comment == "aside":
			lo_hi = [45, 75]
		elif passed or comment == "brief":
			lo_hi = [15, 40]
		elif comment.is_empty() and pace == "mixed" and int(step) % 3 == 0:
			lo_hi = [90, 140]
		elif comment.is_empty() and (pace == "mixed" or pace == "quick"):
			# a short look - every card of a quick reading, most of a mixed one's - still long enough to make
			# its point: a passed-over card's few words are for a card put back
			lo_hi = [35, 75]
	var kind := step if step == "intro" or step == "close" \
		else ("beat" if bare
			else ("jumper" if not drawn.is_empty() and bool((drawn[drawn.size() - 1] as Dictionary).get("jumper", false))
			else "card"))
	# What is being built while it is said ([AssemblyModel]), so the words are about what the viewer will see become it
	vars["model_words"] = String(plan.get("model_words", ""))
	var heard_before := _heard_before(history, kind, brief, names)
	vars["heard"] = "\n".join(heard_before)
	vars["heard_" + kind] = not heard_before.is_empty()
	if not voices.is_empty():
		vars.merge(_voices_vars(voices))
	# The work done while it is said: its acts, and words enough to cover them
	if not work.is_empty():
		var acts: Array = []
		var seconds := 0.0
		var told_layers := {}
		for a in work:
			var ad: Dictionary = a
			# ...what is built takes what its steps take ([Assembly]): under its words, but no guess
			var timed: bool = ad.has("_natural")
			seconds += 12.0 if bool(ad.get("under", false)) and not timed else float(ad.get("length", 0.0))
			# A painted step is called by its layer (next/editing.md step 2): an act made from the painting is named by its place
			# in line, which a repaint changes - the layer keeps its name, so the reader cues that, once, at the first act laying
			# it
			var layers: Array = ad.get("layers", []) if ad.get("layers") is Array else []
			var name := String(ad.get("name", ""))
			if not layers.is_empty():
				if told_layers.has(String(layers[0])):
					continue
				told_layers[String(layers[0])] = true
				name = String(layers[0])
			acts.append({"name": name, "about": String(ad.get("about", "")), "writes": writes_of(ad),
				"under": bool(ad.get("under", false)) and not timed, "seconds": roundi(float(ad.get("length", 0.0)))})
		vars["work_acts"] = acts
		vars["work_seconds"] = roundi(seconds)
		if work_k > 0:
						# a passage for the work alone, at least as long as the work - spoken at about two words a second - and
						# room for the stories told around it: its acts wait for the words that start them
			lo_hi = [maxi(30, roundi(seconds / said_word * WORK_WORDS.x)), maxi(60, roundi(seconds / said_word * WORK_WORDS.y))]
		else:
			lo_hi = [maxi(int(lo_hi[0]), roundi(seconds / said_word * 0.8)),
				maxi(int(lo_hi[1]), roundi(seconds / said_word * 1.2))]
				# a show that goes quiet ([method quiet_of]): the words cover its share of the work, and what is left is silence,
				# said where it falls
		var quiet := quiet_of(plan)
		if quiet > 0.0:
			var talk := seconds * (1.0 - quiet) / said_word
			# ...but it opens talking ([method CardReading.opens_talking]): about a minute of it, whatever the work under it takes
			var opening := step == "intro"
			if opening:
				talk = maxf(talk, QUIET_OPENING_WORDS)
			lo_hi = [maxi(QUIET_WORDS_LEAST, roundi(talk * 0.8)), maxi(QUIET_WORDS_LEAST * 2, roundi(talk * 1.2))]
			vars["quiet"] = true
			vars["quiet_opening"] = opening
			vars["quiet_seconds"] = maxi(roundi(seconds - talk * said_word), 0)
			vars["quiet_most"] = roundi(CardReading.QUIET_MOST)
	if work_k > 0:
		vars["card"] = false
		vars["aside"] = false
		vars["work_step"] = true
		# no card turns over in it: how earlier episodes met a card is no help
		vars["heard"] = ""
		vars["heard_card"] = false
		vars["heard_jumper"] = false
		vars["after"] = after(plan, work_k, spread_size, true)
	# The video's chapter this passage begins, as the description calls it unless its reader names it
	# ([method TableEpisode.upload_notes]) - a card's work passage begins one only when named; an aside, none
	vars["chapters"] = not bool(vars.get("aside", false))
	vars["chapter_words"] = roundi(60.0 / said_word)
	if step == "intro":
		vars["chapter_now"] = TableEpisode.INTRO_CHAPTER
	elif step == "close":
		vars["chapter_now"] = TableEpisode.CLOSE_CHAPTER
	elif work_k > 0:
		vars["chapter_now"] = ""
	elif bare:
		var named := String(vars.get("position", "")).strip_edges()
		vars["chapter_now"] = named if not named.is_empty() else "Part %d" % int(step)
	elif not drawn.is_empty():
		var c: Dictionary = drawn[int(step) - 1] if int(step) >= 1 and int(step) - 1 < drawn.size() else drawn[drawn.size() - 1]
		var pos: Dictionary = positions[int(step) - 1] if int(step) >= 1 and int(step) - 1 < positions.size() \
			and positions[int(step) - 1] is Dictionary else {}
		vars["chapter_now"] = TableEpisode.card_chapter(String(pos.get("name", "")), String(c.get("name", "")),
			bool(c.get("reversed", false)), bool(c.get("jumper", false)))
	var budget := passage_words(plan, said_word)
	var key := "work:%d" % work_k if work_k > 0 else step
	if budget.has(key):
		var span: Vector2i = budget[key]
		# The work's own timing remains a floor; a story may carry on while the work waits for its next cue.
		lo_hi = [maxi(span.x, int(lo_hi[0])) if not work.is_empty() else span.x,
			maxi(span.y, int(lo_hi[1])) if not work.is_empty() else span.y]
		if bool(vars.get("quiet", false)) and step not in ["intro", "close"]:
			var q := quiet_of(plan)
			vars["quiet_seconds"] = maxi(int(vars["quiet_seconds"]),
				roundi(float(lo_hi[0] + lo_hi[1]) * 0.5 * said_word * q / (1.0 - q)))
	vars["runtime"] = plan.has("minutes")
	var minutes := minutes_of(plan)
	vars["minutes_lo"] = _s(minutes.x)
	vars["minutes_hi"] = _s(minutes.y)
	vars["lo"] = int(lo_hi[0])
	vars["hi"] = int(lo_hi[1])
	return {"system": show_context(title, brief), "prompt": Rules.say("table/reader.prompt", vars),
		"words": Vector2i(vars["lo"], vars["hi"])}


## CARD [param k] as the reader meets it: which way it came (the first that holds of a jumper, dealt, the
## first of a waterfall, the next of one, out of a box, drawn), what may be said of its picture, and its
## printed text - the flags and words of rules/table/reader.yaml's `card`.
static func _card_now(plan: Dictionary, positions: Array, drawn: Array, k: int, n: int, boxed: bool, pictured: bool,
		remark: bool, text_side: String) -> Dictionary:
	var c: Dictionary = drawn[k - 1] if k - 1 < drawn.size() else drawn[drawn.size() - 1]
	var pos: Dictionary = positions[k - 1] if k - 1 < positions.size() and positions[k - 1] is Dictionary else {}
	var comes := String(pos.get("comes", "drawn"))
	var held := comes != "dealt"
	var out := {"k": k, "card_line": _card_line(c), "meaning": String(c.get("meaning", "")).strip_edges(),
		"position": String(pos.get("name", "")), "asks": String(pos.get("asks", "")), "held": held,
		"reversed": bool(c.get("reversed", false)), "righted": bool(c.get("righted", false)),
		"art": String(c.get("art", "")).strip_edges(), "not_first": k > 1,
		"after": after(plan, k, n)}
	var first_swept := comes == "swept" \
		and (k == 1
		or String((positions[k - 2] as Dictionary).get("comes", "") if k - 2 < positions.size() and positions[k - 2] is Dictionary
		else "") != "swept")
	if bool(c.get("jumper", false)):
		out["now_jumper"] = true
	elif comes == "dealt":
		out["now_dealt"] = true
	elif first_swept:
		var last := k
		while last < positions.size() and positions[last] is Dictionary \
			and String((positions[last] as Dictionary).get("comes", "")) == "swept":
			last += 1
		out["now_swept_first"] = true
		out["last"] = mini(last, n)
	elif comes == "swept":
		out["now_swept"] = true
	elif comes == "searched" and boxed:
		out["now_searched"] = true
	elif boxed:
		out["now_boxed"] = true
	else:
		out["now_drawn"] = true
	# A written card has no picture: its writing is what the viewer reads on it ([constant CardsLook.FRAMES] `written`)
	var written := c.get("writing") is Dictionary
	if written:
		out["on_card"] = true
	elif not remark:
		out["pic_quiet"] = true
	elif pictured and not held:
		out["pic_lying"] = true
	elif pictured:
		out["pic_held"] = true
	elif not String(out["art"]).is_empty():
		out["pic_art"] = true
	var b: Dictionary = c.get("booklet", {}) if c.get("booklet") is Dictionary else {}
	if not b.is_empty():
		if not written:
			out["on_back" if text_side == "back" else ("on_front" if text_side == "front" else "in_booklet")] = true
		out["keywords"] = ", ".join(DataPath.strings(b.get("keywords", [])))
		out["text"] = String(b.get("upright", "")) if text_side != "booklet" \
			else String(b.get("reversed" if bool(c.get("reversed", false)) and b.has("reversed") else "upright", ""))
	return out


## What the table does after passage [param k] (0 the intro) of a reading of [param n] cards, in words:
## the moves the plan's position [param k] makes after its passage (`then`), the card held up going down,
## and the next card coming as its position says - never which card it is. The same order
## [method TableProducer.choreography] writes the moves in.
## [param worked]: after card [param k]'s WORK passage (next/table_work.md) - the card is down already.
static func after(plan: Dictionary, k: int, n: int, worked := false) -> String:
	var pos: Array = ((plan.get("spread", {}) as Dictionary).get("positions", [])) as Array if plan.get("spread") is Dictionary \
		else []
	var at := func(i: int) -> Dictionary: return pos[i - 1] if i >= 1 and i <= pos.size() and pos[i - 1] is Dictionary else {}
	# A show that draws no cards: the next beat begins, and its work with it - or the close
	if CardsLook.cardless(plan):
		if k >= n:
			return "The close begins%s." \
				% (" - and its work with it" if not String(plan.get("work_close", "")).strip_edges().is_empty() else "")
		var nx: Dictionary = at.call(k + 1)
		var name := String(nx.get("name", "")).strip_edges()
		var w := String(nx.get("work", "")).strip_edges() if nx.get("work") is String else ""
		return "The next beat begins%s%s." % [(": \"%s\"" % name) if not name.is_empty() else "",
			(" - and its work with it (%s)" % w.trim_suffix(".")) if not w.is_empty() else ""]
	var comes := func(i: int) -> String: return String((at.call(i) as Dictionary).get("comes", "drawn"))
	var boxed := String(CardsLook.staging_of(plan)["source"]) == "box"
	var parts := PackedStringArray()
	var work := String((at.call(k) as Dictionary).get("work", "")).strip_edges() if k >= 1 \
		and (at.call(k) as Dictionary).get("work") is String else ""
	var held: bool = k >= 1 and comes.call(k) != "dealt" and not worked
	if held:
		var destination := String((at.call(k) as Dictionary).get("destination", "row"))
		if bool((at.call(k) as Dictionary).get("linger", false)):
			parts.append("this card stays visible for a long, wordless moment")
		var down := "this card goes back down into its place in the waterfall" if comes.call(k) == "swept" \
			else ("this card goes down on card %d, a little behind it" % (k - 1) if (at.call(k) as Dictionary).get("on") == true
				and k > 1
			else "this card goes down into its place")
		if String((at.call(k) as Dictionary).get("lies", "")) == "sideways":
			down += ", laid sideways"
		parts.append("this card goes back into the box" if destination == "box" else
			("this card joins a stack at the side" if destination == "stack" else down))
	for m in (at.call(k) as Dictionary).get("then", []) if k >= 1 and not worked \
		and (at.call(k) as Dictionary).get("then") is Array else []:
		var w := String(m).split(" ", false)
		if w.size() == 2:
			parts.append("card %s is turned %s where it lies" % [w[1], "sideways" if w[0] == "tap" else "back upright"])
	# The work begins after a card that has work, and the next card waits for it
	if not worked and not work.is_empty():
		parts.append("the work at the table begins (%s), and you talk it through in the next passage" % work.trim_suffix("."))
		var t := "; then ".join(parts)
		return t.substr(0, 1).to_upper() + t.substr(1) + "."
	if k >= n:
		parts.append("the shown cards and the box settle" if boxed else "the whole spread lies on the table")
	else:
		var next := k + 1
		match String(comes.call(next)):
			"dealt":
				parts.append("the next card is %s straight down into its place, face up"
					% ("taken from the box and put" if boxed else "dealt"))
			"swept":
				if k >= 1 and comes.call(k) == "swept":
					parts.append("the next card of the waterfall is picked up to be shown")
				else:
					var last := next
					while last < n and comes.call(last + 1) == "swept":
						last += 1
					parts.append(("cards %d to %d are swept out together in one waterfall, and card %d is picked up"
						% [next, last, next])
						if last > next else "the next card is swept out and picked up")
			_:
				parts.append("a few cards are lifted, looked at and returned during a hunt; then the next card is pulled out and held up" if boxed and comes.call(next) == "searched" else
					"the next card is pulled out of the box and held up to the camera" if boxed
					else "the next card is drawn, turned over and held up to the camera")
	var text := "; then ".join(parts)
	return text.substr(0, 1).to_upper() + text.substr(1) + "."


## What is done after position [param p]'s passage (card [param k]) that its reader has to account for: the
## card laid sideways or on the card before it, a card turned where it lies (`then`) - in words, or ""
## for a card laid down plainly, put back or piled at the side.
static func _handled(p: Dictionary, k: int) -> String:
	var parts := PackedStringArray()
	var laid := String(p.get("destination", "")) not in ["box", "stack"]
	if laid and String(p.get("lies", "")) == "sideways":
		parts.append("this card is laid down sideways, a quarter turn round")
	if laid and p.get("on") == true and k > 1:
		parts.append("this card is laid on card %d, a little behind it" % (k - 1))
	for m in p.get("then", []) if p.get("then") is Array else []:
		var w := String(m).split(" ", false)
		if w.size() == 2:
			parts.append("card %s is turned %s where it lies" % [w[1], "sideways" if w[0] == "tap" else "back upright"])
	return "; and ".join(parts)


## How position [param p] (number [param i]) comes and lies, as a reader is told it beside its name.
static func _how_note(p: Dictionary, i: int) -> String:
	var notes := PackedStringArray()
	match String(p.get("comes", "drawn")):
		"dealt":
			notes.append("dealt straight down")
		"swept":
			notes.append("swept out in a waterfall")
		"searched":
			notes.append("drawn after a quick search through the box")
	if String(p.get("lies", "")) == "sideways":
		notes.append("laid sideways")
	if p.get("on") == true and i > 1:
		notes.append("laid on card %d" % (i - 1))
	if String(p.get("destination", "")) in ["box", "stack"]:
		notes.append("goes to " + String(p["destination"]))
	if String(p.get("comment", "")) in ["none", "brief", "story", "aside"]:
		notes.append(String(p["comment"]) + " comment")
	if bool(p.get("linger", false)):
		notes.append("held silently for a long moment")
	if p.get("then") is Array and not (p["then"] as Array).is_empty():
		notes.append("then: " + ", ".join(PackedStringArray(p["then"] as Array)))
	return (" (" + "; ".join(notes) + ")") if not notes.is_empty() else ""


## How a passage hands a line to another voice: the same own-line cue a manuscript uses, back to
## the reader by name ([constant Manuscript.NARRATOR]), every passage opening in the reader's voice.
static func voices_rule(voices: Array) -> String:
	return Rules.say("table/reader.voices", _voices_vars(voices))


static func _voices_vars(voices: Array) -> Dictionary:
	var names := PackedStringArray()
	var cues := PackedStringArray()
	for v in voices:
		names.append(String(v))
		cues.append("<!-- speaker: %s -->" % String(v))
	return {"names": ", ".join(names), "many": names.size() > 1, "cues": " or ".join(cues), "narrator": Manuscript.NARRATOR}


static func _card_line(c: Dictionary) -> String:
	return "%s%s" % [String(c.get("name", "")), ", reversed (upside down)" if bool(c.get("reversed", false)) else ""]


# --- what the show has already made ----------------------------------------------------------

## One earlier episode as the producer reads it: what it was about and how it was told, what its
## deck pictured (the designs, so the cast as painted, not as planned) and how it was painted, and
## what it was printed and read on - every field cut short, so ten read at a glance.
static func _past(e: Dictionary) -> String:
	var p := _d(e.get("plan"))
	var look := _d(p.get("look"))
	var frame := _d(look.get("frame"))
	var light := _d(look.get("light"))
	var lines := PackedStringArray()
	lines.append("- \"%s\"" % _s(p.get("episode_title", "")))
	lines.append("  For: %s" % clip(_s(p.get("audience", "")), 18))
	lines.append("  Topic: %s | Angle: %s" % [clip(_s(p.get("topic", "")), 12), clip(_s(p.get("premise", "")), 40)])
	lines.append("  The reader: %s" % clip(_s(p.get("reader_mood", "")), 60))
	if not _s(p.get("running_bit", "")).is_empty():
		lines.append("  Running bit: %s" % clip(_s(p.get("running_bit", "")), 30))
	var contents := _past_contents(e)
	if not contents.is_empty():
		lines.append("  What was drawn and used: %s" % contents)
	# A show that draws no cards: its beats, then its table - no deck, no printing
	if CardsLook.cardless(p):
		var beats := PackedStringArray()
		for q in _d(p.get("spread")).get("positions", []) if _d(p.get("spread")).get("positions") is Array else []:
			beats.append(clip(_s(_d(q).get("name", "")), 6))
		lines.append("  Beats: %s" % "; ".join(beats))
		lines.append("  Cloth: %s | Room: %s | Light: %s, %s lit on the table" % [clip(_s(look.get("surface", "")), 14),
			clip(_s(look.get("setting", "")), 16), clip(_s(light.get("kind", "")), 12), _s(look.get("candles", ""))])
		return "\n".join(lines)
	lines.append("  Spread: %s, %d card%s"
		% [_s(_d(p.get("spread")).get("name", "")), CardsLook.beats(p), "" if CardsLook.beats(p) == 1 else "s"])
		# where the cards came from, and never how each was handled (listed, the moves become habits to break)
	if p.get("staging") is Dictionary:
		var st := CardsLook.staging_of(p)
		var where := "in a booklet" if st["text"] == "booklet" else ("on the fronts" if st["text"] == "front" else "on the backs")
		lines.append("  Staged: from a %s, %s box, %s contents, %s pace, text %s" % [st["source"],
			st["box_style"], st["contents"], st["pace"], where])
	lines.append("  Card size: %s" % _s(look.get("card_size", "large")))
	lines.append("  Deck \"%s\": %s" % [_s(look.get("deck_name", "")), clip(_s(look.get("deck_style", "")), 40)])
	if not _s(look.get("kind", "")).is_empty():
		lines.append("  Its cards were a %s%s"
			% [_s(look.get("kind", "")), (": " + clip(", ".join(_box_names(p)), 30)) if not _box_names(p).is_empty() else ""])
	var pictured := PackedStringArray()
	for c in e.get("cards", []) if e.get("cards") is Array else []:
		var art := _s(_d(c).get("art", ""))
		if not art.is_empty():
			pictured.append("%s - %s" % [_s(_d(c).get("name", "")), clip(art, 26)])
	if not pictured.is_empty():
		lines.append("  Its cards pictured: %s" % "; ".join(pictured))
	lines.append("  Card stock %s, ink %s, accent %s; %s frame, %s window, %s corners, ornament %s, booklet page %s, titles in %s, foil %s; palette %s" % [
		_s(frame.get("stock", "")), _s(frame.get("ink", "")), _s(frame.get("accent", "")),
		_s(frame.get("style", "")), _s(frame.get("window", "rect")), _s(frame.get("corners", "rounded")),
		_s(frame.get("ornament", "none")), _s(look.get("page", "classic")), _s(look.get("title_face", "")),
			_s(look.get("foil", "")),
		" ".join(DataPath.strings(look.get("palette", [])))])
	lines.append("  Cloth: %s | Room: %s | Light: %s, %s lit on the table" % [clip(_s(look.get("surface", "")), 14),
		clip(_s(look.get("setting", "")), 16), clip(_s(light.get("kind", "")), 12), _s(look.get("candles", ""))])
	return "\n".join(lines)


## The cards a producer put in its box, each `{name, meaning}` - the set dresser's, where the work is made of them.
static func _box_cards(plan: Dictionary) -> Array:
	var out: Array = []
	for c in plan.get("deck", []) if plan.get("deck") is Array else []:
		out.append({"name": _s(_d(c).get("name", "")), "meaning": clip(_s(_d(c).get("meaning", "")), 40)})
	return out


## The cards a producer put in its box ([method chosen_deck_line]), by name.
static func _box_names(plan: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for c in plan.get("deck", []) if plan.get("deck") is Array else []:
		out.append(_s(_d(c).get("name", "")))
	return out


## An episode past the first [constant PAST_FULL], in a line.
static func _past_line(e: Dictionary) -> String:
	var p := _d(e.get("plan"))
	var look := _d(p.get("look"))
	if CardsLook.cardless(p):
		return "- \"%s\" - %s; %s" \
			% [_s(p.get("episode_title", "")), clip(_s(p.get("topic", "")), 10), clip(_s(look.get("setting", "")), 10)]
	return "- \"%s\" - %s; deck \"%s\": %s; drawn: %s" % [_s(p.get("episode_title", "")), clip(_s(p.get("topic", "")), 10),
		_s(look.get("deck_name", "")), clip(_s(look.get("deck_style", "")), 14), _past_contents(e, false)]


## Actual drawn contents, including written cards with no art. Only the producer receives this history.
static func _past_contents(e: Dictionary, full := true) -> String:
	var out := PackedStringArray()
	for c in e.get("cards", []) if e.get("cards") is Array else []:
		var card := _d(c)
		var writing := _d(card.get("writing"))
		out.append("%s - %s%s" % [_s(card.get("name", "")), clip(_s(card.get("meaning", "")), 40 if full else 16),
			("; written: " + clip(" / ".join(DataPath.strings(writing.get("lines", []))), 80 if full else 32))
				if not writing.is_empty() else ""])
	return "; ".join(out)


## How earlier decks pictured the card named [param card_name], one line each.
static func _pictured_before(history: Array, card_name: String) -> PackedStringArray:
	var out := PackedStringArray()
	for e in history:
		var deck := _s(_d(_d(_d(e).get("plan")).get("look")).get("deck_name", ""))
		for c in _d(e).get("cards", []) if _d(e).get("cards") is Array else []:
			var art := _s(_d(c).get("art", ""))
			if _s(_d(c).get("name", "")) == card_name and not art.is_empty() and out.size() < SAME_CARD:
				out.append("- in \"%s\": %s" % [deck, clip(art, 45)])
	return out


## What the audience has heard at this point of an episode ([param kind]: intro, card, jumper or
## close): the start of each earlier intro and card passage, the end of each close - past the words
## the brief gives every episode, which stay ([method unfixed]) - with every card name masked.
static func _heard_before(history: Array, kind: String, brief: String, names: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var most := int((HEARD[kind] as Array)[0])
	var words := int((HEARD[kind] as Array)[1])
	for e in history:
		var texts: Array = []
		if kind == "intro" or kind == "close":
			texts.append(_s(_d(e).get(kind, "")))
		elif kind == "beat":
			for b in _d(e).get("beats", []) if _d(e).get("beats") is Array else []:
				texts.append(_s(_d(b).get("said", "")))
		else:
			for c in _d(e).get("cards", []) if _d(e).get("cards") is Array else []:
				if bool(_d(c).get("jumper", false)) == (kind == "jumper"):
					texts.append(_s(_d(c).get("said", "")))
		for t in texts:
			var line := mask_cards(unfixed(heard(String(t)), brief), names)
			line = tail(line, words) if kind == "close" else clip(line, words)
			if not line.is_empty() and out.size() < most:
				out.append("- \"%s\"" % line)
	return out


## Spoken text as it is heard: no marks, no emphasis, one line.
static func heard(text: String) -> String:
	# who said a line stays with it: the familiar's quip is not the reader's opening
	var named := Manuscript._rx("<!--\\s*speaker\\s*:\\s*(.+?)\\s*-->").sub(text, " ($1:) ", true)
	return _one_line(Manuscript._rx("<!--[\\s\\S]*?-->").sub(named, " ", true).replace("*", ""))


## [param text] without the sentences [param brief] gives word for word (a greeting, a sign-off):
## those are the same in every episode by design, and the record is of what changes.
static func unfixed(text: String, brief: String) -> String:
	# (a mark the brief put in such a line is not one of its words)
	var fixed := " %s " % _bare(Manuscript._rx(Manuscript.COMMENT).sub(brief, " ", true))
	var keep := PackedStringArray()
	for m in Manuscript._rx("[^.!?]+[.!?]*").search_all(text):
		var sentence := m.get_string().strip_edges()
		var bare := _bare(sentence)
		if sentence.is_empty() or (bare.split(" ", false).size() >= 3 and fixed.contains(" %s " % bare)):
			continue
		keep.append(sentence)
	return " ".join(keep)


## Every card name in [param names] out of [param text], as "[card]" - "The " before it included.
static func mask_cards(text: String, names: Array) -> String:
	var alts := PackedStringArray()
	for n in names:
		var bare := Manuscript._rx("(?i)^the\\s+").sub(String(n).strip_edges(), "")
		if not bare.is_empty():
			alts.append(_rx_escape(bare))
	if alts.is_empty():
		return text
	alts.sort()
	alts.reverse()          # the longer of two names sharing a start is tried first
	return Manuscript._rx("\\b(?:[Tt]he\\s+)?(?:%s)\\b" % "|".join(alts)).sub(text, "[card]", true)


## The first [param n] words of [param text], "..." where it was cut.
static func clip(text: String, n: int) -> String:
	var w := _one_line(text).split(" ", false)
	return " ".join(w) if w.size() <= n else " ".join(w.slice(0, n)) + "..."


## The last [param n] words of [param text], "..." where it was cut.
static func tail(text: String, n: int) -> String:
	var w := _one_line(text).split(" ", false)
	return " ".join(w) if w.size() <= n else "..." + " ".join(w.slice(w.size() - n))


static func _one_line(text: String) -> String:
	return Manuscript._rx("\\s+").sub(text, " ", true).strip_edges()


## Lowercase words and digits, single-spaced: what two spellings of one sentence share.
static func _bare(text: String) -> String:
	return Manuscript._rx("[^a-z0-9]+").sub(text.to_lower().replace("'", "").replace("’", ""), " ", true).strip_edges()


static func _rx_escape(s: String) -> String:
	var out := ""
	for ch in s:
		out += ("\\" + ch) if "\\.^$|?*+()[]{}".contains(ch) else ch
	return out


static func _d(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


## A field as text, whatever a writer made it (JSON numbers arrive as floats).
static func _s(v: Variant) -> String:
	if v is String:
		return (v as String).strip_edges()
	if v is float and is_equal_approx(v, roundf(v)):
		return str(int(v))
	return "" if v == null else str(v).strip_edges()


# --- the painter -----------------------------------------------------------------------------

## Every picture's prompt opens the same way: the painter is an agent, told in words to make one
## image and put it at an exact path (see [ImageGen.Codex]).
static func _paint_head(target: String) -> String:
	return Rules.say("table/painter.head", {"target": target})


## What every picture of a look is told of it: the deck, its painting style, its palette and its places.
static func _look_vars(look: Dictionary, target: String) -> Dictionary:
	var light: Dictionary = look.get("light", {}) if look.get("light") is Dictionary else {}
	return {"target": target, "deck_noun": deck_noun(look), "deck_name": String(look.get("deck_name", "")),
		"deck_style": String(look.get("deck_style", "")), "palette": ", ".join(PackedStringArray(look.get("palette", []))),
		"card_back": String(look.get("card_back", "")),
		"surface": String(look.get("surface", "a reading cloth")), "setting": String(look.get("setting", "a quiet room")),
		"light_kind": String(light.get("kind", "low lamplight"))}


## A card's face: its illustration only - the engine prints the frame and the name around it, or on a
## borderless card over it ([param details]: its text too, over the lower half).
static func card_image(look: Dictionary, card: Dictionary, art: String, target: String,
		has_back: bool, chain: int, details := false, sent_back := PackedStringArray()) -> String:
	var vars := _look_vars(look, target)
	vars["sent_back"] = Array(sent_back)
	vars.merge({"name": String(card.get("name", "")), "art": art.strip_edges(), "has_back": has_back, "chain": chain,
		"chain_many": chain > 1, "window": String(CardsLook.WINDOWS.get(CardFaces.window_of(look), "a plain rectangle")),
		"borderless": CardFaces.borderless(look), "details": details,
		"numbered": not String(card.get("numeral", "")).is_empty()}, true)
	return Rules.say("table/painter.card", vars)


## The art director's look at card [param card]'s painting ([method TableProducer._make_check]): the
## description it was painted from, the deck's hand (never a fault), what is printed with it on the side
## [param text] names, and how many [param earlier] cards of this draw it is shown beside - the images
## themselves go with the job.
static func art_director(title: String, brief: String, look: Dictionary, card: Dictionary, earlier: int,
		text := "booklet") -> Dictionary:
	var b: Dictionary = card.get("booklet", {}) if card.get("booklet") is Dictionary else {}
	var vars := {"deck_noun": deck_noun(look), "deck_name": String(look.get("deck_name", "")),
		"deck_style": String(look.get("deck_style", "")), "name": String(card.get("name", "")),
		"group": String(card.get("group", "")), "art": String(card.get("art", "")).strip_edges(),
		"keywords": ", ".join(DataPath.strings(b.get("keywords", []))), "text": String(b.get("upright", "")).strip_edges(),
		"printed": not b.is_empty(),
			"where": {"back": "on its back", "front": "on its front, under the picture"}.get(text, "in the deck's booklet"),
		"earlier": earlier, "has_earlier": earlier > 0, "many_earlier": earlier > 1}
	return {"system": show_context(title, brief), "prompt": Rules.say("table/art_director.prompt", vars)}


## The back: the side every card of a printing shows face down - exactly symmetric under a half turn
## when cards come up [param reversed], and a plain middle when each card's text is [param printed] over it.
static func back_image(look: Dictionary, target: String, reversed := true, printed := false) -> String:
	var vars := _look_vars(look, target)
	# the window cuts the back as it cuts a face: a shaped one slices what the painting runs to its edge with
	var shape := CardFaces.window_of(look)
	var borderless := CardFaces.borderless(look)
	var shaped := shape != "rect" and CardsLook.WINDOWS.has(shape) and not borderless
	# ...and any window cuts it to the card's shape: told how much, its border and corners stay on the card
	var cut := CardFaces.back_cut(look)
	var canvas := CardFaces.PAINTED
	var sides := cut.x > 0
	var off := cut.x if sides else cut.y
	vars.merge({"reversed": reversed, "printed": printed, "shaped": shaped,
		"window": String(CardsLook.WINDOWS.get(shape, "a plain rectangle")), "borderless": borderless,
		"cut": off > 0 and not shaped, "cut_px": off, "cut_percent": ceili(100.0 * off / (canvas.x if sides else canvas.y)),
		"cut_where": "left and right" if sides else "top and bottom", "whole_where": "top and bottom" if sides
			else "left and right",
		"seen": "%d x %d" % [canvas.x - 2 * cut.x, canvas.y - 2 * cut.y]}, true)
	return Rules.say("table/painter.back", vars)


## The cloth: a texture at its true scale ([constant CardsLook.CLOTH_PICTURE]), dry and bare.
static func surface_image(look: Dictionary, target: String) -> String:
	var vars := _look_vars(look, target)
	vars.merge({"width": int(CardsLook.CLOTH_PICTURE.x), "height": int(CardsLook.CLOTH_PICTURE.y)}, true)
	return Rules.say("table/painter.surface", vars)


## The face painted first: what the plan paints, painted onto the attached picture of [param skin] bare from its front ([method
## Skins.face_canvas]) - told what the art director sent back of the paintings before ([param sent_back]), and the table's own
## paints ([param paints], [method Skins.table_paints]) as the colors to paint with.
static func face_image(look: Dictionary, plan: Dictionary, skin: Dictionary, target: String, sent_back := PackedStringArray(),
	paints: Array = []) -> String:
	var vars := _look_vars(look, target)
	var frame: Vector2 = skin.get("frame", Vector2.ZERO)
	vars.merge({"painted": String(plan.get("painted", "")).strip_edges(),
		"premise": String(plan.get("premise", "")).strip_edges(),
		"thing": String(skin.get("thing", "")), "width_mm": roundi(frame.x), "height_mm": roundi(frame.y),
			"sent_back": Array(sent_back),
		"paints": paints}, true)
	return Rules.say("table/painter.face", vars)


## The order the picture painted first is painted in ([method TableProducer._make_layers]): what it was asked to be, on [param
## skin], the paints on the table - the picture and the bare surface go with the job.
static func face_layers(title: String, brief: String, plan: Dictionary, skin: Dictionary, paints: Array = []) -> Dictionary:
	var vars := {"painted": String(plan.get("painted", "")).strip_edges(), "thing": String(skin.get("thing", "the surface")),
		"paints": paints, "least": TableProducer.LAYERS_LEAST, "most": TableProducer.LAYERS_MOST}
	return {"system": show_context(title, brief), "prompt": Rules.say("table/art_director.layers", vars)}


## One layer of the picture painted first ([method TableProducer._make_layer]): layer [param k] of [param n], [param add] - what
## it lays, as the art director said it - painted over the picture so far, the finished picture its guide.
static func layer_image(look: Dictionary, add: String, target: String, k: int, n: int) -> String:
	var vars := _look_vars(look, target)
	vars.merge({"add": add.strip_edges(), "k": k, "n": n}, true)
	return Rules.say("table/painter.layer", vars)


## The art director's look at the face painted first ([method TableProducer._make_face_check]): what it was asked to be, on [param
## skin] - the painting and the bare surface go with the job.
static func face_check(title: String, brief: String, plan: Dictionary, skin: Dictionary) -> Dictionary:
	var vars := {"painted": String(plan.get("painted", "")).strip_edges(),
		"premise": String(plan.get("premise", "")).strip_edges(),
		"thing": String(skin.get("thing", "the surface"))}
	return {"system": show_context(title, brief), "prompt": Rules.say("table/art_director.face", vars)}


## The painting's height map: the same surface redrawn as depth, from the cloth's painting attached.
static func height_image(look: Dictionary, target: String) -> String:
	return Rules.say("table/painter.height", _look_vars(look, target))


## The room past the table, seen as [param view] says ([method CardsLook.backdrop_view]; episode 0's where it is empty): from the
## reader's eye, tilted down, and where in the picture the band the camera sees past the table falls.
static func backdrop_image(look: Dictionary, target: String, view := {}) -> String:
	var v: Dictionary = view if not view.is_empty() else CardsLook.backdrop_view(0)
	var vars := _look_vars(look, target)
	var band: Array = v.get("band", [15.0, 25.0])
	vars["lens"] = int(float(v.get("lens_mm", CardsLook.BACKDROP_LENS)))
	vars["tilt"] = roundi(float(v.get("tilt", 0.0)))
	vars["eye_cm"] = int(v.get("eye_cm", 110))
	vars["floor_m"] = "%.1f" % float(v.get("floor_m", 3.0))
	vars["horizon"] = clampi(roundi(CardsLook.backdrop_share(v, 0.0) * 100.0), 0, 100)
	vars["band_from"] = clampi(roundi(CardsLook.backdrop_share(v, float(band[0])) * 100.0), 0, 100)
	vars["band_to"] = clampi(roundi(CardsLook.backdrop_share(v, float(band[1])) * 100.0), 0, 100)
	return Rules.say("table/painter.backdrop", vars)
