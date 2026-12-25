extends "res://tests/unit_case.gd"

## The test of [Rules] - what the agents are told, read from rules/. No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=rules_unit`)
##
## - The words' own marks: a value filled in, a section kept only when its flag holds and an inverted one only
##   when it does not, a tag alone on its line taking its line with it - each against the other side.
## - A part's lines: wrapped lines are one line and the spaces a line starts with are dropped; a blank line is kept and several
##   are one; a list's items are a line each after a blank line, and a line starting so inside a paragraph is only wrapped; a
##   fenced block is as written, its fences not sent; sections round whole lines, several flags opened on one line, a list
##   walked, a block the code gives, another part taken in, a comment naming tags left out, a value's own blank lines kept -
##   with the flag on and off.
## - What cannot be read is refused, its line named: a section never closed or closed by another's name, a section not closed
##   in its own paragraph, words before the first heading, a heading that is no name, a part written twice, a fence and a
##   comment never closed. Control: the fixture itself reads.
## - Every rules file reads; every `{{> part}}` names a part that is written (control: one naming none is found); a tool is its
##   `label` and `blurb` and its `args`, and an entry of `replies` or `job` is a part, never a map (controls: a tool with no
##   blurb, and a reply with entries of its own, are found).
## - Words past a part: an entry of a map said and filled, a job's words ([method Rules.job]), another part taken into an
##   entry; controls: a map said as words, and an entry not written, are each said in [member Rules.missing].
## - Every prompt renders whole: the producer, the designer, the set dresser (with tools and without), the prop refiner, the table
##   refiner, a reader's
##   intro, card and close, every picture, what Grok is told beside them, and an episode's YouTube tags and
##   painted thumbnail, the pop-up book's paper engineer (told its cover and to begin with it), over a fixture plan, leave
##   nothing unfilled ([member Rules.missing] empty, no `{{`
##   left); control: a part asked for a name nobody gives is said.
## - The rules are every show's: no word of any rules file, a flag's name included, names a kind of card
##   (tarot, its arcana, its suits), a kind of work (alchemy, a potion, baking, a jigsaw), a game or a kind of
##   painting, and no prompt rendered over a fixture that names none says one (controls: a part that says
##   "tarot" or "potion" is found). The work's prompts (the producer told of work, the set dresser given the
##   plan's work, the puppeteer with tools and without, a reader's work passage, an intro and a close with
##   acts) render whole.

const FixtureDeck := preload("res://tests/fixture_deck.gd")
## What only a kind of card's own show may say: the rules name none of them.
const KINDS := ["tarot", "arcana", "rider-waite", "pentacle"]
## ...and what only a kind of work's own show may say.
const WORKS := ["alchemy", "alchemist", "potion", "cauldron", "baking", "bakery", "jigsaw", "dragon", "brick", "lego",
	#...and no game (next/tabletop.md): a game is a brief's, never a rule's
	"dungeon", "goblin", "wizard", "warhammer", "pathfinder", "hit points", "armor class", "d20", "spell slot", "initiative",
	#...and no kind of painting: what a surface is painted with is the brief's
	"makeup", "make-up", "clown", "joker", "lipstick", "eyeliner", "greasepaint"]

## A rules file made for the test: every way a part's lines are read.
const LINES := """{{! A fixture: {{name}} is given, and {{#on}} is a flag,
over two lines. }}
# top

the top part

# lines

A paragraph wrapped
   over lines, - not a list
1. nor this.

- one
  wrapped
- two {{name}}
* three

After the list.


{{! Why the next lines are there. }}
{{#on}}{{^off}}
both
{{/off}}{{/on}}
{{^on}}
neither
{{/on}}
```
  {"k": 1,
    "deep": "{{name}}"}
```
{{#each list}}
- {{x}}
{{/each}}
{{block}}
{{> top}}
last{{#on}}
on{{/on}}
"""
## What cannot be read, each with a word of what is said of it.
const REFUSED := [
	["# p\n\n{{#on}}\nx\n", "never closed"],
	["# p\n\n{{#on}}\nx\n{{/off}}\n", "closes `on`"],
	["# p\n\n{{/on}}\n", "closes nothing"],
	["# p\n\na {{#on}}b\n\nc{{/on}}\n", "its own lines"],
	["words\n\n# p\n", "before the first heading"],
	["# two words\n\nx\n", "no name"],
	["# p\n\nx\n\n# p\n\ny\n", "twice"],
	["# p\n\n```\nx\n", "fenced block is never closed"],
	["# p\n\n{{! why\nx\n", "comment is never closed"],
	["# p\n\na {{> q}} b\n", "stand alone"],
]
## A rules file made for the test: words past a part.
const WORDS := """# top

the top part

# tools.look.label

Look

# tools.look.blurb

b

# replies.hi

hi {{name}}

# replies.both

{{#on}}
on
{{/on}}
{{> top}}

# job.again

make {{what}} again

# job.asks

it asks
"""

