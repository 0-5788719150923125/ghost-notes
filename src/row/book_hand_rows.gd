extends VBoxContainer
class_name BookHandRows

## BookHandRows - what a book written in a hand by a pen brings the Format card (the `book_hand` part's `card`; the notebook): no
## rows of its own (the hand is the shared Handwriting row), but the walk the reading reads by ([FormatWalk]), which rests the
## voice where the pen needs it ([method BookHandPart.voiced]). The walk is handed the session it is read in: the seed the
## reading's session will be drawn from ([method ReadingPanel.session_seed]) and the hand the Handwriting row has chosen ([member
## ShowFeed.hand]), so its rests are sized on the pages and lines that session writes - and what the note sets of the format's
## parts (`parts`, the cards' [member ReadingPanel.document_parts]), so they are sized on what the pen writes of its citations.

var _panel: ReadingPanel = null


static func for_note(ctx: Dictionary) -> BookHandRows:
	var card := BookHandRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	if card._panel != null:
		var panel := card._panel
		card._panel.walk = FormatWalk.new(String(ctx.get("format", "")), func() -> Dictionary:
			return {"seed": panel.session_seed(), "hand": Director.hand, "parts": _parts_of(panel)} if is_instance_valid(panel) \
				else {})
	return card


## What the note sets of its format's parts, as the Format card hands it to the document (`parts`; {} before it does).
static func _parts_of(panel: ReadingPanel) -> Dictionary:
	var got: Variant = panel.document_parts.get("parts")
	var d: Variant = (got as Callable).call() if got is Callable else {}
	return (d as Dictionary).get("parts", {}) if d is Dictionary and (d as Dictionary).get("parts") is Dictionary else {}


func capture() -> Dictionary:
	return {}


func apply(_cfg: Dictionary) -> void:
	pass
