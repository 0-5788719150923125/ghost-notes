extends RefCounted
class_name StepGraph

## StepGraph - the steps a table show's episode is made in, as rows one walk reads ([method TableEpisode.steps], [method
## TableEpisode.needs], [method ShowProducer._make]).
##
## A row is one kind of step, keyed by its name, `K` standing for what it is made once for each of (a card, a beat, a layer, a
## printing). The rows' order is the order the steps are made in. Each row's fields, besides its `label` and `blurb`:
##
##   shapes      the shapes of episode it is a step of ([method TableEpisode.step_shape]); every shape where it names none
##   when        episode predicates (methods of [TableEpisode], no arguments) that must all hold; `unless`, none of them
##   each        the episode method listing what K takes (handed the row's `of` where it has one)
##   keep        predicates of K that must all hold for that K's step
##   with        the row it is made beside, K by K (a card's check right after its painting): it takes that row's K
##   needs       what it is made from - step names; `K`, and `K-1` (none below 1); `@name`, an episode method's list of steps; and
##               `X if P`, X only where predicate P holds. On a row with K, a method or predicate here is handed K
##   needs_when  `[[predicate, needs]]`: the first whose predicate holds stands for `needs`
##   maker       the [TableProducer] method that makes it, handed what `takes` says (`k`, `step`, `rest`: the step after its first
##               word; nothing where it is absent); `finish` where it returns the step's error, to be finished with; `maker_when`
##               `[[predicate, maker]]` as `needs_when`
##   by          who makes it, as its record names them ([method by_of]); none where code makes it and names nobody
##   local       true where it is made here with no agent: made on its own wherever what it follows was asked for
##   resumes     the tools script a draft of it resumes with, where its agent's run can be picked up part way
##   rules       the `rules/` file its maker is told by; `rules_when` `[[predicate, file]]` as `needs_when`
##
## The generic loop ([ShowProducer]) asks these of [TableProducer], which answers from here.
##
## What is real logic - which printing's back a card waits for, the passage before a beat, a page's window - stays a small named
## method of the episode the rows name, never an expression in a row.

## The shapes an episode's steps take, the first that fits ([method TableEpisode.step_shape]).
const SHAPES := {
	"game": {"label": "A game", "blurb": "A game played at the table: prepared, played a stretch at a time, then painted."},
	"own_work": {"label": "Reader's own work", "blurb": "A format that sets its own table and whose reader writes the work."},
	"own_set": {"label": "Format's own set", "blurb": "A format that sets its own table: nothing painted for its cloth or room."},
	"beats": {"label": "Beats", "blurb": "A show that draws no cards: beats of words and work at the table."},
	"cards": {"label": "Cards", "blurb": "A show that draws cards: each designed, painted, checked and read."},
}

## Every field a row may have besides its label and blurb ([method problems] reports any other).
const FIELDS := ["shapes", "when", "unless", "each", "of", "keep", "with", "needs", "needs_when", "maker", "maker_when", "takes",
	"finish", "by", "local", "resumes", "rules", "rules_when"]

