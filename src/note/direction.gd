extends RefCounted
class_name Direction

## Direction - where to take what is made next, beside the note's own words. The brief says what a
## show is, every episode; a direction says what the next one does ("explain a Turing machine") without the brief being
## edited.
##
## A component of any note, an entry of its Episodes card ([DirectionCard]), which keeps it in the note's `ghost: direction:`
## block, and whatever runs agents for the note reads it from there through this, never naming the card (a table's
## show's episodes hand it to their producer, [method Pipeline.with_after]).
##
## An episode keeps the direction it was made from: its producer writes it into the episode as the first step when the
## plan is first made ([method ShowProducer._opening]), and every agent behind that episode reads the episode's
## copy. The card can be written for the next episode without a made one changing under it; taking the card's words up
## again into a made one (its row's ⟳) is a choice, after which what was made from it goes stale.

## The block it keeps under `ghost:`.
const KEY := "direction"
## The most characters a direction holds: its field takes no more from a hand, a writer's change past it is refused
## ([member TextField.most], [member TalkedOver.most]), and one already longer is refused, never cut, by whatever hands it on
## ([method problem]).
const MOST := 6000


## The direction [param block] (the note's `direction:` block, as the card captures it) carries: its words, trimmed and whole,
## "" for none.
static func text_of(block: Variant) -> String:
	if not (block is Dictionary):
		return ""
	return String((block as Dictionary).get("text", "")).strip_edges()


## The direction in the note [param raw] as it is written, "" for none: its own lines alone are read, so hundreds of versions of a
## long note are read in moments.
static func in_note(raw: String) -> String:
	var head := String(FrontMatter.split(raw)["head"]) + "\n"
	var own: RegExMatch = null
	for m in RegEx.create_from_string("(?m)^( +)%s: *\\n((?:\\1 +.*\\n)+)" % KEY).search_all(head):
		if own == null or m.get_string(1).length() < own.get_string(1).length():
			own = m
	if own == null:
		return ""
	var got: Dictionary = MiniYaml.parse(own.get_string(2).dedent())
	return String((got["data"] as Dictionary).get("text", "")) if bool(got["ok"]) and got["data"] is Dictionary else ""


## What an episode not made yet goes by: the name its direction [param text] gives it on a line of its own,
## `**The name.** Wetware.`, or else its first sentence.
static func opening(text: String) -> String:
	var named := RegEx.create_from_string("(?m)^\\*\\*The name\\.\\*\\* *(.+)$").search(text)
	var line := named.get_string(1).strip_edges() if named != null else text.strip_edges().get_slice("\n", 0)
	var end := line.find(". ")
	return line.left(end) if end > 0 else line.trim_suffix(".")


## Why the direction [param text] cannot go to an agent as it is, "" when it can: longer than [constant MOST]. Whatever hands it
## on refuses until it is shortened.
static func problem(text: String) -> String:
	var n := text.strip_edges().length()
	if n <= MOST:
		return ""
	return "The Direction is %d characters, and an agent takes at most %d: shorten them by %d, and Generate runs." \
		% [n, MOST, n - MOST]


## What an episode takes up of the note's direction [param text] as a person presses: its words, as its file's line, where it is
## neither [param planned] nor has a direction yet - a made one keeps its own - null for nothing, and `{"error": why}` while it is
## too long for an agent ([method problem]).
static func taken(text: Variant, planned: bool, has_one: bool) -> Variant:
	var said := String(text).strip_edges() if text is String else ""
	var over := problem(said)
	if not over.is_empty():
		return {"error": over}
	return null if said.is_empty() or planned or has_one else said + "\n"
