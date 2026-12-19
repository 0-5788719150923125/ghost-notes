// The face of a sun hung in a ribbon's coil ([AxisSuns]): light given off, cells of it rising and folding slowly by the show's
// clock, hotter in its cells and redder toward its rim. A ball of radius 1, scaled.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

uniform bool told = false;
uniform vec3 color : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 edge : source_color = vec3(1.0, 0.5, 0.2);
uniform float burn = 1.7;

varying vec3 ball;
varying flat uint own;

void vertex() {
	ball = VERTEX;
	own = uint(abs(int(floor(MODEL_MATRIX[3].x * 37.0 + MODEL_MATRIX[3].z * 91.0)))) & 4095u;
}

// Noise over the ball with no seam and no poles: the three planes, each as much as the ball faces it.
float over(vec3 p, float fine, uint salt) {
	vec3 w = pow(abs(normalize(p)), vec3(4.0));
	w /= w.x + w.y + w.z;
	return lnoise(p.yz * fine, salt) * w.x + lnoise(p.zx * fine, salt + 71u) * w.y + lnoise(p.xy * fine, salt + 139u) * w.z;
}

void fragment() {
	float t = told ? show_clock() : 0.0;
	vec3 p = ball + 0.16 * vec3(over(ball, 2.5, own) - 0.5, over(ball.yzx + t * 0.012, 2.5, own + 9u) - 0.5,
			over(ball.zxy, 2.5, own + 17u) - 0.5);
	float px = length(fwidth(ball));
	float broad = over(p + t * 0.006, 3.0, own + 31u);
	float cells = over(p - t * 0.01, 11.0, own + 47u);
	float grains = mix(over(p + t * 0.02, 34.0, own + 61u), 0.5, smoothstep(0.01, 0.04, px));
	float threads = 1.0 - abs(cells * 2.0 - 1.0);
	float hot = 0.55 + broad * 0.45 + (threads - 0.5) * 0.35 + (grains - 0.5) * 0.35;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	hot *= mix(0.45, 1.0, pow(facing, 0.6));
	vec3 c = mix(edge, color, smoothstep(0.3, 0.85, hot));
	c = mix(c, vec3(1.0), smoothstep(1.0, 1.35, hot) * 0.35);
	ALBEDO = c * burn * hot;
}
