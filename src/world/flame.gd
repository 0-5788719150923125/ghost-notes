extends RefCounted
class_name Flame

## Flame - a candle's flame, for any host that burns one (a card table's [SetLight], every other set's [SetFlames]): its
## wick and quad (or its body, where it is looked down on: [constant SOLID]), how it flickers and gutters in its own time, how
## its light flickers and strays with it, the shadow its light throws, and the render layer that keeps a candle out of its own
## shadows. Pure and static: a host keeps the nodes and the clock.
##
## Test: tests/legacy/bespoke/table_light_check.gd, tests/legacy/bespoke/desk_light_check.gd, tests/world/table_shadow_check.gd.

## The render layer of the first candle's body (the next is the next bit), so each flame can leave
## its own candle out of its shadows - and only its own: a candle stands in the key's light.
const LAYER := 1 << 12
## How many burning things have a layer of their own: the bits after are the sun's screens' ([constant Lights.SCREEN_LAYERS]).
const LAYERS := 4
## A candle's flame: how tall it burns (meters - what a draft must blow against, [method Winds.flame]) and
## the quad it is drawn on, standing on its wick.
const H := 0.03
const QUAD := 0.03
## Where a wick's middle stands over the top of its wax (meters).
const STUB := Vector3(0.0, 0.0035, 0.0)
## How a flame leans: the share of its lean that bends it (foot upright, tip leaned), the rest tipping the whole
## sprite; and how far its tip licks from side to side, in flame heights, in still air and fanned to a full draft.
const BEND := 0.6
const LICK := Vector2(0.04, 0.16)
## How far a flame's light strays with it, so its shadows move as it burns: meters to the side for each unit it leans, and up
## for each share it burns taller. Wide enough that a shadow is seen to move: a light that strays less only crawls the stairs of
## its shadow map along every thin thing's shadow.
const STRAY := Vector2(0.012, 0.03)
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


## The render layer of burning thing [param i]: its own for the first [constant LAYERS], the last's for any more.
static func layer_of(i: int) -> int:
	return LAYER << clampi(i, 0, LAYERS - 1)


## The render layer of a burning thing's parts close under its flames ([method under]): lit as any thing is, and left out of
## every flame's shadows.
const UNDER := 1 << 10
## The most a part's shadow may be thrown from its own flame, times its size: a part in the upper half of the light's height
## is thrown wider, a ring round the whole thing that a flame, as tall as the part is wide, washes out.
const THROWN_MOST := 2.0


## Whether [param mesh] of a burning thing stands close under its flames ([param wicks], and how tall each burns, [param
## sizes] in candle flames): its top under every flame's light and within the height where that light would throw its shadow
## at more than [constant THROWN_MOST] times its size - a torch's head and the cords round it, a candlestick's cup and drip
## pan. What rises beside or over a flame (a lantern's walls, a cage, a shade) or lies low under it (a foot, a saucer) throws
## its shadow as any thing does. Measured as [method near_wick] measures.
static func under(mesh: MeshInstance3D, wicks: Array, sizes: Array) -> bool:
	var bounds := mesh.get_aabb()
	var parent := mesh.get_parent() as Node3D
	var top := (parent.transform * bounds.get_center()).y + bounds.size.y * absf(parent.scale.y) * 0.5
	var close := false
	for i in wicks.size():
		var light := (wicks[i] as Vector3).y + QUAD * (float(sizes[i]) if i < sizes.size() else 1.0)
		if top >= light:
			return false
		close = close or top > light * (1.0 - 1.0 / THROWN_MOST)
	return close


## How much brighter a flame [param size] candle flames tall makes its light, and how much farther that light reaches.
const BRIGHTEST := 4.0


static func bright_of(size: float) -> float:
	return clampf(size, 0.5, BRIGHTEST)


## A mesh close enough to a flame that its own shadow would be a false dark ring: beside a wick, reaching up to within
## [constant NEAR_BELOW] of it, and no wider than [constant NEAR_WIDE] (the wax, its tin). What spreads wider or lies lower - a
## saucer under several tea lights, a candlestick's foot - stands in its flames' light. Props keeps each part in a separate mesh,
## while its shared parent holds the final scale.
static func near_wick(mesh: MeshInstance3D, wicks: Array) -> bool:
	var bounds := mesh.get_aabb()
	var parent := mesh.get_parent() as Node3D
	var center := parent.transform * bounds.get_center()
	var half := bounds.size * parent.scale.abs() * 0.5
	for wick: Variant in wicks:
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


