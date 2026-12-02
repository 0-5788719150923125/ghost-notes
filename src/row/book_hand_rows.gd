extends VBoxContainer
class_name BookHandRows

## BookHandRows - what a book written in a hand by a pen brings the Format card (the `book_hand` part's `card`; the notebook): no
## rows of its own (the hand is the shared Handwriting row), but the walk the reading reads by ([FormatWalk]), which rests the
## voice where the pen needs it ([method BookHandPart.voiced]). The walk is handed the session it is read in: the seed the
## reading's session will be drawn from ([method ReadingPanel.session_seed]) and the hand the Handwriting row has chosen ([member
## ShowFeed.hand]), so its rests are sized on the pages and lines that session writes.

var _panel: ReadingPanel = null


static func for_note(ctx: Dictionary) -> BookHandRows:
	var card := BookHandRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	if card._panel != null:
		var panel := card._panel
		card._panel.walk = FormatWalk.new(String(ctx.get("format", "")), func() -> Dictionary:
			return {"seed": panel.session_seed(), "hand": Director.hand} if is_instance_valid(panel) else {})
	return card


func capture() -> Dictionary:
	return {}


func apply(_cfg: Dictionary) -> void:
	pass