const STEPS := {
	"direction": {"label": "Direction", "blurb": "The Direction card's words, taken up as the episode's first step.",
		"when": ["has_direction"], "needs": [], "maker": "_make_direction", "by": "author", "local": true},
	"plan": {"label": "Plan", "blurb": "The producer plans the episode: its title, its spread or beats, its look.",
		"needs": ["direction if has_direction"], "maker": "_make_plan", "by": "producer", "rules": "table/producer"},
	"draw": {"label": "Draw", "blurb": "The deck shuffled and cut from the seed.",
		"needs": ["plan"], "maker": "_make_draw", "finish": true, "local": true},
	"prep": {"label": "Preparation", "blurb": "A game's master prepares in secret: the world and every player's sheet.",
		"shapes": ["game"], "needs": ["plan"], "maker": "_make_prep", "by": "game master", "rules": "table/game_master"},
	"diorama": {"label": "Diorama", "blurb": "The model of the land a game is played on.",
		"shapes": ["game"], "needs": ["prep"], "maker": "_make_models", "takes": "step", "by": "model maker",
		"rules": "table/diorama"},
	"model": {"label": "Model", "blurb": "What the episode builds, designed first.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_model"], "needs": ["plan"], "maker": "_make_model",
		"by": "modeler", "rules": "table/modeler", "resumes": "res://src/table_show/model_tools.gd"},
	"solve": {"label": "Solve", "blurb": "The plan's problem worked and checked by a computer before the table is set.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_solve"], "needs": ["plan"], "maker": "_make_solve",
		"by": "solver", "rules": "table/solver", "resumes": "res://src/table_show/solver_tools.gd"},
	"design:K": {"label": "Design", "blurb": "Card K drawn up, shown the cards designed before it.",
		"shapes": ["cards"], "each": "card_numbers", "needs": ["draw", "design:K-1"], "maker": "_make_design", "takes": "k",
		"by": "designer", "rules": "table/designer"},
	"image:back": {"label": "Back", "blurb": "The deck's own back.",
		"shapes": ["cards"], "needs": ["plan"], "maker": "_make_image", "takes": "step", "by": "painter",
			"rules": "table/painter"},
	"image:back:K": {"label": "Printing's back", "blurb": "The back of each printing the drawn cards are in.",
		"shapes": ["cards"], "each": "printings", "needs": ["draw"], "maker": "_make_image", "takes": "step",
		"by": "painter", "rules": "table/painter"},
	"image:surface": {"label": "Cloth", "blurb": "The cloth the table stands on.",
		"shapes": ["game", "beats", "cards"], "needs": ["plan"], "maker": "_make_image", "takes": "step",
		"by": "painter", "rules": "table/painter"},
	"image:backdrop": {"label": "Room", "blurb": "The room around the table.",
		"shapes": ["beats", "cards"], "needs": ["plan"], "maker": "_make_image", "takes": "step",
		"by": "painter", "rules": "table/painter"},
	"table": {"label": "Table", "blurb": "The table set from the plan, looking at its cloth and room; a format's own landed.",
		"shapes": ["game", "own_set", "beats", "cards"],
			"needs": ["plan", "image:surface", "image:backdrop", "model if wants_model"],
		"needs_when": [["own_set", ["plan"]], ["wants_game", ["plan", "image:surface", "model if wants_model"]]],
		"maker": "_make_table", "maker_when": [["own_set", "_land_own_table"]], "by": "set dresser",
		"rules": "table/set_dresser", "resumes": "res://src/table_show/set_dresser_tools.gd"},
	"image:height": {"label": "Depth", "blurb": "The painting's height map, where the table lays it to be read in depth.",
		"shapes": ["beats", "cards"], "when": ["wants_height"], "needs": ["image:surface", "table"], "maker": "_make_image",
		"takes": "step", "by": "painter", "rules": "table/painter"},
	"image:face": {"label": "Face", "blurb": "What is painted, painted first on the surface the table stands it on.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_face"], "needs": ["plan", "table"],
		"maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter"},
	"check:face": {"label": "Face check", "blurb": "The art director looks at the face painted first.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_face"], "needs": ["image:face"],
		"maker": "_make_face_check", "by": "art director", "rules": "table/art_director"},
	"layers": {"label": "Layers", "blurb": "The order the face is painted again in, layer by layer.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_face"], "needs": ["image:face", "check:face"],
		"maker": "_make_layers", "by": "art director", "rules": "table/art_director"},
	"image:layer:K": {"label": "Layer", "blurb": "Layer K painted over the one before it.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_face"], "each": "layer_numbers",
		"needs": ["layers", "image:face", "image:layer:K-1"], "maker": "_make_image", "takes": "step",
		"by": "painter", "rules": "table/painter"},
	"skin": {"label": "Skin", "blurb": "What is painted designed on its surface, from the face and its layers.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_skin"],
		"needs": ["plan", "table", "@face_layers"], "maker": "_make_skin", "by": "decorator", "rules": "table/decorator",
		"resumes": "res://src/table_show/decorator_tools.gd"},
	"acts": {"label": "Acts", "blurb": "The puppeteer blocks the work at the table as it is set.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["has_work"],
		"needs": ["plan", "draw", "table", "model if wants_model", "skin if wants_skin", "solve if wants_solve",
			"@written_designs"],
		"maker": "_make_acts", "by": "puppeteer", "rules": "table/puppeteer",
		"resumes": "res://src/table_show/puppeteer_tools.gd"},
	"ink": {"label": "Ink", "blurb": "What the work writes that TeX lays out.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["has_work", "wants_ink"], "needs": ["acts"],
		"maker": "_make_ink", "by": "code", "local": true},
	"image:card:K": {"label": "Card", "blurb": "Card K painted in the deck's hand; a written card is its writing.",
		"shapes": ["cards"], "each": "card_numbers", "keep": ["paints_card"],
			"needs": ["design:K", "@back_of", "@painted_before"],
		"maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter"},
	"check:K": {"label": "Check", "blurb": "The art director looks at card K's painting, until it is read.",
		"shapes": ["cards"], "with": "image:card:K", "keep": ["paints_card", "checks"], "needs": ["design:K", "image:card:K"],
		"maker": "_make_check", "takes": "k", "by": "art director", "rules": "table/art_director"},
	"say:intro": {"label": "Intro", "blurb": "The reader opens the video, knowing no card.",
		"needs": ["draw", "acts if work_at_intro", "solve if wants_solve"],
			"needs_when": [["wants_game", ["prep", "diorama", "table"]]],
		"maker": "_make_say", "takes": "rest", "by": "reader", "rules": "table/reader",
		"rules_when": [["wants_game", "table/game_master"]]},
	"say:K": {"label": "Passage", "blurb": "Beat K's words: a card turned over, a beat's work, a stretch of a game.",
		"each": "beat_numbers",
		"needs": ["design:K", "image:card:K if paints_card", "check:K if paints_card", "@passage_before", "@swept_with"],
		"needs_when": [["wants_game", ["@scene_before"]], ["cardless", ["@passage_before", "acts if works_at"]]],
		"maker": "_make_say", "takes": "rest", "by": "reader", "rules": "table/reader",
		"rules_when": [["wants_game", "table/game_master"]]},
	"say:work:K": {"label": "Work passage", "blurb": "The words said while card K's work is done, after its own.",
		"shapes": ["cards"], "with": "say:K", "keep": ["works_at"], "needs": ["say:K", "acts"], "maker": "_make_say",
			"takes": "rest", "by": "reader", "rules": "table/reader"},
	"say:close": {"label": "Close", "blurb": "The reader closes, the whole spread on the table.",
		"needs": ["@last_passage", "acts if work_at_close"], "needs_when": [["wants_game", ["@last_scene"]]],
		"maker": "_make_say", "takes": "rest", "by": "reader", "rules": "table/reader",
		"rules_when": [["wants_game", "table/game_master"]]},
	"script": {"label": "Script", "blurb": "The passages and the marks between them, ready for the voice.",
		"needs": ["say:close"], "maker": "_make_script", "finish": true, "local": true},
	"minis": {"label": "Figures", "blurb": "A game's figures modeled, once it is played.",
		"shapes": ["game"], "needs": ["script"], "maker": "_make_models", "takes": "step", "by": "model maker",
		"rules": "table/diorama"},
	"image:map:K": {"label": "Map", "blurb": "A map the session turned out to need.",
		"shapes": ["game"], "each": "pictured", "of": "maps", "needs": ["script"], "maker": "_make_image", "takes": "step",
		"by": "painter", "rules": "table/painter"},
	"image:figure:K": {"label": "Figure", "blurb": "A figure's own picture.",
		"shapes": ["game"], "unless": ["composed"], "each": "pictured", "of": "figures", "needs": ["script"],
		"maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter"},
	"image:reveal:K": {"label": "Reveal", "blurb": "A picture shown to the players.",
		"shapes": ["game"], "each": "pictured", "of": "reveals", "needs": ["script"], "maker": "_make_image", "takes": "step",
		"by": "painter", "rules": "table/painter"},
	"image:page:K": {"label": "Page", "blurb": "A page of the game's book, painted beside its figures and its window of pages.",
		"shapes": ["game"], "unless": ["composed"], "each": "pictured", "of": "pages",
		"needs": ["script", "@figure_pictures", "@page_window"], "maker": "_make_image", "takes": "step",
		"by": "painter", "rules": "table/painter"},
	"image:set:K": {"label": "Set", "blurb": "A sticker book's set, painted once.",
		"shapes": ["game"], "when": ["composed"], "each": "pictured", "of": "sets", "needs": ["script"], "maker": "_make_image",
		"takes": "step", "by": "painter", "rules": "table/painter"},
	"image:angle:K": {"label": "Angle", "blurb": "Another angle on a set, from its first painting.",
		"shapes": ["game"], "when": ["composed"], "each": "pictured", "of": "angles", "needs": ["script", "@angle_set"],
		"maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter"},
	"image:model:K": {"label": "Character", "blurb": "A character's model sheet.",
		"shapes": ["game"], "when": ["composed"], "each": "pictured", "of": "cast", "needs": ["script"], "maker": "_make_image",
		"takes": "step", "by": "painter", "rules": "table/painter"},
	"image:pose:K": {"label": "Pose", "blurb": "A character in another pose, from its model.",
		"shapes": ["game"], "when": ["composed"], "each": "pictured", "of": "poses", "needs": ["script", "@pose_model"],
		"maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter"},
	"image:thing:K": {"label": "Thing", "blurb": "A thing of the sticker book, painted once.",
		"shapes": ["game"], "when": ["composed"], "each": "pictured", "of": "things", "needs": ["script"], "maker": "_make_image",
		"takes": "step", "by": "painter", "rules": "table/painter"},
}


