shader_type spatial;
// A printed face with foil in it (src/render/foil_print.gd): the brightest, most colorful parts of its picture - found by the
// picture's own luminance (`lo`, `hi`), inside `window` - and its frame's accent wherever it is printed, catching the light, breathing
// (`pulse`) and now and then swept by a glint (`glint`).
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform vec4 window = vec4(0.0, 0.0, 1.0, 1.0);   // the picture's part of the face, in UV
uniform float lo = 0.8;                            // the picture's own foil key (luminance)
uniform float hi = 0.95;
uniform vec3 accent = vec3(0.58, 0.36, 0.02);      // the frame's foil color, linear as tex is sampled
uniform vec3 stock = vec3(-1.0);                   // the face's stock: a shaped window's corners are stock, never foil
uniform float foil = 0.6;                          // how much foil it was printed with
uniform float pulse = 0.5;                         // the slow breath, 0..1
uniform float glint = -1.0;                        // the sweep's place along the diagonal
uniform float lift = 0.14;                         // a little self-light, so the art reads
uniform float dim = 1.0;                           // the bookend
// THE LIGHT FROM BEHIND THE LENS on a face held up to it (SetLight.held_fill): soft and diffuse alone, so it lays no glint
// on the gloss or the foil; it stands a little above and behind the camera (its place in the camera's space)
instance uniform float fill = 0.0;
const vec3 FILL_AT = vec3(0.0, 0.12, 0.35);
void fragment() {
	// A face is a viewport's texture and has no mip chain: plain bilinear taps skip texels on one seen smaller than it is, and a thin
	// line comes out as two offset, half-strength copies. The pixel's footprint is averaged by hand: a 4 x 4 box across it.
	vec2 ddx = dFdx(UV);
	vec2 ddy = dFdy(UV);
	vec4 c = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		for (int j = 0; j < 4; j++) {
			vec2 o = vec2(float(i), float(j)) * 0.25 - 0.375;
			c += texture(tex, UV + ddx * o.x + ddy * o.y);
		}
	}
	c *= 0.0625;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.0001);
	float inside = step(window.x, UV.x) * step(UV.x, window.z) * step(window.y, UV.y) * step(UV.y, window.w);
	float key = inside * smoothstep(lo, hi, lum) * mix(0.45, 1.0, sat) * smoothstep(0.03, 0.09, distance(c.rgb, stock));
	// the frame's own accent prints as foil too - on the FRAME only: inside the painting the same
	// color may be the whole ground of the picture
	key = max(key, (1.0 - inside) * (1.0 - smoothstep(0.06, 0.16, distance(c.rgb, accent))));
	key *= foil;
	float band = 0.0;
	if (glint > -0.5) {
		float d = (UV.x + UV.y) * 0.5 - glint;
		band = exp(-d * d / 0.004);
	}
	ALBEDO = c.rgb * dim;
	ROUGHNESS = mix(0.66, 0.2, key);
	METALLIC = key * 0.6;
	SPECULAR = mix(0.4, 0.8, key);
	float facing = max(dot(NORMAL, normalize(FILL_AT - VERTEX)), 0.0);
	// bright enough to cross the bloom's threshold, breathing between a glow and a blaze: one that only reached it would not show
	EMISSION = c.rgb * dim * (lift + fill * facing * (1.0 - key * 0.6) + key * (1.3 + 2.2 * pulse) + key * band * 5.0);
}
