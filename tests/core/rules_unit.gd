extends "res://tests/unit_case.gd"

## The test of [Rules] - what the agents are told, read from rules/ - and of the block scalars [MiniYaml] reads
## them with. No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=rules_unit`)
##
## - Every rules file parses, is a map of parts, and every item is a line, an empty line or a map of known keys
##   (when, say, insert, include, each); every `include` names a part that exists (control: a file naming one
##   that does not is found). A part that is a map is `tools` (each tool its `label` and `blurb` words, and `args` each
##   argument's), `replies` or `job` (each entry a part, never a map), or words by name, each entry a part, maps within it too
##   (a tool served for every toolset) - controls: a tool with no blurb, and a reply that is a map, are found.
## - Words past a part: an entry of a map part said and filled, a job's words ([method Rules.job]), an include inside one naming
##   a part of the file; controls: a map said as words, and an entry not written, are each said in [member Rules.missing].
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
## - The words' own marks: a value filled in, a section kept only when its flag holds and an inverted one only
##   when it does not, a list of lines walked, a tag alone on its line taking its line with it, a flag on an
##   item and its negation - each against the other side.
## - Block scalars: `>-` folds lines with spaces and keeps a blank line as a break, `|` keeps lines and one final
##   break, a `#` inside one is text and `...` indented is text; controls: `|+` is refused, and `...` at the
##   start of a line is still a document's end.

const FixtureDeck := preload("res://tests/fixture_deck.gd")
## What only a kind of card's own show may say: the rules name none of them.
const KINDS := ["tarot", "arcana", "rider-waite", "pentacle"]
## ...and what only a kind of work's own show may say.
const WORKS := ["alchemy", "alchemist", "potion", "cauldron", "baking", "bakery", "jigsaw", "dragon", "brick", "lego",
	#...and no game (next/tabletop.md): a game is a brief's, never a rule's
	"dungeon", "goblin", "wizard", "warhammer", "pathfinder", "hit points", "armor class", "d20", "spell slot", "initiative",
	#...and no kind of painting: what a surface is painted with is the brief's
	"makeup", "make-up", "clown", "joker", "lipstick", "eyeliner", "greasepaint"]

