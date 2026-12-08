extends RefCounted
class_name StepGraph

## StepGraph - the steps a table show's episode is made in, as rows the one walk reads ([StepRows]: [method
## TableEpisode.steps], [method TableEpisode.needs], [method ShowProducer._make]).
##
## A row is one kind of step, keyed by its name, `K` standing for what it is made once for each of (a card, a beat, a layer, a
## printing); its fields are the walk's ([StepRows]). The predicates, lists and K a row names are methods of [TableEpisode], its
## makers methods of [TableProducer], which answers the generic loop ([ShowProducer]) from here.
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

## The table's steps, a row each, in the order they are made.
const STEPS := {
	"direction": {"label": "Direction", "blurb": "The Direction card's words, taken up as the episode's first step.",
		"when": ["has_direction"], "needs": [], "maker": "_make_direction", "by": "author", "local": true, "again": true},
	"references": {"label": "References",
		"blurb": "The characters, places and things the episode is made with, written from the brief: each locked one kept.",
		"when": ["keeps_references"], "needs": ["direction if has_direction"], "maker": "_make_references", "by": "writer",
		"rules": "table/references", "again": true},
	"plan": {"label": "Plan", "blurb": "The producer plans the episode: its title, its spread or beats, its look.",
		"needs": ["direction if has_direction", "references if keeps_references"], "maker": "_make_plan", "by": "producer",
		"rules": "table/producer", "again": true},
	"draw": {"label": "Draw", "blurb": "The deck shuffled and cut from the seed.", "needs": ["plan"], "maker": "_make_draw",
		"finish": true, "local": true, "again": false},
	"prep": {"label": "Preparation", "blurb": "A game's master prepares in secret: the world and every player's sheet.",
		"shapes": ["game"], "needs": ["plan"], "maker": "_make_prep", "by": "game master", "rules": "table/game_master",
		"again": true},
	"diorama": {"label": "Diorama", "blurb": "The model of the land a game is played on.", "shapes": ["game"], "needs": ["prep"],
		"maker": "_make_models", "takes": "step", "by": "model maker", "rules": "table/diorama", "shown": "The land",
		"again": true},
	"model": {"label": "Model", "blurb": "What the episode builds, designed first.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_model"], "needs": ["plan"], "maker": "_make_model",
		"by": "modeler", "rules": "table/modeler", "resumes": "res://src/legacy/bespoke/model_tools.gd", "again": true},
	"solve": {"label": "Solve", "blurb": "The plan's problem worked and checked by a computer before the table is set.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_solve"], "needs": ["plan"], "maker": "_make_solve",
		"by": "solver", "rules": "table/solver", "resumes": "res://src/legacy/bespoke/solver_tools.gd", "shown": "Worked",
		"again": true},
	"design:K": {"label": "Design", "blurb": "Card K drawn up, shown the cards designed before it.", "shapes": ["cards"],
		"each": "card_numbers", "needs": ["draw", "design:K-1"], "maker": "_make_design", "takes": "k", "by": "designer",
		"rules": "table/designer", "again": true},
	"image:back": {"label": "Back", "blurb": "The deck's own back.", "shapes": ["cards"], "needs": ["plan"],
		"maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter", "again": true},
	"image:back:K": {"label": "Printing's back", "blurb": "The back of each printing the drawn cards are in.",
		"shapes": ["cards"], "each": "printings", "needs": ["draw"], "maker": "_make_image", "takes": "step", "by": "painter",
		"rules": "table/painter", "shown": "Back", "again": true},
	"image:surface": {"label": "Cloth", "blurb": "The cloth the table stands on.", "shapes": ["game", "beats", "cards"],
		"needs": ["plan"], "maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter", "again": true},
	"image:backdrop": {"label": "Room", "blurb": "The room around the table.", "shapes": ["beats", "cards"], "needs": ["plan"],
		"maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter", "again": true},
	"table": {"label": "Table", "blurb": "The table set from the plan, looking at its cloth and room; a format's own landed.",
		"shapes": ["game", "own_set", "beats", "cards"],
		"needs": ["plan", "image:surface", "image:backdrop", "model if wants_model"],
		"needs_when": [["own_set", ["plan"]], ["wants_game", ["plan", "image:surface", "model if wants_model"]]],
		"maker": "_make_table", "maker_when": [["own_set", "_land_own_table"]], "by": "set dresser", "rules": "table/set_dresser",
		"resumes": "res://src/legacy/bespoke/set_dresser_tools.gd", "shown": "Set", "again": true},
	"image:height": {"label": "Depth", "blurb": "The painting's height map, where the table lays it to be read in depth.",
		"shapes": ["beats", "cards"], "when": ["wants_height"], "needs": ["image:surface", "table"], "maker": "_make_image",
		"takes": "step", "by": "painter", "rules": "table/painter", "again": false},
	"image:face": {"label": "Face", "blurb": "What is painted, painted first on the surface the table stands it on.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_face"], "needs": ["plan", "table"],
		"maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter", "shown": "Picture to copy",
		"again": true},
	"check:face": {"label": "Face check", "blurb": "The art director looks at the face painted first.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_face"], "needs": ["image:face"],
		"maker": "_make_face_check", "by": "art director", "rules": "table/art_director", "shown": "Art check", "again": false},
	"layers": {"label": "Layers", "blurb": "The order the face is painted again in, layer by layer.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_face"], "needs": ["image:face", "check:face"],
		"maker": "_make_layers", "by": "art director", "rules": "table/art_director", "again": true},
	"image:layer:K": {"label": "Layer", "blurb": "Layer K painted over the one before it.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_face"], "each": "layer_numbers",
		"needs": ["layers", "image:face", "image:layer:K-1"], "maker": "_make_image", "takes": "step", "by": "painter",
		"rules": "table/painter", "again": true},
	"skin": {"label": "Skin", "blurb": "What is painted designed on its surface, from the face and its layers.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["wants_skin"], "needs": ["plan", "table", "@face_layers"],
		"maker": "_make_skin", "by": "decorator", "rules": "table/decorator",
		"resumes": "res://src/legacy/bespoke/decorator_tools.gd", "shown": "What is painted", "again": true},
	"acts": {"label": "Acts", "blurb": "The puppeteer blocks the work at the table as it is set.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["has_work"],
		"needs": ["plan", "draw", "table", "model if wants_model", "skin if wants_skin", "solve if wants_solve",
			"@written_designs"],
		"maker": "_make_acts", "by": "puppeteer", "rules": "table/puppeteer",
		"resumes": "res://src/legacy/bespoke/puppeteer_tools.gd", "shown": "Work", "again": true},
	"ink": {"label": "Ink", "blurb": "What the work writes that TeX lays out.",
		"shapes": ["own_work", "own_set", "beats", "cards"], "when": ["has_work", "wants_ink"], "needs": ["acts"],
		"maker": "_make_ink", "by": "code", "local": true, "again": false},
	"image:card:K": {"label": "Card", "blurb": "Card K painted in the deck's hand; a written card is its writing.",
		"shapes": ["cards"], "each": "card_numbers", "keep": ["paints_card"],
		"needs": ["design:K", "@back_of", "@painted_before"], "maker": "_make_image", "takes": "step", "by": "painter",
		"rules": "table/painter", "shown": "Painting", "again": true},
	"check:K": {"label": "Check", "blurb": "The art director looks at card K's painting, until it is read.", "shapes": ["cards"],
		"with": "image:card:K", "keep": ["paints_card", "checks"], "needs": ["design:K", "image:card:K"], "maker": "_make_check",
		"takes": "k", "by": "art director", "rules": "table/art_director", "shown": "Art check", "again": false},
	"say:intro": {"label": "Intro", "blurb": "The reader opens the video, knowing no card.",
		"needs": ["draw", "acts if work_at_intro", "solve if wants_solve"],
		"needs_when": [["wants_game", ["prep", "diorama", "table"]]], "maker": "_make_say", "takes": "rest", "by": "reader",
		"rules": "table/reader", "rules_when": [["wants_game", "table/game_master"]], "again": true},
	"say:K": {"label": "Passage", "blurb": "Beat K's words: a card turned over, a beat's work, a stretch of a game.",
		"each": "beat_numbers",
		"needs": ["design:K", "image:card:K if paints_card", "check:K if paints_card", "@passage_before", "@swept_with"],
		"needs_when": [["wants_game", ["@scene_before"]], ["cardless", ["@passage_before", "acts if works_at"]]],
		"maker": "_make_say", "takes": "rest", "by": "reader", "rules": "table/reader",
		"rules_when": [["wants_game", "table/game_master"]], "shown": "Reading", "again": true},
	"say:work:K": {"label": "Work passage", "blurb": "The words said while card K's work is done, after its own.",
		"shapes": ["cards"], "with": "say:K", "keep": ["works_at"], "needs": ["say:K", "acts"], "maker": "_make_say",
		"takes": "rest", "by": "reader", "rules": "table/reader", "shown": "Over its work", "again": true},
	"say:close": {"label": "Close", "blurb": "The reader closes, the whole spread on the table.",
		"needs": ["@last_passage", "acts if work_at_close"], "needs_when": [["wants_game", ["@last_scene"]]],
		"maker": "_make_say", "takes": "rest", "by": "reader", "rules": "table/reader",
		"rules_when": [["wants_game", "table/game_master"]], "again": true},
	"script": {"label": "Script", "blurb": "The passages and the marks between them, ready for the voice.",
		"needs": ["say:close"], "maker": "_make_script", "finish": true, "local": true, "again": false},
	"minis": {"label": "Figures", "blurb": "A game's figures modeled, once it is played.", "shapes": ["game"],
		"needs": ["script"], "maker": "_make_models", "takes": "step", "by": "model maker", "rules": "table/diorama",
		"again": true},
	"image:map:K": {"label": "Map", "blurb": "A map the session turned out to need.", "shapes": ["game"], "each": "pictured",
		"of": "maps", "needs": ["script"], "maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter",
		"again": true},
	"image:figure:K": {"label": "Figure", "blurb": "A figure's own picture.", "shapes": ["game"], "unless": ["composed"],
		"each": "pictured", "of": "figures", "needs": ["script"], "maker": "_make_image", "takes": "step", "by": "painter",
		"rules": "table/painter", "again": true},
	"image:reveal:K": {"label": "Reveal", "blurb": "A picture shown to the players.", "shapes": ["game"], "each": "pictured",
		"of": "reveals", "needs": ["script"], "maker": "_make_image", "takes": "step", "by": "painter", "rules": "table/painter",
		"shown": "Picture", "again": true},
	"image:page:K": {"label": "Page", "blurb": "A page of the game's book, painted beside its figures and its window of pages.",
		"shapes": ["game"], "unless": ["composed"], "each": "pictured", "of": "pages",
		"needs": ["script", "@figure_pictures", "@page_window"], "maker": "_make_image", "takes": "step", "by": "painter",
		"rules": "table/painter", "again": true},
	"image:set:K": {"label": "Set", "blurb": "A sticker book's set, painted once.", "shapes": ["game"], "when": ["composed"],
		"each": "pictured", "of": "sets", "needs": ["script"], "maker": "_make_image", "takes": "step", "by": "painter",
		"rules": "table/painter", "again": true},
	"check:set:K": {"label": "Set check", "blurb": "The art director looks at set K's painting beside what its painter was told.",
		"shapes": ["game"], "when": ["composed"], "with": "image:set:K", "needs": ["image:set:K"], "maker": "_make_sticker_check",
		"takes": "step", "by": "art director", "rules": "table/art_director", "shown": "Art check", "again": false},
	"image:angle:K": {"label": "Angle", "blurb": "Another angle on a set, from its first painting.", "shapes": ["game"],
		"when": ["composed"], "each": "pictured", "of": "angles", "needs": ["script", "@angle_set"], "maker": "_make_image",
		"takes": "step", "by": "painter", "rules": "table/painter", "again": true},
	"check:angle:K": {"label": "Angle check",
		"blurb": "The art director looks at angle K's painting beside what its painter was told.", "shapes": ["game"],
		"when": ["composed"], "with": "image:angle:K", "needs": ["image:angle:K"], "maker": "_make_sticker_check",
		"takes": "step", "by": "art director", "rules": "table/art_director", "shown": "Art check", "again": false},
	"kit:K": {"label": "Carries",
		"blurb": "How character K is built and what it carries or wears on its body, read from its looks: its stand-in built to it, and what it carries told to its painters and drawn on that stand-in in every guide.",
		"shapes": ["game"], "when": ["composed"], "each": "pictured", "of": "cast", "needs": ["script"], "maker": "_make_kit",
		"takes": "step", "by": "writer", "rules": "cartoon/carried", "again": false},
	"image:model:K": {"label": "Character", "blurb": "A character's model sheet.", "shapes": ["game"], "when": ["composed"],
		"each": "pictured", "of": "cast", "needs": ["script", "kit:K"], "maker": "_make_image", "takes": "step", "by": "painter",
		"rules": "table/painter", "again": true},
	"check:model:K": {"label": "Character check",
		"blurb": "The art director looks at character K's model sheet beside its painter's brief.", "shapes": ["game"],
		"when": ["composed"], "with": "image:model:K", "needs": ["image:model:K"], "maker": "_make_sticker_check",
		"takes": "step", "by": "art director", "rules": "table/art_director", "shown": "Art check", "again": false},
	"image:pose:K": {"label": "Pose", "blurb": "A character in another pose, from its model.", "shapes": ["game"],
		"when": ["composed"], "each": "pictured", "of": "poses", "needs": ["script", "@pose_model"], "maker": "_make_image",
		"takes": "step", "by": "painter", "rules": "table/painter", "again": true},
	"check:pose:K": {"label": "Pose check",
		"blurb": "The art director looks at pose K's painting beside what its painter was told.", "shapes": ["game"],
		"when": ["composed"], "with": "image:pose:K", "needs": ["image:pose:K"], "maker": "_make_sticker_check", "takes": "step",
		"by": "art director", "rules": "table/art_director", "shown": "Art check", "again": false},
	"poses:K": {"label": "Poses",
		"blurb": "The poses a character stands in on the night's pages, painted where its bank lacks them.", "shapes": ["game"],
		"when": ["banked"], "each": "pictured", "of": "cast", "needs": ["script", "@cast_model"], "maker": "_make_poses",
		"takes": "step", "by": "painter", "rules": "cartoon/poses", "again": false},
	"image:thing:K": {"label": "Thing", "blurb": "A thing of the sticker book, painted once.", "shapes": ["game"],
		"when": ["composed"], "each": "pictured", "of": "things", "needs": ["script"], "maker": "_make_image", "takes": "step",
		"by": "painter", "rules": "table/painter", "again": true},
	"check:thing:K": {"label": "Thing check",
		"blurb": "The art director looks at thing K's painting beside what its painter was told.", "shapes": ["game"],
		"when": ["composed"], "with": "image:thing:K", "needs": ["image:thing:K"], "maker": "_make_sticker_check",
		"takes": "step", "by": "art director", "rules": "table/art_director", "shown": "Art check", "again": false},
	"page_look": {"label": "Page look",
		"blurb": "The art director looks at the laid pages beside the words said over them, in order or anywhere in the night, and stages again any that mislead.",
		"shapes": ["game"], "when": ["composed"],
		"needs": ["script", "image:set:*", "image:angle:*", "image:model:*", "image:pose:*", "image:thing:*", "@book_checks",
			"poses:* if banked"],
		"maker": "_make_page_look", "by": "art director", "rules": "table/page_look", "again": true},
	"acting": {"label": "Acting",
		"blurb": "The writer acts the night in beats on its words: at words someone says, who takes which drawing of their kit, which face, and where their eyes look.",
		"shapes": ["game"], "when": ["banked"], "needs": ["script"], "maker": "_make_acting", "by": "writer",
		"rules": "table/acting", "again": true},
}

