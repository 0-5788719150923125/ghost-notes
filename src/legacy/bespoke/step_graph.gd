extends RefCounted
class_name StepGraph

## StepGraph - the kinds of step a table show's episode is made in, a row each: what each is called and who makes it. Which
## steps an episode has, in order, and what each is made from are the episode's code ([method TableEpisode.steps], [method
## TableEpisode.needs]); each is made by the maker its row's key calls ([method TableProducer._make_step]).
##
## A row is keyed by its step's name, `K` standing for what it is made once for each of (a card, a beat, a layer, a printing:
## [StepPlan]). Its fields, besides its `label` and `blurb`: `by`, who makes it, as its record names them (none where code makes
## it); `local`, made here with no agent; `rules`, the `rules/` file its maker is told by ([method rules_of]); `resumes`, the
## tools script a draft of it resumes with; `again`, whether it has a redo of its own; `shown`, what the Episode card calls it
## where that is not its label.

## The fields a row may have.
const FIELDS := ["label", "blurb", "by", "local", "rules", "resumes", "again", "shown"]

## The table's steps, a row each, in the order they are made.
const STEPS := {
	"direction": {"label": "Direction", "blurb": "The Direction card's words, taken up as the episode's first step.",
		"by": "author", "local": true, "again": true},
	"references": {"label": "References",
		"blurb": "The characters, places and things the episode is made with, written from the brief: each locked one kept.",
		"by": "writer", "rules": "table/references", "again": true},
	"plan": {"label": "Plan", "blurb": "The producer plans the episode: its title, its spread or beats, its look.",
		"by": "producer", "rules": "table/producer", "again": true},
	"draw": {"label": "Draw", "blurb": "The deck shuffled and cut from the seed.", "local": true, "again": false},
	"prep": {"label": "Preparation", "blurb": "A game's master prepares in secret: the world and every player's sheet.",
		"by": "game master", "rules": "table/game_master", "again": true},
	"diorama": {"label": "Diorama", "blurb": "The model of the land a game is played on.", "by": "model maker",
		"rules": "table/diorama", "shown": "The land", "again": true},
	"model": {"label": "Model", "blurb": "What the episode builds, designed first.", "by": "modeler", "rules": "table/modeler",
		"resumes": "res://src/legacy/bespoke/model_tools.gd", "again": true},
	"solve": {"label": "Solve", "blurb": "The plan's problem worked and checked by a computer before the table is set.",
		"by": "solver", "rules": "table/solver", "resumes": "res://src/legacy/bespoke/solver_tools.gd", "shown": "Worked",
		"again": true},
	"design:K": {"label": "Design", "blurb": "Card K drawn up, shown the cards designed before it.", "by": "designer",
		"rules": "table/designer", "again": true},
	"image:back": {"label": "Back", "blurb": "The deck's own back.", "by": "painter", "rules": "table/painter", "again": true},
	"image:back:K": {"label": "Printing's back", "blurb": "The back of each printing the drawn cards are in.", "by": "painter",
		"rules": "table/painter", "shown": "Back", "again": true},
	"image:surface": {"label": "Cloth", "blurb": "The cloth the table stands on.", "by": "painter", "rules": "table/painter",
		"again": true},
	"image:backdrop": {"label": "Room", "blurb": "The room around the table.", "by": "painter", "rules": "table/painter",
		"again": true},
	"table": {"label": "Table", "blurb": "The table set from the plan, looking at its cloth and room; a format's own landed.",
		"by": "set dresser", "rules": "table/set_dresser", "resumes": "res://src/legacy/bespoke/set_dresser_tools.gd",
		"shown": "Set", "again": true},
	"image:height": {"label": "Depth", "blurb": "The painting's height map, where the table lays it to be read in depth.",
		"by": "painter", "rules": "table/painter", "again": false},
	"image:face": {"label": "Face", "blurb": "What is painted, painted first on the surface the table stands it on.",
		"by": "painter", "rules": "table/painter", "shown": "Picture to copy", "again": true},
	"check:face": {"label": "Face check", "blurb": "The art director looks at the face painted first.", "by": "art director",
		"rules": "table/art_director", "shown": "Art check", "again": false},
	"layers": {"label": "Layers", "blurb": "The order the face is painted again in, layer by layer.", "by": "art director",
		"rules": "table/art_director", "again": true},
	"image:layer:K": {"label": "Layer", "blurb": "Layer K painted over the one before it.", "by": "painter",
		"rules": "table/painter", "again": true},
	"skin": {"label": "Skin", "blurb": "What is painted designed on its surface, from the face and its layers.",
		"by": "decorator", "rules": "table/decorator", "resumes": "res://src/legacy/bespoke/decorator_tools.gd",
		"shown": "What is painted", "again": true},
	"acts": {"label": "Acts", "blurb": "The puppeteer blocks the work at the table as it is set.", "by": "puppeteer",
		"rules": "table/puppeteer", "resumes": "res://src/legacy/bespoke/puppeteer_tools.gd", "shown": "Work", "again": true},
	"ink": {"label": "Ink", "blurb": "What the work writes that TeX lays out.", "by": "code", "local": true, "again": false},
	"image:card:K": {"label": "Card", "blurb": "Card K painted in the deck's hand; a written card is its writing.",
		"by": "painter", "rules": "table/painter", "shown": "Painting", "again": true},
	"check:K": {"label": "Check", "blurb": "The art director looks at card K's painting, until it is read.", "by": "art director",
		"rules": "table/art_director", "shown": "Art check", "again": false},
	"say:intro": {"label": "Intro", "blurb": "The reader opens the video, knowing no card.", "by": "reader",
		"rules": "table/reader", "again": true},
	"say:K": {"label": "Passage", "blurb": "Beat K's words: a card turned over, a beat's work, a stretch of a game.",
		"by": "reader", "rules": "table/reader", "shown": "Reading", "again": true},
	"say:work:K": {"label": "Work passage", "blurb": "The words said while card K's work is done, after its own.", "by": "reader",
		"rules": "table/reader", "shown": "Over its work", "again": true},
	"say:close": {"label": "Close", "blurb": "The reader closes, the whole spread on the table.", "by": "reader",
		"rules": "table/reader", "again": true},
	"script": {"label": "Script", "blurb": "The passages and the marks between them, ready for the voice.", "local": true,
		"again": false},
	"minis": {"label": "Figures", "blurb": "A game's figures modeled, once it is played.", "by": "model maker",
		"rules": "table/diorama", "again": true},
	"image:map:K": {"label": "Map", "blurb": "A map the session turned out to need.", "by": "painter", "rules": "table/painter",
		"again": true},
	"image:figure:K": {"label": "Figure", "blurb": "A figure's own picture.", "by": "painter", "rules": "table/painter",
		"again": true},
	"image:reveal:K": {"label": "Reveal", "blurb": "A picture shown to the players.", "by": "painter", "rules": "table/painter",
		"shown": "Picture", "again": true},
	"image:page:K": {"label": "Page", "blurb": "A page of the game's book, painted beside its figures and its window of pages.",
		"by": "painter", "rules": "table/painter", "again": true},
	"image:set:K": {"label": "Set", "blurb": "A sticker book's set, painted once.", "by": "painter", "rules": "table/painter",
		"again": true},
	"check:set:K": {"label": "Set check", "blurb": "The art director looks at set K's painting beside what its painter was told.",
		"by": "art director", "rules": "table/art_director", "shown": "Art check", "again": false},
	"image:angle:K": {"label": "Angle", "blurb": "Another angle on a set, from its first painting.", "by": "painter",
		"rules": "table/painter", "again": true},
	"check:angle:K": {"label": "Angle check",
		"blurb": "The art director looks at angle K's painting beside what its painter was told.", "by": "art director",
		"rules": "table/art_director", "shown": "Art check", "again": false},
	"kit:K": {"label": "Carries",
		"blurb": "How character K is built and what it carries or wears on its body, read from its looks: its stand-in built to it, and what it carries told to its painters and drawn on that stand-in in every guide.",
		"by": "writer", "rules": "cartoon/carried", "again": false},
	"image:model:K": {"label": "Character", "blurb": "A character's model sheet.", "by": "painter", "rules": "table/painter",
		"again": true},
	"check:model:K": {"label": "Character check",
		"blurb": "The art director looks at character K's model sheet beside its painter's brief.", "by": "art director",
		"rules": "table/art_director", "shown": "Art check", "again": false},
	"image:pose:K": {"label": "Pose", "blurb": "A character in another pose, from its model.", "by": "painter",
		"rules": "table/painter", "again": true},
	"check:pose:K": {"label": "Pose check",
		"blurb": "The art director looks at pose K's painting beside what its painter was told.", "by": "art director",
		"rules": "table/art_director", "shown": "Art check", "again": false},
	"poses:K": {"label": "Poses",
		"blurb": "The poses a character stands in on the night's pages, painted where its bank lacks them.", "by": "painter",
		"rules": "cartoon/poses", "again": false},
	"image:thing:K": {"label": "Thing", "blurb": "A thing of the sticker book, painted once.", "by": "painter",
		"rules": "table/painter", "again": true},
	"check:thing:K": {"label": "Thing check",
		"blurb": "The art director looks at thing K's painting beside what its painter was told.", "by": "art director",
		"rules": "table/art_director", "shown": "Art check", "again": false},
	"page_look": {"label": "Page look",
		"blurb": "The art director looks at the laid pages beside the words said over them, in order or anywhere in the night, and stages again any that mislead.",
		"by": "art director", "rules": "table/page_look", "again": true},
	"acting": {"label": "Acting",
		"blurb": "The writer acts the night in beats on its words: at words someone says, who takes which drawing of their kit, which face, and where their eyes look.",
		"by": "writer", "rules": "table/acting", "again": true},
}

