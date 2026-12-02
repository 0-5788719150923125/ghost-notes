extends RefCounted
class_name DeskKit

## DeskKit - what a desk and the parts beside it share ([DeskPart], a letter's, an episode's): the pen's body and the lamp.
##
## Test: tests/world/letter_check.gd, tests/table_show/episode_desk_check.gd.

## The pen's body, in meters; how it eases to where it waits ([constant Pen.REST_LIFT] up).
const PEN_LEN := 0.135
const PEN_R := 0.0048
## The pen's length from nib to top (m), as the desk builds it.
const PEN_TOP := PEN_LEN + 0.02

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
