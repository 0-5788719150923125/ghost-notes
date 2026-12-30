// A round polished face showing what an eye behind it sees (MirrorGlass): that eye's picture is the face's own square, bent a little by
// the face's dome, in the metal's color.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D seen : hint_default_black, filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float swell = 0.35;   // how far the dome bends what is seen

void fragment() {
	vec2 off = UV - 0.5;
	// (the rim shows the edge of the picture and the middle draws in: a dome makes what is near it smaller)
	vec2 at = 0.5 + off * mix(1.0 - swell * 0.25, 1.0, clamp(dot(off, off) * 4.0, 0.0, 1.0));
	vec3 what = texture(seen, clamp(at, 0.001, 0.999)).rgb;
	// (metal takes less of its color at a slant)
	float slant = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = what * mix(tint, vec3(1.0), slant * 0.6) * 0.92 + tint * 0.0004;
}
