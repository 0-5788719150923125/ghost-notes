extends RefCounted
class_name SunReach

## SunReach - how far a sun's own shadows are drawn, and how they end: no farther than the ground a shot shows ([method of]),
## fading into the shade past them ([FarShade]).
##
## IT NAMES NOTHING OF A PLACE: what a place costs is counted with it ([WorldBill]), and the window that is sent the count
## compiles all this names before its first picture (tests/app/boot_reach_check.gd).
##
## Test: tests/world/far_shade_unit.gd.

## The share of their reach at which a light's maps begin to fade where [FarShade] takes over.
const FADES := 0.45
## How far over the farthest ground a frame shows its maps reach yet, and how far under level that has to be looked down at
## (radians) for there to be a farthest ([method of]).
const ROOM := 1.15
const DOWN := 0.12


## Light [param key]'s shadows drawn through the whole depth of what casts them, where a great piece of land hangs over the place:
## an engine's light keeps the near of it flat against its map's front ("pancaked"), and a thing that size comes and goes whole
## from the shade as the camera turns.
static func hung_over(key: DirectionalLight3D) -> void:
	key.directional_shadow_pancake_size = 0.0


## How far (m) a sun's shadows need reach for shot [param eye] in a frame [param aspect] wide to its height: past the farthest
## ground it shows, before they begin to fade. A map spread over a country is blots over a grain of its dirt, and everything in
## the country is drawn into it. INF where the frame sees out toward the horizon.
static func of(eye: EyeShot, aspect: float) -> float:
	var way := eye.at - eye.eye
	var off := way.length()
	if off <= 0.0:
		return INF
	var down := asin(clampf(-way.y / off, -1.0, 1.0))
	var half := atan(tan(deg_to_rad(eye.fov * 0.5)) * sqrt(1.0 + pow(maxf(aspect, 1.0 / aspect), 2.0)))
	if down - half < DOWN:
		return INF
	return off * sin(down) / sin(down - half) * ROOM / FADES


## Light [param key]'s own shadows fading from [constant FADES] of their reach out, each of its maps blended into the next; not
## [param on], as an engine's light has them.
static func hand_over(key: DirectionalLight3D, on := true) -> void:
	key.directional_shadow_fade_start = FADES if on else 0.8
	key.directional_shadow_blend_splits = on