## Every step of [param ep], in the order it is made.
static func steps_of(ep: TableEpisode) -> Array:
	var shape := ep.step_shape()
	var out: Array = []
	for key in STEPS:
		var row: Dictionary = STEPS[key]
		if row.has("with") or not _applies(ep, row, shape):
			continue
		if not row.has("each"):
			out.append(key)
			continue
		var beside: Array = _beside(key).filter(func(other: String) -> bool: return _applies(ep, STEPS[other], shape))
		for k in ep.callv(String(row["each"]), [row["of"]] if row.has("of") else []):
			if _keeps(ep, row, k):
				out.append(_filled(key, k))
			for other in beside:
				if _keeps(ep, STEPS[other], k):
					out.append(_filled(other, k))
	return out


## What [param step] of [param ep] is made from: the steps that must exist before it can be. [] for a step no row names.
static func needs_of(ep: TableEpisode, step: String) -> Array:
	var key := row_of(step)
	if key.is_empty():
		return []
	var row: Dictionary = STEPS[key]
	var k: Variant = _k_of(step) if key.ends_with(":K") else null
	var list: Array = row.get("needs", [])
	for pair in row.get("needs_when", []):
		if bool(ep.call(String(pair[0]))):
			list = pair[1]
			break
	var out: Array = []
	for item in list:
		var text := String(item)
		var at := text.find(" if ")
		if at >= 0:
			if not bool(_ask(ep, text.substr(at + 4), k)):
				continue
			text = text.left(at)
		if text.begins_with("@"):
			out.append_array(_ask(ep, text.substr(1), k))
		elif text.ends_with(":K-1"):
			if int(k) - 1 >= 1:
				out.append(text.trim_suffix("K-1") + str(int(k) - 1))
		elif text.ends_with(":K"):
			out.append(_filled(text, k))
		else:
			out.append(text)
	return out