var _fails := 0


func _init() -> void:
	AgentsHere.register()
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	for check: Variant in [_marks, _lines, _refused, _files, _word_maps, _every_show, _prompts]:
		var done: Variant = (check as Callable).call()
		_ok(done == true, "%s stopped part way (a script error - see above)" % (check as Callable).get_method())
	print("rules_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


func _marks() -> bool:
	Rules.clear()
	var v := {"name": "Moth", "on": true, "off": false, "blank": ""}
	_ok(Rules.fill("hi {{name}}", v) == "hi Moth", "a value is not filled in")
	_ok(Rules.fill("a{{#on}}b{{/on}}c{{#off}}d{{/off}}", v) == "abc", "a section ignores its flag")
	_ok(Rules.fill("a{{^on}}b{{/on}}c{{^off}}d{{/off}}", v) == "acd", "an inverted section ignores its flag")
	_ok(Rules.fill("a{{#blank}}b{{/blank}}{{^blank}}e{{/blank}}", v) == "ae", "an empty text is not false")
	_ok(Rules.fill("{\n{{#on}}\n  x,\n{{/on}}\n  y", v) == "{\n  x,\n  y", "a tag alone on its line keeps its line")
	_ok(Rules.fill("{\n{{#off}}\n  x,\n{{/off}}\n  y", v) == "{\n  y", "a section off leaves its lines")
	_ok(Rules.missing.is_empty(), "filled with nothing missing, yet said: %s" % str(Rules.missing))
	_ok(Rules.fill("{{nobody}}", v, "t") == "{{nobody}}" and Rules.missing.size() == 1, "a name nobody gives is not said")
	Rules.clear()
	return true


func _lines() -> bool:
	Rules.clear()
	_ok(Rules.hold("fixture/lines", LINES).is_empty(), "the fixture is refused: %s" % Rules.hold("fixture/lines", LINES))
	var v := {"name": "Moth", "on": true, "off": false, "list": [{"x": "1"}, {"x": "2"}], "block": ["a", "b"]}
	var before := "A paragraph wrapped over lines, - not a list 1. nor this.\n\n- one wrapped\n- two Moth\n* three\n\n" \
		+ "After the list.\n\n"
	var after := "\n  {\"k\": 1,\n    \"deep\": \"Moth\"}\n- 1\n- 2\na\nb\nthe top part\n"
	var said := Rules.say("fixture/lines.lines", v)
	_ok(said == before + "both" + after + "last on", "a part's lines read %s" % said.c_escape())
	v["on"] = false
	said = Rules.say("fixture/lines.lines", v)
	_ok(said == before + "neither" + after + "last", "with the flag off they read %s" % said.c_escape())
	v["name"] = "x\n\n\ny"
	_ok(Rules.say("fixture/lines.lines", v).contains("- two x\n\n\ny\n* three"), "a value's own blank lines are not kept")
	var written := Rules.written("fixture/lines.lines")
	_ok(written.begins_with("A paragraph wrapped over lines, - not a list 1. nor this.\n\n- one wrapped\n- two {{name}}"),
		"a part as written reads %s" % written.c_escape())
	_ok(Rules.missing.is_empty(), "read with nothing missing, yet said: %s" % str(Rules.missing))
	Rules.clear()
	return true


func _refused() -> bool:
	for row: Array in REFUSED:
		var got := Rules.parse(String(row[0]))
		_ok(String(got["error"]).contains(String(row[1])) and String(got["error"]).begins_with("line ")
			and (got["parts"] as Dictionary).is_empty(),
			"%s is not refused as \"%s\": %s" % [String(row[0]).c_escape(), row[1], got["error"]])
	return true


func _files() -> bool:
	Rules.clear()
	var files := _rules_files("res://rules")
	_ok(files.size() >= 6, "%d rules files" % files.size())
	for f in files:
		var name: String = f.trim_prefix("res://rules/").trim_suffix(Rules.EXT)
		var got := Rules.parse(FileAccess.get_file_as_string(f))
		_ok(String(got["error"]).is_empty(), "%s cannot be read: %s" % [name, String(got["error"])])
		for problem in _file_problems(got["parts"]):
			_ok(false, "%s: %s" % [name, problem])
	_ok(Rules.missing.is_empty(), "the files' own parts taken in are all written: %s" % str(Rules.missing))
	# the control: a part taken in that is not there
	_ok(_file_problems(Rules.parse("# p\n\n{{> nowhere}}\n")["parts"]).size() == 1, "a missing part taken in was not found")
	# ...a tool with no blurb, and a reply with entries of its own
	_ok(_file_problems(Rules.parse("# tools.look.label\n\nLook\n")["parts"]).size() == 1
		and _file_problems(Rules.parse("# replies.a.b\n\nc\n")["parts"]).size() == 1,
		"a tool with no blurb, or a reply that is a map, was not found")
	return true


## Words past a part, over a fixture file.
func _word_maps() -> bool:
	Rules.clear()
	_ok(Rules.hold("fixture/words", WORDS).is_empty(), "the fixture is refused")
	_ok(Rules.say("fixture/words.replies.hi", {"name": "Moth"}) == "hi Moth", "an entry of a map is not said, filled")
	_ok(Rules.say("fixture/words.replies.both", {"on": true}) == "on\nthe top part",
		"a part taken into an entry is not a part of the file")
	_ok(Rules.job("fixture/words", "again", {"what": "it"}) == "make it again"
		and Rules.job("fixture/words", "asks") == "it asks", "a job's words are not read")
	_ok(Rules.written("fixture/words.tools.look.label") == "Look"
		and Array(Rules.names("fixture/words.tools.look")) == ["label", "blurb"]
		and Rules.has("fixture/words.tools") and not Rules.has("fixture/words.nobody"), "a tool's words are not found")
	_ok(Rules.missing.is_empty(), "words read with nothing missing, yet said: %s" % str(Rules.missing))
	# the controls: a map is no words, and an entry not written is said
	_ok(Rules.say("fixture/words.replies").is_empty() and Rules.missing.size() == 1, "a map said as words was not refused")
	_ok(Rules.say("fixture/words.replies.nobody").is_empty() and Rules.missing.size() == 2
		and Rules.missing[1].contains("replies.nobody"), "an entry not written was not said: %s" % str(Rules.missing))
	Rules.clear()
	return true


## The rules are every show's: every word of every file, flags' names with them (a comment is the reason, not a rule,
## and is not read).
func _every_show() -> bool:
	for f in _rules_files("res://rules"):
		var words := _words(Rules.parse(FileAccess.get_file_as_string(f))["parts"])
		for hit in _named(words, KINDS):
			_ok(false, "%s names a kind of card: %s" % [f.trim_prefix("res://rules/"), hit])
		# NOR A kind of work
		for hit in _named(words, WORKS):
			_ok(false, "%s names a kind of work: %s" % [f.trim_prefix("res://rules/"), hit])
	# the control: a part that says it, in a flag and in its words
	_ok(_named(_words(Rules.parse("# p\n\na line\n{{^tarot}}\na Rider-Waite deck\n{{/tarot}}\n")["parts"]), KINDS).size() == 2,
		"a part naming tarot was not found")
	_ok(_named(_words(Rules.parse("# p\n\nstir the potion\n")["parts"]), WORKS).size() == 1,
		"the control: a part naming a potion was not found")
	return true


## Every word of [param parts] (a file's, by name): each line, and each name a tag takes.
func _words(parts: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in parts:
		_piece_words((parts[key] as Rules.Part).pieces, out)
	return out


func _piece_words(pieces: Array[Rules.Piece], out: PackedStringArray) -> void:
	for p in pieces:
		if p.kind != Rules.BLANK:
			out.append(p.text)
		_piece_words(p.kids, out)


## Each of [param texts] naming one of [param words].
func _named(texts: PackedStringArray, words: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for v in texts:
		for k: String in words:
			var at := v.to_lower().find(k)
			if at >= 0:
				out.append("%s, in \"...%s...\"" % [k, v.substr(maxi(0, at - 30), 70).replace("\n", " ")])
				break
	return out


## What is wrong with a file's [param parts] past reading: a part taken in that is not written, a tool without its words,
## an entry of `replies` or `job` with entries of its own.
func _file_problems(parts: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var tools := {}
	for key: String in parts:
		var names := key.split(".")
		if names[0] == "tools":
			if names.size() < 3 or not (names[2] in ["label", "blurb", "args"]) or (names[2] == "args") != (names.size() > 3):
				out.append("`%s` is no word of a tool (its `label`, its `blurb`, `args.<path>`)" % key)
			else:
				tools[names[1]] = (tools.get(names[1], []) as Array) + [names[2]]
		elif names[0] in ["replies", "job"] and names.size() != 2:
			out.append("`%s` is a map, not words" % key)
		var taken := PackedStringArray()
		_taken((parts[key] as Rules.Part).pieces, taken)
		for path in taken:
			if not (Rules.has(path) if path.contains("/") else parts.has(path)):
				out.append("`%s` takes in \"%s\", which is not a part" % [key, path])
	for tool: String in tools:
		for k: String in ["label", "blurb"]:
			if not (tools[tool] as Array).has(k) or (parts["tools.%s.%s" % [tool, k]] as Rules.Part).pieces.is_empty():
				out.append("the tool \"%s\" has no %s" % [tool, k])
	return out


func _taken(pieces: Array[Rules.Piece], out: PackedStringArray) -> void:
	for p in pieces:
		if p.kind == Rules.PARTIAL:
			out.append(p.text)
		_taken(p.kids, out)


func _rules_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(Rules.EXT):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_rules_files(dir.path_join(d)))
	return out


## Every prompt over a fixture plan: nothing left unfilled.
func _prompts() -> bool:
	Rules.clear()
	var look := {"deck_name": "The Test Deck", "deck_style": "ink and wash", "palette": ["#112233", "#ddeeff"],
		"card_back": "a star",
		"surface": "linen", "setting": "a kitchen", "light": {"kind": "a lamp"}, "candles": 2, "page": "ledger"}
	var plan := {"episode_title": "An Episode", "audience": "you", "topic": "a topic", "premise": "an angle",
		"reader_mood": "calm",
		"running_bit": "a bit", "look": look, "spread": {"name": "Three", "positions": [{"name": "past", "asks": "what was"},
			{"name": "now", "asks": "what is", "comes": "swept"}, {"name": "next", "asks": "what comes", "comes": "swept"}]}}
	var card := {"name": "The Moth", "group": "Night", "meaning": "a leap", "art": "a cliff", "reversed": true, "jumper": false,
		"booklet": {"keywords": ["a", "b"], "upright": "up", "reversed": "down"}}
	var texts: Array[String] = []
	for chooses: Variant in [false, true]:
		texts.append(PaperEpisode.of("table", {},
			{"seed": 7, "deck": FixtureDeck.cards().slice(0, 12), "chooses": chooses}).asked("plan"))
	_ok(String(texts[0]).contains("`text` \"front\""), "the producer can choose details on the front")
	for text: Variant in ["booklet", "back", "front"]:
		texts.append(PaperEpisode.designing(look, card, true, [], text))
	var front_prompt := String(texts[texts.size() - 1])
	_ok(front_prompt.contains("PRINTED WITH THE ART ON ITS FRONT") and front_prompt.contains("shared artwork"),
		"the designer is told how to write a card with front details and a shared back")
	var known := {"room_seen": 1, "byline": "by me",
		"nights": [{"things": ["a bell"], "air": ["fog"], "furniture": "a table", "light": "a light"}]}
	for tools: bool in [false, true]:
		texts.append(PaperEpisode.dressed(plan, 7, tools, known))
	# a prop refined (table/prop_refiner.md), the prop language shared with the set dresser
	var refine_vars := {"name": "a cup", "line": "a clay cup", "spec": "{}", "direction": "taller", "props": Props.describe(),
		"max_parts": Props.MAX_PARTS, "cardless": true, "tools": false, "pictured": true,
		"ornaments": [{"name": "fine scrolls", "words": "a running border of thin scrolls"}],
		"textures": [{"name": "knapped flint", "words": "the scallops of a struck flint"}]}
	var language := Rules.say("table/set_dresser.thing_language", refine_vars)
	texts.append(Rules.say("table/prop_refiner.system", {"name": "a cup", "language": language, "working": false,
		"in_scene": false, "tools": true}))
	_ok(String(texts.back()).contains("\"fine scrolls\": a running border of thin scrolls"),
		"the prop refiner is told the ornaments kept in the library")
	_ok(String(texts.back()).contains("\"knapped flint\": the scallops of a struck flint")
		and String(texts.back()).contains("`mottle`")
		and String(texts.back()).contains("chipped:"), "...and the textures kept, the surface's fields and the built-in textures")
	# ...shown what it made, as built, before the version is kept
	var made_vars := refine_vars.merged({"made": true, "has_adrift": true,
		"adrift": "- \"bead row\": 9 of its 16 copies touch no other part"})
	texts.append(Rules.say("table/prop_refiner.made", made_vars))
	_ok(String(texts.back()).contains("AS BUILT") and String(texts.back()).contains("9 of its 16 copies")
		and String(texts.back()).contains("answer {}")
		and String(texts.back()).contains("which is the ring's MIDDLE"),
		"the prop refiner is shown what it made, told what touches nothing and where a ring's middle is, and may leave it")
	_ok(not Rules.say("table/prop_refiner.made",
		refine_vars.merged({"has_adrift": false, "adrift": ""})).contains("Measured as built"),
		"control: with nothing adrift, nothing is said to be measured")
	# the table refined (table/table_refiner.md), the set dresser's table vocabulary with it
	var refined := ShowProducer.new(PaperEpisode.of("table",
		{"plan": plan, "table": {"top": {"shape": "rect"}, "materials": {"the oak": {}}}}), {})
	var tref := AskedSteps.of(refined).change_asked("table", "a darker top")
	texts.append(String(tref["system"]) + "\n" + String(tref["prompt"]))
	_ok(String(texts.back()).contains("a darker top") and String(texts.back()).contains("\"the oak\"")
		and String(texts.back()).contains("pedestal"),
		"the table refiner is told the table, its materials and the table's vocabulary")
	for step: Variant in ["intro", "1", "2", "close"]:
		var upto := 0 if step == "intro" else (3 if step == "close" else int(step))
		texts.append(PaperEpisode.passage("Show", "a brief", plan, step, ["hello"], [card, card, card].slice(0, upto), 3, true,
			[], [], ["Moth"]).prompt_of())
	var front_plan := plan.duplicate(true)
	front_plan["staging"] = {"source": "box", "text": "front"}
	front_plan["inventory"] = {"count": 12, "printings": {"": 12}}
	var front_reader := String(PaperEpisode.passage("Show", "a brief", front_plan, "1", ["hello"], [card], 3, true, [], [],
		["Moth"]).prompt_of())
	_ok(front_reader.contains("share the front") and not front_reader.contains("<back>"),
		"the reader sees the details on the front")
	_ok(front_reader.contains("12 cards in all") and front_reader.contains("Usually do not mention the total"),
		"the reader can check the story against the box without announcing a count")
	texts.append(PaperEpisode.card_drawn(look, card, "a cliff", true, 2))
	# ...a painting sent back, a designer shown the cards before it, the art director, a reader of a card
	# read with the ones down whose painting falls short
	texts.append(PaperEpisode.card_drawn(look, card, "a cliff", true, 2, ["the wing is missing"]))
	texts.append(PaperEpisode.designing(look, card, true, [], "booklet", [{"k": 1, "name": "The Owl", "art": "an owl"}]))
	for earlier: Variant in [0, 1, 2]:
		texts.append(PaperEpisode.drawn_in(look, "check:2",
			{"drawn_k": card, "cards_before": range(int(earlier)), "on_back": true}))
	texts.append(PaperEpisode.passage("Show", "a brief", plan, "2", ["hello"], [card, card], 3, true, [], [], ["Moth"], true,
		true, ["the wing is missing"]).prompt_of())
	#The work at the table: a plan with work, its set dresser, its puppeteer with tools and
	#without, a work passage and an intro and a close done over acts
	var worked := plan.duplicate(true)
	worked["work_intro"] = "the kettle is filled"
	worked["work_close"] = "the cups are set out"
	((worked["spread"] as Dictionary)["positions"][1] as Dictionary)["work"] = "a leaf is dropped into the cup"
	var acts := [{"name": "drop-leaf", "about": "a leaf is dropped into the cup", "length": 4.0, "under": false},
		{"name": "stir", "about": "the tea is stirred", "length": 12.0, "under": true}]
	texts.append(PaperEpisode.dressed(worked, 7, true, known))
	_ok(String(texts[texts.size() - 1]).contains("THE WORK.") and not String(texts[5]).contains("THE WORK."),
		"the set dresser is told the plan's work (and, the control, not when there is none)")
	var cup := {"parts_now": "- \"a cup\": stands at [0, 0] cm"}
	for tools: Variant in [null, DraftTools.of("acts", "")]:
		texts.append(PaperEpisode.drawn_in({}, "acts", cup.merged({"hand_drawn": [card, card, card]}),
			{"seed": 7, "tools": tools}, {"plan": worked}))
		_ok(String(texts[texts.size() - 1]).contains("`watch`") == (tools != null),
			"the puppeteer is told its tools only if it has them")
	# What is built, designed first ([AssemblyModel]): the modeler told how a model is written and what this one is, and
	# whoever comes after told what it is
	var building := worked.duplicate(true)
	building["assembly"] = true
	building["build"] = "a tall thing with a door"
	for looks: Variant in [0, 24]:
		var words: String = PaperEpisode.drawn_in({}, "model", {"nights": [{"model": "a barn"}] if looks > 0 else []},
			{"seed": 7, "tools": DraftTools.of("model", ProjectSettings.globalize_path("user://rules_unit")) if looks > 0
				else null}, {"plan": building})
		texts.append(words)
		_ok(words.contains("a tall thing with a door") and words.contains("THE SHAPES") and words.contains("land:"),
			"the modeler is told what to design and how it is written")
		_ok(words.contains("`shape`") == (looks > 0), "and its tools only if it has them")
	Files.remove_tree(ProjectSettings.globalize_path("user://rules_unit"))
	_ok(String(texts[texts.size() - 1]).contains("a barn") and not String(texts[texts.size() - 2]).contains("a barn"),
		"and what earlier episodes built, where there are any")
	building["model_words"] = "THE MODEL: a tall thing. 500 parts."
	var staged := PaperEpisode.drawn_in({}, "acts", cup.merged({"model_words": building["model_words"]}), {"seed": 7},
		{"plan": building})
	texts.append(staged)
	_ok(staged.contains("THE MODEL: a tall thing") and staged.contains("ALREADY DESIGNED") and staged.contains("- build (")
		and not staged.contains("- put ("), "a puppeteer with a model stages it, and is not asked to design it")
	building.erase("model_words")
	var undesigned := PaperEpisode.drawn_in({}, "acts", cup, {"seed": 7}, {"plan": building})
	_ok(undesigned.contains("- put (") and not undesigned.contains("ALREADY DESIGNED"),
		"control: one with no model writes what goes where")
	building["model_words"] = "THE MODEL: a tall thing. 500 parts."
	var saying: String = PaperEpisode.passage("Show", "a brief", building, "intro", [], [], 0, false, [], [], [], true, false, [],
		[]).prompt_of()
	texts.append(saying)
	_ok(saying.contains("THE MODEL: a tall thing"), "and the reader is told what the viewer is watching come together")
	texts.append(PaperEpisode.passage("Show", "a brief", worked, "work:2", ["hello"], [card, card], 3, false, [], [], ["Moth"],
		true, false, [], acts).prompt_of())
	var work_words := String(texts[texts.size() - 1])
	_ok(work_words.contains("the work begins at the table") and work_words.contains("drop-leaf")
		and not work_words.contains("HOW EARLIER EPISODES MET"),
		"a work passage is not told its acts as the work it talks through")
	for step: Variant in ["intro", "close"]:
		texts.append(PaperEpisode.passage("Show", "a brief", worked, step, ["hello"],
			[card, card, card].slice(0, 0 if step == "intro" else 3), 3, false, [], [], ["Moth"], true, false, [],
			acts).prompt_of())
	texts.append(PaperEpisode.back_drawn(look, true, true))
	#a symmetric back is never made by blending the picture with its half turn; the control is a back that is not
	#asked to be symmetric
	var symmetric := PaperEpisode.back_drawn(look)
	_ok(symmetric.contains("EXACTLY SYMMETRIC") and symmetric.contains("NEVER make it symmetric by blending"),
		"a back asked to be symmetric is told never to blend the picture with a rotated copy")
	_ok(not PaperEpisode.back_drawn(look, false).contains("blending"),
		"control: a back not asked to be symmetric is not told about blending")
	#a back cut to a shaped window is told to keep its marks off the edge; the control is a plain rectangle
	var arched := look.duplicate(true)
	arched["frame"] = {"window": "arch"}
	var shaped_back := PaperEpisode.back_drawn(arched)
	_ok(shaped_back.contains("an arched window") and shaped_back.contains("outer sixth"),
		"a back cut to an arch is told the window and to keep its marks inside it")
	_ok(not PaperEpisode.back_drawn(look).contains("outer sixth"),
		"control: a back with a plain rectangle window is not told to keep clear of its edge")
	#A back is told what the card's shape cuts off it. Numbers worked by hand from the card's size and window, so
	#a change to how a back is drawn cannot carry the prompt along with it
	var told := func(card_size: String, frame: Dictionary) -> String:
		var cut_look := look.duplicate(true)
		cut_look["card_size"] = card_size
		cut_look["frame"] = frame
		return PaperEpisode.back_drawn(cut_look)
	var bare_tall: String = told.call("large", {"style": "borderless"})
	_ok(bare_tall.contains("cuts 64 pixels (about 7%) off the canvas's left and right and nothing off its top and bottom")
		and bare_tall.contains("the middle 896 x 1536 is ever seen"),
		"a borderless 70 x 120 back is told 64 pixels come off each side: %s"
			% str(PrintedFace.of({"card_size": "large", "frame": {"style": "borderless"}}).back_cut()))
	var bare_short: String = told.call("trading", {"style": "borderless"})
	_ok(bare_short.contains("cuts 51 pixels (about 4%) off the canvas's top and bottom and nothing off its left and right"),
		"a borderless trading card's back is told 51 pixels come off each end, not its sides")
	_ok((told.call("large", {"style": "line"}) as String).contains("cuts 88 pixels (about 9%) off the canvas's left and right"),
		"a framed back is told what its narrower window cuts: 88 pixels a side")
	# ...and never told one thing by the design and another by the format
	_ok(not bare_tall.contains("no outer border") and bare_tall.contains("no border or frame the design above does not name"),
		"a back whose design names a border is not told it may have none")
	# the controls: a shaped window keeps its own, wider rule; a picture the place's own shape is cut by nothing
	_ok(not shaped_back.contains("THE CARD IS NOT THE SHAPE"), "control: a back cut to an arch keeps to the arch's rule alone")
	_ok(PictureFit.cover(Vector2(1024.0, 1536.0), Vector2(560.0, 840.0)) == Rect2(0.0, 0.0, 1024.0, 1536.0),
		"control: a card the canvas's own shape would cut nothing")
	texts.append(PaperEpisode.drawn_in(look, "image:surface"))
	texts.append(PaperEpisode.drawn_in(look, "image:height"))
	texts.append(PaperEpisode.drawn_in(look, "image:backdrop"))
	texts.append(Rules.say("table/show.context", {"title": "Show", "brief": "a brief"}))
	# what Grok is told beside them: a writer's pictures, the painter's system prompt and its references
	var shown := "res://project.godot"
	texts.append(TextGen.Grok.compose({"dir": "/x", "prompt": texts[6],
		"images": [{"path": shown, "label": "The card:"}]})["message"])
	texts.append(Rules.say("agents/grok.painter"))
	texts.append(ImageGen.Grok.compose({"dir": "/x", "prompt": PaperEpisode.card_drawn(look, card, "a cliff", true, 2),
		"refs": [shown, shown]})["message"])
	# what the YouTube card's step tells the show's writer of an episode, for its tags
	var tags_prompt: Dictionary = (load("res://src/export/youtube_tags.gd") as GDScript).call("prompt", "Show", "An Episode",
		"a description", PackedStringArray(["a", "b"]), "the words of a reading")
	texts.append(String(tags_prompt["system"]) + "\n" + String(tags_prompt["prompt"]))
	# ...and for its description, held against the show's
	var said_prompt: Dictionary = (load("res://src/export/youtube_description.gd") as GDScript).call("prompt", EpisodeFeed.new())
	texts.append(String(said_prompt["system"]) + "\n" + String(said_prompt["prompt"]))
	# ...and of its painted thumbnail: the writer shown the episode's pictures, and the painter
	var Thumb: GDScript = load("res://src/export/youtube_thumbnail.gd")
	var thumb_prompt: Dictionary = Thumb.call("prompt", "Show", "An Episode", "a description", "the words of a reading",
		PackedStringArray([shown]))
	texts.append(String(thumb_prompt["system"]) + "\n" + String(thumb_prompt["prompt"]))
	texts.append(Thumb.call("painting", {"picture": "a lantern on a table", "words": "THE END", "after": [shown]}, false))
	# A likeness's agent (rules/likeness/): the audit of a set, whole, over a made set
	var a_set := {"id": "set-x", "minutes": 12.5, "shots": [{"vid": "v", "n": 0}, {"vid": "v", "n": 1}]}
	for more: Variant in [false, true]:
		var au := ActorPrompts.audit("An Actor", a_set, more)
		texts.append(String(au["system"]) + "\n" + String(au["prompt"]))
	var re := ActorPrompts.rest("An Actor", 12)
	texts.append(String(re["system"]) + "\n" + String(re["prompt"]))
	_ok((ActorPrompts.land_rest({"rest": [3, 3, 0, 13, 1.0]}, 12)["rest"] as Array) == [2, 0]
		and ActorPrompts.land_rest({"stills": [1]}, 12).has("error"), "the answer of At rest was not made sound")
	# a delivery's designer (rules/voice/delivery.md), told what it tunes as its Lab tells it, with tools and without
	var dd := DeliveryDesign.new("user://rules_check_delivery", "excited")
	dd.words_of = func() -> String: return "The king laughed."
	for tools: Variant in [true, false]:
		texts.append(WriterChat.system_of(dd.about(), tools, "voice/delivery") + "\n"
			+ WriterChat.first_message(dd.about(), DeliveryDesign.text_of(DeliveryBank.spec_of_name("excited")), "livelier", "",
				"", "voice/delivery"))
	# the pop-up book's paper engineer (rules/popup/engineer.md): told its cover and scenes as its tools say them, what a good
	# cover is, and to begin its rounds with it
	var pop_doc := "---\ntitle: A Book\nbook: A Book\nauthor: Someone\n---\n\n<!-- image (cover): a lantern -->\n\n" \
		+ "<!-- spread: a field at dusk -->\n\nThe words of a scene.\n"
	var pop_vars := {"title": "A Book", "scenes": LayeredDesign.told("popup", {}, pop_doc, Illustrations),
		"cover": LayeredDesign.cover_told("popup", {}, pop_doc, Illustrations),
		"most": LayeredDesign.of("popup").most, "fold": 72, "words_z": "0.16", "style": "ink and wash"}
	var pop_told := Rules.say("popup/engineer.system", pop_vars) + "\n" + Rules.say("popup/engineer.prompt", pop_vars)
	texts.append(pop_told)
	_ok(pop_told.contains("Title: A Book") and pop_told.contains("Author: Someone") and pop_told.contains("\"a lantern\"")
		and pop_told.contains("THE COVER") and pop_told.contains("`look_cover`") and pop_told.contains("Begin with the cover"),
		"the paper engineer is not told its cover, what a good one is, or to begin with it")
	_ok(Rules.missing.is_empty(), "rendering every prompt left these unfilled: %s" % str(Rules.missing.slice(0, 6)))
	for t: Variant in texts:
		_ok(_named([String(t)], KINDS).is_empty(), "a prompt over a fixture naming no kind of card names one: %s"
			% ", ".join(_named([String(t)], KINDS)))
	for t: Variant in texts:
		_ok(not String(t).contains("{{") and String(t).length() > 200, "a prompt with a mark left in it, or empty: %s"
			% String(t).left(120))
	# the control: a part asked for with a name nobody gives
	Rules.clear()
	Rules.say("table/set_dresser.box", {"box_x": 15, "box_z": 22})
	_ok(Rules.missing.size() == 1 and Rules.missing[0].ends_with("box_y"), "a name nobody gave was not said: %s"
		% str(Rules.missing))
	Rules.clear()
	return true
