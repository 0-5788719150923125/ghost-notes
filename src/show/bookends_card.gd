extends VBoxContainer
class_name BookendsCard

## BookendsCard - the intro and the outro: seconds held before the first word and after the last
## (next/notes.md; one card per section, in every panel that has it). Its block in a document is
## `bookends:`.
##
## Like the Look they are the Director's, so they hold in every session a picture is made in. What the
## picture does during them is the presentation's, so [method _init] takes the two tooltips (the
## defaults are a written chapter's).
##
## Focus is how long the picture takes to come into focus as it fades up ([member ShowFeed.focus_in]), in any format.
##
## The opening is picked here too: what the picture does through the intro ([Openings]: none, out of
## focus, the show's name over it), the Director's beside the holds ([method Director.set_opening]).
## Shown only while the format in use draws an opening ([method Format.uses] "opening").

## The block this card keeps under a document's `ghost:` key.
const KEY := "bookends"

const INTRO_TIP := ("Seconds of held opening before the narration starts, so the video fades up "
	+ "onto something, seen a few seconds, instead of beginning mid-word. If Ambience is on, the bed plays alone "
	+ "through it. On the tablet the hand waits for it too: the screen wakes when it ends. "
	+ "Applies to the next reading or render, not the take already playing. Under about "
	+ "4s the bed is still swelling when the voice arrives; 0 turns the intro off.")
const OUTRO_TIP := ("Seconds held after the last word, fading picture and sound out together. The "
	+ "ambience bed takes about 7s to decay, so a shorter outro will cut its tail off. "
	+ "0 ends the video on the final syllable.")
## The holds and the opening, the Director's; the intro's and the outro's words are the workspace's ([method for_note]).
const ROWS := {
	"intro": {"type": "seconds", "label": "Intro", "default": 5.0, "blurb": ""},
	"focus": {"type": "seconds", "label": "Focus", "max": 15.0,
		"blurb": "Seconds the picture takes to come into focus as it fades up, from the first frame: it opens thrown far out of focus and clears as a camera finds its focus. Taken out of the intro, never more of it than there is. 0 opens sharp."},
	"outro": {"type": "seconds", "label": "Outro", "default": 6.0, "blurb": ""},
	"opening": {"type": "choice", "label": "Opening", "default": "none",
		"blurb": "What the picture does through the intro, before the show begins."},
}

var _form: SchemaForm


## This card for a note's panel, from what the panel says of itself ([method NoteCards.make]):
## `intro_tip` / `outro_tip` - what the holds are, in that workspace's words.
static func for_note(ctx: Dictionary) -> BookendsCard:
	return BookendsCard.new(String(ctx.get("intro_tip", INTRO_TIP)), String(ctx.get("outro_tip", OUTRO_TIP)))


func _init(intro_tip := INTRO_TIP, outro_tip := OUTRO_TIP) -> void:
	var rows := ROWS.duplicate(true)
	rows["intro"]["blurb"] = intro_tip
	rows["outro"]["blurb"] = outro_tip
	rows["opening"].merge({"options": Openings.ROWS.keys(), "labels": {}, "tips": {}})
	for k in Openings.ROWS:
		rows["opening"]["labels"][k] = Registry.label(Openings.ROWS, k)
		rows["opening"]["tips"][k] = Registry.blurb(Openings.ROWS, k)
	_form = SchemaForm.bound(rows, func(k: String) -> Variant:
		return {"intro": Director.intro_hold, "focus": Director.focus_in, "outro": Director.outro_hold,
			"opening": Director.opening}[k], _write)
	add_child(_form)
	_show_opening()


## A row moved: the Director takes it and saves it.
func _write(k: String, v: Variant) -> void:
	match k:
		"intro":
			Director.set_intro_hold(float(v))
		"focus":
			Director.set_focus_in(float(v))
		"outro":
			Director.set_outro_hold(float(v))
		"opening":
			Director.set_opening(String(v))


func _enter_tree() -> void:
	if not Director.format_changed.is_connected(_show_opening):
		Director.format_changed.connect(_show_opening)


func _ready() -> void:
	_show_opening()


func _exit_tree() -> void:
	if Director.format_changed.is_connected(_show_opening):
		Director.format_changed.disconnect(_show_opening)


## The rows as the Director has them, the opening's shown only while the format in use draws one.
func _show_opening() -> void:
	_form.refresh()
	_form.show_row("opening", Format.uses(Director.resolved_format(), "opening"))


## The block for a document.
func capture() -> Dictionary:
	return {"intro": snappedf(Director.intro_hold, 0.01), "outro": snappedf(Director.outro_hold, 0.01),
		"focus": snappedf(Director.focus_in, 0.01), "opening": Director.opening}


## ...and back, so the card shows the holds and the Director saves them. A hold the block does not name is left as it is, and so
## is the opening (none, as a note opens: [method Director.reset_show]).
func apply(block: Dictionary) -> void:
	for k in ["intro", "outro", "focus", "opening"]:
		if block.has(k):
			_write(k, block[k])
	_show_opening()