## How the producer makes [param step] of [param ep]: `{method, args, finish}`, {} for a step no row names.
static func maker_of(ep: TableEpisode, step: String) -> Dictionary:
	var key := row_of(step)
	if key.is_empty():
		return {}
	var row: Dictionary = STEPS[key]
	var method := String(_chosen(ep, row, "maker"))
	var args: Array = []
	match String(row.get("takes", "")):
		"k":
			args = [int(step.get_slice(":", step.get_slice_count(":") - 1))]
		"step":
			args = [step]
		"rest":
			args = [step.substr(step.find(":") + 1)]
	return {"method": method, "args": args, "finish": bool(row.get("finish", false))}


## Who makes [param step], as its record names them: its row's `by`, "agent" where it names none.
static func by_of(step: String) -> String:
	return String((STEPS.get(row_of(step), {}) as Dictionary).get("by", "agent"))


## Whether [param step] is made here with no agent.
static func local_of(step: String) -> bool:
	return bool((STEPS.get(row_of(step), {}) as Dictionary).get("local", false))


## The tools script a draft of [param step] resumes with; "" where it does not resume.
static func resumes_of(step: String) -> String:
	return String((STEPS.get(row_of(step), {}) as Dictionary).get("resumes", ""))


## The `rules/` file [param step]'s maker is told by in [param ep] ("table/painter"); "" where its row names none.
static func rules_of(ep: TableEpisode, step: String) -> String:
	var key := row_of(step)
	return "" if key.is_empty() else String(_chosen(ep, STEPS[key], "rules"))


