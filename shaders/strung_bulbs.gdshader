// Bulbs on strings of lights ([VignettesDrawn]): each a small ball shining in its own color (COLOR), lit in order from the place
// its string hangs from (INSTANCE_CUSTOM.r, 0 there and 1 at the far end) as much as the vignette has come (`faded_in`),
// twinkling a little on the show's clock (`clock`), never TIME.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform float faded_in = 1.0;
uniform float clock = 0.0;
// How bright a bulb is over its color: past 1 it blooms.
uniform float shine = 3.0;

varying vec3 tint;

void vertex() {
	float along = INSTANCE_CUSTOM.r;
	float lit = smoothstep(along, along + 0.08, faded_in * 1.25 - 0.15);
	VERTEX *= lit > 0.0 ? mix(0.4, 1.0, lit) : 0.0;
	float twinkle = 0.8 + 0.2 * sin(clock * 2.3 + along * 37.0 + float(INSTANCE_ID) * 1.7);
	tint = COLOR.rgb * shine * lit * twinkle;
}

void fragment() {
	ALBEDO = tint;
}
