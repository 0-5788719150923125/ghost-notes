// The glow round a sun hung in a ribbon's coil ([AxisSuns]): a card that faces the eye, brightest at the sun's rim and gone before
// its own edge, with long soft rays that turn too slowly to be seen to. What stands nearer hides it.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, depth_draw_never, cull_disabled;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

uniform bool told = false;
uniform vec3 color : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 edge : source_color = vec3(1.0, 0.5, 0.2);
uniform float strength = 1.0;
uniform float out_to = 6.0;      // how far the card reaches, in radii

varying vec2 at;

void vertex() {
	at = VERTEX.xy;
	float wide = length(MODEL_MATRIX[0].xyz);
	vec3 mid = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	// square to the line from the eye, so it is round wherever it is in the frame
	vec3 z = normalize(-mid);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	vec3 y = cross(z, x);
	POSITION = PROJECTION_MATRIX * vec4(mid + (x * VERTEX.x + y * VERTEX.y) * wide, 1.0);
}

void fragment() {
	float t = told ? show_clock() : 0.0;
	float r = length(at);
	float a = atan(at.y, at.x);
	float off = max(r - 0.97, 0.0);
	float near = exp(-off * 5.0) * 0.55;
	float wide = 0.1 / (1.0 + off * off * 2.5);
	vec2 round_it = vec2(cos(a), sin(a));
	float rays = lnoise(round_it * 6.0 + t * 0.01, 5u) * 0.6 + lnoise(round_it * 17.0 - t * 0.008, 8u) * 0.4;
	near *= 0.55 + rays * 0.9;
	float end = 1.0 - smoothstep(out_to * 0.45, out_to, r);
	// (the ball itself is in front of what is behind it)
	float in_front = smoothstep(0.93, 1.0, r) * 0.85 + 0.15;
	ALBEDO = mix(edge, color, near) * (near + wide) * end * end * in_front * strength;
	ALPHA = 1.0;
}