## Who makes each kind of step (a step's first word -> its rows' `by`), for what names a maker by the kind: worked out once.
static func makers() -> Dictionary:
	if _makers.is_empty():
		for key in STEPS:
			var row: Dictionary = STEPS[key]
			if row.has("by"):
				_makers[String(key).get_slice(":", 0)] = String(row["by"])
	return _makers


static var _makers := {}


## Field [param field] of [param row], or the first of its `<field>_when` pairs whose predicate holds in [param ep].
static func _chosen(ep: TableEpisode, row: Dictionary, field: String) -> Variant:
	for pair in row.get(field + "_when", []):
		if bool(ep.call(String(pair[0]))):
			return pair[1]
	return row.get(field, "")


## The key of [param step]'s row: its own name, else its name with its last word `K`; "" for none.
static func row_of(step: String) -> String:
	if STEPS.has(step):
		return step
	var at := step.rfind(":")
	var key := step.left(at) + ":K" if at > 0 else ""
	return key if STEPS.has(key) else ""


## The rows made beside row [param key], K by K, in their order: worked out once.
static var _besides := {}

static func _beside(key: String) -> Array:
	if _besides.is_empty():
		for other in STEPS:
			var lead := String((STEPS[other] as Dictionary).get("with", ""))
			if not lead.is_empty():
				(_besides.get_or_add(lead, []) as Array).append(other)
		_besides[""] = []
	return _besides.get(key, [])


static func _applies(ep: TableEpisode, row: Dictionary, shape: String) -> bool:
	if row.has("shapes") and not (row["shapes"] as Array).has(shape):
		return false
	for p in row.get("when", []):
		if not bool(ep.call(String(p))):
			return false
	for p in row.get("unless", []):
		if bool(ep.call(String(p))):
			return false
	return true


static func _keeps(ep: TableEpisode, row: Dictionary, k: Variant) -> bool:
	for p in row.get("keep", []):
		if not bool(ep.call(String(p), k)):
			return false
	return true


## Episode method [param name], handed [param k] where the step has one.
static func _ask(ep: TableEpisode, name: String, k: Variant) -> Variant:
	return ep.call(name) if typeof(k) == TYPE_NIL else ep.call(name, k)


## The step's K: a number where it is one, else its word (a printing's key).
static func _k_of(step: String) -> Variant:
	var last := step.get_slice(":", step.get_slice_count(":") - 1)
	return int(last) if last.is_valid_int() else last


static func _filled(key: String, k: Variant) -> String:
	return key.trim_suffix("K") + str(k)


