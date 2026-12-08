extends RefCounted
class_name DeskKit

## DeskKit - what a desk and the parts beside it share ([DeskPart], a letter's, an episode's): the pen's body and the lamp.
##
## Test: tests/legacy/bespoke/letter_check.gd, tests/legacy/bespoke/episode_desk_check.gd.

## The pen's body, in meters; how it eases to where it waits ([constant Pen.REST_LIFT] up).
const PEN_LEN := 0.135
const PEN_R := 0.0048
## The pen's length from nib to top (m), as the desk builds it.
const PEN_TOP := PEN_LEN + 0.02

## Each kind of a desk's candles [param candles] at its share of what [param env] tunes them to, flickering as much as it says
## in the wind it blows on them; the part's own lamp [param lamp] dark - a desk's lamp is the lamp prop standing on it, its light
## its own ([constant DeskLook.THINGS] `lamp`).
static func shine_lamp(lamp: SpotLight3D, candles: DeskLight, look: Dictionary, env: Dictionary) -> void:
	if look.is_empty() or lamp == null:
		return
	lamp.visible = false
	candles.shares = env["lights"]
	candles.flickers = env.get("flicker", {})
	candles.blow(env)
