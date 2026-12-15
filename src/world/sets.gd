class_name Sets
extends RefCounted

## Sets - what a set in data/sets/ holds ([Data]): the place a format is shown in, named by the formats shown there (their
## `set`). Its `parts` are the place's - its world, its air and light, the set that stands in it - laid into each such format
## before its own; its `things` what may
## stand about on its top, and its `top` how that is drawn and laid ([DressedTop]).
##
## Names nothing but [Format]: the formats' registry reads a set as it fills.

## What a top is called on a note's cards, and what a designer of a thing for it is told ([TopProps]).
const SAID := {"type": "record", "default": {}, "blurb": "What it is called on a note's cards.", "fields": {
	"it": {"type": "text", "default": "the top", "blurb": "Its name in a sentence."},
	"name": {"type": "text", "default": "The top",
		"blurb": "Its own entry's name on the Props card, and what that stands under..."},
	"group_tip": {"type": "text",
		"default": "What everything stands on. Open it to change what it is made of; Roll draws another.",
		"blurb": "...said on hover..."},
	"tip": {"type": "text", "default": "What everything stands on: what it is made of, its color and its edge.",
		"blurb": "...the entry's own..."},
	"kept_tip": {"type": "text",
		"default": "What everything stands on: a prop from your library. Open its picture to turn it in 3D and refine it.",
		"blurb": "...and where a kept prop plays it."},
	"things": {"type": "text", "default": "Set out", "blurb": "What its things stand under..."},
	"things_tip": {"type": "text", "default": "What is set out. Until one is taken off or added its number chooses them; the first change keeps them. Open one's picture to turn it in 3D and refine it.", "blurb": "...said on hover."},
	"choose": {"type": "text", "default": "Pick another to play this thing, from your library or its own."},
	"choose_top": {"type": "text", "default": "Another to play this one, from your library: any prop with a top to work on."},
	"own": {"type": "text", "default": "Its own", "blurb": "The button back to its own make."},
	"own_tip": {"type": "text", "default": "Back to its own."},
	"roll": {"type": "text", "default": "Another, by a new number: everything you have not set drawn again - the top, where each thing lies and how it looks. What is on it stays."},
	"stays": {"type": "text", "default": "it stays: everything stands on it", "blurb": "Why it is never taken off, said back..."},
	"stays_tip": {"type": "text", "default": "It stays: everything stands on it.", "blurb": "...and on hover."},
	"scene": {"type": "text", "default": "A top seen close, things set out on it round what is worked in the middle.",
		"blurb": "The scene a new thing for it is designed for..."},
	"thing": {"type": "text", "default": "a thing standing or lying there beside the work, as its owner describes it; nothing moves it and nothing is shown on it", "blurb": "...what the scene does with it..."},
	"tall": {"type": "vec2", "default": [1.0, 40.0], "blurb": "...how tall it may stand, least and most (cm)..."},
	"scene_top": {"type": "text",
		"default": "A top seen close from above: things are set out on it round what is worked in the middle.",
		"blurb": "...and the scene a new top is designed for."}}}

