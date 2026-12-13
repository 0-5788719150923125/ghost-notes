// Smoke (see src/world/effects.gd): soft puffs laid over what is behind them, lit by the scene's own
// lights - a candle warms the smoke beside it - and thinning as they grow.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, specular_disabled;

#include "res://shaders/effect_sprite.gdshaderinc"

// how torn its edge is (1, a billow of smoke; 0, a soft round haze - powder) and how thick it is (Effects.BURSTS' `torn`, `thick`)
uniform float torn = 1.0;
uniform float thick = 0.42;
void fragment() {
	vec2 p = corner * 2.0 - 1.0;
	float r = length(p);
	// a billow: a soft disc whose edge is torn by noise - or a haze, thickest at its middle and gone by its edge
	float n = lnoise(p * 2.6 + tint.rg * 7.0, 0u) * 0.6 + lnoise(p * 5.3 + 3.1, 0u) * 0.4;
	float billow = 1.0 - smoothstep(0.25, 1.0, r + (n - 0.5) * 0.45);
	float haze = exp(-4.5 * r * r) * (1.0 - smoothstep(0.8, 1.0, r));
	float a = mix(haze, billow, clamp(torn, 0.0, 1.0));
	ALBEDO = tint.rgb;
	ROUGHNESS = 1.0;
	ALPHA = clamp(a * fade * thick, 0.0, 1.0);
}
