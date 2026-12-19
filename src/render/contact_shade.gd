extends RefCounted
class_name ContactShade

## ContactShade - the soft shade where things meet what they stand on and each other, in a 3D world's ambient light (screen-space
## ambient occlusion): how far it reaches and how deep it is are the world's own, at its scale, and how finely it is drawn is the
## Graphics menu's ([Graphics], Ambient occlusion). It darkens the ambient light alone, never a lamp's, whose shadows are its own.
##
## Kept on the environment it is set on, so whoever borrows the occlusion for a while (a sky's diffuse shadow, [Lights]) gives
## the world's back ([method give_back]).
##
## Test: tests/render/mirrored_room_unit.gd; tests/render/world_polish_check.gd (pixels).

const META := &"contact_shade"


## Environment [param env] shaded [param reach] meters out from where things meet, [param depth] deep (0: none).
static func dress(env: Environment, reach: float, depth: float) -> void:
	env.set_meta(META, Vector2(reach, depth))
	give_back(env)


## [param env]'s occlusion as its world has it: none where its world has none.
static func give_back(env: Environment) -> void:
	var own: Vector2 = env.get_meta(META) if env.has_meta(META) else Vector2.ZERO
	env.ssao_enabled = own.x > 0.0 and own.y > 0.0
	if not env.ssao_enabled:
		return
	env.ssao_radius = own.x
	env.ssao_intensity = own.y
	env.ssao_power = 1.5
	env.ssao_detail = 0.5
	env.ssao_horizon = 0.06
	env.ssao_sharpness = 0.98
	env.ssao_light_affect = 0.0
	env.ssao_ao_channel_affect = 0.0
