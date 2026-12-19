// The face of a sun hung in a ribbon's coil ([AxisSuns]): light given off, cells of it welling up, carried along slow streams that
// curl into one another, and sinking again by the show's clock, hotter in its cells and redder toward its rim. A ball of radius 1, scaled.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

uniform bool told = false;
uniform vec3 color : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 edge : source_color = vec3(1.0, 0.5, 0.2);
uniform float burn = 1.5;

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

// How long a cell lives from welling up to sinking (s), and how far the streams carry it in that time (radii).
const float LIFE = 30.0;
const float CARRIED = 0.5;

// Which way the streams run over the ball at `p`, along its face: broad swirls that turn into one another.
vec3 stream(vec3 p, float t) {
	vec3 lean = vec3(over(p + t * 0.004, 2.2, own + 5u), over(p.yzx - t * 0.005, 2.2, own + 9u), over(p.zxy + t * 0.003, 2.2, own + 17u)) - 0.5;
	return cross(normalize(p), lean * 3.0);
}

// The face as it is at `p`: how broadly hot, its cells, its grains (0 to 1 each), `turn` the life it is in.
vec3 seethe(vec3 p, float turn, float px) {
	uint salt = own + uint(turn) * 211u;
	return vec3(over(p, 3.0, salt + 31u), over(p, 11.0, salt + 47u), mix(over(p, 34.0, salt + 61u), 0.5, smoothstep(0.01, 0.04, px)));
}

void fragment() {
	float t = (told ? show_clock() : 0.0) + 1000.0 + float(own & 63u);
	float px = length(fwidth(ball));
	// two lives of it, each carried along the streams and gone as the other is at its height, so it roils and never jumps
	vec3 run = stream(ball, t);
	float a = t / LIFE;
	float b = a + 0.5;
	float of_a = 1.0 - abs(fract(a) * 2.0 - 1.0);
	vec3 one = seethe(ball - run * (fract(a) - 0.5) * CARRIED, floor(a) * 2.0, px);
	vec3 two = seethe(ball - run * (fract(b) - 0.5) * CARRIED, floor(b) * 2.0 + 1.0, px);
	// (as much contrast half way between as at either)
	vec3 now = 0.5 + (mix(two, one, of_a) - 0.5) / sqrt(of_a * of_a + (1.0 - of_a) * (1.0 - of_a));
	float broad = now.x;
	float cells = clamp(now.y, 0.0, 1.0);
	float grains = now.z;
	float threads = 1.0 - abs(cells * 2.0 - 1.0);
	float hot = 0.62 + (broad - 0.5) * 0.95 + (threads - 0.6) * 0.6 + (grains - 0.5) * 0.3;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	hot = max(hot, 0.12) * mix(0.45, 1.0, pow(facing, 0.6));
	vec3 c = mix(edge, color, smoothstep(0.3, 1.0, hot));
	c = mix(c, vec3(1.0), smoothstep(1.0, 1.35, hot) * 0.35);
	ALBEDO = c * burn * hot;
}