## The rows the Episode card shows that are no step of their own (a beat, shown as its passage is made), each
## `after` the row it follows.
const SHOWN := {
	"beat:K": {"label": "Beat", "again": true, "after": "say:K"},
}

## The fields the table's rows add for the Episode card ([method shown]): `again`, whether the step has a redo of its own;
## `shown`, what the card calls it where that is not its `label`.
const OWN := ["again", "shown"]

## The one walk over [constant STEPS], made the first time an episode asks for its steps. What other classes' static fields read
## as they are made ([TableProducer], [EpisodeCard]: who makes a step, whether locally, its tools) is read off [constant STEPS]
## itself ([method row_of], [method _field]), since the walk's own script may not be loaded yet then.
static func walk() -> StepRows:
	if _walk == null:
		_walk = StepRows.new(STEPS, SHAPES, OWN)
	return _walk


static var _walk: StepRows = null


## Every step of [param ep], in the order it is made.
static func steps_of(ep: TableEpisode) -> Array:
	return walk().steps_of(ep)


## What [param step] of [param ep] is made from: the steps that must exist before it can be. [] for a step no row names.
static func needs_of(ep: TableEpisode, step: String) -> Array:
	return walk().needs_of(ep, step)


## How the producer makes [param step] of [param ep]: `{method, args, finish}`, {} for a step no row names.
static func maker_of(ep: TableEpisode, step: String) -> Dictionary:
	return walk().maker_of(ep, step)


