// A 3D figure's flat color (src/world/figure_build.gd): its own color where the light falls and one cut shade where it does
// not, as a print is cut, never a gradient; a head's painted face (`face`, laid on from the front at build: UV where it
// falls, UV2.x how far forward its surface faces, UV2.y how concave it is) over its own color, and what is painted on per vertex (`tinted`).
// Unshaded: the light is this shader's `light_dir` (world, toward the light), so every figure in a show is lit alike whatever
// lights its room.
// A hanging cloth is pushed out over the limbs moving into it (figure_drape.gdshaderinc). Cut as a woodblock is
// (figure_cut.gdshaderinc): paper shows through gouges where the light falls, hatching darkens the shade.
shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/figure_drape.gdshaderinc"
#include "res://shaders/figure_cut.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5);
uniform vec3 shade : source_color = vec3(0.62, 0.5, 0.48);
uniform vec3 light_dir = vec3(-0.45, 0.65, 0.6);
// Where the shade begins (how far its surface faces away from the light), and how soft its cut is.
uniform float cut = 0.12;
uniform float soft = 0.02;
// Painted on per vertex (a figure's `tints`: lips, cheeks, an eye's iris; a worn thing's materials' colors): its own color
// times the vertex's, which is a color as it is written (`written`: a mesh hands its colors on as they are).
uniform bool tinted = false;
// Ink inside the outline where the surface folds in (UV2.y, how concave it is there): how much, and the band of concavity
// it rises over.
uniform float crease = 0.0;
uniform vec2 crease_band = vec2(0.12, 0.3);
// What glows (a vertex's alpha under 1: an eye's iris, FigureFace.ball) shines at its own color brightened by `glow` (0 none, 1
// twice), unshaded: past what a room's glow takes for light, it blooms.
uniform float glow = 0.0;
uniform sampler2D face : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_face = false;
// A stand-in's face (a figure a painter paints over): no face, only lines that show which way it turns - one down its middle,
// and its eyes - laid on from the front as a face is.
uniform bool turn_lines = false;
uniform vec3 line_color : source_color = vec3(0.42, 0.42, 0.46);
// The paper the block is printed on, shown where it is cut away in the light; how much is cut there, and how much is hatched
// in the shade; the cuts' way and how far apart (meters).
uniform vec3 paper : source_color = vec3(0.93, 0.72, 0.45);
uniform float carve = 0.45;
uniform float hatch = 0.55;
uniform vec3 cut_dir = vec3(1.0, 0.3, 0.6);
uniform float cut_every = 0.014;

// Up to MARKS_MOST patches of another color on the piece (a patch sewn on, a painted band, a brow, the line of the lips): each an
// oval at rest (`mark_at`, meters, `mark_size` its reach along each axis), its edge cut as ragged as `mark_ragged` (0 clean,
// 1 a torn patch with a darker rim). At rest, so a patch rides the skin's moves.
const int MARKS_MOST = 8;
uniform int marks_n = 0;
uniform vec3 mark_at[MARKS_MOST];
uniform vec3 mark_size[MARKS_MOST];
uniform float mark_ragged[MARKS_MOST];
uniform vec3 mark_color[MARKS_MOST] : source_color;

varying vec3 world_n;
varying vec3 rest_p;

// A color as it is written (#rrggbb) as the light's arithmetic takes it, as `source_color` does a uniform's.
vec3 written(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	rest_p = CUSTOM0.xyz;
	drape(VERTEX, NORMAL);
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 base = tinted ? color * written(COLOR.rgb) : color;
	if (has_face) {
		vec4 f = texture(face, UV);
		base = mix(base, f.rgb, f.a * clamp(UV2.x, 0.0, 1.0));
	}
	if (turn_lines) {
		float front = smoothstep(0.2, 0.45, UV2.x);
		float w = 0.012;
		float down = step(abs(UV.x - 0.5), w) * step(0.14, UV.y) * step(UV.y, 0.86);
		vec2 e = vec2(abs(UV.x - 0.5) - 0.15, UV.y - 0.525) / vec2(0.05, 0.032);
		float eye = step(abs(length(e) - 1.0), 0.28);
		base = mix(base, line_color, max(down, eye) * front);
	}
	for (int i = 0; i < marks_n; i++) {
		float d = length((rest_p - mark_at[i]) / mark_size[i]) + (cut_noise(rest_p * 90.0) - 0.5) * 0.25 * mark_ragged[i];
		base = mix(base, mark_color[i], step(d, 1.0));
		base = mix(base, base * 0.45, step(0.9, d) * step(d, 1.0) * mark_ragged[i]);
	}
	float l = dot(normalize(world_n), normalize(light_dir));
	float lit = smoothstep(cut - soft, cut + soft, l);
	vec3 col = base * mix(shade, vec3(1.0), lit);
	float gouge = cut_streak(rest_p, normalize(cut_dir), cut_every);
	float across = cut_streak(rest_p + vec3(0.37), normalize(cross(cut_dir, vec3(0.0, 0.0, 1.0)) + vec3(0.0, 0.3, 0.0)), cut_every * 0.8);
	float face_k = has_face ? 1.0 - clamp(UV2.x, 0.0, 1.0) * 0.85 : 1.0;
	col = mix(col, mix(col, paper, 0.55), gouge * carve * smoothstep(0.35, 0.8, l) * face_k);
	col = mix(col, base * shade * 0.62, max(gouge, across * (1.0 - lit)) * hatch * (1.0 - lit) * face_k);
	col = mix(col, base * shade * 0.35, crease * smoothstep(crease_band.x, crease_band.y, UV2.y));
	col *= 0.94 + 0.06 * cut_noise(rest_p * 400.0);
	ALBEDO = mix(col, base * (1.0 + glow), min(glow, 1.0) * (1.0 - COLOR.a));
}
