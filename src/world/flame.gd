extends RefCounted
class_name Flame

## Flame - a candle's flame, for any host that burns one (a set's [SetLight], a desk's [DeskLight]): its
## wick and quad, how it flickers and gutters in its own time, the shadow its light throws, and the render layer that keeps
## a candle out of its own shadows. Pure and static: a host keeps the nodes and the clock.
##
## Test: tests/world/table_light_check.gd, tests/world/desk_light_check.gd, tests/world/table_shadow_check.gd.

## The render layer of the first candle's body (the next is the next bit), so each flame can leave
## its own candle out of its shadows - and only its own: a candle stands in the key's light.
const LAYER := 1 << 12
## A candle's flame: how tall it burns (meters - what a draft must blow against, [method Winds.flame]) and
## the quad it is drawn on, standing on its wick.
const H := 0.03
const QUAD := 0.03
## How a flame leans: the share of its lean that bends it (foot upright, tip leaned), the rest tipping the whole
## sprite; and how far its tip licks from side to side, in flame heights, in still air and fanned to a full draft.
const BEND := 0.6
const LICK := Vector2(0.04, 0.16)
## How a flame is drawn: a quad that burns and licks, bent by its lean (`bend`, `lick`, `phase`).
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;
uniform vec3 color = vec3(1.0, 0.65, 0.3);
uniform float energy = 4.0;
// A FLAME BENDS, it does not tip: its foot stays on the wick and its tip leans furthest, licking from
// side to side as the draft finds it. `bend` is how far the tip has leaned (meters, across the quad), `lick`
// how far a ripple swings it and `phase` where the ripple is - all planned on the CPU from show time.
uniform float bend = 0.0;
uniform float lick = 0.0;
uniform float phase = 0.0;
void vertex() {
	float h = clamp(VERTEX.y / 0.03 + 0.5, 0.0, 1.0);
	VERTEX.x += (bend + lick * sin(phase - h * 4.5)) * h * h;
}
void fragment() {
	vec2 p = UV - vec2(0.5, 0.62);
	p.x *= 2.2;
	float body = 1.0 - smoothstep(0.0, 0.42, length(vec2(p.x, p.y * (p.y < 0.0 ? 0.55 : 1.0))));
	float core = 1.0 - smoothstep(0.0, 0.16, length(vec2(p.x * 1.4, p.y + 0.12)));
	vec3 col = mix(color, vec3(1.0, 0.97, 0.88), core);
	ALBEDO = col * energy * body;
	ALPHA = body;
}
"""


## A mesh close enough to a flame that its own shadow would be a false dark ring: beside a wick, reaching up to within
## [constant NEAR_BELOW] of it, and no wider than [constant NEAR_WIDE] (the wax, its tin). What spreads wider or lies lower - a
## saucer under several tea lights, a candlestick's foot - stands in its flames' light. Props keeps each part in a separate mesh,
## while its shared parent holds the final scale.
static func near_wick(mesh: MeshInstance3D, wicks: Array) -> bool:
	var bounds := mesh.get_aabb()
	var parent := mesh.get_parent() as Node3D
	var center := parent.transform * bounds.get_center()
	var half := bounds.size * parent.scale.abs() * 0.5
	for wick in wicks:
		var p := wick as Vector3
		var dx := maxf(absf(center.x - p.x) - half.x, 0.0)
		var dz := maxf(absf(center.z - p.z) - half.z, 0.0)
		if Vector2(dx, dz).length() < 0.018 and center.y + half.y >= p.y - NEAR_BELOW and maxf(half.x, half.z) <= NEAR_WIDE * 0.5:
			return true
	return false


## How far below a wick a mesh's top may stop and still be its candle's own (meters): the wax and its tin's rim reach about it,
## a saucer or a stand's foot stops lower.
const NEAR_BELOW := 0.006
## How wide a candle's own part may be (meters across): a pillar's wax is narrower, a saucer of tea lights wider.
const NEAR_WIDE := 0.1


## A flame's nodes at [param at], the top of a wick: `[wick, flame]`, the wick on its candle's layer [param own], the
## flame a quad of [constant SHADER] standing on it - for any host to add where it keeps its things
## (the table's and the desk's).
static func nodes(at: Vector3, own: int) -> Array:
	var wick := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.0006
	wm.bottom_radius = 0.0008
	wm.height = 0.009
	wm.radial_segments = 6
	wm.rings = 1
	wick.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.07, 0.05, 0.04)
	wmat.roughness = 0.9
	wick.material_override = wmat
	wick.position = at + Vector3(0.0, 0.0035, 0.0)
	wick.layers = own
	var flame := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.012, QUAD)
	q.subdivide_depth = 8
	flame.mesh = q
	var fm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	fm.shader = sh
	flame.material_override = fm
	flame.position = at + Vector3(0, 0.016, 0)
	return [wick, flame]


## A candle's shadow, soft by a filter and not by the flame's size ([ShadowFilter]): a flame stands a few centimeters
## over the cloth, so everything is lit at a graze, and a sized (PCSS) shadow prints rings round itself on a card. The
## filter's normal bias keeps the cloth out of its own shadow; the depth bias stays small (a tabletop's: at Godot's own
## a deck's shadow begins centimeters in front of it), which keeps a card's own shadow. Drawn straight into two
## paraboloids, their poles up and down, the table about the flame at their rims where they are finest: Godot's cube
## copied into them through a linear sampler averages a thin thing's depth with what is behind it. What casts is cut
## fine enough for a paraboloid to draw it true ([ShadowCasters]).
static func shadow(light: OmniLight3D) -> void:
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.basis = Basis(Vector3.RIGHT, PI / 2.0)
	ShadowFilter.filter(light, Lights.SHADOW_TEXELS)
	light.shadow_bias = 0.004
	light.shadow_enabled = true


## A lit thing's one light, warm, just over [param at] (the middle of its flames): it lights everything but its own thing (render
## layer [param own]) and throws shadows from all of it ([method shadow]) - a flame lighting its own holder blows it out.
static func light(at: Vector3, own: int) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.4)
	l.omni_range = 1.4
	l.shadow_caster_mask = 0xFFFFFFFF & ~own & ~Lights.SCREEN_MASK
	l.light_cull_mask = 0xFFFFFFFF & ~own
	shadow(l)
	l.position = at + Vector3(0.0, 0.016, 0.0)
	return l


## How a flame flickers - its own way, so no two keep time, from [param seed] and [param salt]: a tempo, how steadily it
## burns, and how often a draft finds it.
static func flicker(seed: int, salt: Variant) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, "flicker", salt])
	return {"seed": r.randf() * 1000.0, "rate": exp(r.randf_range(log(0.5), log(2.0))),
		"calm": r.randf_range(0.04, 0.12), "slot": r.randf_range(4.0, 12.0), "drafts": r.randf_range(0.3, 0.65),
		"salt": hash([seed, "draft", salt])}


## A flame at show time [param t], on its host's own [param noise] (simplex, frequency 1): (brightness about 1, height about 1,
## lean). Mostly a steady burn - a slow sway and a fine shiver at the flame's own tempo - and now and then a draft: for a second
## or two it gutters, dims and leans. A draft is drawn per slot of the flame's own length from a hash, so this is a pure function
## of time. The room's drafts are still air's ([param drafts]).
static func burn(noise: FastNoiseLite, fk: Dictionary, t: float, drafts := true) -> Vector3:
	var s := float(fk["seed"])
	var r := float(fk["rate"])
	var calm := float(fk["calm"])
	var slow := noise.get_noise_2d(t * 0.8 * r, s)
	var fast := noise.get_noise_2d(t * 7.0 * r, s + 31.0)
	var slot := float(fk["slot"])
	var k := floori(t / slot)
	var h := hash([int(fk["salt"]), k])
	var env := 0.0
	var strength := 0.0
	if drafts and float(h & 0xFFFF) / 65535.0 < float(fk["drafts"]):
		var dur := 0.7 + 1.8 * float((h >> 16) & 0xFF) / 255.0
		var start := float(k) * slot + (slot - dur) * float((h >> 24) & 0xFF) / 255.0
		var u := (t - start) / dur
		if u > 0.0 and u < 1.0:
			env = pow(sin(PI * u), 2.0)
			strength = 0.18 + 0.2 * float((h >> 8) & 0xFF) / 255.0
	var gust := noise.get_noise_2d(t * 13.0 * r, s + 57.0)
	return Vector3(1.0 + calm * (0.65 * slow + 0.35 * fast) + env * strength * (gust - 0.35),
		1.0 + calm * 2.5 * slow + env * strength * 1.4 * gust,
		noise.get_noise_2d(t * 1.3 * r, s + 7.0) * 0.4 + env * gust * 1.6)
