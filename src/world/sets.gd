class_name Sets
extends RefCounted

## Sets - what a set in data/sets/ holds ([Data]): the place a format is shown in, named by the formats shown there (their
## `set`). Its `parts` are the place's - its world, its air and light, the set that stands in it - laid into each such format
## before its own; its `things` what may stand about on a desk ([DeskLook]).
##
## Names nothing but [Format]: the formats' registry reads a set as it fills.

const SCHEMA := {"type": "record", "fields": {
	"parts": {"type": "list", "of": Format.PART_ROW,
		"blurb": "The place's parts, as a format's definition writes them: laid in before the own parts of each format that names the set (its `set`, [method Format._read_all])."},
	"things": {"type": "map", "required": true, "blurb": "The things it may have.", "of": {"type": "record", "fields": {
		"label": {"type": "text", "required": true, "blurb": "What it is called, with its article."},
		"blurb": {"type": "text", "required": true, "blurb": "What it is."},
		"tall": {"type": "toggle", "required": true,
			"blurb": "Kept back from the pad: it would stand in the pen's or the camera's way."},
		"weight": {"type": "number", "required": true,
			"blurb": "How often it is chosen among the things lying about: none for a candle, which its desk's mood sets down ([constant Surroundings.LIGHTS]), and none for what is only ever chosen ([method DeskLook.of]'s `picks`)."},
		"lit": {"type": "toggle", "blurb": "It burns."},
		"shines": {"type": "toggle",
			"blurb": "It throws a light of its own (a lamp's, its prop's: [constant Surroundings.LIGHTS] `lamp` sets it down)."},
		"aims": {"type": "toggle", "blurb": "It turns to face the work wherever it stands."},
		"foot": {"type": "meters",
			"blurb": "How far round it what stands on the desk reaches, where its make reaches out over the desk (a lamp's head)."},
		"layer": {"type": "toggle", "blurb": "It lies under the pad, not on the desk ([method DeskLook._desk])."},
		"face": {"type": "key",
			"blurb": "The material of what must be seen of it, kept in the frame before the rest ([method DeskLook._pack]; a dog tag's bone)."},
		"stack": {"type": "vec2",
			"blurb": "How many of its make lie closed in a stack, least and most - a book's make ([method DeskLook.stacked])."},
		"reads": {"type": "toggle",
			"blurb": "Its front faces the writer, half a turn either way ([method DeskLook._read_way])."}}}}}}
