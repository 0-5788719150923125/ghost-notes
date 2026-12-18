// The water lying in a land ([Landform] `water`): one level sheet over all of it, seen wherever the land is lower - clear at its
// edge, its own color where it is deep, the sky on it the lower it is looked across, ripples running over it by the show's clock
// ([ShowState]), a pale line where it meets the shore. The land's heights are handed as its grid is, closer toward the middle.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

uniform vec3 color : source_color = vec3(0.16, 0.32, 0.33);
uniform vec3 deep : source_color = vec3(0.04, 0.12, 0.17);
uniform float murk = 12.0;            // cm
uniform float waves = 0.35;
uniform sampler2D heights : filter_linear, repeat_disable;   // cm
uniform float reach = 60.0;           // meters from the middle to the grid's edge
uniform float wind = 3.4;
uniform vec3 sky : source_color = vec3(0.6, 0.72, 0.85);

// On a ribbon ([Ribbon]): as land.gdshader has it, the heights evenly across `strip` (m: its corner, its size), its lines along opening out
// from the middle as `open` says ([Landform])
uniform bool bent = false;
uniform vec4 strip = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 open = vec3(1.0, 1.0, 0.0);

varying vec3 wp;
varying vec3 lies_x;
varying vec3 lies_y;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lies_x = vec3(1.0, 0.0, 0.0);
	lies_y = vec3(0.0, 1.0, 0.0);
	if (bent) {
		wp = CUSTOM0.xyz * 0.01;
		lies_x = mat3(MODEL_MATRIX) * TANGENT;
		lies_y = mat3(MODEL_MATRIX) * NORMAL;
	}
}

float line_of(float at) {
	float u = sign(at) * log(1.0 + min(abs(at) / reach, 1.0) * (exp(wind) - 1.0)) / wind;
	return u * 0.5 + 0.5;
}

float ripple(vec2 p, float t, float px) {
	float s = 0.0;
	s += (lnoise(p / 5.5 + vec2(t * 0.11, t * 0.07), 11u) - 0.5) * 1.0 * (1.0 - smoothstep(0.3, 1.0, px / 5.5));
	s += (lnoise(p / 1.9 + vec2(-t * 0.16, t * 0.12), 13u) - 0.5) * 0.45 * (1.0 - smoothstep(0.3, 1.0, px / 1.9));
	s += (lnoise(p / 0.7 + vec2(t * 0.23, -t * 0.2), 17u) - 0.5) * 0.18 * (1.0 - smoothstep(0.3, 1.0, px / 0.7));
	return s;
}

void fragment() {
	vec2 p = wp.xz * 100.0;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	vec2 n = vec2(textureSize(heights, 0));
	float along = wp.z * 100.0;
	vec2 on = bent ? vec2((wp.x - strip.x) / strip.z, (open.z + sign(along) * log(1.0 + abs(along) / open.x) / open.y) / (n.y - 1.0)) : vec2(line_of(wp.x), line_of(wp.z));
	vec2 uv = (on * (n - 1.0) + 0.5) / n;
	float down = max(wp.y * 100.0 - texture(heights, uv).r, 0.0);
	float t = show_clock();
	float h = ripple(p, t, px);
	float e = 0.25 + px;
	vec2 g = vec2(ripple(p + vec2(e, 0.0), t, px) - h, ripple(p + vec2(0.0, e), t, px) - h) / e;
	vec3 nrm = normalize(vec3(-g.x * waves * 1.6, 1.0, -g.y * waves * 1.6));
	vec3 y = normalize(lies_y);
	vec3 x = normalize(lies_x);
	NORMAL = normalize(mat3(VIEW_MATRIX) * (x * nrm.x + y * nrm.y + cross(x, y) * nrm.z));
	float in_it = 1.0 - exp(-down / murk * 2.2);
	vec3 c = mix(color, deep, in_it);
	float foam = (1.0 - smoothstep(0.05, 0.5, down + h * 1.2)) * 0.28 * (1.0 - smoothstep(0.15, 0.7, px));
	c = mix(c, vec3(0.75, 0.78, 0.76), foam);
	float look = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = clouded(c * (1.0 - look * 0.6), wp);
	EMISSION = sky * look * 0.5 * (1.0 - 0.4 * cloud_over(wp));
	ROUGHNESS = mix(0.08, 0.3, waves);
	SPECULAR = 0.5;
}