## Who makes [param step], as its record names them: its row's `by`, "agent" where it names none.
static func by_of(step: String) -> String:
	return String(_field(step, "by", "agent"))


## Whether [param step] is made here with no agent.
static func local_of(step: String) -> bool:
	return bool(_field(step, "local", false))


## The tools script a draft of [param step] resumes with; "" where it does not resume.
static func resumes_of(step: String) -> String:
	return String(_field(step, "resumes", ""))


## The `rules/` file [param step]'s maker is told by in [param ep] ("table/painter"); "" where its row names none.
static func rules_of(ep: TableEpisode, step: String) -> String:
	return walk().rules_of(ep, step)


## Who makes each kind of step (a step's first word -> its rows' `by`), for what names a maker by the kind.
static func makers() -> Dictionary:
	if _makers.is_empty():
		for key: Variant in STEPS:
			var row: Dictionary = STEPS[key]
			if row.has("by"):
				_makers[String(key).get_slice(":", 0)] = String(row["by"])
	return _makers


static var _makers := {}


## The key of [param step]'s row: its own name, else its name with its last word `K`; "" for none.
static func row_of(step: String) -> String:
	if STEPS.has(step):
		return step
	var at := step.rfind(":")
	var key := step.left(at) + ":K" if at > 0 else ""
	return key if STEPS.has(key) else ""


## Field [param field] of [param step]'s row, [param default] where it has none.
static func _field(step: String, field: String, default: Variant) -> Variant:
	return (STEPS.get(row_of(step), {}) as Dictionary).get(field, default)


## What is wrong with [param rows] (rows of [constant STEPS]'s shape), read against the episode and producer that answer their
## names ([method StepRows.problems]). [] for none.
static func problems(rows: Dictionary, episode: Object, producer: Object) -> PackedStringArray:
	return StepRows.new(rows, SHAPES, OWN).problems(episode, producer)


## The rows the Episode card shows, in its order: each step's (`{label, again}`, its label what the card calls it) and, after the
## row it follows, each shown row that is no step of its own.
static func shown() -> Dictionary:
	if _shown.is_empty():
		var extra: Dictionary = SHOWN
		for key: Variant in STEPS:
			var row: Dictionary = STEPS[key]
			_shown[key] = {"label": String(row.get("shown", row["label"])), "again": bool(row.get("again", false))}
			for x: Variant in extra:
				var more: Dictionary = extra[x]
				if String(more.get("after", "")) == String(key):
					_shown[x] = {"label": String(more["label"]), "again": bool(more.get("again", false))}
		_shown.make_read_only()
	return _shown


static var _shown := {}
