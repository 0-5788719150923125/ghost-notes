extends FormatPart
class_name DeskLookPart

## DeskLookPart - what a note says of the desk it is shown at (a letter's, an episode's, a pop-up book's), its rows on the Format
## card ([PartRows]): what is written on its index cards, and - set on the Props card ([DeskProps], a row's `set_on`: the Format
## card draws no control for it) - which desk by number (0: the note's own), what is on it, which kept props play its things and
## how each is turned, placed and sized; the Props card shows them all as one code ([method DeskRows.code]). The desk is drawn
## from them ([DeskLook], [method DeskLook.picks_of]); a format reads them as its settings ([method rows_over]). A note that kept
## them in its Format block (`was`) has them taken into its `parts` the first time it opens ([method PartRows.apply]). How each
## thing is turned, placed and sized is the thing's own `placed` facet ([Things]), laid here by name as the document is made
## ([constant Things.MAPS]); a note's block keeps none of it (an episode at the desk keeps it on its own, [EpisodeOwn]).
##
## Test: tests/legacy/bespoke/letter_rows_check.gd, tests/legacy/bespoke/episode_desk_check.gd,
## tests/legacy/bespoke/desk_placed_check.gd.

const FIELDS := {
	"seed": {"was": "seed", "label": "The desk's number", "type": "seed", "default": 0, "note": true, "set_on": "Props",
		"blurb": "Which desk, by number: its paper, ink and pen, its top, where each thing on it lies and how it looks, and the lamp. Held in the desk's code on the Props card, whose Roll draws another; 0 is the note's own."},
	"card_text": {"was": "card_text", "label": "On the index cards", "type": "text", "default": "", "note": true,
		"empty": "Nothing - the cards are blank",
		"blurb": "Written on the top index card or sticky note in the writer's hand and the desk's ink, line for line as typed here - smaller where it needs the room, wrapped to the card's width. Nothing on the desk moves for it: the cards lie where the desk's number put them, and the writing turns to read the nearest way up from the writer's seat. Seen at once while the show plays, paused or not."},
	"things": {"was": "things", "label": "On the desk", "type": "list", "of": {"type": "key"}, "default": null, "note": true,
		"blurb": "What is on the desk, a key each: the desk's own things, and `kept:<name>` for a prop from the library standing on it as itself - as set out on the Props card (none: what the desk's number draws)."},
	"makes": {"was": "makes", "label": "Played by", "type": "map", "of": {"type": "map"}, "default": {}, "note": true,
		"blurb": "The kept props that play the desk's things, `{kind: {kept: name}}` (a desk thing refined on the Props card)."},
	"turns": {"label": "Turned", "type": "map", "of": {"type": "degrees"}, "default": {}, "note": true,
		"blurb": "How each thing on the desk is turned where the note set it on the Props card, `{kind: degrees}` about the upright (0 its front to the writer) - the rest turned as the desk's number lays them. Each thing's own (its `placed` facet's `turn`), laid here by name."},
	"places": {"label": "Placed", "type": "map", "of": {"type": "list", "of": {"type": "number"}}, "default": {}, "note": true,
		"blurb": "Where each thing on the desk lies where the note set it on the Props card, `{kind: [x, z]}`, its middle in meters from the pad's (`[x, z, x0, z0]` with where it was held before a hand moved it) - the rest where the desk's number packs them, round it. A thing placed stands there whatever is beside or under it. Each thing's own (its `placed` facet's `at`), laid here by name."},
	"sizes": {"label": "Sized", "type": "map", "of": {"type": "times"}, "default": {}, "note": true,
		"blurb": "How large each thing on the desk is where the note set it on the Props card, `{kind: times}` its own size. Each thing's own (its `placed` facet's `size`), laid here by name."},
	"top": {"label": "The desk", "type": "map", "default": {}, "note": true,
		"blurb": "What the note set of the desk itself on the Props card ([DeskMake]): its top's make, color, grain, boards, edge, inlay and relief, `{field: value}` with its `seed` where it was rolled - the rest the desk's number draws."},
}


## The note's rows for its desk: [param rows] (its Format block) with this part's settings over it - what [method
## DeskLook.picks_of] and a desk's number read.
func rows_over(rows: Dictionary) -> Dictionary:
	var out := rows.duplicate(true)
	for k: Variant in FIELDS:
		var v: Variant = setting(k)
		if v == null or (v is Dictionary and (v as Dictionary).is_empty()) or (v is String and String(v).is_empty()) \
				or (k == "seed" and int(v) == 0):
			continue
		out[k] = v
	return out
