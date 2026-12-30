// Water hung over the lip of a bowl ([Fountain]): UV is where it is round and how far down (true m), UV2.x how far down of all of it.
// It gathers speed, so its ripples draw out as they go; it is whole at the lip and tears into strings below.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;

uniform float clock = 0.0;
uniform float falls = 1.0;
uniform float bright = 1.0;
uniform vec3 lit : source_color = vec3(0.9, 0.98, 1.0);

float h1(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// how long it has been falling, so what is drawn on it goes as it does
	float t = sqrt(2.0 * UV2.x * falls / 9.81);
	float at = (clock - t) * 3.4;
	float strings = noise(vec2(UV.x * 21.0, at * 1.1)) * 0.6 + noise(vec2(UV.x * 57.0 + 7.0, at * 2.6)) * 0.4;
	float ripple = noise(vec2(UV.x * 9.0 + 3.0, at * 2.0));
	float torn = mix(0.75, smoothstep(0.35, 0.62, strings), smoothstep(0.1, 0.75, UV2.x));
	// (a hair over 1 where it is faced squarely, and a power of less than nothing is no number)
	float bent = pow(max(1.0 - abs(dot(normalize(NORMAL), VIEW)), 0.0), 2.0);
	float shine = smoothstep(0.58, 0.9, strings) + bent * 0.5 + smoothstep(0.7, 0.95, ripple) * 0.5;
	ALBEDO = lit * 0.5;
	EMISSION = lit * shine * 0.55 * bright;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	NORMAL = normalize(NORMAL + vec3((strings - 0.5) * 0.9, (ripple - 0.5) * 0.5, 0.0));
	ALPHA = clamp(torn * (0.16 + shine * 0.5), 0.0, 0.92);
}
