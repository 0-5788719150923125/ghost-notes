shader_type canvas_item;

// A FACE (Faces): the picture on a screen's or a printed thing's face, composed from its layers - each drawn once into a
// picture of its own, words, a picture or a grid of letters - by the face's own hook, `own_face`, at each point `uv` of the face
// at show time `t`, reading the thing's states by name. The hook's body takes the place of the mark below
// (Faces.source); the states are declared before it, each its value in `st`.

uniform sampler2D layer0 : filter_linear, repeat_disable;
uniform sampler2D layer1 : filter_linear, repeat_disable;
uniform sampler2D layer2 : filter_linear, repeat_disable;
uniform sampler2D layer3 : filter_linear, repeat_disable;
uniform int layers = 0;
uniform float t = 0.0;
uniform float st[8];
uniform float seed = 0.0;

#include "res://shaders/hook_shapes.gdshaderinc"

// layer k of the face at uv (0..1 each, y down): its color and how much of it there is; nothing past the layers it has
vec4 layer(int k, vec2 uv) {
	if (k >= layers || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return vec4(0.0);
	}
	if (k == 0) {
		return texture(layer0, uv);
	}
	if (k == 1) {
		return texture(layer1, uv);
	}
	if (k == 2) {
		return texture(layer2, uv);
	}
	return texture(layer3, uv);
}

// one layer over another, as paint lies on paint
vec4 over(vec4 top, vec4 under) {
	float a = top.a + under.a * (1.0 - top.a);
	vec3 c = a > 0.0 ? (top.rgb * top.a + under.rgb * under.a * (1.0 - top.a)) / a : vec3(0.0);
	return vec4(c, a);
}

// the layers one over another, the first undermost, on black
vec4 layered(vec2 uv) {
	vec4 c = vec4(0.0, 0.0, 0.0, 1.0);
	for (int k = 0; k < 4; k++) {
		c = over(layer(k, uv), c);
	}
	return c;
}

// THE FACE OF ITS OWN: its color at uv, at show time t, s the thing's own number 0..1. Plain, its layers one over another.
vec4 own_face(vec2 uv, float s) {
	// STATES
	return layered(uv); // OWN FACE
}

void fragment() {
	COLOR = own_face(UV, seed);
}
