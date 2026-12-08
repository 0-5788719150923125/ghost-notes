extends RefCounted
class_name PaperLight

## PaperLight - how light falls on paper and card, for every shader of a sheet seen from both sides: a legal pad's sheets
## ([constant LegalPad.SHEET_SHADER]), a book's leaves ([constant BoundBookPart.LEAF_SHADER]), a pop-up book's pieces ([constant
## PopupPart.PIECE_SHADER]). Paper is thin: some of the light on one side comes through to the other, so a side turned from every
## light is dim, never black - seen edge-on it would read as a slit cut in the page behind it. WHAT COMES THROUGH CARRIES THE
## SHADOWS ON THE OTHER SIDE, as sharp as they fall there: right for a sheet, and a card passes none ([constant
## PopupPart.THROUGH]).
##
## Set after a shader's `fragment()`, which writes `BACKLIGHT` (how much comes through, in the paper's color) and the varyings
## `seen_back` and `own_hue`, and names its specular once as the const `SHEEN` (its `SPECULAR`). `own_hue` 1: what is printed
## there keeps its hue whatever color the light is - lit as brightly, by that light without its color (a word lit as it is
## said, which a colored lamp would turn to ink); 0 everywhere else. `seen_back` 1: the side seen passes only what
## falls on its other side, by the angle it falls at. 0: Godot's own backlight term, `(1/PI - diffuse) * BACKLIGHT` whichever side
## the light is on (scene_forward_lights_inc.glsl) - a face lit exactly as Godot lights it.
##
## Test: tests/legacy/bespoke/sheet_light_check.gd (a sheet), tests/format/popup_light_check.gd (a card turned from its light).

const GLSL := """
float schlick(float u) {
	float m = 1.0 - u;
	float m2 = m * m;
	return m2 * m2 * m;
}

// GODOT'S OWN LIGHT (4.7's light_compute: Burley's diffuse, Schlick-GGX's specular, its backlight term on the face) -
// but on the back, the light through the sheet is only what falls on its face, as much as falls there
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float cl = max(ndl, 0.0);
	float nv = max(dot(NORMAL, VIEW), 1e-4);
	vec3 h = normalize(VIEW + LIGHT);
	float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float fd90 = 2.0 * lh * lh * ROUGHNESS - 0.5;
	float brdf = (1.0 / PI) * (1.0 + fd90 * schlick(nv)) * (1.0 + fd90 * schlick(cl)) * cl;
	vec3 fell = mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.2126, 0.7152, 0.0722))), own_hue);
	DIFFUSE_LIGHT += fell * brdf * ATTENUATION;
	float passed = seen_back > 0.5 ? max(-ndl, 0.0) / PI : 1.0 / PI - brdf;
	DIFFUSE_LIGHT += fell * passed * BACKLIGHT * ATTENUATION;
	float a = ROUGHNESS * ROUGHNESS;
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float k = a / (1.0 - nh * nh + nh * a * nh * a);
	float d = k * k / PI;
	float g = clamp(0.5 / mix(2.0 * cl * nv, cl + nv, a), 0.0, 1.0);
	float f0 = 0.16 * SHEEN * SHEEN;
	float f = f0 + (clamp(f0 * 50.0 * 0.33 * 3.0, 0.0, 1.0) - f0) * schlick(lh);
	SPECULAR_LIGHT += vec3(cl * d * f * g) * LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT;
}
"""
