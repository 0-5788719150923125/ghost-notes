// The outer face of a ribbon of ground ([Ribbon], [ThroughPart]): an open grate of metal bars in two layers, and through it another
// world - the picture of it taken from this same eye (`through`), so it stands still behind the bars as a view stands behind a
// window. With no picture, the dark behind the grate. UV is across and along the face (cm).
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, fog_disabled;
// (marked, so this world's ink is not laid over the other's: ink.gdshader)
stencil_mode write, compare_always, 1;

uniform sampler2D through : filter_linear, repeat_disable, hint_default_black;
uniform bool seen = false;
// The shot a dissolve still shows is drawn by an eye of its own, at `away_eye`: the picture behind the bars for that one.
uniform sampler2D through_away : filter_linear, repeat_disable, hint_default_black;
uniform bool away = false;
uniform vec3 away_eye = vec3(0.0);
uniform vec3 metal : source_color = vec3(0.29, 0.3, 0.34);
uniform float cell = 16.0;       // cm
uniform float bar = 1.4;         // cm
uniform float deep = 9.0;        // cm
uniform float bright = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How much of a pixel `px` cm across at `at` a bar covers, the bars `every` cm apart and `wide` wide; y how round it is there.
vec2 barred(float at, float every, float wide, float px) {
	float off = (fract(at / every + 0.5) - 0.5) * every;
	float soft = max(px, 0.02);
	float on = clamp((wide * 0.5 - abs(off)) / soft + 0.5, 0.0, 1.0);
	// (narrower than a pixel it is its share of one)
	on = mix(on, wide / every, smoothstep(every * 0.3, every * 0.9, px));
	return vec2(on, clamp(off / (wide * 0.5), -1.0, 1.0) * (1.0 - smoothstep(wide * 0.2, wide * 0.8, px)));
}

void fragment() {
	// the face's own axes in the world, from how its UV runs
	vec3 dx = dFdx(wpos);
	vec3 dy = dFdy(wpos);
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	float det = ux.x * uy.y - ux.y * uy.x;
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	// (at an edge a pixel may see no way along it at all: no direction is worked out of nothing, or the pixel burns)
	vec3 x = (dx * uy.y - dy * ux.y) * sign(det);
	vec3 z = (dy * ux.x - dx * uy.x) * sign(det);
	float xl = length(x);
	float zl = length(z);
	x = xl > 1e-12 ? x / xl : vec3(0.0);
	z = zl > 1e-12 ? z / zl : vec3(0.0);
	vec3 look = normalize(wpos - CAMERA_POSITION_WORLD);
	float into = max(abs(dot(look, n)), 0.08);
	vec2 slide = vec2(dot(look, x), dot(look, z)) / into;
	vec2 px = max(max(abs(ux), abs(uy)), vec2(1e-5));
	float on = 0.0;
	float round_x = 0.0;
	float round_z = 0.0;
	float shade = 1.0;
	if (bar > 0.0) {
		vec2 a = barred(UV.x, cell, bar, px.x);
		vec2 b = barred(UV.y, cell, bar, px.y);
		// every so many, a heavier one
		vec2 c = barred(UV.y, cell * 6.0, bar * 3.2, px.y);
		vec2 d = barred(UV.x, cell * 4.0, bar * 2.4, px.x);
		float near = 1.0 - (1.0 - a.x) * (1.0 - b.x) * (1.0 - c.x) * (1.0 - d.x);
		round_x = d.x > 0.5 ? d.y : a.y * a.x;
		round_z = c.x > 0.5 ? c.y : b.y * b.x;
		vec2 back = UV + slide * deep + cell * 0.5;
		vec2 e = barred(back.x, cell, bar * 0.8, px.x);
		vec2 f = barred(back.y, cell, bar * 0.8, px.y);
		float far = 1.0 - (1.0 - e.x) * (1.0 - f.x);
		on = near + (1.0 - near) * far;
		shade = near + (1.0 - near) * 0.38;
		if (near < 0.5) {
			round_x = e.y * e.x;
			round_z = f.y * f.x;
		}
	}
	// (nothing it says may be no number, nor brighter than a light: one such pixel glows over the whole frame)
	on = on > 0.0 && on <= 1.0 ? on : 0.0;
	shade = shade > 0.0 && shade <= 1.0 ? shade : 0.38;
	vec3 turned = n + x * round_x * 0.9 + z * round_z * 0.9;
	float tl = dot(turned, turned);
	if (tl > 0.01 && tl < 100.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * turned);
	}
	ALBEDO = metal * shade * on;
	METALLIC = 0.35 * on;
	ROUGHNESS = 0.5;
	SPECULAR = 0.5 * on;
	vec3 beyond = vec3(0.0);
	if (seen) {
		beyond = away && distance(CAMERA_POSITION_WORLD, away_eye) < 0.0005 ? textureLod(through_away, SCREEN_UV, 0.0).rgb
			: textureLod(through, SCREEN_UV, 0.0).rgb;
	}
	float lit = beyond.r + beyond.g + beyond.b;
	EMISSION = lit > 0.0 && lit < 60.0 ? beyond * bright * (1.0 - on) : vec3(0.0);
}