var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	for check: Variant in [_blocks, _marks, _files, _word_maps, _every_show, _prompts]:
		var done: Variant = (check as Callable).call()
		_ok(done == true, "%s stopped part way (a script error - see above)" % (check as Callable).get_method())
	print("rules_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


func _blocks() -> bool:
	var got := MiniYaml.parse("a: >-\n  one two\n  three #not a comment\n\n  four\nb: |\n  x\n    y\nc:\n  - >-\n    ...and on\n  # a comment\n  - plain\n")
	_ok(bool(got["ok"]), "block scalars refused: %s" % String(got["error"]))
	if bool(got["ok"]):
		var d: Dictionary = got["data"]
		_ok(String(d["a"]) == "one two three #not a comment\nfour", "folded: %s" % str(d["a"]))
		_ok(String(d["b"]) == "x\n  y\n", "literal: %s" % str(d["b"]))
		_ok(d["c"] is Array and (d["c"] as Array).size() == 2 and String(d["c"][0]) == "...and on", "a list of blocks: %s"
			% str(d["c"]))
	_ok(not bool(MiniYaml.parse("a: |+\n  x\n")["ok"]), "a keep-chomping block was read")
	_ok(not bool(MiniYaml.parse("a: 1\n...\n")["ok"]), "a document's end at the start of a line was read as text")
	return true


func _marks() -> bool:
	Rules.clear()
	var v := {"name": "Moth", "on": true, "off": false, "list": [{"x": "1"}, {"x": "2"}], "blank": ""}
	_ok(Rules.fill("hi {{name}}", v) == "hi Moth", "a value is not filled in")
	_ok(Rules.fill("a{{#on}}b{{/on}}c{{#off}}d{{/off}}", v) == "abc", "a section ignores its flag")
	_ok(Rules.fill("a{{^on}}b{{/on}}c{{^off}}d{{/off}}", v) == "acd", "an inverted section ignores its flag")
	_ok(Rules.fill("a{{#blank}}b{{/blank}}{{^blank}}e{{/blank}}", v) == "ae", "an empty text is not false")
	_ok(Rules.fill("{\n{{#on}}\n  x,\n{{/on}}\n  y", v) == "{\n  x,\n  y", "a tag alone on its line keeps its line")
	_ok(Rules.fill("{\n{{#off}}\n  x,\n{{/off}}\n  y", v) == "{\n  y", "a section off leaves its lines")
	_ok(Rules.missing.is_empty(), "filled with nothing missing, yet said: %s" % str(Rules.missing))
	_ok(Rules.fill("{{nobody}}", v, "t") == "{{nobody}}" and Rules.missing.size() == 1, "a name nobody gives is not said")
	Rules.clear()
	var items := [{"when": "on", "say": "yes"}, {"when": "!on", "say": "no"}, {"when": ["on", "!off"], "say": "both"},
		{"each": "list", "say": "- {{x}}"}, "", {"insert": "name"}]
	_ok(Rules._render(items, v, "t.p") == "yes\nboth\n- 1\n- 2\n\nMoth", "the items read %s"
		% Rules._render(items, v, "t.p").c_escape())
	return true


func _files() -> bool:
	Rules.clear()
	var files := _rules_files("res://rules")
	_ok(files.size() >= 6, "%d rules files" % files.size())
	for f in files:
		var name: String = f.trim_prefix("res://rules/").trim_suffix(".yaml")
		var got := MiniYaml.parse(FileAccess.get_file_as_string(f))
		_ok(bool(got["ok"]) and got["data"] is Dictionary, "%s does not parse: %s" % [name, String(got["error"])])
		if not bool(got["ok"]):
			continue
		var data: Dictionary = got["data"]
		for part: Variant in data:
			for problem in _part_problems(data, data[part], String(part)):
				_ok(false, "%s.%s: %s" % [name, part, problem])
	# the control: an include of a part that is not there
	var bad := {"p": [{"include": "nowhere"}]}
	_ok(not _part_problems(bad, bad["p"]).is_empty(), "an include of a missing part was not found")
	# ...a tool with no blurb, and a reply that is a map
	var maps := {"tools": {"look": {"label": "Look"}}, "replies": {"a": {"b": "c"}}}
	_ok(_part_problems(maps, maps["tools"], "tools").size() == 1 and _part_problems(maps, maps["replies"], "replies").size() == 1,
		"a tool with no blurb, or a reply that is a map, was not found")
	return true


## Words past a part, over a fixture file held as [Rules] holds one parsed.
func _word_maps() -> bool:
	Rules.clear()
	Rules._files["fixture/words"] = {"top": "the top part", "tools": {"look": {"label": "Look", "blurb": "b"}},
		"replies": {"hi": "hi {{name}}", "both": [{"when": "on", "say": "on"}, {"include": "top"}]},
		"job": {"again": "make {{what}} again", "asks": "it asks"}}
	_ok(Rules.say("fixture/words.replies.hi", {"name": "Moth"}) == "hi Moth", "an entry of a map part is not said, filled")
	_ok(Rules.say("fixture/words.replies.both", {"on": true}) == "on\nthe top part",
		"an include inside an entry does not name a part of the file")
	_ok(Rules.job("fixture/words", "again", {"what": "it"}) == "make it again"
		and Rules.job("fixture/words", "asks") == "it asks", "a job's words are not read")
	_ok(String((Rules.at("fixture/words.tools.look") as Dictionary).get("label", "")) == "Look", "a tool's words are not found")
	_ok(Rules.missing.is_empty(), "words read with nothing missing, yet said: %s" % str(Rules.missing))
	# the controls: a map is no words, and an entry not written is said
	_ok(Rules.say("fixture/words.replies").is_empty() and Rules.missing.size() == 1, "a map said as words was not refused")
	_ok(Rules.say("fixture/words.replies.nobody").is_empty() and Rules.missing.size() == 2
		and Rules.missing[1].contains("replies.nobody"), "an entry not written was not said: %s" % str(Rules.missing))
	Rules.clear()
	return true


## The rules are every show's: every word of every file, flags and comments' neighbors alike (a comment is the
## reason, not a rule, and MiniYaml drops it).
func _every_show() -> bool:
	for f in _rules_files("res://rules"):
		var got := MiniYaml.parse(FileAccess.get_file_as_string(f))
		if bool(got["ok"]):
			for hit in _kinds_named(got["data"]):
				_ok(false, "%s names a kind of card: %s" % [f.trim_prefix("res://rules/"), hit])
	# the control: a part that says it, in a flag and in its words
	_ok(_kinds_named({"p": ["a line", {"when": "!tarot", "say": "a Rider-Waite deck"}]}).size() == 2,
		"a part naming tarot was not found")
	# NOR A kind of work: every word of every file
	for f in _rules_files("res://rules"):
		var got := MiniYaml.parse(FileAccess.get_file_as_string(f))
		if bool(got["ok"]):
			for hit in _named(got["data"], WORKS):
				_ok(false, "%s names a kind of work: %s" % [f.trim_prefix("res://rules/"), hit])
	_ok(_named({"p": [{"say": "stir the potion"}]}, WORKS).size() == 1, "the control: a part naming a potion was not found")
	return true


## Every word of [param v] naming one of [param words].
func _named(v: Variant, words: Array) -> PackedStringArray:
	var out := PackedStringArray()
	if v is String:
		for k: Variant in words:
			var at := (v as String).to_lower().find(k)
			if at >= 0:
				out.append("%s, in \"...%s...\"" % [k, (v as String).substr(maxi(0, at - 30), 70).replace("\n", " ")])
				break
	elif v is Array:
		for x: Variant in v:
			out.append_array(_named(x, words))
	elif v is Dictionary:
		for k: Variant in v:
			out.append_array(_named(v[k], words))
	return out


func _kinds_named(v: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if v is String:
		for k: Variant in KINDS:
			var at := (v as String).to_lower().find(k)
			if at >= 0:
				out.append("%s, in \"...%s...\"" % [k, (v as String).substr(maxi(0, at - 30), 70).replace("\n", " ")])
				break
	elif v is Array:
		for x: Variant in v:
			out.append_array(_kinds_named(x))
	elif v is Dictionary:
		for k: Variant in v:
			out.append_array(_kinds_named(v[k]))
	return out


func _part_problems(data: Dictionary, part: Variant, name := "") -> PackedStringArray:
	var out := PackedStringArray()
	if part is String or part == null:
		return out
	if part is Dictionary and name == "tools":
		for tool: Variant in part:
			if not (part[tool] is Dictionary):
				out.append("the tool \"%s\" is not a map of its words" % tool)
				continue
			var words: Dictionary = part[tool]
			for k: Variant in words:
				if not (String(k) in ["label", "blurb", "args"]):
					out.append("the tool \"%s\"'s key \"%s\" means nothing" % [tool, k])
			for k: Variant in ["label", "blurb"]:
				if not (words.get(k) is String) or String(words.get(k)).is_empty():
					out.append("the tool \"%s\" has no %s" % [tool, k])
			for arg: Variant in (words.get("args", {}) as Dictionary if words.get("args") is Dictionary else {}):
				if not (words["args"][arg] is String):
					out.append("the tool \"%s\"'s argument \"%s\" is not words" % [tool, arg])
		return out
	if part is Dictionary and name in ["replies", "job"]:
		for entry: Variant in part:
			if part[entry] is Dictionary:
				out.append("\"%s\" is a map, not words" % entry)
			else:
				for problem in _part_problems(data, part[entry]):
					out.append("%s: %s" % [entry, problem])
		return out
	if part is Dictionary:
		# ...any other map is words by name, each entry checked as a part (a tool served for every toolset: its blurb, args)
		for entry: Variant in part:
			for problem in _part_problems(data, part[entry]):
				out.append("%s: %s" % [entry, problem])
		return out
	if not (part is Array):
		out.append("a part is neither text nor a list")
		return out
	for item: Variant in part:
		if item == null or item is String:
			continue
		if not (item is Dictionary):
			out.append("an item that is not a line or a map: %s" % str(item))
			continue
		for k: Variant in item:
			if not (String(k) in ["when", "say", "insert", "include", "each"]):
				out.append("an item's key \"%s\" means nothing" % String(k))
		var inc := String((item as Dictionary).get("include", ""))
		if not inc.is_empty() and not inc.contains("/") and not data.has(inc):
			out.append("includes \"%s\", which is not a part" % inc)
	return out


func _rules_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".yaml"):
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
		texts.append(TablePrompts.producer("Show", "a brief", 7, Fonts.FACES, TableLook.FRAMES, [],
			FixtureDeck.cards().slice(0, 12), chooses)["prompt"])
	_ok(String(texts[0]).contains("`text` \"front\""), "the producer can choose details on the front")
	for text: Variant in ["booklet", "back", "front"]:
		texts.append(TablePrompts.designer("Show", "## Format\na show", look, card, true, [], text)["prompt"])
	var front_prompt := String(texts[texts.size() - 1])
	_ok(front_prompt.contains("PRINTED WITH THE ART ON ITS FRONT") and front_prompt.contains("shared artwork"),
		"the designer is told how to write a card with front details and a shared back")
	for looks: Variant in [0, 40]:
		texts.append(TablePrompts.set_dresser("Show", "a brief", plan, 7, TableLook.headroom(7), ["a bell"], true, looks, ["fog"],
			"by me",
			["a table"], ["a light"], true, false)["prompt"])
	# a prop refined (table/prop_refiner.yaml), the prop language shared with the set dresser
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
	var made_vars := refine_vars.merged({"has_adrift": true, "adrift": "- \"bead row\": 9 of its 16 copies touch no other part"})
	texts.append(Rules.say("table/prop_refiner.made", made_vars))
	_ok(String(texts.back()).contains("AS BUILT") and String(texts.back()).contains("9 of its 16 copies")
		and String(texts.back()).contains("answer {}")
		and String(texts.back()).contains("which is the ring's MIDDLE"),
		"the prop refiner is shown what it made, told what touches nothing and where a ring's middle is, and may leave it")
	_ok(not Rules.say("table/prop_refiner.made",
		refine_vars.merged({"has_adrift": false, "adrift": ""})).contains("Measured as built"),
		"control: with nothing adrift, nothing is said to be measured")
	# the table refined (table/table_refiner.yaml), the set dresser's table vocabulary with it
	var tref := TableRefine.prompt({"top": {"shape": "rect"}, "materials": {"the oak": {}}}, plan, "a darker top", true)
	texts.append(String(tref["system"]) + "\n" + String(tref["prompt"]))
	_ok(String(texts.back()).contains("a darker top") and String(texts.back()).contains("\"the oak\"")
		and String(texts.back()).contains("pedestal"),
		"the table refiner is told the table, its materials and the table's vocabulary")
	for step: Variant in ["intro", "1", "2", "close"]:
		var upto := 0 if step == "intro" else (3 if step == "close" else int(step))
		texts.append(TablePrompts.reader("Show", "a brief", plan, step, ["hello"], [card, card, card].slice(0, upto), 3, true, [],
			[], ["Moth"])["prompt"])
	var front_plan := plan.duplicate(true)
	front_plan["staging"] = {"source": "box", "text": "front"}
	front_plan["inventory"] = {"count": 12, "printings": {"": 12}}
	var front_reader := String(TablePrompts.reader("Show", "a brief", front_plan, "1", ["hello"], [card], 3,
		true, [], [], ["Moth"])["prompt"])
	_ok(front_reader.contains("share the front") and not front_reader.contains("<back>"),
		"the reader sees the details on the front")
	_ok(front_reader.contains("12 cards in all") and front_reader.contains("Usually do not mention the total"),
		"the reader can check the story against the box without announcing a count")
	texts.append(TablePrompts.card_image(look, card, "a cliff", "/x.png", true, 2))
	# ...a painting sent back, a designer shown the cards before it, the art director, a reader of a card
	# read with the ones down whose painting falls short
	texts.append(TablePrompts.card_image(look, card, "a cliff", "/x.png", true, 2, false,
		PackedStringArray(["the wing is missing"])))
	texts.append(TablePrompts.designer("Show", "a brief", look, card, true, [], "booklet",
		[{"k": 1, "name": "The Owl", "art": "an owl"}])["prompt"])
	for earlier: Variant in [0, 1, 2]:
		texts.append(TablePrompts.art_director("Show", "a brief", look, card, earlier, "back")["prompt"])
	texts.append(TablePrompts.reader("Show", "a brief", plan, "2", ["hello"], [card, card], 3, true, [], [], ["Moth"], true, true,
		["the wing is missing"])["prompt"])
	#The work at the table: a plan with work, its set dresser, its puppeteer with tools and
	#without, a work passage and an intro and a close done over acts
	var worked := plan.duplicate(true)
	worked["work_intro"] = "the kettle is filled"
	worked["work_close"] = "the cups are set out"
	((worked["spread"] as Dictionary)["positions"][1] as Dictionary)["work"] = "a leaf is dropped into the cup"
	var acts := [{"name": "drop-leaf", "about": "a leaf is dropped into the cup", "length": 4.0, "under": false},
		{"name": "stir", "about": "the tea is stirred", "length": 12.0, "under": true}]
	texts.append(TablePrompts.set_dresser("Show", "a brief", worked, 7, TableLook.headroom(7), ["a bell"], true, 40, ["fog"],
		"by me",
		["a table"], ["a light"], true, false)["prompt"])
	_ok(String(texts[texts.size() - 1]).contains("THE WORK.") and not String(texts[5]).contains("THE WORK."),
		"the set dresser is told the plan's work (and, the control, not when there is none)")
	for looks: Variant in [0, 30]:
		texts.append(TablePrompts.puppeteer("Show", "a brief", worked, 7, [card, card, card], "- \"a cup\": stands at [0, 0] cm",
			looks)["prompt"])
	# What is built, designed first ([AssemblyModel]): the modeler told how a model is written and what this one is, and
	# whoever comes after told what it is
	var building := worked.duplicate(true)
	building["assembly"] = true
	building["build"] = "a tall thing with a door"
	for looks: Variant in [0, 24]:
		var words: String = TablePrompts.modeler("Show", "a brief", building, 7, ["a barn"] if looks > 0 else [], looks)["prompt"]
		texts.append(words)
		_ok(words.contains("a tall thing with a door") and words.contains("THE SHAPES") and words.contains("land:"),
			"the modeler is told what to design and how it is written")
		_ok(words.contains("`shape`") == (looks > 0), "and its tools only if it has them")
	_ok(String(texts[texts.size() - 1]).contains("a barn") and not String(texts[texts.size() - 2]).contains("a barn"),
		"and what earlier episodes built, where there are any")
	building["model_words"] = "THE MODEL: a tall thing. 500 parts."
	var staged: String = TablePrompts.puppeteer("Show", "a brief", building, 7, [], "- \"a cup\": stands at [0, 0] cm",
		30)["prompt"]
	texts.append(staged)
	_ok(staged.contains("THE MODEL: a tall thing") and staged.contains("ALREADY DESIGNED") and staged.contains("- build (")
		and not staged.contains("- put ("), "a puppeteer with a model stages it, and is not asked to design it")
	building.erase("model_words")
	var undesigned: String = TablePrompts.puppeteer("Show", "a brief", building, 7, [], "- \"a cup\": stands at [0, 0] cm",
		30)["prompt"]
	_ok(undesigned.contains("- put (") and not undesigned.contains("ALREADY DESIGNED"),
		"control: one with no model writes what goes where")
	building["model_words"] = "THE MODEL: a tall thing. 500 parts."
	var saying: String = TablePrompts.reader("Show", "a brief", building, "intro", [], [], 0, false, [], [], [], true, false, [],
		[])["prompt"]
	texts.append(saying)
	_ok(saying.contains("THE MODEL: a tall thing"), "and the reader is told what the viewer is watching come together")
	texts.append(TablePrompts.reader("Show", "a brief", worked, "work:2", ["hello"], [card, card], 3, false, [], [], ["Moth"],
		true, false, [], acts)["prompt"])
	var work_words := String(texts[texts.size() - 1])
	_ok(work_words.contains("the work begins at the table") and work_words.contains("drop-leaf")
		and not work_words.contains("HOW EARLIER EPISODES MET"),
		"a work passage is not told its acts as the work it talks through")
	for step: Variant in ["intro", "close"]:
		texts.append(TablePrompts.reader("Show", "a brief", worked, step, ["hello"],
			[card, card, card].slice(0, 0 if step == "intro" else 3), 3,
			false, [], [], ["Moth"], true, false, [], acts)["prompt"])
	texts.append(TablePrompts.back_image(look, "/x.png", true, true))
	#a symmetric back is never made by blending the picture with its half turn; the control is a back that is not
	#asked to be symmetric
	var symmetric := TablePrompts.back_image(look, "/x.png", true)
	_ok(symmetric.contains("EXACTLY SYMMETRIC") and symmetric.contains("NEVER make it symmetric by blending"),
		"a back asked to be symmetric is told never to blend the picture with a rotated copy")
	_ok(not TablePrompts.back_image(look, "/x.png", false).contains("blending"),
		"control: a back not asked to be symmetric is not told about blending")
	#a back cut to a shaped window is told to keep its marks off the edge; the control is a plain rectangle
	var arched := look.duplicate(true)
	arched["frame"] = {"window": "arch"}
	var shaped_back := TablePrompts.back_image(arched, "/x.png", true)
	_ok(shaped_back.contains("an arched window") and shaped_back.contains("outer sixth"),
		"a back cut to an arch is told the window and to keep its marks inside it")
	_ok(not TablePrompts.back_image(look, "/x.png", true).contains("outer sixth"),
		"control: a back with a plain rectangle window is not told to keep clear of its edge")
	#A back is told what the card's shape cuts off it. Numbers worked by hand from the card's size and window, so
	#a change to how a back is drawn cannot carry the prompt along with it
	var told := func(card_size: String, frame: Dictionary) -> String:
		var cut_look := look.duplicate(true)
		cut_look["card_size"] = card_size
		cut_look["frame"] = frame
		return TablePrompts.back_image(cut_look, "/x.png", true)
	var bare_tall: String = told.call("large", {"style": "borderless"})
	_ok(bare_tall.contains("cuts 64 pixels (about 7%) off the canvas's left and right and nothing off its top and bottom")
		and bare_tall.contains("the middle 896 x 1536 is ever seen"),
		"a borderless 70 x 120 back is told 64 pixels come off each side: %s"
			% str(CardFaces.back_cut({"card_size": "large", "frame": {"style": "borderless"}})))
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
	_ok(CardFaces._cover_src(Vector2(1024.0, 1536.0), Vector2(560.0, 840.0)) == Rect2(0.0, 0.0, 1024.0, 1536.0),
		"control: a card the canvas's own shape would cut nothing")
	texts.append(TablePrompts.surface_image(look, "/x.png"))
	texts.append(TablePrompts.height_image(look, "/x.png"))
	texts.append(TablePrompts.backdrop_image(look, "/x.png"))
	texts.append(TablePrompts.show_context("Show", "a brief"))
	# what Grok is told beside them: a writer's pictures, the painter's system prompt and its references
	var shown := "res://project.godot"
	texts.append(TextGen.Grok.compose({"dir": "/x", "prompt": texts[6],
		"images": [{"path": shown, "label": "The card:"}]})["message"])
	texts.append(Rules.say("agents/grok.painter"))
	texts.append(ImageGen.Grok.compose({"dir": "/x", "prompt": TablePrompts.card_image(look, card, "a cliff", "/x.png", true, 2),
		"refs": [shown, shown]})["message"])
	# what the YouTube card's step tells the show's writer of an episode, for its tags
	var tags_prompt: Dictionary = (load("res://src/export/youtube_tags.gd") as GDScript).call("prompt", "Show", "An Episode",
		"a description", PackedStringArray(["a", "b"]), "the words of a reading")
	texts.append(String(tags_prompt["system"]) + "\n" + String(tags_prompt["prompt"]))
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
	# a delivery's designer (rules/voice/delivery.yaml), told what it tunes as its Lab tells it, with tools and without
	var dd := DeliveryDesign.new("user://rules_check_delivery", "excited")
	dd.words_of = func() -> String: return "The king laughed."
	for tools: Variant in [true, false]:
		texts.append(WriterChat.system_of(dd.about(), tools, "voice/delivery") + "\n"
			+ WriterChat.first_message(dd.about(), DeliveryDesign.text_of(DeliveryBank.spec_of_name("excited")), "livelier", "",
				"", "voice/delivery"))
	# the pop-up book's paper engineer (rules/popup/engineer.yaml): told its cover and scenes as its tools say them, what a good
	# cover is, and to begin its rounds with it
	var pop := PopupTools.new()
	pop.state = func(_key: String) -> String: return "missing"
	var pop_doc := "---\ntitle: A Book\nbook: A Book\nauthor: Someone\n---\n\n<!-- image (cover): a lantern -->\n\n" \
		+ "<!-- spread: a field at dusk -->\n\nThe words of a scene.\n"
	var pop_vars := {"title": "A Book", "scenes": pop.scenes_text(pop_doc), "cover": pop.cover_text(pop_doc),
		"most": PopupDesign.MOST, "fold": 72, "words_z": "0.16", "style": "ink and wash"}
	var pop_told := Rules.say("popup/engineer.system", pop_vars) + "\n" + Rules.say("popup/engineer.prompt", pop_vars)
	texts.append(pop_told)
	_ok(pop_told.contains("Title: A Book") and pop_told.contains("Author: Someone") and pop_told.contains("\"a lantern\"")
		and pop_told.contains("THE COVER") and pop_told.contains("`look_cover`") and pop_told.contains("Begin with the cover"),
		"the paper engineer is not told its cover, what a good one is, or to begin with it")
	_ok(Rules.missing.is_empty(), "rendering every prompt left these unfilled: %s" % str(Rules.missing.slice(0, 6)))
	for t: Variant in texts:
		_ok(_kinds_named(t).is_empty(), "a prompt over a fixture naming no kind of card names one: %s"
			% ", ".join(_kinds_named(t)))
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
