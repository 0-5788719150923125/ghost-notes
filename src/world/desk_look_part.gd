extends FormatPart
class_name DeskLookPart

## DeskLookPart - what a note says of the desk it is shown at (a letter's, an episode's, a pop-up book's), its rows on the Format
## card ([PartRows]): which desk by number (0: the note's own), what is written on its index cards, and - ticked on the Props card
## ([DeskProps]) - what is on it and which kept props play its things. The desk is drawn from them ([DeskLook], [method
## DeskLook.picks_of]); a format reads them as its settings ([method rows_over]). A note that kept them in its Format block
## (`was`) has them taken into its `parts` the first time it opens ([method PartRows.apply]).
##
## Test: tests/row/letter_rows_check.gd, tests/table/episode_desk_check.gd.

const FIELDS := {
	"seed": {"was": "seed", "label": "Seed", "type": "seed", "default": 0, "note": true,
		"roll": "Another desk, drawn at random: the same things, placed and colored anew.",
		"blurb": "Which desk, by number: its paper, ink and pen, its top, where each thing on it lies and how it looks, and the lamp - never what is on it (the Props card's) or how it is lit (the Environment card's), nor how the words are written. 0 is the note's own desk, the same every time; any other number is a desk of its own. Seen at once while the show plays, paused or not."},
	"card_text": {"was": "card_text", "label": "On the index cards", "type": "text", "default": "", "note": true,
		"empty": "Nothing - the cards are blank",
		"blurb": "Written on the top index card or sticky note in the writer's hand and the desk's ink, line for line as typed here - smaller where it needs the room, wrapped to the card's width. Nothing on the desk moves for it: the cards lie where the desk's number put them, and the writing turns to read the nearest way up from the writer's seat. Seen at once while the show plays, paused or not."},
	"things": {"was": "things", "label": "On the desk", "type": "list", "default": null, "note": true,
		"blurb": "What is on the desk, a key each of the desk's things, as ticked on the Props card (none: what the desk's number draws)."},
	"makes": {"was": "makes", "label": "Played by", "type": "map", "default": {}, "note": true,
		"blurb": "The kept props that play the desk's things, `{kind: {kept: name}}` (a desk thing refined on the Props card)."},
	"turns": {"label": "Turned", "type": "map", "default": {}, "note": true,
		"blurb": "How each thing on the desk is turned where the note set it on the Props card, `{kind: degrees}` about the upright (0 its front to the writer) - the rest turned as the desk's number lays them."},
	"top": {"label": "The desk", "type": "map", "default": {}, "note": true,
		"blurb": "What the note set of the desk itself on the Props card ([DeskMake]): its top's make, color, grain, boards, edge, inlay and relief, `{field: value}` with its `seed` where it was rolled - the rest the desk's number draws."},
}


## The note's rows for its desk: [param rows] (its Format block) with this part's settings over it - what [method
## DeskLook.picks_of] and a desk's number read.
func rows_over(rows: Dictionary) -> Dictionary:
	var out := rows.duplicate(true)
	for k in FIELDS:
		var v: Variant = setting(k)
		if v == null or (v is Dictionary and (v as Dictionary).is_empty()) or (v is String and String(v).is_empty()) \
				or (k == "seed" and int(v) == 0):
			continue
		out[k] = v
	return out
