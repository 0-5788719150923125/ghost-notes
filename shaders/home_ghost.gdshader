shader_type spatial;
render_mode unshaded, cull_disabled;

// A sheet hung over a small ghost ([HomeGhost]): UV is where a place is round it and down it (0 its crown, 1 its hem), and the whole
// shape is worked here - a dome, a skirt falling into folds that deepen to a lobed hem, pulled out over each arm, its hem left
// behind as it goes and stirring. In the icon's own frame ([AppIcon]), a hundredth of its units, up for down.
uniform vec2 hem = vec2(0.32, 0.37);    // how wide and how far down its hem is
uniform float dome = 0.30;
uniform float crown = 0.44;
uniform float folds = 8.0;
uniform float fold_deep = 0.11;
uniform vec2 tail = vec2(0.0);          // how far its hem hangs aside, always
uniform vec3 trail = vec3(0.0);         // ...and is left behind now
uniform float phase = 0.0;
uniform vec2 shoulder = vec2(0.28, -0.06);
uniform vec4 arms = vec4(0.0);          // each arm: how far it is out (0 none), its turn from straight up (radians)
uniform vec3 pale : source_color = vec3(1.0);
uniform vec3 deep : source_color = vec3(0.8);
uniform vec3 shade : source_color = vec3(0.3);
uniform sampler2D eyes : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D mouth : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 face = vec4(0.0);          // where its eyes' and its mouth's middles are
uniform float lid = 1.0;                // how far its eyes are open

varying vec3 rest;
varying float fold;
varying float down;

vec3 over_arm(vec3 p, float side, vec2 arm, float round_at) {
	if (arm.x <= 0.0) {
		return p;
	}
	vec3 from = vec3(shoulder.x * side * 0.75, shoulder.y, 0.0);
	vec3 dir = vec3(sin(arm.y), cos(arm.y), 0.0);
	// the cloth nearest the hand goes out with it, what is round that less and less
	float beside = max(round_at * side, 0.0);
	float near = exp(-pow(distance(p.yz, vec2(shoulder.y + dir.y * 0.05, 0.0)) / 0.115, 2.0)) * smoothstep(0.15, 0.8, beside);
	float hang = exp(-pow(p.z / 0.1, 2.0)) * smoothstep(0.3, 0.9, beside) * smoothstep(0.3, -0.1, p.y - shoulder.y)
		* smoothstep(-0.42, -0.1, p.y - shoulder.y);
	p += dir * near * 0.24 * arm.x;
	p.x += side * hang * 0.05 * arm.x * abs(dir.x);
	return p;
}

vec3 sheet(vec2 at, out float creased) {
	float a = at.x * TAU;
	float v = at.y;
	float top = 0.46;
	float r;
	float y;
	float low = 0.0;
	if (v < top) {
		float q = v / top * PI * 0.5;
		r = sin(q) * dome;
		y = crown - dome + cos(q) * dome;
	} else {
		low = (v - top) / (1.0 - top);
		r = mix(dome, hem.x, low * low * 0.6 + low * 0.4);
		y = mix(crown - dome, -hem.y, low);
	}
	float wave = cos(a * folds + sin(a * 2.0 + phase * 0.3) * 0.5) * 0.85 + cos(a * (folds - 3.0) + 1.7 - phase * 0.4) * 0.25;
	creased = wave * smoothstep(0.1, 1.0, low);
	float stir = sin(phase + a * 3.0 - low * 4.0) * 0.5 + sin(phase * 1.7 + a * 2.0 + low * 3.0) * 0.5;
	r *= 1.0 + creased * fold_deep + stir * 0.035 * low;
	y -= (wave * 0.032 - stir * 0.012) * smoothstep(0.55, 1.0, low);
	vec3 p = vec3(sin(a) * r, y, cos(a) * r * 0.86);
	p = over_arm(p, -1.0, arms.xy, sin(a));
	p = over_arm(p, 1.0, arms.zw, sin(a));
	float far = low * low;
	p.xy += tail * far * low;
	p += trail * far;
	return p;
}

void vertex() {
	float c;
	float d;
	vec3 p = sheet(UV, c);
	const float STEP = 0.004;
	vec2 at = vec2(UV.x, clamp(UV.y, 0.012, 1.0 - STEP));
	vec3 a = sheet(at + vec2(STEP, 0.0), d) - sheet(at - vec2(STEP, 0.0), d);
	vec3 b = sheet(at + vec2(0.0, STEP), d) - sheet(at - vec2(0.0, STEP), d);
	vec3 n = cross(b, a);
	NORMAL = length(n) > 1e-9 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	if (UV.y < 0.012) {
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	VERTEX = p;
	rest = p;
	fold = c;
	down = UV.y;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	bool inside = !FRONT_FACING;
	// lit from over his left, the far side filled, light coming a little through the cloth
	vec3 key = normalize(vec3(-0.55, 0.75, 0.6));
	float lit = clamp(dot(n, key) * 0.6 + 0.4, 0.0, 1.0);
	float fill = clamp(dot(n, normalize(vec3(0.8, -0.1, 0.5))), 0.0, 1.0);
	vec3 c = mix(pale, deep, smoothstep(0.25, 1.0, down));
	vec3 dark = mix(deep, shade, 0.62);
	c = mix(dark, c, smoothstep(0.08, 0.78, lit));
	c += pale * 0.16 * smoothstep(0.75, 1.0, lit) + deep * 0.1 * fill;
	c *= 1.0 + 0.1 * fold;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	c = mix(c, pale * 1.05, rim * 0.35 * smoothstep(-0.2, 0.7, n.y + n.x * -0.4));
	if (inside) {
		c = mix(shade, deep, 0.28) * (0.65 + 0.35 * smoothstep(0.55, 1.0, down));
	} else if (rest.z > 0.0) {
		// (gone where the cloth turns away, never smeared round him)
		float on = smoothstep(0.06, 0.14, rest.z);
		vec2 at = vec2(rest.x, -rest.y) - face.xy * 0.01;
		at.y /= max(lid, 0.08);
		vec4 e = texture(eyes, at / 1.6 + 0.5);
		vec4 m = texture(mouth, (vec2(rest.x, -rest.y) - face.zw * 0.01) / 1.6 + 0.5);
		c = mix(c, e.rgb, e.a * on);
		c = mix(c, m.rgb, m.a * on);
	}
	ALBEDO = c;
}
