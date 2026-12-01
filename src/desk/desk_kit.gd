extends RefCounted
class_name DeskKit

## DeskKit - what a desk and the parts beside it share ([DeskPart], a letter's, an episode's): the pen's body and how far ahead a
## word not heard yet is guessed from.
##
## Test: tests/desk/letter_check.gd, tests/desk/episode_desk_check.gd.

## The pen's body, in meters; how it eases to where it waits ([constant Pen.REST_LIFT] up).
const PEN_LEN := 0.135
const PEN_R := 0.0048
## The pen's length from nib to top (m), as the desk builds it.
const PEN_TOP := PEN_LEN + 0.02
## A word not heard yet is guessed at the pace the voice has kept over its last this many words heard, its pauses with them
## ([method DeskPart._pace]); before this many are heard, at [constant DeskScript.SAID_WORD].
const PACE_WORDS := 40
## It goes right first, and is off the pad this long after it sets off: a page never turns sooner after the last action
## before it (the sheet lifts at its foot, where that action was). It comes back over the new page once this share of the
## turn is over: the sheet folded under and the pad's head down again ([method LegalPad.tilt]).
const PARK_CLEAR := 1.0

## The ways a pen keeps time with the voice, each a script of the desk's ([DeskPace]).
const PACES := {
	"desk": {"label": "As it is said", "script": "res://src/desk/desk_pace.gd",
		"blurb": "Each action as its words are said, a little before; a drawing on through the talk about it."},
	"letter": {"label": "Written ahead", "script": "res://src/desk/letter_pace.gd",
		"blurb": "A line written a few words ahead of the voice, a paragraph waited for, sketches dashed off or drawn alone."},
	"episode": {"label": "On its way", "script": "res://src/desk/episode_pace.gd",
		"blurb": "Each write on a way matched to its words: never behind the voice, never past its quickest."},
}


## A desk's lamp [param lamp] at its share of look [param look]'s mood and of what [param env] tunes it to (`lamp`), and each kind
## of its candles [param candles] at its share.
static func shine_lamp(lamp: SpotLight3D, candles: DeskLight, look: Dictionary, env: Dictionary) -> void:
	if look.is_empty() or lamp == null:
		return
	var row: Dictionary = look["lamp"]
	var share := Surroundings.lamp_of(env, float(row.get("share", 1.0))) * Surroundings.share_of(env, "lamp")
	lamp.light_energy = float(row["energy"]) * share
	lamp.visible = share > 0.0
	candles.shares = env["lights"]
