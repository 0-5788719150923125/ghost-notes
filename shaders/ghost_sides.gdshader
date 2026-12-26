shader_type canvas_item;

// The ghost beside a portrait picture: what the show's camera sees past the frame's sides, from a small wide unshaded view of it,
// drawn as white lines where its shapes meet with a soft fill, drifting as smoke and folded as cloth, feathered out from the
// frame. Inside the frame, and above and below it, nothing is drawn. GhostSides sets every uniform.

uniform sampler2D ghost : filter_linear, repeat_disable;
// the picture's rect in this control's pixels (x, y, width, height), and this control's size
uniform vec4 frame;
uniform vec2 room;
// one texel of the ghost
uniform vec2 texel;
// how far the ghost reaches at most, as a share of the side: at the picture's foot, and at its top
uniform float foot = 0.3;
uniform float top = 0.7;
uniform float shown = 0.0;
// how much is moving, 0 to 1 ([GhostSides] eases it): how far the ghost reaches and how bright it is
uniform float strength = 0.0;
// seconds, the frames' own: a render's are its film's, never the machine's
uniform float clock = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float lum(vec2 uv) {
	return textureLod(ghost, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).r;
}

float soft(vec2 uv, float r) {
	vec2 t = texel * r;
	return (lum(uv) * 4.0 + lum(uv + vec2(t.x, 0.0)) + lum(uv - vec2(t.x, 0.0)) + lum(uv + vec2(0.0, t.y))
		+ lum(uv - vec2(0.0, t.y))) / 8.0;
}

float edge_at(vec2 uv, float r) {
	vec2 dx = vec2(texel.x * r, 0.0);
	vec2 dy = vec2(0.0, texel.y * r);
	float gx = soft(uv + dx, r) - soft(uv - dx, r);
	float gy = soft(uv + dy, r) - soft(uv - dy, r);
	return pow(clamp((length(vec2(gx, gy)) - 0.03) * 3.5, 0.0, 1.0), 0.8);
}

void fragment() {
	vec2 p = UV * room;
	float h = frame.w;
	float x0 = frame.x;
	float x1 = frame.x + frame.z;
	bool beside = (p.x < x0 || p.x >= x1) && p.y >= frame.y && p.y <= frame.y + h && h > 0.0;
	if (!beside || shown * strength <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		float wide = h * 16.0 / 9.0;
		float cx = frame.x + frame.z * 0.5;
		vec2 uv = vec2((p.x - cx) / wide + 0.5, (p.y - frame.y) / h);
		float t = clock;
		// the wisp: a slow curling flow pushing the shapes, rising
		vec2 q = uv * vec2(7.0, 4.0);
		vec2 flow = vec2(noise(q + vec2(t * 0.05, 0.0)) - 0.5, noise(q + vec2(3.1, 5.0 + t * 0.04)) - 0.8);
		vec2 r = uv * vec2(20.0, 11.0);
		flow += 0.3 * vec2(noise(r + t * 0.1) - 0.5, noise(r + vec2(9.0, -t * 0.1)) - 0.5);
		vec2 w = uv + flow * vec2(0.027, 0.048);
		float edge = edge_at(w, 1.0);
		float fill = pow(soft(w, 3.0), 1.6) * 0.18;
		// cloth: slow folds over the fill
		float folds = 0.6 + 0.4 * pow(sin(uv.x * 23.0 + uv.y * 4.3 + (noise(uv * vec2(12.0, 7.0) + t * 0.02) - 0.5) * 6.0), 2.0);
		float smoke = edge_at(w + vec2(0.0, 0.01), 3.0) * 0.35;
		float g = clamp(edge * 0.6 + fill * folds + smoke * 0.7, 0.0, 1.0);
		// feathered from the frame: further up the picture than at its foot, as far as what moves takes it, its reach wavering
		float margin = max((wide - frame.z) * 0.5, 1.0);
		float d = (p.x < x0 ? x0 - p.x : p.x - x1) / margin;
		float side = p.x < x0 ? 0.0 : 17.0;
		float up = 1.0 - uv.y;
		float fuzz = 0.75 + 0.5 * (0.6 * noise(vec2(uv.y * 8.0 + side, t * 0.03)) + 0.4 * noise(vec2(uv.y * 27.0 + side, t * 0.05)));
		float span = strength * mix(foot, top, up) * fuzz;
		float k = clamp(d / max(span, 0.001), 0.0, 1.0);
		float reach = 1.0 - k * k * (3.0 - 2.0 * k);
		float seam = max(clamp(d * 40.0, 0.0, 1.0), 0.25);
		float a = g * reach * seam * (0.75 + 0.25 * noise(uv * vec2(32.0, 18.0))) * shown * strength;
		COLOR = vec4(1.0, 1.0, 1.0, a);
	}
}