## What is wrong with [param rows] (rows of [constant STEPS]'s shape), read against the episode and producer that answer their
## names: a row with no label or blurb, a shape not in [constant SHAPES], a `K` with nothing to take it, a `with` that names no
## earlier row made once each, a predicate, list or maker [param episode] or [param producer] has not with the arguments the
## row hands it, a field no reader knows ([constant FIELDS]), two rows of one kind made by two makers, a local row naming an
## agent's rules or tools, and a tools script or `rules/` file that is not there. [] for none.
static func problems(rows: Dictionary, episode: Object, producer: Object) -> PackedStringArray:
	var out := PackedStringArray()
	var seen: Array = []
	var bys := {}
	for key in rows:
		var row: Dictionary = rows[key]
		var at := "the row '%s'" % key
		var numbered := String(key).ends_with(":K")
		var given := 1 if numbered else 0
		for f in ["label", "blurb"]:
			if not (row.get(f) is String) or String(row[f]).is_empty():
				out.append("%s has no %s" % [at, f])
		for s in row.get("shapes", []):
			if not SHAPES.has(String(s)):
				out.append("%s names the shape '%s', which SHAPES has not" % [at, s])
		if numbered != (row.has("each") or row.has("with")):
			out.append("%s %s"
				% [at, "has K and nothing it is made once each of" if numbered else "is made once each but has no K"])
		if row.has("with"):
			var lead := String(row["with"])
			if not seen.has(lead) or not (rows[lead] as Dictionary).has("each") or row.has("each"):
				out.append("%s is made beside '%s', which is no earlier row made once each" % [at, lead])
		for p in row.get("when", []) + row.get("unless", []):
			_takes(out, episode, String(p), 0, at)
		for p in row.get("keep", []):
			_takes(out, episode, String(p), 1, at)
		if row.has("each"):
			_takes(out, episode, String(row["each"]), 1 if row.has("of") else 0, at)
		var lists: Array = [row.get("needs", [])]
		for pair in row.get("needs_when", []):
			_takes(out, episode, String(pair[0]), 0, at)
			lists.append(pair[1])
		for list in lists:
			for item in list:
				var text := String(item)
				var cut := text.find(" if ")
				if cut >= 0:
					_takes(out, episode, text.substr(cut + 4), given, at)
					text = text.left(cut)
				if text.begins_with("@"):
					_takes(out, episode, text.substr(1), given, at)
				elif text.ends_with(":K") or text.ends_with(":K-1"):
					if not numbered:
						out.append("%s needs '%s', but has no K" % [at, text])
		for f in row:
			if not ["label", "blurb"].has(String(f)) and not FIELDS.has(String(f)):
				out.append("%s has the field '%s', which no reader knows" % [at, f])
		if row.has("by"):
			var kind := String(key).get_slice(":", 0)
			if not (row["by"] is String) or String(row["by"]).is_empty():
				out.append("%s names nobody by" % at)
			elif bys.has(kind) and bys[kind] != row["by"]:
				out.append("%s is made by the %s, and another '%s' row by the %s" % [at, row["by"], kind, bys[kind]])
			bys[kind] = row["by"]
		if row.has("local") and not (row["local"] is bool):
			out.append("%s says local as no true or false" % at)
		if bool(row.get("local", false)) and (row.has("rules") or row.has("resumes")):
			out.append("%s is made here with no agent, and names an agent's rules or tools" % at)
		if row.has("resumes") and not ResourceLoader.exists(String(row["resumes"])):
			out.append("%s resumes with %s, which is no script" % [at, row["resumes"]])
		var rules: Array = [row["rules"]] if row.has("rules") else []
		for pair in row.get("rules_when", []):
			_takes(out, episode, String(pair[0]), 0, at)
			rules.append(pair[1])
		for r in rules:
			if not FileAccess.file_exists("%s/%s.yaml" % [Rules.DIR, r]):
				out.append("%s is told by rules/%s.yaml, which is not there" % [at, r])
		var takes := String(row.get("takes", ""))
		if not ["", "k", "step", "rest"].has(takes):
			out.append("%s takes '%s', which no maker is handed" % [at, takes])
		var makers: Array = [row.get("maker", "")]
		for pair in row.get("maker_when", []):
			_takes(out, episode, String(pair[0]), 0, at)
			makers.append(pair[1])
		for m in makers:
			_takes(out, producer, String(m), 0 if takes.is_empty() else 1, at)
		seen.append(key)
	return out


## Says in [param out] where [param obj] has no method [param name] taking [param given] arguments.
static func _takes(out: PackedStringArray, obj: Object, name: String, given: int, at: String) -> void:
	for m in obj.get_method_list():
		if String(m["name"]) == name:
			var most := (m["args"] as Array).size()
			if given <= most and given >= most - (m["default_args"] as Array).size():
				return
			out.append("%s hands %s %d argument%s, and it takes %d" % [at, name, given, "" if given == 1 else "s", most])
			return
	out.append("%s names %s, which %s has not" % [at, name, (obj.get_script() as Script).resource_path.get_file()])