## A flame that stands in the world, seen truly from any side and from above: a body of revolution ([method body]) drawn as a
## glow as deep as it is looked through - both its faces added, each as it turns to the eye. It leans along its own x (`bend`,
## `lick`, `phase` as [constant SHADER]'s): its host turns it the way it leans, never toward a camera.
const SOLID := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;
uniform vec3 color = vec3(1.0, 0.65, 0.3);
uniform float energy = 4.0;
uniform float bend = 0.0;
uniform float lick = 0.0;
uniform float phase = 0.0;
varying float up;
void vertex() {
	up = clamp(VERTEX.y / 0.03 + 0.5, 0.0, 1.0);
	VERTEX.x += (bend + lick * sin(phase - up * 4.5)) * up * up;
}
void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float body = facing * sqrt(facing);
	float core = body * body * smoothstep(0.02, 0.3, up) * (1.0 - smoothstep(0.5, 0.95, up));
	vec3 col = mix(color, vec3(1.0, 0.97, 0.88), core);
	ALBEDO = col * energy * body;
	ALPHA = body * 0.6;
}
"""
## The body's widest radius (meters), a third of the way up it, and how finely it is cut (round, and up).
const BODY_R := 0.0055
const BODY_CUT := Vector2i(14, 12)

static var _body: ArrayMesh = null
static var _body_lock := Mutex.new()


## A flame's body ([constant SOLID]): a drop [constant QUAD] tall about its own middle, round at its foot and drawn to a point,
## its normals its surface's. Made once and shared.
static func body() -> ArrayMesh:
	_body_lock.lock()
	if _body == null:
		var radius := func(h: float) -> float: return BODY_R * pow(h, 0.6) * pow(1.0 - h, 1.2) / 0.318
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in BODY_CUT.y + 1:
			var h := float(i) / float(BODY_CUT.y)
			var r: float = radius.call(h)
			var slope: float = (radius.call(minf(h + 0.01, 1.0)) - radius.call(maxf(h - 0.01, 0.0))) / (0.02 * QUAD)
			var n := Vector2(1.0, -slope).normalized()
			for j in BODY_CUT.x + 1:
				var a := TAU * float(j) / float(BODY_CUT.x)
				st.set_normal(Vector3(cos(a) * n.x, n.y, sin(a) * n.x))
				st.add_vertex(Vector3(cos(a) * r, (h - 0.5) * QUAD, sin(a) * r))
		var ring := BODY_CUT.x + 1
		for i in BODY_CUT.y:
			for j in BODY_CUT.x:
				var k := i * ring + j
				for q: Variant in [k, k + ring, k + 1, k + 1, k + ring, k + ring + 1]:
					st.add_index(q)
		_body = st.commit()
	var out := _body
	_body_lock.unlock()
	return out


## A flame's nodes at [param at], the top of a wick: `[wick, flame]`, the wick on its candle's layer [param own], the
## flame a quad of [constant SHADER] standing on it - or, [param solid], a body of [constant SOLID] - for any host to add where
## it keeps its things (the table's and the desk's). [param size]: how tall it burns, in candle flames - its host draws it so
## each frame.
static func nodes(at: Vector3, own: int, solid := false, size := 1.0) -> Array:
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
	wick.position = at + STUB
	wick.layers = own
	var flame := MeshInstance3D.new()
	if solid:
		flame.mesh = body()
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var q := QuadMesh.new()
		q.size = Vector2(0.012, QUAD)
		q.subdivide_depth = 8
		flame.mesh = q
	var fm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SOLID if solid else SHADER
	fm.shader = sh
	flame.material_override = fm
	flame.position = at + Vector3(0.0, QUAD * 0.5 * size + 0.001, 0.0)
	flame.scale = Vector3.ONE * size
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


## A light of a lit thing, warm, just over [param at] (a flame, or the middle of several, [param size] candle flames tall: the
## taller, the higher it stands and the farther it reaches): it lights everything but its own wax (render layer [param own]: a
## flame lighting its own holder blows it out) and throws shadows from everything but that and what stands close under a
## flame ([constant UNDER], [method shadow]).
static func light(at: Vector3, own: int, size := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.4)
	l.omni_range = 1.4 * sqrt(bright_of(size))
	l.shadow_caster_mask = 0xFFFFFFFF & ~own & ~UNDER & ~Lights.SCREEN_MASK
	l.light_cull_mask = 0xFFFFFFFF & ~own
	shadow(l)
	l.position = at + Vector3(0.0, QUAD * 0.5 * size + 0.001, 0.0)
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


## How bright a flame burning as [param fl] ([method burn]) makes its light, at a flicker of [param k]: steady at 0, as the flame
## at 1, wilder past it.
static func lit(fl: Vector3, k: float) -> float:
	return maxf(1.0 + (fl.x - 1.0) * k, 0.0)


## How far the light of a flame burning as [param fl] ([method burn]) has strayed from where it stands (meters, [constant
## STRAY]), at a flicker of [param k]: up as the flame burns taller, and to the side as it leans, each flame to a side of its own
## ([param fk], [method flicker]) so no two shadows move as one - farther for a taller flame ([param size], candle flames).
static func strayed(fk: Dictionary, fl: Vector3, k: float, size := 1.0) -> Vector3:
	var a := float(fk["seed"])
	return Vector3(cos(a) * fl.z * STRAY.x, (fl.y - 1.0) * STRAY.y, sin(a) * fl.z * STRAY.x) * k * sqrt(size)


## How a flame leaning along [param axis] (a unit vector, up in still air) is drawn on a quad whose right is [param across] (a
## unit vector, level): (the share of the quad's width its tip bends, for its shader; the angle the whole quad tips in its own
## plane; its length as that view sees it).
static func leaned(axis: Vector3, across: Vector3) -> Vector3:
	var shown := Vector2(axis.dot(across), axis.y)
	var rest := shown.x / maxf(absf(shown.y), 1e-3)
	var bend := clampf(rest * BEND, -0.5, 0.5)
	return Vector3(bend, -atan(rest - bend), shown.length())


## A flame's quad ([param fm], [constant SHADER]) bent [param bend] meters at its tip and licking at show time [param t]: a ripple
## climbing it at the flame's own tempo ([param rate], [param seed], on its host's [param noise]), wider the harder a draft
## ([param draft], m/s) fans it.
static func lick(fm: ShaderMaterial, noise: FastNoiseLite, rate: float, seed: float, t: float, bend: float, draft: float) -> void:
	var wide := lerpf(LICK.x, LICK.y, clampf(draft / sqrt(9.81 * H), 0.0, 1.0))
	fm.set_shader_parameter("bend", bend)
	fm.set_shader_parameter("lick", QUAD * wide * clampf(0.8 + 0.7 * noise.get_noise_2d(t * 2.1 * rate, seed + 143.0), 0.2, 1.5))
	fm.set_shader_parameter("phase", TAU * 3.2 * rate * t + 2.5 * noise.get_noise_2d(t * 0.9 * rate, seed + 211.0))
