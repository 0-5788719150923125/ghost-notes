// A wave of fading that runs along a live line, left to right, then rests: the dip, at a fifth of its full strength, crosses
// over WAVE_S of each PERIOD_S. Each line starts its wave later the lower it stands (DOWN_S a pixel), so live lines one under
// another ripple as one wave down the panel, never all at once. `width` is the line's, in its own pixels (GhostWave keeps it).
shader_type canvas_item;

uniform float width = 200.0;
const float PERIOD_S = 3.0;
const float WAVE_S = 1.8;
const float LOW = 0.2;
const float DOWN_S = 0.004;

varying float x;
varying float y;

void vertex() {
	x = VERTEX.x;
	y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	float s = min(mod(TIME - y * DOWN_S, PERIOD_S) / WAVE_S, 1.0);
	float w = max(width, 1.0);
	float centre = -0.5 * w + 2.0 * w * s;
	COLOR.a *= mix(LOW, 1.0, clamp(abs(x - centre) / (0.3 * w), 0.0, 1.0));
}