## The rows the Episode card shows that are no step of their own (a beat, shown as its passage is made), each
## `after` the row it follows.
const SHOWN := {
	"beat:K": {"label": "Beat", "again": true, "after": "say:K"},
}

## Who makes [param step], as its record names them: its row's `by`, "agent" where it names none.
static func by_of(step: String) -> String:
	return String(_field(step, "by", "agent"))


## Whether [param step] is made here with no agent.
static func local_of(step: String) -> bool:
	return bool(_field(step, "local", false))


## The tools script a draft of [param step] resumes with; "" where it does not resume.
static func resumes_of(step: String) -> String:
	return String(_field(step, "resumes", ""))


## The `rules/` file [param step]'s maker is told by in [param ep] ("table/painter"); "" where its row names none. A game's
## passages are said by its master.
static func rules_of(ep: TableEpisode, step: String) -> String:
	var key := row_of(step)
	if key in ["say:intro", "say:K", "say:close"] and ep.wants_game():
		return "table/game_master"
	return String(_field(step, "rules", ""))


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


## What is wrong with [param rows] (rows of [constant STEPS]'s shape): a row with no label or blurb or a field no reader knows, a
## row made by nobody named, two rows of one kind made by two makers, a local row naming an agent's rules or tools, a tools script
## or a `rules/` file that is not there. [] for none.
static func problems(rows: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var bys := {}
	for key: Variant in rows:
		var row: Dictionary = rows[key]
		var at := "the row '%s'" % key
		for f: Variant in ["label", "blurb"]:
			if not (row.get(f) is String) or String(row[f]).is_empty():
				out.append("%s has no %s" % [at, f])
		for f: Variant in row:
			if not FIELDS.has(String(f)):
				out.append("%s has the field '%s', which no reader knows" % [at, f])
		if row.has("by"):
			var kind := String(key).get_slice(":", 0)
			if not (row["by"] is String) or String(row["by"]).is_empty():
				out.append("%s names nobody by" % at)
			elif bys.has(kind) and bys[kind] != row["by"]:
				out.append("%s is made by the %s, and another '%s' row by the %s" % [at, row["by"], kind, bys[kind]])
			bys[kind] = row["by"]
		if bool(row.get("local", false)) and (row.has("rules") or row.has("resumes")):
			out.append("%s is made here with no agent, and names an agent's rules or tools" % at)
		if row.has("resumes") and not ResourceLoader.exists(String(row["resumes"])):
			out.append("%s resumes with %s, which is no script" % [at, row["resumes"]])
		if row.has("rules") and not FileAccess.file_exists("%s/%s.yaml" % [Rules.DIR, row["rules"]]):
			out.append("%s is told by rules/%s.yaml, which is not there" % [at, row["rules"]])
	return out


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