const SCHEMA := {"type": "record", "fields": {
	"parts": {"type": "list", "of": Format.PART_ROW,
		"blurb": "The place's parts, as a format's definition writes them: laid in before the own parts of each format that names the set (its `set`, [method Format._read_all])."},
	"top": {"type": "record", "blurb": "A top its things are set out on round what is worked there ([DressedTop]).", "fields": {
		"draws": {"type": "ref", "to": "draws", "required": true,
			"blurb": "What a number draws of it (data/draws/): its `top`, and where it has them a `mat`, the room's `light`, where a `lamp` hangs, and what `flat`, `keyed`, `says` and `stack` name."},
		"form": {"type": "ref", "to": "forms", "required": true, "blurb": "What its top can be told (data/forms/)."},
		"layout": {"type": "ref", "to": "layouts", "required": true,
			"blurb": "How its things are laid round the work (data/layouts/, its `pack`)."},
		"role": {"type": "ref", "to": "roles", "default": "",
			"blurb": "The role a kept prop plays the top itself by; none: it is always drawn."},
		"work": {"type": "ref", "to": "pads", "blurb": "What is worked in its middle, where that is a pad (data/pads/)."},
		"work_size": {"type": "vec2", "default": [0.2, 0.2],
			"blurb": "...and where it is not, how large that is, across and down (meters)."},
		"said": SAID,
		"words": {"type": "list", "of": {"type": "text"}, "default": [],
			"blurb": "The words its code writes as a byte each, after every top's own ([method TopRows.code]): append only - one moved or taken out changes every code ever copied."},
		"light_from": {"type": "key", "default": "",
			"blurb": "The name its layout takes that says where the room's sun or moon comes from (degrees, least and most)."},
		"flat": {"type": "list", "of": {"type": "key"}, "default": [],
			"blurb": "What is drawn whose values are each the look's own."},
		"keyed": {"type": "list", "of": {"type": "key"}, "default": [],
			"blurb": "What is drawn and kept in the look by its name."},
		"lying": {"type": "record",
			"blurb": "What lies by the work's right edge until it is picked up (a pen), the rest set down clear of it.",
			"fields": {
				"what": {"type": "key", "required": true, "blurb": "Its name among what is `keyed`."},
				"many": {"type": "key", "required": true, "blurb": "The look's count of them."},
				"long": {"type": "meters", "required": true, "blurb": "How long it is."},
				"round": {"type": "meters", "required": true, "blurb": "How far round its axis it reaches."},
				"off": {"type": "key", "required": true,
					"blurb": "The name its layout takes for how far out from the edge it lies,"},
				"at": {"type": "key", "required": true, "blurb": "...how far along it,"},
				"turn": {"type": "key", "required": true,
					"blurb": "...how far it is turned out (degrees), each the least and the most,"},
				"apart": {"type": "key", "required": true, "blurb": "...how much further out each after the first lies,"},
				"shift": {"type": "key", "required": true, "blurb": "...and how far along"},
				"sway": {"type": "key", "required": true, "blurb": "...and turned (degrees) it may be, either way."}}}}},
	"things": {"type": "map", "required": true, "blurb": "The things it may have.", "of": {"type": "record", "fields": {
		"label": {"type": "text", "required": true, "blurb": "What it is called, with its article."},
		"blurb": {"type": "text", "required": true, "blurb": "What it is."},
		"tall": {"type": "toggle", "required": true,
			"blurb": "Kept back from the pad: it would stand in the pen's or the camera's way."},
		"weight": {"type": "number", "required": true,
			"blurb": "How often it is chosen among the things lying about: none for a candle, which its desk's mood sets down ([constant Surroundings.LIGHTS]), and none for what is only ever chosen ([method DressedTop.of]'s `picks`)."},
		"lit": {"type": "toggle", "blurb": "It burns."},
		"burns": {"type": "number", "min": 0.0, "blurb": "How often it is the one set down where the light asks for candles."},
		"twice": {"type": "toggle", "blurb": "Two of it may lie about at once."},
		"shines": {"type": "toggle",
			"blurb": "It throws a light of its own (a lamp's, its prop's: [constant Surroundings.LIGHTS] `lamp` sets it down)."},
		"aims": {"type": "toggle", "blurb": "It turns to face the work wherever it stands."},
		"reaches": {"type": "meters", "blurb": "How far its make reaches its head out from its base, over the work."},
		"foot": {"type": "meters",
			"blurb": "How far round it what stands on the desk reaches, where its make reaches out over the desk (a lamp's head)."},
		"layer": {"type": "toggle", "blurb": "It lies under the pad, not on the desk ([DressedTop])."},
		"face": {"type": "key",
			"blurb": "The material of what must be seen of it, kept in the frame before the rest ([method StoodOn.packed]; a dog tag's bone)."},
		"stack": {"type": "record", "blurb": "Several of its make lie closed in a pile ([method Stacked.shut]).", "fields": {
			"draws": {"type": "key", "required": true,
				"blurb": "What is drawn of them (the top's `draws`): a list, each one's own."},
			"most": {"type": "number", "min": 0.1, "required": true,
				"blurb": "The most the pile stands (centimeters): its pages are thinned to keep under it."}}},
		"says": {"type": "map", "of": {"type": "key"},
			"blurb": "What its faces say, each face by what is drawn for it (the top's `draws`)."},
		"writes": {"type": "record", "blurb": "The note's words are written on it.", "fields": {
			"margin": {"type": "meters", "required": true, "blurb": "Its margin."},
			"tilt": {"type": "number", "required": true, "blurb": "How far off square they are written, either way (radians)."}}},
		"reads": {"type": "toggle",
			"blurb": "Its front faces the writer, half a turn either way ([method SetDown.turned])."}}}}}}
