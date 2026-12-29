// The glow round a lamp an animal carries ([PropBody]): a card that faces the eye, as wide as `own` close by and never less than
// `least` of the way off it is, so from far away it is the one spark in sight. What stands nearer hides it.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, depth_draw_never, cull_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.9, 0.75);
uniform float strength = 1.0;
uniform float own = 0.001;       // (m)
uniform float least = 0.055;      // a share of how far off it is

varying float far_off;

void vertex() {
	vec3 mid = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float off = length(mid);
	float wide = max(own, off * least);
	far_off = smoothstep(own, own * 3.0, off * least);
	vec3 z = normalize(-mid);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	vec3 y = cross(z, x);
	// (a little nearer the eye than its lamp, which is inside it)
	POSITION = PROJECTION_MATRIX * vec4(mid + z * min(own * 0.5, off * 0.5) + (x * VERTEX.x + y * VERTEX.y) * wide, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float soft = exp(-r * r * 9.0) * (1.0 - smoothstep(0.7, 1.0, r));
	float core = exp(-r * r * 90.0);
	// far off it is a star: four fine rays
	float rays = (exp(-abs(p.x) * 26.0) + exp(-abs(p.y) * 26.0)) * exp(-r * 4.5) * (1.0 - smoothstep(0.6, 1.0, r));
	ALBEDO = color * strength * (soft * mix(0.35, 0.8, far_off) + core * mix(0.4, 5.0, far_off) + rays * 2.2 * far_off);
}
